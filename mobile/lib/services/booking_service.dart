import '../core/api_client.dart';
import '../models/appointment.dart';
import '../models/professional.dart';

/// Chamadas da visão do cliente.
class BookingService {
  BookingService(this._api);

  final ApiClient _api;

  Future<List<ProfessionalSummary>> professionals({String? search, String? profession}) async {
    final data = await _api.get('/public/professionals', query: {'search': search, 'profession': profession});
    return (data as List).map((e) => ProfessionalSummary.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ProfessionalPage> professional(String id) async =>
      ProfessionalPage.fromJson(await _api.get('/public/professionals/$id') as Map<String, dynamic>);

  Future<List<Slot>> availableSlots({
    required String professionalId,
    required String date,
    required String serviceId,
  }) async {
    final data = await _api.get(
      '/public/professionals/$professionalId/available-slots',
      query: {'date': date, 'serviceId': serviceId},
    );
    return (data as List).map((e) => Slot.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Appointment> book({
    required String professionalId,
    required String serviceId,
    required DateTime startsAt,
  }) async => Appointment.fromJson(
    await _api.post('/bookings', {
      'professionalId': professionalId,
      'serviceId': serviceId,
      'startsAt': startsAt.toUtc().toIso8601String(),
    }) as Map<String, dynamic>,
  );

  Future<List<Appointment>> myBookings({required bool upcoming}) async {
    final data = await _api.get('/me/bookings', query: {'upcoming': upcoming.toString()});
    return (data as List).map((e) => Appointment.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> cancel(String id) => _api.patch('/bookings/$id/cancel');
}
