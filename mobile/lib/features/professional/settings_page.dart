import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../models/user.dart';
import '../../providers/data_providers.dart';
import '../../providers/session_provider.dart';
import '../../widgets/common.dart';

/// P8 – Ajustes: menu, link público e sair.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final ok = await confirmDialog(context, title: 'Sair da conta?', message: 'Você precisará entrar de novo.', confirmLabel: 'Sair');
    if (ok) await ref.read(sessionProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const TabHeader('Ajustes'),
            Expanded(
              child: AsyncBody<AppUser>(
                value: me,
                onRetry: () => ref.invalidate(meProvider),
                builder: (user) => RefreshList(
                  onRefresh: () => ref.refresh(meProvider.future),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            InitialsAvatar(user.businessName ?? user.name, radius: 26),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.businessName ?? user.name,
                                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                                  ),
                                  Text(
                                    [if (user.profession != null) user.profession!, user.email].join(' · '),
                                    style: const TextStyle(color: AppTheme.muted, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          _MenuItem(
                            icon: Icons.storefront_outlined,
                            title: 'Meu perfil público',
                            subtitle: 'Nome do negócio, endereço, foto',
                            onTap: () async {
                              await context.push('/pro/ajustes/perfil');
                              ref.invalidate(meProvider);
                            },
                          ),
                          const Divider(),
                          _MenuItem(
                            icon: Icons.content_cut,
                            title: 'Serviços',
                            subtitle: 'Nome, duração e preço',
                            onTap: () => context.push('/pro/ajustes/servicos'),
                          ),
                          const Divider(),
                          _MenuItem(
                            icon: Icons.schedule,
                            title: 'Horário de trabalho',
                            subtitle: 'Dias e horários de atendimento',
                            onTap: () => context.push('/pro/ajustes/horario'),
                          ),
                          const Divider(),
                          _MenuItem(
                            icon: Icons.lock_outline,
                            title: 'Alterar senha',
                            subtitle: 'Segurança da conta',
                            onTap: () => comingSoon(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Link para seus clientes', style: TextStyle(fontWeight: FontWeight.w700)),
                                  Text(
                                    'agendapro.app/${user.slug ?? ''}',
                                    style: const TextStyle(color: AppTheme.muted, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 38)),
                              onPressed: () => comingSoon(context),
                              child: const Text('Copiar'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: () => _signOut(context, ref),
                      icon: const Icon(Icons.logout),
                      label: const Text('Sair da conta'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: AppTheme.ink),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}
