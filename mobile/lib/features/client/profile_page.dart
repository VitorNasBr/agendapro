import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/user.dart';
import '../../providers/data_providers.dart';
import '../../providers/session_provider.dart';
import '../../widgets/common.dart';

/// C6 – Meu perfil (editar dados e sair).
class ClientProfilePage extends ConsumerStatefulWidget {
  const ClientProfilePage({super.key});

  @override
  ConsumerState<ClientProfilePage> createState() => _ClientProfilePageState();
}

class _ClientProfilePageState extends ConsumerState<ClientProfilePage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  bool _prefilled = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  void _prefill(AppUser u) {
    if (_prefilled) return;
    _prefilled = true;
    _name.text = u.name;
    _phone.text = Fmt.phone(u.phone);
    _email.text = u.email;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final user = await ref.read(authServiceProvider).updateMe({
        'name': _name.text.trim(),
        'phone': Fmt.digits(_phone.text),
        'email': _email.text.trim(),
      });
      await ref.read(sessionProvider.notifier).updateUser(user);
      ref.invalidate(meProvider);
      if (mounted) showMessage(context, 'Dados atualizados');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    final ok = await confirmDialog(context, title: 'Sair da conta?', message: 'Você precisará entrar de novo.', confirmLabel: 'Sair');
    if (ok) await ref.read(sessionProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(meProvider);
    if (value.hasValue) _prefill(value.requireValue);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const TabHeader('Meu perfil'),
            Expanded(
              child: AsyncBody<AppUser>(
                value: value,
                onRetry: () => ref.invalidate(meProvider),
                builder: (user) => Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    children: [
                      Row(
                        children: [
                          InitialsAvatar(user.name, radius: 28),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                              const Text('Cliente', style: TextStyle(color: AppTheme.muted)),
                            ],
                          ),
                        ],
                      ),
                      const FieldLabel('Nome'),
                      TextFormField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Informe seu nome' : null,
                      ),
                      const FieldLabel('Telefone (WhatsApp)'),
                      TextFormField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [PhoneInputFormatter()],
                        validator: (v) => Fmt.digits(v ?? '').length < 10 ? 'Informe o telefone com DDD' : null,
                      ),
                      const FieldLabel('E-mail'),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => (v ?? '').contains('@') ? null : 'E-mail inválido',
                      ),
                      const SizedBox(height: 20),
                      BusyButton(label: 'Salvar alterações', busy: _busy, onPressed: _save),
                      const SizedBox(height: 10),
                      OutlinedButton(onPressed: () => comingSoon(context), child: const Text('Alterar senha')),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _signOut,
                        icon: const Icon(Icons.logout),
                        label: const Text('Sair da conta'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
