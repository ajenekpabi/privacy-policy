import 'constants.dart';

/// Everything that defines how a level is built. Level N always maps to the
/// same spec (and, with the seeded generator, to the same board).
class LevelSpec {
  final int level;
  final int colors;
  final int empties;
  final int capacity;

  /// How shuffled the starting board is: 1.0 = fully random, lower = layers
  /// start closer to sorted (easier).
  final double mix;

  const LevelSpec({
    required this.level,
    required this.colors,
    required this.empties,
    required this.capacity,
    required this.mix,
  });

  int get chapter => chapterOf(level);
  bool get isBoss => isBossLevel(level);
  int get bottleCount => colors + empties;
  int get layers => colors * capacity;
}

const int kLevelsPerChapter = 10;

/// 1-based chapter number.
int chapterOf(int level) => (level - 1) ~/ kLevelsPerChapter + 1;

/// 1..10 position inside its chapter.
int positionInChapter(int level) => (level - 1) % kLevelsPerChapter + 1;

/// The last level of every chapter is a harder "boss" level.
bool isBossLevel(int level) => positionInChapter(level) == kLevelsPerChapter;

/// The difficulty curve.
///
///  * Chapter 1 teaches: 2 -> 6 colors, lightly shuffled.
///  * After that each chapter adds roughly one color (up to 11), with a gentle
///    first level ("breather") and a harder boss level at the end.
///  * From chapter 4, some levels get taller bottles (5 layers).
///  * From chapter 5, every 5th level is a "tight" level: only ONE empty bottle
///    (and at most 7 colors).
///  * From chapter 8, boss levels use very tall bottles (6 layers, <= 9 colors).
///
/// Once every lever is in use the mix keeps cycling, so levels never run out.
LevelSpec specFor(int level) {
  assert(level >= 1);
  final ch = chapterOf(level);
  final p = positionInChapter(level);
  final boss = p == kLevelsPerChapter;

  // --- colors
  int colors;
  if (ch == 1) {
    const intro = [2, 3, 3, 4, 4, 5, 5, 5, 6, 6];
    colors = intro[p - 1];
  } else {
    colors = 5 + (ch - 1) + (boss ? 1 : 0) - (p == 1 ? 1 : 0);
  }

  // --- bottle height
  var capacity = kDefaultCapacity;
  if (ch >= 4 && (p % 3 == 0 || boss)) capacity = 5;
  if (ch >= 8 && boss) {
    capacity = 6;
    if (colors > 9) colors = 9;
  }

  // --- extra bottles
  var empties = 2;
  if (ch >= 5 && p == 5) {
    empties = 1; // "tight" level
    capacity = kDefaultCapacity; // keeps one-empty boards findable
    if (colors > 7) colors = 7;
  }

  if (colors > kMaxColors) colors = kMaxColors;

  // --- how shuffled
  final ramp = (p - 1) / (kLevelsPerChapter - 1); // 0..1 inside the chapter
  var mix = 0.55 + 0.45 * ramp; // eases from partly shuffled to fully shuffled
  if (ch == 1) mix = 0.35 + 0.5 * ramp; // gentle first chapter
  if (p == 1 && ch > 1) mix = 0.5; // breather
  if (boss) mix = 1.0;

  return LevelSpec(
    level: level,
    colors: colors,
    empties: empties,
    capacity: capacity,
    mix: mix,
  );
}
