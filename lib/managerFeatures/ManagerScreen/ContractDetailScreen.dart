import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/PmsChecklistPanel.dart';
import '../ManagerController/managerService_controller.dart';
import '../ManagerWidget/PmConvertSheet.dart';
import '../ManagerWidget/RaiseServiceSheet.dart';

/// NSM / RSM — one contract: equipment, coverage, PMS visits, follow-up.
class ContractDetailScreen extends StatefulWidget {
  final Map<String, dynamic> contract;
  const ContractDetailScreen({super.key, required this.contract});

  @override
  State<ContractDetailScreen> createState() => _ContractDetailScreenState();
}

class _ContractDetailScreenState extends State<ContractDetailScreen> {
  final ManagerServiceController controller =
      Get.put(ManagerServiceController());

  Map<String, dynamic> get c => widget.contract;

  Map<String, dynamic> get eq {
    final raw = c['equipment'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return <String, dynamic>{};
  }

  String get sapNo {
    final sap = _v(c['sap_contract_no']);
    if (sap != '—') return sap;
    return _v(c['ContractID']);
  }

  static String _v(dynamic x) {
    final s = '${x ?? ''}'.trim();
    if (s.isEmpty || s == 'null' || s.toUpperCase() == 'NA') return '—';
    return s;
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

  bool _pendingToAssign(Map<String, dynamic> pm) {
    if (pmStatusOf(pm) == 'completed') return false;
    final st = '${pm['status'] ?? ''}'.toLowerCase();
    if (st == 'raised' || st == 'skipped' || st == 'cancelled') return false;
    if (pm['selectable'] == false) return false;
    final sid = pm['pms_service_id'] ?? pm['service_request_id'];
    if (sid == null || sid == '' || sid == 0 || sid == '0') return true;
    return false;
  }

  String _pmMonths() {
    final months = [
      c['pm1_month'],
      c['pm2_month'],
      c['pm3_month'],
      c['pm4_month'],
    ]
        .map((m) => '${m ?? ''}'.trim())
        .where((m) => m.isNotEmpty && m.toUpperCase() != 'NA' && m != 'null')
        .toList();
    return months.isEmpty ? '—' : months.join(' · ');
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (controller.engineer.isEmpty) {
        controller.engineerList(context);
      }
      if (sapNo != '—') {
        controller.fetchContractPmsVisits(context, contractId: sapNo);
      }
      final eqId = _asInt(c['equipment_pk'] ?? eq['id']);
      if (eqId != null) {
        controller.fetchPmsChecklistForEquipment(context, eqId);
      }
    });
  }

  Future<void> _refresh() async {
    final eqId = _asInt(c['equipment_pk'] ?? eq['id']);
    await Future.wait([
      if (sapNo != '—')
        controller.fetchContractPmsVisits(context, contractId: sapNo),
      if (eqId != null)
        controller.fetchPmsChecklistForEquipment(context, eqId),
    ]);
  }

  List<Map<String, dynamic>> _pendingVisits() {
    final now = DateTime.now();
    bool thisMonth(Map<String, dynamic> pm) {
      final d = DateTime.tryParse(
          '${pm['next_service_date'] ?? pm['planned_date'] ?? ''}');
      if (d == null) return false;
      return d.year == now.year && d.month == now.month;
    }

    final list = <Map<String, dynamic>>[];
    for (final raw in controller.pmsUpcomingList) {
      if (raw is! Map) continue;
      final m = Map<String, dynamic>.from(raw);
      if (_pendingToAssign(m)) list.add(m);
    }
    list.sort((a, b) {
      final ra = thisMonth(a) ? 0 : 1;
      final rb = thisMonth(b) ? 0 : 1;
      if (ra != rb) return ra - rb;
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

  static int? _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? ''}');
  }

  Future<void> _openRaiseService() async {
    final customerId =
        _asInt(c['customer_id'] ?? c['customerId'] ?? eq['customerId']);
    final equipmentId = _asInt(c['equipment_pk'] ?? eq['id']);
    if (equipmentId == null) {
      CommonStyles.showSnackbar(
        status: false,
        message: 'Equipment missing on this contract',
      );
      return;
    }

    final customerName =
        _v(c['customerName'] ?? c['ContractCustomerName'] ?? eq['customerName']);
    final equipmentLabel = [
      _v(eq['equipment']),
      if (_v(eq['serial_no']) != '—') _v(eq['serial_no']),
    ].where((s) => s != '—').join(' · ');
    final region =
        _v(eq['Region'] ?? eq['region'] ?? c['region'] ?? c['Region']);

    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RaiseServiceSheet(
        lockPrefill: true,
        prefillCustomerId: customerId,
        prefillEquipmentId: equipmentId,
        prefillType: '1',
        prefillCustomerName: customerName == '—' ? null : customerName,
        prefillEquipmentLabel:
            equipmentLabel.isEmpty ? null : equipmentLabel,
        prefillEquipmentRegion: region == '—' ? null : region,
        prefillContractId: _asInt(c['id']),
      ),
    );
  }

  Future<void> _openRaisePms({Map<String, dynamic>? pm}) async {
    final pending = _pendingVisits();
    if (pending.isEmpty) {
      CommonStyles.showSnackbar(
        status: false,
        message: 'No PMS visit pending to raise',
      );
      return;
    }
    final selected = pm ?? pending.first;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PmConvertSheet(pm: selected, visits: pending),
    );
    if (ok == true && mounted) await _refresh();
  }

  Future<void> _assign(Map<String, dynamic> pm) => _openRaisePms(pm: pm);

  @override
  Widget build(BuildContext context) {
    final endRaw = '${c['EndDate'] ?? ''}'.trim();
    final hasEnd = endRaw.isNotEmpty &&
        endRaw.toLowerCase() != 'null' &&
        endRaw.toUpperCase() != 'NA';
    final expired = hasEnd && c['is_expired'] == true;
    final active = hasEnd &&
        !expired &&
        (c['is_active'] == true ||
            c['status'] == 1 ||
            c['status'] == '1' ||
            '${c['status_label'] ?? c['ContractStatus'] ?? ''}'
                    .toLowerCase()
                    .trim() ==
                'active');
    final statusText = !hasEnd
        ? 'Unknown'
        : _v(c['status_label'] ?? c['ContractStatus']);

    return Scaffold(
      backgroundColor: AppColors.hwBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.hwSlate900,
        elevation: 0.5,
        title: Text(
          sapNo,
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _section(
              'Equipment',
              Icons.precision_manufacturing_outlined,
              [
                _row('Name', _v(eq['equipment'])),
                _row('Serial No', _v(eq['serial_no'])),
                _row('Model', _v(eq['model'])),
                _row('Equipment ID', _v(eq['equipment_id'] ?? c['equipment_id'])),
                _row('Region', _v(eq['Region'] ?? eq['region'] ?? c['region'])),
                _row('Installed', _v(eq['Date_of_installation'])),
                _row(
                    'AERB expiry',
                    _v(eq['aerb_expiry'] ?? eq['AERB_licenses_expiry'])),
              ],
            ),
            const SizedBox(height: 12),
            _section(
              'Contract',
              Icons.description_outlined,
              [
                _row('SAP contract', sapNo),
                _row(
                    'Customer',
                    _v(c['customerName'] ?? c['ContractCustomerName'])),
                _row('BP Code', _v(c['bp_code'])),
                _row('Type', _v(c['ContractType'])),
                _row('Status', statusText == '—'
                    ? (active ? 'Active' : expired ? 'Expired' : '—')
                    : statusText),
                _row('Start', _v(c['StartDate'])),
                _row('End', _v(c['EndDate'])),
                _row('Warranty', _v(c['total_warranty'])),
                _row('Warranty expiry', _v(c['warranty_expiry'])),
                _row('PMS / year', _v(c['no_of_pms'])),
                _row('PM months', _pmMonths()),
                if (_v(c['inclusions']) != '—')
                  _row('Inclusions', _v(c['inclusions'])),
                if (_v(c['exclusions']) != '—')
                  _row('Exclusions', _v(c['exclusions'])),
              ],
            ),
            const SizedBox(height: 12),
            _pmsChecklistSection(),
            const SizedBox(height: 12),
            _pmsSection(),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _openRaiseService,
                    icon: const Icon(Icons.build_outlined, size: 18),
                    label: Text(
                      'Raise service',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(48),
                      side: BorderSide(
                          color: AppColors.primary.withOpacity(0.45)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: sapNo == '—' ? null : () => _openRaisePms(),
                    icon: const Icon(Icons.add_task_outlined, size: 18),
                    label: Text(
                      'Raise PMS',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.hwSlate200,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, IconData icon, List<Widget> rows) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hwSlate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.hwSlate900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...rows,
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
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

  Widget _pmsChecklistSection() {
    return Obx(() {
      final items = controller.pmsChecklist
          .whereType<Map>()
          .map((raw) => Map<String, dynamic>.from(raw))
          .toList();
      return _section(
        'PMS checklist',
        Icons.checklist_outlined,
        [
          PmsChecklistPanel(
            templateName: controller.pmsChecklistName.value,
            loading: controller.isLoadingPmsChecklist.value,
            items: items,
          ),
        ],
      );
    });
  }

  Widget _pmsSection() {
    return Obx(() {
      final loading = controller.isLoadingPms.value;
      final visits = controller.pmsUpcomingList;
      final p = controller.pmsProgress;
      final planned = p['planned'] ?? visits.length;
      final done = p['completed'] ?? 0;
      final rem = p['remaining'] ?? 0;

      return Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hwSlate200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.event_available_outlined,
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  'PMS',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.hwSlate900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _kpi('Planned', '$planned'),
                const SizedBox(width: 8),
                _kpi('Done', '$done'),
                const SizedBox(width: 8),
                _kpi('Remaining', '$rem'),
              ],
            ),
            const SizedBox(height: 10),
            if (loading && visits.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else if (visits.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  sapNo == '—'
                      ? 'No SAP contract number to load PMS.'
                      : 'No PMS visits on this contract.',
                  style: GoogleFonts.inter(
                      fontSize: 13, color: AppColors.hwSlate),
                ),
              )
            else
              ...visits.map((raw) {
                if (raw is! Map) return const SizedBox.shrink();
                return _visitTile(Map<String, dynamic>.from(raw));
              }),
          ],
        ),
      );
    });
  }

  Widget _kpi(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.hwBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: GoogleFonts.inter(
                    fontSize: 10, color: AppColors.hwSlate)),
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.hwSlate900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _visitTile(Map<String, dynamic> pm) {
    final status = pmStatusOf(pm);
    final canAssign = _pendingToAssign(pm) && status != 'completed';
    final visit =
        '${pm['visit_label'] ?? (pm['visit_no'] != null ? 'PM${pm['visit_no']}' : 'PMS')}';
    final date =
        _v(pm['next_service_date'] ?? pm['planned_date'] ?? pm['due_date']);
    final badge = status == 'overdue'
        ? 'OVERDUE'
        : status == 'completed'
            ? 'DONE'
            : status == 'today'
                ? 'TODAY'
                : status.toUpperCase();
    final badgeColor = status == 'overdue'
        ? AppColors.primary
        : status == 'completed'
            ? const Color(0xFF10B981)
            : status == 'today'
                ? const Color(0xFFF59E0B)
                : const Color(0xFF6366F1);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.hwBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  visit,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.hwSlate900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  date,
                  style: GoogleFonts.inter(
                      fontSize: 12, color: AppColors.hwSlate),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              badge,
              style: GoogleFonts.inter(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
                color: badgeColor,
              ),
            ),
          ),
          if (canAssign) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => _assign(pm),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
              ),
              child: Text(
                'Raise PMS',
                style: GoogleFonts.inter(
                    fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
