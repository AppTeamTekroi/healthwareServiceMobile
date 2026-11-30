import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/API/URLConst.dart';
import '../../core/engineer_status.dart';
import '../../core/logindetail.dart';
import '../../customerFeatures/controller/service_controller.dart';
import '../../enginnerFeatures/Engcontroller/enginnerSpare_controlller.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/hw_safe.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/FseStatusTimeline.dart';
import '../../ui/widgets/PmsChecklistPanel.dart';
import '../../ui/widgets/ServiceDetailChrome.dart';
import '../../ui/widgets/service_reopen_parent.dart';
import '../ManagerController/managerService_controller.dart';
import 'EngineerAssignSheet.dart';

const _kSurface = Color(0xFFF3F5F6);
const _kCardBorder = Color(0xFFE2E8F0);
const _kHairline = Color(0xFFF1F5F9);
const _kRadius = 14.0;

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
  int _role = 0;
  bool _sapBusy = false;

  late Map<String, dynamic> _data;
  Map<String, dynamic> get data => _data;

  @override
  void initState() {
    super.initState();
    _data = Map<String, dynamic>.from(widget.data);
    // Defer ALL Rx writes (resets + fetches) to a post-frame callback so
    // we don't mark ancestor Obx widgets dirty mid-build when this screen
    // is pushed from a list that's still rendering (e.g. ManagerSpares).
    final id = data['id'];
    final serviceId = id is int ? id : int.tryParse('${id ?? ''}');
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final user = await LoginHelper.getUser();
      if (!mounted) return;
      setState(() => _role = jsonInt(user['role'] ?? user['loginType'], 0));
      serviceController1.workFlow.value = [];
      spareController.requestedSpares.value = [];
      spareController.filteredList.value = [];
      if (serviceId != null) {
        serviceController1.getWorkflow(context, serviceId);
        spareController.RequestedSpares(context, serviceId);
        if (_serviceType == 2) {
          serviceController1.getChecklist(context, serviceId);
        }
      }
    });
  }

  Future<void> _refreshServiceData() async {
    final sid = _serviceId;
    if (sid == null) return;
    await serviceController.serviceList(context, sid);
    if (!mounted) return;
    final match = serviceController.filteredList.cast<dynamic>().firstWhere(
          (e) => e is Map && (e['id'] == sid || e['serviceRequestId'] == sid),
          orElse: () => null,
        );
    if (match is Map) {
      setState(() => _data = Map<String, dynamic>.from(match));
    }
  }

  Future<void> _onPullRefresh() async {
    final sid = _serviceId;
    if (sid == null) return;
    await Future.wait([
      _refreshServiceData(),
      serviceController1.getWorkflow(context, sid, showLoader: false),
      spareController.RequestedSpares(context, sid),
      if (_serviceType == 2) serviceController1.getChecklist(context, sid),
    ]);
  }

  Future<void> _openAssignSheet({int? preselectEngineerId}) async {
    final result = await showModalBottomSheet<bool>(
      useSafeArea: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EngineerAssignSheet(
        service: data,
        preselectEngineerId: preselectEngineerId,
      ),
    );
    if (result == true && mounted) {
      await _refreshServiceData();
    }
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

  String _resolvedPublicUrl(String raw) {
    return URLConst.resolvePublicUrl(raw);
  }

  Future<void> _launchURL(String url) async {
    final resolved = _resolvedPublicUrl(url);
    final uri = Uri.tryParse(resolved);
    if (uri == null) {
      CommonStyles.showSnackbar(status: false, message: 'Invalid URL');
      return;
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      CommonStyles.showSnackbar(status: false, message: 'Could not open link');
    }
  }

  Future<Map<String, String>?> _askReportCounters() async {
    final shockCtrl = TextEditingController(
      text: '${_data['system_shock_count'] ?? ''}'.trim(),
    );
    final emseCtrl = TextEditingController(
      text: '${_data['system_EMSE_count'] ?? _data['system_emse_count'] ?? ''}'
          .trim(),
    );
    final arrivalCtrl = TextEditingController(
      text: '${_data['equipment_on_arrival'] ?? ''}'.trim(),
    );
    final departureCtrl = TextEditingController(
      text: '${_data['equipment_on_departure'] ?? ''}'.trim(),
    );
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Counts before the report'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: shockCtrl,
              decoration:
                  const InputDecoration(labelText: 'System Shock Count'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: emseCtrl,
              decoration:
                  const InputDecoration(labelText: 'System EMSE Count'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: arrivalCtrl,
              decoration:
                  const InputDecoration(labelText: 'Equipment on arrival'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: departureCtrl,
              decoration:
                  const InputDecoration(labelText: 'Equipment on departure'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Generate')),
        ],
      ),
    );
    final result = go == true
        ? {
            'shock': shockCtrl.text.trim(),
            'emse': emseCtrl.text.trim(),
            'arrival': arrivalCtrl.text.trim(),
            'departure': departureCtrl.text.trim(),
          }
        : null;
    Future<void>.delayed(const Duration(milliseconds: 300), () {
      shockCtrl.dispose();
      emseCtrl.dispose();
      arrivalCtrl.dispose();
      departureCtrl.dispose();
    });
    return result;
  }

  Future<void> _generateServiceReport() async {
    final sid = _serviceId;
    if (sid == null) return;
    final counts = await _askReportCounters();
    if (counts == null || !mounted) return;
    try {
      LoadingOverlay.show(_serviceType == 2
          ? 'Generating PMS report'
          : 'Generating service report');
      final response = await serviceController.generateServiceReport(
          context, sid,
          shockCount: counts['shock'] ?? '',
          emseCount: counts['emse'] ?? '',
          arrival: counts['arrival'] ?? '',
          departure: counts['departure'] ?? '');
      LoadingOverlay.hide();
      if (!mounted) return;
      final ok = response['success'] == true;
      final url = (response['pdf_url'] ?? response['service_pdf'] ?? '')
          .toString()
          .trim();
      CommonStyles.showSnackbar(
        status: ok,
        message: response['message']?.toString() ??
            (ok
                ? (_serviceType == 2
                    ? 'PMS report generated'
                    : 'Service report generated')
                : 'Failed to generate report'),
      );
      if (ok && url.isNotEmpty) {
        setState(() {
          _data['service_pdf'] = url;
          _data['system_shock_count'] = counts['shock'] ?? '';
          _data['system_EMSE_count'] = counts['emse'] ?? '';
        });
      }
    } catch (_) {
      LoadingOverlay.hide();
      if (mounted) {
        CommonStyles.showSnackbar(
            status: false, message: 'Something went wrong');
      }
    }
  }

  String _approvedFulfillmentLabel(Map p) {
    final raw = p['fulfillment_status'];
    final f = raw is int ? raw : int.tryParse('$raw') ?? 0;
    final synced = '${p['sap_doc_entry'] ?? ''}'.trim().isNotEmpty;
    if (!synced && f <= 0) return 'Approved';
    final unused =
        '${p['usage_type'] ?? ''}'.toLowerCase() == 'unused_return';
    switch (f) {
      case 1:
        return 'Dispatched';
      case 2:
        return 'Reached';
      case 3:
        return 'Return pending';
      case 4:
        return unused ? 'Returned' : 'Closed';
      case 5:
        return 'On engineer';
      default:
        return 'Awaiting dispatch';
    }
  }

  int get _status =>
      (data['service_status'] is int)
          ? data['service_status'] as int
          : int.tryParse('${data['service_status']}') ?? 0;

  int get _serviceType => (data['service_type'] is int)
      ? data['service_type'] as int
      : int.tryParse('${data['service_type']}') ?? 0;

  Future<void> _syncServiceToSap() async {
    final sid = _serviceId;
    if (sid == null || _sapBusy) return;
    final lines = spareController.filteredList.where((raw) {
      if (raw is! Map) return false;
      if (jsonInt(raw['status']) != 1) return false;
      if ('${raw['sap_doc_entry'] ?? ''}'.trim().isNotEmpty) return false;
      if ('${raw['source'] ?? ''}' == 'engineer_stock') return false;
      return true;
    }).map((raw) => Map<String, dynamic>.from(raw as Map)).toList();
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Approved spares to sync'),
        content: SizedBox(
          width: double.maxFinite,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: SingleChildScrollView(
              child: lines.isEmpty
              ? const Text('No approved spares are waiting to sync.')
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'These approved spares are not in SAP yet. Billable lines share one quotation. Warranty or contract lines share one sales order.',
                    ),
                    const SizedBox(height: 10),
                    ...lines.map((line) {
                      final item =
                          '${line['spare_item'] ?? line['item'] ?? line['partNo'] ?? line['part_no'] ?? 'Spare'}';
                      final part =
                          '${line['partNo'] ?? line['part_no'] ?? line['item_code'] ?? ''}'
                              .trim();
                      final qty = '${line['quantity'] ?? ''}'.trim();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '$item${part.isEmpty ? '' : ' · $part'}${qty.isEmpty ? '' : ' · Qty $qty'}',
                        ),
                      );
                    }),
                  ],
                ),
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: lines.isEmpty ? null : () => Navigator.pop(ctx, true),
            child: const Text('Sync these'),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    setState(() => _sapBusy = true);
    try {
      LoadingOverlay.show('Syncing to SAP…');
      final response = await spareController.syncServiceToSap(context, sid);
      if (!mounted) return;
      final ok = response['success'] == true;
      CommonStyles.showSnackbar(
        status: ok,
        message: response['message']?.toString() ??
            (ok ? 'Synced' : 'SAP sync failed'),
      );
      if (ok) await spareController.RequestedSpares(context, sid);
    } catch (_) {
      if (mounted) {
        CommonStyles.showSnackbar(status: false, message: 'SAP sync failed');
      }
    } finally {
      LoadingOverlay.hide();
      if (mounted) setState(() => _sapBusy = false);
    }
  }

  int? get _serviceId {
    final rawId = data['serviceRequestId'] ?? data['id'];
    if (rawId is int) return rawId;
    return int.tryParse('${rawId ?? ''}');
  }

  bool get _canCancel => [0, 1, 2].contains(_status);
  bool get _canReopen => data['can_reopen'] == true;
  bool get _isReopen =>
      data['is_reopen'] == true ||
      data['parent_service_id'] != null ||
      '${data['request_type'] ?? ''}'.toLowerCase() == 'reopen';

  String get _serviceTypeLabel =>
      _isReopen ? 'Reopen' : getServiceText(_serviceType);

  String get _parentServiceCode {
    final code = ServiceReopenParent.parentCode(data);
    return code.isNotEmpty ? code : '--';
  }
  int? get _parentServiceId => ServiceReopenParent.parentServiceId(data);

  Future<void> _viewParentService() async {
    await ServiceReopenParent.openParent(
      context,
      data: data,
      controller: serviceController1,
      buildDetail: (parent) =>
          ServiceDetailScreen(data: Map<String, dynamic>.from(parent)),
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
            child: Text('Yes, reopen', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    LoadingOverlay.show('Reopening request');
    final response = await serviceController1.reopenServiceRequest(context, {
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

    await serviceController.serviceList(context, null);
    final newIdRaw = response['service_id'];
    final newId = newIdRaw is int ? newIdRaw : int.tryParse('${newIdRaw ?? ''}');
    if (newId == null) {
      Get.back();
      return;
    }
    if (!mounted) return;
    final reopened = await serviceController1.fetchServiceById(context, newId);
    if (!mounted) return;
    if (reopened != null) {
      Get.off(() => ServiceDetailScreen(data: reopened));
    } else {
      Get.back();
    }
  }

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
      final response = await serviceController1.cancelServiceRequest(context, {
        'id': sid,
        'reason': 'Cancelled by manager',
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
        await serviceController.serviceList(context, null);
      }
    } catch (_) {
      LoadingOverlay.hide();
      if (mounted) {
        CommonStyles.showSnackbar(
            status: false, message: 'Something went wrong');
      }
    }
  }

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
          if (_canReopen)
            TextButton(
              onPressed: _reopenService,
              child: Text(
                'Reopen',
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
          onRefresh: _onPullRefresh,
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
              //     final list = serviceController1.workFlow;
              //     final Map<String, dynamic>? last = list.isEmpty
              //         ? null
              //         : Map<String, dynamic>.from(list.last as Map);
              //     return FseStatusTimeline(
              //       serviceStatus: _status,
              //       workflow: last,
              //     );
              //   }),
              // ),
              const SizedBox(height: 5),
              _section('SERVICE INFO', _serviceInfoCard()),
               _equipmentCard(),
              if (_serviceType == 2) ...[
                const SizedBox(height: 20),
                _pmsChecklistCard(),
              ],
              const SizedBox(height: 20),
              _engineersBlock(),
              const SizedBox(height: 20),
              _workflowCard(),
              _sparesCard(),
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
              const SizedBox(height: 140),
            ],
          ),
        ),
        ),
      ),
      bottomNavigationBar: _bottomFooter(),
    );
  }

  // ───────────── Ticket Summary (header card) ─────────────
  Widget _ticketSummary(String equipment, String code) {
    return ServiceDetailHeader(
      equipment: equipment,
      serviceCode: code,
      status: displayServiceStatus(data),
      typeLabel: _serviceTypeLabel,
      isReopen: _isReopen,
      metaLine:
          '${data['request_by'] ?? '--'}',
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
          _kv('SAP type', spareRequestTypeLabel(data)),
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
          if ('${data['phone_close_reason'] ?? ''}'.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Resolved on phone',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.hwSlate,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${data['phone_close_reason']}'.trim(),
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.hwSlate900,
                height: 1.4,
              ),
            ),
          ],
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
            _kv('Equipment', '${data['equipment_name'] ?? data['equipment'] ?? '--'}'),
            _kv('Equipment type', '${data['equipment_principle'] ?? data['principal'] ?? '--'}'),
            _kv('Model', '${data['model'] ?? '--'}'),
            _kv('Serial No', '${data['serial_no'] ?? '--'}'),
            _kv('Installation Date', '${data['Date_of_installation'] ?? '--'}'),
            _kv('Region', '${data['Region'] ?? '--'}'),
            _kv('Warranty Expiry', _coverageValue(data, [
              'expiry_of_warranty',
              'warranty_expiry',
              'contract.warranty_expiry',
            ])),
            _kv(
                'Contract Type',
                _coverageValue(data, [
                  'type_of_contract',
                  'contract.ContractType',
                ]).toUpperCase()),
            _kv('Contract End Date', _coverageValue(data, [
              'contract_end_date',
              'contract.EndDate',
            ])),
            _kv('Request type', spareRequestTypeLabel(data)),
            // _kv('Spare Usage', '${data['spare_usage'] ?? '--'}'),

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
    final canAssign = ![9, 10, 12].contains(_status);
    final hasRejected = engineers.any((e) {
      if (e is! Map) return false;
      final s = e['status'];
      return s == 3 || s == '3';
    });
    final assignLabel = hasRejected ? 'Assign / Reassign' : 'Assign';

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
                    onTap: () => _openAssignSheet(),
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
                            assignLabel,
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
                      'No engineers assigned yet — use Assign to pick engineers',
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
                        _engineerRow(
                          engineers[i] as Map,
                          canAssign: canAssign,
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _engineerRow(Map e, {required bool canAssign}) {
    final s = e['status'] is int
        ? e['status'] as int
        : int.tryParse('${e['status']}') ?? 0;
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
    final engineerId = e['id'] is int
        ? e['id'] as int
        : int.tryParse('${e['id'] ?? ''}');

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
          if (e['reason'] != null && '${e['reason']}'.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Declined: ${e['reason']}',
                style: GoogleFonts.inter(
                    fontSize: 11, color: AppColors.pillRedFg),
              ),
            ),
          if (canAssign && s == 3 && engineerId != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: SizedBox(
                height: 34,
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _openAssignSheet(preselectEngineerId: engineerId),
                  icon: const Icon(Icons.replay, size: 15),
                  label: const Text('Reassign same engineer'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(color: AppColors.primary.withOpacity(0.45)),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    textStyle: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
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
  Widget _pmsChecklistCard() {
    return Obx(() {
      final items = serviceController1.checklist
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
                templateName: serviceController1.checklistName.value,
                loading: serviceController1.checklistLoading.value,
                items: items,
                showCompletion: true,
              ),
            ),
          ],
        ),
      );
    });
  }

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
                      if ((_role == 4 || _role == 5) &&
                          spareController.filteredList.any((raw) {
                            if (raw is! Map) return false;
                            final status = jsonInt(raw['status']);
                            final entry = '${raw['sap_doc_entry'] ?? ''}'.trim();
                            final source = '${raw['source'] ?? ''}';
                            return status == 1 &&
                                entry.isEmpty &&
                                source != 'engineer_stock';
                          }))
                        TextButton(
                          onPressed: _sapBusy ? null : _syncServiceToSap,
                          child: Text(
                            'Sync to SAP',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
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
                          ? _approvedFulfillmentLabel(p)
                          : s == 2
                              ? 'Rejected'
                              : s == 3
                                  ? 'RMA Generated'
                                  : s == 4
                                      ? 'RMA Closed'
                                      : s == 5
                                          ? 'Cancelled'
                                          : s == 6
                                              ? 'Holding'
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
                          _kv('Part No', '${p['partNo'] ?? '--'}'),
                          _kv('Remarks', '${p['remark'] ?? '--'}'),
                          _kv('Price to pay', spareToPayLabel(p)),
                          _kv('Request type', spareRequestTypeLabel(p)),
                          _kv('Requested On',
                              '${p['created_at'] ?? '--'}'),
                          // _kv('Defective SNo',
                          //     '${p['defective_sr_no'] ?? '--'}'),
                          _kv('Spare Status', spareStatus),
                        ],
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          spareController.filteredList.any((e) =>
                                  e is Map && spareIsChargeable(e))
                              ? 'To pay (Quotation)'
                              : 'To pay',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.hwSlate900,
                          ),
                        ),
                      ),
                      Text(
                        spareTotalToPayLabel(spareController.filteredList),
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hwSlate900,
                        ),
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

  // ───────────── Bottom footer ─────────────
  Widget _bottomFooter() {
    final hasImage = (data['image']?.toString().isNotEmpty ?? false);
    final pdf = data['service_pdf']?.toString() ?? '';
    final hasPdf = pdf.isNotEmpty;
    final canGeneratePdf = _status == 9 && !hasPdf;
    final canViewPdf = _status == 9 && hasPdf;
    final isClosed = _status == 9;
    final canAssign = ![9, 10, 12].contains(_status);
    final engineers = (data['engineers'] as List?) ?? const [];
    final hasRejected = engineers.any((e) {
      if (e is! Map) return false;
      final s = e['status'];
      return s == 3 || s == '3';
    });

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
            if (canAssign)
              Expanded(
                flex: 2,
                child: _footerButton(
                  icon: Icons.person_add_alt_1,
                  label: hasRejected ? 'Reassign' : 'Assign',
                  bg: AppColors.pillRedFg,
                  fg: AppColors.white,
                  border: AppColors.pillRedFg.withOpacity(0.25),
                  onTap: () => _openAssignSheet(),
                ),
              ),

            if (hasImage) ...[
              if (canAssign) const SizedBox(width: 10),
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
                  label: _serviceType == 2 ? 'PMS Report' : 'Report',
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
                  onTap: _generateServiceReport,
                ),
              ),
            ],
            if (canAssign || hasImage || canViewPdf || canGeneratePdf)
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
