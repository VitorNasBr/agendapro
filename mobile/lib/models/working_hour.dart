import '../core/formatters.dart';

/// Horário de um dia da semana (0 = domingo). Sem início/fim = fechado.
class WorkingHour {
  const WorkingHour({required this.weekday, this.startTime, this.endTime});

  final int weekday;
  final String? startTime;
  final String? endTime;

  bool get isOpen => startTime != null && endTime != null;

  WorkingHour copyWith({String? startTime, String? endTime, bool? open}) {
    if (open == false) return WorkingHour(weekday: weekday);
    return WorkingHour(
      weekday: weekday,
      startTime: startTime ?? this.startTime ?? '09:00',
      endTime: endTime ?? this.endTime ?? '18:00',
    );
  }

  factory WorkingHour.fromJson(Map<String, dynamic> json) => WorkingHour(
    weekday: (json['weekday'] as num).toInt(),
    startTime: json['startTime'] as String?,
    endTime: json['endTime'] as String?,
  );

  Map<String, dynamic> toJson() => {'weekday': weekday, 'startTime': startTime, 'endTime': endTime};
}

/// Resumo legível: "Seg–Sex 09:00–18:00 · Sáb 08:00–14:00".
String summarizeWorkingHours(List<WorkingHour> hours) {
  // Ordem segunda → domingo, agrupando dias seguidos com o mesmo horário.
  final ordered = [1, 2, 3, 4, 5, 6, 0]
      .map((d) => hours.firstWhere((h) => h.weekday == d, orElse: () => WorkingHour(weekday: d)))
      .toList();
  final groups = <List<WorkingHour>>[];
  for (final h in ordered) {
    if (!h.isOpen) continue;
    final last = groups.isEmpty ? null : groups.last.last;
    final consecutive = last != null && ordered.indexOf(last) == ordered.indexOf(h) - 1;
    if (consecutive && last.startTime == h.startTime && last.endTime == h.endTime) {
      groups.last.add(h);
    } else {
      groups.add([h]);
    }
  }
  if (groups.isEmpty) return 'Sem horário de atendimento';
  return groups.map((g) {
    final first = Fmt.weekdayShortByIndex(g.first.weekday);
    final days = g.length == 1 ? first : '$first–${Fmt.weekdayShortByIndex(g.last.weekday)}';
    return '$days ${g.first.startTime}–${g.first.endTime}';
  }).join(' · ');
}
