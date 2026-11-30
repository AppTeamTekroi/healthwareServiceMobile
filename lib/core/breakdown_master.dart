import 'dart:convert';

import 'package:http/http.dart' as http;

import 'API/URLConst.dart';
import 'headerfiles.dart';

/// Active breakdown / fault names from the scoped master.
/// Pass [equipmentId] so the API resolves equipment → model → type → global.
/// Falls back to [fallback] when the API is unreachable.
Future<List<String>> fetchBreakdownNames({
  int? equipmentId,
  String category = 'fault',
  List<String> fallback = const [
    'Main',
    'Ultrasound',
    'X-ray',
    'UIMS',
    'Table',
    'Accessory',
    'Others',
  ],
}) async {
  try {
    final headers = await ApiHelper.getHeaders();
    final params = <String, String>{'category': category};
    if (equipmentId != null && equipmentId > 0) {
      params['equipment_id'] = '$equipmentId';
    }
    final uri = Uri.parse('${URLConst.baseURL}${URLConst.breakdowns}')
        .replace(queryParameters: params);
    final response = await http.get(uri, headers: headers);
    if (response.statusCode != 200) return fallback;
    final body = jsonDecode(response.body);
    final data = body is Map ? body['data'] : null;
    if (data is! List || data.isEmpty) return fallback;
    final names = data
        .map((e) => e is Map ? '${e['name'] ?? ''}'.trim() : '')
        .where((n) => n.isNotEmpty)
        .toList();
    return names.isEmpty ? fallback : names;
  } catch (_) {
    return fallback;
  }
}
