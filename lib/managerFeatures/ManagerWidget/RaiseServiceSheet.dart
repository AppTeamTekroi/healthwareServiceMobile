import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:multi_dropdown/multi_dropdown.dart';

import '../../ui/Buttons/button.dart';
import '../../ui/color/appColor.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../ManagerController/managerService_controller.dart';

class RaiseServiceSheet extends StatefulWidget {
  final int? prefillCustomerId;
  final int? prefillEquipmentId;
  final String? prefillType;
  const RaiseServiceSheet({
    Key? key,
    this.prefillCustomerId,
    this.prefillEquipmentId,
    this.prefillType,
  }) : super(key: key);

  @override
  State<RaiseServiceSheet> createState() => _RaiseServiceSheetState();
}

class _RaiseServiceSheetState extends State<RaiseServiceSheet> {
  final ManagerServiceController controller =
      Get.put(ManagerServiceController());

  int? _customerId;
  int? _equipmentId;
  late String _requestType;
  String? _tellusissue = '1';
  String? _enquirydetail;
  String? _priority = '2';
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _issueController = TextEditingController();
  final TextEditingController _enquiryEquipOtherController =
      TextEditingController();
  final TextEditingController _enquiryRequestOtherController =
      TextEditingController();

  List<String> _faultCategory = [];
  String? _enquiryEquipment;
  String? _enquiryRequest;

  final MultiSelectController<String> _faultCategoryController =
      MultiSelectController<String>();

  static const List<String> _faultCategories = [
    'Main',
    'Ultrasound',
    'X-ray',
    'UIMS',
    'Table',
    'Accessory',
    'Others',
  ];
  static const List<String> _enquiryEquipmentOptions = [
    'ESWL',
    'ED',
    'Holmium LASER',
    'Thulium Fibre LASER',
    'Surgical Robot',
    'Others',
  ];
  static const List<String> _enquiryRequestOptions = [
    'Brochure',
    'Technical datasheet',
    'Demo',
    'Make a visit',
    'Others',
  ];

  final error = false.obs;
  final errorText = ''.obs;

  void _clearConditionalState() {
    _tellusissue = '1';
    _enquirydetail = null;
    _issueController.clear();
    _enquiryEquipOtherController.clear();
    _enquiryRequestOtherController.clear();
    _faultCategory = [];
    _enquiryEquipment = null;
    _enquiryRequest = null;
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _dateController.text =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    _requestType = widget.prefillType ?? '1';
    _customerId = widget.prefillCustomerId;
    _equipmentId = widget.prefillEquipmentId;
    controller.fetchCustomers(context);
    if (_customerId != null) {
      controller.fetchCustomerEquipments(context, _customerId!);
    }
  }

  @override
  void dispose() {
    _remarksController.dispose();
    _dateController.dispose();
    _issueController.dispose();
    _enquiryEquipOtherController.dispose();
    _enquiryRequestOtherController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 14)),
    );
    if (picked != null) {
      final formatted =
          "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      setState(() => _dateController.text = formatted);
    }
  }

  Future<void> _submit() async {
    if (_customerId == null) {
      error.value = true;
      errorText.value = 'Please select a customer';
      return;
    }
    if (_equipmentId == null) {
      error.value = true;
      errorText.value = 'Please select equipment';
      return;
    }
    if (_requestType == '1' &&
        _tellusissue == '1' &&
        _faultCategory.isEmpty) {
      error.value = true;
      errorText.value = 'Please select a Fault Category';
      return;
    }
    if (_requestType == '1' &&
        _tellusissue == '1' &&
        _faultCategory.contains('Others') &&
        _issueController.text.trim().isEmpty) {
      error.value = true;
      errorText.value = 'Please specify the fault for Others';
      return;
    }
    if (_requestType == '1' &&
        _tellusissue == '3' &&
        _issueController.text.trim().isEmpty) {
      error.value = true;
      errorText.value = 'Please specify the issue';
      return;
    }
    if (_requestType == '3' &&
        (_enquirydetail == null || _enquirydetail!.isEmpty)) {
      error.value = true;
      errorText.value = 'Please choose Equipment or Consumables';
      return;
    }
    if (_requestType == '3' &&
        _enquirydetail == '1' &&
        (_enquiryEquipment == null || _enquiryRequest == null)) {
      error.value = true;
      errorText.value = 'Please select equipment and request type';
      return;
    }
    if (_requestType == '3' &&
        _enquirydetail == '1' &&
        _enquiryEquipment == 'Others' &&
        _enquiryEquipOtherController.text.trim().isEmpty) {
      error.value = true;
      errorText.value = 'Please specify the equipment';
      return;
    }
    if (_requestType == '3' &&
        _enquirydetail == '1' &&
        _enquiryRequest == 'Others' &&
        _enquiryRequestOtherController.text.trim().isEmpty) {
      error.value = true;
      errorText.value = 'Please specify the request';
      return;
    }
    if (_requestType != '3' && _dateController.text.isEmpty) {
      error.value = true;
      errorText.value = 'Required Service Date';
      return;
    }
    if (_remarksController.text.trim().isEmpty) {
      error.value = true;
      errorText.value = 'Please enter remarks';
      return;
    }

    final body = <String, dynamic>{
      'customerId': _customerId,
      'equipmentId': _equipmentId,
      'service_type': _requestType,
      'service_date': _dateController.text,
      'priority': _priority == '1'
          ? 'Low'
          : _priority == '2'
              ? 'Medium'
              : _priority == '3'
                  ? 'High'
                  : null,
      'remarks': _remarksController.text.trim(),
      'book_type': _tellusissue,
      'book_field': _issueController.text,
      'enquiry_type': _enquirydetail,
      'enquiry_equipment': _enquiryEquipment,
      'enquiry_equipment_other': _enquiryEquipOtherController.text,
      'enquiry_request': _enquiryRequest,
      'enquiry_request_other': _enquiryRequestOtherController.text,
      'fault_category': _faultCategory.join(','),
    };

    try {
      LoadingOverlay.show("Please don't click back while updating");
      final response = await controller.raiseServiceRequest(context, body);
      LoadingOverlay.hide();
      final success = response['success'] == true;
      if (success) {
        if (mounted) Navigator.of(context).pop(true);
        CommonStyles.showSnackbar(
          status: true,
          message: response['message']?.toString() ?? 'Service request raised',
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

    return Container(
      width: width,
      height: height * 0.69,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(22),
          topRight: Radius.circular(22),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6.0),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              Center(
                child: Container(
                  height: 3,
                  width: 80,
                  decoration: BoxDecoration(
                    color: Colors.grey,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 11.0),
                child: Center(
                  child: Text(
                    'Raise Service Request',
                    style: GoogleFonts.roboto(
                      fontSize: 17,
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              // Customer dropdown
              Obx(() {
                final loading = controller.isLoadingCustomers.value;
                final items = controller.customers;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: CommonWidget(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        isExpanded: true,
                        icon: const Icon(Icons.keyboard_arrow_down_outlined),
                        value: _customerId,
                        hint: Text(loading
                            ? 'Loading customers...'
                            : 'Select Customer'),
                        onChanged: loading
                            ? null
                            : (int? v) {
                                setState(() {
                                  _customerId = v;
                                  _equipmentId = null;
                                });
                                if (v != null) {
                                  controller.fetchCustomerEquipments(
                                      context, v);
                                }
                              },
                        items: items.map<DropdownMenuItem<int>>((c) {
                          final id = c['id'] is int
                              ? c['id'] as int
                              : int.tryParse('${c['id']}');
                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(
                              '${c['name'] ?? ''}',
                              style: GoogleFonts.roboto(color: Colors.black),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                );
              }),

              // Equipment dropdown
              Obx(() {
                final loading = controller.isLoadingEquipments.value;
                final items = controller.customerEquipments;
                final disabled = _customerId == null;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: CommonWidget(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        isExpanded: true,
                        icon: const Icon(Icons.keyboard_arrow_down_outlined),
                        value: _equipmentId,
                        hint: Text(disabled
                            ? 'Select customer first'
                            : loading
                                ? 'Loading equipment...'
                                : 'Select Equipment'),
                        onChanged: (disabled || loading)
                            ? null
                            : (int? v) => setState(() => _equipmentId = v),
                        items: items.map<DropdownMenuItem<int>>((e) {
                          final id = e['id'] is int
                              ? e['id'] as int
                              : int.tryParse('${e['id']}');
                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(
                              '${e['equipment'] ?? ''}'
                              '${e['serial_no'] != null ? ' - ${e['serial_no']}' : ''}',
                              style: GoogleFonts.roboto(color: Colors.black),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                );
              }),

              SizedBox(height: height * 0.009),

              // Service Type radios
              Text(
                'Select Service Type',
                style:
                    GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Wrap(
                  spacing: 20,
                  runSpacing: 10,
                  children: [
                    _buildRequestRadio('1', 'Book a Service', height),
                    _buildRequestRadio('2', 'PMS', height),
                    _buildRequestRadio('3', 'Enquiry', height),
                  ],
                ),
              ),

              // Tell Us Issue (Book a Service)
              if (_requestType == '1') ...[
                Text(
                  'Tell Us Issue',
                  style: GoogleFonts.roboto(
                      fontSize: 16, fontWeight: FontWeight.w500),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Wrap(
                    spacing: 20,
                    runSpacing: 10,
                    children: [
                      _buildIssueRadio('1', 'BreakDown', height),
                      _buildIssueRadio('2', 'Functional Test', height),
                      _buildIssueRadio('3', 'Others', height),
                    ],
                  ),
                ),
              ],

              // Fault Category (BreakDown)
              if (_requestType == '1' && _tellusissue == '1') ...[
                SizedBox(height: height * 0.01),
                Text(
                  'Fault Category',
                  style: GoogleFonts.roboto(
                      fontSize: 16, fontWeight: FontWeight.w500),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: CommonWidget(
                    child: MultiDropdown<String>(
                      items: _faultCategories
                          .map((e) => DropdownItem<String>(label: e, value: e))
                          .toList(),
                      controller: _faultCategoryController,
                      searchEnabled: false,
                      fieldDecoration: const FieldDecoration(
                        hintText: 'Select Fault Category',
                        showClearIcon: false,
                        border: InputBorder.none
                      ),
                      dropdownDecoration: const DropdownDecoration(
                        marginTop: 4,
                        maxHeight: 280,
                      ),
                      chipDecoration: ChipDecoration(
                        backgroundColor: AppColors.primary.withOpacity(0.1),
                        labelStyle:
                            GoogleFonts.roboto(color: AppColors.primary),
                        deleteIcon: const Icon(Icons.close, size: 16),
                      ),
                      dropdownItemDecoration: DropdownItemDecoration(
                        selectedIcon:
                            Icon(Icons.check_box, color: AppColors.primary),
                        disabledIcon: const Icon(Icons.check_box_outline_blank,
                            color: Colors.grey),
                      ),
                      onSelectionChange: (selected) {
                        setState(() {
                          _faultCategory = selected;
                          if (!_faultCategory.contains('Others')) {
                            _issueController.clear();
                          }
                        });
                      },
                    ),
                  ),
                ),
                if (_faultCategory.contains('Others'))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: CommonWidget(
                      child: TextField(
                        controller: _issueController,
                        style: TextStyle(
                            fontSize: height * 0.02, color: Colors.black),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Specify the fault',
                          hintStyle: TextStyle(
                            color: AppColors.container,
                            fontSize: Get.height * 0.018,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],

              // Specify issue (Others under Tell Us Issue)
              if (_requestType == '1' && _tellusissue == '3')
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: CommonWidget(
                    child: TextField(
                      controller: _issueController,
                      style: TextStyle(
                          fontSize: height * 0.02, color: Colors.black),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Specify the issue',
                        hintStyle: TextStyle(
                          color: AppColors.container,
                          fontSize: Get.height * 0.018,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),

              // Enquiry For radios
              if (_requestType == '3') ...[
                Text(
                  'Enquiry For',
                  style: GoogleFonts.roboto(
                      fontSize: 16, fontWeight: FontWeight.w500),
                ),
                Wrap(
                  spacing: 20,
                  children: [
                    _buildEnquiryRadio('1', 'Equipment'),
                    _buildEnquiryRadio('2', 'Consumables'),
                  ],
                ),
              ],

              // Enquiry → Equipment fields
              if (_requestType == '3' && _enquirydetail == '1') ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: CommonWidget(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        icon: const Icon(Icons.keyboard_arrow_down_outlined),
                        value: _enquiryEquipment,
                        hint: const Text('Select Equipment'),
                        onChanged: (String? v) {
                          setState(() {
                            _enquiryEquipment = v;
                            if (v != 'Others') {
                              _enquiryEquipOtherController.clear();
                            }
                          });
                        },
                        items: _enquiryEquipmentOptions
                            .map((e) => DropdownMenuItem<String>(
                                  value: e,
                                  child: Text(e,
                                      style: GoogleFonts.roboto(
                                          color: Colors.black)),
                                ))
                            .toList(),
                      ),
                    ),
                  ),
                ),
                if (_enquiryEquipment == 'Others')
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: CommonWidget(
                      child: TextField(
                        controller: _enquiryEquipOtherController,
                        style: TextStyle(
                            fontSize: height * 0.02, color: Colors.black),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Specify the equipment',
                          hintStyle: TextStyle(
                            color: AppColors.container,
                            fontSize: Get.height * 0.018,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: CommonWidget(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        icon: const Icon(Icons.keyboard_arrow_down_outlined),
                        value: _enquiryRequest,
                        hint: const Text('Request Type'),
                        onChanged: (String? v) {
                          setState(() {
                            _enquiryRequest = v;
                            if (v != 'Others') {
                              _enquiryRequestOtherController.clear();
                            }
                          });
                        },
                        items: _enquiryRequestOptions
                            .map((e) => DropdownMenuItem<String>(
                                  value: e,
                                  child: Text(e,
                                      style: GoogleFonts.roboto(
                                          color: Colors.black)),
                                ))
                            .toList(),
                      ),
                    ),
                  ),
                ),
                if (_enquiryRequest == 'Others')
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: CommonWidget(
                      child: TextField(
                        controller: _enquiryRequestOtherController,
                        style: TextStyle(
                            fontSize: height * 0.02, color: Colors.black),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Specify the request',
                          hintStyle: TextStyle(
                            color: AppColors.container,
                            fontSize: Get.height * 0.018,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],

              // Priority radios (Book a Service only)
              if (_requestType == '1') ...[
                SizedBox(height: height * 0.005),
                Text(
                  'Select Priority Level',
                  style: GoogleFonts.roboto(
                      fontSize: 16, fontWeight: FontWeight.w500),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Row(
                    children: [
                      _buildPriorityRadio('1', 'Low'),
                      const SizedBox(width: 16),
                      _buildPriorityRadio('2', 'Medium'),
                      const SizedBox(width: 16),
                      _buildPriorityRadio('3', 'High'),
                    ],
                  ),
                ),
              ],

              // Service Date
              if (_requestType != '3')
                CommonWidget(
                  child: TextFormField(
                    controller: _dateController,
                  style: TextStyle(fontSize: height * 0.02, color: Colors.black),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Service Date',
                    hintStyle: TextStyle(
                      color: Colors.grey.withOpacity(0.8),
                      fontSize: Get.height * 0.018,
                      fontWeight: FontWeight.w500,
                    ),
                    suffixIcon: const Icon(Icons.calendar_month_outlined),
                  ),
                  readOnly: true,
                  onTap: _pickDate,
                ),
              ),

              SizedBox(height: height * 0.015),

              Text(
                _requestType == '3'
                    ? 'Enquiry'
                    : _requestType == '2'
                        ? 'Remarks'
                        : 'Fault Description',
                style:
                    GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              SizedBox(height: height * 0.01),

              Container(
                width: width,
                height: height * 0.095,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: TextField(
                  controller: _remarksController,
                  style:
                      TextStyle(fontSize: height * 0.02, color: Colors.black),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: _requestType == '3'
                        ? 'Write Enquiry'
                        : _requestType == '1'
                            ? 'Describe the fault'
                            : 'remarks',
                    hintStyle: TextStyle(
                      color: AppColors.container,
                      fontSize: Get.height * 0.018,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  maxLines: 10,
                ),
              ),

              Obx(() => error.value
                  ? Padding(
                      padding: const EdgeInsets.only(top: 6.0),
                      child: Text(
                        errorText.value,
                        style: CommonStyles.requestTextStyle(
                            color: AppColors.primary),
                      ),
                    )
                  : const SizedBox.shrink()),

              Container(
                height: 90,
                decoration: const BoxDecoration(color: Colors.white),
                child: Center(
                  child: Obx(() {
                    final loading = controller.isRaisingRequest.value;
                    return ButtonBS(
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
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRequestRadio(String value, String label, double height) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: value,
          groupValue: _requestType,
          activeColor: Colors.red,
          onChanged: (v) => setState(() {
            _requestType = v!;
            _clearConditionalState();
            if (_requestType == '3') {
              _enquirydetail = '1';
            }
          }),
        ),
        Text(label, style: GoogleFonts.roboto(fontSize: height * 0.017)),
      ],
    );
  }

  Widget _buildIssueRadio(String value, String label, double height) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: value,
          groupValue: _tellusissue,
          activeColor: Colors.red,
          onChanged: (v) => setState(() => _tellusissue = v),
        ),
        Text(label, style: GoogleFonts.roboto(fontSize: height * 0.016)),
      ],
    );
  }

  Widget _buildEnquiryRadio(String value, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: value,
          groupValue: _enquirydetail,
          activeColor: Colors.red,
          onChanged: (v) => setState(() {
            _enquirydetail = v;
            _enquiryEquipment = null;
            _enquiryRequest = null;
            _enquiryEquipOtherController.clear();
            _enquiryRequestOtherController.clear();
          }),
        ),
        Text(label, style: GoogleFonts.roboto()),
      ],
    );
  }

  Widget _buildPriorityRadio(String value, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: value,
          groupValue: _priority,
          activeColor: Colors.red,
          onChanged: (v) => setState(() => _priority = v),
        ),
        Text(label, style: GoogleFonts.roboto()),
      ],
    );
  }
}
