import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/appointment.dart';
import '../models/client.dart';
import '../models/dashboard.dart';
import '../models/professional.dart';
import '../models/service_item.dart';
import '../models/user.dart';
import '../models/working_hour.dart';
import 'session_provider.dart';

// ---------- Profissional ----------

/// Agenda de um dia (`yyyy-MM-dd`).
final agendaProvider = FutureProvider.autoDispose.family<List<Appointment>, String>(
  (ref, day) => ref.watch(professionalServiceProvider).appointments(from: day),
);

final appointmentProvider = FutureProvider.autoDispose.family<Appointment, String>(
  (ref, id) => ref.watch(professionalServiceProvider).appointment(id),
);

final servicesProvider = FutureProvider.autoDispose<List<ServiceItem>>(
  (ref) => ref.watch(professionalServiceProvider).services(),
);

final clientsProvider = FutureProvider.autoDispose.family<List<ClientSummary>, String>(
  (ref, search) => ref.watch(professionalServiceProvider).clients(search: search),
);

final clientDetailProvider = FutureProvider.autoDispose.family<ClientDetail, String>(
  (ref, id) => ref.watch(professionalServiceProvider).client(id),
);

final workingHoursProvider = FutureProvider.autoDispose<List<WorkingHour>>(
  (ref) => ref.watch(professionalServiceProvider).workingHours(),
);

/// Resumo de um mês (`yyyy-MM`).
final summaryProvider = FutureProvider.autoDispose.family<DashboardSummary, String>(
  (ref, month) => ref.watch(professionalServiceProvider).summary(month),
);

typedef SlotQuery = ({String? professionalId, String serviceId, String date});

/// Horários livres. Sem `professionalId` = do próprio profissional logado.
final slotsProvider = FutureProvider.autoDispose.family<List<Slot>, SlotQuery>((ref, q) {
  if (q.professionalId == null) {
    return ref.watch(professionalServiceProvider).availableSlots(date: q.date, serviceId: q.serviceId);
  }
  return ref
      .watch(bookingServiceProvider)
      .availableSlots(professionalId: q.professionalId!, date: q.date, serviceId: q.serviceId);
});

// ---------- Comum ----------

final meProvider = FutureProvider.autoDispose<AppUser>((ref) => ref.watch(authServiceProvider).me());

// ---------- Cliente ----------

typedef ProfessionalQuery = ({String search, String? profession});

final professionalsProvider = FutureProvider.autoDispose.family<List<ProfessionalSummary>, ProfessionalQuery>(
  (ref, q) => ref.watch(bookingServiceProvider).professionals(search: q.search, profession: q.profession),
);

final professionalPageProvider = FutureProvider.autoDispose.family<ProfessionalPage, String>(
  (ref, id) => ref.watch(bookingServiceProvider).professional(id),
);

/// `true` = próximos, `false` = histórico.
final myBookingsProvider = FutureProvider.autoDispose.family<List<Appointment>, bool>(
  (ref, upcoming) => ref.watch(bookingServiceProvider).myBookings(upcoming: upcoming),
);
