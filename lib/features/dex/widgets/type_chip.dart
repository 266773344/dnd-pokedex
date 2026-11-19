import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/locale.dart';
import '../../../data/repositories/catalog_repository.dart';

const typeColors = <String, Color>{
  'normal': Color(0xFF9FA19F),
  'fire': Color(0xFFE62829),
  'water': Color(0xFF2980EF),
  'electric': Color(0xFFFAC000),
  'grass': Color(0xFF3FA129),
  'ice': Color(0xFF3DCEF3),
  'fighting': Color(0xFFFF8000),
  'poison': Color(0xFF9141CB),
  'ground': Color(0xFF915121),
  'flying': Color(0xFF81B9EF),
  'psychic': Color(0xFFEF4179),
  'bug': Color(0xFF91A119),
  'rock': Color(0xFFAFA981),
  'ghost': Color(0xFF704170),
  'dragon': Color(0xFF5060E1),
  'dark': Color(0xFF624D4E),
  'steel': Color(0xFF60A1B8),
  'fairy': Color(0xFFEF70EF),
};

Color typeColor(String id) => typeColors[id] ?? Colors.grey;

/// Readable text color on top of [background].
Color onColor(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark
    ? Colors.white
    : Colors.black87;

class TypeChip extends ConsumerWidget {
  const TypeChip(this.typeId, {super.key, this.dense = false});

  final String typeId;
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chart = ref.watch(catalogProvider).value?.typeChart;
    final label = chart?[typeId]?.name(context.lang) ?? typeId;
    final color = typeColor(typeId);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 6 : 10,
        vertical: dense ? 1 : 4,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style:
            (dense
                    ? Theme.of(context).textTheme.labelSmall
                    : Theme.of(context).textTheme.labelMedium)
                ?.copyWith(color: onColor(color), fontWeight: FontWeight.w600),
      ),
    );
  }
}
