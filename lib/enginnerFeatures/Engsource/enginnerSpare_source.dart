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
  Future<Either<Failure, dynamic>> sparesList(BuildContext context, {String? search});
  Future<Either<Failure, dynamic>> SpareRequestStore(BuildContext context,body,dynamic spareImages);
  Future<Either<Failure, dynamic>> UpdateSpareStatus(BuildContext context,body);
  Future<Either<Failure, dynamic>> syncServiceToSap(BuildContext context, int serviceId);
  Future<Either<Failure, dynamic>> cancelSpareRequest(BuildContext context, Map<String, dynamic> body);
  Future<Either<Failure, dynamic>> markSpareReceived(BuildContext context, Map<String, dynamic> body);
  Future<Either<Failure, dynamic>> markSpareUsed(BuildContext context, Map<String, dynamic> body);
  Future<Either<Failure, dynamic>> engineerStock(BuildContext context);
  Future<Either<Failure, dynamic>> consumeFromStock(BuildContext context, Map<String, dynamic> body);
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
  Future<Either<Failure, dynamic>> sparesList(BuildContext context, {String? search}) async {
    try {
      id = await getUserName();

      final headers = await ApiHelper.getHeaders();

      final q = (search ?? '').trim();
      final params = <String, String>{
        if (q.isNotEmpty) 'search': q,
        'limit': '100',
      };
      // Prefer live SAP search; spare-list also proxies SAP on server.
      final url = Uri.parse("${URLConst.baseURL}${URLConst.searchSpares}")
          .replace(queryParameters: params);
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

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded is Map<String, dynamic>) {
          final raw = decoded['data'];
          final list = raw is List ? raw : <dynamic>[];
          final mapped = list.whereType<Map>().map((e) {
            final m = Map<String, dynamic>.from(e);
            final code = (m['ItemCode'] ?? m['item_code'] ?? m['partNo'] ?? '')
                .toString()
                .trim();
            final name = (m['ItemName'] ?? m['spare_item'] ?? m['item'] ?? '')
                .toString()
                .trim();
            final frgn = (m['FrgnName'] ?? m['frgn_name'] ?? '').toString().trim();
            final group =
                (m['ItemGroup'] ?? m['model'] ?? '').toString().trim();
            final uom = (m['InvntryUom'] ??
                    m['SalUnitMsr'] ??
                    m['BuyUnitMsr'] ??
                    m['uom'] ??
                    '')
                .toString()
                .trim();
            final stockRaw = m['AvailableStock'] ?? m['stock'] ?? m['OnHand'];
            num? stockNum;
            if (stockRaw is num) {
              stockNum = stockRaw;
            } else if (stockRaw != null) {
              stockNum = num.tryParse(stockRaw.toString());
            }
            final stockLabel = stockNum == null
                ? '--'
                : (stockNum % 1 == 0
                    ? stockNum.toInt().toString()
                    : stockNum.toStringAsFixed(2));

            final priceRaw = m['AvgPrice'] ?? m['price'] ?? m['sap_price'];
            num? priceNum;
            if (priceRaw is num) {
              priceNum = priceRaw;
            } else if (priceRaw != null) {
              priceNum = num.tryParse(priceRaw.toString());
            }
            final priceLabel = priceNum == null
                ? '--'
                : priceNum.toStringAsFixed(2);

            return {
              ...m,
              // SAP ItemCode is the identity (no MySQL spare id in this flow)
              'id': code,
              'item': name.isNotEmpty ? name : code,
              'item_code': code,
              'partNo': code,
              'frgn_name': frgn,
              'model': group,
              'uom': uom,
              'AvailableStock': stockNum ?? stockRaw,
              'stock_label': stockLabel,
              'AvgPrice': priceNum ?? priceRaw,
              'price': priceNum ?? priceRaw,
              'price_label': priceLabel,
            };
          }).toList();
          return Right({
            ...decoded,
            'data': mapped,
          });
        }
        if (decoded is List) {
          return Right({'success': true, 'data': decoded});
        }
        return Left(Failure(
          statusCode: response.statusCode,
          message: 'Unexpected spare list response',
        ));
      } else {
        String message = 'Failed to fetch spare list';
        try {
          final decoded = json.decode(response.body);
          if (decoded is Map && decoded['message'] != null) {
            message = decoded['message'].toString();
          }
        } catch (_) {}
        return Left(Failure(
          statusCode: response.statusCode,
          message: message,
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
      request.fields['new_spare_sno'] = jsonEncode(body['new_spare_sno'] ?? {});
      request.fields['remark'] = jsonEncode(body['remark'] ?? {});
      request.fields['reason'] = jsonEncode(body['reason'] ?? {});
      request.fields['quantity'] = jsonEncode(body['quantity'] ?? {});
      request.fields['spare_item'] = jsonEncode(body['spare_item'] ?? {});
      request.fields['item_code'] = jsonEncode(body['item_code'] ?? {});
      request.fields['part_no'] = jsonEncode(body['part_no'] ?? {});
      request.fields['sap_price'] = jsonEncode(body['sap_price'] ?? {});
      request.fields['sap_stock'] = jsonEncode(body['sap_stock'] ?? {});
      request.fields['sap_item_group'] = jsonEncode(body['sap_item_group'] ?? {});
      request.fields['sap_frgn_name'] = jsonEncode(body['sap_frgn_name'] ?? {});
      request.fields['sap_uom'] = jsonEncode(body['sap_uom'] ?? {});

      for (var entry in spareImages.entries) {
        final spareKey = entry.key.toString();
        List<File?> files = entry.value;

        if (files != null && files.isNotEmpty) {
          for (var file in files) {
            if (file != null) {
              final multipartFile = await http.MultipartFile.fromPath(
                'images[$spareKey][]',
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
      return _readActionResponse(response, fallback: 'Could not raise spare request');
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

      final url = Uri.parse(
        spareId == null
            ? '${URLConst.baseURL}${URLConst.spare_Request}'
            : '${URLConst.baseURL}${URLConst.spare_Request}/$spareId',
      );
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
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        // Always prefer data[] when present (even if success flag missing).
        if (jsonResponse['data'] is! List && jsonResponse['data'] is Map) {
          jsonResponse['data'] = (jsonResponse['data'] as Map).values.toList();
        }
        return Right(jsonResponse);
      } else {
        // Surface server error body for debugging empty mobile lists.
        String msg = 'Failed to fetch spare request list';
        try {
          final body = json.decode(response.body);
          if (body is Map && body['error'] != null) {
            msg = body['error'].toString();
          } else if (body is Map && body['message'] != null) {
            msg = body['message'].toString();
          }
        } catch (_) {}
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
      return _readActionResponse(response, fallback: 'Could not update spare');
    } catch (e) {
      return Left(Failure(
        statusCode: 500,
        message: 'Error occurred: $e',
      ));
    }
  }

  @override
  Future<Either<Failure, dynamic>> syncServiceToSap(
      BuildContext context, int serviceId) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse(URLConst.baseURL + URLConst.spareSyncSap);
      final response = await http.post(
        url,
        body: jsonEncode({'service_id': serviceId}),
        headers: headers,
      );
      if (response.statusCode == 401) {
        UnauthDilogbox();
        return Left(Failure(statusCode: 401, message: 'Unauthorized access'));
      }
      return _readActionResponse(response, fallback: 'Could not sync to SAP');
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
  }

  Either<Failure, dynamic> _readActionResponse(
    http.Response response, {
    required String fallback,
  }) {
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
          : fallback,
    ));
  }

  @override
  Future<Either<Failure, dynamic>> cancelSpareRequest(
      BuildContext context, Map<String, dynamic> body) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse(URLConst.baseURL + URLConst.cancelSpare);
      final response = await http.post(
        url,
        headers: headers,
        body: jsonEncode(body),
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
      return _readActionResponse(response, fallback: 'Failed to cancel spare request');
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
  }

  @override
  Future<Either<Failure, dynamic>> markSpareReceived(
      BuildContext context, Map<String, dynamic> body) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse(URLConst.baseURL + URLConst.spareReceived);
      final response = await http.post(
        url,
        headers: headers,
        body: jsonEncode(body),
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
      return _readActionResponse(response, fallback: 'Failed to mark spare as received');
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
  }

  @override
  Future<Either<Failure, dynamic>> markSpareUsed(
      BuildContext context, Map<String, dynamic> body) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse(URLConst.baseURL + URLConst.spareUsed);
      final response = await http.post(
        url,
        headers: headers,
        body: jsonEncode(body),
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
      return _readActionResponse(response, fallback: 'Failed to mark spare as used');
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
  }

  @override
  Future<Either<Failure, dynamic>> engineerStock(BuildContext context) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse(URLConst.baseURL + URLConst.engineerStock);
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
        message: 'Failed to load engineer stock',
      ));
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
  }

  @override
  Future<Either<Failure, dynamic>> consumeFromStock(
      BuildContext context, Map<String, dynamic> body) async {
    try {
      final headers = await ApiHelper.getHeaders();
      final url = Uri.parse(URLConst.baseURL + URLConst.spareFromStock);
      final response = await http.post(
        url,
        headers: headers,
        body: jsonEncode(body),
      );
      if (response.statusCode == 401) {
        UnauthDilogbox();
        return Left(Failure(statusCode: 401, message: 'Unauthorized access'));
      }
      if (response.statusCode == 200 ||
          response.statusCode == 403 ||
          response.statusCode == 422) {
        return Right(json.decode(response.body));
      }
      return Left(Failure(
        statusCode: response.statusCode,
        message: 'Failed to use holding stock',
      ));
    } catch (e) {
      return Left(Failure(statusCode: 500, message: 'Error occurred: $e'));
    }
  }

}
