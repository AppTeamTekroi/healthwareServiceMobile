import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SwipeToConfirm extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onConfirmed;
  final double height;

  const SwipeToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.icon = Icons.arrow_forward_ios,
    this.backgroundColor = const Color(0xFFFA8C16),
    this.foregroundColor = Colors.white,
    this.height = 56,
  });

  @override
  State<SwipeToConfirm> createState() => _SwipeToConfirmState();
}

class _SwipeToConfirmState extends State<SwipeToConfirm> {
  double _dx = 0;
  bool _completed = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final thumbSize = widget.height - 8;
        final maxDrag = maxWidth - thumbSize - 8;

        return Container(
          height: widget.height,
          width: maxWidth,
          decoration: BoxDecoration(
            color: widget.backgroundColor.withOpacity(0.18),
            borderRadius: BorderRadius.circular(widget.height / 2),
            border: Border.all(
                color: widget.backgroundColor.withOpacity(0.35), width: 1),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                _completed ? 'Confirmed' : widget.label,
                style: GoogleFonts.inter(
                  color: widget.backgroundColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  letterSpacing: 0.3,
                ),
              ),
              Positioned(
                left: 4 + _dx,
                top: 4,
                child: GestureDetector(
                  onHorizontalDragUpdate: (d) {
                    if (_completed) return;
                    setState(() {
                      _dx = (_dx + d.delta.dx).clamp(0.0, maxDrag);
                    });
                  },
                  onHorizontalDragEnd: (_) {
                    if (_dx >= maxDrag * 0.85) {
                      setState(() {
                        _dx = maxDrag;
                        _completed = true;
                      });
                      widget.onConfirmed();
                    } else {
                      setState(() => _dx = 0);
                    }
                  },
                  child: Container(
                    width: thumbSize,
                    height: thumbSize,
                    decoration: BoxDecoration(
                      color: widget.backgroundColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: widget.backgroundColor.withOpacity(0.4),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(widget.icon,
                        color: widget.foregroundColor, size: 18),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
