import 'dart:convert';
import 'dart:io';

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
  /// Contract rows from EquipmentList (contract-centric API `data`).
  var customerContracts = <dynamic>[].obs;
  var isLoadingCustomers = false.obs;
  var isLoadingEquipments = false.obs;
  var isRaisingRequest = false.obs;

  var overview = <String, dynamic>{}.obs;
  var isLoadingOverview = false.obs;

  /// When set (e.g. from dashboard Rejected KPI), Service tab applies this
  /// status filter and clears the default month date range so all matching
  /// calls are visible for reassignment.
  final RxnInt pendingServiceStatusFilter = RxnInt();
  final openServiceTabSignal = 0.obs;

  void openRejectedForReassign() {
    pendingServiceStatusFilter.value = 3;
    openServiceTabSignal.value++;
  }

  void openServiceStatus(int status) {
    pendingServiceStatusFilter.value = status;
    openServiceTabSignal.value++;
  }

  final RxnInt pendingSpareStatusFilter = RxnInt();
  final openSpareTabSignal = 0.obs;

  void openPendingSpares() {
    pendingSpareStatusFilter.value = 0;
    openSpareTabSignal.value++;
  }

  Future<void> fetchOverview(BuildContext context) async {
    try {
      isLoadingOverview.value = true;
      final result = await qc.overview(context);
      result.fold((failure) {
        overview.clear();
        overview.refresh();
      }, (responseData) {
        if (responseData is Map) {
          overview
            ..clear()
            ..addAll(Map<String, dynamic>.from(responseData));
          overview.refresh();
        } else {
          overview.clear();
          overview.refresh();
        }
      });
    } catch (e) {
      overview.clear();
      overview.refresh();
    } finally {
      isLoadingOverview.value = false;
    }
  }

  /// Refresh service list + dashboard KPIs after raise / assign / cancel.
  Future<void> refreshServiceDashboard(BuildContext context) async {
    await Future.wait([
      fetchOverview(context),
      serviceList(context, null),
    ]);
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
        opplist.clear();
        opplist.refresh();
        filteredList.clear();
        filteredList.refresh();
        print(errorMessage.value);
      },
              (responseData) {
            if (responseData['data'] is List) {
              final data = List<dynamic>.from(responseData['data'] as List);
              opplist
                ..clear()
                ..addAll(data);
              opplist.refresh();
              filteredList
                ..clear()
                ..addAll(data);
              filteredList.refresh();
            } else {
              opplist.clear();
              opplist.refresh();
              filteredList.clear();
              filteredList.refresh();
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

  /// Split API `data` into equipment rows + contract rows.
  /// Supports contract-centric shape (ContractID + nested equipment) and legacy equipment rows.
  Map<String, List<dynamic>> _splitEquipmentResponse(
    dynamic data, {
    required int customerId,
    dynamic customerName,
  }) {
    final equipments = <dynamic>[];
    final contracts = <dynamic>[];
    final seenEq = <String>{};

    if (data is! List) {
      return {'equipments': equipments, 'contracts': contracts};
    }

    for (final raw in data) {
      if (raw is! Map) continue;
      final row = Map<String, dynamic>.from(raw);
      row['customerId'] = customerId;
      row['customerName'] = customerName;

      final isContract = row['ContractID'] != null ||
          row['ContractStatus'] != null ||
          row['sap_contract_no'] != null ||
          (row['equipment_pk'] != null && row['equipment'] is Map) ||
          (row['warranty_expiry'] != null && row['equipment'] is Map);

      if (isContract) {
        contracts.add(row);
        Map<String, dynamic> eq = {};
        if (row['equipment'] is Map) {
          eq = Map<String, dynamic>.from(row['equipment'] as Map);
        }
        final pk = row['equipment_pk'] ?? eq['id'] ?? row['id'];
        final key = '${pk ?? ''}';
        if (key.isEmpty || key == 'null' || seenEq.contains(key)) {
          continue;
        }
        seenEq.add(key);
        equipments.add({
          ...eq,
          'id': pk is int ? pk : int.tryParse('$pk') ?? eq['id'],
          'equipment_pk': pk,
          'customerId': customerId,
          'customerName': customerName,
          'bp_code': row['bp_code'] ?? eq['bp_code'],
          'warranty_status': row['warranty_status'] ?? eq['warranty_status'],
          'contract_status': row['contract_status'] ?? eq['contract_status'],
          'expiry_of_warranty':
              row['warranty_expiry'] ?? eq['expiry_of_warranty'],
          'contract_end_date': row['EndDate'] ?? eq['contract_end_date'],
          'type_of_contract': row['ContractType'] ?? eq['type_of_contract'],
          'ContractType': row['ContractType'],
          'StartDate': row['StartDate'],
          'EndDate': row['EndDate'],
          'total_warranty': row['total_warranty'],
          'inclusions': row['inclusions'],
          'exclusions': row['exclusions'],
        });
      } else {
        // Legacy equipment row
        final pk = row['id'];
        final key = '${pk ?? ''}';
        if (key.isNotEmpty && key != 'null') {
          if (!seenEq.contains(key)) {
            seenEq.add(key);
            equipments.add(row);
          }
        } else {
          equipments.add(row);
        }
        if (row['contracts'] is List) {
          for (final c in row['contracts'] as List) {
            if (c is Map) {
              final cm = Map<String, dynamic>.from(c);
              cm['customerId'] = customerId;
              cm['customerName'] = customerName;
              contracts.add(cm);
            }
          }
        }
      }
    }

    return {'equipments': equipments, 'contracts': contracts};
  }

  Future<void> fetchAllEquipments(BuildContext context) async {
    try {
      isLoadingEquipments.value = true;
      customerEquipments.value = [];
      customerContracts.value = [];

      // One call — API filters by manager region (same idea as service list).
      final result = await qc.regionEquipmentList(context);
      result.fold((_) {
        customerEquipments.value = [];
        customerContracts.value = [];
      }, (responseData) {
        final split = _splitEquipmentResponse(
          responseData['data'],
          customerId: 0,
          customerName: null,
        );
        // Enrich customer name from contracts / nested fields when present
        final eqs = <dynamic>[];
        final seenEq = <String>{};
        for (final e in split['equipments']!) {
          final m = Map<String, dynamic>.from(e as Map);
          final key = '${m['id'] ?? ''}';
          if (key.isEmpty || key == 'null' || seenEq.contains(key)) continue;
          seenEq.add(key);
          eqs.add(m);
        }
        final ctrs = <dynamic>[];
        final seenCtr = <String>{};
        for (final c in split['contracts']!) {
          final m = Map<String, dynamic>.from(c as Map);
          final key = '${m['id'] ?? m['ContractID'] ?? ''}';
          if (key.isEmpty || key == 'null' || seenCtr.contains(key)) continue;
          seenCtr.add(key);
          // Prefer contract customer name for display
          m['customerName'] =
              m['customerName'] ?? m['ContractCustomerName'];
          ctrs.add(m);
          // Backfill equipment customerName when missing
          final pk = '${m['equipment_pk'] ?? ''}';
          if (pk.isNotEmpty) {
            for (final e in eqs) {
              if ('${(e as Map)['id']}' == pk && e['customerName'] == null) {
                e['customerName'] = m['ContractCustomerName'];
                e['customerId'] = int.tryParse('${m['customer_id']}') ?? e['customerId'];
              }
            }
          }
        }
        customerEquipments.value = eqs;
        customerContracts.value = ctrs;
      });
    } catch (_) {
      customerEquipments.value = [];
      customerContracts.value = [];
    } finally {
      isLoadingEquipments.value = false;
    }
  }

  Future<void> fetchCustomerEquipments(BuildContext context, int customerId) async {
    try {
      isLoadingEquipments.value = true;
      customerEquipments.value = [];
      customerContracts.value = [];
      final result = await qc.customerEquipmentList(context, customerId);
      result.fold((failure) {
        customerEquipments.value = [];
        customerContracts.value = [];
      }, (responseData) {
        final split = _splitEquipmentResponse(
          responseData['data'],
          customerId: customerId,
          customerName: null,
        );
        customerEquipments.value = split['equipments']!;
        customerContracts.value = split['contracts']!;
      });
    } catch (e) {
      customerEquipments.value = [];
      customerContracts.value = [];
    } finally {
      isLoadingEquipments.value = false;
    }
  }

  Future<Map<String, dynamic>> raiseServiceRequest(
      BuildContext context, Map<String, dynamic> body, {File? image}) async {
    try {
      isRaisingRequest.value = true;
      final result = await qc.raiseRequest(context, body, image: image);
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
  var pmsProgress = <String, dynamic>{}.obs;
  var pmsContractDetails = <String, dynamic>{}.obs;
  var isLoadingPms = false.obs;
  var isPmsSaving = false.obs;

  var pmsChecklist = <dynamic>[].obs;
  var pmsChecklistName = ''.obs;
  var isLoadingPmsChecklist = false.obs;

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
      pmsProgress.value = {};
      pmsContractDetails.value = {};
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

  /// Contract vs PMS — planned / completed / remaining for one SAP contract.
  Future<void> fetchContractPmsVisits(
    BuildContext context, {
    required String contractId,
    String status = 'all',
  }) async {
    try {
      isLoadingPms.value = true;
      final result = await qc.pmsContractVisits(
        context,
        contractId: contractId,
        status: status,
      );
      result.fold(
        (_) {
          pmsUpcomingList.value = [];
          pmsProgress.value = {};
          pmsContractDetails.value = {};
        },
        (responseData) {
          if (responseData is! Map) {
            pmsUpcomingList.value = [];
            return;
          }
          final data = responseData['data'];
          pmsUpcomingList.value = data is List ? data : [];
          final prog = responseData['progress'];
          pmsProgress.value =
              prog is Map ? Map<String, dynamic>.from(prog) : {};
          final det = responseData['details'];
          pmsContractDetails.value =
              det is Map ? Map<String, dynamic>.from(det) : {};
        },
      );
    } catch (_) {
      pmsUpcomingList.value = [];
      pmsProgress.value = {};
      pmsContractDetails.value = {};
    } finally {
      isLoadingPms.value = false;
    }
  }

  Future<void> fetchPmsChecklistForEquipment(
      BuildContext context, int equipmentId) async {
    if (equipmentId < 1) {
      pmsChecklist.value = [];
      pmsChecklistName.value = '';
      return;
    }
    try {
      isLoadingPmsChecklist.value = true;
      final result = await qc.pmsChecklistForEquipment(context, equipmentId);
      result.fold(
        (_) {
          pmsChecklist.value = [];
          pmsChecklistName.value = '';
        },
        (responseData) {
          final data = responseData is Map ? responseData['data'] : null;
          pmsChecklist.value = data is List ? data : [];
          pmsChecklistName.value =
              '${responseData is Map ? (responseData['template_name'] ?? '') : ''}';
        },
      );
    } catch (_) {
      pmsChecklist.value = [];
      pmsChecklistName.value = '';
    } finally {
      isLoadingPmsChecklist.value = false;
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

  // ─── AERB licence expiry ───────────────────────────────────────────

  var aerbUpcomingList = <dynamic>[].obs;
  var isLoadingAerb = false.obs;

  Future<void> fetchUpcomingAerb(
    BuildContext context, {
    int? withinDays,
  }) async {
    try {
      isLoadingAerb.value = true;
      final result =
          await qc.aerbUpcoming(context, withinDays: withinDays);
      result.fold(
        (_) => aerbUpcomingList.value = [],
        (responseData) {
          final data = responseData is Map ? responseData['data'] : null;
          if (data is List) {
            aerbUpcomingList.value = data;
          } else {
            aerbUpcomingList.value = [];
          }
        },
      );
    } catch (_) {
      aerbUpcomingList.value = [];
    } finally {
      isLoadingAerb.value = false;
    }
  }

  Future<Map<String, dynamic>> generateServiceReport(
      BuildContext context, int serviceId,
      {String shockCount = '',
      String emseCount = '',
      String arrival = '',
      String departure = ''}) async {
    try {
      final result = await qc.generateServiceReport(context, serviceId,
          shockCount: shockCount,
          emseCount: emseCount,
          arrival: arrival,
          departure: departure);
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
}