import 'dart:convert';
import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import '../../core/API/URLConst.dart';
import '../../core/error/failure.dart';
import '../../core/error/unauth_dilogbox.dart';
import '../../core/headerfiles.dart';



abstract class ManagerServiceSourceRepository {
  Future<Either<Failure, dynamic>> managerServiceList(BuildContext context,int? id);
  Future<Either<Failure, dynamic>> assignEngineer(BuildContext context,body);
  Future<Either<Failure, dynamic>> actionList(BuildContext context,Serviceid);
  Future<Either<Failure, dynamic>> customerList(BuildContext context);
  Future<Either<Failure, dynamic>> customerEquipmentList(BuildContext context, int customerId);
  /// Manager/engineer region-scoped list (no customer id) — same filter idea as services.
  Future<Either<Failure, dynamic>> regionEquipmentList(BuildContext context);
  Future<Either<Failure, dynamic>> raiseRequest(
      BuildContext context, Map<String, dynamic> body, {File? image});
  Future<Either<Failure, dynamic>> overview(BuildContext context);

  // PMS
  Future<Either<Failure, dynamic>> pmsSchedule(
      BuildContext context, Map<String, dynamic> body);
  Future<Either<Failure, dynamic>> pmsUpcoming(BuildContext context,
      {int withinDays = 30, int? customerId, int? equipmentId});
  Future<Either<Failure, dynamic>> pmsContractVisits(BuildContext context,
      {required String contractId, String status = 'all'});
  Future<Either<Failure, dynamic>> pmsReschedule(
      BuildContext context, Map<String, dynamic> body);
  Future<Either<Failure, dynamic>> pmsConvertToService(
      BuildContext context, Map<String, dynamic> body);
  Future<Either<Failure, dynamic>> pmsRefreshOverdue(BuildContext context);
  Future<Either<Failure, dynamic>> pmsChecklistForEquipment(
      BuildContext context, int equipmentId);

  // AERB
  Future<Either<Failure, dynamic>> aerbUpcoming(BuildContext context,
      {int? withinDays});

  Future<Either<Failure, dynamic>> generateServiceReport(
      BuildContext context, int serviceId,
      {String shockCount = '',
      String emseCount = '',
      String arrival = '',
      String departure = ''});
}

class ManagerServiceSourceImpl implements ManagerServiceSourceRepository {
  int? id; // Nullable int

  Future<int?> getUserName() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    id = prefs.getInt('userId');
    return id;
  }

  @override
  Future<Either<Failure, dynamic>> managerServiceList(BuildContext context,serviceid) async {
    try {
      id = await getUserName();
      final headers = await ApiHelper.getHeaders();
      // List-all: use /all so older servers with required {serviceId} still match.
      // Single: get_service_request/{id}
      final path = (serviceid == null ||
              '$serviceid' == 'null' ||
              '$serviceid'.isEmpty)
          ? '${URLConst.managerServices}/all'
          : '${URLConst.managerServices}/$serviceid';
      final url = Uri.parse('${URLConst.baseURL}$path');
      print(url);
      final response = await http.get(
        url,
        headers: headers,
      );

      if (response.statusCode == 401) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unauthorized access'),
            duration: Duration(seconds: 3),
            backgroundColor: Colors.red,
          ),
        );
        UnauthDilogbox();
        return Left(Failure(
          statusCode: 401,
          message: 'Unauthorized access',
        ));
      }

      if (response.statusCode == 200 || response.statusCode == 404) {
        // 404 with empty body treated as empty list (stale route cache)
        Map<String, dynamic> jsonResponse;
        try {
          final decoded = json.decode(response.body);
          jsonResponse = decoded is Map<String, dynamic>
              ? decoded
              : {'status': true, 'data': <dynamic>[]};
        } catch (_) {
          jsonResponse = {'status': true, 'data': <dynamic>[]};
        }
        if (jsonResponse['data'] is! List) {
          jsonResponse['data'] = <dynamic>[];
        }
        return Right(jsonResponse);
      } else {
        // Surface API error body (e.g. 500 SQL) for debugging
        String msg = 'Failed to fetch service list';
        try {
          final body = json.decode(response.body);
          if (body is Map) {
            msg = (body['error'] ?? body['message'] ?? msg).toString();
          }
        } catch (_) {}
        print('serviceList HTTP ${response.statusCode}: ${response.body}');
        return Left(Failure(
          statusCode: response.statusCode,
          message: msg,
        ));
      }
    } catch (e) {
      return Left(Failure(
        statusCode: 500,
        message: 'Error occurred: $e',
      ));
    }
  }

  @override
  Future<Either<Failure, dynamic>> engineerlist(BuildContext context) async {
    try {
      id = await getUserName();
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse(
          '${URLConst.baseURL}${URLConst.engineer_list}');
      print(url);
      final response = await http.get(
        url,
        headers: headers,
      );
      //  print("List fetched: ${response.body}");

      if (response.statusCode == 401) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unauthorized access'),
            duration: Duration(seconds: 3),
            backgroundColor: Colors.red,
          ),
        );
        UnauthDilogbox();
        return Left(Failure(
          statusCode: 401,
          message: 'Unauthorized access',
        ));
      }

      if (response.statusCode == 200) {
        // print("Opportunity List fetched: ${response.body}");
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        return Right(jsonResponse);
      } else {
        return Left(Failure(
          statusCode: response.statusCode,
          message: 'Failed to fetch Opportunity list data',
        ));
      }
    } catch (e) {
      return Left(Failure(
        statusCode: 500,
        message: 'Error occurred: $e',
      ));
    }
  }

  @override
  Future<Either<Failure, dynamic>> assignEngineer (context,body) async {
    try{
      final headers = await ApiHelper.getHeaders();

      final url = Uri.parse(URLConst.baseURL+URLConst.assign_engineer);
      print(url);
      final response = await http.post(
        url,
        headers: headers,
        body: json.encode(body),
      );

      print(response.body);
      print("Opportunity update fetched: ${response.body}");

      if (response.statusCode == 401) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unauthorized access'),
            duration: Duration(seconds: 3),
            backgroundColor: Colors.red,
          ),
        );
        UnauthDilogbox();
        return Left(Failure(
          statusCode: 401,
          message: 'Unauthorized access',
        ));
      }
      if (response.statusCode == 200) {
        print("Opportunity update: ${response.body}");
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        return Right(jsonResponse);

      } else {
        return Left(Failure(
          statusCode: response.statusCode,
          message: 'Failed to update request',
        ));
      }
    } catch (e) {
      return Left(Failure(
        statusCode: 500,
        message: 'Error occurred: $e',
      ));
    }
  }

  @override
  Future<Either<Failure, dynamic>> customerList(BuildContext context) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse(
          '${URLConst.baseURL}${URLConst.manager_customer_list}');
      print(url);
      final response = await http.get(url, headers: headers);

      if (response.statusCode == 401) {
        UnauthDilogbox();
        return Left(Failure(statusCode: 401, message: 'Unauthorized access'));
      }
      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        return Right(jsonResponse);
      }
      return Left(Failure(
        statusCode: response.statusCode,
        message: 'Failed to fetch customer list',
      ));
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
  }

  @override
  Future<Either<Failure, dynamic>> customerEquipmentList(
      BuildContext context, int customerId) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse(
          '${URLConst.baseURL}${URLConst.Equipment_list}$customerId');
      print(url);
      final response = await http.get(url, headers: headers);

      if (response.statusCode == 401) {
        UnauthDilogbox();
        return Left(Failure(statusCode: 401, message: 'Unauthorized access'));
      }
      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        return Right(jsonResponse);
      }
      return Left(Failure(
        statusCode: response.statusCode,
        message: 'Failed to fetch equipment list',
      ));
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
  }

  @override
  Future<Either<Failure, dynamic>> regionEquipmentList(
      BuildContext context) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('userId');
      // Pass logged-in userId: equipmentList/{userId}
      // API uses auth role — manager → region contracts; NSM → all; customer → self
      final url = Uri.parse(
          '${URLConst.baseURL}${URLConst.Equipment_list}${userId ?? ''}');
      print(url);
      final response = await http.get(url, headers: headers);

      if (response.statusCode == 401) {
        UnauthDilogbox();
        return Left(Failure(statusCode: 401, message: 'Unauthorized access'));
      }
      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        return Right(jsonResponse);
      }
      return Left(Failure(
        statusCode: response.statusCode,
        message: 'Failed to fetch region equipment list',
      ));
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
  }

  @override
  Future<Either<Failure, dynamic>> overview(BuildContext context) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url =
          Uri.parse('${URLConst.baseURL}${URLConst.manager_overview}');
      print(url);
      final response = await http.get(url, headers: headers);

      if (response.statusCode == 401) {
        UnauthDilogbox();
        return Left(Failure(statusCode: 401, message: 'Unauthorized access'));
      }
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        return Right(decoded);
      }
      return Left(Failure(
        statusCode: response.statusCode,
        message: 'Failed to fetch overview',
      ));
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
  }

  @override
  Future<Either<Failure, dynamic>> raiseRequest(
      BuildContext context, Map<String, dynamic> body, {File? image}) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse('${URLConst.baseURL}${URLConst.storeService}');
      print(url);

      final request = http.MultipartRequest('POST', url);
      body.forEach((key, value) {
        if (value != null) {
          request.fields[key] = value.toString();
        }
      });
      if (image != null) {
        request.files.add(await http.MultipartFile.fromPath('image', image.path));
      }
      request.headers.addAll(headers);

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      print(response.body);

      if (response.statusCode == 401) {
        UnauthDilogbox();
        return Left(Failure(statusCode: 401, message: 'Unauthorized access'));
      }
      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        return Right(jsonResponse);
      }
      return Left(Failure(
        statusCode: response.statusCode,
        message: 'Failed to raise service request',
      ));
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
  }

  @override
  Future<Either<Failure, dynamic>> actionList(BuildContext context,Serviceid) async {
    try {
      id = await getUserName();
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse(
          '${URLConst.baseURL}${URLConst.action_list}$Serviceid');
      print(url);
      final response = await http.get(
        url,
        headers: headers,
      );
      //  print("List fetched: ${response.body}");

      if (response.statusCode == 401) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unauthorized access'),
            duration: Duration(seconds: 3),
            backgroundColor: Colors.red,
          ),
        );
        UnauthDilogbox();
        return Left(Failure(
          statusCode: 401,
          message: 'Unauthorized access',
        ));
      }

      if (response.statusCode == 200) {
        // print("Opportunity List fetched: ${response.body}");
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        return Right(jsonResponse);
      } else {
        return Left(Failure(
          statusCode: response.statusCode,
          message: 'Failed to fetch Opportunity list data',
        ));
      }
    } catch (e) {
      return Left(Failure(
        statusCode: 500,
        message: 'Error occurred: $e',
      ));
    }
  }

  // ─── PMS ───────────────────────────────────────────────────────────

  @override
  Future<Either<Failure, dynamic>> pmsSchedule(
      BuildContext context, Map<String, dynamic> body) async {
    return _postJson(context, URLConst.pms_schedule, body);
  }

  @override
  Future<Either<Failure, dynamic>> pmsUpcoming(
    BuildContext context, {
    int withinDays = 30,
    int? customerId,
    int? equipmentId,
  }) async {
    final qs = <String, String>{'within_days': '$withinDays'};
    if (customerId != null) qs['customer_id'] = '$customerId';
    if (equipmentId != null) qs['equipment_id'] = '$equipmentId';
    final query =
        qs.entries.map((e) => '${e.key}=${e.value}').join('&');
    return _getJson(context, '${URLConst.pms_upcoming}?$query');
  }

  @override
  Future<Either<Failure, dynamic>> pmsContractVisits(
    BuildContext context, {
    required String contractId,
    String status = 'all',
  }) async {
    final qs = <String, String>{
      'contract_id': contractId.trim(),
      'status': status,
    };
    final query =
        qs.entries.map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}').join('&');
    return _getJson(context, '${URLConst.pms_contract_visits}?$query');
  }

  @override
  Future<Either<Failure, dynamic>> pmsReschedule(
      BuildContext context, Map<String, dynamic> body) async {
    return _postJson(context, URLConst.pms_reschedule, body);
  }

  @override
  Future<Either<Failure, dynamic>> pmsConvertToService(
      BuildContext context, Map<String, dynamic> body) async {
    return _postJson(context, URLConst.pms_convert_to_service, body);
  }

  @override
  Future<Either<Failure, dynamic>> pmsRefreshOverdue(
      BuildContext context) async {
    return _getJson(context, URLConst.pms_refresh_overdue);
  }

  @override
  Future<Either<Failure, dynamic>> pmsChecklistForEquipment(
      BuildContext context, int equipmentId) async {
    return _getJson(
        context, '${URLConst.pmsChecklistForEquipment}$equipmentId');
  }

  @override
  Future<Either<Failure, dynamic>> aerbUpcoming(
    BuildContext context, {
    int? withinDays,
  }) async {
    final qs = <String>[];
    if (withinDays != null) qs.add('within_days=$withinDays');
    final query = qs.isEmpty ? '' : '?${qs.join('&')}';
    return _getJson(context, '${URLConst.aerb_upcoming}$query');
  }

  @override
  Future<Either<Failure, dynamic>> generateServiceReport(
      BuildContext context, int serviceId,
      {String shockCount = '',
      String emseCount = '',
      String arrival = '',
      String departure = ''}) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url =
          Uri.parse('${URLConst.baseURL}${URLConst.generateServiceReport}');
      final response = await http.post(
        url,
        headers: headers,
        body: json.encode({
          'service_id': serviceId,
          'system_shock_count': shockCount,
          'system_emse_count': emseCount,
          'equipment_on_arrival': arrival,
          'equipment_on_departure': departure,
        }),
      );
      if (response.statusCode == 401) {
        UnauthDilogbox();
        return Left(Failure(statusCode: 401, message: 'Unauthorized access'));
      }
      if (response.statusCode == 200 ||
          response.statusCode == 403 ||
          response.statusCode == 500) {
        final decoded = json.decode(response.body);
        if (decoded is Map<String, dynamic>) {
          return Right(decoded);
        }
        return Right({'success': false, 'message': 'Unexpected response'});
      }
      return Left(Failure(
        statusCode: response.statusCode,
        message: 'Failed to generate service report',
      ));
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error: $e'));
    }
  }

  // ─── shared JSON helpers ────────────────────────────────────────────

  Future<Either<Failure, dynamic>> _getJson(
      BuildContext context, String path) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse('${URLConst.baseURL}$path');
      print(url);
      final response = await http.get(url, headers: headers);
      if (response.statusCode == 401) {
        UnauthDilogbox();
        return Left(Failure(statusCode: 401, message: 'Unauthorized access'));
      }
      if (response.statusCode == 200) {
        return Right(json.decode(response.body));
      }
      return Left(Failure(
        statusCode: response.statusCode,
        message: 'Request failed (${response.statusCode})',
      ));
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error: $e'));
    }
  }

  Future<Either<Failure, dynamic>> _postJson(
      BuildContext context, String path, Map<String, dynamic> body) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse('${URLConst.baseURL}$path');
      print(url);
      final response = await http.post(
        url,
        headers: headers,
        body: json.encode(body),
      );
      print("-------${response.body}");
      if (response.statusCode == 401) {
        UnauthDilogbox();
        return Left(Failure(statusCode: 401, message: 'Unauthorized access'));
      }
      if (response.statusCode == 200 || response.statusCode == 201) {
        return Right(json.decode(response.body));
      }
      return Left(Failure(
        statusCode: response.statusCode,
        message: 'Request failed (${response.statusCode})',
      ));
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error: $e'));
    }
  }
}