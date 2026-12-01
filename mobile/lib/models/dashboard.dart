class DashboardSummary {
  const DashboardSummary({
    required this.todayCount,
    required this.revenue,
    required this.completed,
    required this.cancelled,
    required this.noShows,
    required this.noShowRate,
    required this.weeks,
    required this.topServices,
    this.nextAt,
    this.nextClientName,
  });

  final int todayCount;
  final DateTime? nextAt;
  final String? nextClientName;
  final double revenue;
  final int completed;
  final int cancelled;
  final int noShows;
  final int noShowRate;
  final List<({String label, int count})> weeks;
  final List<({String name, int count})> topServices;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final today = json['today'] as Map<String, dynamic>;
    final next = today['next'] as Map<String, dynamic>?;
    final totals = json['totals'] as Map<String, dynamic>;
    return DashboardSummary(
      todayCount: (today['count'] as num).toInt(),
      nextAt: next == null ? null : DateTime.parse(next['startsAt'] as String).toLocal(),
      nextClientName: next?['clientName'] as String?,
      revenue: (totals['revenue'] as num).toDouble(),
      completed: (totals['completed'] as num).toInt(),
      cancelled: (totals['cancelled'] as num).toInt(),
      noShows: (totals['noShows'] as num).toInt(),
      noShowRate: (totals['noShowRate'] as num).toInt(),
      weeks: (json['weeks'] as List)
          .map((w) => (label: w['label'] as String, count: (w['count'] as num).toInt()))
          .toList(),
      topServices: (json['topServices'] as List)
          .map((s) => (name: s['name'] as String, count: (s['count'] as num).toInt()))
          .toList(),
    );
  }
}
