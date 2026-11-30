/// Resolves the logged-in engineer's ack/reject status for a service ticket.
///
/// Prefers `my_engineer_status` from the list API, then the matching entry in
/// `engineers[]` (`status` / `service_status`). Returns 0 when unknown/pending.
int myEngineerStatusOf(Map<String, dynamic> product, int? userId) {
  final direct = _asInt(product['my_engineer_status']);
  if (direct != null) return direct;

  if (userId == null) return 0;
  final engineers = (product['engineers'] as List?) ?? const [];
  final matched = engineers.cast<dynamic>().firstWhere(
        (e) => e is Map && _asInt(e['id']) == userId,
        orElse: () => null,
      );
  if (matched is Map) {
    return _asInt(matched['status']) ??
        _asInt(matched['service_status']) ??
        _asInt(matched['my_engineer_status']) ??
        0;
  }
  return 0;
}

/// True when this engineer records the visit (enroute, onsite, start, end).
///
/// `primary_engineer_id` on the service wins. Until a primary is stored, any
/// assigned engineer may record the visit.
bool isPrimaryEngineer(Map<String, dynamic> product, int? userId) {
  if (userId == null || userId < 1) return false;
  final stored = _asInt(product['primary_engineer_id']) ?? 0;

  var assigned = false;
  var anyPrimary = stored > 0;
  var mine = stored > 0 && stored == userId;
  final engineers = product['engineers'];
  if (engineers is List) {
    for (final raw in engineers) {
      if (raw is! Map) continue;
      final id = _asInt(raw['id'] ?? raw['engineer_id']);
      if (id == userId) assigned = true;
      if ((_asInt(raw['is_primary']) ?? 0) == 1) {
        anyPrimary = true;
        if (id == userId) mine = true;
      }
    }
  }
  if (stored > 0) return stored == userId;
  if (!assigned) return false;
  return mine || !anyPrimary;
}

/// Coerce JSON/MySQL values (`1`, `1.0`, `"1"`, `true`) to int.
/// TINYINT(1) often arrives as bool; `int.tryParse('true')` would wrongly
/// become 0 (Pending) and show Approve on already-approved spares.
int jsonInt(dynamic v, [int fallback = 0]) => _asInt(v) ?? fallback;

int? _asInt(dynamic v) {
  if (v == null) return null;
  if (v is bool) return v ? 1 : 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  final s = '$v'.trim();
  if (s.isEmpty || s == 'null') return null;
  if (s == 'true') return 1;
  if (s == 'false') return 0;
  return int.tryParse(s) ?? num.tryParse(s)?.toInt();
}
