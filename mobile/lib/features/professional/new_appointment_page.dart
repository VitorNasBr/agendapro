import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/client.dart';
import '../../models/service_item.dart';
import '../../providers/data_providers.dart';
import '../../providers/session_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/slot_grid.dart';
import 'client_form_page.dart';

/// P2 – Novo atendimento: cliente → serviço → data → horários livres.
class NewAppointmentPage extends ConsumerStatefulWidget {
  const NewAppointmentPage({super.key, this.initialClientId});

  final String? initialClientId;

  @override
  ConsumerState<NewAppointmentPage> createState() => _NewAppointmentPageState();
}

class _NewAppointmentPageState extends ConsumerState<NewAppointmentPage> {
  late String? _clientId = widget.initialClientId;
  String? _serviceId;
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  DateTime? _slot;
  final _notes = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _newClient() async {
    final id = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ClientFormPage()),
    );
    if (id != null && mounted) {
      ref.invalidate(clientsProvider);
      setState(() => _clientId = id);
    }
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: today,
      lastDate: today.add(const Duration(days: 180)),
    );
    if (picked != null) setState(() { _date = picked; _slot = null; });
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      await ref
          .read(professionalServiceProvider)
          .createAppointment(clientId: _clientId!, serviceId: _serviceId!, startsAt: _slot!, notes: _notes.text);
      if (!mounted) return;
      showMessage(context, 'Atendimento agendado');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      showError(context, e);
      if (e is ApiException && e.statusCode == 409) {
        setState(() => _slot = null);
        ref.invalidate(slotsProvider);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final clients = ref.watch(clientsProvider(''));
    final services = ref.watch(servicesProvider);
    final active = services.value?.where((s) => s.active).toList() ?? <ServiceItem>[];
    final selectedService = active.where((s) => s.id == _serviceId).firstOrNull;
    final ready = _clientId != null && _serviceId != null && _slot != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Novo atendimento')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          FieldLabel(
            '1. Cliente',
            trailing: TextButton(
              onPressed: _newClient,
              child: const Text('+ Novo cliente', style: TextStyle(decoration: TextDecoration.underline)),
            ),
          ),
          AsyncBody<List<ClientSummary>>(
            value: clients,
            onRetry: () => ref.invalidate(clientsProvider),
            builder: (list) => list.isEmpty
                ? const Text('Cadastre um cliente para agendar.', style: TextStyle(color: AppTheme.muted))
                : DropdownButtonFormField<String>(
                    key: ValueKey(_clientId),
                    initialValue: list.any((c) => c.id == _clientId) ? _clientId : null,
                    isExpanded: true,
                    hint: const Text('Selecione o cliente'),
                    items: [
                      for (final c in list)
                        DropdownMenuItem(value: c.id, child: Text('${c.name} · ${Fmt.phone(c.phone)}')),
                    ],
                    onChanged: (v) => setState(() => _clientId = v),
                  ),
          ),
          const FieldLabel('2. Serviço'),
          AsyncBody<List<ServiceItem>>(
            value: services,
            onRetry: () => ref.invalidate(servicesProvider),
            builder: (_) => active.isEmpty
                ? const Text('Cadastre um serviço em Ajustes › Serviços.', style: TextStyle(color: AppTheme.muted))
                : Column(
                    children: [
                      for (final s in active)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ChoiceTile(
                            title: s.name,
                            trailing: '${Fmt.duration(s.durationMinutes)} · ${Fmt.money(s.price)}',
                            selected: s.id == _serviceId,
                            onTap: () => setState(() { _serviceId = s.id; _slot = null; }),
                          ),
                        ),
                    ],
                  ),
          ),
          const FieldLabel('3. Data'),
          InkWell(
            onTap: _pickDate,
            child: InputDecorator(
              decoration: const InputDecoration(suffixIcon: Icon(Icons.calendar_month_outlined)),
              child: Text(Fmt.weekdayDate(_date)),
            ),
          ),
          FieldLabel(
            '4. Horários livres',
            trailing: selectedService == null
                ? null
                : Text(Fmt.duration(selectedService.durationMinutes), style: const TextStyle(color: AppTheme.muted)),
          ),
          if (_serviceId == null)
            const Text('Escolha um serviço para ver os horários.', style: TextStyle(color: AppTheme.muted))
          else
            SlotGrid(
              query: (professionalId: null, serviceId: _serviceId!, date: Fmt.isoDate(_date)),
              selected: _slot,
              onSelected: (s) => setState(() => _slot = s),
            ),
          const FieldLabel('Observações (opcional)'),
          TextField(
            controller: _notes,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Ex.: prefere máquina 2'),
          ),
        ],
      ),
      bottomNavigationBar: BottomActions(
        children: [BusyButton(label: 'Confirmar agendamento', busy: _busy, onPressed: ready ? _submit : null)],
      ),
    );
  }
}

/// Opção selecionável (estilo rádio) usada para escolher o serviço.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({super.key, required this.title, required this.trailing, required this.selected, required this.onTap});

  final String title;
  final String trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide(color: selected ? AppTheme.ink : AppTheme.border, width: selected ? 2 : 1),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: AppTheme.ink,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
            ),
            Text(trailing, style: const TextStyle(color: AppTheme.muted)),
          ],
        ),
      ),
    ),
  );
}
