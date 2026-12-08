import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/data/customer_repository.dart';
import '../../../core/labels.dart';
import '../../../core/stream_cubit.dart';

typedef _BadgesData = ({Streak streak, List<Reward> rewards});

/// Rewards are only written by the same tick that updates the streak, so
/// re-reading them whenever the streak changes keeps both in step.
Stream<_BadgesData> _badges(CustomerRepository repo) =>
    repo.streak().asyncMap((streak) async => (streak: streak, rewards: await repo.rewards().first));

class BadgesPage extends StatelessWidget {
  const BadgesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StreamCubit<_BadgesData>(() => _badges(getIt())),
      child: Scaffold(
        appBar: AppBar(title: const Text('Badges & rewards')),
        body: LoadableBuilder<_BadgesData>(
          builder: (context, data) {
            final theme = Theme.of(context);
            final streak = data.streak;
            final earned = {for (final r in data.rewards) r.milestone};
            final next = streak.nextMilestone;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Progress ring toward the next milestone.
                Card(
                  margin: EdgeInsets.zero,
                  color: const Color(0xFFFFF8E1),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        SizedBox(
                          width: 140,
                          height: 140,
                          child: CustomPaint(
                            painter: _RingPainter(progress: next == null ? 1 : streak.current / next),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('${streak.current}', style: theme.textTheme.headlineSmall?.copyWith(fontSize: 30, height: 1.1)),
                                  Text('day streak', style: theme.textTheme.bodySmall),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          next == null ? 'Best: ${streak.best} days · all rewards earned' : 'Best: ${streak.best} days · next reward at $next',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                for (final m in Streak.milestones)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _MilestoneRow(milestone: m, earned: earned.contains(m) || streak.badges.contains('streak_$m'), current: streak.current),
                  ),
                const SizedBox(height: 4),
                Text(
                  'A delivered day adds 1. Skips, pauses and days we miss keep your streak as it is. '
                  'Not being home, a locked gate or a low-balance skip resets it.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Milestone as an OptionCard row (not tappable): butter trophy + "Earned" chip, or a grey lock + progress.
class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({required this.milestone, required this.earned, required this.current});

  final int milestone;
  final bool earned;
  final int current;

  @override
  Widget build(BuildContext context) => OptionCard(
    icon: earned ? Icons.emoji_events : Icons.lock_outline,
    iconBackground: earned ? AppTheme.butter : const Color(0xFFEEF2F8),
    iconColor: earned ? const Color(0xFF3D2A00) : const Color(0xFF9AA4B2),
    title: '$milestone-day streak',
    subtitle: earned ? milestoneReward(milestone) : '${milestoneReward(milestone)} · $current / $milestone',
    trailingWidget: earned ? const StatusPill('Earned', color: AppTheme.accent) : null,
  );
}

/// Butter arc on a pale track, starting at 12 o'clock.
class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final rect = Offset.zero & size;
    final arc = rect.deflate(stroke / 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = const Color(0xFFFFF0BF);
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = AppTheme.butter;
    canvas.drawArc(arc, 0, 6.2832, false, track);
    canvas.drawArc(arc, -1.5708, 6.2832 * progress.clamp(0.0, 1.0), false, fill);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}
