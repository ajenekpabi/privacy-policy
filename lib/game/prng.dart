/// A tiny deterministic random generator (Park–Miller "MINSTD").
///
/// We don't use dart:math's Random(seed) because its sequence isn't guaranteed
/// to stay identical across Dart versions. Level N must be the same board for
/// every player, on every phone, in every app update.
class SeededRng {
  static const int _m = 2147483647;
  int _s;

  SeededRng(int seed) : _s = (seed.abs() % (_m - 1)) + 1 {
    for (var i = 0; i < 12; i++) {
      _next(); // warm-up so nearby seeds don't look alike
    }
  }

  int _next() => _s = (_s * 48271) % _m;

  /// Uniform-ish integer in [0, n).
  int nextInt(int n) => (_next() - 1) % n;

  /// Fisher–Yates shuffle, in place.
  void shuffle<T>(List<T> list) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final t = list[i];
      list[i] = list[j];
      list[j] = t;
    }
  }
}
