

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:healthware/customerFeatures/source/equipment_source.dart';

import '../../core/error/unauth_dilogbox.dart';
import '../Engsource/engineerServices_source.dart';
import 'package:http/http.dart' as http;
import '../../core/API/URLConst.dart';
import '../../../core/headerfiles.dart';

class EnginnerserviceController extends GetxController {
  final EngineerservicesSourceImpl qc = EngineerservicesSourceImpl();

  var isLoading = false.obs;
  var errorMessage = ''.obs;
  var isLoading2 = false.obs;
  var errorMessage2 = ''.obs;
  var opplist = <dynamic>[].obs;
  var filteredList = <dynamic>[].obs;
  var oppdetails = [].obs;
  /// Bumps after each list fetch so cards reload visit-track (start/end)
  /// even when service_status stays 5.
  var listVersion = 0.obs;

  var updateRequest = {}.obs;
  var errorMessage3 = ''.obs;
  var isLoading3 = false.obs;

  var workflowresponse = {}.obs;

  var selectedStatus = 1.obs;

  // ── Milestones ──────────────────────────────────────────────────────
  var serviceActions = <dynamic>[].obs;
  var isLoadingActions = false.obs;

  Future<void> fetchServiceActions(
      BuildContext context, int serviceId) async {
    try {
      isLoadingActions.value = true;
      serviceActions.value = [];
      final result = await qc.actionList(context, serviceId);
      result.fold(
        (_) => serviceActions.value = [],
        (responseData) {
          final data = responseData is Map ? responseData['data'] : null;
          serviceActions.value = data is List ? data : [];
        },
      );
    } catch (_) {
      serviceActions.value = [];
    } finally {
      isLoadingActions.value = false;
    }
  }

  void searchServicesStatus(int query) {
    print(';hitting in controller: $query');
    selectedStatus.value = query;
    if (query == 1) {
      filteredList.value = opplist.where((item) {
        var status = int.tryParse(item['service_status'].toString()) ?? -1;
        return (status >= 0 && status <= 8) || status == 11 || status == 10 || status == 12;
      }).toList();
    } else if (query == 9) {
      // For "Closed Services" => only status 9
      filteredList.value = opplist.where((item) {
        var status = int.tryParse(item['service_status'].toString()) ?? -1;
        return status == 9;
      }).toList();
    } else {
      // Default case if needed
      filteredList.value = opplist;
    }

   // filteredList.value = opplist;

    filteredList.refresh(); // Force the UI to refresh
    update(); // Notify GetX to update the UI

    // Print the filtered list for debugging
   // print('Filtered List Length: ${filteredList.length}');
    for (var product in filteredList) {
    //  print('Product Item No: ${product['item_no']}');
    }
  }
  @override
  Future<void> engineerServiceList(BuildContext context,
      {bool showLoader = true}) async {
    print('fetching 1 api');
    try {
      if (showLoader) isLoading.value = true;
      final result = await qc.servicesList(context);
      print(result);
      result.fold((failure) {
        if (showLoader) isLoading.value = false;
        errorMessage.value = 'Error: ${failure.message}';
        print(errorMessage.value);
      },
              (responseData) {
                if (responseData['data'] is List) {
                  final data = List<dynamic>.from(responseData['data']);
                  opplist
                    ..clear()
                    ..addAll(data);
                  opplist.refresh();
                  filteredList
                    ..clear()
                    ..addAll(data);
                  filteredList.refresh();
                  listVersion.value++;
                } else {
                  opplist.clear();
                  opplist.refresh();
                  filteredList.clear();
                  filteredList.refresh();
                  listVersion.value++;
                }
            print('***********Opportunity data successfully fetched in controller');
            errorMessage.value = '';
            if (showLoader) isLoading.value = false;
          }
      );
    } catch (e) {
      if (showLoader) isLoading.value = false;
      errorMessage.value = 'An error occurred: ${e.toString()};';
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
  Future<Map<String, dynamic>> updateEngineerServiceRequest(BuildContext context,
      Map<String, dynamic> body) async {
    try {
      isLoading3.value = true;
      final result =
      await qc.updateEngineerServiceRequest(context, body);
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
  Future<Map<String, dynamic>> PostWorkFlow (BuildContext context,
      Map<String, dynamic> body,String type) async {
    try {
      isLoading3.value = true;
      final result =
      await qc.postWorkFlow(context, body,type);
      return result.fold((failure) {
        isLoading3.value = false;
        errorMessage3.value = 'Error: ${failure.message}';
        return {
          'success': false,
          'message': failure.message
        }; // Return a failure response
      }, (responseData) {
        workflowresponse.value = responseData;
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

  Future<Map<String, dynamic>> updateBookField(
      BuildContext context, int serviceId, String bookField) async {
    try {
      final result = await qc.updateBookField(context, serviceId, bookField);
      return result.fold(
        (failure) => {'success': false, 'message': failure.message},
        (responseData) => responseData is Map<String, dynamic>
            ? responseData
            : {'success': false, 'message': 'Unexpected response'},
      );
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> generateServiceReport(
      BuildContext context, int serviceId,
      {String shockCount = '',
      String emseCount = '',
      String arrival = '',
      String departure = ''}) async {
    try {
      isLoading3.value = true;
      final result = await qc.generateServiceReport(context, serviceId,
          shockCount: shockCount,
          emseCount: emseCount,
          arrival: arrival,
          departure: departure);
      return result.fold((failure) {
        isLoading3.value = false;
        errorMessage3.value = 'Error: ${failure.message}';
        return {'success': false, 'message': failure.message};
      }, (responseData) {
        isLoading3.value = false;
        errorMessage3.value = '';
        return responseData is Map<String, dynamic>
            ? responseData
            : {'success': false, 'message': 'Unexpected response'};
      });
    } catch (e) {
      isLoading3.value = false;
      return {'success': false, 'message': e.toString()};
    }
  }
  @override

  Future<dynamic> getverificatiobOtp(context,int custid, int id) async {
    final body = jsonEncode({
      "customerId": custid,
      "serviceId" :id,
    });
    print(body);
    final headers = await ApiHelper.getHeaders();

    final response =await http.post(
      Uri.parse(URLConst.baseURL+URLConst.generateclosingOtp),
      body: body,headers: headers);
        if (response.statusCode == 401) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unauthorized access'),
          duration: Duration(seconds: 3),
          backgroundColor: Colors.red,
        ),
      );
      UnauthDilogbox();

    }

  }
}


