import 'package:flutter/material.dart';

import '../theme.dart';

/// The six product drawings. Plain CustomPainter shapes (no image files, no flutter_svg),
/// copied from the symbols in design/ui_mockups.html, which draw on a 40 × 48 canvas.
enum ProductKind {
  bottle,
  pouch,
  curd,
  paneer,
  ghee,
  butter;

  /// Picks the drawing from the product's name, so a new product needs no code change:
  /// anything we don't recognise (toned milk, cow milk…) is a bottle.
  static ProductKind fromName(String name) {
    final n = name.toLowerCase();
    if (n.contains('curd') || n.contains('dahi')) return curd;
    if (n.contains('paneer')) return paneer;
    if (n.contains('ghee')) return ghee;
    // "buttermilk" is a drink, "butter" is the block.
    if (n.contains('butter') && !n.contains('buttermilk')) return butter;
    if (n.contains('buffalo') || n.contains('full cream') || n.contains('full_cream')) return pouch;
    return bottle;
  }
}

/// A product drawing of the given [height] (width follows the 40:48 shape).
class ProductArt extends StatelessWidget {
  const ProductArt(this.kind, {super.key, this.height = 32});

  /// Same, but chosen from the product name.
  ProductArt.forProduct(String name, {Key? key, double height = 32}) : this(ProductKind.fromName(name), key: key, height: height);

  final ProductKind kind;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size(height * 40 / 48, height), painter: _ProductPainter(kind)),
  );
}

/// Light grey-blue square holding a [ProductArt]: the thumbnail used in lists and tables.
class ProductThumb extends StatelessWidget {
  const ProductThumb(this.name, {super.key, this.size = 44});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF222A36) : const Color(0xFFEEF4FD),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: ProductArt.forProduct(name, height: size * 0.62),
    );
  }
}

class _ProductPainter extends CustomPainter {
  _ProductPainter(this.kind);

  final ProductKind kind;

  static const _blue = Color(0xFF1565C0);
  static const _deepBlue = Color(0xFF0D47A1);
  static const _tint = Color(0xFFE3F0FF);
  static const _brown = Color(0xFF6D4C41);
  static const _amber = Color(0xFFB26A00);
  static const _gold = Color(0xFFC49000);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40, size.height / 48);
    switch (kind) {
      case ProductKind.bottle:
        _bottle(canvas);
      case ProductKind.pouch:
        _pouch(canvas);
      case ProductKind.curd:
        _curd(canvas);
      case ProductKind.paneer:
        _paneer(canvas);
      case ProductKind.ghee:
        _ghee(canvas);
      case ProductKind.butter:
        _butter(canvas);
    }
  }

  Paint _fill(Color c) => Paint()..color = c;
  Paint _stroke(Color c, [double w = 2]) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeJoin = StrokeJoin.round;

  void _outlined(Canvas canvas, Path p, Color fill, Color line) {
    canvas.drawPath(p, _fill(fill));
    canvas.drawPath(p, _stroke(line));
  }

  void _roundRect(Canvas canvas, double x, double y, double w, double h, double r, Color fill, [Color? line]) {
    final rr = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r));
    canvas.drawRRect(rr, _fill(fill));
    if (line != null) canvas.drawRRect(rr, _stroke(line));
  }

  void _bottle(Canvas canvas) {
    final body = Path()
      ..moveTo(15, 3)
      ..lineTo(25, 3)
      ..lineTo(25, 10)
      ..lineTo(29, 16)
      ..lineTo(29, 43)
      ..arcToPoint(const Offset(26, 46), radius: const Radius.circular(3))
      ..lineTo(14, 46)
      ..arcToPoint(const Offset(11, 43), radius: const Radius.circular(3))
      ..lineTo(11, 16)
      ..lineTo(15, 10)
      ..close();
    _outlined(canvas, body, Colors.white, _blue);
    _roundRect(canvas, 14, 1, 12, 5, 1.5, _blue);
    canvas.drawRect(const Rect.fromLTWH(11, 24, 18, 8), _fill(_tint)); // label
  }

  void _pouch(Canvas canvas) {
    final body = Path()
      ..moveTo(10, 6)
      ..lineTo(30, 6)
      ..lineTo(33, 40)
      ..arcToPoint(const Offset(29, 44), radius: const Radius.circular(4))
      ..lineTo(11, 44)
      ..arcToPoint(const Offset(7, 40), radius: const Radius.circular(4))
      ..close();
    _outlined(canvas, body, Colors.white, _brown);
    final top = Path()
      ..moveTo(10, 6)
      ..lineTo(13, 2)
      ..lineTo(27, 2)
      ..lineTo(30, 6)
      ..close();
    canvas.drawPath(top, _fill(const Color(0xFF8D6E63)));
    canvas.drawCircle(const Offset(20, 25), 6, _fill(const Color(0xFFFFE8B0)));
  }

  void _curd(Canvas canvas) {
    final cup = Path()
      ..moveTo(7, 16)
      ..lineTo(33, 16)
      ..lineTo(30, 42)
      ..arcToPoint(const Offset(27, 45), radius: const Radius.circular(3))
      ..lineTo(13, 45)
      ..arcToPoint(const Offset(10, 42), radius: const Radius.circular(3))
      ..close();
    _outlined(canvas, cup, Colors.white, _deepBlue);
    final lid = Rect.fromCenter(center: const Offset(20, 16), width: 26, height: 8);
    canvas.drawOval(lid, _fill(_tint));
    canvas.drawOval(lid, _stroke(_deepBlue));
    canvas.drawLine(const Offset(11, 28), const Offset(29, 28), _stroke(AppTheme.butter, 3));
  }

  void _paneer(Canvas canvas) {
    final block = Path()
      ..moveTo(6, 20)
      ..lineTo(20, 13)
      ..lineTo(34, 20)
      ..lineTo(34, 36)
      ..lineTo(20, 43)
      ..lineTo(6, 36)
      ..close();
    _outlined(canvas, block, const Color(0xFFFFFDF5), _brown);
    final edges = Path()
      ..moveTo(6, 20)
      ..lineTo(20, 27)
      ..lineTo(34, 20)
      ..moveTo(20, 27)
      ..lineTo(20, 43);
    canvas.drawPath(edges, _stroke(const Color(0xFF8D6E63)));
  }

  void _ghee(Canvas canvas) {
    _roundRect(canvas, 9, 12, 22, 32, 5, const Color(0xFFFFD54F), _amber);
    _roundRect(canvas, 8, 6, 24, 8, 2, _amber);
    _roundRect(canvas, 13, 22, 14, 10, 2, const Color(0xFFFFF8E1));
  }

  void _butter(Canvas canvas) {
    _roundRect(canvas, 5, 18, 30, 18, 3, const Color(0xFFFFE082), _gold);
    canvas.drawLine(const Offset(5, 24), const Offset(35, 24), _stroke(_gold));
    _roundRect(canvas, 9, 12, 16, 8, 2, const Color(0xFFFFF3C4), _gold);
  }

  @override
  bool shouldRepaint(_ProductPainter old) => old.kind != kind;
}
