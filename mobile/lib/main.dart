import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'core/auth_storage.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'providers/session_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  Intl.defaultLocale = 'pt_BR';

  final storage = SecureAuthStorage();
  final session = await storage.read();

  runApp(
    ProviderScope(
      // Sem novas tentativas automáticas: o erro aparece com o botão "Tentar novamente".
      retry: (retryCount, error) => null,
      overrides: [
        authStorageProvider.overrideWithValue(storage),
        initialSessionProvider.overrideWithValue(session),
      ],
      child: const AgendaProApp(),
    ),
  );
}

class AgendaProApp extends ConsumerWidget {
  const AgendaProApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'AgendaPro',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: ref.watch(routerProvider),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
