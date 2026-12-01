import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/professional.dart';
import '../../models/service_item.dart';
import '../../providers/data_providers.dart';
import '../../providers/session_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/slot_grid.dart';
import '../../widgets/week_strip.dart';

/// C3 – Agendar: dia → horário livre → confirmar.
class BookingPage extends ConsumerStatefulWidget {
  const BookingPage({super.key, required this.professionalId, this.initialServiceId});

  final String professionalId;
  final String? initialServiceId;

  @override
  ConsumerState<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends ConsumerState<BookingPage> {
  late String? _serviceId = widget.initialServiceId;
  DateTime? _day;
  DateTime? _slot;
  bool _busy = false;

  static final _today = DateUtils.dateOnly(DateTime.now());
  static final _lastDay = _today.add(const Duration(days: 60));

  bool _isOpen(ProfessionalPage p, DateTime day) =>
      p.workingHours.any((w) => w.weekday == day.weekday % 7 && w.isOpen);

  DateTime _firstOpenDay(ProfessionalPage p) {
    for (var d = _today; !d.isAfter(_lastDay); d = d.add(const Duration(days: 1))) {
      if (_isOpen(p, d)) return d;
    }
    return _today;
  }

  Future<void> _chooseService(List<ServiceItem> services) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final s in services)
              ListTile(
                title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${Fmt.duration(s.durationMinutes)} · ${Fmt.money(s.price)}'),
                trailing: s.id == _serviceId ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, s.id),
              ),
          ],
        ),
      ),
    );
    if (id != null) setState(() { _serviceId = id; _slot = null; });
  }

  Future<void> _confirm(ServiceItem service) async {
    setState(() => _busy = true);
    try {
      final appointment = await ref
          .read(bookingServiceProvider)
          .book(professionalId: widget.professionalId, serviceId: service.id, startsAt: _slot!);
      ref.invalidate(myBookingsProvider);
      if (mounted) context.go('/cli/inicio/confirmado', extra: appointment);
    } catch (e) {
      if (!mounted) return;
      showError(context, e);
      if (e is ApiException && e.statusCode == 409) {
        setState(() => _slot = null);
        ref.invalidate(slotsProvider);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(professionalPageProvider(widget.professionalId));
    final page = value.value;
    final service = page == null || page.services.isEmpty
        ? null
        : page.services.where((s) => s.id == _serviceId).firstOrNull ?? page.services.first;
    final day = page == null ? null : (_day ?? _firstOpenDay(page));

    return Scaffold(
      appBar: AppBar(title: const Text('Agendar horário')),
      body: AsyncBody<ProfessionalPage>(
        value: value,
        onRetry: () => ref.invalidate(professionalPageProvider(widget.professionalId)),
        builder: (p) => service == null
            ? const EmptyView(message: 'Este profissional não tem serviços disponíveis.')
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.fieldFill,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.businessName, style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
                              Text(service.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                              Text(
                                '${Fmt.duration(service.durationMinutes)} · ${Fmt.money(service.price)}',
                                style: const TextStyle(color: AppTheme.muted),
                              ),
                            ],
                          ),
                        ),
                        if (p.services.length > 1)
                          TextButton(
                            onPressed: () => _chooseService(p.services),
                            child: const Text('Trocar', style: TextStyle(decoration: TextDecoration.underline)),
                          ),
                      ],
                    ),
                  ),
                  const FieldLabel('1. Escolha o dia'),
                  WeekStrip(
                    selected: day!,
                    firstDay: _today,
                    lastDay: _lastDay,
                    isEnabled: (d) => _isOpen(p, d),
                    onSelected: (d) => setState(() { _day = d; _slot = null; }),
                  ),
                  const FieldLabel('2. Escolha o horário'),
                  SlotGrid(
                    query: (professionalId: p.id, serviceId: service.id, date: Fmt.isoDate(day)),
                    selected: _slot,
                    onSelected: (s) => setState(() => _slot = s),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Só aparecem os horários livres do profissional.',
                    style: TextStyle(color: AppTheme.muted, fontSize: 12),
                  ),
                ],
              ),
      ),
      bottomNavigationBar: service == null
          ? null
          : BottomActions(
              children: [
                if (_slot != null)
                  Text(
                    '${Fmt.shortWeekdayDate(_slot!)} às ${Fmt.time(_slot!)} · ${Fmt.money(service.price)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.muted),
                  ),
                BusyButton(
                  label: 'Confirmar agendamento',
                  busy: _busy,
                  onPressed: _slot == null ? null : () => _confirm(service),
                ),
              ],
            ),
    );
  }
}
