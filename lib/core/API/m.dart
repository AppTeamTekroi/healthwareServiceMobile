// import '../headerfiles.dart';
//
// Future<List<String>> fetchBreakdownNames({
//   int? equipmentId,
//   String category = 'fault',
//   List<String> fallback = const [
//     'Main',
//     'Ultrasound',
//     'X-ray',
//     'UIMS',
//     'Table',
//     'fh',
//     'Accessory',
//     'Others',
//   ],
// }) async {
//   try {
//     final headers = await ApiHelper.getHeaders();
//     final params = <String, String>{'category': category};
//     if (equipmentId != null && equipmentId > 0) {
//       params['equipment_id'] = '$equipmentId';
//     }
//   }
// }
//
