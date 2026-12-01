import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/user.dart';
import '../../providers/session_provider.dart';
import '../../widgets/common.dart';

/// A2 – Criar conta (Profissional ou Cliente).
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _profession = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  UserRole _role = UserRole.professional;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _profession, _phone, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final session = await ref
          .read(authServiceProvider)
          .register(
            role: _role,
            name: _name.text,
            email: _email.text,
            phone: Fmt.digits(_phone.text),
            password: _password.text,
            profession: _profession.text,
          );
      await ref.read(sessionProvider.notifier).signIn(session);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPro = _role == UserRole.professional;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Criar conta'),
        leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/login')),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            const FieldLabel('Você é:'),
            Row(
              children: [
                Expanded(
                  child: _RoleCard(
                    title: 'Profissional',
                    subtitle: 'Ofereço serviços',
                    selected: isPro,
                    onTap: () => setState(() => _role = UserRole.professional),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _RoleCard(
                    title: 'Cliente',
                    subtitle: 'Quero agendar',
                    selected: !isPro,
                    onTap: () => setState(() => _role = UserRole.client),
                  ),
                ),
              ],
            ),
            const FieldLabel('Nome completo'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'Seu nome'),
              validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Informe seu nome' : null,
            ),
            if (isPro) ...[
              const FieldLabel('Profissão / tipo de serviço'),
              TextFormField(
                controller: _profession,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Ex.: Barbeiro'),
                validator: (v) => isPro && (v?.trim().length ?? 0) < 2 ? 'Informe sua profissão' : null,
              ),
            ],
            const FieldLabel('Telefone (WhatsApp)'),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [PhoneInputFormatter()],
              decoration: const InputDecoration(hintText: '(11) 90000-0000'),
              validator: (v) => Fmt.digits(v ?? '').length < 10 ? 'Informe o telefone com DDD' : null,
            ),
            const FieldLabel('E-mail'),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(hintText: 'seuemail@exemplo.com'),
              validator: (v) => (v ?? '').contains('@') ? null : 'E-mail inválido',
            ),
            const FieldLabel('Senha'),
            TextFormField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(hintText: 'Mínimo 6 caracteres'),
              validator: (v) => (v ?? '').length < 6 ? 'A senha deve ter pelo menos 6 caracteres' : null,
            ),
            const SizedBox(height: 28),
            BusyButton(label: 'Criar conta', busy: _busy, onPressed: _submit),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Já tem conta?'),
                TextButton(
                  onPressed: () => context.go('/login'),
                  child: const Text(
                    'Entrar',
                    style: TextStyle(fontWeight: FontWeight.w700, decoration: TextDecoration.underline),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({required this.title, required this.subtitle, required this.selected, required this.onTap});

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? const Color(0xFFE9ECEF) : Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide(color: selected ? AppTheme.ink : AppTheme.border, width: selected ? 2 : 1),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
          ],
        ),
      ),
    ),
  );
}
