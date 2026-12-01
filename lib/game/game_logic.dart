import 'dart:collection';

import 'constants.dart';

// ───────────────────────── Rules ─────────────────────────
// Every function takes the bottle capacity [cap]: levels can have taller bottles.

/// Length of the run of identical colors on top of the bottle.
int topRun(List<int> b) {
  if (b.isEmpty) return 0;
  var c = 1;
  while (c < b.length && b[b.length - 1 - c] == b.last) {
    c++;
  }
  return c;
}

/// Pour allowed only if source has liquid, target has space,
/// and target is empty or its top color matches the source's top color.
bool canPour(List<int> src, List<int> dst, int cap) =>
    src.isNotEmpty && dst.length < cap && (dst.isEmpty || dst.last == src.last);

/// Pours as much of the top run as fits. Returns how many layers moved.
int pour(List<int> src, List<int> dst, int cap) {
  final room = cap - dst.length;
  final run = topRun(src);
  final n = run < room ? run : room;
  final c = src.last;
  for (var i = 0; i < n; i++) {
    src.removeLast();
    dst.add(c);
  }
  return n;
}

bool bottleDone(List<int> b, int cap) =>
    b.isEmpty || (b.length == cap && b.every((x) => x == b.first));

bool allSolved(List<List<int>> s, int cap) =>
    s.every((b) => bottleDone(b, cap));

List<List<int>> copyBottles(List<List<int>> b) => [
  for (final x in b) List<int>.of(x),
];

/// A pour from bottle index [from] into bottle index [to].
typedef Move = (int from, int to);

/// True if at least one useful pour exists. When this is false the player is
/// stuck (and should undo, restart or add a bottle).
bool hasAnyMove(List<List<int>> s, int cap) {
  for (var a = 0; a < s.length; a++) {
    if (s[a].isEmpty || bottleDone(s[a], cap)) continue;
    final uniform = s[a].every((x) => x == s[a].first);
    for (var b = 0; b < s.length; b++) {
      if (a == b || !canPour(s[a], s[b], cap)) continue;
      if (uniform && s[b].isEmpty) continue; // pointless move
      return true;
    }
  }
  return false;
}

// ───────────────────────── Scoring ─────────────────────────

/// 3 stars at or under par, 2 within ~35% over, otherwise 1.
int starsFor(int moves, int par) {
  if (moves <= par) return 3;
  if (moves <= (par * 1.35).ceil()) return 2;
  return 1;
}

// ───────────────────────── Solvers ─────────────────────────

String _key(List<List<int>> s) =>
    (s.map((b) => b.join(',')).toList()..sort()).join('|');

/// Quick depth-first search; returns *a* solution (not the shortest), or null
/// if none was found within [maxNodes] (unsolvable, or too big to decide).
List<Move>? solveAny(List<List<int>> start, int cap, {int maxNodes = 50000}) {
  final seen = <String>{};
  final path = <Move>[];
  var nodes = 0;

  bool dfs(List<List<int>> s, int depth) {
    if (allSolved(s, cap)) return true;
    if (++nodes > maxNodes || depth > 200) return false;
    if (!seen.add(_key(s))) return false;
    for (var a = 0; a < s.length; a++) {
      if (s[a].isEmpty || bottleDone(s[a], cap)) continue;
      final uniform = s[a].every((x) => x == s[a].first);
      for (var b = 0; b < s.length; b++) {
        if (a == b || !canPour(s[a], s[b], cap)) continue;
        if (uniform && s[b].isEmpty) continue; // pointless move
        final n = copyBottles(s);
        pour(n[a], n[b], cap);
        path.add((a, b));
        if (dfs(n, depth + 1)) return true;
        path.removeLast();
      }
    }
    return false;
  }

  return dfs(start, 0) ? List<Move>.of(path) : null;
}

/// Breadth-first search for the SHORTEST solution. Only practical for small
/// boards; returns null if it needs more than [maxStates] states.
List<Move>? solveShortest(
  List<List<int>> start,
  int cap, {
  int maxStates = 300000,
}) {
  if (allSolved(start, cap)) return const [];
  final seen = <String>{_key(start)};
  final queue = Queue<(List<List<int>>, List<Move>)>()..add((start, const []));
  while (queue.isNotEmpty) {
    final (s, path) = queue.removeFirst();
    for (var a = 0; a < s.length; a++) {
      if (s[a].isEmpty || bottleDone(s[a], cap)) continue;
      final uniform = s[a].every((x) => x == s[a].first);
      for (var b = 0; b < s.length; b++) {
        if (a == b || !canPour(s[a], s[b], cap)) continue;
        if (uniform && s[b].isEmpty) continue;
        final n = copyBottles(s);
        pour(n[a], n[b], cap);
        if (!seen.add(_key(n))) continue;
        final p = [...path, (a, b)];
        if (allSolved(n, cap)) return p;
        if (seen.length > maxStates) return null;
        queue.add((n, p));
      }
    }
  }
  return null;
}

bool isSolvable(List<List<int>> start, int cap) => solveAny(start, cap) != null;

/// Number of distinct colors the board must contain at most.
int clampColors(int n) => n < 1 ? 1 : (n > kMaxColors ? kMaxColors : n);
