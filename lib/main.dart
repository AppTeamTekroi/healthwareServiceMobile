import 'dart:ui';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:healthware/Login/loginScreen.dart';
import 'package:healthware/Splash/SplashScreen.dart';
import 'package:healthware/managerFeatures/ManagerScreen/ManagerServiceScreen.dart';
import 'Login/login_controller.dart';
import 'enginnerFeatures/enginnerNavBar.dart';
import 'customerFeatures/controller/global_controller.dart';
import 'customerFeatures/customerNavBar.dart';
import 'managerFeatures/managerNavBar.dart';
import 'notification_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]).then((_) async {
    runApp(const MyApp());
    await _startMobileServices();

  });
}

/// Push messaging needs a native Firebase app. Web has no Firebase web config,
/// and a failed init used to stop the app before any screen was drawn.
Future<void> _startMobileServices() async {
  if (kIsWeb) return;
  await Firebase.initializeApp();
  await FirebaseMessaging.instance.requestPermission();
  await initFCM();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  Future<Map<String, dynamic>> _checkLoginStatus() async {
    final LoginController loginController = Get.put(LoginController());
    await loginController.loadLoginState();
   // return loginController.isLogin.value;
    return {
      "isLogin": loginController.isLogin.value,
      "loginType": loginController.loginType ?? 1,
    };
  }
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: "Healthware",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: FutureBuilder<Map<String, dynamic>>(
        future: _checkLoginStatus(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          } else {
            if (snapshot.hasData && snapshot.data!["isLogin"] == true) {
              int loginType = snapshot.data!["loginType"];

              // ✅ Ensure correct BottomNav is shown
              if (loginType == 1) {
                return BottomNav();  // Customer Navigation
              } else if (loginType == 2) {
                return EnginnerBottomNav();  // Engineer Navigation
              } else if ([3,4].contains(loginType)){
                return ManagerBottomNav();
              } else {
                return Splashscreen(); // Default to Customer if `loginType` is invalid
              }
            } else {
              return const Splashscreen();
            }
          }
        },
      ),

    );
  }
}



