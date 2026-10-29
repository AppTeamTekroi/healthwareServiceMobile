import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../ManagerSource/manager_source.dart';




class ManagerServiceController extends GetxController {
  final ManagerServiceSourceImpl qc = ManagerServiceSourceImpl();

  var isLoading = false.obs;
  var isLoading1 = false.obs;
  var isLoading2 = false.obs;
  var errorMessage = ''.obs;
  var errorMessage1 = ''.obs;
  var errorMessage2 = ''.obs;
  var opplist = <dynamic>[].obs;
  var engineer = <dynamic>[].obs;
  var filteredList = <dynamic>[].obs;
  var filteredList1 = <dynamic>[].obs;
  var assignengineer = {}.obs;
  var action = <dynamic>[].obs;

  var customers = <dynamic>[].obs;
  var customerEquipments = <dynamic>[].obs;
  var isLoadingCustomers = false.obs;
  var isLoadingEquipments = false.obs;
  var isRaisingRequest = false.obs;

  var overview = <String, dynamic>{}.obs;
  var isLoadingOverview = false.obs;

  Future<void> fetchOverview(BuildContext context) async {
    try {
      isLoadingOverview.value = true;
      final result = await qc.overview(context);
      result.fold((failure) {
        overview.value = {};
      }, (responseData) {
        if (responseData is Map) {
          overview.value = Map<String, dynamic>.from(responseData);
        } else {
          overview.value = {};
        }
      });
    } catch (e) {
      overview.value = {};
    } finally {
      isLoadingOverview.value = false;
    }
  }


  // void searchServicesByName(String query) {
  //   print(';hitting in controller: $query');
  //
  //   if (query.isEmpty) {
  //     filteredList.value = opplist;
  //   } else {
  //     filteredList.value = opplist.where((product) {
  //       final serial = product['service_date']?.toString().toLowerCase() ?? '';
  //       final itemNo = product['equipment']?.toString().toLowerCase() ?? '';
  //
  //       return itemNo.contains(query.toLowerCase());
  //     }).toList();
  //   }
  //
  //   filteredList.refresh(); // Force the UI to refresh
  //   update(); // Notify GetX to update the UI
  //
  //   // Print the filtered list for debugging
  //   print('Filtered List Length: ${filteredList.length}');
  //   for (var product in filteredList) {
  //     print('Product Item No: ${product['item_no']}');
  //   }
  // }

  @override
  Future<void> serviceList(BuildContext context,int? id) async {
    print('fetching 1 api');
    try {
      isLoading.value = true;
      final result = await qc.managerServiceList(context,id);
      print(result);
      result.fold((failure) {
        isLoading.value = false;
        errorMessage.value = 'Error: ${failure.message}';
        print(errorMessage.value);
      },
              (responseData) {
            if (responseData['data'] is List) {
              opplist.value = responseData['data'];
              filteredList.value = responseData['data'];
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


  Future<void> engineerList(BuildContext context) async {
    print('fetching 1 api');
    try {
      isLoading1.value = true;
      final result = await qc.engineerlist(context);
      print(result);
      result.fold((failure) {
        isLoading1.value = false;
        errorMessage1.value = 'Error: ${failure.message}';
        print(errorMessage1.value);
      },
              (responseData) {
            if (responseData['data'] is List) {
              engineer.value = responseData['data'];
              filteredList1.value = responseData['data'];
            }
            print(
                '***********Opportunity data successfully fetched in controller');
            errorMessage1.value = '';
            isLoading1.value = false;
          }
      );
    } catch (e) {
      isLoading1.value = false;
      errorMessage1.value = 'An error occurred: ${e.toString()};';
      print(errorMessage1.value);
    }
  }

  Future<Map<String, dynamic>> assignEngineer(BuildContext context, Map<String, dynamic> body) async {
    try {
      isLoading2.value = true;
      final result =
      await qc.assignEngineer(context, body);
      return result.fold((failure) {
        isLoading2.value = false;
        errorMessage2.value = 'Error: ${failure.message}';
        return {
          'success': false,
          'message': failure.message
        }; // Return a failure response
      }, (responseData) {
        assignengineer.value = responseData;
        errorMessage2.value = '';
        isLoading2.value = false;
        return  responseData;
      });
    } catch (e) {
      isLoading2.value = false;
      errorMessage2.value = 'An error occurred: ${e.toString()}';
      return {
        'success': false,
        'message': e.toString()
      }; // Return an error response
    }
  }

  Future<void> fetchCustomers(BuildContext context) async {
    try {
      isLoadingCustomers.value = true;
      final result = await qc.customerList(context);
      result.fold((failure) {
        customers.value = [];
      }, (responseData) {
        final data = responseData['data'];
        if (data is List) {
          customers.value = data;
        } else {
          customers.value = [];
        }
      });
    } catch (e) {
      customers.value = [];
    } finally {
      isLoadingCustomers.value = false;
    }
  }

  Future<void> fetchAllEquipments(BuildContext context) async {
    try {
      isLoadingEquipments.value = true;
      customerEquipments.value = [];
      if (customers.isEmpty) {
        await fetchCustomers(context);
      }
      final aggregated = <dynamic>[];
      for (final c in customers) {
        final id = c['id'] is int
            ? c['id'] as int
            : int.tryParse('${c['id']}');
        if (id == null) continue;
        final result = await qc.customerEquipmentList(context, id);
        result.fold((_) {}, (responseData) {
          final data = responseData['data'];
          if (data is List) {
            for (final e in data) {
              if (e is Map) {
                final m = Map<String, dynamic>.from(e);
                m['customerId'] ??= id;
                m['customerName'] ??= c['name'];
                aggregated.add(m);
              }
            }
          }
        });
      }
      customerEquipments.value = aggregated;
    } catch (_) {
      customerEquipments.value = [];
    } finally {
      isLoadingEquipments.value = false;
    }
  }

  Future<void> fetchCustomerEquipments(BuildContext context, int customerId) async {
    try {
      isLoadingEquipments.value = true;
      customerEquipments.value = [];
      final result = await qc.customerEquipmentList(context, customerId);
      result.fold((failure) {
        customerEquipments.value = [];
      }, (responseData) {
        final data = responseData['data'];
        if (data is List) {
          customerEquipments.value = data;
        } else {
          customerEquipments.value = [];
        }
      });
    } catch (e) {
      customerEquipments.value = [];
    } finally {
      isLoadingEquipments.value = false;
    }
  }

  Future<Map<String, dynamic>> raiseServiceRequest(
      BuildContext context, Map<String, dynamic> body) async {
    try {
      isRaisingRequest.value = true;
      final result = await qc.raiseRequest(context, body);
      return result.fold((failure) {
        return {'success': false, 'message': failure.message};
      }, (responseData) {
        if (responseData is Map<String, dynamic>) {
          return responseData;
        }
        return {'success': true, 'message': 'Service request raised'};
      });
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    } finally {
      isRaisingRequest.value = false;
    }
  }

  Future<void> actionList(BuildContext context,int id) async {
    print('fetching 1 api');
    try {
      isLoading1.value = true;
      final result = await qc.actionList(context, id);
      print(result);
      result.fold((failure) {
        isLoading1.value = false;
        errorMessage1.value = 'Error: ${failure.message}';
        print(errorMessage1.value);
      },
              (responseData) {
            if (responseData['data'] is List) {
              action.value = responseData['data'];
              // filteredList1.value = responseData['data'];
            }
            print(
                '***********Opportunity data successfully fetched in controller');
            errorMessage1.value = '';
            isLoading1.value = false;
          }
      );
    } catch (e) {
      isLoading1.value = false;
      errorMessage1.value = 'An error occurred: ${e.toString()};';
      print(errorMessage1.value);
    }
  }

  // ─── PMS ───────────────────────────────────────────────────────────

  var pmsUpcomingList = <dynamic>[].obs;
  var isLoadingPms = false.obs;
  var isPmsSaving = false.obs;

  Future<Map<String, dynamic>> schedulePms(
      BuildContext context, Map<String, dynamic> body) async {
    try {
      isPmsSaving.value = true;
      final result = await qc.pmsSchedule(context, body);
      return result.fold(
        (failure) => {'success': false, 'message': failure.message},
        (data) => data is Map<String, dynamic>
            ? data
            : {'success': true, 'message': 'PMS scheduled'},
      );
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    } finally {
      isPmsSaving.value = false;
    }
  }

  Future<void> fetchUpcomingPms(
    BuildContext context, {
    int withinDays = 30,
    int? customerId,
    int? equipmentId,
  }) async {
    try {
      isLoadingPms.value = true;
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
          if (data is List) {
            pmsUpcomingList.value = data;
          } else {
            pmsUpcomingList.value = [];
          }
        },
      );
    } catch (_) {
      pmsUpcomingList.value = [];
    } finally {
      isLoadingPms.value = false;
    }
  }

  Future<Map<String, dynamic>> reschedulePms(
      BuildContext context, Map<String, dynamic> body) async {
    final result = await qc.pmsReschedule(context, body);
    return result.fold(
      (failure) => {'success': false, 'message': failure.message},
      (data) => data is Map<String, dynamic>
          ? data
          : {'success': true, 'message': 'PMS rescheduled'},
    );
  }

  Future<Map<String, dynamic>> convertPmsToService(
      BuildContext context, Map<String, dynamic> body) async {
    print(body);
    final result = await qc.pmsConvertToService(context, body);
    return result.fold(
      (failure) => {'success': false, 'message': failure.message},
      (data) => data is Map<String, dynamic>
          ? data
          : {'success': true, 'message': 'PMS converted to service'},
    );
  }

  Future<void> refreshOverduePms(BuildContext context) async {
    await qc.pmsRefreshOverdue(context);
  }


}