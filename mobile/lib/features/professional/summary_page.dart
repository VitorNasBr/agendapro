import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/dashboard.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common.dart';

/// P7 – Resumo de hoje e do mês.
class SummaryPage extends ConsumerStatefulWidget {
  const SummaryPage({super.key});

  @override
  ConsumerState<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends ConsumerState<SummaryPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  String get _key => Fmt.isoMonth(_month);

  void _shift(int delta) => setState(() => _month = DateTime(_month.year, _month.month + delta));

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(summaryProvider(_key));
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const TabHeader('Resumo'),
            Expanded(
              child: AsyncBody<DashboardSummary>(
                value: value,
                onRetry: () => ref.invalidate(summaryProvider(_key)),
                builder: (s) => RefreshList(
                  onRefresh: () => ref.refresh(summaryProvider(_key).future),
                  children: [
                    _TodayCard(summary: s),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Mês anterior',
                            onPressed: () => _shift(-1),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Expanded(
                            child: Text(
                              Fmt.monthYear(_month),
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Próximo mês',
                            onPressed: () => _shift(1),
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(child: StatCard(label: 'Faturamento do mês', value: Fmt.money(s.revenue))),
                        const SizedBox(width: 10),
                        Expanded(child: StatCard(label: 'Concluídos', value: '${s.completed}')),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: StatCard(label: 'Faltas', value: '${s.noShows}')),
                        const SizedBox(width: 10),
                        Expanded(child: StatCard(label: 'Taxa de faltas', value: '${s.noShowRate}%')),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${s.cancelled} ${s.cancelled == 1 ? 'cancelamento' : 'cancelamentos'} no mês',
                      style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    _WeeksChart(weeks: s.weeks),
                    const SectionTitle('Serviços mais feitos'),
                    if (s.topServices.isEmpty)
                      const Text('Nenhum atendimento neste mês.', style: TextStyle(color: AppTheme.muted)),
                    for (final t in s.topServices) _ServiceBar(name: t.name, count: t.count, max: s.topServices.first.count),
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

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final n = summary.todayCount;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.fieldFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('HOJE', style: TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w600, fontSize: 12)),
          const SizedBox(height: 2),
          Text(
            n == 1 ? '1 atendimento' : '$n atendimentos',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            summary.nextAt == null
                ? 'Nenhum próximo atendimento hoje'
                : 'Próximo: ${Fmt.time(summary.nextAt!)} · ${summary.nextClientName}',
            style: const TextStyle(color: AppTheme.muted),
          ),
        ],
      ),
    );
  }
}

class _WeeksChart extends StatelessWidget {
  const _WeeksChart({required this.weeks});

  final List<({String label, int count})> weeks;

  @override
  Widget build(BuildContext context) {
    final maxCount = math.max(1, weeks.fold<int>(0, (m, w) => math.max(m, w.count)));
    const barArea = 120.0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Atendimentos por semana', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 16),
            SizedBox(
              height: barArea + 20,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final w in weeks)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text('${w.count}', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
                            const SizedBox(height: 4),
                            Container(
                              height: math.max(4, barArea * w.count / maxCount),
                              decoration: BoxDecoration(
                                color: const Color(0xFF90A4AE),
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final w in weeks)
                  Expanded(
                    child: Text(
                      w.label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, color: AppTheme.muted),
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

class _ServiceBar extends StatelessWidget {
  const _ServiceBar({required this.name, required this.count, required this.max});

  final String name;
  final int count;
  final int max;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        SizedBox(width: 120, child: Text(name, overflow: TextOverflow.ellipsis)),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: max == 0 ? 0 : count / max,
              minHeight: 12,
              backgroundColor: AppTheme.fieldFill,
              color: const Color(0xFF78909C),
            ),
          ),
        ),
        SizedBox(
          width: 36,
          child: Text('$count', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
}
