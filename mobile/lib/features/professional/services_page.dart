import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/service_item.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common.dart';

/// P9 – Serviços.
class ServicesPage extends ConsumerWidget {
  const ServicesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(servicesProvider);

    Future<void> open(String location) async {
      await context.push(location);
      ref.invalidate(servicesProvider);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Serviços'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: AddButton(tooltip: 'Novo serviço', onPressed: () => open('/pro/ajustes/servicos/novo')),
          ),
        ],
      ),
      body: AsyncBody<List<ServiceItem>>(
        value: value,
        onRetry: () => ref.invalidate(servicesProvider),
        builder: (list) => RefreshList(
          onRefresh: () => ref.refresh(servicesProvider.future),
          children: [
            const Text(
              'Os serviços aparecem para seus clientes na hora de agendar.',
              style: TextStyle(color: AppTheme.muted, fontSize: 13),
            ),
            const SizedBox(height: 12),
            if (list.isEmpty)
              const EmptyView(icon: Icons.content_cut, message: 'Nenhum serviço cadastrado.\nToque em + para criar.'),
            for (final s in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Opacity(
                  opacity: s.active ? 1 : 0.55,
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                        s.active ? Fmt.duration(s.durationMinutes) : '${Fmt.duration(s.durationMinutes)} · Inativo',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            Fmt.money(s.price),
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppTheme.ink),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: () => open('/pro/ajustes/servicos/${s.id}'),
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
