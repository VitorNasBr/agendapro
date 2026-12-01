import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/user.dart';
import '../../providers/data_providers.dart';
import '../../providers/session_provider.dart';
import '../../widgets/common.dart';

/// P12 – Meu perfil público (dados do negócio).
class PublicProfilePage extends ConsumerStatefulWidget {
  const PublicProfilePage({super.key});

  @override
  ConsumerState<PublicProfilePage> createState() => _PublicProfilePageState();
}

class _PublicProfilePageState extends ConsumerState<PublicProfilePage> {
  final _form = GlobalKey<FormState>();
  final _business = TextEditingController();
  final _profession = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _about = TextEditingController();
  bool _listed = true;
  bool _prefilled = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_business, _profession, _phone, _address, _about]) {
      c.dispose();
    }
    super.dispose();
  }

  void _prefill(AppUser u) {
    if (_prefilled) return;
    _prefilled = true;
    _business.text = u.businessName ?? u.name;
    _profession.text = u.profession ?? '';
    _phone.text = Fmt.phone(u.phone);
    _address.text = u.address ?? '';
    _about.text = u.about ?? '';
    _listed = u.listed;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final user = await ref.read(authServiceProvider).updateMe({
        'businessName': _business.text.trim(),
        'profession': _profession.text.trim(),
        'phone': Fmt.digits(_phone.text),
        'address': _address.text.trim(),
        'about': _about.text.trim(),
        'listed': _listed,
      });
      await ref.read(sessionProvider.notifier).updateUser(user);
      ref.invalidate(meProvider);
      if (mounted) showMessage(context, 'Perfil salvo');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(meProvider);
    if (value.hasValue) _prefill(value.requireValue);
    return Scaffold(
      appBar: AppBar(title: const Text('Meu perfil público')),
      body: AsyncBody<AppUser>(
        value: value,
        onRetry: () => ref.invalidate(meProvider),
        builder: (user) => Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              Row(
                children: [
                  InitialsAvatar(_business.text.isEmpty ? user.name : _business.text, radius: 30),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: () => comingSoon(context),
                    child: const Text('Trocar foto', style: TextStyle(decoration: TextDecoration.underline)),
                  ),
                ],
              ),
              const FieldLabel('Nome do negócio *'),
              TextFormField(
                controller: _business,
                textCapitalization: TextCapitalization.words,
                validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Informe o nome do negócio' : null,
              ),
              const FieldLabel('Profissão *'),
              TextFormField(
                controller: _profession,
                textCapitalization: TextCapitalization.sentences,
                validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Informe a profissão' : null,
              ),
              const FieldLabel('Telefone (WhatsApp) *'),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                inputFormatters: [PhoneInputFormatter()],
                validator: (v) => Fmt.digits(v ?? '').length < 10 ? 'Informe o telefone com DDD' : null,
              ),
              const FieldLabel('Endereço'),
              TextFormField(
                controller: _address,
                decoration: const InputDecoration(hintText: 'Rua, número, bairro, cidade'),
              ),
              const FieldLabel('Sobre'),
              TextFormField(
                controller: _about,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(hintText: 'Conte um pouco sobre seu trabalho'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Aparecer na busca', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Clientes podem te encontrar no app', style: TextStyle(color: AppTheme.muted)),
                value: _listed,
                onChanged: (v) => setState(() => _listed = v),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: value.hasValue
          ? BottomActions(children: [BusyButton(label: 'Salvar perfil', busy: _busy, onPressed: _save)])
          : null,
    );
  }
}
