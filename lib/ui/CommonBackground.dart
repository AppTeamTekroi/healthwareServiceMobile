import 'package:flutter/material.dart';

import 'assets/app_assets.dart';

class CommonBackground extends StatelessWidget {
  final Widget child; // This will wrap the content of each screen

  const CommonBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
     backgroundColor: Colors.transparent, // Optional, useful if wrapping in another Scaffold
      body: Stack(
        children: [
          Image.asset(
            AppImagePaths.background,
            fit: BoxFit.cover,
            height: double.infinity,
            width: double.infinity,
          ),
          Container(
           // color: Colors.black.withValues(alpha: 0.5), // transparent overlay
          ),
          child, // Your Column or content here
        ],
      )
    //  body:    Stack(
    //       children: [
    //         ColorFiltered(
    //           // colorFilter: ColorFilter.mode(
    //           //   // Colors.black.withValues(alpha: 0.9), // dull and semi-transparent effect
    //           //   // BlendMode.dstIn,
    //           // ),
    //           child: Image.asset(
    //             AppImagePaths.background,
    //             fit: BoxFit.cover,
    //             height: double.infinity,
    //             width: double.infinity,
    //           ),
    //         ),
    //         Container(
    //           color: Colors.black.withValues(alpha: 0.3), // additional transparent overlay
    //         ),
    //         child, // Your Column or content here
    //       ],
    //     )


    );
  }
}
class LoginBackground extends StatelessWidget{
  final Widget child; // This will wrap the content of each screen

  const LoginBackground({super.key, required this.child});


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              // Background Radial Gradients
              const BackgroundWidget(bottom: 0.65, right: 0.67, colors: [Color(0xFF46F080), Color(0xFF46F08A), Colors.white]),
              const BackgroundWidget(bottom: 0.58, left: 0.7, colors: [Color(0xFF2555FF), Color.fromRGBO(37, 85, 255, 0.25), Colors.white]),
              const BackgroundWidget(bottom: 0.3, right: 0.45, colors: [Color(0xFF46BDF0), Color.fromRGBO(70, 179, 240, 0.15), Colors.white]),
              const BackgroundWidget(bottom: 0.86, left: 0.48, colors: [Color(0xFFF0B646), Color.fromRGBO(240, 203, 70, 0.15), Colors.white]),
              const BackgroundWidget(top: 0.87, left: 0.4, colors: [Color(0xFFF0B646), Color.fromRGBO(240, 203, 70, 0.15), Colors.white]),

              // Child widget (Actual screen content)
              Positioned.fill(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: constraints.maxWidth > 600 ? 100 : 20, // Adjust padding for larger screens
                  ),
                  child: child,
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
          //shape: BoxShape.circle,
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

