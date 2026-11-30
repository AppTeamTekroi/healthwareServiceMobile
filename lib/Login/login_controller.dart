import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:healthware/Login/loginScreen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/API/URLConst.dart';
import 'login_source.dart';
import 'package:http/http.dart' as http;


class LoginController extends GetxController {
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();
  final AuthService authService = AuthService();

  var otpVisibility = false.obs;
  var isPasswordVisible = true.obs;
  var Password = "".obs;
  var isLoading = false.obs;
  var isLogin = false.obs;
  var UserName = "".obs;
  var token = '';
  var loginType;
  var Name = '';
  var userId = 0;
  var getuser = 0.obs;
  void togglePasswordVisibility() {
    isPasswordVisible.toggle();
  }

  @override
  void onInit() {
    super.onInit();
    loadLoginState();

  }

  Future<dynamic> loadLoginState() async {

    final prefs = await SharedPreferences.getInstance();
    isLogin.value = prefs.getBool('isLogin') ?? false;
    token = prefs.getString("token") ?? prefs.getString("access_token") ?? '';
    loginType = prefs.getInt("loginType") ?? 0;

    print("token in pref $token");

  }


  Future<String> getFCMToken() async {
    final messaging = FirebaseMessaging.instance;

    await messaging.requestPermission();

    String? fcmToken;

    if (Platform.isIOS) {
      String? apns = await messaging.getAPNSToken();

      if (apns == null) {
        print("❌ APNS not ready (simulator or permission issue)");
        return ""; // ✅ return empty string
      }

      fcmToken = await messaging.getToken();
    } else {
      fcmToken = await messaging.getToken();
    }

    print("✅ FCM Token: $fcmToken");

    return fcmToken ?? "";
  }


  Future<dynamic> getOtp() async {
    String fcmToken = await getFCMToken();
    if(fcmToken.isEmpty){
      return;
    }

    final body = jsonEncode({
      "mobile": UserName.value,
      "fcm_token": fcmToken,
    });
    print(body);
       await http.post(
          Uri.parse(URLConst.baseURL+URLConst.generateOtp),
          body: body,
         headers: {
           'Content-Type': 'application/json',
           'Accept': 'application/json',
         },
      );
  }


      Future<dynamic> loginUser() async {
    // final String UserName = usernameController.text;
    // final String Password = passwordController.text;
        final pass = int.tryParse( Password.value);
    try {
      isLoading.value = true;
      var response = await authService.login(
        UserName.value,pass!
      );
      var responseData;
     print(response);
      response.fold(
            (failure) {
          responseData .clear();
          print('Failure in login  : ${failure.message}');
          responseData = 'Failure in login: ${failure.message}';
        },
            (res) => responseData = res,
      );

      if (responseData is Map && responseData['status'] == true) {
        isLogin.value = true;
        token = '${responseData['access_token'] ?? ''}';
        loginType = responseData['role'] ?? loginType;
        userId = int.tryParse('${responseData['id'] ?? 0}') ?? 0;
        Name = '${responseData['name'] ?? ''}';
        await saveLoginState(role: int.tryParse('${responseData['role'] ?? ''}'));
      } else {
        isLogin.value = false;
        await saveLoginState();
      }

      return responseData;
    } catch (e) {
      print('Exception: $e');
      throw Exception('Failed to login: $e');
    } finally {
      isLoading.value = false;
    }
  }
  Future<bool> logOutUser() async {

    isLogin.value = false;
    token = '';
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt("userId");
    final body = jsonEncode({
      "user_id": id,
    });
    print(body);
    print('${URLConst.baseURL}mobile_logout');
   final result = await http.post(
      Uri.parse('${URLConst.baseURL}mobile_logout'),
      body: body,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );
   print(result.body);
    final decodedResponse = jsonDecode(result.body);

    if(decodedResponse['status'] == true) {
      isLogin.value = false;
      token = '';
      await saveLoginState();
      return true;
    }else{
      return false;
    }
  }

  Future<void> saveLoginState({int? role}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLogin', isLogin.value);

    if (isLogin.value && token.isNotEmpty) {
      await prefs.setString('token', token);
      await prefs.setInt('loginType', loginType ?? 1);
      if (userId > 0) {
        await prefs.setInt('userId', userId);
      }
      if (role != null && role > 0) {
        await prefs.setInt('role', role);
      }
    } else if (!isLogin.value) {
      await prefs.remove('token');
      await prefs.remove('loginType');
      await prefs.remove('role');
    }
  }


}