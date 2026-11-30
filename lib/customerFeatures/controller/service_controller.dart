import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:healthware/customerFeatures/source/equipment_source.dart';

import '../source/service_source.dart';



class ServiceController extends GetxController {
  final ServiceSourceImpl qc = ServiceSourceImpl();

  var isLoading = false.obs;
  var errorMessage = ''.obs;
  var isLoading2 = false.obs;
  var errorMessage2 = ''.obs;
  var opplist = <dynamic>[].obs;
  var filteredList = <dynamic>[].obs;
  var oppdetails = [].obs;

  var updateRequest = {}.obs;
  var errorMessage3 = ''.obs;
  var isLoading3 = false.obs;

  var feedbackRequest = {}.obs;
  var errorMessage4 = ''.obs;
  var isLoading4 = false.obs;


  var workLoading = false.obs;
  var feedbackLoading = false.obs;

  var feederrorMessage = ''.obs;
  var workerror = ''.obs;
  var workFlow = [].obs;
  var feedback = [].obs;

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

  // ── Closing checklist (PMS / Breakdown, resolved by equipment) ───────
  var checklist = <dynamic>[].obs;
  var checklistLoading = false.obs;
  var checklistCanClose = true.obs;
  var checklistRequiredPending = 0.obs;
  var checklistName = ''.obs;

  Future<void> getChecklist(BuildContext context, int serviceId) async {
    try {
      checklistLoading.value = true;
      final result = await qc.getServiceChecklist(context, serviceId);
      result.fold(
        (_) {
          if (checklist.isEmpty) {
            checklist.value = [];
            checklistCanClose.value = true;
            checklistRequiredPending.value = 0;
            checklistName.value = '';
          }
        },
        (responseData) {
          final data = responseData is Map ? responseData['data'] : responseData;
          if (data is List) {
            checklist.value = data;
          } else if (checklist.isEmpty) {
            checklist.value = [];
          }
          if (responseData is Map) {
            checklistCanClose.value = responseData['can_close'] != false;
            checklistRequiredPending.value =
                int.tryParse('${responseData['required_pending'] ?? 0}') ?? 0;
            checklistName.value = '${responseData['template_name'] ?? ''}';
          }
        },
      );
    } catch (_) {
      if (checklist.isEmpty) {
        checklist.value = [];
        checklistCanClose.value = true;
        checklistRequiredPending.value = 0;
        checklistName.value = '';
      }
    } finally {
      checklistLoading.value = false;
    }
  }

  /// Saves every locally-checked item in one request instead of posting
  /// per-item as the engineer taps each row.
  Future<Map<String, dynamic>> saveChecklistBatch(
    BuildContext context,
    List<Map<String, dynamic>> items,
    Map<int, File> photos, {
    int? serviceId,
  }) async {
    final result =
        await qc.completeChecklistBatch(context, items, photos, serviceId: serviceId);
    return result.fold(
      (failure) => {'success': false, 'message': failure.message},
      (responseData) {
        if (responseData is Map) {
          final data = responseData['data'];
          if (data is List && data.isNotEmpty) {
            checklist.value = data;
          }
          checklistCanClose.value = responseData['can_close'] != false;
          checklistRequiredPending.value =
              int.tryParse('${responseData['required_pending'] ?? 0}') ?? 0;
        }
        return Map<String, dynamic>.from(
            responseData is Map ? responseData : {});
      },
    );
  }

  // ── PMS ─────────────────────────────────────────────────────────────
  var pmsUpcomingList = <dynamic>[].obs;
  var pmsHistoryList = <dynamic>[].obs;
  var isLoadingPms = false.obs;

  Future<void> fetchUpcomingPms(
    BuildContext context, {
    int withinDays = 60,
    int? customerId,
    int? equipmentId,
  }) async {
    try {
      isLoadingPms.value = true;
      pmsUpcomingList.value = [];
      final result = await qc.pmsUpcoming(
        context,
        withinDays: withinDays,
        customerId: customerId,
        equipmentId: equipmentId,
      );
      result.fold(
        (_) => pmsUpcomingList.value = [],
        (responseData) {
          final data = responseData is Map ? responseData['data'] : null;
          pmsUpcomingList.value = data is List ? data : [];
        },
      );
    } catch (_) {
      pmsUpcomingList.value = [];
    } finally {
      isLoadingPms.value = false;
    }
  }

  /// Filters previously-fetched customer service list for PMS (service_type
  /// == 2) optionally narrowed to a single equipment. Triggers a fresh
  /// fetch if the list hasn't been loaded yet.
  Future<void> loadPmsHistory(
    BuildContext context, {
    int? equipmentId,
  }) async {
    if (opplist.isEmpty) {
      await serviceList(context);
    }
    bool matchEquipment(dynamic e) {
      if (equipmentId == null) return true;
      final raw = e['equipmentId'] ?? e['equipment_id'];
      final id = raw is int ? raw : int.tryParse('${raw ?? ''}');
      return id == equipmentId;
    }
    pmsHistoryList.value = opplist.where((e) {
      final t = e['service_type'];
      final type = t is int ? t : int.tryParse('${t ?? ''}');
      return type == 2 && matchEquipment(e);
    }).toList();
  }


  void searchServicesByName(String query) {
    print(';hitting in controller: $query');

    if (query.isEmpty) {
      filteredList.value = opplist;
    } else {
      filteredList.value = opplist.where((product) {
        final serial = product['service_date']?.toString().toLowerCase() ?? '';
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
  @override
  Future<void> serviceList(BuildContext context, {bool showLoader = true}) async {
    print('fetching 1 api');
    try {
      if (showLoader) isLoading.value = true;
      final result = await qc.customerServiceList(context);
      print(result);
      result.fold((failure) {
        isLoading.value = false;
        errorMessage.value = 'Error: ${failure.message}';
        opplist.value = [];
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
        oppdetails.value = [];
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
  Future<Map<String, dynamic>> updateServiceRequest(BuildContext context, Map<String, dynamic> body) async {
    try {
      isLoading3.value = true;
      final result =
      await qc.updateServiceRequest(context, body);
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
        if (responseData is Map &&
            responseData['error'] != null &&
            responseData['success'] != true) {
          return {
            'success': false,
            'message': responseData['error']?.toString() ??
                responseData['message']?.toString() ??
                'Update failed',
          };
        }
        return responseData;
      });
    } catch (e) {
      isLoading3.value = false;
      errorMessage3.value = 'An error occurred: ${e.toString()}';
      return {
        'success': false,
        'message': e.toString()
      }; // Return an error response
    }
  }
  Future<Map<String, dynamic>> cancelServiceRequest(
      BuildContext context, Map<String, dynamic> body) async {
    try {
      isLoading3.value = true;
      final result = await qc.cancelServiceRequest(context, body);
      return result.fold((failure) {
        isLoading3.value = false;
        errorMessage3.value = 'Error: ${failure.message}';
        return {'success': false, 'message': failure.message};
      }, (responseData) {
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

  Future<Map<String, dynamic>> reopenServiceRequest(
      BuildContext context, Map<String, dynamic> body) async {
    try {
      isLoading3.value = true;
      final result = await qc.reopenServiceRequest(context, body);
      return result.fold((failure) {
        isLoading3.value = false;
        errorMessage3.value = 'Error: ${failure.message}';
        return {'success': false, 'message': failure.message};
      }, (responseData) {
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

  Future<Map<String, dynamic>?> fetchServiceById(
      BuildContext context, int serviceId) async {
    try {
      isLoading2.value = true;
      final result = await qc.fetchServiceById(context, serviceId);
      return result.fold((failure) {
        isLoading2.value = false;
        errorMessage2.value = 'Error: ${failure.message}';
        return null;
      }, (responseData) {
        isLoading2.value = false;
        errorMessage2.value = '';
        final data = responseData is Map ? responseData['data'] : null;
        if (data is List && data.isNotEmpty && data.first is Map) {
          return Map<String, dynamic>.from(data.first as Map);
        }
        if (data is Map &&
            (data['id'] != null ||
                data['service_id'] != null ||
                data['serviceRequestId'] != null)) {
          return Map<String, dynamic>.from(data);
        }
        return null;
      });
    } catch (e) {
      isLoading2.value = false;
      errorMessage2.value = 'An error occurred: ${e.toString()}';
      return null;
    }
  }
  Future<Map<String, dynamic>> feedbackServiceRequest(BuildContext context, Map<String, dynamic> body) async {
    try {
      isLoading4.value = true;
      final result =
      await qc.serviceFeedback(context, body);

      return result.fold((failure) {
        isLoading4.value = false;

        errorMessage4.value = 'Error: ${failure.message}';
        feedbackRequest.value = {};
        return {
          'success': false,
          'message': failure.message
        }; // Return a failure response
      }, (responseData) {
        feedbackRequest.value = responseData;
        errorMessage4.value = '';
        isLoading4.value = false;
        return  responseData;
      });
    } catch (e) {
      isLoading4.value = false;
      errorMessage4.value = 'An error occurred: ${e.toString()}';
      return {
        'success': false,
        'message': e.toString()
      }; // Return an error response
    }
  }
  Future<void> getfeedback(BuildContext context, int serviceId,
      {bool showLoader = true}) async {
    print('fetching qd_id api');
    try {
      if (showLoader) feedbackLoading.value = true;
      final result = await qc.getserviceFeedback(context,serviceId);
      print(result);

      result.fold((failure) {
        feedbackLoading.value = false;
        feederrorMessage.value = 'Error: ${failure.message}';
        feedback.value = [];
      },
              (responseData) {
            if (responseData['data'] is List) {
              feedback.value = responseData['data'];
            }
            print('***********Opportunity data successfully fetched in controller');
            feederrorMessage.value = '';
            feedbackLoading.value = false;
          }
      );
    } catch (e) {
      feedbackLoading.value = false;
      feederrorMessage.value = 'An error occurred: ${e.toString()};';
    }
  }
  Future<void> getWorkflow(BuildContext context, int serviceId,
      {bool showLoader = true}) async {
    print('fetching qd_id api');
    try {
      if (showLoader) {
        workLoading.value = true;
        workFlow.value = [];
      }
      final result = await qc.getServiceWorkFlow(context,serviceId);
      print(result);

      result.fold((failure) {
        workLoading.value = false;
        workerror.value = 'Error: ${failure.message}';
        workFlow.value = [];
      },
              (responseData) {
            if (responseData['data'] is List) {
              workFlow.value = responseData['data'];
            } else {
              workFlow.value = [];
            }
            print('***********Opportunity data successfully fetched in controller');
            workerror.value = '';
            workLoading.value = false;
          }
      );
    } catch (e) {
      workLoading.value = false;
      workerror.value = 'An error occurred: ${e.toString()};';
      workFlow.value = [];
    }
  }

}


