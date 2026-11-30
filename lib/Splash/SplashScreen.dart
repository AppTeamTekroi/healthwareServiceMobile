import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/Login/loginScreen.dart';
import 'package:healthware/ui/color/appColor.dart';
import '../ui/Buttons/button.dart';
import '../ui/CommonBackground.dart';
import '../ui/assets/app_assets.dart';

class Splashscreen extends StatefulWidget {
  const Splashscreen({super.key});

  @override
  State<Splashscreen> createState() => _SplashscreenState();
}

class _SplashscreenState extends State<Splashscreen> {
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      body: LoginBackground(
        child: Column(
          children: [
            const SizedBox(height: 8),
            Image.asset(
              AppImagePaths.applogo,
              height: 44,
              width: width * 0.5,
              fit: BoxFit.contain,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'SERVICE AND SUPPORT',
                textAlign: TextAlign.center,
                style: GoogleFonts.oswald(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Image.asset(
                  AppImagePaths.loginScreenLogo1,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Text(
              'Easy way to manage\nservice & support',
              textAlign: TextAlign.center,
              style: GoogleFonts.oswald(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'This productive tool is designed to help you better manage your service and support conveniently.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
              child: ButtonBS(
                title: "Let's Start",
                textColor: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                width: width * 0.8,
                height: 50,
                padding: 5.0,
                backgroundColor: AppColors.primary,
                borderRadius: 25,
                onPressed: () async {
                  Get.to(() => const LoginScreen());
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
