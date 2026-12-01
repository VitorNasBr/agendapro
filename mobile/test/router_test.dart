import 'package:agendapro/core/auth_storage.dart';
import 'package:agendapro/core/router.dart';
import 'package:agendapro/models/user.dart';
import 'package:flutter_test/flutter_test.dart';

Session _session(UserRole role) => Session(
  token: 'token',
  user: AppUser(id: 'u', role: role, name: 'Teste', email: 't@t.com', phone: '11999999999'),
);

void main() {
  group('redirect por token e role', () {
    test('sem token vai para /login, exceto login e cadastro', () {
      expect(redirectFor('/pro/agenda', null), '/login');
      expect(redirectFor('/cli/inicio', null), '/login');
      expect(redirectFor('/login', null), isNull);
      expect(redirectFor('/cadastro', null), isNull);
    });

    test('profissional vai para /pro/agenda e não entra na visão do cliente', () {
      final pro = _session(UserRole.professional);
      expect(redirectFor('/login', pro), proHome);
      expect(redirectFor('/', pro), proHome);
      expect(redirectFor('/cli/inicio', pro), proHome);
      expect(redirectFor('/pro/clientes', pro), isNull);
      expect(redirectFor('/pro/agenda/novo', pro), isNull);
    });

    test('cliente vai para /cli/inicio e não entra na visão do profissional', () {
      final client = _session(UserRole.client);
      expect(redirectFor('/login', client), clientHome);
      expect(redirectFor('/cadastro', client), clientHome);
      expect(redirectFor('/pro/agenda', client), clientHome);
      expect(redirectFor('/cli/agendamentos', client), isNull);
    });
  });
}
