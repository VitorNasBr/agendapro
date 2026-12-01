import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/client.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common.dart';
import 'appointment_detail_page.dart';
import 'new_appointment_page.dart';

/// P5 – Detalhe do cliente: contadores, observações, histórico e agendar.
class ClientDetailPage extends ConsumerWidget {
  const ClientDetailPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(clientDetailProvider(id));

    Future<void> pushPage(Widget page) async {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
      ref.invalidate(clientDetailProvider(id));
      ref.invalidate(agendaProvider);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cliente'),
        actions: [
          TextButton(
            onPressed: value.hasValue
                ? () async {
                    await context.push('/pro/clientes/$id/editar');
                    ref.invalidate(clientDetailProvider(id));
                    ref.invalidate(clientsProvider);
                  }
                : null,
            child: const Text('Editar', style: TextStyle(decoration: TextDecoration.underline)),
          ),
        ],
      ),
      body: AsyncBody<ClientDetail>(
        value: value,
        onRetry: () => ref.invalidate(clientDetailProvider(id)),
        builder: (c) => RefreshList(
          onRefresh: () => ref.refresh(clientDetailProvider(id).future),
          children: [
            Center(child: InitialsAvatar(c.name, radius: 34)),
            const SizedBox(height: 10),
            Text(
              c.name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Text(
              [Fmt.phone(c.phone), if (c.hasAccount) 'tem conta no app'].join(' · '),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.muted),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => openWhatsApp(context, c.phone),
                    icon: const Icon(Icons.chat_outlined, size: 18),
                    label: const Text('WhatsApp'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                    onPressed: () => pushPage(NewAppointmentPage(initialClientId: c.id)),
                    icon: const Icon(Icons.event_available, size: 18),
                    label: const Text('Agendar'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: StatCard(compact: true, label: 'Atendimentos', value: '${c.totalAppointments}')),
                const SizedBox(width: 8),
                Expanded(child: StatCard(compact: true, label: 'Total gasto', value: Fmt.moneyShort(c.totalSpent))),
                const SizedBox(width: 8),
                Expanded(child: StatCard(compact: true, label: 'Faltas', value: '${c.noShows}')),
              ],
            ),
            const SectionTitle('Observações'),
            NoteBox(c.notes?.isNotEmpty == true ? c.notes! : 'Sem observações.'),
            const SectionTitle('Histórico'),
            if (c.history.isEmpty)
              const Text('Nenhum atendimento ainda.', style: TextStyle(color: AppTheme.muted)),
            for (final h in c.history) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(h.serviceName, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${Fmt.date(h.startsAt)} · ${Fmt.time(h.startsAt)} · ${Fmt.money(h.price)}'),
                trailing: StatusChip(h.status),
                onTap: () => pushPage(AppointmentDetailPage(id: h.id)),
              ),
              const Divider(),
            ],
          ],
        ),
      ),
    );
  }
}
