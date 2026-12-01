import '../core/api_client.dart';
import '../models/appointment.dart';
import '../models/client.dart';
import '../models/dashboard.dart';
import '../models/service_item.dart';
import '../models/working_hour.dart';

/// Chamadas da visão do profissional.
class ProfessionalService {
  ProfessionalService(this._api);

  final ApiClient _api;

  List<T> _list<T>(dynamic data, T Function(Map<String, dynamic>) parse) =>
      (data as List).map((e) => parse(e as Map<String, dynamic>)).toList();

  // Atendimentos
  Future<List<Appointment>> appointments({required String from, String? to}) async =>
      _list(await _api.get('/appointments', query: {'from': from, 'to': to ?? from}), Appointment.fromJson);

  Future<Appointment> appointment(String id) async =>
      Appointment.fromJson(await _api.get('/appointments/$id') as Map<String, dynamic>);

  Future<List<Slot>> availableSlots({required String date, required String serviceId}) async => _list(
    await _api.get('/appointments/available-slots', query: {'date': date, 'serviceId': serviceId}),
    Slot.fromJson,
  );

  Future<Appointment> createAppointment({
    required String clientId,
    required String serviceId,
    required DateTime startsAt,
    String? notes,
  }) async => Appointment.fromJson(
    await _api.post('/appointments', {
      'clientId': clientId,
      'serviceId': serviceId,
      'startsAt': startsAt.toUtc().toIso8601String(),
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    }) as Map<String, dynamic>,
  );

  Future<Appointment> setStatus(String id, AppointmentStatus status) async =>
      Appointment.fromJson(await _api.patch('/appointments/$id/status', {'status': status.api}) as Map<String, dynamic>);

  Future<Appointment> reschedule(String id, DateTime startsAt) async => Appointment.fromJson(
    await _api.put('/appointments/$id', {'startsAt': startsAt.toUtc().toIso8601String()}) as Map<String, dynamic>,
  );

  // Serviços
  Future<List<ServiceItem>> services() async => _list(await _api.get('/services'), ServiceItem.fromJson);

  Future<ServiceItem> saveService({
    String? id,
    required String name,
    required int durationMinutes,
    required double price,
    required bool active,
  }) async {
    final body = {'name': name.trim(), 'durationMinutes': durationMinutes, 'price': price, 'active': active};
    final data = id == null ? await _api.post('/services', body) : await _api.put('/services/$id', body);
    return ServiceItem.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deactivateService(String id) => _api.delete('/services/$id');

  // Clientes
  Future<List<ClientSummary>> clients({String? search}) async =>
      _list(await _api.get('/clients', query: {'search': search}), ClientSummary.fromJson);

  Future<ClientDetail> client(String id) async =>
      ClientDetail.fromJson(await _api.get('/clients/$id') as Map<String, dynamic>);

  Future<String> saveClient({String? id, required String name, required String phone, String? notes}) async {
    final body = {'name': name.trim(), 'phone': phone, 'notes': notes?.trim() ?? ''};
    final data = id == null ? await _api.post('/clients', body) : await _api.put('/clients/$id', body);
    return (data as Map<String, dynamic>)['id'] as String;
  }

  Future<void> deleteClient(String id) => _api.delete('/clients/$id');

  // Horário de trabalho
  Future<List<WorkingHour>> workingHours() async => _list(await _api.get('/working-hours'), WorkingHour.fromJson);

  Future<List<WorkingHour>> saveWorkingHours(List<WorkingHour> days) async => _list(
    await _api.put('/working-hours', {'days': days.map((d) => d.toJson()).toList()}),
    WorkingHour.fromJson,
  );

  // Resumo
  Future<DashboardSummary> summary(String month) async =>
      DashboardSummary.fromJson(await _api.get('/dashboard/summary', query: {'month': month}) as Map<String, dynamic>);
}
