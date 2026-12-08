import 'package:flutter/material.dart';

import '../theme.dart';

/// What sits at the end of an [OptionCard] row.
enum OptionTrailing { none, radio, chevron }

/// THE choice widget of all three apps: one look for frequency, products, recharge amounts,
/// plan actions and the rider's not-delivered reasons (design/ui_mockups.html).
///
/// * horizontal (default): icon tile · title + subtitle · radio or chevron
/// * [vertical]: a compact tile for grids and horizontal pickers (product, amount)
/// * [selected]: tinted fill + 2 px border in [accent] (brand blue; the rider uses red for "not delivered")
/// * [ribbon]: small butter tag hanging over the top-right corner (e.g. "+₹100 bonus")
class OptionCard extends StatelessWidget {
  const OptionCard({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.iconBackground,
    this.leading,
    this.selected = false,
    this.trailing = OptionTrailing.none,
    this.trailingWidget,
    this.ribbon,
    this.accent = AppTheme.brand,
    this.onAccent = Colors.white,
    this.vertical = false,
    this.titleStyle,
    this.onTap,
  });

  final String title;
  final String? subtitle;

  /// Icon inside the 40 × 40 tile. Use [leading] instead for something custom (a product drawing).
  final IconData? icon;
  final Color? iconColor;
  final Color? iconBackground;
  final Widget? leading;

  final bool selected;
  final OptionTrailing trailing;

  /// Replaces the radio/chevron, e.g. an "Add" button or an "Earned" chip.
  final Widget? trailingWidget;
  final String? ribbon;

  /// Border / radio / selected icon colour, and the icon colour on top of it.
  final Color accent;
  final Color onAccent;
  final bool vertical;
  final TextStyle? titleStyle;
  final VoidCallback? onTap;

  static const double _borderWidth = 2;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final base = dark ? AppTheme.riderCard : Colors.white;
    final muted = dark ? AppTheme.riderMuted : AppTheme.mutedText;
    final idleBorder = dark ? AppTheme.riderBorder : const Color(0xFFE1E7F0);
    final fill = selected ? Color.alphaBlend(accent.withValues(alpha: dark ? 0.14 : 0.07), base) : base;

    final tile = leading ?? (icon == null ? null : _IconTile(
      icon: icon!,
      background: selected ? accent : (iconBackground ?? (dark ? AppTheme.riderRaised : const Color(0xFFEEF4FD))),
      color: selected ? onAccent : (iconColor ?? (dark ? theme.colorScheme.onSurface : AppTheme.brand)),
    ));

    final titleText = Text(title, style: titleStyle ?? theme.textTheme.titleSmall);
    final subText = subtitle == null ? null : Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(color: muted));

    final Widget content;
    if (vertical) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ?tile,
          if (tile != null) const SizedBox(height: 6),
          titleText,
          ?subText,
        ],
      );
    } else {
      content = Row(
        children: [
          if (tile != null) ...[tile, const SizedBox(width: 12)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [titleText, ?subText]),
          ),
          if (trailingWidget != null) ...[const SizedBox(width: 8), trailingWidget!]
          else if (trailing == OptionTrailing.radio) ...[const SizedBox(width: 8), _Radio(selected: selected, accent: accent, dark: dark)]
          else if (trailing == OptionTrailing.chevron) ...[const SizedBox(width: 8), Icon(Icons.chevron_right, color: muted)],
        ],
      );
    }

    final card = Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: trailing == OptionTrailing.radio || vertical,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? accent : idleBorder, width: selected ? _borderWidth : 1.5),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: vertical ? 0 : 56),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: vertical ? 6 : 14, vertical: vertical ? 10 : 12),
              child: vertical ? Center(child: content) : content,
            ),
          ),
        ),
      ),
    );

    if (ribbon == null) return card;
    // The ribbon hangs 8 px above the card, so the parent must leave that room (see Wallet grid).
    return Stack(
      clipBehavior: Clip.none,
      children: [
        card,
        Positioned(top: -8, right: 10, child: _Ribbon(text: ribbon!)),
      ],
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon, required this.background, required this.color});

  final IconData icon;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppTheme.radiusSmall)),
    child: Icon(icon, color: color, size: 22),
  );
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected, required this.accent, required this.dark});

  final bool selected;
  final Color accent;
  final bool dark;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 120),
    width: 20,
    height: 20,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      // Selected = thick ring so only a small hole is left in the middle (the mockup's "6 px brand fill").
      border: Border.all(color: selected ? accent : (dark ? const Color(0xFF4B5666) : const Color(0xFFB7C3D4)), width: selected ? 6 : 1.5),
    ),
  );
}

class _Ribbon extends StatelessWidget {
  const _Ribbon({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
    decoration: BoxDecoration(color: AppTheme.butter, borderRadius: BorderRadius.circular(8)),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: const Color(0xFF3D2A00), fontWeight: FontWeight.w700),
    ),
  );
}
