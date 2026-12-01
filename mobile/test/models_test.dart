import 'package:agendapro/models/appointment.dart';
import 'package:agendapro/models/client.dart';
import 'package:agendapro/models/dashboard.dart';
import 'package:agendapro/models/professional.dart';
import 'package:agendapro/models/service_item.dart';
import 'package:agendapro/models/user.dart';
import 'package:agendapro/models/working_hour.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppUser lê o role e ida/volta em JSON', () {
    final json = {
      'id': 'u1',
      'role': 'PROFESSIONAL',
      'name': 'Vitor Barbosa',
      'email': 'demo@agendapro.com',
      'phone': '11900000100',
      'businessName': 'Barbearia do Vitor',
      'profession': 'Barbeiro',
      'slug': 'barbearia-do-vitor',
      'listed': true,
    };
    final user = AppUser.fromJson(json);
    expect(user.isProfessional, isTrue);
    expect(user.businessName, 'Barbearia do Vitor');
    expect(AppUser.fromJson(user.toJson()).role, UserRole.professional);
    expect(AppUser.fromJson({...json, 'role': 'CLIENT'}).isProfessional, isFalse);
  });

  test('Appointment lê relações, preço numérico, status e origem', () {
    final a = Appointment.fromJson({
      'id': 'a1',
      'startsAt': '2026-12-01T13:00:00.000Z',
      'endsAt': '2026-12-01T13:45:00.000Z',
      'price': 55,
      'status': 'FALTOU',
      'source': 'CLIENTE',
      'notes': null,
      'client': {'id': 'c1', 'name': 'Marcos Lima', 'phone': '11900000004', 'hasAccount': true},
      'service': {'id': 's1', 'name': 'Corte + barba', 'durationMinutes': 45},
      'professional': {'id': 'p1', 'name': 'Vitor', 'businessName': 'Barbearia do Vitor', 'phone': '11900000100'},
    });
    expect(a.price, 55.0);
    expect(a.status, AppointmentStatus.faltou);
    expect(a.status.label, 'Faltou');
    expect(a.fromClient, isTrue);
    expect(a.clientHasAccount, isTrue);
    expect(a.businessName, 'Barbearia do Vitor');
    expect(a.endsAt.difference(a.startsAt).inMinutes, 45);
    expect(a.startsAt.isUtc, isFalse);
    expect(a.startsAt.toUtc(), DateTime.utc(2026, 12, 1, 13));
  });

  test('cores dos status', () {
    expect(AppointmentStatus.agendado.color, isNot(AppointmentStatus.concluido.color));
    expect(parseStatus('CONCLUIDO'), AppointmentStatus.concluido);
    expect(AppointmentStatus.cancelado.api, 'CANCELADO');
  });

  test('ServiceItem, WorkingHour e Slot', () {
    final s = ServiceItem.fromJson({'id': 's', 'name': 'Corte', 'durationMinutes': 30, 'price': 35.5, 'active': false});
    expect(s.price, 35.5);
    expect(s.active, isFalse);

    final closed = WorkingHour.fromJson({'weekday': 0, 'startTime': null, 'endTime': null});
    expect(closed.isOpen, isFalse);
    expect(closed.copyWith(open: true).isOpen, isTrue);
    expect(closed.copyWith(open: true).toJson(), {'weekday': 0, 'startTime': '09:00', 'endTime': '18:00'});

    final slot = Slot.fromJson({'startsAt': '2026-12-02T12:00:00.000Z', 'time': '09:00'});
    expect(slot.startsAt.toUtc(), DateTime.utc(2026, 12, 2, 12));
  });

  test('ClientDetail lê contadores e histórico', () {
    final c = ClientDetail.fromJson({
      'id': 'c1',
      'name': 'Marcos Lima',
      'phone': '11900000004',
      'notes': 'Prefere máquina 2',
      'hasAccount': true,
      'stats': {'totalAppointments': 12, 'totalSpent': 540, 'noShows': 1},
      'history': [
        {
          'id': 'a1',
          'startsAt': '2026-11-24T13:00:00.000Z',
          'price': 35,
          'status': 'CONCLUIDO',
          'service': {'id': 's1', 'name': 'Corte'},
        },
      ],
    });
    expect(c.totalSpent, 540.0);
    expect(c.noShows, 1);
    expect(c.history.single.serviceName, 'Corte');
    expect(c.history.single.status, AppointmentStatus.concluido);

    final summary = ClientSummary.fromJson({
      'id': 'c1',
      'name': 'Marcos',
      'phone': '1',
      'hasAccount': false,
      'lastAppointmentAt': null,
    });
    expect(summary.lastAppointmentAt, isNull);
  });

  test('DashboardSummary e ProfessionalPage', () {
    final d = DashboardSummary.fromJson({
      'today': {
        'count': 5,
        'next': {'startsAt': '2026-12-01T13:00:00.000Z', 'clientName': 'Marcos Lima'},
      },
      'totals': {'revenue': 115.5, 'completed': 3, 'cancelled': 1, 'noShows': 1, 'noShowRate': 25},
      'weeks': [
        {'label': 'Sem 1', 'count': 8},
      ],
      'topServices': [
        {'name': 'Corte', 'count': 5},
      ],
    });
    expect(d.todayCount, 5);
    expect(d.nextClientName, 'Marcos Lima');
    expect(d.revenue, 115.5);
    expect(d.weeks.single.label, 'Sem 1');
    expect(d.topServices.single.count, 5);

    final p = ProfessionalPage.fromJson({
      'id': 'p1',
      'businessName': 'Barbearia do Vitor',
      'phone': '11900000100',
      'profession': 'Barbeiro',
      'address': null,
      'about': null,
      'workingHours': [
        {'weekday': 1, 'startTime': '09:00', 'endTime': '18:00'},
      ],
      'services': [
        {'id': 's1', 'name': 'Corte', 'durationMinutes': 30, 'price': 35},
      ],
    });
    expect(p.services.single.price, 35.0);
    expect(p.workingHours.single.isOpen, isTrue);
  });
}
