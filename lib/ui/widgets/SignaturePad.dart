import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Compact signature pad — captures strokes and exports PNG bytes.
class SignaturePad extends StatefulWidget {
  final double height;
  final Color penColor;
  final String? hint;

  const SignaturePad({
    super.key,
    this.height = 88,
    this.penColor = Colors.black87,
    this.hint,
  });

  @override
  SignaturePadState createState() => SignaturePadState();
}

class SignaturePadState extends State<SignaturePad> {
  final GlobalKey _boundaryKey = GlobalKey();
  final List<Offset?> _points = [];
  bool get hasSignature => _points.any((p) => p != null);

  void clear() {
    setState(() => _points.clear());
  }

  Future<ui.Image?> toImage() async {
    if (!hasSignature) return null;
    final boundary =
        _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    return boundary.toImage(pixelRatio: 2);
  }

  Future<List<int>?> toPngBytes() async {
    final image = await toImage();
    if (image == null) return null;
    final bd = await image.toByteData(format: ui.ImageByteFormat.png);
    return bd?.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        border: Border.all(color: const Color(0xFFD1D5DB)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Stack(
        children: [
          if (!hasSignature && (widget.hint ?? '').isNotEmpty)
            Center(
              child: Text(
                widget.hint!,
                style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11),
              ),
            ),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: RepaintBoundary(
              key: _boundaryKey,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (d) =>
                        setState(() => _points.add(d.localPosition)),
                    onPanUpdate: (d) =>
                        setState(() => _points.add(d.localPosition)),
                    onPanEnd: (_) => setState(() => _points.add(null)),
                    child: CustomPaint(
                      painter: _SignaturePainter(_points, widget.penColor),
                      size: Size(constraints.maxWidth, constraints.maxHeight),
                      child: SizedBox(
                        width: constraints.maxWidth,
                        height: constraints.maxHeight,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          // Drawn last so it sits above the pad and receives the tap.
          Positioned(
            top: 2,
            right: 2,
            child: Material(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(6),
              child: InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: clear,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Text(
                    'Clear',
                    style: TextStyle(
                      color: Color(0xFF374151),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<Offset?> points;
  final Color color;
  _SignaturePainter(this.points, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      if (p1 != null && p2 != null) {
        canvas.drawLine(p1, p2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter old) => true;
}
