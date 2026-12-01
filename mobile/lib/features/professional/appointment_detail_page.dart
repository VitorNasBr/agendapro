import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/appointment.dart';
import '../../providers/data_providers.dart';
import '../../providers/session_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/slot_grid.dart';
import '../../widgets/week_strip.dart';

/// P3 – Detalhe do atendimento: concluir, faltou, cancelar, remarcar e WhatsApp.
class AppointmentDetailPage extends ConsumerStatefulWidget {
  const AppointmentDetailPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<AppointmentDetailPage> createState() => _AppointmentDetailPageState();
}

class _AppointmentDetailPageState extends ConsumerState<AppointmentDetailPage> {
  bool _busy = false;

  void _refreshAll() {
    ref.invalidate(appointmentProvider(widget.id));
    ref.invalidate(agendaProvider);
    ref.invalidate(summaryProvider);
    ref.invalidate(clientDetailProvider);
    ref.invalidate(clientsProvider);
  }

  Future<void> _setStatus(AppointmentStatus status) async {
    if (status != AppointmentStatus.concluido) {
      final ok = await confirmDialog(
        context,
        title: status == AppointmentStatus.faltou ? 'Marcar falta?' : 'Cancelar atendimento?',
        message: status == AppointmentStatus.faltou
            ? 'O atendimento será marcado como falta do cliente.'
            : 'O horário ficará livre para outro cliente.',
        confirmLabel: status == AppointmentStatus.faltou ? 'Marcar falta' : 'Cancelar atendimento',
        destructive: true,
      );
      if (!ok || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(professionalServiceProvider).setStatus(widget.id, status);
      if (!mounted) return;
      showMessage(context, 'Atendimento ${status.label.toLowerCase()}');
      _refreshAll();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reschedule(Appointment a) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => RescheduleSheet(appointment: a),
    );
    if (changed == true && mounted) {
      showMessage(context, 'Atendimento remarcado');
      _refreshAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(appointmentProvider(widget.id));
    final a = value.value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Atendimento'),
        actions: [
          if (a != null) Padding(padding: const EdgeInsets.only(right: 16), child: StatusChip(a.status)),
        ],
      ),
      body: AsyncBody<Appointment>(
        value: value,
        onRetry: () => ref.invalidate(appointmentProvider(widget.id)),
        builder: (a) => RefreshList(
          onRefresh: () => ref.refresh(appointmentProvider(widget.id).future),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    InitialsAvatar(a.clientName, radius: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.clientName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                          Text(Fmt.phone(a.clientPhone), style: const TextStyle(color: AppTheme.muted)),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                      onPressed: () => openWhatsApp(context, a.clientPhone),
                      icon: const Icon(Icons.chat_outlined, size: 18),
                      label: const Text('WhatsApp'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  InfoRow('Serviço', a.serviceName),
                  const Divider(),
                  InfoRow('Data', Fmt.weekdayDate(a.startsAt)),
                  const Divider(),
                  InfoRow('Horário', '${Fmt.time(a.startsAt)} – ${Fmt.time(a.endsAt)}'),
                  const Divider(),
                  InfoRow('Duração', Fmt.duration(a.endsAt.difference(a.startsAt).inMinutes)),
                  const Divider(),
                  InfoRow('Valor', Fmt.money(a.price)),
                  const Divider(),
                  InfoRow('Origem', a.fromClient ? 'Cliente pelo app' : 'Profissional'),
                ],
              ),
            ),
            const SectionTitle('Observações'),
            NoteBox(a.notes?.isNotEmpty == true ? a.notes! : 'Sem observações.'),
          ],
        ),
      ),
      bottomNavigationBar: a == null || !a.isScheduled
          ? null
          : BottomActions(
              children: [
                BusyButton(
                  label: 'Concluir atendimento',
                  busy: _busy,
                  onPressed: () => _setStatus(AppointmentStatus.concluido),
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(onPressed: _busy ? null : () => _reschedule(a), child: const Text('Remarcar')),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy ? null : () => _setStatus(AppointmentStatus.faltou),
                        child: const Text('Faltou'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy ? null : () => _setStatus(AppointmentStatus.cancelado),
                        child: const Text('Cancelar'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

/// Folha para escolher novo dia e horário do mesmo serviço.
class RescheduleSheet extends ConsumerStatefulWidget {
  const RescheduleSheet({super.key, required this.appointment});

  final Appointment appointment;

  @override
  ConsumerState<RescheduleSheet> createState() => _RescheduleSheetState();
}

class _RescheduleSheetState extends ConsumerState<RescheduleSheet> {
  late DateTime _day = DateUtils.dateOnly(
    widget.appointment.startsAt.isBefore(DateTime.now()) ? DateTime.now() : widget.appointment.startsAt,
  );
  DateTime? _slot;
  bool _busy = false;

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await ref.read(professionalServiceProvider).reschedule(widget.appointment.id, _slot!);
      if (mounted) Navigator.of(context).pop(true);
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
    final today = DateUtils.dateOnly(DateTime.now());
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Remarcar ${widget.appointment.serviceName}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              WeekStrip(
                selected: _day,
                firstDay: today,
                lastDay: today.add(const Duration(days: 180)),
                onSelected: (d) => setState(() { _day = d; _slot = null; }),
              ),
              const SizedBox(height: 8),
              SlotGrid(
                query: (professionalId: null, serviceId: widget.appointment.serviceId, date: Fmt.isoDate(_day)),
                selected: _slot,
                onSelected: (s) => setState(() => _slot = s),
              ),
              const SizedBox(height: 16),
              BusyButton(label: 'Confirmar novo horário', busy: _busy, onPressed: _slot == null ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}
