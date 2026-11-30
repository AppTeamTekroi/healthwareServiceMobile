import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:dartz/dartz.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import '../../../core/headerfiles.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/unauth_dilogbox.dart';
import '../../Login/login_controller.dart';
import '../../core/API/URLConst.dart';
import'package:get/get.dart';

abstract class EngineerservicesSourceRepository {
  Future<Either<Failure, dynamic>> servicesList(BuildContext context);
  Future<Either<Failure, dynamic>> Opportunitydetails(BuildContext context,int qd_int);
  Future<Either<Failure, dynamic>> updateEngineerServiceRequest(BuildContext context,body);
  Future<Either<Failure, dynamic>> postWorkFlow(BuildContext context,body,String type);
  Future<Either<Failure, dynamic>> actionList(BuildContext context, int serviceId);
  Future<Either<Failure, dynamic>> generateServiceReport(
      BuildContext context, int serviceId,
      {String shockCount = '',
      String emseCount = '',
      String arrival = '',
      String departure = ''});
  Future<Either<Failure, dynamic>> updateBookField(
      BuildContext context, int serviceId, String bookField);
}

class  EngineerservicesSourceImpl implements EngineerservicesSourceRepository {
  int? id; // Nullable int

  Future<int?> getUserName() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    id = prefs.getInt('userId');
    print(prefs.getInt('access_token'));
    return id;
  }

  @override
  Future<Either<Failure, dynamic>> servicesList(BuildContext context) async {
    try {
      id = await getUserName();

      final headers = await ApiHelper.getHeaders();

      final url = Uri.parse("${URLConst.baseURL}${URLConst.EnginnerServices_list}$id");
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

      // 200 = success; older API returned 404 when empty — treat as empty list
      if (response.statusCode == 200 || response.statusCode == 404) {
        final decoded = json.decode(response.body);
        if (decoded is Map<String, dynamic>) {
          if (decoded['data'] is! List) {
            decoded['data'] = <dynamic>[];
          }
          return Right(decoded);
        }
        return Right({'status': true, 'data': <dynamic>[]});
      }
      return Left(Failure(
        statusCode: response.statusCode,
        message: 'Failed to fetch Opportunity list data',
      ));
    } catch (e) {
      return Left(Failure(
        statusCode: 500,
        message: 'Error occurred: $e',
      ));
    }
  }
  @override
  Future<Either<Failure, dynamic>> Opportunitydetails(BuildContext context,qd_int) async {
    try {
      final headers = await ApiHelper.getHeaders();

      final url = Uri.parse(URLConst.baseURL+URLConst.serviveHistory+"$qd_int");
      print(url);
      final response = await http.get(
        url,
        headers: headers,
      );
      print("List fetched: ${response.body}");

      if (response.statusCode == 401) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unauthorized access'),
            duration: Duration(seconds: 3),
            backgroundColor: Colors.red,
          ),
        );
        UnauthDilogbox(); // Call your custom dialog here if needed.
        return Left(Failure(
          statusCode: 401,
          message: 'Unauthorized access',
        ));
      }

      if (response.statusCode == 200) {
        print("Opportunity details fetched: ${response.body}");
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
  Future<Either<Failure, dynamic>> updateEngineerServiceRequest (context,body) async {
    try{
      final headers = await ApiHelper.getHeaders();

      final url = Uri.parse(URLConst.baseURL+URLConst.updateService);
      print(url);
      final response = await http.post(
        url,
        headers: headers,
        body: jsonEncode(body),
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
  Future<Either<Failure, dynamic>> postWorkFlow (context,body,type) async {
    try{
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse(URLConst.baseURL+URLConst.startWork);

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
      print(response.body);
      Map<String, dynamic> jsonResponse = {};
      try {
        final decoded = json.decode(response.body);
        if (decoded is Map) {
          jsonResponse = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}

      final okStatus = response.statusCode >= 200 && response.statusCode < 300;
      if (okStatus || jsonResponse['success'] == true) {
        if (jsonResponse.isEmpty) {
          jsonResponse = {'success': true, 'message': 'Updated'};
        }
        return Right(jsonResponse);
      }

      final serverMessage = jsonResponse['message']?.toString();
      return Left(Failure(
        statusCode: response.statusCode,
        message: (serverMessage != null && serverMessage.isNotEmpty)
            ? serverMessage
            : 'Failed to update request',
      ));
    } catch (e) {
      return Left(Failure(
        statusCode: 500,
        message: 'Error occurred: $e',
      ));
    }
  }

  @override
  Future<Either<Failure, dynamic>> actionList(
      BuildContext context, int serviceId) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse(
          '${URLConst.baseURL}${URLConst.action_list}$serviceId');
      final response = await http.get(url, headers: headers);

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
            statusCode: 401, message: 'Unauthorized access'));
      }
      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse =
            json.decode(response.body);
        return Right(jsonResponse);
      }
      return Left(Failure(
        statusCode: response.statusCode,
        message: 'Failed to fetch milestones',
      ));
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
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
          Uri.parse(URLConst.baseURL + URLConst.generateServiceReport);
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unauthorized access'),
            duration: Duration(seconds: 3),
            backgroundColor: Colors.red,
          ),
        );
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
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
  }

  @override
  Future<Either<Failure, dynamic>> updateBookField(
      BuildContext context, int serviceId, String bookField) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse(URLConst.baseURL + URLConst.updateBookField);
      final response = await http.post(
        url,
        headers: headers,
        body: json.encode({
          'service_id': serviceId,
          'book_field': bookField,
        }),
      );
      if (response.statusCode == 401) {
        UnauthDilogbox();
        return Left(Failure(statusCode: 401, message: 'Unauthorized access'));
      }
      final decoded = json.decode(response.body);
      if (decoded is Map<String, dynamic>) return Right(decoded);
      return Right({'success': false, 'message': 'Unexpected response'});
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
  }
}
