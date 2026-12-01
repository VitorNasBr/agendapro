import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/working_hour.dart';
import '../../providers/data_providers.dart';
import '../../providers/session_provider.dart';
import '../../widgets/common.dart';

/// P11 – Horário de trabalho dos 7 dias.
class WorkingHoursPage extends ConsumerStatefulWidget {
  const WorkingHoursPage({super.key});

  @override
  ConsumerState<WorkingHoursPage> createState() => _WorkingHoursPageState();
}

class _WorkingHoursPageState extends ConsumerState<WorkingHoursPage> {
  /// Ordem de exibição: segunda → domingo.
  static const _order = [1, 2, 3, 4, 5, 6, 0];

  Map<int, WorkingHour>? _days;
  bool _busy = false;

  Future<void> _pickTime(int weekday, {required bool start}) async {
    final day = _days![weekday]!;
    final current = (start ? day.startTime : day.endTime) ?? (start ? '09:00' : '18:00');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(current.substring(0, 2)), minute: int.parse(current.substring(3, 5))),
      builder: (context, child) =>
          MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (picked == null) return;
    final text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() => _days![weekday] = start ? day.copyWith(startTime: text) : day.copyWith(endTime: text));
  }

  Future<void> _save() async {
    for (final d in _days!.values.where((d) => d.isOpen)) {
      if (d.startTime!.compareTo(d.endTime!) >= 0) {
        showMessage(context, '${Fmt.weekdayNames[d.weekday]}: o início deve ser antes do fim', error: true);
        return;
      }
    }
    setState(() => _busy = true);
    try {
      final saved = await ref.read(professionalServiceProvider).saveWorkingHours(
        [for (var i = 0; i < 7; i++) _days![i]!],
      );
      ref.invalidate(workingHoursProvider);
      if (!mounted) return;
      setState(() => _days = {for (final d in saved) d.weekday: d});
      showMessage(context, 'Horários salvos');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(workingHoursProvider);
    if (_days == null && value.hasValue) {
      _days = {for (final d in value.requireValue) d.weekday: d};
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Horário de trabalho')),
      body: AsyncBody<List<WorkingHour>>(
        value: value,
        onRetry: () => ref.invalidate(workingHoursProvider),
        builder: (_) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            const Text(
              'Clientes só conseguem agendar dentro desses horários.',
              style: TextStyle(color: AppTheme.muted, fontSize: 13),
            ),
            const SizedBox(height: 8),
            for (final weekday in _order) _row(_days![weekday] ?? WorkingHour(weekday: weekday)),
          ],
        ),
      ),
      bottomNavigationBar: _days == null
          ? null
          : BottomActions(children: [BusyButton(label: 'Salvar horários', busy: _busy, onPressed: _save)]),
    );
  }

  Widget _row(WorkingHour d) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        SizedBox(
          width: 76,
          child: Text(Fmt.weekdayNames[d.weekday], style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        Switch(
          value: d.isOpen,
          onChanged: (open) => setState(() => _days![d.weekday] = d.copyWith(open: open)),
        ),
        const Spacer(),
        if (d.isOpen) ...[
          _TimeButton(label: d.startTime!, onTap: () => _pickTime(d.weekday, start: true)),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('até')),
          _TimeButton(label: d.endTime!, onTap: () => _pickTime(d.weekday, start: false)),
        ] else
          const Text('Fechado', style: TextStyle(color: AppTheme.muted)),
      ],
    ),
  );
}

class _TimeButton extends StatelessWidget {
  const _TimeButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppTheme.fieldFill,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: const BorderSide(color: AppTheme.border),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    ),
  );
}
