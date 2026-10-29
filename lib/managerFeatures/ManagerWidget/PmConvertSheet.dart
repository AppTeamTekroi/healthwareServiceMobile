import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../ManagerController/managerService_controller.dart';

const _kBorder = Color(0xFFE5E7EB);
const _kSubtle = Color(0xFF6B7280);
const _kOnSurface = Color(0xFF111827);

/// Converts a scheduled PMS row into an actual service_request (type=2)
/// and optionally assigns an engineer in the same flow.
class PmConvertSheet extends StatefulWidget {
  final Map<String, dynamic> pm;
  const PmConvertSheet({super.key, required this.pm});

  @override
  State<PmConvertSheet> createState() => _PmConvertSheetState();
}

class _PmConvertSheetState extends State<PmConvertSheet> {
  final ManagerServiceController controller =
      Get.put(ManagerServiceController());

  DateTime? _serviceDate;
  String? _priority;
  int? _engineerId;
  final _remarksController = TextEditingController();
  final isSaving = false.obs;

  static const List<String> _priorities = ['Low', 'Medium', 'High'];

  String _fmt(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _serviceDate ?? now,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _serviceDate = picked);
  }

  int? _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? ''}');
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.engineer.isEmpty) {
        controller.engineerList(context);
      }
    });
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _convert() async {
    final pm = widget.pm;
    final pmId = _asInt(pm['id']);

    if (pmId == null) {
      CommonStyles.showSnackbar(
          status: false, message: 'Invalid PM record');
      return;
    }

    // Backend schema:
    //   id           required int (pms_schedule.id)
    //   service_date nullable date
    //   priority     nullable string
    //   remarks      nullable string
    //   engineer_ids nullable array (backend assigns inline)
    final body = <String, dynamic>{
      'id': pmId,
      if (_serviceDate != null) 'service_date': _fmt(_serviceDate!),
      if (_priority != null) 'priority': _priority,
      if (_remarksController.text.trim().isNotEmpty)
        'remarks': _remarksController.text.trim(),
      if (_engineerId != null) 'engineer_ids': [_engineerId],
    };

    try {
      isSaving.value = true;
      LoadingOverlay.show('Converting PM to service…');
      final convert =
          await controller.convertPmsToService(context, body);
      LoadingOverlay.hide();

      final ok = convert['success'] == true;
      if (!ok) {
        CommonStyles.showSnackbar(
          status: false,
          message: convert['message']?.toString() ??
              'Failed to convert PM',
        );
        return;
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
      CommonStyles.showSnackbar(
        status: true,
        message: _engineerId != null
            ? 'Service raised and engineer assigned'
            : 'Service raised from PM',
      );
      // Refresh both lists.
      controller.fetchUpcomingPms(context, withinDays: 30);
      controller.serviceList(context, null);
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
    final pm = widget.pm;
    final equipment =
        '${pm['equipment_name'] ?? pm['equipment'] ?? '—'}';
    final hospital = '${pm['hospital'] ?? '—'}';
    final dept = '${pm['department'] ?? '—'}';
    final date = '${pm['next_service_date'] ?? pm['due_date'] ?? '—'}';
    final freq = '${pm['frequency_type'] ?? '—'}';

    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.92),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(22),
            topRight: Radius.circular(22),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
                  'Raise PM Service',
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
                  'Convert this PM into a service and assign engineer',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: _kSubtle,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _summaryRow('Equipment', equipment),
                      _summaryRow('Hospital', hospital),
                      _summaryRow('Department', dept),
                      _summaryRow('Frequency', freq),
                      _summaryRow('Next Service Date', date),
                      const SizedBox(height: 14),
                      _label('Service Date (optional)'),
                      GestureDetector(
                        onTap: _pickDate,
                        child: Container(
                          height: 48,
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          decoration: _fieldDecoration(),
                          child: Row(
                            children: [
                              Icon(Icons.calendar_today,
                                  size: 16, color: _kSubtle),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _serviceDate == null
                                      ? 'Pick a date'
                                      : _fmt(_serviceDate!),
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: _serviceDate == null
                                        ? _kSubtle
                                        : _kOnSurface,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (_serviceDate != null)
                                GestureDetector(
                                  onTap: () =>
                                      setState(() => _serviceDate = null),
                                  child: Icon(Icons.close,
                                      size: 16, color: _kSubtle),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _label('Priority (optional)'),
                      Container(
                        height: 48,
                        padding:
                            const EdgeInsets.symmetric(horizontal: 12),
                        decoration: _fieldDecoration(),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: _priority,
                            icon: Icon(Icons.keyboard_arrow_down,
                                color: _kSubtle),
                            hint: Text('Select priority',
                                style: GoogleFonts.inter(
                                    fontSize: 13, color: _kSubtle)),
                            onChanged: (v) => setState(() => _priority = v),
                            items: _priorities
                                .map((p) => DropdownMenuItem<String>(
                                      value: p,
                                      child: Text(p,
                                          style: GoogleFonts.inter(
                                              fontSize: 13,
                                              color: _kOnSurface)),
                                    ))
                                .toList(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _label('Assign Engineer (optional)'),
                      Obx(() {
                        final loading = controller.isLoading1.value;
                        final items = controller.engineer;
                        return Container(
                          height: 48,
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          decoration: _fieldDecoration(),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              isExpanded: true,
                              value: _engineerId,
                              icon: Icon(Icons.keyboard_arrow_down,
                                  color: _kSubtle),
                              hint: Text(
                                loading
                                    ? 'Loading engineers…'
                                    : 'Pick engineer',
                                style: GoogleFonts.inter(
                                    fontSize: 13, color: _kSubtle),
                              ),
                              onChanged: loading
                                  ? null
                                  : (v) =>
                                      setState(() => _engineerId = v),
                              items: items
                                  .map<DropdownMenuItem<int>>((e) {
                                final m = Map<String, dynamic>.from(
                                    e as Map);
                                final id = _asInt(m['id']);
                                return DropdownMenuItem<int>(
                                  value: id,
                                  child: Text(
                                    '${m['name'] ?? '—'}',
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                        fontSize: 13,
                                        color: _kOnSurface),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                      _label('Remarks'),
                      _outlinedField(
                        controller: _remarksController,
                        hint: 'Optional notes',
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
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
                      loading
                          ? 'Working…'
                          : (_engineerId != null
                              ? 'Convert & Assign'
                              : 'Convert to Service'),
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
    );
  }

  // ─── atoms ────────────────────────────────────────────────────────────

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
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
