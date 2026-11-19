import 'dart:math';

/// A generated cry for a custom Pokémon: one or two real cries, layered and
/// pitched/sped up. Rolled from a seed, but the rolled values are stored too,
/// so a species keeps its sound even if the rolling logic changes.
class CrySpec {
  const CrySpec({
    required this.bases,
    required this.pitch,
    required this.speed,
    required this.seed,
  });

  /// National dex numbers of the cries to layer (1 or 2).
  final List<int> bases;
  final double pitch;
  final double speed;
  final int seed;

  static const maxBase = 1025;

  /// Deterministic: the same seed always gives the same cry.
  factory CrySpec.roll(int seed) {
    final r = Random(seed);
    double range(double lo, double hi) =>
        ((lo + r.nextDouble() * (hi - lo)) * 100).round() / 100;
    final first = r.nextInt(maxBase) + 1;
    final layered = r.nextDouble() < 0.5;
    // A different second cry: pick from the other 1024 and skip `first`.
    var second = r.nextInt(maxBase - 1) + 1;
    if (second >= first) second++;
    return CrySpec(
      bases: [first, if (layered) second],
      pitch: range(0.6, 1.6),
      speed: range(0.7, 1.4),
      seed: seed,
    );
  }

  static CrySpec random() => CrySpec.roll(Random().nextInt(1 << 31));

  factory CrySpec.fromJson(Map<String, dynamic> json) => CrySpec(
    bases: [for (final b in json['bases'] as List) (b as num).toInt()],
    pitch: (json['pitch'] as num).toDouble(),
    speed: (json['speed'] as num).toDouble(),
    seed: (json['seed'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'bases': bases,
    'pitch': pitch,
    'speed': speed,
    'seed': seed,
  };
}
