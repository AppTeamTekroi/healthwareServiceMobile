import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';
import '../../ui/hw_safe.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../ManagerController/managerService_controller.dart';

const _kBorder = Color(0xFFE5E7EB);
const _kSubtle = Color(0xFF6B7280);
const _kOnSurface = Color(0xFF111827);

class PmScheduleSheet extends StatefulWidget {
  /// Optional — when launched from an equipment card, the equipment dropdown
  /// is pre-selected and hospital/department auto-fill.
  final int? prefillEquipmentId;
  const PmScheduleSheet({super.key, this.prefillEquipmentId});

  @override
  State<PmScheduleSheet> createState() => _PmScheduleSheetState();
}

class _PmScheduleSheetState extends State<PmScheduleSheet> {
  final ManagerServiceController controller =
      Get.put(ManagerServiceController());

  int? _equipmentId;
  String? _frequency;
  DateTime? _startDate;
  int? _reminderDays;
  final _remarksController = TextEditingController();
  final _customFreqController = TextEditingController();

  Map<String, dynamic>? get _equipment {
    if (_equipmentId == null) return null;
    for (final e in controller.customerEquipments) {
      if (e is Map) {
        final id = e['id'];
        final asInt = id is int ? id : int.tryParse('$id');
        if (asInt == _equipmentId) {
          return Map<String, dynamic>.from(e);
        }
      }
    }
    return null;
  }

  // Display labels (left) → API value (right, lowercase enum)
  static const Map<String, String> _frequencies = {
    'Monthly': 'monthly',
    'Quarterly': 'quarterly',
    'Half-Yearly': 'half-yearly',
    'Yearly': 'yearly',
    'Custom': 'monthly', // server still needs a type; days takes precedence
  };
  static const List<int> _reminderOptions = [1, 3, 7, 14, 30];

  final error = false.obs;
  final errorText = ''.obs;
  final isSaving = false.obs;

  @override
  void initState() {
    super.initState();
    _equipmentId = widget.prefillEquipmentId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.customerEquipments.isEmpty) {
        controller.fetchAllEquipments(context);
      }
    });
  }

  @override
  void dispose() {
    _remarksController.dispose();
    _customFreqController.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? now,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365 * 3)),
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  String _formatDate(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  Future<void> _save() async {
    if (_equipment == null) {
      error.value = true;
      errorText.value = 'Please select equipment';
      return;
    }
    if (_frequency == null) {
      error.value = true;
      errorText.value = 'Please select frequency';
      return;
    }
    int? customDays;
    if (_frequency == 'Custom') {
      customDays =
          int.tryParse(_customFreqController.text.trim());
      if (customDays == null || customDays < 1) {
        error.value = true;
        errorText.value = 'Enter custom interval in days (min 1)';
        return;
      }
    }
    if (_startDate == null) {
      error.value = true;
      errorText.value = 'Please pick the start date';
      return;
    }
    if (_reminderDays == null) {
      error.value = true;
      errorText.value = 'Please select reminder days';
      return;
    }

    final eq = _equipment!;
    final rawCustomer = eq['customerId'];
    final customerId = rawCustomer is int
        ? rawCustomer
        : int.tryParse('${rawCustomer ?? ''}');

    // Map to the server contract:
    //   equipment_id           int  required
    //   frequency_type         enum required (monthly/quarterly/half-yearly/yearly)
    //   frequency_days         int  nullable (overrides interval for Custom)
    //   last_service_date      date nullable
    //   next_service_date      date nullable (we use the picked Start Date)
    //   reminder_before_days   int  nullable
    //   customer_id            int  (so the PM can be listed per customer)
    final body = <String, dynamic>{
      'equipment_id': _equipmentId,
      'customer_id': customerId,
      'frequency_type': _frequencies[_frequency!],
      if (customDays != null) 'frequency_days': customDays,
      'next_service_date': _formatDate(_startDate!),
      if (_reminderDays != null) 'reminder_before_days': _reminderDays,
      // UI/context fields — backend can ignore unknown keys.
      'hospital': eq['hospital'],
      'department': eq['department'],
      'remarks': _remarksController.text.trim(),
    };

    try {
      isSaving.value = true;
      LoadingOverlay.show('Scheduling PM');
      final response = await controller.schedulePms(context, body);
      LoadingOverlay.hide();
      if (!mounted) return;
      final ok = response['success'] == true;
      if (ok) Navigator.of(context).pop(true);
      CommonStyles.showSnackbar(
        status: ok,
        message: response['message']?.toString() ??
            (ok ? 'PM scheduled' : 'Something went wrong'),
      );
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
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: HwSafeBottom(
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
                  'Schedule PM',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _kOnSurface,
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
                      _label('Equipment'),
                      _equipmentDropdown(),
                      const SizedBox(height: 12),
                      _label('Region/ Zone'),
                      _readonlyField(_equipment?['hospital']?.toString() ??
                          _equipment?['Region']?.toString() ??
                          '—'),
                      const SizedBox(height: 12),
                      // _label('Department'),
                      // _readonlyField(
                      //     _equipment?['department']?.toString() ?? '—'),
                      // const SizedBox(height: 12),
                      _label('Frequency'),
                      _frequencyDropdown(),
                      if (_frequency == 'Custom') ...[
                        const SizedBox(height: 8),
                        _outlinedTextField(
                          controller: _customFreqController,
                          hint: 'Interval in days (e.g. 45)',
                          keyboardType: TextInputType.number,
                        ),
                      ],
                      const SizedBox(height: 12),
                      _label('Start Date'),
                      GestureDetector(
                        onTap: _pickStartDate,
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
                                  _startDate == null
                                      ? 'Pick a date'
                                      : _formatDate(_startDate!),
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: _startDate == null
                                        ? _kSubtle
                                        : _kOnSurface,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _label('Reminder Before Days'),
                      _reminderDropdown(),
                      const SizedBox(height: 12),
                      _label('Remarks'),
                      _outlinedTextField(
                        controller: _remarksController,
                        hint: 'Optional notes',
                        maxLines: 3,
                      ),
                      Obx(() => error.value
                          ? Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                errorText.value,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: AppColors.primary,
                                ),
                              ),
                            )
                          : const SizedBox.shrink()),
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
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: loading ? null : _save,
                    child: Text(
                      loading ? 'Scheduling…' : 'Schedule PM',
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

  // ─── field helpers ────────────────────────────────────────────────────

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

  Widget _readonlyField(String value) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: _fieldDecoration().copyWith(color: const Color(0xFFF9FAFB)),
      alignment: Alignment.centerLeft,
      child: Text(
        value,
        style: GoogleFonts.inter(
          fontSize: 13,
          color: _kOnSurface,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _outlinedTextField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: _fieldDecoration(),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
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

  Widget _equipmentDropdown() {
    return Obx(() {
      final loading = controller.isLoadingEquipments.value;
      // De-duplicate by id (the aggregated list can contain dupes when
      // fetched across multiple customers).
      final seen = <int>{};
      final items = <Map<String, dynamic>>[];
      for (final e in controller.customerEquipments) {
        if (e is! Map) continue;
        final id = e['id'] is int
            ? e['id'] as int
            : int.tryParse('${e['id']}');
        if (id == null || !seen.add(id)) continue;
        items.add(Map<String, dynamic>.from(e));
      }
      return Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: _fieldDecoration(),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            isExpanded: true,
            value: _equipmentId,
            icon: Icon(Icons.keyboard_arrow_down, color: _kSubtle),
            hint: Text(
              loading ? 'Loading equipment…' : 'Select equipment',
              style: GoogleFonts.inter(fontSize: 13, color: _kSubtle),
            ),
            onChanged: loading
                ? null
                : (v) => setState(() => _equipmentId = v),
            items: items
                .map<DropdownMenuItem<int>>((m) {
                  final id = m['id'] as int;
                  return DropdownMenuItem<int>(
                    value: id,
                    child: Text(
                      '${m['equipment'] ?? ''}'
                      '${m['serial_no'] != null ? ' • ${m['serial_no']}' : ''}',
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                          fontSize: 13, color: _kOnSurface),
                    ),
                  );
                })
                .toList(),
          ),
        ),
      );
    });
  }

  Widget _frequencyDropdown() {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: _fieldDecoration(),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: _frequency,
          icon: Icon(Icons.keyboard_arrow_down, color: _kSubtle),
          hint: Text(
            'Select frequency',
            style: GoogleFonts.inter(fontSize: 13, color: _kSubtle),
          ),
          onChanged: (v) => setState(() => _frequency = v),
          items: _frequencies.keys
              .map((f) => DropdownMenuItem<String>(
                    value: f,
                    child: Text(
                      f,
                      style: GoogleFonts.inter(
                          fontSize: 13, color: _kOnSurface),
                    ),
                  ))
              .toList(),
        ),
      ),
    );
  }

  Widget _reminderDropdown() {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: _fieldDecoration(),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          isExpanded: true,
          value: _reminderDays,
          icon: Icon(Icons.keyboard_arrow_down, color: _kSubtle),
          hint: Text(
            'Days before start',
            style: GoogleFonts.inter(fontSize: 13, color: _kSubtle),
          ),
          onChanged: (v) => setState(() => _reminderDays = v),
          items: _reminderOptions
              .map((d) => DropdownMenuItem<int>(
                    value: d,
                    child: Text(
                      '$d day${d > 1 ? 's' : ''}',
                      style: GoogleFonts.inter(
                          fontSize: 13, color: _kOnSurface),
                    ),
                  ))
              .toList(),
        ),
      ),
    );
  }

}
