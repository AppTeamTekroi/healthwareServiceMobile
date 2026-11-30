
import 'package:flutter/material.dart';

import 'color/appColor.dart';

String getServiceText(int status) {
  switch (status) {
    case 1:
      return "Breakdown";
    case 2:
      return "PMS";
    case 3://Reject
      return "Enquiry";
    case 4:
      return "Installation";
    case 5:
      return "Demo";
    default:
      return "--";
  }
}

/// Ticket label. When every assigned engineer has rejected, show Rejected
/// even if the stored call status is still Assigned.
int displayServiceStatus(Map data) {
  final raw = data['service_status'];
  final st = raw is int ? raw : int.tryParse('$raw') ?? 0;
  if (st > 3) return st;

  final engineers = data['engineers'];
  if (engineers is! List || engineers.isEmpty) return st;

  var rejected = false;
  var active = false;
  for (final e in engineers) {
    if (e is! Map) continue;
    final s = e['status'] ?? e['engineer_status'];
    final si = s is int ? s : int.tryParse('${s ?? ''}');
    if (si == 3) rejected = true;
    if (si == 0 || si == 2) active = true;
  }
  if (rejected && !active) return 3;
  return st;
}

String getStatusText(int status , String? text) {
  switch (status) {
    case 0:
      return "Pending";
    case 1:
      return text ?? "Pending";
    case 2:
      return "Approved";
    case 3://Reject
      return "Rejected";
    case 4:
      return "En route";
      case 5:
      return "On Site";
    case 6:
      return "Part Await";
    case 7:
      return "Part Approval";
    case 8:
      return "Part Reject";
    case 9:
      return "Closed";
    case 10:
      return "Waiting to close";
    case 11:
      return "Hold";
    case 12:
      return "Cancelled";
    default:
      return "issue";
  }
}

Color getStatusColor(int status) {
  switch (status) {
    case 0:
      return Color(0xFFCC934C); // Pending
    case 1:
      return Color(0xFFCC934C); // Assigned
    case 2:
      return Color(0xFF17B54C); // Approved
    case 3:
      return Color(0xFFCC934C); // Reject
    case 4:
      return Color(0xFFCC934C); // Enroute
    case 5:
      return Color(0xFF17B54C); // In Progress
    case 6:
      return Color(0xFFFA5C52); // Part Request/Await
    case 7:
      return Color(0xFF17B54C); // Part Approval
    case 8:
      return Color(0xFFFA5C52); // Part Reject
    case 9:
      return AppColors.primary;
    case 10:
      return AppColors.primary;// Closed
    case 11:
      return Color(0xFF17B54C); // In Hold
    case 12:
      return Color(0xFFFA5C52); // Cancelled
    default:
      return Colors.grey;
  }
}

String getSpareStatusText(int status) {
  switch (status) {
    case 0:
      return 'Pending';
    case 1:
      return 'Approved';
    case 2:
      return 'Rejected';
    case 3:
      return 'RMA Generated';
    case 4:
      return 'RMA Closed';
    case 5:
      return 'Cancelled';
    default:
      return '--';
  }
}

/// Logistics lifecycle for an approved spare (dispatch → reached → return).
String getSpareFulfillmentText(int status) {
  switch (status) {
    case 0:
      return 'Awaiting dispatch';
    case 1:
      return 'Dispatched';
    case 2:
      return 'Reached';
    case 3:
      return 'Unused return pending';
      // return 'Old part return pending';
    case 4:
      return 'Returned / Closed';
    default:
      return '--';
  }
}

/// Received timestamp from spare_request. Prefers received_on, then received_at.
String spareReceivedOn(Map product) {
  final raw = product['received_on'] ?? product['received_at'];
  final s = '${raw ?? ''}'.trim();
  if (s.isEmpty || s.toLowerCase() == 'null') return '';
  return s;
}

String spareReceivedBy(Map product) {
  final s = '${product['received_by'] ?? ''}'.trim();
  if (s.isEmpty || s.toLowerCase() == 'null' || s == '0') return '';
  return s;
}

String formatSpareMoney(dynamic value) {
  if (value == null) return '--';
  if (value is String) {
    final s = value.trim();
    if (s.isEmpty || s == '--' || s.toLowerCase() == 'null') return '--';
    final n = num.tryParse(s);
    if (n == null) return s;
    return n % 1 == 0 ? n.toInt().toString() : n.toStringAsFixed(2);
  }
  if (value is num) {
    return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(2);
  }
  return '$value';
}

String spareToPayLabel(Map product) {
  final pay = formatSpareMoney(product['to_pay'] ?? 0);
  if (spareIsChargeable(product)) {
    return '$pay (Quotation)';
  }
  return pay;
}

/// Prefer sap_doc_type saved when the service (or spare) was raised.
String spareEffectiveDocType(Map? product) {
  if (product == null) return spareSapDocType(null);
  for (final key in ['sap_doc_type', 'service_sap_doc_type']) {
    final t = '${product[key] ?? ''}'.toLowerCase().trim();
    if (t == 'quotation' || t == 'order') return t;
  }
  return spareSapDocType(product);
}

String spareRequestTypeLabel(Map? product) {
  return spareEffectiveDocType(product) == 'quotation' ? 'Quotation' : 'Order';
}

bool spareIsChargeable(Map product) {
  return spareEffectiveDocType(product) == 'quotation';
}

num spareTotalToPay(Iterable list) {
  num sum = 0;
  for (final item in list) {
    if (item is! Map) continue;
    final status = item['status'];
    final s = status is num ? status.toInt() : int.tryParse('$status') ?? 0;
    if (s == 2 || s == 5) continue;
    final v = item['to_pay'];
    if (v is num) {
      sum += v;
    } else if (v is String) {
      sum += num.tryParse(v) ?? 0;
    }
  }
  return sum;
}

String spareTotalToPayLabel(Iterable list) {
  final items = list.whereType<Map>();
  final pay = formatSpareMoney(spareTotalToPay(items));
  return pay;
}

/// Active warranty → order
/// Else ALMC → quotation
/// Else active contract → order
/// Else expired / none → quotation
String spareSapDocType(Map? data) {
  if (data == null) return 'quotation';
  final w = data['warranty_status'];
  final underWarranty = w == 1 || w == '1' || w == true;
  if (underWarranty) return 'order';

  String type = '${data['type_of_contract'] ?? ''}'.trim();
  if (type.isEmpty && data['contract'] is Map) {
    type = '${(data['contract'] as Map)['ContractType'] ?? ''}'.trim();
  }
  if (type.toUpperCase().contains('ALMC')) return 'quotation';

  final c = data['contract_status'];
  final underContract = c == 1 || c == '1' || c == true;
  if (underContract) return 'order';
  return 'quotation';
}

String sparePlaceButtonLabel(Map? data) {
  return spareEffectiveDocType(data) == 'quotation'
      ? 'Place Quotation'
      : 'Place Order';
}

String sparePlaceHint(Map? data) {
  if (data == null) return '';
  final stored = spareEffectiveDocType(data);
  final raw = '${data['sap_doc_type'] ?? data['service_sap_doc_type'] ?? ''}'
      .toLowerCase()
      .trim();
  if (raw == 'quotation' || raw == 'order') {
    return stored == 'quotation'
        ? 'Saved on this service as a Sales Quotation'
        : 'Saved on this service as a Sales Order';
  }
  final w = data['warranty_status'];
  final underWarranty = w == 1 || w == '1' || w == true;
  if (underWarranty) return 'Under warranty — this request is a Sales Order';

  String type = '${data['type_of_contract'] ?? ''}'.trim();
  if (type.isEmpty && data['contract'] is Map) {
    type = '${(data['contract'] as Map)['ContractType'] ?? ''}'.trim();
  }
  if (type.toUpperCase().contains('ALMC')) {
    return 'ALMC — this request is a Sales Quotation';
  }

  final c = data['contract_status'];
  final underContract = c == 1 || c == '1' || c == true;
  if (underContract) {
    return type.isNotEmpty
        ? '$type active — this request is a Sales Order'
        : 'Active contract — this request is a Sales Order';
  }
  return 'Warranty/contract expired — this request is a Sales Quotation';
}
