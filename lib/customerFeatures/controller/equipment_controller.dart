

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:healthware/customerFeatures/source/equipment_source.dart';


class EquipmentController extends GetxController {
  final EquipmentSourceImpl qc = EquipmentSourceImpl();

  var isLoading = false.obs;
  var errorMessage = ''.obs;
  var isLoading2 = false.obs;
  var errorMessage2 = ''.obs;
  var opplist = <dynamic>[].obs;
  var filteredList = <dynamic>[].obs;
  var oppdetails = [].obs;

  var postorder = {}.obs;
  var errorMessage3 = ''.obs;
  var isLoading3 = false.obs;





   void searchEquipmentByName(String query) {
      print(';hitting in controller: $query');

      if (query.isEmpty) {
        filteredList.value = opplist;
      } else {
        filteredList.value = opplist.where((product) {
           final serial = product['serial_no']?.toString().toLowerCase() ?? '';
          final itemNo = product['equipment']?.toString().toLowerCase() ?? '';

          return itemNo.contains(query.toLowerCase());
        }).toList();
      }

      filteredList.refresh(); // Force the UI to refresh
      update(); // Notify GetX to update the UI

      // Print the filtered list for debugging
      print('Filtered List Length: ${filteredList.length}');
      for (var product in filteredList) {
        print('Product Item No: ${product['item_no']}');
      }
    }


  Future<void> equipmentList() async {
    print('fetching 1 api');
    try {
      isLoading.value = true;
      final result = await qc.equipmentList();
      print(result);
      result.fold((failure) {
        isLoading.value = false;
        errorMessage.value = 'Error: ${failure.message}';
        filteredList.value = [];

        print(errorMessage.value);
      },
              (responseData) {
                if (responseData['data'] is List) {
                  opplist.value = responseData['data'];
                  filteredList.value = responseData['data'];
                }
            print('***********Opportunity data successfully fetched in controller');
            errorMessage.value = '';
            isLoading.value = false;
          }
      );
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'An error occurred: ${e.toString()};';
      filteredList.value = [];

      print(errorMessage.value);

    }
  }
  Future<void> Opportunitydetails(BuildContext context, int qd_id) async {
    print('fetching qd_id api');
    try {
      isLoading2.value = true;
      final result = await qc.Opportunitydetails(context,qd_id);
      print(result);

      result.fold((failure) {
        isLoading2.value = false;
        errorMessage2.value = 'Error: ${failure.message}';
      },
              (responseData) {
                if (responseData['data'] is List) {
                  oppdetails.value = responseData['data'];
                }
            print('***********Opportunity data successfully fetched in controller');
            errorMessage2.value = '';
            isLoading2.value = false;
          }
      );
    } catch (e) {
      isLoading2.value = false;
      errorMessage2.value = 'An error occurred: ${e.toString()};';
    }
  }
  Future<Map<String, dynamic>> storeServiceRequest(BuildContext context, Map<String, dynamic> body, File? selectedFile) async {
    try {
      isLoading3.value = true;
      final result =
      await qc.OpportunityStore(context, body, selectedFile);
      return result.fold((failure) {
        isLoading3.value = false;
        errorMessage3.value = 'Error: ${failure.message}';
        return {
          'success': false,
          'message': failure.message
        }; // Return a failure response
      }, (responseData) {
        postorder.value = responseData;
        print('********** order successfully fetched in controller');
        errorMessage3.value = '';
        isLoading3.value = false;
        return  responseData;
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


