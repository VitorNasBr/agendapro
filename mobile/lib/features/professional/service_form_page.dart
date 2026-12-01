import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/service_item.dart';
import '../../providers/data_providers.dart';
import '../../providers/session_provider.dart';
import '../../widgets/common.dart';

/// P10 – Cadastro/edição de serviço.
class ServiceFormPage extends ConsumerStatefulWidget {
  const ServiceFormPage({super.key, this.serviceId});

  final String? serviceId;

  @override
  ConsumerState<ServiceFormPage> createState() => _ServiceFormPageState();
}

class _ServiceFormPageState extends ConsumerState<ServiceFormPage> {
  static const _durations = [15, 30, 45, 60, 90, 120, 180];

  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _otherDuration = TextEditingController();
  int? _duration = 30;
  bool _other = false;
  bool _active = true;
  bool _prefilled = false;
  bool _busy = false;

  bool get _editing => widget.serviceId != null;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _otherDuration.dispose();
    super.dispose();
  }

  void _prefill(ServiceItem s) {
    if (_prefilled) return;
    _prefilled = true;
    _name.text = s.name;
    _price.text = s.price.toStringAsFixed(2).replaceAll('.', ',');
    _active = s.active;
    if (_durations.contains(s.durationMinutes)) {
      _duration = s.durationMinutes;
    } else {
      _other = true;
      _duration = null;
      _otherDuration.text = '${s.durationMinutes}';
    }
  }

  double? get _parsedPrice => double.tryParse(_price.text.trim().replaceAll('.', '').replaceAll(',', '.'));

  int? get _minutes => _other ? int.tryParse(_otherDuration.text.trim()) : _duration;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(professionalServiceProvider)
          .saveService(
            id: widget.serviceId,
            name: _name.text,
            durationMinutes: _minutes!,
            price: _parsedPrice!,
            active: _active,
          );
      ref.invalidate(servicesProvider);
      if (!mounted) return;
      showMessage(context, 'Serviço salvo');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deactivate() async {
    final ok = await confirmDialog(
      context,
      title: 'Desativar serviço?',
      message: 'Ele deixa de aparecer para os clientes. O histórico continua salvo.',
      confirmLabel: 'Desativar',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(professionalServiceProvider).deactivateService(widget.serviceId!);
      ref.invalidate(servicesProvider);
      if (!mounted) return;
      showMessage(context, 'Serviço desativado');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_editing) {
      final value = ref.watch(servicesProvider);
      final service = value.value?.where((s) => s.id == widget.serviceId).firstOrNull;
      if (service == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Serviço')),
          body: value.hasValue
              ? const EmptyView(message: 'Serviço não encontrado.')
              : AsyncBody<List<ServiceItem>>(
                  value: value,
                  onRetry: () => ref.invalidate(servicesProvider),
                  builder: (_) => const SizedBox.shrink(),
                ),
        );
      }
      _prefill(service);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Serviço')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            const FieldLabel('Nome do serviço *'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Ex.: Corte + barba'),
              validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Informe o nome do serviço' : null,
            ),
            const FieldLabel('Duração *'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in _durations)
                  ChoiceChip(
                    label: Text(Fmt.duration(d)),
                    selected: !_other && _duration == d,
                    onSelected: (_) => setState(() { _other = false; _duration = d; }),
                  ),
                ChoiceChip(
                  label: const Text('Outro'),
                  selected: _other,
                  onSelected: (_) => setState(() => _other = true),
                ),
              ],
            ),
            if (_other) ...[
              const SizedBox(height: 10),
              TextFormField(
                controller: _otherDuration,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(hintText: 'Duração em minutos', suffixText: 'min'),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  return n == null || n < 5 || n > 600 ? 'Entre 5 e 600 minutos' : null;
                },
              ),
            ],
            const FieldLabel('Preço *'),
            TextFormField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
              decoration: const InputDecoration(prefixText: r'R$ ', hintText: '0,00'),
              validator: (_) {
                final p = _parsedPrice;
                return p == null || p < 0 ? 'Informe um preço válido' : null;
              },
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Visível para clientes', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Aparece no seu perfil público', style: TextStyle(color: AppTheme.muted)),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActions(
        children: [
          BusyButton(label: 'Salvar serviço', busy: _busy, onPressed: _save),
          if (_editing && _active)
            OutlinedButton(onPressed: _busy ? null : _deactivate, child: const Text('Desativar serviço')),
        ],
      ),
    );
  }
}
