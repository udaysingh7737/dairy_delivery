import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/effective_dialog.dart';
import '../../../core/labels.dart';
import '../../../core/widgets.dart';
import '../../addon/ui/add_on_sheet.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../auth/ui/profile_page.dart';
import '../cubit/home_cubit.dart';

/// Home answers one question first: "what comes tomorrow, and can I still change it?"
/// Layout (design/ui_mockups.html): blue header, wallet + streak cards overlapping it,
/// the tomorrow card, then four quick actions.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => HomeCubit(getIt(), getIt()),
      child: Scaffold(
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light, // white status-bar icons on the blue header
          child: BlocBuilder<HomeCubit, HomeState>(
            builder: (context, state) {
              if (state.error != null) {
                return SafeArea(child: ErrorView(message: state.error!, onRetry: () => context.read<HomeCubit>().retry()));
              }
              if (state.isLoading) return const LoadingView();
              return _HomeBody(state: state);
            },
          ),
        ),
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({required this.state});

  final HomeState state;

  /// The cards overlap the bottom [_overlap] px of the blue header.
  static const double _overlap = 56;

  String _greeting() {
    final hour = toIst().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final headerHeight = top + 128;
    final name = state.user?.name.split(' ').first;
    return SingleChildScrollView(
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: headerHeight,
            child: Container(
              padding: EdgeInsets.fromLTRB(16, top + 12, 4, 0),
              decoration: const BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [AppTheme.brand, AppTheme.brandDeep]),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppTheme.radiusSheet)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_greeting(), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFCFE0FF))),
                        Text(name == null ? 'Hello' : 'Hello, $name', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Badges',
                    icon: const Icon(Icons.military_tech_outlined, color: Colors.white),
                    onPressed: () => context.push('/badges'),
                  ),
                  PopupMenuButton<String>(
                    iconColor: Colors.white,
                    onSelected: (v) async {
                      if (v == 'edit') {
                        final user = state.user;
                        if (user != null) {
                          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProfilePage(existing: user)));
                        }
                        return;
                      }
                      final auth = context.read<AuthCubit>();
                      if (await confirmSignOut(context)) auth.signOut();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Edit profile'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'signout',
                        child: ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: Icon(Icons.logout), title: Text('Sign out')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, headerHeight - _overlap, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Same height, top-aligned: the streak text wraps to more lines than the wallet's.
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _WalletCard(balancePaise: state.wallet!.balancePaise, low: state.lowBalance)),
                      const SizedBox(width: 10),
                      Expanded(child: _StreakCard(streak: state.streak!)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if ((state.user?.bottlesOut ?? 0) > 0) ...[
                  InfoPill('${state.user!.bottlesOut} returnable bottle${state.user!.bottlesOut == 1 ? '' : 's'} with you', icon: Icons.local_drink_outlined),
                  const SizedBox(height: 12),
                ],
                if (state.lowBalance) ...[_LowBalanceBanner(state: state), const SizedBox(height: 12)],
                _TomorrowCard(state: state),
                const SizedBox(height: 16),
                Text('Quick actions', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                _QuickActions(state: state),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// White rounded panel used by every block on this screen.
class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = const EdgeInsets.all(16), this.color = Colors.white, this.borderColor = AppTheme.cardBorder, this.onTap});

  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final Color borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusCard), side: BorderSide(color: borderColor)),
    child: InkWell(
      customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusCard)),
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

class _WalletCard extends StatelessWidget {
  const _WalletCard({required this.balancePaise, required this.low});

  final int balancePaise;
  final bool low;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Panel(
      padding: const EdgeInsets.all(14),
      onTap: () => context.go('/wallet'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Wallet', style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          // The balance turns red when it will not cover the next days.
          Text(formatPaise(balancePaise), style: theme.textTheme.titleLarge?.copyWith(color: low ? const Color(0xFFC62828) : null)),
          const SizedBox(height: 4),
          Text('Recharge ›', style: theme.textTheme.labelMedium?.copyWith(color: AppTheme.brand)),
        ],
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.streak});

  final Streak streak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final next = streak.nextMilestone;
    return _Panel(
      padding: const EdgeInsets.all(14),
      onTap: () => context.push('/badges'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Delivery streak', style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Text('🔥 ${streak.current} days', style: theme.textTheme.titleLarge),
          if (next != null) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: LinearProgressIndicator(
                value: streak.current / next,
                minHeight: 6,
                backgroundColor: const Color(0xFFFFF0BF),
                color: AppTheme.butter,
              ),
            ),
            const SizedBox(height: 4),
            Text('${next - streak.current} to ${milestoneReward(next)}', style: theme.textTheme.bodySmall),
          ] else ...[
            const SizedBox(height: 6),
            Text('All milestones reached!', style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

class _LowBalanceBanner extends StatelessWidget {
  const _LowBalanceBanner({required this.state});

  final HomeState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = state.settings!.lowBalanceDays;
    return _Panel(
      color: const Color(0xFFFFF3E0),
      borderColor: const Color(0xFFFFD8A8),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFFEF6C00)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Low balance', style: theme.textTheme.titleSmall),
                Text(
                  'Your plans cost about ${formatPaise(state.dailyCostPaise)} a day. '
                  'Keep at least ${formatPaise(state.dailyCostPaise * days)} ($days days) so deliveries are not skipped.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF6C00),
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              textStyle: theme.textTheme.labelMedium,
            ),
            onPressed: () => context.go('/wallet'),
            child: const Text('Recharge'),
          ),
        ],
      ),
    );
  }
}

class _TomorrowCard extends StatelessWidget {
  const _TomorrowCard({required this.state});

  final HomeState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final order = state.tomorrowOrder;
    final cutoff = formatHHmm(state.settings!.cutoff);
    final locked = state.tomorrowLocked;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Tomorrow · ${formatIsoDate(state.tomorrow)}', style: theme.textTheme.titleMedium)),
              if (order != null) StatusPill(statusLabel(order.status), color: AppTheme.statusColor(order.status)),
            ],
          ),
          const SizedBox(height: 10),
          // Lock line: butter when locked, blue with a live countdown while still editable.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: locked ? const Color(0xFFFFF4CC) : const Color(0xFFEEF4FD),
              borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
            ),
            child: Row(
              children: [
                Icon(locked ? Icons.lock : Icons.lock_open, size: 18, color: locked ? const Color(0xFF6B4800) : AppTheme.brandDeep),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    locked ? "Locked — it's past $cutoff. Changes now apply from the day after." : 'You can change this until $cutoff tonight.',
                    style: theme.textTheme.bodySmall?.copyWith(color: locked ? const Color(0xFF6B4800) : AppTheme.brandDeep),
                  ),
                ),
                if (!locked) _CutoffCountdown(cutoff: state.settings!.cutoff),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (order == null)
            _NoOrder(hasPlans: state.activeSubscriptions.isNotEmpty)
          else if (order.items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text('No delivery on this day (${statusLabel(order.status).toLowerCase()}).', style: theme.textTheme.bodyMedium?.copyWith(color: AppTheme.mutedText)),
            )
          else ...[
            for (final item in order.items)
              _ItemRow(item: item, product: item.source == 'addon' ? (state.products ?? const {})[item.productId] : null),
            const Divider(height: 20, color: Color(0xFFD6E0EE)),
            Row(
              children: [
                Expanded(child: Text('Total', style: theme.textTheme.titleSmall)),
                Text(formatPaise(order.totalPaise), style: theme.textTheme.titleMedium),
              ],
            ),
            if (order.status == OrderStatus.skippedLowBalance)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Skipped because your wallet could not cover it at cutoff.',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item, this.product});

  final OrderItem item;

  /// Set only for an add-on item whose product is loaded: makes the row
  /// tappable to edit the quantity or remove it from tomorrow's order.
  final Product? product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Small tag after the name: where this line came from.
    final tag = item.source == 'reward' ? 'reward' : (item.source == 'addon' ? 'add-on' : null);
    final editable = product != null;
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          ProductThumb(item.name, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '${item.qty} × ${item.name}'),
                      if (tag != null)
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(color: const Color(0xFFFFF4CC), borderRadius: BorderRadius.circular(99)),
                              child: Text(tag, style: theme.textTheme.labelMedium?.copyWith(color: const Color(0xFF6B4800))),
                            ),
                          ),
                        ),
                    ],
                  ),
                  style: theme.textTheme.titleSmall,
                ),
                Text(item.unit, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          Text(item.unitPaise == 0 ? 'Free' : formatPaise(item.qty * item.unitPaise), style: theme.textTheme.titleSmall),
          if (editable) ...[const SizedBox(width: 4), Icon(Icons.edit_outlined, size: 18, color: AppTheme.mutedText)],
        ],
      ),
    );
    if (!editable) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        onTap: () => showAddOnSheet(context, product!, initialQty: item.qty),
        child: content,
      ),
    );
  }
}

/// "1h 18m" until the cutoff, refreshed every 20 s. Display only: the server enforces the cutoff.
class _CutoffCountdown extends StatefulWidget {
  const _CutoffCountdown({required this.cutoff});

  final String cutoff; // "20:00" IST

  @override
  State<_CutoffCountdown> createState() => _CutoffCountdownState();
}

class _CutoffCountdownState extends State<_CutoffCountdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = toIst();
    final parts = widget.cutoff.split(':');
    final left = int.parse(parts[0]) * 60 + int.parse(parts[1]) - (now.hour * 60 + now.minute);
    if (left <= 0) return const SizedBox.shrink();
    final text = left >= 60 ? '${left ~/ 60}h ${left % 60}m' : '${left}m';
    return Text(text, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppTheme.brandDeep));
  }
}

class _NoOrder extends StatelessWidget {
  const _NoOrder({required this.hasPlans});

  final bool hasPlans;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.mutedText);
    if (hasPlans) return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text('No delivery tomorrow for your plans.', style: muted));
    return Row(
      children: [
        Expanded(child: Text('No active plan yet.', style: muted)),
        FilledButton.tonal(onPressed: () => context.push('/catalogue'), child: const Text('Browse products')),
      ],
    );
  }
}

/// 2 × 2 grid of actions. Skip runs here (same call as on each plan's manage page).
class _QuickActions extends StatefulWidget {
  const _QuickActions({required this.state});

  final HomeState state;

  @override
  State<_QuickActions> createState() => _QuickActionsState();
}

class _QuickActionsState extends State<_QuickActions> {
  bool _busy = false;

  Future<void> _skip() async {
    final sure = await confirmDialog(
      context,
      title: 'Skip tomorrow?',
      message: 'No delivery on ${formatIsoDate(widget.state.tomorrow)}. You won\'t be charged for it.',
      confirmLabel: 'Yes, skip',
      cancelLabel: 'Keep delivery',
      icon: Icons.skip_next,
    );
    if (!sure || !mounted) return;
    setState(() => _busy = true);
    try {
      final result = await context.read<HomeCubit>().skipTomorrow();
      if (result == null || !mounted) return;
      await showEffectiveSheet(
        context,
        title: 'Skip saved',
        message: effectiveMessage(action: 'skip', result: result, cutoff: widget.state.settings!.cutoff),
        days: skipDays(requested: widget.state.tomorrow, result: result),
      );
    } catch (e) {
      showSnack(friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final order = state.tomorrowOrder;
    final canSkip = order != null && order.status == OrderStatus.scheduled && order.items.any((i) => i.source == 'sub');
    final nextDay = formatIsoDate(addDaysIso(state.tomorrow, 1), pattern: 'EEE');
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, mainAxisExtent: 112),
      children: [
        _ActionCard(
          icon: Icons.skip_next,
          tile: const Color(0xFFEEEEEE),
          color: const Color(0xFF424242),
          title: 'Skip tomorrow',
          subtitle: state.tomorrowLocked ? 'Applies from $nextDay' : 'Till ${formatHHmm(state.settings!.cutoff)}',
          busy: _busy,
          onTap: canSkip && !_busy ? _skip : null,
        ),
        _ActionCard(
          icon: Icons.add_shopping_cart,
          tile: const Color(0xFFFFF4CC),
          color: const Color(0xFFB26A00),
          title: 'Add extra',
          subtitle: 'One time, tomorrow',
          onTap: () => context.push('/catalogue'),
        ),
        _ActionCard(
          icon: Icons.pause_circle_outline,
          tile: const Color(0xFFE0F2F1),
          color: const Color(0xFF00838F),
          title: 'Pause / vacation',
          subtitle: 'Pick dates',
          onTap: () => context.go('/plans'),
        ),
        _ActionCard(
          icon: Icons.add_circle_outline,
          tile: AppTheme.brandTint,
          color: AppTheme.brand,
          title: 'New plan',
          subtitle: 'Daily, alternate, days',
          onTap: () => context.push('/subscribe'),
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.tile,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.busy = false,
  });

  final IconData icon;
  final Color tile;
  final Color color;
  final String title;
  final String subtitle;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onTap != null || busy;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: AppTheme.cardBorder)),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: tile, borderRadius: BorderRadius.circular(AppTheme.radiusSmall)),
                  child: busy
                      ? Padding(padding: const EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2, color: color))
                      : Icon(icon, color: color),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleSmall),
                    Text(subtitle, style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
