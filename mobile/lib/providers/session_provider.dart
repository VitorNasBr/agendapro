import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/auth_storage.dart';
import '../core/config.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../services/professional_service.dart';

/// Substituídos no `main` (e nos testes).
final authStorageProvider = Provider<AuthStorage>((ref) => MemoryAuthStorage());
final initialSessionProvider = Provider<Session?>((ref) => null);

class SessionNotifier extends Notifier<Session?> {
  @override
  Session? build() => ref.read(initialSessionProvider);

  Future<void> signIn(Session session) async {
    await ref.read(authStorageProvider).write(session);
    state = session;
  }

  Future<void> updateUser(AppUser user) async {
    final current = state;
    if (current == null) return;
    await signIn(Session(token: current.token, user: user));
  }

  Future<void> signOut() async {
    await ref.read(authStorageProvider).clear();
    state = null;
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, Session?>(SessionNotifier.new);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    baseUrl: apiUrl,
    tokenGetter: () => ref.read(sessionProvider)?.token,
    onUnauthorized: () => ref.read(sessionProvider.notifier).signOut(),
  ),
);

final authServiceProvider = Provider<AuthService>((ref) => AuthService(ref.watch(apiClientProvider)));

final professionalServiceProvider = Provider<ProfessionalService>(
  (ref) => ProfessionalService(ref.watch(apiClientProvider)),
);

final bookingServiceProvider = Provider<BookingService>((ref) => BookingService(ref.watch(apiClientProvider)));
