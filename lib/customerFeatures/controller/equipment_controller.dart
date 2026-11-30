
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
  /// Contract rows from API `data` (each may include nested `equipment`).
  var opplist = <dynamic>[].obs;
  var filteredList = <dynamic>[].obs;
  var contracts = <dynamic>[].obs;
  var oppdetails = [].obs;

  var postorder = {}.obs;
  var errorMessage3 = ''.obs;
  var isLoading3 = false.obs;

  /// True when `data[]` items are contracts (ContractID / nested equipment).
  bool get isContractCentric {
    if (opplist.isEmpty) return false;
    final first = opplist.first;
    if (first is! Map) return false;
    return first['ContractID'] != null ||
        first['ContractStatus'] != null ||
        first['sap_contract_no'] != null ||
        (first['equipment'] is Map &&
            (first['StartDate'] != null || first['EndDate'] != null));
  }

  Map<String, dynamic> equipmentFromRow(dynamic row) {
    if (row is! Map) return <String, dynamic>{};
    final map = Map<String, dynamic>.from(row);
    if (map['equipment'] is Map) {
      return Map<String, dynamic>.from(map['equipment'] as Map);
    }
    return map;
  }

  int? equipmentPkFromRow(dynamic row) {
    if (row is! Map) return null;
    final pk = row['equipment_pk'] ?? equipmentFromRow(row)['id'];
    if (pk == null) return null;
    return int.tryParse('$pk');
  }

   void searchEquipmentByName(String query) {
      print(';hitting in controller: $query');

      if (query.isEmpty) {
        filteredList.value = opplist;
      } else {
        final q = query.toLowerCase();
        filteredList.value = opplist.where((product) {
          final map = product is Map
              ? Map<String, dynamic>.from(product)
              : <String, dynamic>{};
          final eq = equipmentFromRow(map);
          final serial = '${eq['serial_no'] ?? ''}'.toLowerCase();
          final itemNo = '${eq['equipment'] ?? map['equipment'] ?? ''}'.toLowerCase();
          final model = '${eq['model'] ?? ''}'.toLowerCase();
          final contractId = '${map['ContractID'] ?? map['sap_contract_no'] ?? ''}'.toLowerCase();
          return itemNo.contains(q) ||
              serial.contains(q) ||
              model.contains(q) ||
              contractId.contains(q);
        }).toList();
      }

      filteredList.refresh();
      update();

      print('Filtered List Length: ${filteredList.length}');
    }


  Future<void> equipmentList({bool showLoader = true}) async {
    print('fetching 1 api');
    try {
      if (showLoader) isLoading.value = true;
      final result = await qc.equipmentList();
      print(result);
      result.fold((failure) {
        isLoading.value = false;
        errorMessage.value = 'Error: ${failure.message}';
        filteredList.value = [];
        opplist.value = [];
        contracts.value = [];

        print(errorMessage.value);
      },
              (responseData) {
                final list = responseData['data'] is List
                    ? List<dynamic>.from(responseData['data'] as List)
                    : <dynamic>[];

                opplist.value = list;
                filteredList.value = list;

                // New shape: data[] = contracts with nested equipment
                final contractLike = list.isNotEmpty &&
                    list.first is Map &&
                    (list.first['ContractID'] != null ||
                        list.first['ContractStatus'] != null ||
                        list.first['sap_contract_no'] != null ||
                        list.first['equipment'] is Map);

                if (contractLike) {
                  contracts.value = list;
                } else if (responseData['contracts'] is List) {
                  contracts.value =
                      List<dynamic>.from(responseData['contracts'] as List);
                } else {
                  final collected = <dynamic>[];
                  final seen = <dynamic>{};
                  for (final e in list) {
                    final nested = e is Map ? e['contracts'] : null;
                    if (nested is List) {
                      for (final c in nested) {
                        final id = c is Map ? c['id'] : null;
                        if (id != null && seen.contains(id)) continue;
                        if (id != null) seen.add(id);
                        collected.add(c);
                      }
                    }
                  }
                  contracts.value = collected;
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
      opplist.value = [];
      contracts.value = [];

      print(errorMessage.value);

    }
  }
  Future<void> Opportunitydetails(BuildContext context, int qd_id,
      {bool showLoader = true}) async {
    print('fetching qd_id api');
    try {
      if (showLoader) isLoading2.value = true;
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
  Future<Map<String, dynamic>> storeEnquiry(
      BuildContext context, Map<String, dynamic> body) async {
    try {
      isLoading3.value = true;
      final result = await qc.storeEnquiry(context, body);
      return result.fold((failure) {
        isLoading3.value = false;
        errorMessage3.value = failure.message;
        return {'success': false, 'message': failure.message};
      }, (responseData) {
        isLoading3.value = false;
        errorMessage3.value = '';
        return responseData is Map<String, dynamic>
            ? responseData
            : Map<String, dynamic>.from(responseData as Map);
      });
    } catch (e) {
      isLoading3.value = false;
      return {'success': false, 'message': e.toString()};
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
