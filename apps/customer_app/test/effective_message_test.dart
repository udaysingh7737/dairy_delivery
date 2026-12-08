import 'package:customer_app/core/effective_dialog.dart';
import 'package:customer_app/core/ist_clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

class _Clock extends IstClock {
  const _Clock(this.past);

  final bool past;

  @override
  bool isPastCutoff(String cutoff) => past;
}

void main() {
  test('after cutoff, a moved skip shows the CLAUDE.md message', () {
    final msg = effectiveMessage(
      action: 'skip',
      result: const EffectiveResult(effectiveFrom: '2026-12-09', moved: true),
      cutoff: '20:00',
      clock: const _Clock(true),
    );
    expect(msg, "It's past 8:00 PM — tomorrow's order is locked. Your skip applies from Wed, 9 Dec.");
  });

  test('before cutoff it just states the date; pauses show the range', () {
    expect(
      effectiveMessage(
        action: 'skip',
        result: const EffectiveResult(effectiveFrom: '2026-12-08'),
        cutoff: '20:00',
        clock: const _Clock(false),
      ),
      'Your skip applies from Tue, 8 Dec.',
    );
    expect(
      effectiveMessage(
        action: 'pause',
        result: const EffectiveResult(effectiveFrom: '2026-12-08', effectiveTo: '2026-12-10'),
        cutoff: '20:00',
        clock: const _Clock(false),
      ),
      'Your pause applies from Tue, 8 Dec to Thu, 10 Dec.',
    );
  });
}
