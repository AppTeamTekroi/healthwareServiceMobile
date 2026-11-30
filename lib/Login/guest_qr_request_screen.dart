import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/API/URLConst.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/color/appColor.dart';
import '../../ui/loading.dart';

/// Guest (non-staff) flow from the login page:
/// Scan equipment QR → Name → Mobile → Request details (no OTP).
/// Collects the same core fields as the customer service request:
/// service date, fault category, remarks, and fault image.
class GuestQrRequestScreen extends StatefulWidget {
  const GuestQrRequestScreen({super.key});

  @override
  State<GuestQrRequestScreen> createState() => _GuestQrRequestScreenState();
}

class _GuestQrRequestScreenState extends State<GuestQrRequestScreen> {
  /// 0 scan, 1 name, 2 mobile, 3 details, 4 done
  int step = 0;

  String serial = '';
  String modelLabel = '';
  String _createdServiceCode = '';
  final nameCtrl = TextEditingController();
  final remarksCtrl = TextEditingController();
  final serialManualCtrl = TextEditingController();
  final otherFaultCtrl = TextEditingController();
  String mobile = '';

  int serviceType = 1;
  String? issue;
  final List<String> faultCategory = [];
  File? selectedImage;
  int? equipmentId;
  int? selectedPmsScheduleId;
  String? pmsContractHint;
  List<Map<String, dynamic>> pmsVisits = [];

  static const _fallbackFaults = [
    'Main',
    'Ultrasound',
    'X-ray',
    'UIMS',
    'Table',
    'Accessory',
    'Others',
  ];
  List<String> faultCategories = List<String>.from(_fallbackFaults);

  bool _scanning = true;

  final MobileScannerController _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );

  @override
  void dispose() {
    _scanner.dispose();
    nameCtrl.dispose();
    remarksCtrl.dispose();
    serialManualCtrl.dispose();
    otherFaultCtrl.dispose();
    super.dispose();
  }

  static String parseSerialFromQr(String raw) {
    final text = raw.trim();
    final uri = Uri.tryParse(text);
    if (uri != null && uri.queryParameters['serial'] != null) {
      return uri.queryParameters['serial']!.trim();
    }
    final match = RegExp(r'[?&]serial=([^&\s]+)', caseSensitive: false)
        .firstMatch(text);
    if (match != null) {
      return Uri.decodeComponent(match.group(1)!).trim();
    }
    return text;
  }

  Map<String, String> get _jsonHeaders => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  Future<void> _resolveSerial(String raw) async {
    final s = parseSerialFromQr(raw);
    if (s.isEmpty) {
      _toast('Could not read serial from QR');
      return;
    }
    LoadingOverlay.show('Finding equipment…');
    try {
      final res = await http.post(
        Uri.parse('${URLConst.baseURL}${URLConst.guestEquipmentBySerial}'),
        headers: _jsonHeaders,
        body: jsonEncode({'serial': s}),
      );
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      LoadingOverlay.hide();
      if (res.statusCode == 200 && body['success'] == true) {
        final data = body['data'] as Map<String, dynamic>;
        if (data['has_open_request'] == true) {
          _toast('A service request is already open for this equipment');
          setState(() => _scanning = true);
          return;
        }
        setState(() {
          serial = (data['serial'] ?? s).toString();
          modelLabel = (data['model'] ?? '').toString();
          equipmentId = int.tryParse('${data['equipment_id'] ?? ''}');
          faultCategories = _parseBreakdownNames(data['breakdowns']);
          faultCategory.clear();
          otherFaultCtrl.clear();
          pmsVisits = _parsePmsVisits(data['pms_visits']);
          selectedPmsScheduleId = _defaultPmsVisitId(pmsVisits);
          pmsContractHint = _pmsContractHint(data['pms_contract']);
          step = 1;
          _scanning = false;
        });
      } else {
        _toast((body['message'] ?? 'Equipment not found').toString());
        setState(() => _scanning = true);
      }
    } catch (_) {
      LoadingOverlay.hide();
      _toast('Network error. Try again.');
      setState(() => _scanning = true);
    }
  }

  Future<File?> _compressImage(File file) async {
    try {
      final imageBytes = await file.readAsBytes();
      final decoded = img.decodeImage(imageBytes);
      if (decoded == null) return file;
      final resized = img.copyResize(decoded, width: 1280);
      final compressed = img.encodeJpg(resized, quality: 75);
      final dir = Directory.systemTemp;
      final out = File(
          '${dir.path}/qr_fault_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await out.writeAsBytes(compressed);
      return out;
    } catch (_) {
      return file;
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 85);
    if (picked == null) return;
    final compressed = await _compressImage(File(picked.path));
    if (!mounted) return;
    setState(() => selectedImage = compressed);
  }

  List<String> _parseBreakdownNames(dynamic raw) {
    if (raw is! List || raw.isEmpty) {
      return List<String>.from(_fallbackFaults);
    }
    final names = <String>[];
    for (final item in raw) {
      if (item is Map) {
        final name = '${item['name'] ?? ''}'.trim();
        if (name.isNotEmpty) names.add(name);
      } else {
        final name = '$item'.trim();
        if (name.isNotEmpty) names.add(name);
      }
    }
    if (names.isEmpty) return List<String>.from(_fallbackFaults);
    final hasOthers =
        names.any((n) => n.toLowerCase() == 'others' || n.toLowerCase() == 'other');
    if (!hasOthers) names.add('Others');
    return names;
  }

  List<Map<String, dynamic>> _parsePmsVisits(dynamic raw) {
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  int? _defaultPmsVisitId(List<Map<String, dynamic>> visits) {
    Map<String, dynamic>? thisMonth;
    Map<String, dynamic>? firstOpen;
    for (final visit in visits) {
      final selectable =
          visit['selectable'] != false && '${visit['status'] ?? ''}' != 'raised';
      if (!selectable) continue;
      firstOpen ??= visit;
      if (visit['is_this_month'] == true) {
        thisMonth = visit;
        break;
      }
    }
    final picked = thisMonth ?? firstOpen;
    return int.tryParse('${picked?['id'] ?? ''}');
  }

  String? _pmsContractHint(dynamic raw) {
    if (raw is! Map) return null;
    final sap = '${raw['sap_contract_no'] ?? ''}'.trim();
    final type = '${raw['type'] ?? ''}'.trim();
    if (sap.isEmpty && type.isEmpty) return null;
    return [
      if (sap.isNotEmpty) 'Contract $sap',
      if (type.isNotEmpty) type,
    ].join(' · ');
  }

  bool _isOthersLabel(String name) {
    final n = name.toLowerCase();
    return n == 'others' || n == 'other';
  }

  bool get _othersSelected => faultCategory.any(_isOthersLabel);

  Future<void> _submitRequest() async {
    if (serviceType == 1) {
      if (issue == null || issue!.isEmpty) {
        _toast('Select the issue type');
        return;
      }
      if (faultCategory.isEmpty) {
        _toast('Select at least one fault category');
        return;
      }
      if (_othersSelected && otherFaultCtrl.text.trim().isEmpty) {
        _toast('Please specify the fault for Others');
        return;
      }
      if (selectedImage == null) {
        _toast('Please upload a fault image (required)');
        return;
      }
      if (remarksCtrl.text.trim().isEmpty) {
        _toast('Please describe the fault');
        return;
      }
    } else if (serviceType == 2) {
      if (selectedPmsScheduleId == null || selectedPmsScheduleId! < 1) {
        _toast('Select a PMS visit');
        return;
      }
    }

    LoadingOverlay.show('Submitting request…');
    try {
      final parts = <String>[];
      if (faultCategory.isNotEmpty) parts.add(faultCategory.join(','));
      if (otherFaultCtrl.text.trim().isNotEmpty) {
        parts.add(otherFaultCtrl.text.trim());
      }
      final bookField = parts.join(' | ');

      final uri =
          Uri.parse('${URLConst.baseURL}${URLConst.guestServiceRequest}');
      final req = http.MultipartRequest('POST', uri);
      req.headers['Accept'] = 'application/json';
      req.fields.addAll({
        'serial': serial,
        'name': nameCtrl.text.trim(),
        'phone': mobile,
        'serviceType': '$serviceType',
        'remark': remarksCtrl.text.trim(),
        if (serviceType == 1) ...{
          'issue': issue ?? '1',
          'book_field': bookField,
          if (otherFaultCtrl.text.trim().isNotEmpty)
            'otherIssue': otherFaultCtrl.text.trim(),
        },
        if (serviceType == 2 && selectedPmsScheduleId != null)
          'pms_schedule_id': '$selectedPmsScheduleId',
      });
      if (selectedImage != null) {
        req.files.add(await http.MultipartFile.fromPath(
          'image',
          selectedImage!.path,
        ));
      }

      final streamed = await req.send();
      final res = await http.Response.fromStream(streamed);
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      LoadingOverlay.hide();
      if ((res.statusCode == 200 || res.statusCode == 201) &&
          (body['success'] == true || body['success'] is String)) {
        setState(() {
          _createdServiceCode =
              (body['service_no_prefix'] ?? '').toString();
          step = 4;
        });
      } else {
        _toast((body['message'] ?? body['error'] ?? 'Submit failed')
            .toString());
      }
    } catch (_) {
      LoadingOverlay.hide();
      _toast('Network error. Try again.');
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: AppColors.hwBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () {
            if (step == 0 || step == 4) {
              Navigator.pop(context);
            } else if (step == 1) {
              setState(() {
                step = 0;
                _scanning = true;
              });
            } else {
              setState(() => step = step - 1);
            }
          },
        ),
        title: Text(
          'Raise request via QR',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.black87,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: step == 0
            ? _buildScan(w, h)
            : step == 4
                ? _buildDone(w, h)
                : SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                        horizontal: w * 0.06, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _stepHeader(),
                        const SizedBox(height: 12),
                        if (serial.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(Icons.precision_manufacturing,
                                      size: 18, color: AppColors.primary),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        modelLabel.isNotEmpty
                                            ? modelLabel
                                            : 'Equipment',
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.hwSlate900,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'SN $serial',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: AppColors.hwSlate,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 20),
                        if (step == 1) _buildName(w, h),
                        if (step == 2) _buildMobile(w, h),
                        if (step == 3) _buildDetails(w, h),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _stepHeader() {
    const labels = ['Scan', 'Name', 'Mobile', 'Request'];
    final active = step.clamp(0, 3);
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: i <= active
                      ? AppColors.primary
                      : Colors.grey.shade300,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                        fontSize: 11,
                        color: Colors.white,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  labels[i],
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: i <= active
                        ? AppColors.hwSlate900
                        : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          if (i < labels.length - 1)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(bottom: 16),
                color: i < active ? AppColors.primary : Colors.grey.shade300,
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildScan(double w, double h) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Text(
            'Scan the equipment QR. The QR contains the serial number.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.hwSlate),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _scanner,
                  onDetect: (capture) {
                    if (!_scanning) return;
                    final barcodes = capture.barcodes;
                    if (barcodes.isEmpty) return;
                    final raw = barcodes.first.rawValue;
                    if (raw == null || raw.isEmpty) return;
                    setState(() => _scanning = false);
                    _resolveSerial(raw);
                  },
                ),
                Center(
                  child: Container(
                    width: w * 0.65,
                    height: w * 0.65,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white, width: 2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text('Or enter serial manually',
                  style: GoogleFonts.inter(
                      fontSize: 13, color: AppColors.hwSlate)),
              const SizedBox(height: 8),
              TextField(
                controller: serialManualCtrl,
                decoration: InputDecoration(
                  hintText: 'Serial number',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ButtonBS(
                title: 'Continue with serial',
                textColor: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                width: w * 0.85,
                height: h * 0.055,
                padding: 5.0,
                backgroundColor: AppColors.primary,
                borderRadius: 25,
                onPressed: () {
                  setState(() => _scanning = false);
                  _resolveSerial(serialManualCtrl.text);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildName(double w, double h) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your name',
            style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.hwSlate900)),
        const SizedBox(height: 6),
        Text('Enter the name of the person raising this request.',
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.hwSlate)),
        const SizedBox(height: 16),
        TextField(
          controller: nameCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: _fieldDeco('Full name'),
        ),
        const SizedBox(height: 24),
        Center(
          child: ButtonBS(
            title: 'Next',
            textColor: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            width: w * 0.85,
            height: h * 0.055,
            padding: 5.0,
            backgroundColor: AppColors.primary,
            borderRadius: 25,
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) {
                _toast('Enter your name');
                return;
              }
              setState(() => step = 2);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMobile(double w, double h) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Mobile number',
            style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.hwSlate900)),
        const SizedBox(height: 6),
        Text('Contact number for this service request. No OTP required.',
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.hwSlate)),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: IntlPhoneField(
            disableLengthCheck: true,
            flagsButtonPadding: const EdgeInsets.all(8),
            dropdownIconPosition: IconPosition.trailing,
            decoration: const InputDecoration(
              contentPadding:
                  EdgeInsets.symmetric(vertical: 12, horizontal: 12),
              hintText: 'Enter Mobile Number',
              border: OutlineInputBorder(borderSide: BorderSide.none),
            ),
            initialCountryCode: 'IN',
            onChanged: (phone) {
              mobile = phone.number.length > 10
                  ? phone.number.substring(phone.number.length - 10)
                  : phone.number;
            },
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: ButtonBS(
            title: 'Next',
            textColor: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            width: w * 0.85,
            height: h * 0.055,
            padding: 5.0,
            backgroundColor: AppColors.primary,
            borderRadius: 25,
            onPressed: () {
              if (mobile.length != 10) {
                _toast('Enter a valid 10-digit mobile number');
                return;
              }
              setState(() => step = 3);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDetails(double w, double h) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('Service type'),
              const SizedBox(height: 10),
              Row(
                children: [
                  _segBtn('Breakdown', serviceType == 1, () {
                    setState(() => serviceType = 1);
                  }),
                  const SizedBox(width: 8),
                  _segBtn('PMS', serviceType == 2, () {
                    setState(() {
                      serviceType = 2;
                      selectedPmsScheduleId ??=
                          _defaultPmsVisitId(pmsVisits);
                    });
                  }),
                  const SizedBox(width: 8),
                  _segBtn('Enquiry', serviceType == 3, () {
                    setState(() => serviceType = 3);
                  }),
                  const SizedBox(width: 8),
                  _segBtn('Installation', serviceType == 4, () {
                    setState(() => serviceType = 4);
                  }),
                ],
              ),
            ],
          ),
        ),
        if (serviceType == 1) ...[
          const SizedBox(height: 12),
          _sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Tell us the issue'),
                const SizedBox(height: 6),
                _radioRow('Broke Down', '1'),
                _radioRow('Functional Issue', '2'),
                _radioRow('Other', '3'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Fault category'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: faultCategories.map((c) {
                    final selected = faultCategory.contains(c);
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          if (selected) {
                            faultCategory.remove(c);
                            if (c == 'Others' || _isOthersLabel(c)) {
                              otherFaultCtrl.clear();
                            }
                          } else {
                            faultCategory.add(c);
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary.withOpacity(0.1)
                              : AppColors.hwBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary.withOpacity(0.45)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Text(
                          c,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? AppColors.primary
                                : AppColors.hwSlate,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (_othersSelected) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: otherFaultCtrl,
                    decoration: _fieldDeco('Specify the fault'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Fault image *'),
                const SizedBox(height: 10),
                if (selectedImage != null)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.hwBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            selectedImage!,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Photo attached',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.hwSlate900,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Tap replace to change',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: AppColors.hwSlate,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () =>
                              setState(() => selectedImage = null),
                          icon: Icon(Icons.close,
                              size: 18, color: AppColors.hwSlate400),
                        ),
                      ],
                    ),
                  )
                else
                  GestureDetector(
                    onTap: () => _showImageSourceSheet(),
                    child: CustomPaint(
                      painter: _DashedBorderPainter(
                        color: AppColors.primary.withOpacity(0.55),
                        radius: 12,
                      ),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            vertical: 18, horizontal: 14),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.cloud_upload_outlined,
                                  color: AppColors.primary, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Upload fault image',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.hwSlate900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Required · camera or gallery',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: AppColors.hwSlate,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.add_a_photo_outlined,
                                color: AppColors.primary, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (selectedImage != null) ...[
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: _showImageSourceSheet,
                    icon: const Icon(Icons.sync, size: 16),
                    label: const Text('Replace photo'),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (serviceType == 2) ...[
          const SizedBox(height: 12),
          _sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('PMS visit *'),
                const SizedBox(height: 6),
                Text(
                  pmsContractHint ??
                      'Open visits for this contract. Raised visits cannot be selected again.',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.hwSlate,
                  ),
                ),
                const SizedBox(height: 10),
                if (pmsVisits.isEmpty)
                  Text(
                    'No open PMS visits for this equipment.',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.hwSlate,
                    ),
                  )
                else
                  Column(
                    children: pmsVisits.map((visit) {
                      final id = int.tryParse('${visit['id'] ?? ''}');
                      final selectable = visit['selectable'] != false &&
                          '${visit['status'] ?? ''}' != 'raised';
                      final selected =
                          id != null && selectedPmsScheduleId == id;
                      final label =
                          '${visit['label'] ?? 'Visit ${visit['id'] ?? ''}'}';
                      return InkWell(
                        onTap: (!selectable || id == null)
                            ? null
                            : () => setState(() => selectedPmsScheduleId = id),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Icon(
                                selected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                size: 20,
                                color: !selectable
                                    ? AppColors.hwSlate400
                                    : selected
                                        ? AppColors.primary
                                        : AppColors.hwSlate400,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  selectable ? label : '$label (raised)',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: selectable
                                        ? AppColors.hwSlate900
                                        : AppColors.hwSlate400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        _sectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(serviceType == 1
                  ? 'Describe the fault *'
                  : 'Remarks'),
              const SizedBox(height: 8),
              TextField(
                controller: remarksCtrl,
                maxLines: 4,
                style: GoogleFonts.inter(fontSize: 14),
                decoration: InputDecoration(
                  hintText: serviceType == 1
                      ? 'Describe the fault in detail'
                      : 'Add remarks (optional)',
                  hintStyle: GoogleFonts.inter(
                      fontSize: 13, color: AppColors.hwSlate400),
                  filled: true,
                  fillColor: AppColors.hwBg,
                  contentPadding: const EdgeInsets.all(14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: AppColors.primary),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _submitRequest,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Submit request',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  void _showImageSourceSheet() {
    showModalBottomSheet<void>(
      useSafeArea: true,
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Add fault image',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Icon(Icons.camera_alt_outlined,
                      color: AppColors.primary),
                  title: Text('Take photo',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading:
                      Icon(Icons.photo_outlined, color: AppColors.primary),
                  title: Text('Choose from gallery',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: child,
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.hwSlate900,
      ),
    );
  }

  Widget _segBtn(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.hwBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFE2E8F0),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.hwSlate,
            ),
          ),
        ),
      ),
    );
  }

  Widget _radioRow(String label, String value) {
    final selected = issue == value;
    return InkWell(
      onTap: () => setState(() => issue = value),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              size: 20,
              color: selected ? AppColors.primary : AppColors.hwSlate400,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: AppColors.hwSlate900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDone(double w, double h) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: w * 0.08),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle, size: 72, color: Colors.green.shade600),
          const SizedBox(height: 16),
          Text('Request submitted',
              style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.hwSlate900)),
          const SizedBox(height: 8),
          if (_createdServiceCode.isNotEmpty) ...[
            Text(
              _createdServiceCode,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            'Your service request for serial $serial has been raised. Our team will follow up shortly.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 14, color: AppColors.hwSlate),
          ),
          const SizedBox(height: 28),
          ButtonBS(
            title: 'Back to login',
            textColor: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            width: w * 0.85,
            height: h * 0.055,
            padding: 5.0,
            backgroundColor: AppColors.primary,
            borderRadius: 25,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDeco(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle:
          GoogleFonts.inter(fontSize: 13, color: AppColors.hwSlate400),
      filled: true,
      fillColor: AppColors.hwBg,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.primary),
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
    this.radius = 12,
    this.dash = 6,
    this.gap = 4,
    this.strokeWidth = 1.2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        final next = dist + dash;
        canvas.drawPath(
          metric.extractPath(dist, next.clamp(0, metric.length)),
          paint,
        );
        dist = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
