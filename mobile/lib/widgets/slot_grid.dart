import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/appointment.dart';
import '../providers/data_providers.dart';
import 'common.dart';

/// Grade de horários livres (consulta a API e permite escolher um).
class SlotGrid extends ConsumerWidget {
  const SlotGrid({super.key, required this.query, required this.selected, required this.onSelected});

  final SlotQuery query;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slots = ref.watch(slotsProvider(query));
    return AsyncBody<List<Slot>>(
      value: slots,
      onRetry: () => ref.invalidate(slotsProvider(query)),
      builder: (list) {
        if (list.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Nenhum horário livre neste dia. Escolha outra data.',
              style: TextStyle(color: AppTheme.muted),
            ),
          );
        }
        return GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.1,
          children: [
            for (final slot in list)
              _SlotButton(
                label: Fmt.time(slot.startsAt),
                selected: selected != null && slot.startsAt.isAtSameMomentAs(selected!),
                onTap: () => onSelected(slot.startsAt),
              ),
          ],
        );
      },
    );
  }
}

class _SlotButton extends StatelessWidget {
  const _SlotButton({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppTheme.ink : Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: BorderSide(color: selected ? AppTheme.ink : AppTheme.border),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Center(
        child: Text(
          label,
          style: TextStyle(fontWeight: FontWeight.w600, color: selected ? Colors.white : AppTheme.ink),
        ),
      ),
    ),
  );
}
