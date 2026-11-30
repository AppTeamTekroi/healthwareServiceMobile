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
abstract class GlobalSourceRepository {
  Future<Either<Failure, dynamic>> contactList(BuildContext context);
  // Future<Either<Failure, dynamic>> addressList(BuildContext context);
  Future<Either<Failure, dynamic>> profileList();

// Future<Either<Failure, dynamic>> Opportunitydetails(BuildContext context,int qd_int);
  // Future<Either<Failure, dynamic>> OpportunityStore(BuildContext context,body);
}











class GlobalSourceImpl implements GlobalSourceRepository {
  int? id;

  Future<int?> getUserName() async {

    SharedPreferences prefs = await SharedPreferences.getInstance();
    id = prefs.getInt('userId');
    return id;
  }
  @override
  Future<Either<Failure, dynamic>> contactList(BuildContext context) async {
    try {
      id = await getUserName();

      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse('${URLConst.baseURL}${URLConst.contactApi}$id');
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
        UnauthDilogbox(); // Call your custom dialog here if needed.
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
  // Future<Either<Failure, dynamic>> addressList(BuildContext context) async {
  //   try {
  //     id = await getUserName();
  //
  //     final headers = await ApiHelper.getHeaders();
  //     final url = Uri.parse(
  //         '${URLConst.baseURL}${URLConst.addressApi}$id');
  //     print(url);
  //     final response = await http.get(
  //       url,
  //       headers: headers,
  //     );
  //     //  print("List fetched: ${response.body}");
  //
  //     if (response.statusCode == 401) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(
  //           content: Text('Unauthorized access'),
  //           duration: Duration(seconds: 3),
  //           backgroundColor: Colors.red,
  //         ),
  //       );
  //       UnauthDilogbox(); // Call your custom dialog here if needed.
  //       return Left(Failure(
  //         statusCode: 401,
  //         message: 'Unauthorized access',
  //       ));
  //     }
  //
  //     if (response.statusCode == 200) {
  //       // print("Opportunity List fetched: ${response.body}");
  //       final Map<String, dynamic> jsonResponse = json.decode(response.body);
  //       return Right(jsonResponse);
  //     } else {
  //       return Left(Failure(
  //         statusCode: response.statusCode,
  //         message: 'Failed to fetch Opportunity list data',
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
  Future<Either<Failure, dynamic>> profileList() async {
    try {
      id = await getUserName();

      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse(
          '${URLConst.baseURL}${URLConst.profile}$id');
      print(url);
      final response = await http.get(
        url,
        headers: headers,
      );
      //  print("List fetched: ${response.body}");

      if (response.statusCode == 401) {
        // ScaffoldMessenger.of(context).showSnackBar(
        //   SnackBar(
        //     content: Text('Unauthorized access'),
        //     duration: Duration(seconds: 3),
        //     backgroundColor: Colors.red,
        //   ),
        // );
        // UnauthDilogbox(); // Call your custom dialog here if needed.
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
}
