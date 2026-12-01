import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/appointment.dart';
import '../../providers/data_providers.dart';
import '../../providers/session_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/week_strip.dart';

/// P1 – Agenda do dia.
class AgendaPage extends ConsumerStatefulWidget {
  const AgendaPage({super.key});

  @override
  ConsumerState<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends ConsumerState<AgendaPage> {
  DateTime _day = DateUtils.dateOnly(DateTime.now());

  String get _key => Fmt.isoDate(_day);

  void _reload() {
    ref.invalidate(agendaProvider);
    ref.invalidate(summaryProvider);
  }

  Future<void> _open(String location) async {
    await context.push(location);
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final agenda = ref.watch(agendaProvider(_key));
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TabHeader(
              'Agenda',
              trailing: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => context.go('/pro/ajustes'),
                child: InitialsAvatar(session?.user.businessName ?? session?.user.name ?? '', radius: 22),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: WeekStrip(selected: _day, onSelected: (d) => setState(() => _day = d)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      Fmt.longDay(_day),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (agenda.hasValue)
                    Text(
                      _countLabel(agenda.requireValue.where((a) => a.status != AppointmentStatus.cancelado).length),
                      style: const TextStyle(color: AppTheme.muted),
                    ),
                ],
              ),
            ),
            Expanded(
              child: AsyncBody<List<Appointment>>(
                value: agenda,
                onRetry: () => ref.invalidate(agendaProvider(_key)),
                builder: (list) => RefreshList(
                  onRefresh: () => ref.refresh(agendaProvider(_key).future),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
                  children: list.isEmpty
                      ? [
                          const SizedBox(height: 40),
                          const EmptyView(
                            icon: Icons.event_available_outlined,
                            message: 'Nenhum atendimento neste dia.\nToque em "Novo" para agendar.',
                          ),
                        ]
                      : [
                          for (final a in list)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: AppointmentCard(appointment: a, onTap: () => _open('/pro/agenda/${a.id}')),
                            ),
                        ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open('/pro/agenda/novo'),
        icon: const Icon(Icons.add),
        label: const Text('Novo', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      ),
    );
  }

  String _countLabel(int n) => n == 1 ? '1 atendimento' : '$n atendimentos';
}

class AppointmentCard extends StatelessWidget {
  const AppointmentCard({super.key, required this.appointment, required this.onTap});

  final Appointment appointment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final cancelled = a.status == AppointmentStatus.cancelado;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              SizedBox(
                width: 54,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Fmt.time(a.startsAt), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    Text(Fmt.time(a.endsAt), style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
                  ],
                ),
              ),
              Container(width: 1, height: 38, color: AppTheme.border, margin: const EdgeInsets.only(right: 14)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      a.clientName,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        decoration: cancelled ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    Text(
                      '${a.serviceName} · ${Fmt.money(a.price)}',
                      style: const TextStyle(color: AppTheme.muted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              StatusChip(a.status),
            ],
          ),
        ),
      ),
    );
  }
}
