import 'dart:ui';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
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
  ]).then((_) async{
    await Firebase.initializeApp();
    await FirebaseMessaging.instance.requestPermission();
    await initFCM();
    runApp(const MyApp());
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  Future<Map<String, dynamic>> _checkLoginStatus() async {
    final LoginController loginController = Get.put(LoginController());
    await loginController.loadLoginState();
  //  return loginController.isLogin.value;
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





// class MyHomePage extends StatefulWidget {
//   const MyHomePage({super.key, required this.title});
//   final String title;
//
//   @override
//   State<MyHomePage> createState() => _MyHomePageState();
// }
//
// class _MyHomePageState extends State<MyHomePage> {
//   late InAppWebViewController _webViewController;
//   final String _url = 'https://healthwareindia.com/';  // Use string URL
//   bool _isLoading = true; // Flag to track loading state
//
//   @override
//   void initState() {
//     super.initState();
//
//   }
  //
  // @override
  // Widget build(BuildContext context) {
  //   final h = MediaQuery.of(context).size.height;
  //   final w= MediaQuery.of(context).size.width;
  //   return Scaffold(
  //     body: Stack(
  //       children: [
  //         Container(
  //           width: 150,
  //           height: 200,
  //           decoration: BoxDecoration(
  //             shape: BoxShape.circle, // Ensures it's a circle
  //             gradient: RadialGradient(
  //               center: Alignment.center,
  //               radius: 0.01,
  //               colors: [
  //                 Color.fromRGBO(70, 240, 128, 1.0),
  //                 Color.fromRGBO(70, 240, 138, 0.15),
  //               ],
  //             ),
  //           ),
  //         ),
  //
  //         Padding(
  //           padding: const EdgeInsets.only(top: 20),
  //           child: InAppWebView(
  //             initialUrlRequest: URLRequest(url: WebUri(_url)), // Use WebUri
  //             onWebViewCreated: (InAppWebViewController controller) {
  //               _webViewController = controller;
  //             },
  //             onLoadStart: (controller, url) {
  //               setState(() {
  //                 _isLoading = true; // Show loading indicator when page starts loading
  //               });
  //               print("WebView started loading: $url");
  //             },
  //             onLoadStop: (controller, url) {
  //               setState(() {
  //                 _isLoading = false; // Hide loading indicator when page finishes loading
  //               });
  //               print("WebView finished loading: $url");
  //             },
  //           ),
  //         ),
  //
  //         if (_isLoading)
  //           Center(
  //             child: CircularProgressIndicator(color: Colors.red,),
  //           ),
  //       ],
  //     ),
  //     floatingActionButton: FloatingActionButton.extended(
  //       backgroundColor: Colors.red,
  //       onPressed: () {
  //         Get.to(() => LoginScreen()); // Navigate to LoginScreen
  //         print("Login button pressed.");
  //       },
  //       label: const Text(
  //         'Login',
  //         style: TextStyle(color: Colors.white),
  //       ),
  //       icon: const Icon(
  //         Icons.login,
  //         color: Colors.white,
  //       ),
  //     ),
  //   );
  //}
//}

