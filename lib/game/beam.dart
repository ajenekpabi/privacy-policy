import 'dart:isolate';

import 'game_logic.dart';

class _Node {
  final List<List<int>> s;
  final _Node? parent;
  final Move? move;
  final int score;
  final int order; // creation order: makes sorting fully deterministic
  _Node(this.s, this.parent, this.move, this.score, this.order);
}

String _key(List<List<int>> s) =>
    (s.map((b) => b.join(',')).toList()..sort()).join('|');

/// Lower is better: total number of same-color runs (ideal = one per color),
/// with a small push to use fewer bottles.
int _score(List<List<int>> s) {
  var runs = 0, used = 0;
  for (final b in s) {
    if (b.isEmpty) continue;
    used++;
    runs++;
    for (var i = 1; i < b.length; i++) {
      if (b[i] != b[i - 1]) runs++;
    }
  }
  return runs * 4 + used;
}

/// Beam search for a SHORT solution (in practice within ~0.1 move of the true
/// shortest on boards we could check exactly). Returns null if it finds none.
///
/// Fully deterministic: the same board always gives the same answer, on any
/// device and Dart version, which keeps level generation stable.
List<Move>? solveBeam(
  List<List<int>> start,
  int cap, {
  int width = 30,
  int maxDepth = 250,
}) {
  if (allSolved(start, cap)) return const [];
  final seen = <String>{_key(start)};
  var counter = 0;
  var beam = <_Node>[_Node(start, null, null, _score(start), counter++)];
  for (var depth = 0; depth < maxDepth && beam.isNotEmpty; depth++) {
    final next = <_Node>[];
    for (final node in beam) {
      final st = node.s;
      for (var a = 0; a < st.length; a++) {
        if (st[a].isEmpty || bottleDone(st[a], cap)) continue;
        final uniform = st[a].every((x) => x == st[a].first);
        for (var b = 0; b < st.length; b++) {
          if (a == b || !canPour(st[a], st[b], cap)) continue;
          if (uniform && st[b].isEmpty) continue; // pointless move
          final n = copyBottles(st);
          pour(n[a], n[b], cap);
          if (!seen.add(_key(n))) continue;
          final child = _Node(n, node, (a, b), _score(n), counter++);
          if (allSolved(n, cap)) {
            final path = <Move>[];
            for (_Node? c = child; c != null && c.move != null; c = c.parent) {
              path.add(c.move!);
            }
            return path.reversed.toList();
          }
          next.add(child);
        }
      }
    }
    next.sort((x, y) {
      final c = x.score.compareTo(y.score);
      return c != 0 ? c : x.order.compareTo(y.order);
    });
    beam = next.length > width ? next.sublist(0, width) : next;
  }
  return null;
}

/// The best next pour from this position, or null if no solution can be found
/// (for example the player has painted themselves into a corner).
/// Runs in a background isolate so the game never stutters.
Future<Move?> hintMoveAsync(List<List<int>> bottles, int cap) {
  final board = copyBottles(bottles);
  return Isolate.run(() {
    final solution = solveBeam(board, cap, width: 30);
    return (solution == null || solution.isEmpty) ? null : solution.first;
  });
}
