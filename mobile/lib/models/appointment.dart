import 'package:material_ui/material_ui.dart';

enum AppointmentStatus { agendado, concluido, cancelado, faltou }

extension AppointmentStatusX on AppointmentStatus {
  String get api => name.toUpperCase();

  String get label => switch (this) {
    AppointmentStatus.agendado => 'Agendado',
    AppointmentStatus.concluido => 'Concluído',
    AppointmentStatus.cancelado => 'Cancelado',
    AppointmentStatus.faltou => 'Faltou',
  };

  /// Agendado = azul, concluído = verde, cancelado = cinza, faltou = vermelho.
  Color get color => switch (this) {
    AppointmentStatus.agendado => const Color(0xFF1E6FD9),
    AppointmentStatus.concluido => const Color(0xFF1E8E4E),
    AppointmentStatus.cancelado => const Color(0xFF757575),
    AppointmentStatus.faltou => const Color(0xFFD32F2F),
  };
}

AppointmentStatus parseStatus(String value) =>
    AppointmentStatus.values.firstWhere((s) => s.api == value, orElse: () => AppointmentStatus.agendado);

class Appointment {
  const Appointment({
    required this.id,
    required this.startsAt,
    required this.endsAt,
    required this.price,
    required this.status,
    required this.fromClient,
    required this.clientId,
    required this.clientName,
    required this.clientPhone,
    required this.clientHasAccount,
    required this.serviceId,
    required this.serviceName,
    required this.durationMinutes,
    required this.professionalId,
    required this.businessName,
    required this.professionalPhone,
    this.address,
    this.notes,
  });

  final String id;
  final DateTime startsAt;
  final DateTime endsAt;
  final double price;
  final AppointmentStatus status;

  /// true quando o próprio cliente agendou pelo app.
  final bool fromClient;
  final String clientId;
  final String clientName;
  final String clientPhone;
  final bool clientHasAccount;
  final String serviceId;
  final String serviceName;
  final int durationMinutes;
  final String professionalId;
  final String businessName;
  final String professionalPhone;
  final String? address;
  final String? notes;

  bool get isScheduled => status == AppointmentStatus.agendado;

  factory Appointment.fromJson(Map<String, dynamic> json) {
    final client = json['client'] as Map<String, dynamic>;
    final service = json['service'] as Map<String, dynamic>;
    final pro = json['professional'] as Map<String, dynamic>;
    return Appointment(
      id: json['id'] as String,
      startsAt: DateTime.parse(json['startsAt'] as String).toLocal(),
      endsAt: DateTime.parse(json['endsAt'] as String).toLocal(),
      price: (json['price'] as num).toDouble(),
      status: parseStatus(json['status'] as String),
      fromClient: json['source'] == 'CLIENTE',
      clientId: client['id'] as String,
      clientName: client['name'] as String,
      clientPhone: client['phone'] as String,
      clientHasAccount: client['hasAccount'] as bool? ?? false,
      serviceId: service['id'] as String,
      serviceName: service['name'] as String,
      durationMinutes: (service['durationMinutes'] as num).toInt(),
      professionalId: pro['id'] as String,
      businessName: (pro['businessName'] ?? pro['name']) as String,
      professionalPhone: pro['phone'] as String,
      address: pro['address'] as String?,
      notes: json['notes'] as String?,
    );
  }
}

/// Horário livre devolvido pela API.
class Slot {
  const Slot(this.startsAt);

  final DateTime startsAt;

  factory Slot.fromJson(Map<String, dynamic> json) => Slot(DateTime.parse(json['startsAt'] as String).toLocal());
}
