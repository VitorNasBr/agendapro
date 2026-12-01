import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/professional.dart';
import '../../models/working_hour.dart';
import '../../providers/data_providers.dart';
import '../../widgets/common.dart';

/// C2 – Perfil do profissional: dados, horário e serviços com "Agendar".
class ProfessionalScreen extends ConsumerWidget {
  const ProfessionalScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(professionalPageProvider(id));
    return Scaffold(
      appBar: AppBar(title: Text(value.value?.businessName ?? 'Profissional')),
      body: AsyncBody<ProfessionalPage>(
        value: value,
        onRetry: () => ref.invalidate(professionalPageProvider(id)),
        builder: (p) => RefreshList(
          onRefresh: () => ref.refresh(professionalPageProvider(id).future),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Container(
              height: 110,
              color: const Color(0xFFE4E8EB),
              alignment: Alignment.center,
              child: InitialsAvatar(p.businessName, radius: 36),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.businessName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(
                    [if (p.profession != null) p.profession!, if (p.address != null) p.address!].join(' · '),
                    style: const TextStyle(color: AppTheme.muted),
                  ),
                  const SizedBox(height: 2),
                  Text(summarizeWorkingHours(p.workingHours), style: const TextStyle(color: AppTheme.muted)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => openWhatsApp(context, p.phone),
                          icon: const Icon(Icons.chat_outlined, size: 18),
                          label: const Text('WhatsApp'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => comingSoon(context),
                          icon: const Icon(Icons.map_outlined, size: 18),
                          label: const Text('Como chegar'),
                        ),
                      ),
                    ],
                  ),
                  if (p.about?.isNotEmpty == true) ...[const SectionTitle('Sobre'), Text(p.about!)],
                  const SectionTitle('Serviços'),
                  if (p.services.isEmpty)
                    const Text('Nenhum serviço disponível no momento.', style: TextStyle(color: AppTheme.muted)),
                  for (final s in p.services)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                    Text(
                                      Fmt.duration(s.durationMinutes),
                                      style: const TextStyle(color: AppTheme.muted, fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                              Text(Fmt.moneyShort(s.price), style: const TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(width: 10),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                ),
                                onPressed: () => context.push('/cli/inicio/profissional/$id/agendar?servico=${s.id}'),
                                child: const Text('Agendar'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
