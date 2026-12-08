import 'package:flutter/material.dart';

/// Small rounded note with an icon: the butter "Demo mode", "Changes close at 8:00 PM" and
/// similar hints. [warm] = butter background; otherwise brand tint.
class InfoPill extends StatelessWidget {
  const InfoPill(this.text, {super.key, this.icon = Icons.info_outline, this.warm = true});

  final String text;
  final IconData icon;
  final bool warm;

  @override
  Widget build(BuildContext context) {
    final bg = warm ? const Color(0xFFFFF4CC) : const Color(0xFFEEF4FD);
    final fg = warm ? const Color(0xFF6B4800) : const Color(0xFF0D47A1);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: fg))),
        ],
      ),
    );
  }
}
