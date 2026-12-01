import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';

import '../core/formatters.dart';
import '../core/theme.dart';

/// Faixa da semana (table_calendar no formato semanal) com mês e setas, como no protótipo.
class WeekStrip extends StatefulWidget {
  const WeekStrip({
    super.key,
    required this.selected,
    required this.onSelected,
    this.firstDay,
    this.lastDay,
    this.isEnabled,
  });

  final DateTime selected;
  final ValueChanged<DateTime> onSelected;
  final DateTime? firstDay;
  final DateTime? lastDay;
  final bool Function(DateTime day)? isEnabled;

  @override
  State<WeekStrip> createState() => _WeekStripState();
}

class _WeekStripState extends State<WeekStrip> {
  late DateTime _focused = widget.selected;

  @override
  void didUpdateWidget(covariant WeekStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!isSameDay(oldWidget.selected, widget.selected)) _focused = widget.selected;
  }

  @override
  Widget build(BuildContext context) {
    final first = widget.firstDay ?? DateTime(2020);
    final last = widget.lastDay ?? DateTime(2035);
    return TableCalendar<void>(
      locale: 'pt_BR',
      firstDay: first,
      lastDay: last,
      focusedDay: _focused.isBefore(first) ? first : _focused,
      currentDay: DateTime.now(),
      calendarFormat: CalendarFormat.week,
      availableCalendarFormats: const {CalendarFormat.week: 'Semana'},
      startingDayOfWeek: StartingDayOfWeek.monday,
      daysOfWeekVisible: false,
      rowHeight: 74,
      selectedDayPredicate: (d) => isSameDay(d, widget.selected),
      enabledDayPredicate: widget.isEnabled,
      onDaySelected: (selected, focused) {
        setState(() => _focused = focused);
        widget.onSelected(DateTime(selected.year, selected.month, selected.day));
      },
      onPageChanged: (focused) => setState(() => _focused = focused),
      headerStyle: HeaderStyle(
        titleCentered: true,
        formatButtonVisible: false,
        titleTextFormatter: (date, _) => Fmt.monthYear(date),
        titleTextStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.ink),
        leftChevronIcon: const Icon(Icons.chevron_left, color: AppTheme.ink),
        rightChevronIcon: const Icon(Icons.chevron_right, color: AppTheme.ink),
        headerPadding: const EdgeInsets.only(bottom: 4),
      ),
      calendarBuilders: CalendarBuilders(
        defaultBuilder: (context, day, _) => _DayChip(day: day),
        todayBuilder: (context, day, _) => _DayChip(day: day, today: true),
        selectedBuilder: (context, day, _) => _DayChip(day: day, selected: true),
        disabledBuilder: (context, day, _) => _DayChip(day: day, disabled: true),
        outsideBuilder: (context, day, _) => _DayChip(day: day),
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.day, this.selected = false, this.today = false, this.disabled = false});

  final DateTime day;
  final bool selected;
  final bool today;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : (disabled ? const Color(0xFFB8BDC1) : AppTheme.ink);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
      decoration: BoxDecoration(
        color: selected ? AppTheme.ink : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: selected ? AppTheme.ink : (today ? AppTheme.ink : AppTheme.border)),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(Fmt.weekdayShort(day), style: TextStyle(fontSize: 12, color: fg)),
          Text('${day.day}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: fg)),
        ],
      ),
    );
  }
}
