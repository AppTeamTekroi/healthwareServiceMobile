import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:multi_dropdown/multi_dropdown.dart';

import '../../core/breakdown_master.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/fault_menu_item.dart';
import '../../ui/color/appColor.dart';
import '../../ui/hw_safe.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../ManagerController/managerService_controller.dart';
import 'EngineerPickerPanel.dart';

/// Manager raise — Book a Service only. PMS uses [PmConvertSheet].
class RaiseServiceSheet extends StatefulWidget {
  final int? prefillCustomerId;
  final int? prefillEquipmentId;
  final String? prefillType;
  final bool lockPrefill;
  final String? prefillCustomerName;
  final String? prefillCustomerMobile;
  final String? prefillEquipmentLabel;
  final String? prefillEquipmentRegion;
  final int? prefillContractId;
  const RaiseServiceSheet({
    Key? key,
    this.prefillCustomerId,
    this.prefillEquipmentId,
    this.prefillType,
    this.lockPrefill = false,
    this.prefillCustomerName,
    this.prefillCustomerMobile,
    this.prefillEquipmentLabel,
    this.prefillEquipmentRegion,
    this.prefillContractId,
  }) : super(key: key);

  @override
  State<RaiseServiceSheet> createState() => _RaiseServiceSheetState();
}

class _RaiseServiceSheetState extends State<RaiseServiceSheet> {
  final ManagerServiceController controller =
      Get.put(ManagerServiceController());

  int? _customerId;
  int? _equipmentId;
  int? _engineerId;
  String? _locationStatus;
  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _otherFaultController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  File? _photo;

  List<String> _faultCategory = [];
  MultiSelectController<String> _faultCategoryController =
      MultiSelectController<String>();

  List<String> _faultCategories = const [
    'Main',
    'Ultrasound',
    'X-ray',
    'UIMS',
    'Table',
    'Accessory',
    'Others',
  ];

  final error = false.obs;
  final errorText = ''.obs;

  @override
  void initState() {
    super.initState();
    _customerId = widget.prefillCustomerId;
    _equipmentId = widget.prefillEquipmentId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bootstrapPrefill();
      _loadBreakdowns();
    });
  }

  Future<void> _loadBreakdowns() async {
    final names = await fetchBreakdownNames(equipmentId: _equipmentId);
    if (!mounted) return;
    setState(() {
      _faultCategories = names;
      _faultCategory = [];
      _otherFaultController.clear();
      _faultCategoryController = MultiSelectController<String>();
    });
  }

  Future<void> _bootstrapPrefill() async {
    if (controller.engineer.isEmpty) {
      await controller.engineerList(context);
    }
    if (!mounted) return;

    if (widget.lockPrefill) {
      setState(() {});
      return;
    }

    await controller.fetchCustomers(context);
    if (!mounted) return;

    if (_customerId != null) {
      final ids = controller.customers
          .map((c) => c['id'] is int
              ? c['id'] as int
              : int.tryParse('${c['id']}'))
          .whereType<int>()
          .toSet();
      if (!ids.contains(_customerId)) {
        setState(() {
          _customerId = null;
          _equipmentId = null;
        });
        return;
      }
      await controller.fetchCustomerEquipments(context, _customerId!);
      if (!mounted) return;
      if (_equipmentId != null) {
        final eqIds = controller.customerEquipments
            .map((e) => e['id'] is int
                ? e['id'] as int
                : int.tryParse('${e['id']}'))
            .whereType<int>()
            .toSet();
        if (!eqIds.contains(_equipmentId)) {
          setState(() => _equipmentId = null);
        } else {
          setState(() {});
        }
      } else {
        setState(() {});
      }
    }
  }

  @override
  void dispose() {
    _remarksController.dispose();
    _otherFaultController.dispose();
    super.dispose();
  }

  Map<String, dynamic>? _selectedCustomer() {
    for (final c in controller.customers) {
      if (c is! Map) continue;
      final id =
          c['id'] is int ? c['id'] as int : int.tryParse('${c['id']}');
      if (id == _customerId) return Map<String, dynamic>.from(c);
    }
    if (widget.lockPrefill) {
      return {
        'name': widget.prefillCustomerName ?? '—',
        'mobile': widget.prefillCustomerMobile ?? '—',
      };
    }
    return null;
  }

  String? _selectedEquipmentRegion() {
    final locked = (widget.prefillEquipmentRegion ?? '').trim();
    if (locked.isNotEmpty) return locked;
    if (_equipmentId == null) return null;
    for (final e in controller.customerEquipments) {
      if (e is! Map) continue;
      final id =
          e['id'] is int ? e['id'] as int : int.tryParse('${e['id']}');
      if (id == _equipmentId) {
        final r = '${e['Region'] ?? e['region'] ?? ''}'.trim();
        return r.isEmpty ? null : r;
      }
    }
    return null;
  }

  int? _serviceIdFromResponse(Map<String, dynamic> response) {
    final raw = response['service_id'] ??
        response['serviceId'] ??
        (response['data'] is Map
            ? (response['data'] as Map)['service_id'] ??
                (response['data'] as Map)['id']
            : null);
    if (raw is int) return raw;
    return int.tryParse('${raw ?? ''}');
  }

  Future<void> _submit() async {
    if (_equipmentId == null) {
      error.value = true;
      errorText.value = widget.lockPrefill
          ? 'Equipment missing on this contract'
          : 'Please select equipment';
      return;
    }
    if (_customerId == null && !widget.lockPrefill) {
      error.value = true;
      errorText.value = 'Please select a customer';
      return;
    }
    if (_faultCategory.isEmpty) {
      error.value = true;
      errorText.value = 'Please select a Fault Category';
      return;
    }
    if (_faultCategory.contains('Others') &&
        _otherFaultController.text.trim().isEmpty) {
      error.value = true;
      errorText.value = 'Please specify the fault for Others';
      return;
    }
    if (_remarksController.text.trim().isEmpty) {
      error.value = true;
      errorText.value = 'Please enter remarks';
      return;
    }
    if (_engineerId == null) {
      error.value = true;
      errorText.value = 'Please select an engineer';
      return;
    }
    if (_locationStatus != 'local' && _locationStatus != 'outstation') {
      error.value = true;
      errorText.value = 'Choose Local or Outstation before submit';
      return;
    }

    final parts = <String>[];
    if (_faultCategory.isNotEmpty) parts.add(_faultCategory.join(','));
    final otherFault = _otherFaultController.text.trim();
    if (otherFault.isNotEmpty) parts.add(otherFault);

    final body = <String, dynamic>{
      if (_customerId != null) 'customerId': _customerId,
      'equipmentId': _equipmentId,
      'service_type': '1',
      'service_date': DateTime.now().toIso8601String(),
      'remarks': _remarksController.text.trim(),
      'book_type': '1',
      'book_field': parts.join(' | '),
      'enquiry_type': '',
      'enquiry_field': '',
      'location_status': _locationStatus,
      if (widget.prefillContractId != null && widget.prefillContractId! > 0)
        'contract_id': widget.prefillContractId,
    };

    try {
      LoadingOverlay.show("Please don't click back while updating");
      final response =
          await controller.raiseServiceRequest(context, body, image: _photo);
      if (!mounted) return;

      if (response['success'] == true && _engineerId != null) {
        final serviceId = _serviceIdFromResponse(response);
        if (serviceId != null) {
          LoadingOverlay.show('Assigning engineer');
          final assignResponse = await controller.assignEngineer(context, {
            'service_id': serviceId,
            'engineerId': [_engineerId],
            'action': 'Engineers Assigned',
            'location_status': _locationStatus,
          });
          LoadingOverlay.hide();
          if (!mounted) return;
          if (assignResponse['success'] != true) {
            error.value = true;
            errorText.value = assignResponse['message']?.toString() ??
                'Service raised but engineer assignment failed';
            await controller.refreshServiceDashboard(context);
            return;
          }
        } else {
          LoadingOverlay.hide();
        }
      } else {
        LoadingOverlay.hide();
      }

      final success = response['success'] == true;
      if (success) {
        await controller.refreshServiceDashboard(context);
        if (mounted) Navigator.of(context).pop(true);
        CommonStyles.showSnackbar(
          status: true,
          message: _engineerId != null
              ? 'Service raised and engineer assigned'
              : (response['message']?.toString() ?? 'Service request raised'),
        );
      } else {
        error.value = true;
        errorText.value =
            response['message']?.toString() ?? 'Something went wrong';
      }
    } catch (e) {
      LoadingOverlay.hide();
      CommonStyles.showSnackbar(
          status: false, message: 'Something went wrong');
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    final keyboard = MediaQuery.of(context).viewInsets.bottom;

    return HwSafeBottom(
      includeKeyboard: false,
      child: Container(
      width: width,
      constraints: BoxConstraints(
        maxHeight: (height * 0.92 - keyboard).clamp(height * 0.5, height * 0.92),
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFF3F5F6),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(18),
          topRight: Radius.circular(18),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
              ),
              border: Border(
                bottom: BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close,
                      size: 20, color: Color(0xFF64748B)),
                ),
                Expanded(
                  child: Text(
                    'Service Request',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.roboto(
                      fontSize: 15,
                      color: AppColors.hwSlate900,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.hwSlate200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.lockPrefill) ...[
                          _sectionLabel('Customer'),
                          _infoValue(
                            widget.prefillCustomerName?.trim().isNotEmpty ==
                                    true
                                ? widget.prefillCustomerName!
                                : '${_selectedCustomer()?['name'] ?? '—'}',
                          ),
                          if ((widget.prefillCustomerMobile ?? '')
                              .trim()
                              .isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _sectionLabel('Mobile'),
                            _infoValue(widget.prefillCustomerMobile!),
                          ],
                          const SizedBox(height: 8),
                          _sectionLabel('Equipment'),
                          _infoValue(
                            widget.prefillEquipmentLabel?.trim().isNotEmpty ==
                                    true
                                ? widget.prefillEquipmentLabel!
                                : '—',
                          ),
                        ] else ...[
                          _customerDropdown(),
                          if (_customerId != null) ...[
                            const SizedBox(height: 8),
                            _sectionLabel('Request by'),
                            _infoValue(
                                '${_selectedCustomer()?['name'] ?? '—'}'),
                            const SizedBox(height: 8),
                            _sectionLabel('Mobile'),
                            _infoValue(
                                '${_selectedCustomer()?['mobile'] ?? '—'}'),
                          ],
                          const SizedBox(height: 8),
                          _equipmentDropdown(),
                        ],
                        const SizedBox(height: 12),
                        Obx(() {
                          return EngineerPickerPanel(
                            engineers: controller.engineer,
                            loading: controller.isLoading1.value,
                            equipmentRegion: _selectedEquipmentRegion(),
                            locationStatus: _locationStatus,
                            onLocationChanged: (v) =>
                                setState(() => _locationStatus = v),
                            selectedIds: _engineerId == null
                                ? <int>{}
                                : {_engineerId!},
                            onSelect: (id) =>
                                setState(() => _engineerId = id),
                          );
                        }),
                        const SizedBox(height: 12),
                        _sectionLabel('Service type'),
                        _fieldBox(
                          child: Text(
                            'Breakdown',
                            style: GoogleFonts.roboto(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.hwSlate900,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _sectionLabel('Fault category'),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: _fieldBox(
                            height: 48,
                            child: MultiDropdown<String>(
                              key: ValueKey(_faultCategories.join('|')),
                              items: _faultCategories
                                  .map((e) =>
                                      DropdownItem<String>(label: e, value: e))
                                  .toList(),
                              controller: _faultCategoryController,
                              searchEnabled: false,
                              fieldDecoration: const FieldDecoration(
                                hintText: 'Select Fault Category',
                                showClearIcon: false,
                                border: InputBorder.none,
                              ),
                              dropdownDecoration: const DropdownDecoration(
                                marginTop: 4,
                                maxHeight: 280,
                              ),
                              chipDecoration: ChipDecoration(
                                backgroundColor:
                                    AppColors.primary.withOpacity(0.1),
                                labelStyle: GoogleFonts.roboto(
                                    color: AppColors.primary, fontSize: 12),
                                deleteIcon: const Icon(Icons.close, size: 14),
                              ),
                              dropdownItemDecoration: DropdownItemDecoration(
                                selectedIcon: Icon(Icons.check_box,
                                    color: AppColors.primary, size: 18),
                                disabledIcon: const Icon(
                                    Icons.check_box_outline_blank,
                                    color: Colors.grey,
                                    size: 18),
                              ),
                              itemBuilder: faultMenuItem,
                              onSelectionChange: (selected) {
                                setState(() {
                                  _faultCategory = selected;
                                  if (!_faultCategory.contains('Others')) {
                                    _otherFaultController.clear();
                                  }
                                });
                              },
                            ),
                          ),
                        ),
                        if (_faultCategory.contains('Others'))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: _fieldBox(
                              child: TextField(
                                controller: _otherFaultController,
                                style: const TextStyle(
                                    fontSize: 13, color: Colors.black),
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  isDense: true,
                                  hintText: 'Specify the fault',
                                  hintStyle: TextStyle(
                                    color: AppColors.hwSlate400,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        _sectionLabel('Remarks'),
                        _fieldBox(
                          height: 72,
                          child: TextField(
                            controller: _remarksController,
                            style: const TextStyle(
                                fontSize: 13, color: Colors.black),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              hintText: 'Describe the fault',
                              hintStyle: TextStyle(
                                color: AppColors.hwSlate400,
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            maxLines: 4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _sectionLabel('Photo'),
                        _photoPicker(),
                      ],
                    ),
                  ),
                  Obx(() => error.value
                      ? Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            errorText.value,
                            style: GoogleFonts.roboto(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      : const SizedBox.shrink()),
                  const SizedBox(height: 14),
                  Obx(() {
                    final loading = controller.isRaisingRequest.value;
                    return Center(
                      child: ButtonBS(
                        title: loading ? 'Submitting...' : 'Submit',
                        textColor: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        width: width * 0.8,
                        height: height * 0.055,
                        padding: 5.0,
                        backgroundColor: AppColors.primary,
                        borderRadius: 25,
                        onPressed: loading ? null : _submit,
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 70);
    if (picked == null || !mounted) return;
    setState(() => _photo = File(picked.path));
  }

  Widget _photoPicker() {
    if (_photo != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.hwSlate200),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(_photo!, width: 56, height: 56, fit: BoxFit.cover),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Photo added',
                style: GoogleFonts.roboto(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.hwSlate900,
                ),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _photo = null),
              child: const Text('Remove'),
            ),
          ],
        ),
      );
    }

    return PopupMenuButton<ImageSource>(
      position: PopupMenuPosition.under,
      onSelected: _pickPhoto,
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: ImageSource.camera,
          child: Text('Take photo'),
        ),
        PopupMenuItem(
          value: ImageSource.gallery,
          child: Text('Choose from gallery'),
        ),
      ],
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7FA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.hwSlate200),
        ),
        child: Row(
          children: [
            Icon(Icons.add_a_photo_outlined, color: AppColors.primary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Add photo',
                style: GoogleFonts.roboto(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.hwSlate900,
                ),
              ),
            ),
            Text(
              'Optional',
              style: GoogleFonts.roboto(fontSize: 11, color: AppColors.hwSlate),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 2),
      child: Text(
        title,
        style: GoogleFonts.roboto(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.hwSlate,
        ),
      ),
    );
  }

  Widget _fieldBox({required Widget child, double height = 46}) {
    return Container(
      width: double.infinity,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.hwSlate200),
      ),
      child: child,
    );
  }

  Widget _infoValue(String value) {
    return _fieldBox(
      child: Text(
        value,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.roboto(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.hwSlate900,
        ),
      ),
    );
  }

  Widget _customerDropdown() {
    return Obx(() {
      final loading = controller.isLoadingCustomers.value;
      final items = controller.customers;
      final menuItems = <DropdownMenuItem<int>>[];
      final seen = <int>{};
      for (final c in items) {
        final id = c['id'] is int
            ? c['id'] as int
            : int.tryParse('${c['id']}');
        if (id == null || !seen.add(id)) continue;
        menuItems.add(DropdownMenuItem<int>(
          value: id,
          child: Text(
            '${c['name'] ?? ''}',
            style: GoogleFonts.roboto(color: Colors.black, fontSize: 13),
            overflow: TextOverflow.ellipsis,
          ),
        ));
      }
      final selectedCustomer =
          (_customerId != null && seen.contains(_customerId))
              ? _customerId
              : null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel('Customer'),
          _fieldBox(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
                value: selectedCustomer,
                hint: Text(
                  loading ? 'Loading customers...' : 'Select Customer',
                  style: GoogleFonts.roboto(
                    color: AppColors.hwSlate400,
                    fontSize: 13,
                  ),
                ),
                onChanged: loading
                    ? null
                    : (int? v) {
                        setState(() {
                          _customerId = v;
                          _equipmentId = null;
                        });
                        if (v != null) {
                          controller.fetchCustomerEquipments(context, v);
                        }
                      },
                items: menuItems,
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _equipmentDropdown() {
    return Obx(() {
      final loading = controller.isLoadingEquipments.value;
      final items = controller.customerEquipments;
      final disabled = _customerId == null;
      final menuItems = <DropdownMenuItem<int>>[];
      final seen = <int>{};
      for (final e in items) {
        final id = e['id'] is int
            ? e['id'] as int
            : int.tryParse('${e['id']}');
        if (id == null || !seen.add(id)) continue;
        menuItems.add(DropdownMenuItem<int>(
          value: id,
          child: Text(
            '${e['equipment'] ?? ''}'
            '${e['serial_no'] != null ? ' - ${e['serial_no']}' : ''}',
            style: GoogleFonts.roboto(color: Colors.black, fontSize: 13),
            overflow: TextOverflow.ellipsis,
          ),
        ));
      }
      final selectedEquipment =
          (_equipmentId != null && seen.contains(_equipmentId))
              ? _equipmentId
              : null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel('Equipment'),
          _fieldBox(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
                value: selectedEquipment,
                hint: Text(
                  disabled
                      ? 'Select customer first'
                      : loading
                          ? 'Loading equipment...'
                          : 'Select Equipment',
                  style: GoogleFonts.roboto(
                    color: AppColors.hwSlate400,
                    fontSize: 13,
                  ),
                ),
                onChanged: (disabled || loading)
                    ? null
                    : (int? v) {
                        setState(() => _equipmentId = v);
                        _loadBreakdowns();
                      },
                items: menuItems,
              ),
            ),
          ),
        ],
      );
    });
  }
}
