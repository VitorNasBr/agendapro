import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/client.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common.dart';

/// P4 – Clientes com busca.
class ClientsPage extends ConsumerStatefulWidget {
  const ClientsPage({super.key});

  @override
  ConsumerState<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends ConsumerState<ClientsPage> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => setState(() => _query = value.trim()));
  }

  Future<void> _open(String location) async {
    await context.push(location);
    if (mounted) ref.invalidate(clientsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final clients = ref.watch(clientsProvider(_query));
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TabHeader(
              'Clientes',
              trailing: AddButton(tooltip: 'Novo cliente', onPressed: () => _open('/pro/clientes/novo')),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: TextField(
                controller: _search,
                onChanged: _onSearch,
                decoration: const InputDecoration(
                  hintText: 'Buscar por nome ou telefone',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: AsyncBody<List<ClientSummary>>(
                value: clients,
                onRetry: () => ref.invalidate(clientsProvider(_query)),
                builder: (list) => RefreshList(
                  onRefresh: () => ref.refresh(clientsProvider(_query).future),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        _query.isEmpty
                            ? '${list.length} ${list.length == 1 ? 'cliente cadastrado' : 'clientes cadastrados'}'
                            : '${list.length} ${list.length == 1 ? 'resultado' : 'resultados'}',
                        style: const TextStyle(color: AppTheme.muted, fontSize: 13),
                      ),
                    ),
                    if (list.isEmpty)
                      EmptyView(
                        icon: Icons.person_search_outlined,
                        message: _query.isEmpty ? 'Nenhum cliente cadastrado ainda.' : 'Nenhum cliente encontrado.',
                      ),
                    for (final c in list) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: InitialsAvatar(c.name),
                        title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          [
                            Fmt.phone(c.phone),
                            if (c.lastAppointmentAt != null) 'último: ${Fmt.dayMonth(c.lastAppointmentAt!)}',
                          ].join(' · '),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _open('/pro/clientes/${c.id}'),
                      ),
                      const Divider(),
                    ],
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
