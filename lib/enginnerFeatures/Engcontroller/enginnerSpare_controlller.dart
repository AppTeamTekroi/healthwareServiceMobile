


import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:healthware/customerFeatures/source/equipment_source.dart';

import '../Engsource/enginnerSpare_source.dart';




class EnginnerSpareController extends GetxController {

  final EngineerSpareSourceImpl spareSourceImpl = Get.put(
      EngineerSpareSourceImpl());

  var isLoading = false.obs;
  var errorMessage = ''.obs;
  var spareList = [].obs;
  var filteredList = [].obs;

  var isLoading2 = false.obs;
  var errorMessage2 = ''.obs;
  var requestedSpares = [].obs;

  var errorMessage3 = ''.obs;
  var isLoading3 = false.obs;
  var postRequest = {}.obs;
  var updateRequest = {}.obs;

  @override
  Future<void> SpareList(BuildContext context) async {
    print('fetching 1 api');
    try {
      isLoading.value = true;
      final result = await spareSourceImpl.sparesList(context);
      print(result);
      result.fold((failure) {
        isLoading.value = false;
        errorMessage.value = 'Error: ${failure.message}';
        print(errorMessage.value);
      },
              (responseData) {
            if (responseData['data'] is List) {
              spareList.value = responseData['data'];
              // filteredList.value = responseData['data'];
              // searchServicesStatus(1);
              isLoading.value = false;

            }
            print(
                '***********spareList data successfully fetched in controller');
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

  @override
  Future<void> RequestedSpares(BuildContext context,int? id) async {
    print('fetching 1 api');
    try {
      isLoading.value = true;
      // Clear before fetch so a previous service's spares never linger
      // when this call returns empty / fails / shape changes.
      requestedSpares.value = [];
      filteredList.value = [];
      final result = await spareSourceImpl.Requestedspares(context,id);
      print(result);
      result.fold((failure) {
        isLoading.value = false;
        errorMessage.value = 'Error: ${failure.message}';
        requestedSpares.value = [];
        filteredList.value = [];
        print(errorMessage.value);
      },
              (responseData) {
            if (responseData['data'] is List) {
              requestedSpares.value = responseData['data'];
              filteredList.value = responseData['data'];
              // searchServicesStatus(1);
            } else {
              requestedSpares.value = [];
              filteredList.value = [];
            }
            print(
                '***********spareList data successfully fetched in controller');
            errorMessage.value = '';
            isLoading.value = false;
          }
      );
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'An error occurred: ${e.toString()};';
      requestedSpares.value = [];
      filteredList.value = [];
      print(errorMessage.value);
    }
  }

  @override
  Future<Map<String, dynamic>> StoreSpareRequest(BuildContext context,
      Map<String, dynamic> body, dynamic file) async {
    try {
      isLoading3.value = true;
      final result =
      await spareSourceImpl.SpareRequestStore(context, body, file);
      return result.fold((failure) {
        isLoading3.value = false;
        errorMessage3.value = 'Error: ${failure.message}';
        return {
          'success': false,
          'message': failure.message
        }; // Return a failure response
      }, (responseData) {
        postRequest.value = responseData;
        errorMessage3.value = '';
        isLoading3.value = false;
        return responseData;
      });
    } catch (e) {
      isLoading3.value = false;
      errorMessage2.value = 'An error occurred: ${e.toString()}';
      return {
        'success': false,
        'message': e.toString()
      }; // Return an error response
    }
  }

  @override
  Future<Map<String, dynamic>> UpdateSpareRequest(BuildContext context,
      dynamic body) async {
    try {
      isLoading3.value = true;
      final result =
      await spareSourceImpl.UpdateSpareStatus(context, body);
      return result.fold((failure) {
        isLoading3.value = false;
        errorMessage3.value = 'Error: ${failure.message}';
        return {
          'success': false,
          'message': failure.message
        }; // Return a failure response
      }, (responseData) {
        updateRequest.value = responseData;
        errorMessage3.value = '';
        isLoading3.value = false;
        return responseData;
      });
    } catch (e) {
      isLoading3.value = false;
      errorMessage2.value = 'An error occurred: ${e.toString()}';
      return {
        'success': false,
        'message': e.toString()
      }; // Return an error response
    }
  }
}
