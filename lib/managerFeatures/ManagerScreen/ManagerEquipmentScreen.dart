import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';
import '../ManagerController/managerService_controller.dart';
import 'ContractDetailScreen.dart';

/// Manager / NSM — Contracts with month / status filters (same idea as Service).
class ManagerEquipmentScreen extends StatefulWidget {
  const ManagerEquipmentScreen({super.key});

  @override
  State<ManagerEquipmentScreen> createState() =>
      _ManagerEquipmentScreenState();
}

class _ManagerEquipmentScreenState extends State<ManagerEquipmentScreen> {
  final ManagerServiceController controller =
      Get.put(ManagerServiceController());

  String _query = '';
  final _searchController = TextEditingController();

  /// null = all, 'active', 'expired'
  String? _statusFilter = 'active';

  /// Default: this month (by contract EndDate)
  DateTime? _dateFrom =
      DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime? _dateTo =
      DateTime(DateTime.now().year, DateTime.now().month + 1, 0);

  /// Optional ContractType filter
  String? _typeFilter;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  DateTime get _monthStart =>
      DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime get _monthEnd =>
      DateTime(DateTime.now().year, DateTime.now().month + 1, 0);

  bool _sameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return a == b;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool get _hasActiveFilters =>
      _statusFilter != 'active' ||
      _typeFilter != null ||
      !_sameDay(_dateFrom, _monthStart) ||
      !_sameDay(_dateTo, _monthEnd);

  String _fmtDate(DateTime? d) {
    if (d == null) return 'Any';
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  DateTime? _parseDate(dynamic raw) {
    if (raw == null) return null;
    final s = '$raw'.trim();
    if (s.isEmpty || s == 'null') return null;
    // Prefer YYYY-MM-DD prefix
    final iso = DateTime.tryParse(s);
    if (iso != null) return DateTime(iso.year, iso.month, iso.day);
    // DD-MM-YYYY / DD/MM/YYYY
    final parts = s.split(RegExp(r'[\/\-.]'));
    if (parts.length == 3) {
      final a = int.tryParse(parts[0]);
      final b = int.tryParse(parts[1]);
      final c = int.tryParse(parts[2]);
      if (a != null && b != null && c != null) {
        if (parts[0].length == 4) {
          return DateTime(a, b, c);
        }
        return DateTime(c, b, a);
      }
    }
    return null;
  }

  bool _inDateRange(Map c) {
    if (_dateFrom == null && _dateTo == null) return true;
    // Prefer EndDate (expiry / coverage end this month); fall back to StartDate
    final dt = _parseDate(c['EndDate']) ?? _parseDate(c['StartDate']);
    if (dt == null) return false;
    if (_dateFrom != null && dt.isBefore(_dateFrom!)) return false;
    if (_dateTo != null && dt.isAfter(_dateTo!)) return false;
    return true;
  }

  bool _matchesStatus(Map c) {
    if (_statusFilter == null) return true;
    final end = _parseDate(c['EndDate']);
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    // No EndDate → not active and not expired (incomplete contract).
    final expired = end != null &&
        (end.isBefore(day) || c['is_expired'] == true);
    final active = end != null &&
        !end.isBefore(day) &&
        (c['is_active'] == true ||
            c['status'] == 1 ||
            c['status'] == '1' ||
            '${c['status_label'] ?? c['ContractStatus'] ?? ''}'
                    .toLowerCase()
                    .trim() ==
                'active');
    if (_statusFilter == 'active') return active;
    if (_statusFilter == 'expired') return expired;
    return true;
  }

  bool _matchesType(Map c) {
    if (_typeFilter == null) return true;
    return '${c['ContractType'] ?? ''}'.trim().toLowerCase() ==
        _typeFilter!.toLowerCase();
  }

  Future<DateTime?> _pickDate({
    required DateTime? current,
    DateTime? min,
    DateTime? max,
  }) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? min ?? now,
      firstDate: min ?? DateTime(now.year - 10),
      lastDate: max ?? DateTime(now.year + 5),
      builder: (ctx, child) {
        return Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.hwSlate,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return null;
    return DateTime(picked.year, picked.month, picked.day);
  }

  void _openFilters() {
    String? status = _statusFilter;
    DateTime? dateFrom = _dateFrom;
    DateTime? dateTo = _dateTo;
    String? type = _typeFilter;

    final types = <String>{};
    for (final raw in controller.customerContracts) {
      if (raw is! Map) continue;
      final t = '${raw['ContractType'] ?? ''}'.trim();
      if (t.isNotEmpty && t != 'null') types.add(t);
    }
    final typeList = types.toList()..sort();

    showModalBottomSheet(
      useSafeArea: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final maxH = MediaQuery.of(ctx).size.height * 0.85;
        return StatefulBuilder(
          builder: (ctx, setModal) {
            Widget sectionTitle(String t) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    t,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.hwSlate900,
                    ),
                  ),
                );

            Widget chip(String label, bool selected, VoidCallback onTap) {
              return Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) => onTap(),
                  selectedColor: AppColors.primary.withOpacity(0.12),
                  labelStyle: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected ? AppColors.primary : AppColors.hwSlate,
                  ),
                  side: BorderSide(
                    color: selected
                        ? AppColors.primary.withOpacity(0.35)
                        : AppColors.hwSlate200,
                  ),
                  backgroundColor: Colors.white,
                ),
              );
            }

            Widget chipWrap(List<Widget> children) => Wrap(children: children);

            Widget dateField({
              required String label,
              required DateTime? value,
              required VoidCallback onTap,
              VoidCallback? onClear,
            }) {
              return Expanded(
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.hwSlate200),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                label,
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  color: AppColors.hwSlate400,
                                ),
                              ),
                              Text(
                                _fmtDate(value),
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: value != null
                                      ? AppColors.hwSlate
                                      : AppColors.hwSlate400,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (value != null && onClear != null)
                          GestureDetector(
                            onTap: onClear,
                            child: Icon(Icons.close,
                                size: 16, color: AppColors.hwSlate400),
                          )
                        else
                          Icon(Icons.calendar_today_outlined,
                              size: 16, color: AppColors.hwSlate400),
                      ],
                    ),
                  ),
                ),
              );
            }

            return SafeArea(
              child: SizedBox(
                height: maxH,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppColors.hwSlate200,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Filters',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Date uses contract End date',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: AppColors.hwSlate400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            sectionTitle('Quick date'),
                            chipWrap([
                              chip('This month',
                                  _sameDay(dateFrom, _monthStart) &&
                                      _sameDay(dateTo, _monthEnd), () {
                                setModal(() {
                                  dateFrom = _monthStart;
                                  dateTo = _monthEnd;
                                });
                              }),
                              chip('Last month', false, () {
                                final now = DateTime.now();
                                final start =
                                    DateTime(now.year, now.month - 1, 1);
                                final end =
                                    DateTime(now.year, now.month, 0);
                                setModal(() {
                                  dateFrom = start;
                                  dateTo = end;
                                });
                              }),
                              chip('Next month', false, () {
                                final now = DateTime.now();
                                final start =
                                    DateTime(now.year, now.month + 1, 1);
                                final end =
                                    DateTime(now.year, now.month + 2, 0);
                                setModal(() {
                                  dateFrom = start;
                                  dateTo = end;
                                });
                              }),
                              chip('All dates',
                                  dateFrom == null && dateTo == null, () {
                                setModal(() {
                                  dateFrom = null;
                                  dateTo = null;
                                });
                              }),
                            ]),
                            const SizedBox(height: 14),
                            sectionTitle('End date range'),
                            Row(
                              children: [
                                dateField(
                                  label: 'From',
                                  value: dateFrom,
                                  onTap: () async {
                                    final picked = await _pickDate(
                                      current: dateFrom,
                                      max: dateTo,
                                    );
                                    if (picked == null) return;
                                    setModal(() {
                                      dateFrom = picked;
                                      if (dateTo != null &&
                                          dateTo!.isBefore(picked)) {
                                        dateTo = picked;
                                      }
                                    });
                                  },
                                  onClear: () =>
                                      setModal(() => dateFrom = null),
                                ),
                                const SizedBox(width: 10),
                                dateField(
                                  label: 'To',
                                  value: dateTo,
                                  onTap: () async {
                                    final picked = await _pickDate(
                                      current: dateTo,
                                      min: dateFrom,
                                    );
                                    if (picked == null) return;
                                    setModal(() {
                                      dateTo = picked;
                                      if (dateFrom != null &&
                                          dateFrom!.isAfter(picked)) {
                                        dateFrom = picked;
                                      }
                                    });
                                  },
                                  onClear: () =>
                                      setModal(() => dateTo = null),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            sectionTitle('Status'),
                            chipWrap([
                              chip('Active', status == 'active', () {
                                setModal(() => status = 'active');
                              }),
                              chip('Expired', status == 'expired', () {
                                setModal(() => status = 'expired');
                              }),
                              chip('All', status == null, () {
                                setModal(() => status = null);
                              }),
                            ]),
                            if (typeList.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              sectionTitle('Contract type'),
                              chipWrap([
                                chip('All types', type == null, () {
                                  setModal(() => type = null);
                                }),
                                ...typeList.map(
                                  (t) => chip(t, type == t, () {
                                    setModal(() => type = t);
                                  }),
                                ),
                              ]),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _statusFilter = 'active';
                                  _dateFrom = _monthStart;
                                  _dateTo = _monthEnd;
                                  _typeFilter = null;
                                });
                                Navigator.pop(ctx);
                              },
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(44),
                              ),
                              child: const Text('Reset'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  _statusFilter = status;
                                  _dateFrom = dateFrom;
                                  _dateTo = dateTo;
                                  _typeFilter = type;
                                });
                                Navigator.pop(ctx);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(44),
                              ),
                              child: const Text('Apply'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.hwBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 42,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.hwSlate200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search,
                              size: 18, color: AppColors.hwSlate400),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (v) =>
                                  setState(() => _query = v.trim()),
                              style: GoogleFonts.inter(
                                  fontSize: 13, color: AppColors.hwSlate900),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                isCollapsed: true,
                                hintText: 'Search contracts',
                                hintStyle: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: AppColors.hwSlate400),
                              ),
                            ),
                          ),
                          if (_query.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              child: Icon(Icons.close,
                                  size: 16, color: AppColors.hwSlate400),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: _hasActiveFilters
                        ? AppColors.pillRedBg
                        : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      onTap: _openFilters,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _hasActiveFilters
                                ? AppColors.primary.withOpacity(0.35)
                                : AppColors.hwSlate200,
                          ),
                        ),
                        child: Icon(
                          Icons.tune_rounded,
                          size: 20,
                          color: _hasActiveFilters
                              ? AppColors.primary
                              : AppColors.hwSlate,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_dateFrom != null || _dateTo != null || _statusFilter != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      [
                        if (_statusFilter != null)
                          _statusFilter == 'active'
                              ? 'Active'
                              : _statusFilter == 'expired'
                                  ? 'Expired'
                                  : 'All status',
                        if (_dateFrom != null || _dateTo != null)
                          '${_fmtDate(_dateFrom)} → ${_fmtDate(_dateTo)}',
                        if (_typeFilter != null) _typeFilter!,
                      ].join(' · '),
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.hwSlate400,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Expanded(child: _contractsList()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contractsList() {
    return Obx(() {
      final loading = controller.isLoadingEquipments.value;
      final all = controller.customerContracts;
      if (loading) {
        return const Center(child: CircularProgressIndicator());
      }

      final items = all.where((c) {
        if (c is! Map) return false;
        final hasContract = c['ContractID'] != null ||
            c['sap_contract_no'] != null ||
            c['id'] != null;
        if (!hasContract) return false;
        if (!_matchesStatus(c)) return false;
        if (!_inDateRange(c)) return false;
        if (!_matchesType(c)) return false;
        if (_query.isEmpty) return true;
        final eq = c['equipment'] is Map
            ? Map<String, dynamic>.from(c['equipment'] as Map)
            : <String, dynamic>{};
        final hay = '${c['ContractID'] ?? ''} '
                '${c['sap_contract_no'] ?? ''} '
                '${c['ContractType'] ?? ''} '
                '${c['ContractCustomerName'] ?? ''} '
                '${c['customerName'] ?? ''} '
                '${c['bp_code'] ?? ''} '
                '${eq['equipment'] ?? ''} '
                '${eq['serial_no'] ?? ''} '
                '${c['StartDate'] ?? ''} '
                '${c['EndDate'] ?? ''}'
            .toLowerCase();
        return hay.contains(_query.toLowerCase());
      }).toList();

      if (items.isEmpty) {
        return Center(
          child: Text(
            'No contracts match filters',
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.hwSlate),
          ),
        );
      }

      return ListView.builder(
        padding: const EdgeInsets.only(bottom: 12),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final c = Map<String, dynamic>.from(items[index] as Map);
          return _ContractCard(data: c);
        },
      );
    });
  }
}

class _ContractCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ContractCard({required this.data});

  String _v(dynamic x) {
    final s = '${x ?? ''}'.trim();
    if (s.isEmpty || s == 'null' || s.toUpperCase() == 'NA') return '—';
    return s;
  }

  DateTime? _parseEnd(dynamic raw) {
    if (raw == null) return null;
    final s = '$raw'.trim();
    if (s.isEmpty || s == 'null' || s.toUpperCase() == 'NA') return null;
    final iso = DateTime.tryParse(s);
    if (iso != null) return DateTime(iso.year, iso.month, iso.day);
    final parts = s.split(RegExp(r'[\/\-.]'));
    if (parts.length == 3) {
      final a = int.tryParse(parts[0]);
      final b = int.tryParse(parts[1]);
      final c = int.tryParse(parts[2]);
      if (a != null && b != null && c != null) {
        if (parts[0].length == 4) return DateTime(a, b, c);
        return DateTime(c, b, a);
      }
    }
    return null;
  }

  String get _sapNo {
    final sap = _v(data['sap_contract_no']);
    if (sap != '—') return sap;
    return _v(data['ContractID']);
  }

  @override
  Widget build(BuildContext context) {
    final end = _parseEnd(data['EndDate']);
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    final expired = end != null &&
        (end.isBefore(day) || data['is_expired'] == true);
    final active = end != null &&
        !end.isBefore(day) &&
        (data['is_active'] == true ||
            data['status'] == 1 ||
            data['status'] == '1' ||
            '${data['status_label'] ?? data['ContractStatus'] ?? ''}'
                    .toLowerCase()
                    .trim() ==
                'active');
    final warrantyOn = data['warranty_status'] == 1 ||
        data['warranty_status'] == '1';

    final badge = warrantyOn
        ? ('Under Warranty', AppColors.pillGreenBg, AppColors.pillGreenFg)
        : active
            ? ('Active', AppColors.pillBlueBg, AppColors.pillBlueFg)
            : expired
                ? ('Expired', AppColors.pillAmberBg, AppColors.pillAmberFg)
                : ('Unknown', AppColors.hwSlate100, AppColors.hwSlate);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Get.to(() => ContractDetailScreen(contract: data)),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border(
              left: BorderSide(
                color: active || warrantyOn
                    ? AppColors.pillBlueFg
                    : AppColors.hwSlate400,
                width: 2,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _sapNo,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.hwSlate900,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: badge.$2,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badge.$1,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: badge.$3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right,
                      size: 20, color: AppColors.hwSlate400),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _v(data['customerName'] ?? data['ContractCustomerName']),
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.hwSlate,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              _row('Type', _v(data['ContractType'])),
              _row('Start', _v(data['StartDate'])),
              _row('End', _v(data['EndDate'])),
              _row('BP Code', _v(data['bp_code'])),
              _row('PMS / year', _v(data['no_of_pms'])),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Text(
                label,
                style: GoogleFonts.inter(
                    fontSize: 12, color: AppColors.hwSlate),
              ),
            ),
            Expanded(
              flex: 6,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.hwSlate900,
                ),
              ),
            ),
          ],
        ),
      );
}
