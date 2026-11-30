

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:healthware/customerFeatures/controller/equipment_controller.dart';
import 'package:healthware/customerFeatures/source/equipment_source.dart';
import 'package:healthware/customerFeatures/source/global_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../source/service_source.dart';


class GlobalController extends GetxController {
  final GlobalSourceImpl qc = GlobalSourceImpl();

  final EquipmentController equipmentController = Get.put(EquipmentController());
  var isLoading = false.obs;
  var errorMessage = ''.obs;
  var isLoading1 = false.obs;
  var errorMessage1 = ''.obs;
  var isLoading2 = false.obs;
  var errorMessage2 = ''.obs;
  var contact= <dynamic>[].obs;
  var address = <dynamic>[].obs;
  var profile = {}.obs;
  String Name = '';

  var postorder = {}.obs;
  var errorMessage3 = ''.obs;
  var isLoading3 = false.obs;

  void initState() {
    fetchData();
  }

  Future<void> fetchData({bool showLoader = true}) async {
   await equipmentController.equipmentList(showLoader: showLoader);
  }


  Future<void> contactList(BuildContext context) async {
    print('fetching 1 api');
    try {
      isLoading.value = true;
      final result = await qc.contactList(context);
      print(result);
      result.fold((failure) {
        isLoading.value = false;
        errorMessage.value = 'Error: ${failure.message}';
        print(errorMessage.value);
      },
              (responseData) {
            if (responseData['data'] is List) {
              contact.value = responseData['data'];
            }
            print(
                '***********Opportunity data successfully fetched in controller');
            errorMessage.value = '';
            isLoading.value = false;
          }
      );
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'An error occurred: ${e.toString()};';
      print(errorMessage.value);
    }
  }
  Future<void> profileList({bool showLoader = true}) async {
    print('fetching 1 api');
    try {
      if (showLoader) isLoading2.value = true;
      final result = await qc.profileList();
      print(result);
      result.fold((failure) {
        isLoading2.value = false;
        errorMessage2.value = 'Error: ${failure.message}';
        profile.value ={};

        print(errorMessage2.value);
      },
              (responseData) {
            final data = responseData is Map ? responseData['data'] : null;
            profile.value = data is Map
                ? Map<String, dynamic>.from(data)
                : <String, dynamic>{};
            errorMessage2.value = '';
            isLoading2.value = false;
          }
      );
    } catch (e) {
      isLoading2.value = false;
      errorMessage2.value = 'An error occurred: ${e.toString()};';
      print(errorMessage2.value);
    }
  }
  // Future<void> addressList(BuildContext context) async {
  //   print('fetching 1 api');
  //   try {
  //     isLoading1.value = true;
  //     final result = await qc.addressList(context);
  //     print(result);
  //     result.fold((failure) {
  //       isLoading1.value = false;
  //       errorMessage1.value = 'Error: ${failure.message}';
  //       print(errorMessage1.value);
  //     },
  //             (responseData) {
  //           if (responseData['data'] is List) {
  //             address.value = responseData['data'];
  //           }
  //           print(
  //               '***********Opportunity data successfully fetched in controller');
  //           errorMessage1.value = '';
  //           isLoading1.value = false;
  //         }
  //     );
  //   } catch (e) {
  //     isLoading1.value = false;
  //     errorMessage1.value = 'An error occurred: ${e.toString()};';
  //     print(errorMessage1.value);
  //   }
  // }
}
