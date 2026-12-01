import 'package:agendapro/core/api_client.dart';
import 'package:agendapro/core/auth_storage.dart';
import 'package:agendapro/features/auth/login_page.dart';
import 'package:agendapro/models/user.dart';
import 'package:agendapro/providers/session_provider.dart';
import 'package:agendapro/services/auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class FakeAuthService extends AuthService {
  FakeAuthService()
    : super(ApiClient(baseUrl: 'http://localhost', tokenGetter: () => null, onUnauthorized: () {}));

  final calls = <String>[];

  @override
  Future<Session> login(String email, String password) async {
    calls.add('$email:$password');
    if (password != 'demo123') throw ApiException('E-mail ou senha incorretos', statusCode: 401);
    return Session(
      token: 'jwt',
      user: AppUser(id: 'u1', role: UserRole.client, name: 'Marcos Lima', email: email, phone: '11900000004'),
    );
  }
}

void main() {
  late FakeAuthService auth;
  late MemoryAuthStorage storage;
  late ProviderContainer container;

  Future<void> pumpLogin(WidgetTester tester) async {
    auth = FakeAuthService();
    storage = MemoryAuthStorage();
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        authStorageProvider.overrideWithValue(storage),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LoginPage()),
      ),
    );
  }

  testWidgets('mostra os campos e valida antes de enviar', (tester) async {
    await pumpLogin(tester);

    expect(find.text('AgendaPro'), findsOneWidget);
    expect(find.text('E-mail'), findsOneWidget);
    expect(find.text('Senha'), findsOneWidget);
    expect(find.text('Criar conta'), findsOneWidget);

    await tester.tap(find.text('Entrar'));
    await tester.pump();

    expect(find.text('Informe o e-mail'), findsOneWidget);
    expect(find.text('Informe a senha'), findsOneWidget);
    expect(auth.calls, isEmpty);
  });

  testWidgets('login correto salva a sessão com o role', (tester) async {
    await pumpLogin(tester);

    await tester.enterText(find.byKey(const Key('login-email')), 'cliente@agendapro.com');
    await tester.enterText(find.byKey(const Key('login-password')), 'demo123');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(auth.calls, ['cliente@agendapro.com:demo123']);
    expect(container.read(sessionProvider)?.user.role, UserRole.client);
    expect(storage.session?.token, 'jwt');
  });

  testWidgets('erro da API aparece em SnackBar', (tester) async {
    await pumpLogin(tester);

    await tester.enterText(find.byKey(const Key('login-email')), 'cliente@agendapro.com');
    await tester.enterText(find.byKey(const Key('login-password')), 'errada');
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('E-mail ou senha incorretos'), findsOneWidget);
    expect(container.read(sessionProvider), isNull);
  });
}
