import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/client.dart';
import '../../providers/data_providers.dart';
import '../../providers/session_provider.dart';
import '../../widgets/common.dart';

/// P6 – Novo/editar cliente. Ao salvar, devolve o id do cliente para a tela anterior.
class ClientFormPage extends ConsumerStatefulWidget {
  const ClientFormPage({super.key, this.clientId});

  final String? clientId;

  @override
  ConsumerState<ClientFormPage> createState() => _ClientFormPageState();
}

class _ClientFormPageState extends ConsumerState<ClientFormPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _notes = TextEditingController();
  bool _prefilled = false;
  bool _busy = false;

  bool get _editing => widget.clientId != null;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _prefill(ClientDetail c) {
    if (_prefilled) return;
    _prefilled = true;
    _name.text = c.name;
    _phone.text = Fmt.phone(c.phone);
    _notes.text = c.notes ?? '';
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final id = await ref
          .read(professionalServiceProvider)
          .saveClient(id: widget.clientId, name: _name.text, phone: Fmt.digits(_phone.text), notes: _notes.text);
      ref.invalidate(clientsProvider);
      if (!mounted) return;
      showMessage(context, _editing ? 'Cliente atualizado' : 'Cliente cadastrado');
      Navigator.of(context).pop(id);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(
      context,
      title: 'Excluir cliente?',
      message: 'O cliente e todo o histórico de atendimentos dele serão apagados.',
      confirmLabel: 'Excluir',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(professionalServiceProvider).deleteClient(widget.clientId!);
      ref.invalidate(clientsProvider);
      ref.invalidate(agendaProvider);
      if (!mounted) return;
      showMessage(context, 'Cliente excluído');
      context.go('/pro/clientes');
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_editing) {
      final value = ref.watch(clientDetailProvider(widget.clientId!));
      if (!value.hasValue) {
        return Scaffold(
          appBar: AppBar(title: const Text('Editar cliente')),
          body: AsyncBody<ClientDetail>(
            value: value,
            onRetry: () => ref.invalidate(clientDetailProvider(widget.clientId!)),
            builder: (_) => const SizedBox.shrink(),
          ),
        );
      }
      _prefill(value.requireValue);
    }

    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Editar cliente' : 'Novo cliente')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            const FieldLabel('Nome *'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'Nome do cliente'),
              validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Informe o nome' : null,
            ),
            const FieldLabel('Telefone (WhatsApp) *'),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [PhoneInputFormatter()],
              decoration: const InputDecoration(hintText: '(11) 90000-0000'),
              validator: (v) => Fmt.digits(v ?? '').length < 10 ? 'Informe o telefone com DDD' : null,
            ),
            const FieldLabel('Observações'),
            TextFormField(
              controller: _notes,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'Preferências, alergias a produtos, etc.'),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.border),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, size: 18, color: AppTheme.muted),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Se o cliente criar conta no app com o mesmo telefone, o histórico é ligado automaticamente.',
                      style: TextStyle(color: AppTheme.muted, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            if (_editing) ...[
              const SizedBox(height: 24),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: const Color(0xFFB3261E)),
                onPressed: _busy ? null : _delete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Excluir cliente'),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: BottomActions(children: [BusyButton(label: 'Salvar cliente', busy: _busy, onPressed: _save)]),
    );
  }
}
