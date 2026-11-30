import 'package:flutter/material.dart';

import 'assets/app_assets.dart';
import 'color/appColor.dart';
import 'hw_safe.dart';

/// Shared screen surface.
/// - [withImage] true (default): original customer backdrop (`bg.png`)
/// - [withImage] false: clean light surface (engineer / manager)
class CommonBackground extends StatelessWidget {
  final Widget child;
  final bool withImage;

  const CommonBackground({
    super.key,
    required this.child,
    this.withImage = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!withImage) {
      return ColoredBox(
        color: AppColors.hwBg,
        child: child,
      );
    }

    return Stack(
      children: [
        Image.asset(
          AppImagePaths.background,
          fit: BoxFit.cover,
          height: double.infinity,
          width: double.infinity,
        ),
        child,
      ],
    );
  }
}

/// Existing customer login design (gradient orbs + content).
/// Red-man illustration is shown in [LoginScreen] content as before.
class LoginBackground extends StatelessWidget {
  final Widget child;

  const LoginBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    // No inner Scaffold — Splash/Login already have one. A nested Scaffold
    // can zero MediaQuery.padding so SafeArea misses the 3-button nav bar.
    return ColoredBox(
      color: Colors.white,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              const BackgroundWidget(
                  bottom: 0.65,
                  right: 0.67,
                  colors: [Color(0xFF46F080), Color(0xFF46F08A), Colors.white]),
              const BackgroundWidget(
                  bottom: 0.58,
                  left: 0.7,
                  colors: [
                    Color(0xFF2555FF),
                    Color.fromRGBO(37, 85, 255, 0.25),
                    Colors.white
                  ]),
              const BackgroundWidget(
                  bottom: 0.3,
                  right: 0.45,
                  colors: [
                    Color(0xFF46BDF0),
                    Color.fromRGBO(70, 179, 240, 0.15),
                    Colors.white
                  ]),
              const BackgroundWidget(
                  bottom: 0.86,
                  left: 0.48,
                  colors: [
                    Color(0xFFF0B646),
                    Color.fromRGBO(240, 203, 70, 0.15),
                    Colors.white
                  ]),
              const BackgroundWidget(
                  top: 0.87,
                  left: 0.4,
                  colors: [
                    Color(0xFFF0B646),
                    Color.fromRGBO(240, 203, 70, 0.15),
                    Colors.white
                  ]),
              Positioned.fill(
                child: SafeArea(
                  bottom: false,
                  child: HwSafeBottom(
                    extra: 12,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: constraints.maxWidth > 600 ? 100 : 20,
                      ),
                      child: child,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class BackgroundWidget extends StatelessWidget {
  final double? top, bottom, left, right;
  final List<Color> colors;

  const BackgroundWidget({
    Key? key,
    this.top,
    this.bottom,
    this.left,
    this.right,
    required this.colors,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Positioned(
      top: top != null ? height * top! : null,
      bottom: bottom != null ? height * bottom! : null,
      left: left != null ? width * left! : null,
      right: right != null ? width * right! : null,
      child: Container(
        width: 200,
        height: 200,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: colors.map((color) => color.withOpacity(0.1)).toList(),
            center: Alignment.center,
            radius: 0.5,
          ),
        ),
      ),
    );
  }
}
