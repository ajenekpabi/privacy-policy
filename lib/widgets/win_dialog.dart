import 'package:flutter/material.dart';

/// Shown when a level is solved. The dialog closes itself before calling
/// [onReplay] or [onNext]. Android's back button can't dismiss it.
///
/// [onDouble] should play a rewarded video and return true if the player
/// earned the bonus (the caller pays the extra coins).
Future<void> showWinDialog(
  BuildContext context, {
  required int level,
  required int moves,
  required int par,
  required int stars,
  required int reward,
  required Future<bool> Function() onDouble,
  required VoidCallback onReplay,
  required VoidCallback onNext,
  String? heading,
  String nextLabel = 'Next level',
  String? note,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: _WinDialog(
        level: level,
        moves: moves,
        par: par,
        stars: stars,
        reward: reward,
        heading: heading ?? 'Level $level complete! 🎉',
        nextLabel: nextLabel,
        note: note,
        onDouble: onDouble,
        onReplay: () {
          Navigator.pop(ctx);
          onReplay();
        },
        onNext: () {
          Navigator.pop(ctx);
          onNext();
        },
      ),
    ),
  );
}

class _WinDialog extends StatefulWidget {
  final int level, moves, par, stars, reward;
  final String heading, nextLabel;
  final String? note;
  final Future<bool> Function() onDouble;
  final VoidCallback onReplay, onNext;

  const _WinDialog({
    required this.level,
    required this.moves,
    required this.par,
    required this.stars,
    required this.reward,
    required this.heading,
    required this.nextLabel,
    required this.note,
    required this.onDouble,
    required this.onReplay,
    required this.onNext,
  });

  @override
  State<_WinDialog> createState() => _WinDialogState();
}

class _WinDialogState extends State<_WinDialog> {
  bool _doubled = false;
  bool _busy = false;
  String? _note;

  Future<void> _double() async {
    setState(() {
      _busy = true;
      _note = null;
    });
    final ok = await widget.onDouble();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _doubled = ok;
      if (!ok) _note = 'No video available right now.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final stars = widget.stars;
    final earned = _doubled ? widget.reward * 2 : widget.reward;
    return AlertDialog(
      title: Text(widget.heading, textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++) _Star(earned: i < stars, index: i),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Moves: ${widget.moves}   ·   Par: ${widget.par}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (widget.note != null) ...[
            const SizedBox(height: 10),
            Text(
              widget.note!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
          if (stars < 3) ...[
            const SizedBox(height: 6),
            Text(
              stars == 2
                  ? 'So close! Match par for 3 stars.'
                  : 'Replay and aim for par to earn 3 stars.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (widget.reward > 0) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.monetization_on_rounded,
                  color: Colors.amber,
                  size: 28,
                ),
                const SizedBox(width: 6),
                Text(
                  '+$earned',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            if (!_doubled) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy ? null : _double,
                icon: _busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_circle_outline),
                label: const Text('Watch a video: double coins'),
              ),
            ],
            if (_note != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _note!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ],
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(onPressed: widget.onReplay, child: const Text('Replay')),
        FilledButton(onPressed: widget.onNext, child: Text(widget.nextLabel)),
      ],
    );
  }
}

class _Star extends StatelessWidget {
  final bool earned;
  final int index;
  const _Star({required this.earned, required this.index});

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      earned ? Icons.star_rounded : Icons.star_outline_rounded,
      size: 52,
      color: earned ? Colors.amber : Colors.grey,
    );
    if (!earned) return icon;
    // Earned stars pop in one after another.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 1300),
      curve: Interval(
        index * 0.22,
        0.6 + index * 0.2,
        curve: Curves.elasticOut,
      ),
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: icon,
    );
  }
}
