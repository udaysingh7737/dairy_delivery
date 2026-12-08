import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared/shared.dart' show AppTheme;

/// Six OTP boxes. One hidden TextField holds the digits (so typing, deleting, paste and
/// SMS autofill all just work) and the boxes only draw them; the next empty box is highlighted.
class OtpBoxes extends StatefulWidget {
  const OtpBoxes({super.key, required this.controller, this.enabled = true, this.onSubmitted});

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback? onSubmitted;

  @override
  State<OtpBoxes> createState() => _OtpBoxesState();
}

class _OtpBoxesState extends State<OtpBoxes> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_redraw);
    _focus.addListener(_redraw);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_redraw);
    _focus.dispose();
    super.dispose();
  }

  void _redraw() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    final active = _focus.hasFocus ? text.length.clamp(0, 5) : -1;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _focus.requestFocus(),
      child: Stack(
        children: [
          Row(
            children: [
              for (var i = 0; i < 6; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: _Box(char: i < text.length ? text[i] : '', highlighted: i == active)),
              ],
            ],
          ),
          // The real input: invisible, but it receives the keyboard.
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                autofocus: true,
                enabled: widget.enabled,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                showCursor: false,
                enableInteractiveSelection: false,
                onSubmitted: (_) => widget.onSubmitted?.call(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.char, required this.highlighted});

  final String char;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 120),
    height: 52,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      border: Border.all(color: highlighted ? AppTheme.brand : const Color(0xFFC9DBF5), width: highlighted ? 2 : 1.5),
    ),
    child: Text(char, style: Theme.of(context).textTheme.headlineSmall),
  );
}
