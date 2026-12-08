import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../app/di.dart';
import '../../../core/data/customer_repository.dart';
import '../../../core/ist_clock.dart';
import '../../../core/labels.dart';
import '../../../core/widgets.dart';
import '../cubit/calendar_cubit.dart';
import 'complaint_sheet.dart';

/// Statuses shown in the legend (scheduled/review are coloured too).
const _legend = [
  OrderStatus.delivered,
  OrderStatus.skipped,
  OrderStatus.paused,
  OrderStatus.notDelivered,
  OrderStatus.skippedLowBalance,
  OrderStatus.scheduled,
];

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  /// The day whose details are open under the calendar (starts on today, IST).
  String _selected = const IstClock().today();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocProvider(
      create: (_) => CalendarCubit(getIt()),
      child: Scaffold(
        appBar: AppBar(title: const Text('Deliveries')),
        body: BlocBuilder<CalendarCubit, CalendarState>(
          builder: (context, state) {
            final cubit = context.read<CalendarCubit>();
            final todayIso = const IstClock().today();
            final today = parseIsoDate(todayIso);
            final orders = state.orders ?? const <String, Order>{};
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 14),
                    child: Column(
                      children: [
                        TableCalendar<void>(
                          // "Today" comes from the IST clock, not the device time zone.
                          currentDay: today,
                          focusedDay: state.month,
                          firstDay: DateTime.utc(today.year - 1, 1, 1),
                          lastDay: today.add(const Duration(days: 60)),
                          startingDayOfWeek: StartingDayOfWeek.monday,
                          availableCalendarFormats: const {CalendarFormat.month: 'Month'},
                          rowHeight: 46,
                          headerStyle: HeaderStyle(formatButtonVisible: false, titleCentered: true, titleTextStyle: theme.textTheme.titleMedium!),
                          daysOfWeekStyle: DaysOfWeekStyle(
                            weekdayStyle: theme.textTheme.labelMedium!.copyWith(color: AppTheme.mutedText),
                            weekendStyle: theme.textTheme.labelMedium!.copyWith(color: AppTheme.mutedText),
                          ),
                          onPageChanged: cubit.showMonth,
                          onDaySelected: (day, _) => setState(() => _selected = isoDate(day)),
                          calendarBuilders: CalendarBuilders(
                            // Every day is drawn by us: filled by status, future days outlined.
                            prioritizedBuilder: (context, day, focused) => _DayCell(
                              day: day,
                              status: orders[isoDate(day)]?.status,
                              isToday: isSameDay(day, today),
                              isFuture: isoDate(day).compareTo(todayIso) > 0,
                              selected: isoDate(day) == _selected,
                              outside: day.month != focused.month,
                            ),
                          ),
                        ),
                        if (state.error != null)
                          ErrorView(message: state.error!, onRetry: cubit.retry)
                        else if (state.orders == null)
                          const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator())
                        else if (orders.isEmpty)
                          const Padding(padding: EdgeInsets.only(top: 8), child: Text('No deliveries this month.', textAlign: TextAlign.center)),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Wrap(
                            spacing: 14,
                            runSpacing: 6,
                            children: [
                              for (final st in _legend)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(width: 10, height: 10, decoration: BoxDecoration(color: AppTheme.statusColor(st), borderRadius: BorderRadius.circular(3))),
                                    const SizedBox(width: 4),
                                    Text(statusLabel(st), style: theme.textTheme.bodySmall),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Tap a day: its details open right here (no sheet).
                _DayDetail(date: _selected, order: orders[_selected], isFuture: _selected.compareTo(todayIso) > 0),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// One calendar cell: filled with the status colour (tint + dark text), outlined if it is a future
/// day with nothing planned yet, dark ring when selected.
class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.status, required this.isToday, required this.isFuture, required this.selected, required this.outside});

  final DateTime day;
  final String? status;
  final bool isToday;
  final bool isFuture;
  final bool selected;
  final bool outside;

  @override
  Widget build(BuildContext context) {
    final color = status == null ? null : AppTheme.statusColor(status!);
    final Color text = color ?? (isFuture ? AppTheme.brand : AppTheme.mutedText);
    return Opacity(
      opacity: outside ? 0.4 : 1,
      child: Container(
        margin: const EdgeInsets.all(2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color?.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          border: selected
              ? Border.all(color: const Color(0xFF101828), width: 2)
              : color == null && isFuture
              ? Border.all(color: const Color(0xFFC9DBF5), width: 1.5)
              : isToday
              ? Border.all(color: AppTheme.brand, width: 1.5)
              : null,
        ),
        child: Text('${day.day}', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: text, fontWeight: isToday ? FontWeight.w700 : FontWeight.w600)),
      ),
    );
  }
}

/// Details of the selected day: status, reason, items, total, delivery proof.
class _DayDetail extends StatelessWidget {
  const _DayDetail({required this.date, required this.order, required this.isFuture});

  final String date;
  final Order? order;
  final bool isFuture;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final o = order;
    final color = o == null ? AppTheme.statusColor('') : AppTheme.statusColor(o.status);
    final proof = o?.proof;
    final proofMs = proof?.estTimeMs ?? proof?.gpsTimeMs;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: color), // status colour strip
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(formatIsoDate(date, pattern: 'd MMMM'), style: theme.textTheme.titleMedium)),
                        if (o != null) StatusPill(statusLabel(o.status), color: color),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (o == null)
                      Text(isFuture ? 'Nothing is planned for this day.' : 'No delivery on this day.', style: theme.textTheme.bodyMedium)
                    else ...[
                      if (o.reason != null) Text('Reason: ${NotDeliveredReason.label(o.reason!)}', style: theme.textTheme.bodyMedium),
                      if (o.status == OrderStatus.notDelivered || o.status == OrderStatus.skippedLowBalance)
                        Text('You were not charged.', style: theme.textTheme.bodySmall),
                      if (o.status == OrderStatus.needsReview)
                        Text('Our team is checking this delivery. You are not charged unless it is confirmed.', style: theme.textTheme.bodySmall),
                      if (o.items.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        for (final item in o.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.qty} × ${item.name} (${item.unit})${item.source == 'reward'
                                        ? ' · reward'
                                        : item.source == 'addon'
                                        ? ' · add-on'
                                        : ''}',
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ),
                                Text(item.unitPaise == 0 ? 'Free' : formatPaise(item.qty * item.unitPaise), style: theme.textTheme.bodyMedium),
                              ],
                            ),
                          ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(child: Text('Total', style: theme.textTheme.titleSmall)),
                            Text(formatPaise(o.totalPaise), style: theme.textTheme.titleSmall),
                          ],
                        ),
                      ],
                      if (proofMs != null) ...[
                        const SizedBox(height: 8),
                        Text('Delivered at ${formatIstTime(DateTime.fromMillisecondsSinceEpoch(proofMs))} IST', style: theme.textTheme.bodySmall),
                      ],
                      if (proof?.photoUrl != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                          child: Image.network(proof!.photoUrl!, height: 160, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                        ),
                      ],
                      if (isFuture && o.status == OrderStatus.scheduled) Text('Change until the daily cutoff the night before.', style: theme.textTheme.bodySmall),
                      if (!isFuture && o.status != OrderStatus.scheduled) ...[const SizedBox(height: 10), _ComplaintRow(order: o)],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A past, resolved-or-outcome day: lets the customer raise a complaint, or
/// shows the one they already raised (and its resolution, once an admin acts).
class _ComplaintRow extends StatelessWidget {
  const _ComplaintRow({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) => StreamBuilder<Complaint?>(
    stream: getIt<CustomerRepository>().complaintOn(order.id),
    builder: (context, snap) {
      final complaint = snap.data;
      final theme = Theme.of(context);
      if (complaint == null) {
        return OutlinedButton.icon(
          onPressed: () => showComplaintSheet(context, order),
          icon: const Icon(Icons.report_problem_outlined, size: 18),
          label: const Text('Raise a complaint'),
        );
      }
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: const Color(0xFFF3F6FB), borderRadius: BorderRadius.circular(AppTheme.radiusSmall)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(complaint.isOpen ? Icons.hourglass_top : Icons.check_circle_outline, size: 18, color: complaint.isOpen ? AppTheme.mutedText : AppTheme.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    complaint.isOpen ? 'Complaint sent — waiting for our team' : 'Complaint resolved',
                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (!complaint.isOpen && complaint.refundPaise > 0) Text('Refunded ${formatPaise(complaint.refundPaise)} to your wallet.', style: theme.textTheme.bodySmall),
                  if (!complaint.isOpen && complaint.resolutionNote.isNotEmpty) Text(complaint.resolutionNote, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            if (complaint.isOpen)
              TextButton(onPressed: () => showComplaintSheet(context, order, existing: complaint), child: const Text('Edit')),
          ],
        ),
      );
    },
  );
}
