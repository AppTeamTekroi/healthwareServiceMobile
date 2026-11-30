import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';
import '../ManagerController/managerService_controller.dart';
import '../ManagerWidget/PmConvertSheet.dart';

const _kBg = Color(0xFFF6F7F9);
const _kOnSurface = Color(0xFF111827);
const _kSubtle = Color(0xFF6B7280);
const _kCardBorder = Color(0xFFE5E7EB);
const _kIndigo = Color(0xFF6366F1);
const _kGreen = Color(0xFF10B981);

class PmsListScreen extends StatefulWidget {
  /// Optional SAP contract no — opens in “check contract vs PMS” mode.
  final String? initialContractId;

  const PmsListScreen({super.key, this.initialContractId});

  @override
  State<PmsListScreen> createState() => _PmsListScreenState();
}

class _PmsListScreenState extends State<PmsListScreen> {
  final ManagerServiceController controller =
      Get.put(ManagerServiceController());

  String _query = '';
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _contractController = TextEditingController();

  /// assign = pending this month · contract = check SAP contract vs PMS
  String _mode = 'assign';

  /// all | remaining | completed | assign
  String _statusBucket = 'all';

  /// this_month | next_30 | all_open
  String _period = 'this_month';

  int _daysUntilMonthEnd() {
    final now = DateTime.now();
    final last = DateTime(now.year, now.month + 1, 0);
    final days =
        last.difference(DateTime(now.year, now.month, now.day)).inDays;
    return days < 1 ? 1 : days;
  }

  int get _withinDays {
    switch (_period) {
      case 'next_30':
        return 30;
      case 'all_open':
        return 365;
      case 'this_month':
      default:
        return _daysUntilMonthEnd();
    }
  }

  bool get _contractMode =>
      _mode == 'contract' && _contractController.text.trim().isNotEmpty;

  bool _isThisMonth(Map<String, dynamic> pm) {
    final raw =
        '${pm['next_service_date'] ?? pm['due_date'] ?? pm['planned_date'] ?? ''}';
    final d = DateTime.tryParse(raw);
    if (d == null) return false;
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month;
  }

  bool _pendingToAssign(Map<String, dynamic> pm) {
    if (pmStatusOf(pm) == 'completed') return false;
    final st = '${pm['status'] ?? ''}'.toLowerCase();
    if (st == 'raised' || st == 'skipped' || st == 'cancelled') return false;
    if (pm['selectable'] == false) return false;
    final sid = pm['pms_service_id'] ?? pm['service_request_id'];
    if (sid == null || sid == '' || sid == 0 || sid == '0') return true;
    return false;
  }

  static String pmStatusOf(Map<String, dynamic> pm) {
    final raw = '${pm['status'] ?? ''}'.toLowerCase();
    if (raw == 'completed' ||
        pm['pms_completed'] == 1 ||
        pm['pms_completed'] == true) {
      return 'completed';
    }
    final next = DateTime.tryParse(
        '${pm['next_service_date'] ?? pm['planned_date'] ?? ''}');
    if (next == null) return 'upcoming';
    final today = DateTime.now();
    final delta = DateTime(next.year, next.month, next.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    if (delta < 0) return 'overdue';
    if (delta == 0) return 'today';
    return 'upcoming';
  }

  static String scheduleLabel(String dateStr) {
    final d = DateTime.tryParse(dateStr);
    if (d == null) return dateStr.isEmpty ? '—' : dateStr;
    final today = DateTime.now();
    final delta = DateTime(d.year, d.month, d.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    if (delta == 0) return 'Today';
    if (delta == 1) return 'Tomorrow';
    if (delta == -1) return 'Yesterday';
    if (delta > 0) return 'In $delta days';
    return '${-delta} days overdue';
  }

  @override
  void initState() {
    super.initState();
    final initial = (widget.initialContractId ?? '').trim();
    if (initial.isNotEmpty) {
      _mode = 'contract';
      _contractController.text = initial;
      _statusBucket = 'all';
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _contractController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_mode == 'contract') {
      final cid = _contractController.text.trim();
      if (cid.isEmpty) {
        controller.pmsUpcomingList.clear();
        controller.pmsProgress.clear();
        controller.pmsContractDetails.clear();
        setState(() {});
        return;
      }
      await controller.fetchContractPmsVisits(
        context,
        contractId: cid,
        status: _statusBucket == 'assign' ? 'assign' : _statusBucket,
      );
    } else {
      await controller.fetchUpcomingPms(context, withinDays: _withinDays);
    }
  }

  Future<void> _refresh() => _load();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _kOnSurface,
        elevation: 0.5,
        title: Text(
          _mode == 'contract' ? 'Contract vs PMS' : 'PMS this month',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _kOnSurface,
          ),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Filters',
            onPressed: _openFilters,
            icon: Icon(
              Icons.tune,
              color: (_hasActiveFilters || _mode == 'contract')
                  ? AppColors.primary
                  : _kSubtle,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refresh,
        child: Column(
          children: [
            _modeChips(),
            if (_mode == 'contract') _contractSearchBar(),
            if (_mode == 'assign') _searchBar('Search pending PMS'),
            if (_mode == 'contract') _progressKpis(),
            _statusChips(),
            Expanded(child: _list()),
          ],
        ),
      ),
    );
  }

  bool get _hasActiveFilters =>
      _period != 'this_month' ||
      _statusBucket != (_mode == 'assign' ? 'assign' : 'all') ||
      _query.isNotEmpty;

  Widget _modeChips() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          _chip('To assign', _mode == 'assign', () {
            setState(() {
              _mode = 'assign';
              _statusBucket = 'assign';
            });
            _load();
          }),
          const SizedBox(width: 8),
          _chip('By contract', _mode == 'contract', () {
            setState(() {
              _mode = 'contract';
              _statusBucket = 'all';
            });
            _load();
          }),
        ],
      ),
    );
  }

  Widget _chip(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? AppColors.primary : _kCardBorder,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : _kOnSurface,
          ),
        ),
      ),
    );
  }

  Widget _statusChips() {
    final options = _mode == 'contract'
        ? const [
            ('all', 'All'),
            ('remaining', 'Remaining'),
            ('completed', 'Done'),
            ('assign', 'To assign'),
          ]
        : const [
            ('assign', 'Pending'),
            ('all', 'All open'),
          ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          for (final o in options) ...[
            _chip(o.$2, _statusBucket == o.$1, () {
              setState(() => _statusBucket = o.$1);
              if (_mode == 'contract') {
                _load();
              } else {
                setState(() {});
              }
            }),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _searchBar(String hint) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _kCardBorder),
        ),
        child: Row(
          children: [
            Icon(Icons.search, size: 18, color: _kSubtle),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v.trim()),
                style: GoogleFonts.inter(fontSize: 13, color: _kOnSurface),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isCollapsed: true,
                  hintText: hint,
                  hintStyle: GoogleFonts.inter(fontSize: 13, color: _kSubtle),
                ),
              ),
            ),
            if (_query.isNotEmpty)
              GestureDetector(
                onTap: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
                child: Icon(Icons.close, size: 16, color: _kSubtle),
              ),
          ],
        ),
      ),
    );
  }

  Widget _contractSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _kCardBorder),
              ),
              child: Row(
                children: [
                  Icon(Icons.description_outlined, size: 18, color: _kSubtle),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _contractController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _load(),
                      style:
                          GoogleFonts.inter(fontSize: 13, color: _kOnSurface),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isCollapsed: true,
                        hintText: 'SAP contract no',
                        hintStyle:
                            GoogleFonts.inter(fontSize: 13, color: _kSubtle),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 40,
            child: ElevatedButton(
              onPressed: _load,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Check',
                style: GoogleFonts.inter(
                    fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressKpis() {
    return Obx(() {
      final p = controller.pmsProgress;
      if (p.isEmpty && !_contractMode) return const SizedBox.shrink();
      final planned = p['planned'] ?? 0;
      final done = p['completed'] ?? 0;
      final rem = p['remaining'] ?? 0;
      final det = controller.pmsContractDetails;
      final title = det['sap_contract_no'] ?? _contractController.text.trim();
      final cust = det['customer_name'];
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if ('$title'.isNotEmpty)
              Text(
                cust != null && '$cust'.isNotEmpty
                    ? '$title · $cust'
                    : '$title',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _kSubtle,
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _kpi('Planned', '$planned', _kIndigo)),
                const SizedBox(width: 8),
                Expanded(child: _kpi('Done', '$done', _kGreen)),
                const SizedBox(width: 8),
                Expanded(
                    child: _kpi('Remaining', '$rem', AppColors.primary)),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _kpi(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: GoogleFonts.inter(fontSize: 11, color: _kSubtle)),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilters() async {
    String period = _period;
    await showModalBottomSheet<void>(
      useSafeArea: true,
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            Widget opt(String id, String label) {
              final on = period == id;
              return ListTile(
                dense: true,
                title: Text(label,
                    style: GoogleFonts.inter(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                trailing: on
                    ? Icon(Icons.check_circle, color: AppColors.primary)
                    : Icon(Icons.circle_outlined, color: _kSubtle),
                onTap: () => setModal(() => period = id),
              );
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'Period (To assign mode)',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    opt('this_month', 'This month'),
                    opt('next_30', 'Next 30 days'),
                    opt('all_open', 'All open (1 year)'),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          setState(() => _period = period);
                          if (_mode == 'assign') _load();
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
            );
          },
        );
      },
    );
  }

  Widget _list() {
    return Obx(() {
      final loading = controller.isLoadingPms.value;
      final list = controller.pmsUpcomingList;
      final q = _query.toLowerCase();

      if (_mode == 'contract' && _contractController.text.trim().isEmpty) {
        return Center(
          child: Text(
            'Enter a SAP contract no and tap Check',
            style: GoogleFonts.inter(fontSize: 13, color: _kSubtle),
          ),
        );
      }

      final visible = list.where((p) {
        if (p is! Map) return false;
        final m = Map<String, dynamic>.from(p);
        if (_mode == 'assign') {
          if (_period == 'this_month' && !_isThisMonth(m)) return false;
          if (_statusBucket == 'assign' && !_pendingToAssign(m)) return false;
        }
        if (q.isEmpty) return true;
        final hay = ('${p['equipment_name'] ?? ''} '
                '${p['customer_name'] ?? ''} '
                '${p['hospital'] ?? ''} '
                '${p['serial_no'] ?? ''} '
                '${p['sap_contract_no'] ?? ''} '
                '${p['visit_label'] ?? ''} '
                '${p['frequency_type'] ?? ''}')
            .toLowerCase();
        return hay.contains(q);
      }).toList()
        ..sort((a, b) {
          int rank(Map x) {
            switch (pmStatusOf(Map<String, dynamic>.from(x))) {
              case 'overdue':
                return 0;
              case 'today':
                return 1;
              case 'upcoming':
                return 2;
              case 'completed':
                return 3;
              default:
                return 4;
            }
          }

          final ra = rank(a as Map);
          final rb = rank(b as Map);
          if (ra != rb) return ra - rb;
          final da = DateTime.tryParse(
                  '${(a)['next_service_date'] ?? (a)['planned_date'] ?? ''}') ??
              DateTime(9999);
          final db = DateTime.tryParse(
                  '${(b)['next_service_date'] ?? (b)['planned_date'] ?? ''}') ??
              DateTime(9999);
          return da.compareTo(db);
        });

      if (loading && visible.isEmpty) {
        return const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      }
      if (visible.isEmpty) {
        return Center(
          child: Text(
            _mode == 'contract'
                ? 'No PMS visits for this contract / filter'
                : 'No PMS pending to assign.',
            style: GoogleFonts.inter(fontSize: 13, color: _kSubtle),
          ),
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: visible.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) =>
            _pmCard(Map<String, dynamic>.from(visible[i] as Map)),
      );
    });
  }

  Widget _pmCard(Map<String, dynamic> pm) {
    final equipment = '${pm['equipment_name'] ?? pm['equipment'] ?? '—'}';
    final customer =
        '${pm['customer_name'] ?? pm['hospital'] ?? pm['customer_id'] ?? '—'}';
    final dateRaw =
        '${pm['next_service_date'] ?? pm['planned_date'] ?? pm['due_date'] ?? ''}';
    final date = scheduleLabel(dateRaw);
    final freq = '${pm['frequency_type'] ?? '—'}'.toUpperCase();
    final visit = '${pm['visit_label'] ?? (pm['visit_no'] != null ? 'PM${pm['visit_no']}' : '')}';
    final sap = '${pm['sap_contract_no'] ?? ''}';
    final status = pmStatusOf(pm);
    final canAssign = _pendingToAssign(pm) && status != 'completed';

    final isOverdue = status == 'overdue';
    final isToday = status == 'today';
    final isCompleted = status == 'completed';
    final iconColor = isOverdue
        ? AppColors.primary
        : isCompleted
            ? _kGreen
            : isToday
                ? const Color(0xFFF59E0B)
                : _kIndigo;
    final icon = isCompleted
        ? Icons.verified_outlined
        : isOverdue
            ? Icons.error_outline
            : isToday
                ? Icons.event
                : Icons.build;
    final badge = isOverdue
        ? 'OVERDUE'
        : isCompleted
            ? 'COMPLETED'
            : isToday
                ? 'TODAY'
                : 'UPCOMING';
    final badgeColor = isOverdue
        ? AppColors.primary
        : isCompleted
            ? _kGreen
            : isToday
                ? const Color(0xFFF59E0B)
                : _kIndigo;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visit.isNotEmpty ? '$visit · $equipment' : equipment,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _kOnSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      customer,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          GoogleFonts.inter(fontSize: 12, color: _kSubtle),
                    ),
                    if (sap.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Contract $sap',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _kIndigo,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.schedule, size: 14, color: _kSubtle),
              const SizedBox(width: 4),
              Expanded(
                child: Text(date,
                    style:
                        GoogleFonts.inter(fontSize: 12, color: _kSubtle)),
              ),
              Icon(Icons.repeat, size: 14, color: _kSubtle),
              const SizedBox(width: 4),
              Text(freq,
                  style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: _kSubtle)),
            ],
          ),
          if (canAssign) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 38,
              child: ElevatedButton(
                onPressed: () => _openPmAsService(pm),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Assign',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openPmAsService(Map<String, dynamic> pm) async {
    final pending = _pendingVisitsFor(pm);
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PmConvertSheet(pm: pm, visits: pending),
    );
    if (ok == true && mounted) {
      await _refresh();
    }
  }

  List<Map<String, dynamic>> _pendingVisitsFor(Map<String, dynamic> pm) {
    String eqOf(Map m) =>
        '${m['equipment_id'] ?? m['equipmentId'] ?? m['equipment_pk'] ?? ''}';
    String sapOf(Map m) =>
        '${m['sap_contract_no'] ?? m['contract_id'] ?? ''}';

    final eq = eqOf(pm);
    final sap = sapOf(pm);
    final list = <Map<String, dynamic>>[];
    final seen = <int>{};
    for (final raw in controller.pmsUpcomingList) {
      if (raw is! Map) continue;
      final m = Map<String, dynamic>.from(raw);
      if (!_pendingToAssign(m)) continue;
      final sameEq = eq.isNotEmpty && eq != 'null' && eqOf(m) == eq;
      final sameSap = sap.isNotEmpty && sap != 'null' && sapOf(m) == sap;
      if (!sameEq && !sameSap) continue;
      final id = m['id'] is int ? m['id'] as int : int.tryParse('${m['id']}');
      if (id != null && !seen.add(id)) continue;
      list.add(m);
    }
    if (list.isEmpty) list.add(Map<String, dynamic>.from(pm));
    list.sort((a, b) {
      final da = DateTime.tryParse(
              '${a['next_service_date'] ?? a['planned_date'] ?? ''}') ??
          DateTime(9999);
      final db = DateTime.tryParse(
              '${b['next_service_date'] ?? b['planned_date'] ?? ''}') ??
          DateTime(9999);
      return da.compareTo(db);
    });
    return list;
  }
}
