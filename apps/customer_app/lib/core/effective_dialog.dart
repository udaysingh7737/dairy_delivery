import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

import 'ist_clock.dart';

/// Builds the CLAUDE.md message, e.g.
/// "It's past 8:00 PM — tomorrow's order is locked. Your skip applies from Wed, 9 Dec."
///
/// [result] comes from the server, which already applied the cutoff rule; the
/// app only explains it. The "past cutoff" sentence is shown when the server
/// moved the date AND the IST clock is past cutoff (a skip can also move
/// because an alternate-day plan has no delivery on the requested day).
String effectiveMessage({
  required String action,
  required EffectiveResult result,
  required String cutoff,
  IstClock clock = const IstClock(),
}) {
  final date = formatIsoDate(result.effectiveFrom);
  final until = result.effectiveTo != null ? ' to ${formatIsoDate(result.effectiveTo!)}' : '';
  final applies = 'Your $action applies from $date$until.';
  if (result.moved && clock.isPastCutoff(cutoff)) {
    return "It's past ${formatHHmm(cutoff)} — tomorrow's order is locked. $applies";
  }
  if (result.moved) return 'There is no delivery on the day you picked. $applies';
  return applies;
}

/// What happens to the two days around a skip, for the result sheet.
/// Not moved: the skipped day is gone and the next day goes ahead.
/// Moved (cutoff passed): the day the customer picked still delivers, the first editable day is skipped.
List<({String date, bool delivers})> skipDays({required String requested, required EffectiveResult result}) {
  if (result.effectiveFrom == requested) {
    return [(date: requested, delivers: false), (date: addDaysIso(requested, 1), delivers: true)];
  }
  return [(date: requested, delivers: true), (date: result.effectiveFrom, delivers: false)];
}

/// Result of a plan change as a bottom sheet (replaces the old dialog). [days] adds the
/// "both days" card, e.g. Tue: Delivers as planned / Wed: Skipped.
Future<void> showEffectiveSheet(
  BuildContext context, {
  required String title,
  required String message,
  List<({String date, bool delivers})> days = const [],
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      final theme = Theme.of(context);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: const Color(0xFFFFF4CC), borderRadius: BorderRadius.circular(18)),
                child: const Icon(Icons.event_available, size: 30, color: Color(0xFFB26A00)),
              ),
              const SizedBox(height: 12),
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(message, style: theme.textTheme.bodyMedium),
              if (days.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceLow,
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: Column(
                    children: [
                      for (final (i, d) in days.indexed)
                        Padding(
                          padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
                          child: Row(
                            children: [
                              Icon(
                                d.delivers ? Icons.local_shipping_outlined : Icons.skip_next,
                                size: 18,
                                color: d.delivers ? AppTheme.brand : const Color(0xFF757575),
                              ),
                              const SizedBox(width: 8),
                              Expanded(child: Text(formatIsoDate(d.date), style: theme.textTheme.bodySmall)),
                              Text(
                                d.delivers ? 'Delivers as planned' : 'Skipped',
                                style: theme.textTheme.labelMedium?.copyWith(color: d.delivers ? null : const Color(0xFF757575)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Got it'))),
            ],
          ),
        ),
      );
    },
  );
}
