import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:healthware/Login/login_controller.dart';
import 'package:http/http.dart' as http;
import 'package:dartz/dartz.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import '../../../core/headerfiles.dart';
import '../../../core/error/failure.dart';
import '../../../core/error/unauth_dilogbox.dart';
import '../../core/API/URLConst.dart';
import 'package:get/get.dart';
abstract class ServiceSourceRepository {
  Future<Either<Failure, dynamic>> customerServiceList(BuildContext context);
  Future<Either<Failure, dynamic>> Opportunitydetails(BuildContext context,int qd_int);
  // Future<Either<Failure, dynamic>> OpportunityStore(BuildContext context,body,PlatformFile? selectedFile);

  Future<Either<Failure, dynamic>> updateServiceRequest(BuildContext context,body);
  Future<Either<Failure, dynamic>> serviceFeedback(BuildContext context,body);
  Future<Either<Failure, dynamic>> getserviceFeedback(BuildContext context,int serviceId);
  Future<Either<Failure, dynamic>> getServiceWorkFlow(BuildContext context,int serviceId);
  Future<Either<Failure, dynamic>> pmsUpcoming(BuildContext context,
      {int withinDays = 60, int? customerId, int? equipmentId});
  Future<Either<Failure, dynamic>> actionList(BuildContext context, int serviceId);

}

class ServiceSourceImpl implements ServiceSourceRepository {
  int? id; // Nullable int

  Future<int?> getUserName() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    id = prefs.getInt('userId');
    return id;
  }
  @override
  Future<Either<Failure, dynamic>> customerServiceList(BuildContext context) async {
    try {

      id = await getUserName();
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse('${URLConst.baseURL}${URLConst.customerServices_list}$id');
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
  // @override
  // Future<Either<Failure, dynamic>> OpportunityStore (context,body) async {
  //   try{
  //     final headers = await ApiHelper.getHeaders();
  //
  //     final url = Uri.parse(URLConst.baseURL+URLConst.storeService);
  //
  //     final response = await http.post(
  //       url,
  //       headers: headers,
  //       body: json.encode(body),
  //     );
  //
  //
  //
  //
  //
  //     print(response.body);
  //     print("Opportunity update fetched: ${response.body}");
  //
  //     if (response.statusCode == 401) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text('Unauthorized access'),
  //           duration: Duration(seconds: 3),
  //           backgroundColor: Colors.red,
  //         ),
  //       );
  //       UnauthDilogbox();
  //       return Left(Failure(
  //         statusCode: 401,
  //         message: 'Unauthorized access',
  //       ));
  //     }
  //     if (response.statusCode == 200) {
  //       print("Opportunity update: ${response.body}");
  //       final Map<String, dynamic> jsonResponse = json.decode(response.body);
  //       return Right(jsonResponse);
  //
  //     } else {
  //       return Left(Failure(
  //         statusCode: response.statusCode,
  //         message: 'Failed to post order',
  //       ));
  //     }
  //   } catch (e) {
  //     return Left(Failure(
  //       statusCode: 500,
  //       message: 'Error occurred: $e',
  //     ));
  //   }
  // }
  @override
  Future<Either<Failure, dynamic>> updateServiceRequest (context,body) async {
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
  Future<Either<Failure, dynamic>> serviceFeedback (context,body) async {
    try{
      final headers = await ApiHelper.getHeaders();

      final url = Uri.parse(URLConst.baseURL+URLConst.serviceFeedback);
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
  Future<Either<Failure, dynamic>> getserviceFeedback(BuildContext context,serviceId) async {
    try {
      final headers = await ApiHelper.getHeaders();

      final url = Uri.parse("${URLConst.baseURL}${URLConst.serviveFeedback}$serviceId");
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
  Future<Either<Failure, dynamic>> getServiceWorkFlow (BuildContext context,serviceId) async {
    try {
      final headers = await ApiHelper.getHeaders();

      final url = Uri.parse(URLConst.baseURL+URLConst.serviveWorkflow+"$serviceId");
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
  Future<Either<Failure, dynamic>> pmsUpcoming(
    BuildContext context, {
    int withinDays = 60,
    int? customerId,
    int? equipmentId,
  }) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final qs = <String, String>{'within_days': '$withinDays'};
      if (customerId != null) qs['customer_id'] = '$customerId';
      if (equipmentId != null) qs['equipment_id'] = '$equipmentId';
      final query =
          qs.entries.map((e) => '${e.key}=${e.value}').join('&');
      final url =
          Uri.parse('${URLConst.baseURL}${URLConst.pms_upcoming}?$query');
      print(url);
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
          statusCode: 401,
          message: 'Unauthorized access',
        ));
      }
      if (response.statusCode == 200) {
        final body = json.decode(response.body);
        return Right(body);
      }
      return Left(Failure(
        statusCode: response.statusCode,
        message: 'Failed to fetch upcoming PMS',
      ));
    } catch (e) {
      return Left(Failure(
        statusCode: 500,
        message: 'Error occurred: $e',
      ));
    }
  }
}