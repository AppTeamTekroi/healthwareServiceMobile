


import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:healthware/customerFeatures/source/equipment_source.dart';

import '../Engsource/enginnerSpare_source.dart';




class EnginnerSpareController extends GetxController {

  final EngineerSpareSourceImpl spareSourceImpl = Get.put(
      EngineerSpareSourceImpl());

  var isLoading = false.obs;
  var isLoadingCatalog = false.obs;
  var errorMessage = ''.obs;
  var catalogError = ''.obs;
  var spareList = <Map<String, dynamic>>[].obs;
  var filteredList = [].obs;

  var isLoading2 = false.obs;
  var errorMessage2 = ''.obs;
  var requestedSpares = [].obs;
  var engineerStock = <Map<String, dynamic>>[].obs;

  var errorMessage3 = ''.obs;
  var isLoading3 = false.obs;
  var postRequest = {}.obs;
  var updateRequest = {}.obs;

  List<Map<String, dynamic>> _asSpareMaps(dynamic raw) {
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  @override
  Future<void> SpareList(BuildContext context, {String? search}) async {
    try {
      isLoadingCatalog.value = true;
      catalogError.value = '';
      final result = await spareSourceImpl.sparesList(context, search: search);
      result.fold((failure) {
        catalogError.value = failure.message;
        spareList.value = [];
      }, (responseData) {
        final maps = _asSpareMaps(
            responseData is Map ? responseData['data'] : null);
        // Keep previously selected items that may fall outside current search.
        final byId = <String, Map<String, dynamic>>{
          for (final m in spareList)
            if ((m['id'] ?? '').toString().isNotEmpty) (m['id']).toString(): m,
          for (final m in maps)
            if ((m['id'] ?? '').toString().isNotEmpty) (m['id']).toString(): m,
        };
        spareList.value = byId.values.toList();
        if (maps.isEmpty && (search == null || search.trim().isEmpty)) {
          catalogError.value = 'No spare parts available';
        } else {
          catalogError.value = '';
        }
      });
    } catch (e) {
      catalogError.value = e.toString();
      spareList.value = [];
    } finally {
      isLoadingCatalog.value = false;
    }
  }

  /// Live SAP search used by spare raise dropdown.
  Future<List<Map<String, dynamic>>> SearchSpares(
      BuildContext context, String query) async {
    try {
      final result =
          await spareSourceImpl.sparesList(context, search: query.trim());
      return result.fold((failure) {
        catalogError.value = failure.message;
        return <Map<String, dynamic>>[];
      }, (responseData) {
        catalogError.value = '';
        final maps = _asSpareMaps(
            responseData is Map ? responseData['data'] : null);
        // Merge into cache so selected chips still resolve.
        final byId = <String, Map<String, dynamic>>{
          for (final m in spareList)
            if ((m['id'] ?? '').toString().isNotEmpty) (m['id']).toString(): m,
          for (final m in maps)
            if ((m['id'] ?? '').toString().isNotEmpty) (m['id']).toString(): m,
        };
        spareList.value = byId.values.toList();
        return maps;
      });
    } catch (e) {
      catalogError.value = e.toString();
      return <Map<String, dynamic>>[];
    }
  }

  @override
  Future<void> RequestedSpares(BuildContext context, int? id) async {
    print('fetching 1 api');
    try {
      isLoading.value = true;
      final result = await spareSourceImpl.Requestedspares(context, id);
      print(result);
      result.fold((failure) {
        isLoading.value = false;
        errorMessage.value = failure.message.toString();
        print(errorMessage.value);
      }, (responseData) {
        final raw = responseData is Map ? responseData['data'] : null;
        final data = _asSpareMaps(raw is List ? raw : (raw is Map ? raw.values.toList() : []));
        requestedSpares
          ..clear()
          ..addAll(data);
        requestedSpares.refresh();
        filteredList
          ..clear()
          ..addAll(data);
        filteredList.refresh();
        print(
            '***********spareList data successfully fetched in controller count=${data.length}');
        errorMessage.value = '';
        isLoading.value = false;
      });
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'An error occurred: ${e.toString()}';
      print(errorMessage.value);
    }
  }

  /// Full spare listing (engineer / manager Spare tab). Pass null to the API.
  Future<void> refreshSpareListing(BuildContext context) async {
    await RequestedSpares(context, null);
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

  Future<Map<String, dynamic>> syncServiceToSap(
      BuildContext context, int serviceId) async {
    try {
      final result = await spareSourceImpl.syncServiceToSap(context, serviceId);
      return result.fold((failure) {
        return {'success': false, 'message': failure.message};
      }, (responseData) {
        if (responseData is Map<String, dynamic>) return responseData;
        if (responseData is Map) return Map<String, dynamic>.from(responseData);
        return {'success': true, 'message': 'Synced'};
      });
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> MarkSpareReceived(
      BuildContext context, Map<String, dynamic> body) async {
    try {
      isLoading3.value = true;
      final result = await spareSourceImpl.markSpareReceived(context, body);
      return result.fold((failure) {
        isLoading3.value = false;
        errorMessage3.value = 'Error: ${failure.message}';
        return {'success': false, 'message': failure.message};
      }, (responseData) {
        updateRequest.value = responseData;
        errorMessage3.value = '';
        isLoading3.value = false;
        return responseData is Map<String, dynamic>
            ? responseData
            : {'success': false, 'message': 'Unexpected response'};
      });
    } catch (e) {
      isLoading3.value = false;
      errorMessage3.value = 'An error occurred: ${e.toString()}';
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> MarkSpareUsed(
      BuildContext context, Map<String, dynamic> body) async {
    try {
      isLoading3.value = true;
      final result = await spareSourceImpl.markSpareUsed(context, body);
      return result.fold((failure) {
        isLoading3.value = false;
        errorMessage3.value = 'Error: ${failure.message}';
        return {'success': false, 'message': failure.message};
      }, (responseData) {
        updateRequest.value = responseData;
        errorMessage3.value = '';
        isLoading3.value = false;
        return responseData is Map<String, dynamic>
            ? responseData
            : {'success': false, 'message': 'Unexpected response'};
      });
    } catch (e) {
      isLoading3.value = false;
      errorMessage3.value = 'An error occurred: ${e.toString()}';
      return {'success' : false, 'message': e.toString()};
    }
  }

  Future<void> loadEngineerStock(BuildContext context) async {
    try {
      final result = await spareSourceImpl.engineerStock(context);
      result.fold((_) {
        engineerStock.value = [];
      }, (responseData) {
        final raw = responseData is Map ? responseData['data'] : null;
        engineerStock.value = _asSpareMaps(raw is List ? raw : []);
      });
    } catch (_) {
      engineerStock.value = [];
    }
  }

  Future<Map<String, dynamic>> ConsumeFromStock(
      BuildContext context, Map<String, dynamic> body) async {
    try {
      final result = await spareSourceImpl.consumeFromStock(context, body);
      return result.fold((failure) {
        return {'success': false, 'message': failure.message};
      }, (responseData) {
        return responseData is Map<String, dynamic>
            ? responseData
            : {'success': false, 'message': 'Unexpected response'};
      });
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> CancelSpareRequest(
      BuildContext context, Map<String, dynamic> body) async {
    try {
      isLoading3.value = true;
      final result = await spareSourceImpl.cancelSpareRequest(context, body);
      return result.fold((failure) {
        isLoading3.value = false;
        errorMessage3.value = 'Error: ${failure.message}';
        return {'success': false, 'message': failure.message};
      }, (responseData) {
        updateRequest.value = responseData;
        errorMessage3.value = '';
        isLoading3.value = false;
        return responseData is Map<String, dynamic>
            ? responseData
            : {'success': false, 'message': 'Unexpected response'};
      });
    } catch (e) {
      isLoading3.value = false;
      errorMessage3.value = 'An error occurred: ${e.toString()}';
      return {'success': false, 'message': e.toString()};
    }
  }
}
