import 'package:material_ui/material_ui.dart';

/// The symbol a player picks when joining, shown in their map pin.
enum TrainerIcon {
  pokeball(Icons.catching_pokemon),
  fire(Icons.local_fire_department),
  water(Icons.water_drop),
  grass(Icons.eco),
  electric(Icons.bolt),
  ice(Icons.ac_unit),
  psychic(Icons.psychology),
  ghost(Icons.nightlight),
  fighting(Icons.sports_mma),
  rock(Icons.landscape),
  bug(Icons.bug_report),
  flying(Icons.air),
  fairy(Icons.auto_awesome),
  paw(Icons.pets),
  egg(Icons.egg);

  const TrainerIcon(this.icon);

  final IconData icon;

  static TrainerIcon parse(Object? v) =>
      values.where((t) => t.name == v).firstOrNull ?? pokeball;
}
