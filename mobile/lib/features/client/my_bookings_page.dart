import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/appointment.dart';
import '../../providers/data_providers.dart';
import '../../providers/session_provider.dart';
import '../../widgets/common.dart';

/// C5 – Meus agendamentos: próximos (cancelar) e histórico ("agendar de novo").
class MyBookingsPage extends ConsumerStatefulWidget {
  const MyBookingsPage({super.key});

  @override
  ConsumerState<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends ConsumerState<MyBookingsPage> {
  bool _upcoming = true;
  String? _cancelling;

  Future<void> _cancel(Appointment a) async {
    final ok = await confirmDialog(
      context,
      title: 'Cancelar agendamento?',
      message: '${a.serviceName} em ${Fmt.shortWeekdayDate(a.startsAt)} às ${Fmt.time(a.startsAt)}.',
      confirmLabel: 'Cancelar agendamento',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _cancelling = a.id);
    try {
      await ref.read(bookingServiceProvider).cancel(a.id);
      ref.invalidate(myBookingsProvider);
      if (mounted) showMessage(context, 'Agendamento cancelado');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _cancelling = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(myBookingsProvider(_upcoming));
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const TabHeader('Agendamentos'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Próximos')),
                    ButtonSegment(value: false, label: Text('Histórico')),
                  ],
                  selected: {_upcoming},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _upcoming = s.first),
                ),
              ),
            ),
            Expanded(
              child: AsyncBody<List<Appointment>>(
                value: value,
                onRetry: () => ref.invalidate(myBookingsProvider(_upcoming)),
                builder: (list) => RefreshList(
                  onRefresh: () => ref.refresh(myBookingsProvider(_upcoming).future),
                  children: [
                    if (list.isEmpty)
                      EmptyView(
                        icon: Icons.event_busy_outlined,
                        message: _upcoming ? 'Você não tem horários marcados.' : 'Nenhum atendimento anterior.',
                        action: _upcoming
                            ? OutlinedButton(
                                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                                onPressed: () => context.go('/cli/inicio'),
                                child: const Text('Encontrar um profissional'),
                              )
                            : null,
                      ),
                    if (!_upcoming && list.isNotEmpty) const SectionTitle('Últimos atendimentos'),
                    for (final a in list)
                      _upcoming
                          ? Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _UpcomingCard(
                                appointment: a,
                                busy: _cancelling == a.id,
                                onCancel: () => _cancel(a),
                              ),
                            )
                          : _HistoryTile(appointment: a),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({required this.appointment, required this.busy, required this.onCancel});

  final Appointment appointment;
  final bool busy;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${Fmt.shortWeekdayDate(a.startsAt)} · ${Fmt.time(a.startsAt)}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                      Text('${a.serviceName} · ${Fmt.money(a.price)}', style: const TextStyle(color: AppTheme.muted)),
                      Text(a.businessName, style: const TextStyle(color: AppTheme.muted)),
                    ],
                  ),
                ),
                StatusChip(a.status),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(40)),
                    onPressed: busy ? null : onCancel,
                    child: busy
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(40)),
                    onPressed: () => openWhatsApp(context, a.professionalPhone),
                    icon: const Icon(Icons.chat_outlined, size: 18),
                    label: const Text('WhatsApp'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('${a.serviceName} · ${a.businessName}', style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${Fmt.dayMonth(a.startsAt)} · '),
                TextSpan(
                  text: a.status.label,
                  style: TextStyle(color: a.status.color, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          trailing: TextButton(
            onPressed: () => context.go('/cli/inicio/profissional/${a.professionalId}/agendar?servico=${a.serviceId}'),
            child: const Text('Agendar de novo', style: TextStyle(decoration: TextDecoration.underline)),
          ),
        ),
        const Divider(),
      ],
    );
  }
}
