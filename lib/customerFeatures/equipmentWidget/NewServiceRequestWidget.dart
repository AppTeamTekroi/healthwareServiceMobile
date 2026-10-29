import 'dart:io';
import 'dart:ui';
import 'package:image/image.dart' as img;

// import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:multi_dropdown/multi_dropdown.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../ui/color/appColor.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/ResponseDialogBox.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../controller/equipment_controller.dart';
import '../controller/service_controller.dart';
import 'package:intl/intl.dart';

class NewServiceRequestWidget extends StatefulWidget {
  final bool fromEquipment;
  final bool newService;
  final bool enquiry;
  const NewServiceRequestWidget(
      {Key? key,
        this.newService = false,
        required this.fromEquipment,
        this.enquiry = false})
      : super(key: key);

  @override
  State<NewServiceRequestWidget> createState() => _AddAddressWidgetState();
}

class _AddAddressWidgetState extends State<NewServiceRequestWidget> {
  var cc;
  var error = false.obs;
  var errorText = ''.obs;
  // List<String> request_drop = <String>[
  //   'Select Service Type',
  //   'Book a Service',
  //   'PMS',
  //   'Enquiry',
  // ];
  final EquipmentController equipmentController =
  Get.find<EquipmentController>(); // ✅ Use Get.find()
  ServiceController serviceController = Get.put(ServiceController());

  Map<String, String> request_drop = {
    "1": "Book a Service",
    "2": "PMS",
    "3": "Enquiry",
  };
  void clear() {

    tellusissue = '';

    selectedValue = '';

    enquirydetail = '';

    selectedValue = '';

    _otherIssueController.clear();

    _remarksController.clear();

    _otherFaultController.clear();

    faultCategory = [];
  }

  void enquiryClear() {
    productCategory = null;
    hospitalValue = null;
    enquiryEquipment = null;
    enquiryRequest = null;
    _enquiryEquipOtherController.clear();
    _enquiryRequestOtherController.clear();
  }

  String requestType = '1';
  String? tellusissue = '1';

  String? enquirydetail;

  String? selectedValue = '2';
  String? equipmentId;
  String? customerId;
  String? bpCode;

  int? contracStatus;
  String? contract;
  int? Warrenty;
  File? _image;
  late DateTime _dateTime;
  bool _loading = true;

  String? warrentytill;
  String? contracttill;

  String? hospitalValue;
  String? productCategory;
  String? departValue;
  List<String> faultCategory = [];

  final List<String> faultCategories = const [
    'Main',
    'Ultrasound',
    'X-ray',
    'UIMS',
    'Table',
    'Accessory',
    'Others',
  ];

  String? enquiryEquipment;
  String? enquiryRequest;
  final TextEditingController _enquiryEquipOtherController =
  TextEditingController();
  final TextEditingController _enquiryRequestOtherController =
  TextEditingController();

  final List<String> enquiryEquipmentOptions = const [
    'ESWL',
    'ED',
    'Holmium LASER',
    'Thulium Fibre LASER',
    'Surgical Robot',
    'Others',
  ];
  final List<String> enquiryRequestOptions = const [
    'Brochure',
    'Technical datasheet',
    'Demo',
    'Make a visit',
    'Others',
  ];

  final List<String> serviceTypes = ['Low', 'Medium', 'High'];
  // Service date (yyyy-MM-dd)
  final TextEditingController _serviceDateController = TextEditingController();
  // "Specify the issue" — shown when Tell Us Issue == Others (tellusissue='3')
  final TextEditingController _otherIssueController = TextEditingController();
  // "Specify the fault" — shown when Fault Category == Others
  final TextEditingController _otherFaultController = TextEditingController();
  // Main remarks / fault description / enquiry body
  final TextEditingController _remarksController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // _check();
    if (equipmentController.filteredList.isNotEmpty) {
      var firstEntry = equipmentController.filteredList.first;
      equipmentId = firstEntry['id'].toString();
      contracStatus = firstEntry['contract_status'];
      contract = firstEntry['contract_end_date'];
      Warrenty = firstEntry['warranty_status'];
      customerId = firstEntry['customerId'];
      bpCode = firstEntry['bp_code'];
      warrentytill = firstEntry['expiry_of_warranty'];
      contracttill = firstEntry['bp_code'];
    }
    _serviceDateController.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (widget.enquiry == true) {
      requestType = '3';
      selectedValue = '';
      enquirydetail = '1';
    }
  }

  // bool? isNotToday;

  bool isSameDate(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  Future<void> _launchURL(url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception("Could not launch $url");
    }
  }

  // Future<void> _loadImage(ImageSource source) async {
  //   final XFile? photo = await _picker.pickImage(source: source);
  //   if (photo != null) {
  //     File original = File(photo.path);
  //     File compressed = await _compressImage(original);
  //
  //     setState(() {
  //       selectedFile = PlatformFile(
  //         name: photo.name,
  //         path: compressed.path,
  //         size: compressed.lengthSync(),
  //         bytes: compressed.readAsBytesSync(),
  //       );
  //       filePicked = true;
  //     });
  //   }
  // }


  void _check() {
    // DateTime? contractEndDate = widget.data['contract_end_date'] != null
    //     ? DateTime.tryParse(widget.data['contract_end_date'])
    //     : null;
    //
    // DateTime? expiryOfWarranty = widget.data['expiry_of_warranty'] != null
    //     ? DateTime.tryParse(widget.data['expiry_of_warranty'])
    //     : null;
    //
    // bool newIsNotToday = (contractEndDate != null &&
    //     !isSameDate(contractEndDate, DateTime.now())) ||
    //     (expiryOfWarranty != null &&
    //         !isSameDate(expiryOfWarranty, DateTime.now()));
    //
    // setState(() {
    //   isNotToday = newIsNotToday; // Ensure UI updates
    // });
  }

  final ImagePicker _picker = ImagePicker();
  File? selectedImage;
  bool isLoading = false;

  final MultiSelectController<String> _faultCategoryController =
  MultiSelectController<String>();

  // Currently ticked upcoming PMS schedule (single-select).
  int? _selectedPmsScheduleId;

  int? _asInt(dynamic v) {
    if (v is int) return v;
    return int.tryParse('${v ?? ''}');
  }

  Future<void> _loadPmsForCurrentEquipment() async {
    final eqId = _asInt(equipmentId);
    final custId = _asInt(customerId);
    _selectedPmsScheduleId = null;
    await Future.wait([
      serviceController.fetchUpcomingPms(
        context,
        customerId: custId,
        equipmentId: eqId,
      ),
      serviceController.loadPmsHistory(
        context,
        equipmentId: eqId,
      ),
    ]);
  }

  Widget _pmsChecklistSection(double height) {
    return Obx(() {
      final loading = serviceController.isLoadingPms.value;
      final upcoming = serviceController.pmsUpcomingList;
      final history = serviceController.pmsHistoryList;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: height * 0.01),
          Text(
            'Upcoming PMS',
            style: GoogleFonts.roboto(
                fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: loading
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Loading upcoming PMS…'),
                  )
                : upcoming.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          'No upcoming PMS scheduled for this equipment.',
                          style: GoogleFonts.roboto(
                              fontSize: 13,
                              color: Colors.grey.shade600),
                        ),
                      )
                    : Column(
                        children: List.generate(upcoming.length, (i) {
                          final pm =
                              Map<String, dynamic>.from(upcoming[i] as Map);
                          final pmId = _asInt(pm['id']) ?? -1;
                          final selected = _selectedPmsScheduleId == pmId;
                          final nextDate =
                              pm['next_service_date']?.toString() ?? '--';
                          final freq = pm['frequency_type']?.toString() ?? '';
                          return CheckboxListTile(
                            dense: true,
                            value: selected,
                            controlAffinity:
                                ListTileControlAffinity.leading,
                            activeColor: AppColors.primary,
                            contentPadding: EdgeInsets.zero,
                            onChanged: pmId < 0
                                ? null
                                : (v) {
                                    setState(() {
                                      // Single-select: tick replaces, untick
                                      // clears.
                                      _selectedPmsScheduleId =
                                          (v == true) ? pmId : null;
                                    });
                                  },
                            title: Text(
                              '${pm['equipment_name'] ?? pm['equipment'] ?? 'PMS'} — $nextDate',
                              style: GoogleFonts.roboto(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: freq.isEmpty
                                ? null
                                : Text(
                                    'Frequency: $freq',
                                    style: GoogleFonts.roboto(
                                      fontSize: 11,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                          );
                        }),
                      ),
          ),
          SizedBox(height: height * 0.015),
          Text(
            'Previous PMS',
            style: GoogleFonts.roboto(
                fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: history.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'No previous PMS records.',
                      style: GoogleFonts.roboto(
                          fontSize: 13, color: Colors.grey.shade600),
                    ),
                  )
                : Column(
                    children: List.generate(history.length, (i) {
                      final h = Map<String, dynamic>.from(history[i] as Map);
                      final status = h['service_status'];
                      final closed = status == 9 || status == 10;
                      final code = h['service_no_prefix']?.toString() ?? '--';
                      final date = h['service_date']?.toString() ?? '--';
                      return ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 0),
                        leading: Icon(
                          closed
                              ? Icons.check_circle
                              : Icons.history_toggle_off,
                          color: closed
                              ? AppColors.primary
                              : Colors.grey.shade600,
                          size: 20,
                        ),
                        title: Text(
                          '$code — $date',
                          style: GoogleFonts.roboto(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          closed ? 'Completed' : 'In progress',
                          style: GoogleFonts.roboto(
                            fontSize: 11,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      );
                    }),
                  ),
          ),
        ],
      );
    });
  }




  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    final keyboard = MediaQuery.of(context).viewInsets.bottom;
    final maxSheet = height * 0.9;
    return SafeArea(
      top: false,
      child: Container(
        width: width,
        constraints: BoxConstraints(
          maxHeight: (maxSheet - keyboard).clamp(height * 0.4, maxSheet),
        ),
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
                    "Service Request",
                    style: GoogleFonts.roboto(
                      fontSize: 17,
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (equipmentId != null && Warrenty == 1)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Under Warranty ',
                      style: CommonStyles.requestTextStyle(
                          color: AppColors.primary),
                    ),
                    Text(
                      'Warranty End date  - $warrentytill',
                      style:
                      CommonStyles.requestTextStyle(color: AppColors.black),
                    ),
                  ],
                ),
              if (equipmentId != null && Warrenty == 0 && contracStatus == 1)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$contract',
                          style: CommonStyles.requestTextStyle(
                              color: AppColors.primary),
                        ),
                        Text(
                          'contract End Date  - $contracttill',
                          style: CommonStyles.requestTextStyle(
                              color: AppColors.black),
                        ),
                      ],
                    ),
                    Text(
                      "Service Exclusions:",
                      style: GoogleFonts.roboto(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "1. Spare parts cost is not included.\n2. Damage due to misuse is not covered.",
                      style: GoogleFonts.roboto(
                        fontWeight: FontWeight.w400,
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                    SizedBox(height: 4),
                  ],
                ),
              SizedBox(
                height: 9,
              ),
              CommonWidget(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    icon: Icon(Icons.keyboard_arrow_down_outlined),
                    value: equipmentId,
                    hint: Text('Equipment'),
                    onChanged: (String? newValue) {
                      setState(() {
                        equipmentId = newValue;
                        var selectedEntry =
                        equipmentController.filteredList.firstWhere(
                              (entry) => entry['id'].toString() == newValue,
                          orElse: () => null, // Handle if not found
                        );

                        if (selectedEntry != null) {
                          contracStatus = selectedEntry['contract_status'];
                          contract = selectedEntry['type_of_contract'];
                          warrentytill = selectedEntry['expiry_of_warranty'];
                          contracttill = selectedEntry['contract_end_date'];
                          Warrenty = selectedEntry['warranty_status'];
                          customerId = selectedEntry['customerId'];
                          bpCode = selectedEntry['bp_code'];
                        }
                        print(equipmentId);
                      });
                      if (requestType == '2') {
                        _loadPmsForCurrentEquipment();
                      }
                    },
                    items: equipmentController.filteredList.map((entry) {
                      return DropdownMenuItem<String>(
                        value: entry['id'].toString(),
                        child: Text(
                          "${entry['equipment'].toString()} - ${entry['serial_no'].toString()}",
                          style: GoogleFonts.roboto(color: Colors.black
                            //equipmentId == null ? AppColors.text :
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),

              // if(equipmentId !=null && Warrenty == 0)
              //   Padding(
              //     padding: EdgeInsets.symmetric(vertical:  height*0.02),
              //     child: Row(
              //       mainAxisAlignment:
              //       MainAxisAlignment
              //           .spaceBetween,
              //       children: [
              //         Text(
              //           contract ?? '',style: CommonStyles.requestTextStyle(),),
              //         (contracStatus == 1)?
              //         SizedBox(
              //           height: 10,
              //           child: Switch(
              //             value:  true,
              //             onChanged: (bool value) {
              //               // Handle toggle action here
              //             },
              //             activeColor: AppColors.primary, // Color of the toggle when ON
              //             inactiveThumbColor: Colors.red.shade100, // Color of the toggle when OFF
              //             activeTrackColor: Color(0xFFEFF1F3), // Track color when ON
              //             inactiveTrackColor:  Color(0xFFEFF1F3),  // Track color when OFF
              //           ),
              //         ):Text(
              //           'NA',style: CommonStyles.requestTextStyle(),),
              //
              //
              //       ],
              //     ),
              //   ),

              SizedBox(height: height * 0.009),

              // Row(
              //   mainAxisAlignment:
              //   MainAxisAlignment
              //       .spaceBetween,
              //   children: [
              //     Text(
              //         'Warranty From',style: CommonStyles.requestTextStyle(),),
              //     Text(('' ??
              //         '- -')
              //         .toString() ??
              //         '- -'),
              //   ],
              // ),
              // SizedBox(height: height*0.009),

              // Row(
              //   mainAxisAlignment:
              //   MainAxisAlignment
              //       .spaceBetween,
              //   children: [
              //     Text(
              //       'Warranty Till',style: CommonStyles.requestTextStyle(),),
              //     Text((widget.data['expiry_of_warranty']??
              //         '- -')),
              //
              //   ],
              // ),
              // SizedBox(height: height*0.009),
              //
              // Row(
              //   mainAxisAlignment:
              //   MainAxisAlignment
              //       .spaceBetween,
              //   children: [
              //     Text(
              //       'AMC Till',style: CommonStyles.requestTextStyle(),),
              //     Text((widget.data['contract_end_date']??
              //         '- -')),
              //
              //   ],
              // ),
              // SizedBox(height: height*0.015),

              // Padding(
              // padding: const EdgeInsets.symmetric(vertical: 4.0),
              // child:
              // Wrap(
              // spacing: 20,
              // runSpacing: 10,
              // children: [
              //
              // buildRadioOption('1', 'Book a Service'),
              // buildRadioOption('2', 'PMS'),
              // buildRadioOption('3', 'Enquiry'),
              // ],
              // ),
              // ),
              if (requestType != '3')
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select Service Type',
                      style: GoogleFonts.roboto(
                          fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Wrap(
                          spacing: 20, // Space between radio groups
                          runSpacing: 10,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Radio<String>(
                                      value: '1',
                                      groupValue: requestType,
                                      activeColor: Colors.red,
                                      onChanged: (String? val) {
                                        setState(() {
                                          requestType = val!;
                                          print(requestType);
                                          clear();
                                          enquiryClear();
                                          tellusissue = '1';
                                        });
                                      },
                                    ),
                                    Text('Breakdown',
                                        style: GoogleFonts.roboto(
                                            fontSize: height * 0.017)),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Radio<String>(
                                      value: '2',
                                      groupValue: requestType,
                                      activeColor: Colors.red,
                                      onChanged: (String? val) {
                                        setState(() {
                                          requestType = val!;
                                          print(requestType);
                                          clear();
                                          enquiryClear();
                                        });
                                        _loadPmsForCurrentEquipment();
                                      },
                                    ),
                                    Text('Preventive Maintenance',
                                        style: GoogleFonts.roboto(
                                            fontSize: height * 0.017)),
                                  ],
                                ),

                              ],
                            ),
                          ]),
                    ),
                  ],
                ),

              // ── PMS checklist (upcoming + previous) ──
              if (requestType == '2')
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: _pmsChecklistSection(height),
                ),
// Helper widget
//               Radio<String>(
//                 value: value,
//
//                 groupValue: requestType,
//                 activeColor: Colors.red,
//                 onChanged: (String? val) {
//                   setState(() {
//                     requestType = val!;
//                     print(requestType);
//                     clear();
//                   });
//                 },
//               ),

              //  SizedBox(height: height * 0.015),

              if (requestType == '1')
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                          items: faultCategories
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
                            backgroundColor: AppColors.primary.withOpacity(0.1),
                            labelStyle:
                                GoogleFonts.roboto(color: AppColors.primary),
                            deleteIcon: const Icon(Icons.close, size: 16),
                          ),
                          dropdownItemDecoration: DropdownItemDecoration(
                            selectedIcon: Icon(Icons.check_box,
                                color: AppColors.primary),
                            disabledIcon: const Icon(
                                Icons.check_box_outline_blank,
                                color: Colors.grey),
                          ),
                          onSelectionChange: (selected) {
                            setState(() {
                              faultCategory = selected;
                              if (!faultCategory.contains('Others')) {
                                _otherFaultController.clear();
                              }
                            });
                          },
                        ),
                      ),
                    ),
                    if (faultCategory.contains('Others'))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: CommonWidget(
                          child: TextField(
                            controller: _otherFaultController,
                            style: TextStyle(
                              fontSize: height * 0.02,
                              color: Colors.black,
                            ),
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
                ),

              if (requestType == '1')
                Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: height * 0.015),
                    Text(
                      'Select Priority Level',
                      style: GoogleFonts.roboto(
                          fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Row(
                        children: [
                          Row(
                            children: [
                              Radio<String>(
                                value: '1',
                                groupValue: selectedValue,
                                activeColor: Colors.red,
                                onChanged: (String? value) {
                                  setState(() {
                                    selectedValue = value!;
                                  });
                                },
                              ),
                              Text('Low', style: GoogleFonts.roboto()),
                            ],
                          ),
                          SizedBox(width: 16),
                          Row(
                            children: [
                              Radio<String>(
                                value: '2',
                                groupValue: selectedValue,
                                activeColor: Colors.red,
                                onChanged: (String? value) {
                                  setState(() {
                                    selectedValue = value!;
                                  });
                                },
                              ),
                              Text('Medium', style: GoogleFonts.roboto()),
                            ],
                          ),
                          SizedBox(width: 16),
                          Row(
                            children: [
                              Radio<String>(
                                value: '3',
                                groupValue: selectedValue,
                                activeColor: Colors.red,
                                onChanged: (String? value) {
                                  setState(() {
                                    selectedValue = value!;
                                  });
                                },
                              ),
                              Text('High', style: GoogleFonts.roboto()),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              if (requestType == '3')
                Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enquiry For',
                      style: GoogleFonts.roboto(
                          fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    Wrap(
                      spacing: 20,
                      runSpacing: 0,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Radio<String>(
                              value: '1',
                              groupValue: enquirydetail,
                              activeColor: Colors.red,
                              onChanged: (String? value) {
                                setState(() {
                                  enquirydetail = value!;
                                  enquiryClear();
                                });
                              },
                            ),
                            Text('Equipment', style: GoogleFonts.roboto()),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Radio<String>(
                              value: '2',
                              groupValue: enquirydetail,
                              activeColor: Colors.red,
                              onChanged: (String? value) {
                                setState(() {
                                  enquirydetail = value!;
                                  enquiryClear();
                                });
                              },
                            ),
                            Text('Consumables', style: GoogleFonts.roboto()),
                          ],
                        ),
                      ],
                    )
                  ],
                ),

              if (requestType == '3' && enquirydetail == '1')
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: CommonWidget(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            icon: const Icon(
                                Icons.keyboard_arrow_down_outlined),
                            value: enquiryEquipment,
                            hint: const Text('Select Equipment'),
                            onChanged: (String? newValue) {
                              setState(() {
                                enquiryEquipment = newValue;
                                if (enquiryEquipment != 'Others') {
                                  _enquiryEquipOtherController.clear();
                                }
                              });
                            },
                            items: enquiryEquipmentOptions.map((entry) {
                              return DropdownMenuItem<String>(
                                value: entry,
                                child: Text(
                                  entry,
                                  style: GoogleFonts.roboto(
                                      color: Colors.black),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                    if (enquiryEquipment == 'Others')
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: CommonWidget(
                          child: TextField(
                            controller: _enquiryEquipOtherController,
                            style: TextStyle(
                              fontSize: height * 0.02,
                              color: Colors.black,
                            ),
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
                            icon: const Icon(
                                Icons.keyboard_arrow_down_outlined),
                            value: enquiryRequest,
                            hint: const Text('Request Type'),
                            onChanged: (String? newValue) {
                              setState(() {
                                enquiryRequest = newValue;
                                if (enquiryRequest != 'Others') {
                                  _enquiryRequestOtherController.clear();
                                }
                              });
                            },
                            items: enquiryRequestOptions.map((entry) {
                              return DropdownMenuItem<String>(
                                value: entry,
                                child: Text(
                                  entry,
                                  style: GoogleFonts.roboto(
                                      color: Colors.black),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                    if (enquiryRequest == 'Others')
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child: CommonWidget(
                          child: TextField(
                            controller: _enquiryRequestOtherController,
                            style: TextStyle(
                              fontSize: height * 0.02,
                              color: Colors.black,
                            ),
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
                ),

              // if (requestType == '3' && enquirydetail == '2')
              //   Padding(
              //     padding: const EdgeInsets.symmetric(vertical: 8.0),
              //     child: Container(
              //       width: width,
              //       // height: height * 0.075,
              //       padding: EdgeInsets.symmetric(horizontal: 10),
              //       decoration: BoxDecoration(
              //         border: Border.all(color: Colors.grey),
              //         borderRadius: BorderRadius.circular(25),
              //       ),
              //       child: TextField(
              //         maxLines: null,
              //         controller: _ConsumableController,
              //         style: TextStyle(
              //           fontSize: height * 0.02,
              //           color: Colors.black,
              //         ),
              //         decoration: InputDecoration(
              //           border: InputBorder.none,
              //           hintText: 'Specify the Consumable ',
              //           hintStyle: TextStyle(
              //             color: AppColors.container,
              //             fontSize: Get.height * 0.018,
              //             fontWeight: FontWeight.w500,
              //           ),
              //           //  padding: EdgeInsets.all(12),
              //         ),
              //       ),
              //     ),
              //   ),

              if (requestType != "3" && requestType != "4")
                CommonWidget(
                  child: TextFormField(
                    controller: _serviceDateController,
                    style: TextStyle(
                      fontSize: height * 0.02,
                      color: Colors.black,
                    ),
                    decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Service Date',
                        hintStyle: TextStyle(
                          color: Colors.grey.withOpacity(0.8),
                          fontSize: Get.height * 0.018,
                          fontWeight: FontWeight.w500,
                        ),
                        suffixIcon: Icon(Icons.calendar_month_outlined)
                      //  padding: EdgeInsets.all(12),
                    ),
                    readOnly: true,
                    onTap: () async {
                      // Pick the date when the user taps the field
                      if (requestType != '1') {
                        DateTime? pickedDate = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            // .add(Duration(
                            //     days:
                            //         8
                            //          )
                            // ), // Default 8 days forward
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(Duration(days: 14)));

                        if (pickedDate != null) {
                          // If the user picks a date, format and update the controller text and validTillDate
                          String formattedDate =
                              "${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}";
                          setState(() {
                            _serviceDateController.text =
                                formattedDate; // Update the date in the field
                          });
                        }
                      }
                    },
                  ),
                ),

              SizedBox(height: height * 0.015),

              Text(
                requestType == "3"
                    ? "Enquiry"
                    : 'Remarks',
                style: GoogleFonts.roboto(
                    fontSize: 16, fontWeight: FontWeight.w500),
              ),
              SizedBox(height: height * 0.01),

              Container(
                width: width,
                height: height * 0.095,
                //requestType == "3" ? height * 0.2 :
                padding: EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: TextField(
                  controller: _remarksController,
                  style: TextStyle(
                    fontSize: height * 0.02,
                    color: Colors.black,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: requestType == "3"
                        ? 'Write Enquiry'
                        : requestType == "1"
                        ? 'Describe the fault'
                        : 'remarks',
                    hintStyle: TextStyle(
                      color: AppColors.container,
                      fontSize: Get.height * 0.018,
                      fontWeight: FontWeight.w500,
                    ),
                    //  padding: EdgeInsets.all(12),
                  ),
                  maxLines: 10,
                ),
              ),
              Obx(() => (error.value)
                  ? Text(
                errorText.value,
                style: CommonStyles.requestTextStyle(
                    color: AppColors.primary),
              )
                  : SizedBox.shrink()),
              if (requestType == '1')
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12.0),
                  child: PopupMenuButton<String>(
                    enabled: !isLoading,
                    position: PopupMenuPosition.under,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    onSelected: (value) async {
                      setState(() => isLoading = true);
                      final source = value == 'gallery'
                          ? ImageSource.gallery
                          : ImageSource.camera;
                      final image =
                          await _picker.pickImage(source: source);
                      if (image != null) {
                        final original = File(image.path);
                        final compressed = await _compressImage(original);
                        setState(() => selectedImage = compressed);
                      }
                      setState(() => isLoading = false);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'gallery',
                        child: Row(
                          children: [
                            Icon(Icons.photo_library_outlined),
                            SizedBox(width: 10),
                            Text('Choose from Gallery'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'camera',
                        child: Row(
                          children: [
                            Icon(Icons.camera_alt_outlined),
                            SizedBox(width: 10),
                            Text('Take a Photo'),
                          ],
                        ),
                      ),
                    ],
                    child: selectedImage == null
                        ? DottedUploadCard(
                            isLoading: isLoading,
                            height: height,
                          )
                        : SelectedImagePreview(
                            file: selectedImage!,
                            onRemove: () =>
                                setState(() => selectedImage = null),
                          ),
                  ),
                ),

              // SizedBox(height: height * 0.01),
              //  (isNotToday != true) ?
              Container(
                height: 90,
                decoration: const BoxDecoration(
                  color: Colors.white,
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 0.0),
                    child: ButtonBS(
                      title: 'Submit',
                      textColor: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      width: width * 0.8,
                      height: height * 0.055,
                      // width: width * 0.39,
                      // height: height * 0.04,
                      padding: 5.0,
                      backgroundColor: AppColors.primary,
                      borderRadius: 25,
                      // suffixIcon: Icons.arrow_forward_ios,
                      // suffixIconColor: Colors.white,
                      // suffixIconSize: 18,
                      // prefixIconSize: 0,
                      // separateSuffixIcon: 5,
                      onPressed: () async {
                        // Image is only required for Breakdown (requestType=='1');
                        // PMS and Enquiry don't show the upload widget.
                        final imageRequired = requestType == '1';
                        if (requestType.isEmpty ||
                            equipmentId == null ||
                            _remarksController.text.isEmpty ||
                            (imageRequired && selectedImage == null)) {
                          error.value = true;
                          errorText.value =
                          "Need all the fields to place a service request";
                        } else if (requestType == '2' &&
                            _selectedPmsScheduleId == null) {
                          error.value = true;
                          errorText.value =
                              "Please select a PMS schedule to book";
                        } else if (requestType == '1' &&
                            faultCategory.isEmpty) {
                          error.value = true;
                          errorText.value = "Please select a Fault Category";
                        } else if (requestType == '1' &&
                            faultCategory.contains('Others') &&
                            _otherFaultController.text.trim().isEmpty) {
                          error.value = true;
                          errorText.value =
                              "Please specify the fault for Others";
                        } else if (requestType == '3' &&
                            (enquirydetail == null ||
                                enquirydetail!.isEmpty)) {
                          error.value = true;
                          errorText.value =
                          "Please choose Equipment or Consumables";
                        } else if (requestType == '3' &&
                            enquirydetail == '1' &&
                            (enquiryEquipment == null ||
                                enquiryRequest == null)) {
                          error.value = true;
                          errorText.value =
                          "Please select equipment and request type";
                        } else if (requestType == '3' &&
                            enquirydetail == '1' &&
                            enquiryEquipment == 'Others' &&
                            _enquiryEquipOtherController.text
                                .trim()
                                .isEmpty) {
                          error.value = true;
                          errorText.value = "Please specify the equipment";
                        } else if (requestType == '3' &&
                            enquirydetail == '1' &&
                            enquiryRequest == 'Others' &&
                            _enquiryRequestOtherController.text
                                .trim()
                                .isEmpty) {
                          error.value = true;
                          errorText.value = "Please specify the request";
                        } else if (requestType != '3' &&
                            requestType != '4' &&
                            _serviceDateController.text.isEmpty) {
                          error.value = true; // ✅ Use '=' instead of '=='
                          errorText.value = "Required Service Date";
                        } else {
                          final isBreakdown = requestType == '1';
                          final isEnquiry = requestType == '3';
                          final isPms = requestType == '2';
                          final body = {
                            "customerId": customerId,
                            "equipmentId": equipmentId,
                            "service_type": requestType,
                            if (isPms && _selectedPmsScheduleId != null)
                              "pms_schedule_id": _selectedPmsScheduleId,
                            "priority": selectedValue == '1'
                                ? 'Low'
                                : selectedValue == '2'
                                    ? 'Medium'
                                    : selectedValue == '3'
                                        ? 'High'
                                        : null,
                            "service_date": isEnquiry
                                ? ''
                                : _serviceDateController.text,
                            "remarks": _remarksController.text,

                            // Breakdown-only
                            "book_type": isBreakdown ? tellusissue : '',
                            "book_field": isBreakdown
                                ? _otherIssueController.text
                                : '',
                            "fault_category": isBreakdown
                                ? faultCategory.join(',')
                                : '',
                            "fault_category_others": isBreakdown
                                ? _otherFaultController.text.trim()
                                : '',

                            // Enquiry-only
                            "enquiry_type": isEnquiry ? enquirydetail : '',
                            "enquiry_equipment":
                                isEnquiry ? (enquiryEquipment ?? '') : '',
                            "enquiry_equipment_other": isEnquiry
                                ? _enquiryEquipOtherController.text
                                : '',
                            "enquiry_request":
                                isEnquiry ? (enquiryRequest ?? '') : '',
                            "enquiry_request_other": isEnquiry
                                ? _enquiryRequestOtherController.text
                                : '',
                          };

                          print(body);

                          try {
                            equipmentController.isLoading3.value == true;
                            LoadingOverlay.show(
                                "Please don't click back while updating");
                            final response =
                            await equipmentController.storeServiceRequest(
                                context,
                                body,selectedImage
                            );
                            if (response.isNotEmpty) {
                              if (response['success'] == true) {
                                equipmentController.isLoading3.value == false;
                                LoadingOverlay.hide();
                                Get.back();

                                CommonStyles.showSnackbar(
                                    status: response['success'],
                                    message: response['message']);
                                serviceController.serviceList(context);
                              } else {
                                Get.back();

                                // CommonStyles.showSnackbar(status: response['success'],
                                //     message: response['message'] ?? "Something went wrong");
                                equipmentController.isLoading3.value == false;
                                LoadingOverlay.hide();
                                error.value = true;
                                errorText.value = response['message'] ??
                                    "Something went wrong";
                              }
                            } else {
                              Get.back();

                              CommonStyles.showSnackbar(
                                  status: false,
                                  message: "Something went wrong");
                              equipmentController.isLoading3.value == false;
                              LoadingOverlay.hide();
                            }
                          } catch (e) {
                            Get.back();

                            CommonStyles.showSnackbar(
                                status: false, message: "Something went wrong");

                            equipmentController.isLoading3.value == false;
                            LoadingOverlay.hide();
                          }
                        }
                      },
                    ),
                  ),
                ),
              )
              //   :Text('Kindly Book your Service At Service Screen')
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget buildRadioOption(String value, String label) {
    final w = MediaQuery.of(context).size.width;
    final h = MediaQuery.of(context).size.height;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<String>(
          value: value,
          groupValue: requestType,
          activeColor: Colors.red,
          onChanged: (String? val) {
            setState(() {
              requestType = val!;
              print(requestType);
              clear();
            });
          },
        ),
        Text(
          label,
          style: GoogleFonts.roboto(fontSize: h * 0.015),
        ),
      ],
    );
  }

  Future<File> _compressImage(File file) async {
    try {
      print("Original Image Size: ${file.lengthSync() / 1024} KB");
      final imageBytes = await file.readAsBytes();
      img.Image? image = img.decodeImage(imageBytes);

      if (image == null) {
        throw Exception("Failed to decode image");
      }

      // Resize the image (optional)
      img.Image resizedImage = img.copyResize(image,
          width: 800); // Reduce width, maintain aspect ratio

      // Compress image
      final compressedBytes =
      img.encodeJpg(resizedImage, quality: 200); // Reduce quality

      // Save to a temporary file
      final tempDir = Directory.systemTemp;
      final tempFile = File('${tempDir.path}/compressed_image.jpg');
      await tempFile.writeAsBytes(compressedBytes);

      print("Compressed Image Size: ${tempFile.lengthSync() / 1024} KB");

      return tempFile;
    } catch (e) {
      print("Error compressing image: $e");
      return file; // Return the original if compression fails
    }
  }
}

class DottedUploadCard extends StatelessWidget {
  final bool isLoading;
  final double height;
  const DottedUploadCard(
      {Key? key, required this.isLoading, required this.height})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(
        color: AppColors.primary.withOpacity(0.55),
        radius: 14,
        dash: 6,
        gap: 4,
        strokeWidth: 1.2,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.cloud_upload_outlined,
                color: AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Upload Issue Image',
                    style: GoogleFonts.roboto(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tap to take a photo or pick from gallery',
                    style: GoogleFonts.roboto(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            if (isLoading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(Icons.add_a_photo_outlined,
                  color: AppColors.primary, size: 20),
          ],
        ),
      ),
    );
  }
}

class SelectedImagePreview extends StatelessWidget {
  final File file;
  final VoidCallback onRemove;
  const SelectedImagePreview(
      {Key? key, required this.file, required this.onRemove})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.file(
              file,
              width: 52,
              height: 52,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  file.path.split('/').last,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.roboto(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${(file.lengthSync() / 1024).toStringAsFixed(1)} KB · Tap to change',
                  style: GoogleFonts.roboto(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: const Icon(Icons.close, size: 18),
            tooltip: 'Remove',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
        ],
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double dash;
  final double gap;
  final double strokeWidth;
  _DashedBorderPainter({
    required this.color,
    required this.radius,
    required this.dash,
    required this.gap,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final metrics = path.computeMetrics();
    for (final m in metrics) {
      double distance = 0;
      while (distance < m.length) {
        final next = distance + dash;
        canvas.drawPath(
          m.extractPath(distance, next.clamp(0, m.length)),
          paint,
        );
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.dash != dash ||
      old.gap != gap ||
      old.strokeWidth != strokeWidth;
}
