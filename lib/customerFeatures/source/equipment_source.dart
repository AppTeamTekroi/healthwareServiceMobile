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
abstract class EquipmentSourceRepository {
  Future<Either<Failure, dynamic>> equipmentList();
  Future<Either<Failure, dynamic>> Opportunitydetails(BuildContext context,int qd_int);
  Future<Either<Failure, dynamic>> OpportunityStore(BuildContext context,body, File? selectedFile);

}

class EquipmentSourceImpl implements EquipmentSourceRepository {
  int? id; // Nullable int

  Future<int?> getUserName() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    id = prefs.getInt('userId');
    return id;
  }
  @override
  Future<Either<Failure, dynamic>> equipmentList() async {
    try {
      id = await getUserName();

      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse('${URLConst.baseURL}${URLConst.Equipment_list}$id');
      print(url);
      final response = await http.get(
        url,
        headers: headers,
      );
    //  print("List fetched: ${response.body}");

      // if (response.statusCode == 401) {
      //   ScaffoldMessenger.of(context).showSnackBar(
      //     SnackBar(
      //       content: Text('Unauthorized access'),
      //       duration: Duration(seconds: 3),
      //       backgroundColor: Colors.red,
      //     ),
      //   );
      //   UnauthDilogbox(); // Call your custom dialog here if needed.
      //   return Left(Failure(
      //     statusCode: 401,
      //     message: 'Unauthorized access',
      //   ));
      // }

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
  @override
  Future<Either<Failure, dynamic>> OpportunityStore(
      BuildContext context, body, File? selectedFile) async {
    try{
      final headers = await ApiHelper.getHeaders();

       final url = Uri.parse(URLConst.baseURL+URLConst.storeService);

      var request = await http.MultipartRequest('POST',url);
      body.forEach((key, value) {
        request.fields[key] = value == null ? '' : value.toString();
      });

      print('Selected file path: ${selectedFile?.path}');

      if (selectedFile != null && selectedFile.path.isNotEmpty) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'image',
            selectedFile.path,
          ),
        );
      }

      request.headers.addAll(headers);
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);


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
          message: 'Failed to post order',
        ));
      }
    } catch (e) {
      return Left(Failure(
        statusCode: 500,
        message: 'Error occurred: $e',
      ));
    }
  }

  Future<Either<Failure, dynamic>> storeEnquiry(
      BuildContext context, Map<String, dynamic> body) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse('${URLConst.baseURL}${URLConst.storeEnquiry}');
      final response = await http.post(
        url,
        headers: headers,
        body: json.encode(body),
      );

      if (response.statusCode == 401) {
        UnauthDilogbox();
        return Left(Failure(statusCode: 401, message: 'Unauthorized access'));
      }

      final decoded = json.decode(response.body);
      if (response.statusCode == 200 && decoded is Map) {
        return Right(Map<String, dynamic>.from(decoded));
      }
      final message = decoded is Map
          ? '${decoded['message'] ?? 'Could not raise enquiry'}'
          : 'Could not raise enquiry';
      return Left(Failure(statusCode: response.statusCode, message: message));
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
  }


}