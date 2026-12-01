import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/login_page.dart';
import '../features/auth/register_page.dart';
import '../features/client/booking_page.dart';
import '../features/client/booking_success_page.dart';
import '../features/client/home_page.dart';
import '../features/client/my_bookings_page.dart';
import '../features/client/professional_page.dart';
import '../features/client/profile_page.dart';
import '../features/professional/agenda_page.dart';
import '../features/professional/appointment_detail_page.dart';
import '../features/professional/client_detail_page.dart';
import '../features/professional/client_form_page.dart';
import '../features/professional/clients_page.dart';
import '../features/professional/new_appointment_page.dart';
import '../features/professional/profile_page.dart';
import '../features/professional/service_form_page.dart';
import '../features/professional/services_page.dart';
import '../features/professional/settings_page.dart';
import '../features/professional/summary_page.dart';
import '../features/professional/working_hours_page.dart';
import '../models/appointment.dart';
import '../providers/session_provider.dart';
import 'auth_storage.dart';

const proHome = '/pro/agenda';
const clientHome = '/cli/inicio';
const _publicPaths = {'/login', '/cadastro'};

/// Decide para onde ir: sem token → /login; profissional → /pro/...; cliente → /cli/...
String? redirectFor(String location, Session? session) {
  final isPublic = _publicPaths.contains(location);
  if (session == null) return isPublic ? null : '/login';

  final home = session.isProfessional ? proHome : clientHome;
  if (isPublic || location == '/' || location.isEmpty) return home;
  if (session.isProfessional && location.startsWith('/cli')) return home;
  if (!session.isProfessional && location.startsWith('/pro')) return home;
  if (!location.startsWith('/pro') && !location.startsWith('/cli')) return home;
  return null;
}

final rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  GoRoute page(String path, Widget Function(GoRouterState s) build, {List<RouteBase> routes = const []}) =>
      GoRoute(
        path: path,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => build(state),
        routes: routes,
      );

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (context, state) => redirectFor(state.uri.path, ref.read(sessionProvider)),
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      GoRoute(path: '/cadastro', builder: (context, state) => const RegisterPage()),

      // Visão do profissional
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => NavShell(shell: shell, destinations: _proDestinations),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/pro/agenda',
                builder: (context, state) => const AgendaPage(),
                routes: [
                  page('novo', (s) => NewAppointmentPage(initialClientId: s.uri.queryParameters['clienteId'])),
                  page(':id', (s) => AppointmentDetailPage(id: s.pathParameters['id']!)),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/pro/clientes',
                builder: (context, state) => const ClientsPage(),
                routes: [
                  page('novo', (s) => const ClientFormPage()),
                  page(
                    ':id',
                    (s) => ClientDetailPage(id: s.pathParameters['id']!),
                    routes: [page('editar', (s) => ClientFormPage(clientId: s.pathParameters['id']))],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/pro/resumo', builder: (context, state) => const SummaryPage())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/pro/ajustes',
                builder: (context, state) => const SettingsPage(),
                routes: [
                  page(
                    'servicos',
                    (s) => const ServicesPage(),
                    routes: [
                      page('novo', (s) => const ServiceFormPage()),
                      page(':id', (s) => ServiceFormPage(serviceId: s.pathParameters['id'])),
                    ],
                  ),
                  page('horario', (s) => const WorkingHoursPage()),
                  page('perfil', (s) => const PublicProfilePage()),
                ],
              ),
            ],
          ),
        ],
      ),

      // Visão do cliente
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => NavShell(shell: shell, destinations: _clientDestinations),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/cli/inicio',
                builder: (context, state) => const ClientHomePage(),
                routes: [
                  page(
                    'profissional/:id',
                    (s) => ProfessionalScreen(id: s.pathParameters['id']!),
                    routes: [
                      page(
                        'agendar',
                        (s) => BookingPage(
                          professionalId: s.pathParameters['id']!,
                          initialServiceId: s.uri.queryParameters['servico'],
                        ),
                      ),
                    ],
                  ),
                  page('confirmado', (s) => BookingSuccessPage(appointment: s.extra as Appointment?)),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/cli/agendamentos', builder: (context, state) => const MyBookingsPage())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/cli/perfil', builder: (context, state) => const ClientProfilePage())],
          ),
        ],
      ),
    ],
  );
});

const _proDestinations = [
  NavigationDestination(icon: Icon(Icons.calendar_today_outlined), selectedIcon: Icon(Icons.calendar_today), label: 'Agenda'),
  NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Clientes'),
  NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Resumo'),
  NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Ajustes'),
];

const _clientDestinations = [
  NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Início'),
  NavigationDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note), label: 'Agendamentos'),
  NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Perfil'),
];

/// Estrutura com a barra de navegação inferior.
class NavShell extends StatelessWidget {
  const NavShell({super.key, required this.shell, required this.destinations});

  final StatefulNavigationShell shell;
  final List<NavigationDestination> destinations;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: shell,
    bottomNavigationBar: NavigationBar(
      selectedIndex: shell.currentIndex,
      destinations: destinations,
      onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
    ),
  );
}
