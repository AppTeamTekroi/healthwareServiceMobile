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
import '../../core/breakdown_master.dart';
import '../../core/logindetail.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/fault_menu_item.dart';
import '../../ui/ResponseDialogBox.dart';
import '../../ui/hw_safe.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../Screens/CustomerEnquiryScreen.dart';
import '../controller/equipment_controller.dart';
import '../controller/service_controller.dart';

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
    "1": "Breakdown",
    "2": "PMS",
    "3": "Enquiry",
  };
  void clear() {

    tellusissue = '';

    enquirydetail = '';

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

  String? equipmentId;
  int? customerId;
  String? bpCode;

  int? contracStatus;
  String? contract;
  int? Warrenty;
  File? _image;
  late DateTime _dateTime;
  bool _loading = true;

  String? warrentytill;
  String? warrantyStart;
  String? contracttill;
  String? totalWarranty;
  String? inclusions;
  String? exclusions;

  String? hospitalValue;
  String? productCategory;
  String? departValue;
  List<String> faultCategory = [];

  List<String> faultCategories = const [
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
    if (widget.enquiry == true) {
      requestType = '3';
      enquirydetail = '1';
      _loadEnquiryCustomer();
    } else {
      _bootstrapEquipment();
    }
  }

  Future<void> _loadEnquiryCustomer() async {
    final user = await LoginHelper.getUser();
    if (!mounted) return;
    final id = user['id'];
    setState(() {
      customerId = id is int ? id : int.tryParse('$id');
    });
  }

  Future<void> _bootstrapEquipment() async {
    if (equipmentController.filteredList.isEmpty) {
      await equipmentController.equipmentList();
    }
    if (!mounted) return;
    final options = _equipmentOptions;
    if (options.isNotEmpty) {
      setState(() => _applyEquipmentEntry(options.first));
      await _loadBreakdowns();
    }
  }

  Future<void> _loadBreakdowns() async {
    final eqId = int.tryParse('${equipmentId ?? ''}');
    final names = await fetchBreakdownNames(equipmentId: eqId);
    if (!mounted) return;
    setState(() {
      faultCategories = names;
      faultCategory = [];
      _otherFaultController.clear();
      _faultCategoryController = MultiSelectController<String>();
    });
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

  MultiSelectController<String> _faultCategoryController =
      MultiSelectController<String>();

  // Currently ticked upcoming PMS schedule (single-select).
  int? _selectedPmsScheduleId;

  int? _asInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    return int.tryParse('$v'.trim());
  }

  /// Supports legacy equipment rows and contract-centric API rows
  /// (`data[]` with nested `equipment`).
  Map<String, dynamic> _equipmentMap(dynamic entry) {
    if (entry is! Map) return <String, dynamic>{};
    final map = Map<String, dynamic>.from(entry);
    if (map['equipment'] is Map) {
      return Map<String, dynamic>.from(map['equipment'] as Map);
    }
    return map;
  }

  String? _equipmentPkOf(dynamic entry) {
    if (entry is! Map) return null;
    final eq = _equipmentMap(entry);
    final pk = entry['equipment_pk'] ?? eq['id'] ?? entry['id'];
    final s = '${pk ?? ''}'.trim();
    return s.isEmpty || s == 'null' ? null : s;
  }

  /// Dropdown label: equipment_id + name (e.g. "1001001 - ESWL").
  String _equipmentLabel(dynamic entry) {
    final eq = _equipmentMap(entry);
    final id = '${eq['equipment_id'] ?? entry['equipment_id'] ?? ''}'.trim();
    final name = '${eq['equipment'] ?? ''}'.trim();
    final serial = '${eq['serial_no'] ?? entry['serial_no'] ?? ''}'.trim();
    final model = '${eq['model'] ?? ''}'.trim();

    if (id.isNotEmpty &&
        name.isNotEmpty &&
        name != 'null' &&
        !name.startsWith('{')) {
      return '$id - $name';
    }
    if (name.isNotEmpty &&
        name != 'null' &&
        !name.startsWith('{') &&
        serial.isNotEmpty &&
        serial != 'null') {
      return '$name - $serial';
    }
    if (name.isNotEmpty && name != 'null' && !name.startsWith('{')) {
      return model.isNotEmpty ? '$name ($model)' : name;
    }
    if (id.isNotEmpty) return id;
    return 'Equipment';
  }

  /// Unique equipment options (multiple contracts may share one equipment).
  List<dynamic> get _equipmentOptions {
    final seen = <String>{};
    final out = <dynamic>[];
    for (final e in equipmentController.filteredList) {
      final pk = _equipmentPkOf(e);
      if (pk == null || seen.contains(pk)) continue;
      seen.add(pk);
      out.add(e);
    }
    return out;
  }

  bool _dateStillValid(dynamic raw) {
    if (raw == null) return false;
    final s = '$raw'.trim();
    if (s.isEmpty ||
        s.toLowerCase() == 'null' ||
        s.toLowerCase() == 'na' ||
        s == '-') {
      return false;
    }
    DateTime? d = DateTime.tryParse(s);
    if (d == null) {
      // dd-MM-yyyy / dd/MM/yyyy
      final parts = s.split(RegExp(r'[-/]'));
      if (parts.length == 3) {
        final a = int.tryParse(parts[0]);
        final b = int.tryParse(parts[1]);
        final c = int.tryParse(parts[2]);
        if (a != null && b != null && c != null) {
          if (parts[0].length == 4) {
            d = DateTime(a, b, c);
          } else {
            d = DateTime(c, b, a);
          }
        }
      }
    }
    if (d == null) return false;
    final today = DateTime.now();
    final endDay = DateTime(d.year, d.month, d.day);
    final todayDay = DateTime(today.year, today.month, today.day);
    return !endDay.isBefore(todayDay);
  }

  String? _cleanText(dynamic raw) {
    final s = '${raw ?? ''}'.trim();
    if (s.isEmpty ||
        s.toLowerCase() == 'null' ||
        s.toLowerCase() == 'na' ||
        s == '-') {
      return null;
    }
    return s;
  }

  void _applyEquipmentEntry(dynamic entry) {
    if (entry == null) return;
    // Prefer active contract when multiple rows share the same equipment
    final pk = _equipmentPkOf(entry);
    dynamic best = entry;
    if (pk != null) {
      for (final e in equipmentController.filteredList) {
        if (_equipmentPkOf(e) != pk) continue;
        final active = e is Map &&
            (e['is_active'] == true ||
                '${e['status_label'] ?? e['ContractStatus'] ?? ''}'
                        .toLowerCase()
                        .trim() ==
                    'active' ||
                e['status'] == 1 ||
                e['status'] == '1' ||
                e['contract_status'] == 1 ||
                e['contract_status'] == '1');
        if (active) {
          best = e;
          break;
        }
      }
    }
    if (best is! Map) return;
    final eq = _equipmentMap(best);
    equipmentId = _equipmentPkOf(best);
    customerId = _asInt(
        best['customerId'] ?? best['customer_id'] ?? eq['customerId']);
    bpCode = best['bp_code'] ?? eq['bp_code'];

    contract = _cleanText(best['ContractType'] ?? best['type_of_contract']);
    totalWarranty = _cleanText(best['total_warranty'] ?? eq['total_warranty']);

    // Warranty period: StartDate → warranty_expiry
    warrantyStart = _cleanText(
      best['StartDate'] ??
          best['warranty_start'] ??
          eq['Date_of_installation'] ??
          eq['StartDate'],
    );
    warrentytill = _cleanText(
      best['warranty_expiry'] ??
          best['expiry_of_warranty'] ??
          eq['expiry_of_warranty'] ??
          eq['warranty_expiry'],
    );
    contracttill = _cleanText(
      best['EndDate'] ??
          best['contract_end_date'] ??
          eq['contract_end_date'],
    );

    // Prefer date checks (reliable); use API flags when dates missing
    final warrantyFlag =
        _asInt(best['warranty_status'] ?? eq['warranty_status']);
    final contractFlag =
        _asInt(best['contract_status'] ?? eq['contract_status']);

    if (warrentytill != null) {
      Warrenty = _dateStillValid(warrentytill) ? 1 : 0;
    } else {
      Warrenty = warrantyFlag == 1 ? 1 : 0;
    }

    if (contracttill != null) {
      contracStatus = _dateStillValid(contracttill) ? 1 : 0;
    } else {
      final namedActive = best['is_active'] == true ||
          '${best['status_label'] ?? best['ContractStatus'] ?? ''}'
                  .toLowerCase()
                  .trim() ==
              'active' ||
          best['status'] == 1 ||
          best['status'] == '1';
      contracStatus = (contractFlag == 1 || namedActive) ? 1 : 0;
    }

    final inc = _cleanText(best['inclusions']);
    final exc = _cleanText(best['exclusions']);
    inclusions = inc;
    exclusions = exc;
  }

  /// Always show cover: Under Warranty / Under Contract / Not under warranty.
  Widget _contractStatusStrip() {
    if (equipmentId == null) return const SizedBox.shrink();

    final underWarranty = Warrenty == 1;
    final underContract = contracStatus == 1;

    Color accent;
    String title;
    String? line2;
    String? line3;

    if (underWarranty) {
      accent = AppColors.pillGreenFg;
      title = 'Under Warranty';
      if (warrantyStart != null && warrentytill != null) {
        line2 = '$warrantyStart → $warrentytill';
      } else if (warrentytill != null) {
        line2 = 'Warranty expiry: $warrentytill';
      } else if (warrantyStart != null) {
        line2 = 'Warranty start: $warrantyStart';
      }
      if (totalWarranty != null) {
        line3 =
            'Total warranty: $totalWarranty${_looksLikeYears(totalWarranty!) ? ' years' : ''}';
      }
    } else if (underContract) {
      accent = AppColors.hwBlue;
      title = 'Under Contract${contract != null ? ' · $contract' : ''}';
      line2 = contracttill != null
          ? 'Contract end: $contracttill'
          : 'Active contract';
      // Explicitly say warranty is over when we have expiry
      if (warrentytill != null) {
        line3 = 'Not under warranty (ended $warrentytill)';
      } else {
        line3 = 'Not under warranty';
      }
    } else {
      accent = AppColors.hwSlate;
      title = 'Not under warranty';
      if (warrentytill != null) {
        line2 = 'Warranty ended: $warrentytill';
      }
      if (contracttill != null) {
        line3 = 'No active contract (ended $contracttill)';
      } else {
        line3 = 'No active contract';
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: underWarranty
              ? const Color(0xFFF0FDF4)
              : underContract
                  ? const Color(0xFFEFF6FF)
                  : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: underWarranty
                ? const Color(0xFFBBF7D0)
                : underContract
                    ? const Color(0xFFBFDBFE)
                    : AppColors.hwSlate200,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.roboto(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: accent,
              ),
            ),
            if (line2 != null) ...[
              const SizedBox(height: 3),
              Text(
                line2,
                style: GoogleFonts.roboto(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: AppColors.hwSlate,
                ),
              ),
            ],
            if (line3 != null) ...[
              const SizedBox(height: 2),
              Text(
                line3,
                style: GoogleFonts.roboto(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: AppColors.hwSlate,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool _looksLikeYears(String v) {
    final n = num.tryParse(v);
    return n != null;
  }

  /// Light inclusions / exclusions block — shown just before Submit.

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

  /// Soft filled field used across the service request form.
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

  /// Compact service-type pills — equal 50:50 width in a row.
  Widget _serviceTypeChip({
    required String value,
    required String label,
  }) {
    final selected = requestType == value;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          setState(() {
            requestType = value;
            clear();
            enquiryClear();
            if (value == '1') tellusissue = '1';
          });
          if (value == '2') _loadPmsForCurrentEquipment();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: double.infinity,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withOpacity(0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.hwSlate200,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.roboto(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: selected ? AppColors.primary : AppColors.hwSlate,
            ),
          ),
        ),
      ),
    );
  }

  /// Light inclusions / exclusions block — shown just before Submit.
  Widget _inclusionsExclusionsBeforeSubmit() {
    if (equipmentId == null) return const SizedBox.shrink();
    if (inclusions == null && exclusions == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: AppColors.hwSlate100.withOpacity(0.7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.hwSlate200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (inclusions != null) ...[
              Text(
                'Inclusions',
                style: GoogleFonts.roboto(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.hwSlate,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                inclusions!,
                style: GoogleFonts.roboto(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: AppColors.hwSlate900,
                  height: 1.35,
                ),
              ),
            ],
            if (inclusions != null && exclusions != null)
              const SizedBox(height: 8),
            if (exclusions != null) ...[
              Text(
                'Exclusions',
                style: GoogleFonts.roboto(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.hwSlate,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                exclusions!,
                style: GoogleFonts.roboto(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: AppColors.hwSlate900,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    );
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
                          final raised = '${pm['status'] ?? ''}'.toLowerCase() ==
                                  'raised' ||
                              pm['selectable'] == false;
                          return CheckboxListTile(
                            dense: true,
                            value: selected,
                            controlAffinity:
                                ListTileControlAffinity.leading,
                            activeColor: AppColors.primary,
                            contentPadding: EdgeInsets.zero,
                            onChanged: (pmId < 0 || raised)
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
                              '${pm['equipment_name'] ?? pm['equipment'] ?? 'PMS'} — $nextDate${raised ? ' · Raised' : ''}',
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
                      return Material(
                        color: Colors.transparent,
                        child: ListTile(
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
    final maxSheet = height * 0.92;

    Future<void> submitRequest() async {
                        // Fault image is mandatory for Breakdown.
                        final imageRequired = requestType == '1';
                        final isEnquiryDraft = requestType == '3';
                        if (requestType.isEmpty ||
                            (!isEnquiryDraft && equipmentId == null) ||
                            _remarksController.text.isEmpty) {
                          error.value = true;
                          errorText.value =
                              "Need all the fields to place a service request";
                          return;
                        }
                        if (imageRequired && selectedImage == null) {
                          error.value = true;
                          errorText.value =
                              "Please upload a fault image (required)";
                          return;
                        }
                        if (requestType == '2' &&
                            _selectedPmsScheduleId == null) {
                          error.value = true;
                          errorText.value =
                              "Please select a PMS schedule to book";
                          return;
                        }
                        if (requestType == '1' &&
                            faultCategory.isEmpty) {
                          error.value = true;
                          errorText.value = "Please select a Fault Category";
                          return;
                        }
                        if (requestType == '1' &&
                            faultCategory.contains('Others') &&
                            _otherFaultController.text.trim().isEmpty) {
                          error.value = true;
                          errorText.value =
                              "Please specify the fault for Others";
                          return;
                        }
                        if (requestType == '3' &&
                            (enquirydetail == null ||
                                enquirydetail!.isEmpty)) {
                          error.value = true;
                          errorText.value =
                              "Please choose Equipment or Consumables";
                          return;
                        }
                        if (requestType == '3' &&
                            enquirydetail == '1' &&
                            (enquiryEquipment == null ||
                                enquiryRequest == null)) {
                          error.value = true;
                          errorText.value =
                              "Please select equipment and request type";
                          return;
                        }
                        if (requestType == '3' &&
                            enquirydetail == '1' &&
                            enquiryEquipment == 'Others' &&
                            _enquiryEquipOtherController.text
                                .trim()
                                .isEmpty) {
                          error.value = true;
                          errorText.value = "Please specify the equipment";
                          return;
                        }
                        if (requestType == '3' &&
                            enquirydetail == '1' &&
                            enquiryRequest == 'Others' &&
                            _enquiryRequestOtherController.text
                                .trim()
                                .isEmpty) {
                          error.value = true;
                          errorText.value = "Please specify the request";
                          return;
                        }

                          final isBreakdown = requestType == '1';
                          final isEnquiry = requestType == '3';
                          final isPms = requestType == '2';

                          // Same persisted fields as QR / classic raise only.
                          String bookField = '';
                          if (isBreakdown) {
                            final parts = <String>[];
                            if (faultCategory.isNotEmpty) {
                              parts.add(faultCategory.join(','));
                            }
                            final otherFault =
                                _otherFaultController.text.trim();
                            if (otherFault.isNotEmpty) parts.add(otherFault);
                            final otherIssue =
                                _otherIssueController.text.trim();
                            if (otherIssue.isNotEmpty) parts.add(otherIssue);
                            bookField = parts.join(' | ');
                          }

                          String enquiryField = '';
                          if (isEnquiry) {
                            final parts = <String>[
                              if ((enquiryEquipment ?? '').isNotEmpty)
                                enquiryEquipment!,
                              if (_enquiryEquipOtherController.text
                                  .trim()
                                  .isNotEmpty)
                                _enquiryEquipOtherController.text.trim(),
                              if ((enquiryRequest ?? '').isNotEmpty)
                                enquiryRequest!,
                              if (_enquiryRequestOtherController.text
                                  .trim()
                                  .isNotEmpty)
                                _enquiryRequestOtherController.text.trim(),
                            ];
                            enquiryField = parts.join(' / ');
                          }

                          if (isEnquiry) {
                            final enquiryBody = {
                              'customerId': customerId,
                              'enquiry_type': enquirydetail,
                              'enquiry_equipment': enquiryEquipment ?? '',
                              'enquiry_equipment_other':
                                  _enquiryEquipOtherController.text.trim(),
                              'enquiry_request': enquiryRequest ?? '',
                              'enquiry_request_other':
                                  _enquiryRequestOtherController.text.trim(),
                              'remarks': _remarksController.text.trim(),
                            };
                            try {
                              equipmentController.isLoading3.value = true;
                              LoadingOverlay.show(
                                  "Please don't click back while updating");
                              final response = await equipmentController
                                  .storeEnquiry(context, enquiryBody);
                              LoadingOverlay.hide();
                              if (response['success'] == true) {
                                Get.back();
                                CommonStyles.showSnackbar(
                                    status: true, message: response['message']);
                              } else {
                                error.value = true;
                                errorText.value =
                                    '${response['message'] ?? 'Could not raise enquiry'}';
                              }
                            } catch (e) {
                              LoadingOverlay.hide();
                              error.value = true;
                              errorText.value = 'Could not raise enquiry';
                            }
                            return;
                          }

                          final body = {
                            "customerId": customerId,
                            "equipmentId": equipmentId,
                            "service_type": requestType,
                            if (isPms && _selectedPmsScheduleId != null)
                              "pms_schedule_id": _selectedPmsScheduleId,
                            "service_date": DateTime.now().toIso8601String(),
                            "remarks": _remarksController.text,
                            "book_type": isBreakdown ? tellusissue : '',
                            "book_field": bookField,
                            "enquiry_type": '',
                            "enquiry_field": enquiryField,
                          };

                          print(body);

                          try {
                            // Never call store with a null File for breakdown.
                            if (imageRequired && selectedImage == null) {
                              error.value = true;
                              errorText.value =
                                  "Please upload a fault image (required)";
                              return;
                            }
                            equipmentController.isLoading3.value == true;
                            LoadingOverlay.show(
                                "Please don't click back while updating");
                            final response =
                            await equipmentController.storeServiceRequest(
                                context,
                                body,
                                selectedImage,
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
                                status: false,
                                message: e.toString().contains('subtype')
                                    ? "Please upload a fault image (required)"
                                    : "Something went wrong");

                            equipmentController.isLoading3.value == false;
                            LoadingOverlay.hide();
                          }

    }

    return HwSafeBottom(
      child: Container(
        width: width,
        constraints: BoxConstraints(
          maxHeight: (maxSheet - keyboard).clamp(height * 0.45, maxSheet),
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
                    icon: const Icon(Icons.close, size: 20, color: Color(0xFF64748B)),
                  ),
                  Expanded(
                    child: Text(
                      widget.enquiry == true ? 'New Enquiry' : 'Service Request',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.roboto(
                        fontSize: 15,
                        color: AppColors.hwSlate900,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  widget.enquiry == true
                      ? IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'My enquiries',
                          onPressed: () => Get.to(() => const CustomerEnquiryScreen()),
                          icon: const Icon(Icons.forum_outlined, size: 20, color: Color(0xFF64748B)),
                        )
                      : const SizedBox(width: 40),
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
                          if (requestType != '3') ...[
                          _sectionLabel('Equipment'),
                          _fieldBox(
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                isExpanded: true,
                                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
                                value: () {
                                  final options = _equipmentOptions;
                                  final ids = options.map(_equipmentPkOf).whereType<String>().toList();
                                  if (equipmentId != null && ids.contains(equipmentId)) {
                                    return equipmentId;
                                  }
                                  return null;
                                }(),
                                hint: Text(
                                  'Select equipment',
                                  style: GoogleFonts.roboto(
                                    color: AppColors.hwSlate400,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                onChanged: (String? newValue) {
                                  setState(() {
                                    dynamic selectedEntry;
                                    for (final entry in _equipmentOptions) {
                                      if (_equipmentPkOf(entry) == newValue) {
                                        selectedEntry = entry;
                                        break;
                                      }
                                    }
                                    if (selectedEntry != null) {
                                      _applyEquipmentEntry(selectedEntry);
                                    } else {
                                      equipmentId = newValue;
                                    }
                                  });
                                  _loadBreakdowns();
                                  if (requestType == '2') {
                                    _loadPmsForCurrentEquipment();
                                  }
                                },
                                items: _equipmentOptions.map((entry) {
                                  return DropdownMenuItem<String>(
                                    value: _equipmentPkOf(entry),
                                    child: Text(
                                      _equipmentLabel(entry),
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.roboto(
                                        color: AppColors.hwSlate900,
                                        fontWeight: FontWeight.w400,
                                        fontSize: 13,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                          _contractStatusStrip(),
                          const SizedBox(height: 12),
                          ],
                          if (requestType != '3') ...[
                            _sectionLabel('Service type'),
                            Row(
                              children: [
                                _serviceTypeChip(value: '1', label: 'Breakdown'),
                                const SizedBox(width: 8),
                                _serviceTypeChip(value: '2', label: 'PMS'),
                                const SizedBox(width: 8),
                                _serviceTypeChip(value: '4', label: 'Installation'),
                              ],
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (requestType == '2')
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: _pmsChecklistSection(height),
                            ),
                          if (requestType == '1') ...[
                            _sectionLabel('Fault category'),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: _fieldBox(
                                child: MultiDropdown<String>(
                                  key: ValueKey('${equipmentId ?? ''}|${faultCategories.join('|')}'),
                                  items: faultCategories
                                      .map((e) => DropdownItem<String>(label: e, value: e))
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
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: _fieldBox(
                                  child: TextField(
                                    controller: _otherFaultController,
                                    style: const TextStyle(fontSize: 13, color: Colors.black),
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
                          ],
                          if (requestType == '3') ...[
                            _sectionLabel('Enquiry for'),
                            Wrap(
                              spacing: 12,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Radio<String>(
                                      value: '1',
                                      groupValue: enquirydetail,
                                      activeColor: AppColors.primary,
                                      visualDensity: VisualDensity.compact,
                                      onChanged: (String? value) {
                                        setState(() {
                                          enquirydetail = value!;
                                          enquiryClear();
                                        });
                                      },
                                    ),
                                    Text('Equipment', style: GoogleFonts.roboto(fontSize: 13)),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Radio<String>(
                                      value: '2',
                                      groupValue: enquirydetail,
                                      activeColor: AppColors.primary,
                                      visualDensity: VisualDensity.compact,
                                      onChanged: (String? value) {
                                        setState(() {
                                          enquirydetail = value!;
                                          enquiryClear();
                                        });
                                      },
                                    ),
                                    Text('Consumables', style: GoogleFonts.roboto(fontSize: 13)),
                                  ],
                                ),
                              ],
                            ),
                          ],
                          if (requestType == '3' && enquirydetail == '1') ...[
                            const SizedBox(height: 6),
                            _fieldBox(
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  isExpanded: true,
                                  icon: const Icon(Icons.keyboard_arrow_down_outlined, size: 20),
                                  value: enquiryEquipment,
                                  hint: Text('Select Equipment',
                                      style: GoogleFonts.roboto(
                                          fontSize: 13, color: AppColors.hwSlate400)),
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
                                      child: Text(entry,
                                          style: GoogleFonts.roboto(
                                              color: Colors.black, fontSize: 13)),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                            if (enquiryEquipment == 'Others') ...[
                              const SizedBox(height: 8),
                              _fieldBox(
                                child: TextField(
                                  controller: _enquiryEquipOtherController,
                                  style: const TextStyle(fontSize: 13, color: Colors.black),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    isDense: true,
                                    hintText: 'Specify the equipment',
                                    hintStyle: TextStyle(
                                      color: AppColors.hwSlate400,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            _fieldBox(
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  isExpanded: true,
                                  icon: const Icon(Icons.keyboard_arrow_down_outlined, size: 20),
                                  value: enquiryRequest,
                                  hint: Text('Request Type',
                                      style: GoogleFonts.roboto(
                                          fontSize: 13, color: AppColors.hwSlate400)),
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
                                      child: Text(entry,
                                          style: GoogleFonts.roboto(
                                              color: Colors.black, fontSize: 13)),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                            if (enquiryRequest == 'Others') ...[
                              const SizedBox(height: 8),
                              _fieldBox(
                                child: TextField(
                                  controller: _enquiryRequestOtherController,
                                  style: const TextStyle(fontSize: 13, color: Colors.black),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    isDense: true,
                                    hintText: 'Specify the request',
                                    hintStyle: TextStyle(
                                      color: AppColors.hwSlate400,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                          _sectionLabel(requestType == '3' ? 'Enquiry' : 'Remarks'),
                          _fieldBox(
                            height: 72,
                            child: TextField(
                              controller: _remarksController,
                              style: const TextStyle(fontSize: 13, color: Colors.black),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                hintText: requestType == '3'
                                    ? 'Write Enquiry'
                                    : requestType == '1'
                                        ? 'Describe the fault'
                                        : 'Add remarks',
                                hintStyle: TextStyle(
                                  color: AppColors.hwSlate400,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                              maxLines: 4,
                            ),
                          ),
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
                    if (requestType == '1') ...[
                      const SizedBox(height: 12),
                      _sectionLabel('Fault image'),
                      PopupMenuButton<String>(
                        enabled: !isLoading,
                        position: PopupMenuPosition.under,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        onSelected: (value) async {
                          setState(() => isLoading = true);
                          final source = value == 'gallery'
                              ? ImageSource.gallery
                              : ImageSource.camera;
                          final image = await _picker.pickImage(source: source);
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
                            ? DottedUploadCard(isLoading: isLoading, height: height)
                            : SelectedImagePreview(
                                file: selectedImage!,
                                onRemove: () => setState(() => selectedImage = null),
                              ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (requestType != '3') _inclusionsExclusionsBeforeSubmit(),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: submitRequest,
                        child: Text(
                          'Submit Request',
                          style: GoogleFonts.roboto(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ],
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

      // Compress image (JPEG quality 1–100)
      final compressedBytes =
      img.encodeJpg(resizedImage, quality: 75);

      // Save to a temporary file
      final tempDir = Directory.systemTemp;
      final tempFile = File(
          '${tempDir.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.jpg');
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
                    'Upload fault image',
                    style: GoogleFonts.roboto(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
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
