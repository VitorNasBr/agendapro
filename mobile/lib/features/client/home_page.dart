import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/appointment.dart';
import '../../models/professional.dart';
import '../../providers/data_providers.dart';
import '../../providers/session_provider.dart';
import '../../widgets/common.dart';

/// C1 – Início: próximo horário, busca, filtro por categoria e lista de profissionais.
class ClientHomePage extends ConsumerStatefulWidget {
  const ClientHomePage({super.key});

  @override
  ConsumerState<ClientHomePage> createState() => _ClientHomePageState();
}

class _ClientHomePageState extends ConsumerState<ClientHomePage> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String? _profession;

  ProfessionalQuery get _key => (search: _query, profession: _profession);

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

  Future<void> _refresh() async {
    ref.invalidate(myBookingsProvider(true));
    ref.invalidate(professionalsProvider);
    await ref.read(professionalsProvider(_key).future);
  }

  @override
  Widget build(BuildContext context) {
    final name = ref.watch(sessionProvider)?.user.name.split(' ').first ?? '';
    final upcoming = ref.watch(myBookingsProvider(true));
    final all = ref.watch(professionalsProvider((search: '', profession: null)));
    final list = ref.watch(professionalsProvider(_key));
    final professions = {
      for (final p in all.value ?? <ProfessionalSummary>[])
        if (p.profession != null) p.profession!,
    }.toList()..sort();

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              TabHeader('Onde vamos agendar?', subtitle: 'Olá, $name'),
              if (upcoming.value?.isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: _NextBookingCard(appointment: upcoming.requireValue.first),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: TextField(
                  controller: _search,
                  onChanged: _onSearch,
                  decoration: const InputDecoration(
                    hintText: 'Buscar por nome, serviço ou bairro',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (final p in [null, ...professions])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(p ?? 'Todos'),
                          selected: _profession == p,
                          onSelected: (_) => setState(() => _profession = p),
                        ),
                      ),
                  ],
                ),
              ),
              const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 0), child: SectionTitle('Profissionais')),
              AsyncBody<List<ProfessionalSummary>>(
                value: list,
                onRetry: () => ref.invalidate(professionalsProvider(_key)),
                builder: (pros) => pros.isEmpty
                    ? const EmptyView(icon: Icons.search_off, message: 'Nenhum profissional encontrado.')
                    : Column(
                        children: [
                          for (final p in pros)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                              child: _ProfessionalCard(
                                professional: p,
                                onTap: () => context.push('/cli/inicio/profissional/${p.id}'),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NextBookingCard extends StatelessWidget {
  const _NextBookingCard({required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) => Material(
    color: AppTheme.fieldFill,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: AppTheme.border),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.go('/cli/agendamentos'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SEU PRÓXIMO HORÁRIO',
                    style: TextStyle(color: AppTheme.muted, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${Fmt.shortWeekdayDate(appointment.startsAt)} · ${Fmt.time(appointment.startsAt)}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  Text(
                    '${appointment.serviceName} · ${appointment.businessName}',
                    style: const TextStyle(color: AppTheme.muted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    ),
  );
}

/// Só o bairro do endereço ("Rua X, 1 - Centro" → "Centro").
String neighborhood(String? address) {
  if (address == null || address.isEmpty) return '';
  final parts = address.split(' - ');
  return parts.last.trim();
}

class _ProfessionalCard extends StatelessWidget {
  const _ProfessionalCard({required this.professional, required this.onTap});

  final ProfessionalSummary professional;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = professional;
    final details = [
      if (p.profession != null) p.profession!,
      if (neighborhood(p.address).isNotEmpty) neighborhood(p.address),
      if (p.minPrice != null) 'a partir de ${Fmt.moneyShort(p.minPrice!)}',
    ].join(' · ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: const Color(0xFFE4E8EB), borderRadius: BorderRadius.circular(10)),
                child: Text(
                  Fmt.initials(p.businessName),
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.ink, fontSize: 18),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.businessName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    Text(details, style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
