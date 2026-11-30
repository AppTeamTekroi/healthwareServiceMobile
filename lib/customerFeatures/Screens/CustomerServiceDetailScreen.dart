import 'package:flutter/material.dart';
import 'package:flutter_rating_stars/flutter_rating_stars.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/API/URLConst.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/hw_safe.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/FseStatusTimeline.dart';
import '../../ui/widgets/PmsChecklistPanel.dart';
import '../../ui/widgets/ServiceDetailChrome.dart';
import '../../ui/widgets/service_reopen_parent.dart';
import '../controller/service_controller.dart';
import '../equipmentWidget/feedback.dart';

const _kSurface = Color(0xFFF3F5F6);
const _kCardBorder = Color(0xFFE2E8F0);
const _kHairline = Color(0xFFF1F5F9);
const _kRadius = 14.0;

class CustomerServiceDetailScreen extends StatefulWidget {
  final Map<String, dynamic> data;
  const CustomerServiceDetailScreen({super.key, required this.data});

  @override
  State<CustomerServiceDetailScreen> createState() =>
      _CustomerServiceDetailScreenState();
}

class _CustomerServiceDetailScreenState
    extends State<CustomerServiceDetailScreen> {
  final ServiceController serviceController = Get.put(ServiceController());
  final isWorkExpanded = true.obs;

  Map<String, dynamic> get data => widget.data;

  int get _status => (data['service_status'] is int)
      ? data['service_status'] as int
      : int.tryParse('${data['service_status']}') ?? 0;

  int? get _serviceId {
    final rawId = data['serviceRequestId'] ?? data['id'];
    if (rawId is int) return rawId;
    return int.tryParse('${rawId ?? ''}');
  }

  void _openFeedbackForm() {
    final sid = _serviceId;
    if (sid == null) return;
    final payload = Map<String, dynamic>.from(data);
    payload['serviceRequestId'] = sid;
    showModalBottomSheet(
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: FeedbackSurvey(data: payload),
      ),
    ).then((_) async {
      if (!mounted || _status != 9) return;
      await serviceController.getfeedback(context, sid);
    });
  }

  String _ynLabel(dynamic v) {
    final s = (v ?? '').toString().trim().toUpperCase();
    if (s == 'Y' || s == 'YES' || s == '1') return 'Yes';
    if (s == 'N' || s == 'NO' || s == '0') return 'No';
    if (s.isEmpty) return '--';
    return v.toString();
  }

  int get _serviceType => (data['service_type'] is int)
      ? data['service_type'] as int
      : int.tryParse('${data['service_type']}') ?? 0;

  bool get _canCancel => [0, 1, 2].contains(_status);
  bool get _isReopen => ServiceReopenParent.isReopen(data);
  bool get _canReopen => data['can_reopen'] == true;
  int? get _parentServiceId => ServiceReopenParent.parentServiceId(data);
  String get _serviceTypeLabel =>
      _isReopen ? 'Reopen' : getServiceText(_serviceType);
  String get _parentServiceCode => ServiceReopenParent.parentCode(data);

  Future<void> _cancelService() async {
    final sid = _serviceId;
    if (sid == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel service request?'),
        content: const Text(
          'This service call is no longer required and will be cancelled.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Yes, cancel', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      LoadingOverlay.show('Cancelling request');
      final response = await serviceController.cancelServiceRequest(context, {
        'id': sid,
        'reason': 'Cancelled by customer',
      });
      LoadingOverlay.hide();
      if (!mounted) return;
      CommonStyles.showSnackbar(
        status: response['success'] == true,
        message: response['message']?.toString() ??
            (response['success'] == true
                ? 'Service cancelled'
                : 'Something went wrong'),
      );
      if (response['success'] == true) {
        Get.back();
        await serviceController.serviceList(context);
      }
    } catch (_) {
      LoadingOverlay.hide();
      if (mounted) {
        CommonStyles.showSnackbar(
            status: false, message: 'Something went wrong');
      }
    }
  }

  Future<void> _viewParentService() async {
    await ServiceReopenParent.openParent(
      context,
      data: data,
      controller: serviceController,
      buildDetail: (parent) => CustomerServiceDetailScreen(data: parent),
    );
  }

  Future<void> _reopenService() async {
    final sid = _serviceId;
    if (sid == null) return;

    final remarksCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reopen service request?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This creates a new service request linked to the closed parent call.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: remarksCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Reason for reopening (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child:
                Text('Yes, reopen', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    LoadingOverlay.show('Reopening request');
    final response = await serviceController.reopenServiceRequest(context, {
      'service_id': sid,
      'remarks': remarksCtrl.text.trim(),
    });
    LoadingOverlay.hide();
    if (!mounted) return;

    final success = response['success'] == true;
    CommonStyles.showSnackbar(
      status: success,
      message: response['message']?.toString() ??
          (success ? 'Service reopened' : 'Something went wrong'),
    );
    if (!success) return;

    await serviceController.serviceList(context);
    final newIdRaw = response['service_id'];
    final newId = newIdRaw is int ? newIdRaw : int.tryParse('${newIdRaw ?? ''}');
    if (newId == null) {
      Get.back();
      return;
    }
    if (!mounted) return;
    final reopened = await serviceController.fetchServiceById(context, newId);
    if (!mounted) return;
    if (reopened != null) {
      Get.off(() => CustomerServiceDetailScreen(data: reopened));
    } else {
      Get.back();
    }
  }

  @override
  void initState() {
    super.initState();
    // Shared ServiceController.workFlow is observed by Obx on this screen.
    // Clearing it here (or in dispose) notifies that Obx while Flutter is
    // still building the new route (e.g. opening Parent service) and throws
    // "setState()/markNeedsBuild() called during build".
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      serviceController.workFlow.value = [];
      final id = _serviceId;
      if (id == null) return;
      await serviceController.getWorkflow(context, id);
      if (_serviceType == 2 && mounted) {
        await serviceController.getChecklist(context, id);
      }
      if (_status == 9 && mounted) {
        await serviceController.getfeedback(context, id);
      }
    });
  }

  Future<void> _refreshDetail() async {
    final id = _serviceId;
    if (id == null) return;
    await serviceController.serviceList(context, showLoader: false);
    if (!mounted) return;
    for (final item in serviceController.opplist) {
      if (item is! Map) continue;
      final sid = item['serviceRequestId'] ?? item['id'];
      final parsed = sid is int ? sid : int.tryParse('$sid');
      if (parsed != id) continue;
      setState(() {
        widget.data
          ..clear()
          ..addAll(Map<String, dynamic>.from(item));
      });
      break;
    }
    await serviceController.getWorkflow(context, id, showLoader: false);
    if (_serviceType == 2 && mounted) {
      await serviceController.getChecklist(context, id);
    }
    if (_status == 9 && mounted) {
      await serviceController.getfeedback(context, id, showLoader: false);
    }
  }

  Future<void> _openPdf(String? url) async {
    final resolved = URLConst.resolvePublicUrl(url);
    if (resolved.isEmpty) {
      CommonStyles.showSnackbar(
          status: false, message: 'Service report is not available yet');
      return;
    }
    final uri = Uri.tryParse(resolved);
    if (uri == null || !uri.hasScheme) {
      CommonStyles.showSnackbar(status: false, message: 'Invalid report link');
      return;
    }
    final launched =
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      CommonStyles.showSnackbar(status: false, message: 'Unable to open PDF');
    }
  }

  @override
  Widget build(BuildContext context) {
    final equipment =
        (data['equipment_name'] ?? data['equipment'] ?? '--').toString();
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
        actions: [
          if (_isReopen && _parentServiceId != null)
            TextButton(
              onPressed: _viewParentService,
              child: Text(
                'Parent',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          if (_canCancel)
            TextButton(
              onPressed: _cancelService,
              child: Text(
                'Cancel',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.red.shade700,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _refreshDetail,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ticketSummary(equipment, code),
              // Padding(
              //   padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              //   child: Obx(() {
              //     final list = serviceController.workFlow;
              //     final Map<String, dynamic>? last = list.isEmpty
              //         ? null
              //         : Map<String, dynamic>.from(list.last as Map);
              //     return FseStatusTimeline(
              //       serviceStatus: _status,
              //       workflow: last,
              //     );
              //   }),
              // ),
              // const SizedBox(height: 12),
              _section('SERVICE INFO', _serviceInfoCard()),
              _phoneCloseReasonCard(),
              _equipmentCard(),
              if (_serviceType == 2) ...[
                const SizedBox(height: 20),
                _pmsChecklistCard(),
              ],
              const SizedBox(height: 20),
              _engineerBlock(),
              const SizedBox(height: 20),
              _workflowCard(),
              _feedbackCard(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    ServiceReopenParentBanner(
                      data: data,
                      onViewParent: _isReopen && _parentServiceId != null
                          ? _viewParentService
                          : null,
                      showReopenHint: _canReopen,
                    ),
                    if (_canReopen)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _reopenService,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Reopen Service'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 120),
            ],
          ),
        ),
        ),
      ),
      bottomNavigationBar: _bottomFooter(),
    );
  }

  // ───────────── Header card ─────────────
  Widget _ticketSummary(String equipment, String code) {
    return ServiceDetailHeader(
      equipment: equipment,
      serviceCode: code,
      status: _status,
      typeLabel: _serviceTypeLabel,
      isReopen: _isReopen,
      metaLine:
          '${data['request_by'] ?? '--'}  ·  ${data['service_date'] ?? data['createdAt'] ?? '--'}',
    );
  }

  // ───────────── Section wrapper ─────────────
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

  // ───────────── Service Info ─────────────
  Widget _serviceInfoCard() {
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
          if (_isReopen) ...[
            _kv('Request Type', 'Reopen',
                valueColor: AppColors.pillAmberFg, valueBold: true),
            if (_parentServiceId != null)
              ServiceParentLinkRow(
                parentCode: _parentServiceCode,
                onTap: _viewParentService,
              ),
            const SizedBox(height: 4),
          ],
          if (_serviceType != 3)
            _kv('Service Date', '${data['service_date'] ?? '--'}'),
          if (_serviceType == 1) _kv('Book For', bookText),
          if (_serviceType == 1 && data['book_field'] != null)
            _bullet('${data['book_field']}'),
          if (data['fault_category'] != null)
            _kv('Fault Category', '${data['fault_category']}'),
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

  String get _phoneCloseReason =>
      '${data['phone_close_reason'] ?? ''}'.trim();

  Widget _phoneCloseReasonCard() {
    final reason = _phoneCloseReason;
    if (reason.isEmpty || _status != 9) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resolved on phone',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.hwSlate900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              reason,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.hwSlate900,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────── Equipment Details ─────────────
  Widget _equipmentCard() {
    final warranty = data['warranty_status'] == 1;
    final contract =
        data['warranty_status'] == 0 && data['contract_status'] == 1;
    final equipmentName =
        (data['equipment_name'] ?? data['equipment'] ?? '--').toString();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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
                      child: _brandTag(
                          warranty ? 'Under Warranty' : 'Under Contract'),
                    ),
                  ),
              ],
            ),
          ),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _kv('Equipment', equipmentName),
                _kv('Equipment type', '${data['equipment_principle'] ?? data['principal'] ?? '--'}'),
                _kv('Model', '${data['model'] ?? '--'}'),
                _kv('Serial No', '${data['serial_no'] ?? '--'}'),
                _kv('Installation Date',
                    '${data['Date_of_installation'] ?? '--'}'),
                _kv('Region', '${data['Region'] ?? '--'}'),
                _kv('Warranty Expiry',
                    _coverageValue(data, [
                      'warranty_expiry',
                      'expiry_of_warranty',
                      'contract.warranty_expiry',
                    ])),
                _kv(
                    'Contract Type',
                    _coverageValue(data, [
                      'type_of_contract',
                      'contract.ContractType',
                    ]).toUpperCase()),
                _kv(
                    'Contract End Date',
                    _coverageValue(data, [
                      'contract_end_date',
                      'contract.EndDate',
                    ])),
                _kv('Request type', spareRequestTypeLabel(data)),
              ],
            ),
          ),
        ],
      ),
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

  Widget _pmsChecklistCard() {
    return Obx(() {
      final items = serviceController.checklist
          .whereType<Map>()
          .map((raw) => Map<String, dynamic>.from(raw))
          .toList();
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 10),
              child: Text(
                'PMS CHECKLIST',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.hwSlate900,
                ),
              ),
            ),
            _card(
              child: PmsChecklistPanel(
                templateName: serviceController.checklistName.value,
                loading: serviceController.checklistLoading.value,
                items: items,
                showCompletion: true,
              ),
            ),
          ],
        ),
      );
    });
  }

  // ───────────── Engineer block (read-only for customer) ─────────────
  Widget _engineerBlock() {
    final engineers = (data['engineers'] as List?) ?? const [];
    final hasMulti = engineers.isNotEmpty;
    final hasSingle = data['engineer_name'] != null;
    if (!hasMulti && !hasSingle) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 4, bottom: 10),
            child: Text(
              'ENGINEER',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.hwSlate900,
                letterSpacing: 0.2,
              ),
            ),
          ),
          _card(
            padding: EdgeInsets.zero,
            child: hasMulti
                ? Column(
                    children: [
                      for (int i = 0; i < engineers.length; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, color: _kHairline),
                        _engineerRow(engineers[i] as Map),
                      ],
                    ],
                  )
                : _engineerRow({
                    'name': data['engineer_name'],
                    'mobile': data['engineer_mobile'],
                    'email': data['engineer_email'],
                  }),
          ),
        ],
      ),
    );
  }

  Widget _engineerRow(Map e) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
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
                if (e['email'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '${e['email']}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.hwSlate,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (e['mobile'] != null)
            IconButton(
              icon: Icon(Icons.phone, color: AppColors.primary, size: 20),
              onPressed: () => launchUrl(
                Uri(scheme: 'tel', path: '${e['mobile']}'),
              ),
            ),
        ],
      ),
    );
  }

  // ───────────── Workflow timeline ─────────────
  Widget _workflowCard() {
    return Obx(() {
      if (serviceController.workFlow.isEmpty) return const SizedBox.shrink();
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
                          i < serviceController.workFlow.length;
                          i++)
                        _timelineEntry(
                          serviceController.workFlow[i],
                          isLast: i ==
                              serviceController.workFlow.length - 1,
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
                      child: Container(width: 2, color: _kHairline),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 18, top: 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _tlRow('Service Start', '${w['start_date_time'] ?? '--'}'),
                    _tlRow('Service End', '${w['end_date_time'] ?? '--'}'),
                    _tlRow('Enroute', '${w['enroute_date_time'] ?? '--'}',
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

  // ───────────── Feedback (closed: form or submitted Q&A) ─────────────
  Widget _feedbackCard() {
    if (_status != 9) return const SizedBox.shrink();

    return Obx(() {
      if (serviceController.feedbackLoading.value) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: _card(
            child: Row(
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 10),
                Text(
                  'Loading feedback…',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.hwSlate,
                  ),
                ),
              ],
            ),
          ),
        );
      }

      final list = serviceController.feedback;
      if (list.isEmpty) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Service Feedback',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.hwSlate900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Share your rating and answer a few questions about this service.',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.hwSlate,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: ElevatedButton.icon(
                    onPressed: _openFeedbackForm,
                    icon: const Icon(Icons.rate_review_outlined, size: 18),
                    label: const Text('Give Feedback'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        child: _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Service Feedback',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.hwSlate900,
                      ),
                    ),
                  ),
                  Icon(Icons.check_circle_outline,
                      size: 18, color: Colors.green.shade600),
                ],
              ),
              const SizedBox(height: 12),
              for (final fb in list) ...[
                _feedbackAnswerRow(
                  'Overall satisfaction (1–10)',
                  '${fb['service_rating'] ?? '--'} / 10',
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    RatingStars(
                      value: (double.tryParse(
                                  fb['service_rating']?.toString() ?? '0') ??
                              0) /
                          2,
                      starBuilder: (i, c) =>
                          Icon(Icons.star, color: c, size: 16),
                      starCount: 5,
                      starSize: 16,
                      maxValue: 5,
                      starSpacing: 0,
                      maxValueVisibility: false,
                      valueLabelVisibility: false,
                      starOffColor: const Color(0xFFCCCCCC),
                      starColor: const Color(0xFFFEB602),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _feedbackAnswerRow(
                  'Was the cause of equipment failure adequately explained?',
                  _ynLabel(fb['explained_properly']),
                ),
                _feedbackAnswerRow(
                  'Same engineer for future service (1–5)',
                  '${fb['same_engineer_acceptance'] ?? '--'} / 5',
                ),
                _feedbackAnswerRow(
                  'Impact on patient care addressed?',
                  _ynLabel(fb['impact_on_patient_care']),
                ),
                if ((fb['suggestions'] ?? '').toString().trim().isNotEmpty)
                  _feedbackAnswerRow(
                    'Suggestions',
                    fb['suggestions']?.toString() ?? '',
                  ),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _feedbackAnswerRow(String question, String answer) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.hwSlate,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            answer,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.hwSlate900,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────── Footer (PDFs + Attachment) ─────────────
  Widget _bottomFooter() {
    final servicePdf = data['service_pdf']?.toString() ?? '';
    final sparesPdf = data['spares_pdf']?.toString() ?? '';
    final image = data['image']?.toString() ?? '';
    final hasService = servicePdf.isNotEmpty;
    final hasSpares = sparesPdf.isNotEmpty;
    final hasImage = image.isNotEmpty;

    if (!hasService && !hasSpares && !hasImage) {
      return const SizedBox.shrink();
    }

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
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: HwSafeBottom(
        extra: 6,
        child: Row(
          children: [
            if (hasImage)
              Expanded(
                child: _footerButton(
                  icon: Icons.image_outlined,
                  label: 'Attachment',
                  bg: AppColors.pillBlueBg,
                  fg: AppColors.pillBlueFg,
                  border: AppColors.pillBlueFg.withOpacity(0.25),
                  onTap: () => _openPdf(image),
                ),
              ),
            if (hasImage && (hasService || hasSpares))
              const SizedBox(width: 10),
            if (hasService)
              Expanded(
                child: _footerButton(
                  icon: Icons.picture_as_pdf_outlined,
                  label: _serviceType == 2 ? 'PMS Report' : 'Service Report',
                  bg: AppColors.pillGreenBg,
                  fg: AppColors.pillGreenFg,
                  border: AppColors.pillGreenFg.withOpacity(0.25),
                  onTap: () => _openPdf(servicePdf),
                ),
              ),
            if (hasService && hasSpares) const SizedBox(width: 10),
            if (hasSpares)
              Expanded(
                child: _footerButton(
                  icon: Icons.inventory_2_outlined,
                  label: 'Spares PDF',
                  bg: AppColors.pillAmberBg,
                  fg: AppColors.pillAmberFg,
                  border: AppColors.pillAmberFg.withOpacity(0.25),
                  onTap: () => _openPdf(sparesPdf),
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
    VoidCallback? onTap,
  }) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(_kRadius),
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
    );
  }

  // ───────────── Shared primitives ─────────────
  String _coverageValue(Map data, List<String> keys) {
    Map<String, dynamic>? ctr;
    final raw = data['contract'];
    if (raw is Map) ctr = Map<String, dynamic>.from(raw);
    for (final k in keys) {
      dynamic v;
      if (k.startsWith('contract.')) {
        v = ctr?[k.substring(9)];
      } else {
        v = data[k];
      }
      final s = '${v ?? ''}'.trim();
      if (s.isNotEmpty && s != 'null' && s.toUpperCase() != 'NA') return s;
    }
    return '--';
  }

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
