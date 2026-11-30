import 'package:flutter/material.dart';
import 'package:get/get.dart';

class LoadingOverlay {
  static OverlayEntry? _entry;

  static void show(String text) {
    hide();
    final ctx = Get.overlayContext ?? Get.context ?? Get.key.currentContext;
    final overlay = ctx == null
        ? Get.key.currentState?.overlay
        : (Overlay.maybeOf(ctx, rootOverlay: true) ??
            Get.key.currentState?.overlay);
    if (overlay == null) return;

    _entry = OverlayEntry(
      builder: (_) => Material(
        color: Colors.black54,
        child: AbsorbPointer(
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    height: 36,
                    width: 36,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, color: Colors.black),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_entry!);
  }

  static void hide() {
    _entry?.remove();
    _entry = null;
  }
}
