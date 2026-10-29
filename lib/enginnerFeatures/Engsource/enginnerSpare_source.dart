import 'dart:convert';
import 'package:dartz/dartz_unsafe.dart';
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
import 'dart:io';

abstract class EngineerSpareSourceRepository {
  Future<Either<Failure, dynamic>> sparesList(BuildContext context);
  // Future<Either<Failure, dynamic>> RequestedSpsres(BuildContext context,int qd_int);
  // Future<Either<Failure, dynamic>> updateEngineerServiceRequest(BuildContext context,body);
  // Future<Either<Failure, dynamic>> postWorkFlow(BuildContext context,body,String type);
  Future<Either<Failure, dynamic>> SpareRequestStore(BuildContext context,body,dynamic spareImages);
  Future<Either<Failure, dynamic>> UpdateSpareStatus(BuildContext context,body);
  Future<Either<Failure, dynamic>> Requestedspares(BuildContext context,int? id);

}


class  EngineerSpareSourceImpl implements EngineerSpareSourceRepository {
  int? id; // Nullable int

  Future<int?> getUserName() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    id = prefs.getInt('userId');
    return id;
  }

  @override
  Future<Either<Failure, dynamic>> sparesList(BuildContext context) async {
    try {
      id = await getUserName();

      final headers = await ApiHelper.getHeaders();

      final url = Uri.parse("${URLConst.baseURL}${URLConst.spareList}");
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
  // Future<Either<Failure, dynamic>> SpareRequestStore (BuildContext context,body,spareImages) async {
  //   try{
  //
  //
  //     print(body);
  //
  //     final headers = await ApiHelper.getHeaders();
  //
  //     // final url = Uri.parse(URLConst.baseURL+URLConst.storespare_Request);
  //
  //     final url = Uri.parse('');
  //
  //     var request = await http.MultipartRequest('POST',url);
  //     body.forEach((key, value) {
  //       request.fields[key] = value.toString();
  //     });
  //
  //     // for(var file in files) {
  //     //   if (file.path != null) {
  //     //     print(file.path);
  //     //     request.files.add(
  //     //       await http.MultipartFile.fromPath(
  //     //         'images[]',
  //     //         file.path!,
  //     //       ),
  //     //     );
  //     //   }
  //     // }
  //     for (var entry in spareImages.entries) {
  //       File? file = entry.value;
  //       if (file != null) {
  //
  //         final multipartFile = await http.MultipartFile.fromPath(
  //           'images[]',
  //           file.path,
  //         );
  //
  //         request.files.add(multipartFile);
  //       }
  //     }
  //     request.headers.addAll(headers);
  //     var streamedResponse = await request.send();
  //
  //     var response = await http.Response.fromStream(streamedResponse);
  //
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


  Future<Either<Failure, dynamic>> SpareRequestStore (BuildContext context,body,spareImages) async {
    try{


      print(body);
      print(spareImages);

      final headers = await ApiHelper.getHeaders();

      final url = Uri.parse(URLConst.baseURL+URLConst.storespare_Request);

      var request = http.MultipartRequest('POST', url);

      request.fields['service_id'] = body['service_id'].toString();
      request.fields['equipmentId'] = body['equipmentId'].toString();
      request.fields['region'] = (body['region'] ?? '').toString();

      request.fields['spare_id'] = jsonEncode(body['spare_id']);
      request.fields['defective_sr_no'] = jsonEncode(body['defective_sr_no']);
      request.fields['remark'] = jsonEncode(body['remark'] ?? {});
      request.fields['reason'] = jsonEncode(body['reason'] ?? {});
      request.fields['quantity'] = jsonEncode(body['quantity'] ?? {});

      for (var entry in spareImages.entries) {
        int spareId = entry.key;
        List<File?> files = entry.value;

        if (files != null && files.isNotEmpty) {
          for (var file in files) {
            if (file != null) {
              final multipartFile = await http.MultipartFile.fromPath(
                'images[$spareId][]', // ✅ Laravel-compatible array notation
                file.path,
              );
              request.files.add(multipartFile);
            }
          }
        }
      }


      request.headers.addAll(headers);
      var streamedResponse = await request.send();

      var response = await http.Response.fromStream(streamedResponse);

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

  @override
  Future<Either<Failure, dynamic>> Requestedspares(BuildContext context,spareId) async {
    try {
      id = await getUserName();

      final headers = await ApiHelper.getHeaders();

      final url = Uri.parse("${URLConst.baseURL}${URLConst.spare_Request}/$spareId");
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
  Future<Either<Failure, dynamic>> UpdateSpareStatus (BuildContext context,body) async {
    try{
      final headers = await ApiHelper.getHeaders();

      final url = Uri.parse(URLConst.baseURL+URLConst.spareUpdate);

      var response = await http.post(url,body: body,headers: headers);
      // body.forEach((key, value) {
      //   request.fields[key] = value.toString();
      // });

      // if (file != null && file.path.isNotEmpty) {
      //   request.files.add(
      //     await http.MultipartFile.fromPath(
      //       'attachements',
      //       file.path,
      //     ),
      //   );
      // }

      // request.headers.addAll(headers);
      // var streamedResponse = await request.send();
      // var response = await http.Response.fromStream(streamedResponse);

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

}
