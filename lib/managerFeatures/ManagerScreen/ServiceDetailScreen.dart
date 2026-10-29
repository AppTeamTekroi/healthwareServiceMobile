import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../customerFeatures/controller/service_controller.dart';
import '../../enginnerFeatures/Engcontroller/enginnerSpare_controlller.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/ServiceTicketCard.dart';
import '../ManagerController/managerService_controller.dart';
import 'EngineerAssignSheet.dart';

const _kSurface = Color(0xFFF8F9FB);
const _kCardBorder = Color(0xFFE2E8F0);
const _kHairline = Color(0xFFF1F5F9);
const _kRadius = 8.0;

class ServiceDetailScreen extends StatefulWidget {
  final Map<String, dynamic> data;
  const ServiceDetailScreen({super.key, required this.data});

  @override
  State<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends State<ServiceDetailScreen> {
  final ServiceController serviceController1 = Get.put(ServiceController());
  final EnginnerSpareController spareController =
      Get.put(EnginnerSpareController());
  final ManagerServiceController serviceController =
      Get.put(ManagerServiceController());
  final isWorkExpanded = true.obs;
  final isSpareExpanded = false.obs;

  Map<String, dynamic> get data => widget.data;

  @override
  void initState() {
    super.initState();
    // Defer ALL Rx writes (resets + fetches) to a post-frame callback so
    // we don't mark ancestor Obx widgets dirty mid-build when this screen
    // is pushed from a list that's still rendering (e.g. ManagerSpares).
    final id = data['id'];
    final serviceId = id is int ? id : int.tryParse('${id ?? ''}');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      serviceController1.workFlow.value = [];
      spareController.requestedSpares.value = [];
      spareController.filteredList.value = [];
      if (serviceId != null) {
        serviceController1.getWorkflow(context, serviceId);
        spareController.RequestedSpares(context, serviceId);
      }
    });
  }

  @override
  void dispose() {
    // Same reason: defer to next frame so ancestors listening to these
    // lists don't get marked dirty mid-build during the pop transition.
    final wf = serviceController1.workFlow;
    final rs = spareController.requestedSpares;
    final fl = spareController.filteredList;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      wf.value = [];
      rs.value = [];
      fl.value = [];
    });
    super.dispose();
  }

  Future<void> _confirmAndCloseService() async {
    final reasonController = TextEditingController();
    final errorText = ''.obs;

    final reason = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          'Close Service ${data['service_no_prefix'] ?? ''}',
          style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Please enter the reason for closing this service.',
              style: GoogleFonts.inter(
                  fontSize: 12, color: AppColors.hwSlate),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonController,
              minLines: 2,
              maxLines: 4,
              autofocus: true,
              style: GoogleFonts.inter(
                  fontSize: 13, color: AppColors.hwSlate900),
              decoration: InputDecoration(
                hintText: 'Reason for closing',
                hintStyle: GoogleFonts.inter(
                    fontSize: 13, color: AppColors.hwSlate400),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppColors.hwSlate200),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppColors.hwSlate200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: AppColors.primary),
                ),
              ),
            ),
            Obx(() => errorText.value.isEmpty
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      errorText.value,
                      style: GoogleFonts.inter(
                          fontSize: 12, color: AppColors.pillRedFg),
                    ),
                  )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel',
                style: GoogleFonts.inter(color: AppColors.hwSlate)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              final value = reasonController.text.trim();
              if (value.isEmpty) {
                errorText.value = 'Reason is required';
                return;
              }
              Navigator.of(context).pop(value);
            },
            child: Text('Confirm',
                style: GoogleFonts.inter(color: Colors.white)),
          ),
        ],
      ),
    );
    if (reason == null) return;

    final body = {
      'id': data['id'],
      'service_status': 9,
      'action': 'Close',
      'customerId': data['customerId'],
      'feedback': reason,
      'generated_code': '',
    };

    try {
      LoadingOverlay.show('Closing the Service Call');
      final response =
          await serviceController1.updateServiceRequest(context, body);
      LoadingOverlay.hide();
      if (!mounted) return;
      final success = response['success'] == true;
      CommonStyles.showSnackbar(
        status: success,
        message: response['message']?.toString() ??
            (success ? 'Service closed' : 'Something went wrong'),
      );
      if (success) {
        serviceController.serviceList(context, null);
        Get.back();
      }
    } catch (_) {
      LoadingOverlay.hide();
      CommonStyles.showSnackbar(
          status: false, message: 'Something went wrong');
    }
  }

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse('http://127.0.0.1:8000/$url');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  int get _status =>
      (data['service_status'] is int)
          ? data['service_status'] as int
          : int.tryParse('${data['service_status']}') ?? 0;

  int get _serviceType => (data['service_type'] is int)
      ? data['service_type'] as int
      : int.tryParse('${data['service_type']}') ?? 0;

  @override
  Widget build(BuildContext context) {
    final equipment = (data['equipment_name'] ?? '--').toString();
    final code = (data['service_no_prefix'] ?? '--').toString();

    return Scaffold(
      backgroundColor: _kSurface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              size: 18, color: AppColors.hwSlate900),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Service Details',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.hwSlate900,
          ),
        ),
        shape: const Border(
          bottom: BorderSide(color: _kCardBorder, width: 1),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ticketSummary(equipment, code),
              const SizedBox(height: 16),
              _section('SERVICE INFO', _serviceInfoCard()),
               _equipmentCard(),
              const SizedBox(height: 20),
              _engineersBlock(),
              const SizedBox(height: 20),
              _workflowCard(),
              _sparesCard(),
              const SizedBox(height: 140),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _bottomFooter(),
    );
  }

  // ───────────── Ticket Summary (header card) ─────────────
  Widget _ticketSummary(String equipment, String code) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: _kHairline, width: 1),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  equipment,
                  style: GoogleFonts.inter(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.hwSlate900,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  code,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.hwSlate,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusPill(status: _status),
              const SizedBox(height: 6),
              Text(
                getServiceText(_serviceType),
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.pillBlueFg,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ───────────── Section wrapper (title + card) ─────────────
  Widget _section(String title, Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.hwSlate900,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }

  Widget _card({required Widget child, EdgeInsets? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kCardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: child,
    );
  }

  // ───────────── Service Info card ─────────────
  Widget _serviceInfoCard() {
    final priority = '${data['priority'] ?? '--'}';
    final remarks = '${data['remarks'] ?? '--'}';
    final bookText = data['book_type'] == '1'
        ? 'Breakdown'
        : data['book_type'] == '2'
            ? 'Functional Issue'
            : 'Others';

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_serviceType != 3)
            _kv('Service Date', '${data['service_date'] ?? '--'}'),
          if (_serviceType == 1) _kv('Book For', bookText),
          if (_serviceType == 1 && data['book_field'] != null)
            _bullet('${data['book_field']}'),
          if (data['priority'] != null)
            _kv('Priority', priority, valueColor: AppColors.primary, valueBold: true),
          _kv('Requested On', '${data['createdAt'] ?? '--'}'),
          if (_serviceType == 3) ...[
            _kv(
              'Enquiry On',
              data['enquiry_type'] == '1'
                  ? 'Demonstration'
                  : data['enquiry_type'] == '2'
                      ? 'Quotation'
                      : 'Product Info',
            ),
            _kv('Department', '${data['department'] ?? '--'}'),
            _kv('Product', '${data['product'] ?? '--'}'),
            if (data['enquiry_field'] != null)
              _bullet('${data['enquiry_field']}'),
          ],
          const SizedBox(height: 8),
          // const Divider(color: _kHairline, height: 1),
          // const SizedBox(height: 10),
          Text(
            'Remarks',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.hwSlate,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            remarks,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.hwSlate900,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────── Equipment Details card ─────────────
  Widget _equipmentCard() {
    final warranty = data['warranty_status'] == 1;
    final contract =
        data['warranty_status'] == 0 && data['contract_status'] == 1;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16,vertical: 4),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
      Padding(
      padding: const EdgeInsets.only(left: 4, right: 4, bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
      Expanded(
      child: Text(
      'EQUIPMENT DETAILS',
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.hwSlate900,
          letterSpacing: 0.2,
        ),
      ),
    ),
          if (warranty || contract)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Align(
                alignment: Alignment.centerRight,
                child: _brandTag(warranty ? 'Under Warranty' : 'Under Contract'),
              ),
            ),
    ]
    ),
    ),
      _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _kv('Equipment Name', '${data['equipment_name'] ?? '--'}'),
            _kv('Model', '${data['model'] ?? '--'}'),
            _kv('Serial No', '${data['serial_no'] ?? '--'}'),
            _kv('Installation Date', '${data['Date_of_installation'] ?? '--'}'),
            _kv('Region', '${data['Region'] ?? '--'}'),
            _kv('Warranty Expiry', '${data['expiry_of_warranty'] ?? '--'}'),
            _kv('Contract Type',
                '${data['type_of_contract'] ?? '--'}'.toUpperCase()),
            _kv('Contract End Date', '${data['contract_end_date'] ?? '--'}'),
            _kv('Spare Usage', '${data['spare_usage'] ?? '--'}'),

          ],
        ),
      ),
    ]
      )
    );
  }

  Widget _brandTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.pillRedBg,
        border: Border.all(color: AppColors.primary.withOpacity(0.15)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
          letterSpacing: -0.2,
        ),
      ),
    );
  }

  // ───────────── Engineers block ─────────────
  Widget _engineersBlock() {
    final engineers = (data['engineers'] as List?) ?? const [];
    final canAssign = ![9, 10].contains(_status);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 4, bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'ENGINEERS',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.hwSlate900,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                if (canAssign)
                  GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) =>
                            EngineerAssignSheet(service: data),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.person_add_alt_1,
                              size: 13, color: Colors.white),
                          const SizedBox(width: 5),
                          Text(
                            'Assign',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          _card(
            padding: EdgeInsets.zero,
            child: engineers.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'No engineers assigned yet',
                      style: GoogleFonts.inter(
                          fontSize: 12, color: AppColors.hwSlate),
                    ),
                  )
                : Column(
                    children: [
                      for (int i = 0; i < engineers.length; i++) ...[
                        if (i > 0)
                          const Divider(
                              height: 1, color: _kHairline),
                        _engineerRow(engineers[i] as Map),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _engineerRow(Map e) {
    final s = e['status'];
    final label = s == 2 ? 'APPROVED' : s == 3 ? 'REJECTED' : 'PENDING';
    final bg = s == 2
        ? AppColors.pillGreenBg
        : s == 3
            ? AppColors.pillRedBg
            : AppColors.hwSlate100;
    final fg = s == 2
        ? AppColors.pillGreenFg
        : s == 3
            ? AppColors.pillRedFg
            : AppColors.hwSlate;
    final border = s == 2
        ? AppColors.pillGreenFg.withOpacity(0.25)
        : s == 3
            ? AppColors.pillRedFg.withOpacity(0.25)
            : AppColors.hwSlate200;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${e['name'] ?? '--'}',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.hwSlate900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${e['mobile'] ?? '--'}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.hwSlate,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: bg,
                  border: Border.all(color: border),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: fg,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
          if (e['reason'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Declined: ${e['reason']}',
                style: GoogleFonts.inter(
                    fontSize: 11, color: AppColors.pillRedFg),
              ),
            ),
        ],
      ),
    );
  }

  // ───────────── Workflow card (timeline) ─────────────
  Widget _workflowCard() {
    return Obx(() {
      if (serviceController1.workFlow.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: _card(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(_kRadius),
                onTap: () => isWorkExpanded.value = !isWorkExpanded.value,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Work Flow',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hwSlate900,
                        ),
                      ),
                      Icon(
                        isWorkExpanded.value
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: AppColors.hwSlate400,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
              if (isWorkExpanded.value) ...[
                const Divider(height: 1, color: _kHairline),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int i = 0;
                          i < serviceController1.workFlow.length;
                          i++)
                        _timelineEntry(
                          serviceController1.workFlow[i],
                          isLast: i ==
                              serviceController1.workFlow.length - 1,
                          isActive: i == 0,
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _timelineEntry(dynamic w,
      {required bool isLast, required bool isActive}) {
    return Opacity(
      opacity: isActive ? 1 : 0.65,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Dot + line column
            SizedBox(
              width: 16,
              child: Column(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isActive
                            ? AppColors.primary
                            : AppColors.hwSlate200,
                        width: 2,
                      ),
                    ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 2,
                        color: _kHairline,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding:
                    EdgeInsets.only(bottom: isLast ? 0 : 18, top: 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _tlRow('Service Start', '${w['start_date_time'] ?? '--'}'),
                    _tlRow('Service End', '${w['end_date_time'] ?? '--'}'),
                    _tlRow(
                        'Enroute', '${w['enroute_date_time'] ?? '--'}',
                        valueColor: AppColors.primary),
                    if (w['equ_status'] != null)
                      _tlRow('Equipment Status', '${w['equ_status']}'),
                    if (w['spare_replaced'] != null)
                      _tlRow('Spare Replaced', '${w['spare_replaced']}'),
                    if (w['fault'] != null)
                      _tlSmall('Fault Issue: ${w['fault']}'),
                    if (w['activity'] != null)
                      _tlSmall('Activity: ${w['activity']}'),
                    if (w['resolution'] != null)
                      _tlSmall('Resolution: ${w['resolution']}'),
                    if (w['enroute_address'] != null)
                      _tlSmall(
                        'En route: ${w['enroute_address']}',
                        labelColor: AppColors.hwSlate400,
                      ),
                    if (w['start_address'] != null)
                      _tlSmall(
                        'Service Location: ${w['start_address']}',
                        labelColor: AppColors.hwSlate400,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tlRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.hwSlate400,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: valueColor ?? AppColors.hwSlate900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tlSmall(String text, {Color? labelColor}) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 11,
          color: labelColor ?? AppColors.hwSlate,
          height: 1.45,
        ),
      ),
    );
  }

  // ───────────── Spares card ─────────────
  Widget _sparesCard() {
    return Obx(() {
      if (spareController.filteredList.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        child: _card(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(_kRadius),
                onTap: () => isSpareExpanded.value = !isSpareExpanded.value,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Spare Details',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hwSlate900,
                        ),
                      ),
                      Icon(
                        isSpareExpanded.value
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: AppColors.hwSlate400,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
              if (isSpareExpanded.value) ...[
                const Divider(height: 1, color: _kHairline),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: spareController.filteredList.length,
                    separatorBuilder: (_, __) =>
                        const Divider(color: _kHairline, height: 16),
                    itemBuilder: (context, index) {
                      final p = spareController.filteredList[index];
                      final s = p['status'];
                      final spareStatus = s == 1
                          ? 'Spare Approved'
                          : s == 2
                              ? 'Spare Rejected'
                              : s == 3
                                  ? 'RMA Generated'
                                  : s == 4
                                      ? 'RMA Closed'
                                      : 'Pending';
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Spare ${index + 1}',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.hwSlate900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _kv('Item', '${p['spare_item'] ?? '--'}'),
                          _kv('Model', '${p['model'] ?? '--'}'),
                          _kv('Part No', '${p['partNo'] ?? '--'}'),
                          _kv('Remarks', '${p['remark'] ?? '--'}'),
                          _kv('Requested On',
                              '${p['created_at'] ?? '--'}'),
                          _kv('Defective SNo',
                              '${p['defective_sr_no'] ?? '--'}'),
                          _kv('Spare Status', spareStatus),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  // ───────────── Bottom footer ─────────────
  Widget _bottomFooter() {
    final hasImage = (data['image']?.toString().isNotEmpty ?? false);
    final pdf = data['service_pdf']?.toString() ?? '';
    final hasPdf = pdf.isNotEmpty;
    final canGeneratePdf = _status == 9 && !hasPdf;
    final canViewPdf = _status == 9 && hasPdf;
    final isClosed = _status == 9;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _kCardBorder)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 6,
            offset: Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child:_footerButton(
                icon: Icons.person_add_alt_1,
                label: 'Assign',
                bg: AppColors.pillRedFg,
                fg: AppColors.white,
                border: AppColors.pillRedFg.withOpacity(0.25),
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) =>
                        EngineerAssignSheet(service: data),
                  );
                },
              ),
           ),


            if (hasImage) ...[
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _footerButton(
                  icon: Icons.image_outlined,
                  label: 'Attachment',
                  bg: AppColors.pillBlueBg,
                  fg: AppColors.pillBlueFg,
                  border: AppColors.pillBlueFg.withOpacity(0.25),
                  onTap: () => _launchURL('${data['image']}'),
                ),
              ),
            ],
            if (canViewPdf) ...[
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _footerButton(
                  icon: Icons.picture_as_pdf_outlined,
                  label: 'Report',
                  bg: AppColors.pillGreenBg,
                  fg: AppColors.pillGreenFg,
                  border: AppColors.pillGreenFg.withOpacity(0.25),
                  onTap: () => _launchURL(pdf),
                ),
              ),
            ] else if (canGeneratePdf) ...[
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: _footerButton(
                  icon: Icons.note_add_outlined,
                  label: 'Generate',
                  bg: AppColors.pillAmberBg,
                  fg: AppColors.pillAmberFg,
                  border: AppColors.pillAmberFg.withOpacity(0.25),
                  onTap: () {
                    CommonStyles.showSnackbar(
                        status: false,
                        message: 'PDF generation not wired up yet');
                  },
                ),
              ),
            ],
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: _footerButton(
                icon: isClosed
                    ? Icons.check_circle
                    : Icons.check_circle_outline,
                label: isClosed ? 'Closed' : 'Close Service',
                bg: isClosed ? AppColors.hwSlate200 : AppColors.primary,
                fg: isClosed ? AppColors.hwSlate : Colors.white,
                elevate: !isClosed,
                onTap: isClosed ? null : _confirmAndCloseService,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _footerButton({
    required IconData icon,
    required String label,
    required Color bg,
    required Color fg,
    Color? border,
    bool elevate = false,
    VoidCallback? onTap,
  }) {
    return Opacity(
      opacity: onTap == null ? 0.6 : 1,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(_kRadius),
        elevation: elevate ? 4 : 0,
        shadowColor: elevate ? AppColors.primary.withOpacity(0.3) : null,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(_kRadius),
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_kRadius),
              border: border != null ? Border.all(color: border) : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: fg),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ───────────── Shared primitives ─────────────
  Widget _kv(String label, String value,
      {Color? valueColor, bool valueBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.hwSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: valueBold ? FontWeight.w700 : FontWeight.w500,
                color: valueColor ?? AppColors.hwSlate900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6, right: 6),
            child: Icon(Icons.circle, size: 6, color: AppColors.primary),
          ),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.hwSlate900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
