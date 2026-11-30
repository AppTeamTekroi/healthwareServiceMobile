import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/PmsChecklistPanel.dart';
import '../ManagerController/managerService_controller.dart';
import 'EngineerPickerPanel.dart';

const _kBorder = Color(0xFFE5E7EB);
const _kSubtle = Color(0xFF6B7280);
const _kOnSurface = Color(0xFF111827);

/// Raise a scheduled PMS visit as a service_request (type=2) and assign engineer.
class PmConvertSheet extends StatefulWidget {
  final Map<String, dynamic> pm;
  /// When set, user can pick which pending visit to raise.
  final List<Map<String, dynamic>> visits;
  const PmConvertSheet({
    super.key,
    required this.pm,
    this.visits = const [],
  });

  @override
  State<PmConvertSheet> createState() => _PmConvertSheetState();
}

class _PmConvertSheetState extends State<PmConvertSheet> {
  final ManagerServiceController controller =
      Get.put(ManagerServiceController());

  late Map<String, dynamic> _pm;
  int? _engineerId;
  String? _locationStatus;
  final _remarksController = TextEditingController();
  final isSaving = false.obs;

  int? _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? ''}');
  }

  String _visitLabel(Map<String, dynamic> pm) {
    final visit =
        '${pm['visit_label'] ?? (pm['visit_no'] != null ? 'PM${pm['visit_no']}' : 'PMS')}';
    final date =
        '${pm['next_service_date'] ?? pm['planned_date'] ?? pm['due_date'] ?? ''}';
    return date.trim().isEmpty ? visit : '$visit · $date';
  }

  @override
  void initState() {
    super.initState();
    _pm = Map<String, dynamic>.from(widget.pm);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.engineer.isEmpty) {
        controller.engineerList(context);
      }
      _loadChecklist();
    });
  }

  int? get _equipmentId => _asInt(
        _pm['equipment_id'] ?? _pm['equipmentId'] ?? _pm['equipment_pk'],
      );

  void _loadChecklist() {
    final eqId = _equipmentId;
    if (eqId == null) return;
    controller.fetchPmsChecklistForEquipment(context, eqId);
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  DateTime? _dueOf(Map<String, dynamic> pm) {
    return DateTime.tryParse(
        '${pm['next_service_date'] ?? pm['planned_date'] ?? pm['due_date'] ?? ''}');
  }

  /// Earliest pending visit in the list (overdue / today / this month first).
  Map<String, dynamic>? _nearestVisit() {
    final list = widget.visits.isNotEmpty
        ? widget.visits
        : <Map<String, dynamic>>[_pm];
    Map<String, dynamic>? nearest;
    DateTime? nearestDate;
    for (final p in list) {
      final d = _dueOf(p);
      if (d == null) continue;
      final day = DateTime(d.year, d.month, d.day);
      if (nearestDate == null || day.isBefore(nearestDate)) {
        nearest = p;
        nearestDate = day;
      }
    }
    return nearest;
  }

  bool _isSkippingNearer(Map<String, dynamic> nearer) {
    final selectedId = _asInt(_pm['id']);
    final nearerId = _asInt(nearer['id']);
    if (selectedId != null && nearerId != null && selectedId == nearerId) {
      return false;
    }
    final selectedDue = _dueOf(_pm);
    final nearerDue = _dueOf(nearer);
    if (selectedDue == null || nearerDue == null) {
      return selectedId != nearerId;
    }
    final s = DateTime(selectedDue.year, selectedDue.month, selectedDue.day);
    final n = DateTime(nearerDue.year, nearerDue.month, nearerDue.day);
    return s.isAfter(n);
  }

  Future<bool> _confirmSkipIfNeeded() async {
    final nearer = _nearestVisit();
    if (nearer == null || !_isSkippingNearer(nearer)) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          'Skip nearer PMS?',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _kOnSurface,
          ),
        ),
        content: Text(
          'A nearer PMS is pending (${_visitLabel(nearer)}).\n\n'
          'Raise this later visit (${_visitLabel(_pm)}) and skip the nearer one?',
          style: GoogleFonts.inter(
            fontSize: 13,
            height: 1.4,
            color: _kSubtle,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                color: _kSubtle,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Yes, skip',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _convert() async {
    final pmId = _asInt(_pm['id']);

    if (pmId == null) {
      CommonStyles.showSnackbar(
          status: false, message: 'Select a PMS visit');
      return;
    }
    if (_engineerId == null) {
      CommonStyles.showSnackbar(
          status: false, message: 'Select an engineer');
      return;
    }
    if (_locationStatus != 'local' && _locationStatus != 'outstation') {
      CommonStyles.showSnackbar(
          status: false, message: 'Choose Local or Outstation');
      return;
    }

    final proceed = await _confirmSkipIfNeeded();
    if (!proceed || !mounted) return;

    final body = <String, dynamic>{
      'id': pmId,
      if (_remarksController.text.trim().isNotEmpty)
        'remarks': _remarksController.text.trim(),
      'engineer_ids': [_engineerId],
      'location_status': _locationStatus,
      if ((_asInt(_pm['contract_id']) ?? 0) > 0)
        'contract_id': _asInt(_pm['contract_id']),
    };

    try {
      isSaving.value = true;
      LoadingOverlay.show('Raising PMS…');
      final convert =
          await controller.convertPmsToService(context, body);
      LoadingOverlay.hide();

      final ok = convert['success'] == true;
      if (!ok) {
        CommonStyles.showSnackbar(
          status: false,
          message: convert['message']?.toString() ?? 'Failed to raise PMS',
        );
        return;
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
      CommonStyles.showSnackbar(
        status: true,
        message: 'PMS raised and engineer assigned',
      );
      controller.fetchUpcomingPms(context, withinDays: 30);
      await controller.refreshServiceDashboard(context);
    } catch (_) {
      LoadingOverlay.hide();
      CommonStyles.showSnackbar(
          status: false, message: 'Something went wrong');
    } finally {
      isSaving.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final visits = widget.visits.isNotEmpty
        ? widget.visits
        : <Map<String, dynamic>>[_pm];
    final selectedId = _asInt(_pm['id']);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.88),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    height: 3,
                    width: 70,
                    decoration: BoxDecoration(
                      color: _kBorder,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'Raise PMS',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _kOnSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    'Pick the visit and assign an engineer',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: _kSubtle,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _label('PMS visit'),
                _dropdownShell(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      isExpanded: true,
                      value: selectedId,
                      icon: Icon(Icons.keyboard_arrow_down, color: _kSubtle),
                      hint: Text(
                        'Select visit',
                        style: GoogleFonts.inter(
                            fontSize: 13, color: _kSubtle),
                      ),
                      onChanged: (v) {
                        if (v == null) return;
                        final match = visits.firstWhere(
                          (p) => _asInt(p['id']) == v,
                          orElse: () => _pm,
                        );
                        setState(() => _pm = Map<String, dynamic>.from(match));
                        _loadChecklist();
                      },
                      items: visits
                          .map((p) {
                            final id = _asInt(p['id']);
                            return DropdownMenuItem<int>(
                              value: id,
                              child: Text(
                                _visitLabel(p),
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                    fontSize: 13, color: _kOnSurface),
                              ),
                            );
                          })
                          .where((i) => i.value != null)
                          .toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _summaryRow(
                    'Equipment',
                    '${_pm['equipment_name'] ?? _pm['equipment'] ?? '—'}'),
                _summaryRow(
                    'Due',
                    '${_pm['next_service_date'] ?? _pm['planned_date'] ?? _pm['due_date'] ?? '—'}'),
                const SizedBox(height: 14),
                Obx(() {
                  final items = controller.pmsChecklist
                      .whereType<Map>()
                      .map((raw) => Map<String, dynamic>.from(raw))
                      .toList();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('PMS checklist'),
                      const SizedBox(height: 6),
                      PmsChecklistPanel(
                        templateName: controller.pmsChecklistName.value,
                        loading: controller.isLoadingPmsChecklist.value,
                        items: items,
                      ),
                      const SizedBox(height: 14),
                    ],
                  );
                }),
                Obx(() {
                  final loading = controller.isLoading1.value;
                  return EngineerPickerPanel(
                    engineers: controller.engineer,
                    loading: loading,
                    equipmentRegion:
                        '${_pm['region'] ?? _pm['Region'] ?? _pm['equipment_region'] ?? ''}',
                    locationStatus: _locationStatus,
                    onLocationChanged: (v) =>
                        setState(() => _locationStatus = v),
                    selectedIds:
                        _engineerId == null ? <int>{} : {_engineerId!},
                    onSelect: (id) => setState(() => _engineerId = id),
                  );
                }),
                const SizedBox(height: 12),
                _label('Remarks'),
                _outlinedField(
                  controller: _remarksController,
                  hint: 'Optional notes',
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                Obx(() {
                  final loading = isSaving.value;
                  return SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: loading ? null : _convert,
                      child: Text(
                        loading ? 'Raising…' : 'Raise PMS',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dropdownShell({required Widget child}) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: _fieldDecoration(),
      child: child,
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _kSubtle),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: _kOnSurface),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _kSubtle,
          ),
        ),
      );

  BoxDecoration _fieldDecoration() => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _kBorder),
      );

  Widget _outlinedField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: _fieldDecoration(),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        scrollPadding: const EdgeInsets.only(bottom: 120),
        style: GoogleFonts.inter(fontSize: 13, color: _kOnSurface),
        decoration: InputDecoration(
          border: InputBorder.none,
          isCollapsed: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          hintText: hint,
          hintStyle: GoogleFonts.inter(fontSize: 13, color: _kSubtle),
        ),
      ),
    );
  }
}
