import 'appointment.dart';

/// Cliente na carteira do profissional (item da lista).
class ClientSummary {
  const ClientSummary({
    required this.id,
    required this.name,
    required this.phone,
    this.notes,
    this.hasAccount = false,
    this.lastAppointmentAt,
  });

  final String id;
  final String name;
  final String phone;
  final String? notes;
  final bool hasAccount;
  final DateTime? lastAppointmentAt;

  factory ClientSummary.fromJson(Map<String, dynamic> json) => ClientSummary(
    id: json['id'] as String,
    name: json['name'] as String,
    phone: json['phone'] as String,
    notes: json['notes'] as String?,
    hasAccount: json['hasAccount'] as bool? ?? false,
    lastAppointmentAt: json['lastAppointmentAt'] == null
        ? null
        : DateTime.parse(json['lastAppointmentAt'] as String).toLocal(),
  );
}

class ClientHistoryItem {
  const ClientHistoryItem({
    required this.id,
    required this.startsAt,
    required this.price,
    required this.status,
    required this.serviceName,
  });

  final String id;
  final DateTime startsAt;
  final double price;
  final AppointmentStatus status;
  final String serviceName;

  factory ClientHistoryItem.fromJson(Map<String, dynamic> json) => ClientHistoryItem(
    id: json['id'] as String,
    startsAt: DateTime.parse(json['startsAt'] as String).toLocal(),
    price: (json['price'] as num).toDouble(),
    status: parseStatus(json['status'] as String),
    serviceName: (json['service'] as Map<String, dynamic>)['name'] as String,
  );
}

class ClientDetail {
  const ClientDetail({
    required this.id,
    required this.name,
    required this.phone,
    required this.hasAccount,
    required this.totalAppointments,
    required this.totalSpent,
    required this.noShows,
    required this.history,
    this.notes,
  });

  final String id;
  final String name;
  final String phone;
  final String? notes;
  final bool hasAccount;
  final int totalAppointments;
  final double totalSpent;
  final int noShows;
  final List<ClientHistoryItem> history;

  factory ClientDetail.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'] as Map<String, dynamic>;
    return ClientDetail(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String,
      notes: json['notes'] as String?,
      hasAccount: json['hasAccount'] as bool? ?? false,
      totalAppointments: (stats['totalAppointments'] as num).toInt(),
      totalSpent: (stats['totalSpent'] as num).toDouble(),
      noShows: (stats['noShows'] as num).toInt(),
      history: (json['history'] as List)
          .map((e) => ClientHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
