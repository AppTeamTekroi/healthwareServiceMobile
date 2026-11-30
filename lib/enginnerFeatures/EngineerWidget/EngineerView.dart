import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import '../../core/visit_location.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:healthware/customerFeatures/controller/service_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/API/URLConst.dart';
import '../../core/engineer_status.dart';
import '../../core/logindetail.dart';
import '../../core/models/service_model.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/ResponseDialogBox.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/hw_safe.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/FseStatusTimeline.dart';
import '../../ui/widgets/ServiceDetailChrome.dart';
import '../../ui/widgets/SignaturePad.dart';
import '../../ui/widgets/SwipeToConfirm.dart';
import '../../ui/widgets/service_reopen_parent.dart';
import '../../managerFeatures/ManagerScreen/ServiceMilestoneSheet.dart';
import '../Engcontroller/enginnerService_controller.dart';
import '../Engcontroller/enginnerSpare_controlller.dart';
import 'spareRequest.dart';
import 'spareDispositionSheet.dart';

class EngineerViewRequest extends StatefulWidget {
  final dynamic data;
  final String page;
  final bool close;
  final int engineerStatus;
  final int custid;
  /// If true and the service is at status 2/11 on open, automatically fire
  /// the En route transition (used by "Next Call" so the engineer doesn't
  /// have to swipe again on the picked service).
  final bool autoEnroute;

  /// When true, this screen was opened immediately after a Next Call
  /// engineer_start POST. The backend already recorded the transition via
  /// `next_service_id`, so the screen MUST NOT fire any further APIs on
  /// init (no workflow fetch, no auto-enroute).
  final bool fromNextCall;

  /// Opens the end-day form as soon as workflow is loaded (dashboard shortcut).
  final bool openEndDayOnLoad;

  /// After end-day POST, pop back to the dashboard list.
  final bool dashboardEndDay;

  const EngineerViewRequest(
      {Key? key,
      this.data,
      this.page = '',
      this.close = false,
      this.engineerStatus = 0,
      this.autoEnroute = false,
      this.fromNextCall = false,
      this.openEndDayOnLoad = false,
      this.dashboardEndDay = false,
      required this.custid})
      : super(key: key);

  @override
  State<EngineerViewRequest> createState() => _ViewRequestState();
}

class _ViewRequestState extends State<EngineerViewRequest> {
  // Typed view of widget.data. Rebuilt after each FSE step so the bottom
  // bar / header follow the posted status (enroute → onsite → start → end).
  late Map<String, dynamic> _data;
  late ServiceModel service;
  String? _localPdfUrl;
  int _myUserId = 0;
  bool _bookBusy = false;
  late final TextEditingController _bookCtrl;

  int _parseInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? ''}') ?? -1;
  }

  void _rebuildService() {
    service = ServiceModel.fromMap(_data);
  }

  void _setLiveStatus(dynamic status) {
    final parsed = _parseInt(status);
    if (parsed < 0) return;
    _data['service_status'] = parsed;
    if (widget.data is Map) {
      (widget.data as Map)['service_status'] = parsed;
    }
    _rebuildService();
  }

  Future<void> _reloadAfterStep({dynamic serviceStatus}) async {
    if (serviceStatus != null) _setLiveStatus(serviceStatus);
    try {
      await serviceController.engineerServiceList(context, showLoader: false);
      final sid = '${service.serviceRequestId ?? _data['id'] ?? ''}';
      if (sid.isNotEmpty && sid != 'null') {
        for (final item in serviceController.opplist) {
          if (item is! Map) continue;
          final id = '${item['serviceRequestId'] ?? item['id'] ?? ''}';
          if (id != sid) continue;
          _data = Map<String, dynamic>.from(item);
          _rebuildService();
          break;
        }
      }
    } catch (_) {}
    if (!mounted) return;
    await _fetchData();
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _data = Map<String, dynamic>.from(widget.data as Map);
    _rebuildService();
    _bookCtrl = TextEditingController(text: service.bookField ?? '');
    var statusValue = service.serviceStatus;
    // Defer Rx mutation until after the current build pass so Obx ancestors
    // (still being built) don't get marked dirty mid-build.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() => _myUserId = prefs.getInt('userId') ?? 0);
      serviceController1.workFlow.value = [];
      // Arrival from "Next Call" — backend already handled the transition
      // through engineer_start with next_service_id. Render only, no APIs.
      if (widget.fromNextCall) {
        _workflowLoaded.value = true;
        // Still load list data so Feedback / Spares sections work.
        final sid = service.serviceRequestId ?? 0;
        if (sid > 0) {
          await serviceController1.getfeedback(context, sid);
          await spareController.refreshSpareListing(context);
          await serviceController1.getChecklist(context, sid);
        }
        return;
      }
      try {
        await _fetchData();
      } finally {
        if (mounted) _workflowLoaded.value = true;
      }
      if (!mounted) return;
      if (!_isPrimaryEngineer) return;
      if (widget.openEndDayOnLoad && statusValue == 5) {
        final wf = serviceController1.workFlow;
        final workId = wf.isNotEmpty ? wf.last['id'] as int? : null;
        await _openEndDaySheet(workId);
        return;
      }
      // Auto-enroute (legacy Next Call flow).
      if (widget.autoEnroute && [2, 11].contains(statusValue)) {
        handleServiceUpdate(4, null);
      }
    });
  }

  final List<TextEditingController> otpControllers =
      List.generate(4, (index) => TextEditingController());
  String? otp;
  final ImagePicker _checklistImagePicker = ImagePicker();
  // Local, unsaved checklist edits keyed by item id. Nothing is posted to the
  // server until the engineer taps "Save Checklist" — one request for all
  // staged items instead of one request per tap.
  final Map<int, Map<String, dynamic>> _checklistEdits = {};
  bool _savingChecklist = false;
  bool _fseStepBusy = false;

  Future<void> _fetchData() async {
    final sid = service.serviceRequestId ?? 0;
    await serviceController1.getWorkflow(context, sid);
    // Full listing so Spare tab stays in sync; detail UI filters by service.
    await spareController.refreshSpareListing(context);
    await serviceController1.getfeedback(context, sid);
    await serviceController1.getChecklist(context, sid);

    if (serviceController1.workFlow.isNotEmpty) {
      final lastStatus = serviceController1.workFlow.last['track_status'];
      if (trackStatus.value != lastStatus) {
        trackStatus.value = lastStatus;
      }
    }
  }

  String _ynLabel(dynamic v) {
    final s = (v ?? '').toString().trim().toUpperCase();
    if (s == 'Y' || s == 'YES' || s == '1') return 'Yes';
    if (s == 'N' || s == 'NO' || s == '0') return 'No';
    if (s.isEmpty) return '--';
    return v.toString();
  }

  String? location;
  String? address;

  Future<void> getCurrentLocation() async {
    final loc = await VisitLocation.fetch();
    if (!mounted || loc.location == null) return;
    setState(() {
      location = loc.location;
      address = loc.address;
    });
  }

  bool _showOtpTextField = false;
  final TextEditingController _customerSignNameController =
      TextEditingController();

  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _startController = TextEditingController();
  final TextEditingController _endController = TextEditingController();
  final TextEditingController _faultController = TextEditingController();
  final TextEditingController _activityController = TextEditingController();
  final TextEditingController _resolutionController = TextEditingController();

  EnginnerserviceController serviceController =
      Get.put(EnginnerserviceController());
  ServiceController serviceController1 = Get.put(ServiceController());
  var rejected = false.obs;
  var trackStatus = 0.obs;
  final RxBool _isOnsite = false.obs;
  // Flipped true once the initial workflow fetch completes (or is skipped).
  final RxBool _workflowLoaded = false.obs;
  // True when "Next Call" pressed — after end, prompt user to pick next service.
  bool _isNextCall = false;
  // The next service picked BEFORE ending current one (Next Call flow).
  Map<String, dynamic>? _pendingNextService;

  Timer? _timer;
  int _secondsRemaining = 30;
  bool _canResend = false;

  void _startCountdown() {
    setState(() {
      _secondsRemaining = 30;
      _canResend = false;
    });

    _timer?.cancel(); // Cancel previous timer if any
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
        setState(() {
          _canResend = true;
        });
      }
    });
  }

  void _resendOtp() {
    if (!_canResend) return;

    // Call your OTP API here
    print("Resending OTP...");

    // Restart countdown
    _startCountdown();
  }

  List<String> statusFilters = [
    'Functional',
    'Non-Functional',
    'Partially Functional'
  ];

  String? selectedStatusCode;
  bool replaced = false;

  bool isWorkexpanded = false;
  final Set<String> _expanded = {
    'header',
    'service',
    // 'customer',
    // 'equipment',
    // 'spares',
  };

  EnginnerSpareController spareController = Get.put(EnginnerSpareController());

  void _toggleSection(String key) {
    setState(() {
      if (_expanded.contains(key)) {
        _expanded.remove(key);
      } else {
        _expanded.add(key);
      }
    });
  }


  @override
  void dispose() {
    _timer?.cancel();
    _bookCtrl.dispose();
    super.dispose();
  }

  bool get _isPrimaryEngineer => isPrimaryEngineer(_data, _myUserId);

  Future<void> _saveBookField() async {
    final sid = service.serviceRequestId;
    if (sid == null || _bookBusy) return;
    setState(() => _bookBusy = true);
    try {
      final response = await serviceController.updateBookField(
          context, sid, _bookCtrl.text.trim());
      if (!mounted) return;
      final ok = response['success'] == true;
      CommonStyles.showSnackbar(
        status: ok,
        message: response['message']?.toString() ??
            (ok ? 'Book field saved' : 'Could not save book field'),
      );
      if (ok) {
        setState(() {
          _data['book_field'] = _bookCtrl.text.trim();
          _rebuildService();
        });
      }
    } finally {
      if (mounted) setState(() => _bookBusy = false);
    }
  }

  Future<void> _openMilestones() async {
    final id = service.serviceRequestId;
    if (id == null) {
      CommonStyles.showSnackbar(
          status: false, message: 'Service id missing');
      return;
    }
    await serviceController.fetchServiceActions(context, id);
    if (!mounted) return;
    showModalBottomSheet(
      useSafeArea: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ServiceMilestoneSheet(
        actions: serviceController.serviceActions,
      ),
    );
  }

  Future<void> _viewParentService() async {
    await ServiceReopenParent.openParent(
      context,
      data: Map<String, dynamic>.from(service.raw),
      controller: serviceController1,
      buildDetail: (parent) => EngineerViewRequest(
        data: parent,
        engineerStatus: widget.engineerStatus,
        custid: widget.custid,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.hwBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.hwSlate900,
        surfaceTintColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.hwSlate200),
        ),
        title: Text(
          (service.serviceNoPrefix == null ||
                  '${service.serviceNoPrefix}'.trim().isEmpty ||
                  '${service.serviceNoPrefix}' == 'null')
              ? 'Service Request'
              : '${service.serviceNoPrefix}',
          style: GoogleFonts.inter(
            fontSize: 16,
            color: AppColors.hwSlate900,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (ServiceReopenParent.isReopen(service.raw))
            IconButton(
              tooltip: 'View Parent Service',
              icon: const Icon(Icons.call_split_outlined),
              onPressed: _viewParentService,
            ),
          if (_canCompleteService)
            IconButton(
              tooltip: 'Service Complete',
              icon: const Icon(Icons.task_alt_rounded),
              onPressed: _openServiceCompleteFlow,
            ),
          IconButton(
            tooltip: 'Call Milestones',
            icon: const Icon(Icons.timeline),
            onPressed: () => _openMilestones(),
          ),
          // IconButton(
          //   tooltip: 'Close',
          //   icon: const Icon(Icons.close_rounded),
          //   onPressed: () {
          //     if (Navigator.of(context).canPop()) {
          //       Navigator.of(context).pop();
          //     } else {
          //       Get.back();
          //     }
          //   },
          // ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            await _fetchData();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ServiceReopenParentBanner(
                    data: Map<String, dynamic>.from(service.raw),
                    onViewParent: ServiceReopenParent.isReopen(service.raw)
                        ? _viewParentService
                        : null,
                    showReopenHint: service.raw['can_reopen'] == true,
                  ),
                ),
                ServiceDetailHeader(
                  equipment: (service.equipmentName ?? '--').toString(),
                  serviceCode: (service.serviceNoPrefix ?? 'Service').toString(),
                  status: _parseInt(_data['service_status']) >= 0
                      ? _parseInt(_data['service_status'])
                      : (service.serviceStatus ?? 0),
                  typeLabel: _serviceTypeLabel,
                  isReopen: _isReopenService,
                  metaLine:
                      service.requestBy ?? '--',
                ),
                // Padding(
                //   padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                //   child: Obx(() {
                //     final list = serviceController1.workFlow;
                //     final Map<String, dynamic>? last = list.isEmpty
                //         ? null
                //         : Map<String, dynamic>.from(list.last as Map);
                //     return FseStatusTimeline(
                //       serviceStatus: service.serviceStatus ??
                //           int.tryParse(
                //               '${widget.data['service_status'] ?? 0}') ??
                //           0,
                //       workflow: last,
                //     );
                //   }),
                // ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      _expandSection(
                        keyName: 'service',
                        title: 'Service',
                        child: _serviceSection(),
                      ),
                      _expandSection(
                        keyName: 'customer',
                        title: 'Customer',
                        child: _customerSection(),
                      ),
                      _expandSection(
                        keyName: 'equipment',
                        title: 'Equipment',
                        child: _equipmentSection(),
                      ),
                      _expandSection(
                        keyName: 'workflow',
                        title: 'Visit Log',
                        child: _workflowSection(),
                      ),
                      _expandSection(
                        keyName: 'spares',
                        title: 'Spares',
                        trailing: Obx(() {
                          final pending = _pendingSpareCount;
                          if (pending == 0) return const SizedBox.shrink();
                          return _sparePill(
                            '$pending pending',
                            bg: Colors.red.shade50,
                            fg: Colors.red.shade700,
                          );
                        }),
                        child: _sparesSection(),
                      ),
                      _expandSection(
                        keyName: 'checklist',
                        title: 'Closing Checklist',
                        child: _checklistSection(),
                      ),
                      _expandSection(
                        keyName: 'feedback',
                        title: 'Feedback',
                        child: _feedbackSection(),
                      ),
                      _expandSection(
                        keyName: 'report',
                        title: service.serviceType == 2
                            ? 'PMS Report'
                            : 'Service Report',
                        child: _reportSection(),
                      ),
                      if (widget.engineerStatus == 3) rejectedWidget(),
                      if (_isPrimaryEngineer &&
                          (widget.close || _canCompleteService))
                        close(),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomActionBar(),
    );
  }

  Widget _expandSection({
    required String keyName,
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
    final open = _expanded.contains(keyName);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hwSlate200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (open)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(width: 3, color: AppColors.primary),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: () => _toggleSection(keyName),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.hwSlate900,
                          ),
                        ),
                      ),
                      if (trailing != null) ...[
                        trailing,
                        const SizedBox(width: 8),
                      ],
                      Icon(
                        open
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: AppColors.hwSlate,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
              if (open) ...[
                const Divider(height: 1, color: AppColors.hwSlate100),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: child,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _kv(String label, String? value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.hwSlate,
              ),
            ),
          ),
          Expanded(
            child: Text(
              (value == null || value.trim().isEmpty || value == 'null')
                  ? '--'
                  : value,
              textAlign: TextAlign.right,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.hwSlate900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kvGrid(List<List<String?>> items) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final left = items[i];
      final right = i + 1 < items.length ? items[i + 1] : null;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _gridCell(left[0]!, left[1])),
              const SizedBox(width: 12),
              Expanded(
                child: right == null
                    ? const SizedBox.shrink()
                    : _gridCell(right[0]!, right[1]),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _gridCell(String label, String? value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 11, color: AppColors.hwSlate),
        ),
        const SizedBox(height: 2),
        Text(
          (value == null || value.trim().isEmpty || value == 'null')
              ? '--'
              : value,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.hwSlate900,
          ),
        ),
      ],
    );
  }

  Widget _emptyNote(String msg) {
    return Text(
      msg,
      style: GoogleFonts.inter(fontSize: 12, color: AppColors.hwSlate),
    );
  }

  bool get _isReopenService => ServiceReopenParent.isReopen(service.raw);

  String get _serviceTypeLabel =>
      _isReopenService ? 'Reopen' : getServiceText(service.serviceType ?? 0);

  Widget _serviceSection() {
    final status = service.serviceStatus ?? 0;
    final statusLabel = widget.engineerStatus == 2
        ? getStatusText(status, null)
        : (widget.engineerStatus == 0 ? 'Pending' : 'Rejected');
    String? bookFor;
    if (service.serviceType == 1) {
      bookFor = service.bookType == '1'
          ? 'Breakdown'
          : service.bookType == '2'
              ? 'Functional Issue'
              : 'Others';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_isReopenService) ...[
          _kv('Request Type', 'Reopen'),
          if (ServiceReopenParent.parentServiceId(service.raw) != null)
            ServiceParentLinkRow(
              parentCode: ServiceReopenParent.parentCode(service.raw),
              onTap: _viewParentService,
            ),
          const SizedBox(height: 4),
        ],
        _kvGrid([
          ['Type', _serviceTypeLabel],
          ['Date', service.serviceDate?.toString()],
          // ['Status', statusLabel],
          ['SAP type', spareRequestTypeLabel(service.raw)],
          if (bookFor != null) ['Book For',  service.bookField ?? '--'],
        ]),
        // if ((service.bookField ?? '').trim().isNotEmpty)
        //   _kv('Details', service.bookField),

        // if (service.serviceType == 3) ...[
        //   _kv(
        //     'Enquiry On',
        //     service.enquiryType == '1'
        //         ? 'Negotiation'
        //         : service.enquiryType == '2'
        //             ? 'Quotation'
        //             : 'Product Info',
        //   ),
        //   _kv('Hospital', service.hospital),
        //   _kv('Department', service.department),
        //   _kv('Product', service.product),
        //   if (service.enquiryField != null) _kv('Detail', service.enquiryField),
        // ],
        if ((service.remarks ?? '').toString().trim().isNotEmpty)
          _kv('Remarks', service.remarks),
        if (_isPrimaryEngineer && service.serviceType == 1) ...[
          const SizedBox(height: 8),
          TextField(
            controller: _bookCtrl,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(
              isDense: true,
              labelText: 'Book field',
              hintText: 'Correct this if the customer chose the wrong one',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _bookBusy ? null : _saveBookField,
              child: const Text('Save book field'),
            ),
          ),
        ],
        if (service.engineers.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Engineers',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.hwSlate900,
            ),
          ),
          const SizedBox(height: 6),
          ...service.engineers.map<Widget>((product) {
            final name = '${product['name'] ?? '--'}';
            final mobile = '${product['mobile'] ?? '--'}';
            final statusText = product['status'] == 3
                ? 'Rejected'
                : product['status'] == 2
                    ? 'Approved'
                    : 'Pending';
            final st = (product['is_primary'] == 1 || product['is_primary'] == '1')
                ? 'Primary · $statusText'
                : 'Secondary · $statusText';
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$name  ·  $mobile',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.hwSlate900,
                      ),
                    ),
                  ),
                  Text(
                    st,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: product['status'] == 2
                          ? AppColors.pillGreenFg
                          : product['status'] == 3
                              ? AppColors.pillRedFg
                              : AppColors.pillAmberFg,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _customerSection() {
    final customer = _customerDisplayName();
    final site = _siteContactName();
    final phone = _customerContactPhone();
    if (customer == null && site == null && service.requestBy == null) {
      return _emptyNote('No customer details');
    }
    return Column(
      children: [
        if (customer != null) _kv('Customer', customer),
        if (site != null) _kv('Site contact', site),
        if (phone != null) _kv('Contact', phone),
        if ((service.requestBy ?? '').trim().isNotEmpty)
          _kv('Raised by', service.requestBy),
      ],
    );
  }

  String? _nonEmpty(dynamic v) {
    final s = '${v ?? ''}'.trim();
    if (s.isEmpty || s == '--' || s.toLowerCase() == 'null') return null;
    return s;
  }

  String? _customerDisplayName() {
    return _nonEmpty(service['customer_name']) ?? _nonEmpty(service.hospital);
  }

  String? _siteContactName() {
    return _nonEmpty(service['site_contact_name']);
  }

  String? _customerContactPhone() {
    return _nonEmpty(service['site_contact_mobile']) ??
        _nonEmpty(service['customer_mobile']);
  }

  /// Person who signs the close sheet — site contact / customer, never the raiser.
  String _customerSignerName() {
    final raised = (service.requestBy ?? '').trim().toLowerCase();
    for (final raw in [
      service['customer_sign_name'],
      service['site_contact_name'],
      service['customer_name'],
    ]) {
      final s = _nonEmpty(raw);
      if (s == null) continue;
      if (raised.isNotEmpty && s.toLowerCase() == raised) continue;
      return s;
    }
    return '';
  }

  Widget _equipmentSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _kvGrid([
          ['Equipment', service.equipmentName],
          ['Principle', service.equipmentPrinciple],
          ['Model', service.model],
          ['Serial No', service.serialNo],
          ['Region', service.region],
          ['Warranty', service.expiryOfWarranty],
          ['Contract', service.typeOfContract],
          ['Contract End', service.contractEndDate],
        ]),
        if (service.warrantyStatus == 1)
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Under Warranty',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        if (service.warrantyStatus == 0 && service.contractStatus == 1)
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Under Contract',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
      ],
    );
  }

  Widget _workflowSection() {
    return Obx(() {
      final list = serviceController1.workFlow;
      if (list.isEmpty) {
        return _emptyNote('No workflow recorded yet');
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int index = 0; index < list.length; index++) ...[
            if (index > 0)
              const Divider(height: 18, color: AppColors.hwSlate100),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Visit ${index + 1}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.hwSlate900,
                ),
              ),
            ),
            const SizedBox(height: 6),
            buildRow('Enroute', '${list[index]['enroute_date_time'] ?? '--'}'),
            buildRow('Onsite', '${list[index]['onsite_date_time'] ?? '--'}'),
            buildRow('Start', '${list[index]['start_date_time'] ?? '--'}'),
            buildRow('End', '${list[index]['end_date_time'] ?? '--'}'),
            buildRow('Equipment Status', '${list[index]['equ_status'] ?? '--'}'),
            buildRow('Spare Replaced', '${list[index]['spare_replaced'] ?? '--'}'),
            if (list[index]['fault'] != null)
              buildText('Fault: ${list[index]['fault']}'),
            if (list[index]['activity'] != null)
              buildText('Activity: ${list[index]['activity']}'),
            if (list[index]['resolution'] != null)
              buildText('Resolution: ${list[index]['resolution']}'),
          ],
        ],
      );
    });
  }

  Future<void> _openSpareRequestSheet() async {
    final sid = service.serviceRequestId;
    if (sid == null) {
      CommonStyles.showSnackbar(
          status: false, message: 'Service id missing');
      return;
    }
    await showModalBottomSheet<bool>(
      useSafeArea: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
        ),
        child: SpareRequest(
          serviceId: sid,
          data: widget.data,
        ),
      ),
    );
    if (!mounted) return;
    // Keep Spare tab listing current (null = full listing URL).
    await spareController.refreshSpareListing(context);
  }

  Future<void> _cancelSpare(Map<String, dynamic> spare) async {
    final rawId = spare['id'];
    final spareId = rawId is int ? rawId : int.tryParse('${rawId ?? ''}');
    if (spareId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel spare request?'),
        content: const Text(
          'This spare request is no longer required and will be cancelled.',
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
      LoadingOverlay.show('Cancelling spare request');
      final response = await spareController.CancelSpareRequest(context, {
        'id': spareId,
        'reason': 'Cancelled by engineer',
      });
      LoadingOverlay.hide();
      if (!mounted) return;
      CommonStyles.showSnackbar(
        status: response['success'] == true,
        message: response['message']?.toString() ??
            (response['success'] == true
                ? 'Spare cancelled'
                : 'Something went wrong'),
      );
      if (response['success'] == true) {
        await spareController.refreshSpareListing(context);
      }
    } catch (_) {
      LoadingOverlay.hide();
      if (mounted) {
        CommonStyles.showSnackbar(
            status: false, message: 'Something went wrong');
      }
    }
  }

  Widget _sparesSection() {
    final canRequest = ![3, 9, 10].contains(service.serviceStatus ?? -1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Obx(() {
          final sid = service.serviceRequestId;
          final list = spareController.filteredList.where((e) {
            if (e is! Map) return false;
            if (_isHoldingSpare(e)) return false;
            if (sid == null) return true;
            final s = e['service_id'] ?? e['serviceId'];
            return s == sid || '$s' == '$sid';
          }).toList();
          if (list.isEmpty) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _emptyNote('No spare requests yet'),
            );
          }
          return Column(
            children: [
              for (int i = 0; i < list.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _spareCard(Map<String, dynamic>.from(list[i]), i),
              ],
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.hwSlate100),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        list.any((e) =>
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
                      spareTotalToPayLabel(list),
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.hwSlate900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          );
        }),
        if (canRequest)
          SizedBox(
            height: 42,
            child: ElevatedButton.icon(
              onPressed: _openSpareRequestSheet,
              icon: const Icon(Icons.add_circle_outline, size: 18),
              label: const Text('Request / use stock'),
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
    );
  }

  int _intOfSpare(dynamic v, [int fallback = 0]) => jsonInt(v, fallback);

  // Single lifecycle badge instead of separate approval/fulfillment pills:
  // Raised -> Approved -> Dispatched -> Reached -> Closed/Returned, with
  // Rejected/Cancelled/RMA Closed as terminal alternates.
  ({String label, Color bg, Color fg}) _spareLifecycleBadge(
      int status, int fulfillment, bool isUnusedReturn) {
    switch (status) {
      case 0:
        return (label: 'Raised', bg: AppColors.pillAmberBg, fg: AppColors.pillAmberFg);
      case 2:
        return (label: 'Rejected', bg: AppColors.pillRedBg, fg: AppColors.pillRedFg);
      case 4:
        return (label: 'RMA Closed', bg: AppColors.hwSlate100, fg: AppColors.hwSlate);
      case 5:
        return (label: 'Cancelled', bg: AppColors.hwSlate100, fg: AppColors.hwSlate);
    }
    // status == 1 (Approved) or 3 (RMA Generated) — follow dispatch progress.
    switch (fulfillment) {
      case 1:
        return (label: 'Dispatched', bg: AppColors.pillBlueBg, fg: AppColors.pillBlueFg);
      case 2:
        return (label: 'Reached', bg: AppColors.pillBlueBg, fg: AppColors.pillBlueFg);
      case 3:
        return (label: 'Return pending', bg: AppColors.pillAmberBg, fg: AppColors.pillAmberFg);
      case 4:
        return (
          label: isUnusedReturn ? 'Returned' : 'Closed',
          bg: AppColors.pillGreenBg,
          fg: AppColors.pillGreenFg
        );
      default:
        return (label: 'Awaiting dispatch', bg: AppColors.hwSlate100, fg: AppColors.hwSlate);
    }
  }

  Widget _sparePill(String label, {required Color bg, required Color fg}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }

  Widget _spareCard(Map<String, dynamic> spare, int index) {
    final status = _intOfSpare(spare['status']);
    final fulfillment = _intOfSpare(spare['fulfillment_status']);
    final usageType = '${spare['usage_type'] ?? ''}'.toLowerCase();
    final isUnusedReturn = usageType == 'unused_return';
    final isReturnClosed =
        fulfillment == 4 && _intOfSpare(spare['old_part_return_status']) == 1;
    final defective = '${spare['defective_sr_no'] ?? ''}'.trim();
    // Single lifecycle badge: Raised -> Approved -> Dispatched -> Reached ->
    // Closed/Returned, with Rejected/Cancelled as terminal alternates —
    // instead of showing the approval status and dispatch status separately.
    final holdQty = _intOfSpare(spare['held_qty']);
    final badge = holdQty > 0
        ? (
            label: 'Holding $holdQty',
            bg: AppColors.pillAmberBg,
            fg: AppColors.pillAmberFg
          )
        : usageType == 'from_stock'
            ? (
                label: 'From stock',
                bg: AppColors.pillGreenBg,
                fg: AppColors.pillGreenFg
              )
            : _spareLifecycleBadge(status, fulfillment, isUnusedReturn);
    final active = status == 1 || status == 3; // approved / RMA generated

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.hwSlate100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${spare['spare_item'] ?? 'Spare ${index + 1}'}',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.hwSlate900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _sparePill(badge.label, bg: badge.bg, fg: badge.fg),
            ],
          ),
          const SizedBox(height: 8),
          // _kv('Model', '${spare['model'] ?? '--'}'),
          _kv('Part No', '${spare['partNo'] ?? '--'}'),
          _kv('Quantity', '${spare['quantity'] ?? '--'}'),
          if ('${spare['new_spare_sno'] ?? ''}'.trim().isNotEmpty)
            _kv('New serial', '${spare['new_spare_sno']}'),
          if ('${spare['defective_sr_no'] ?? ''}'.trim().isNotEmpty)
            _kv('Defective serial (old)', '${spare['defective_sr_no']}'),
          if (_intOfSpare(spare['used_qty']) +
                  _intOfSpare(spare['held_qty']) +
                  _intOfSpare(spare['returned_qty']) >
              0)
            _kv(
              'Used / hold / return',
              '${_intOfSpare(spare['used_qty'])} / ${_intOfSpare(spare['held_qty'])} / ${_intOfSpare(spare['returned_qty'])}',
            ),
          // _kv('Qty available', '${spare['sap_stock'] ?? '--'}'),
          _kv('Price', formatSpareMoney(spare['sap_price'])),
          // _kv('Request type', spareRequestTypeLabel(spare)),
          // _kv('Price to pay', spareToPayLabel(spare)),
          _kv('Requested On', '${spare['created_at'] ?? '--'}'),
          // if (defective.isNotEmpty) _kv('Defective S/No', defective),
          if ('${spare['remark'] ?? ''}'.trim().isNotEmpty)
            _kv('Remarks', '${spare['remark']}'),
          if (active && fulfillment >= 1) ...[
            _kv('Courier', '${spare['courier_name'] ?? '--'}'),
            _kv('Tracking No', '${spare['tracking_no'] ?? '--'}'),
            _kv('SAP Doc No', '${spare['sap_doc_no'] ?? '--'}'),
            _kv('Dispatched On', '${spare['dispatch_date'] ?? '--'}'),
            _kv('Dispatched By', '${spare['dispatched_by'] ?? '--'}'),
            if ('${spare['dispatch_remark'] ?? ''}'.trim().isNotEmpty)
              _kv('Dispatch Remark', '${spare['dispatch_remark']}'),
          ],
          if (active &&
              (fulfillment >= 2 || spareReceivedOn(spare).isNotEmpty))
            _kv(
              'Received On',
              spareReceivedOn(spare).isEmpty ? '--' : spareReceivedOn(spare),
            ),
          if (active && spareReceivedBy(spare).isNotEmpty)
            _kv('Received By', spareReceivedBy(spare)),
          if (usageType.isNotEmpty)
            _kv(
              'Disposition',
              usageType == 'from_stock'
                  ? 'Used from holding stock'
                  : usageType == 'unused_return'
                      ? 'Return (Unused)'
                      : usageType == 'mixed'
                          ? 'Partial use'
                          : 'Used',
            ),
          if (fulfillment == 3 || isReturnClosed) ...[
            if (isUnusedReturn) ...[
              _kv('Unused spare',
                  isReturnClosed ? 'Returned' : 'Return pending'),
              if (isReturnClosed) ...[
                _kv('Returned On', '${spare['old_part_returned_at'] ?? '--'}'),
                if ('${spare['old_part_return_tracking'] ?? ''}'.trim().isNotEmpty)
                  _kv('Return Tracking', '${spare['old_part_return_tracking']}'),
              ],
            ],
            // Defective / old-part return paused
            // _kv(isUnusedReturn ? 'Unused spare' : 'Old part',
            //     isReturnClosed ? 'Returned' : 'Return pending'),
          ],
          if (status == 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                width: double.infinity,
                height: 34,
                child: OutlinedButton.icon(
                  onPressed: () => _cancelSpare(spare),
                  icon: const Icon(Icons.cancel_outlined, size: 15),
                  label: const Text('Cancel spare request'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                    side: BorderSide(color: Colors.red.shade300),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ),
          if (active && fulfillment == 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                width: double.infinity,
                height: 34,
                child: ElevatedButton.icon(
                  onPressed: () => _markSpareReached(spare),
                  icon: const Icon(Icons.check_circle_outline, size: 15),
                  label: const Text('Spare reached'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ),
          if (active && fulfillment == 2)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                width: double.infinity,
                height: 34,
                child: ElevatedButton(
                  onPressed: () => _markSpareUsed(spare),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Record used / hold / return'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _markSpareReached(Map<String, dynamic> spare) async {
    final rawId = spare['id'];
    final spareId = rawId is int ? rawId : int.tryParse('${rawId ?? ''}');
    if (spareId == null) return;

    try {
      await Future<void>.delayed(const Duration(milliseconds: 80));
      if (!mounted) return;
      LoadingOverlay.show('Updating spare status');
      final response =
          await spareController.MarkSpareReceived(context, {'id': spareId});
      LoadingOverlay.hide();
      if (!mounted) return;
      CommonStyles.showSnackbar(
        status: response['success'] == true,
        message: response['message']?.toString() ??
            (response['success'] == true
                ? 'Spare marked as received'
                : 'Something went wrong'),
      );
      if (response['success'] == true) {
        await spareController.refreshSpareListing(context);
      }
    } catch (_) {
      LoadingOverlay.hide();
      if (mounted) {
        CommonStyles.showSnackbar(
            status: false, message: 'Something went wrong');
      }
    }
  }

  Future<void> _markSpareUsed(Map<String, dynamic> spare) async {
    final rawId = spare['id'];
    final spareId = rawId is int ? rawId : int.tryParse('${rawId ?? ''}');
    if (spareId == null) return;

    final qty = _intOfSpare(spare['quantity'], 1);
    final split = await showSpareDispositionDialog(
      context: context,
      receivedQty: qty < 1 ? 1 : qty,
      partLabel: '${spare['spare_item'] ?? spare['item_code'] ?? 'Spare'}',
    );
    if (split == null || !mounted) return;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (!mounted) return;

    try {
      LoadingOverlay.show('Updating spare status');
      final response = await spareController.MarkSpareUsed(context, {
        'id': spareId,
        'used_qty': split.usedQty,
        'hold_qty': split.holdQty,
        'return_qty': split.returnQty,
        'new_spare_sno': split.serialIn,
        'defective_sr_no': split.serialOut,
        'remark': split.remark,
      });
      LoadingOverlay.hide();
      if (!mounted) return;
      CommonStyles.showSnackbar(
        status: response['success'] == true,
        message: response['message']?.toString() ??
            (response['success'] == true
                ? 'Spare usage recorded'
                : 'Something went wrong'),
      );
      if (response['success'] == true) {
        await spareController.refreshSpareListing(context);
        await spareController.loadEngineerStock(context);
      }
    } catch (_) {
      LoadingOverlay.hide();
      if (mounted) {
        CommonStyles.showSnackbar(
            status: false, message: 'Something went wrong');
      }
    }
  }

  // Effective (server + staged local edit) state for a checklist item.
  bool _checklistItemCompleted(Map<String, dynamic> item, int id) {
    final edit = _checklistEdits[id];
    if (edit != null) return edit['isCompleted'] == true;
    return item['is_completed'] == 1 || item['is_completed'] == true;
  }

  Widget _checklistSection() {
    return Obx(() {
      if (serviceController1.checklistLoading.value) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Loading checklist…',
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.hwSlate),
          ),
        );
      }

      final items = <Map<String, dynamic>>[];
      for (final raw in serviceController1.checklist) {
        if (raw is Map) {
          items.add(Map<String, dynamic>.from(raw));
        }
      }
      if (items.isEmpty) {
        return _emptyNote('No checklist required for this equipment');
      }

      final total = items.length;
      final done = items.where((it) {
        final id = _itemId(it);
        return _checklistItemCompleted(it, id);
      }).length;
      final pending = _checklistEdits.isNotEmpty
          ? items
              .where((it) {
                final id = _itemId(it);
                return (it['is_required'] == 1 ||
                        it['is_required'] == true ||
                        it['is_required'] == '1') &&
                    !_checklistItemCompleted(it, id);
              })
              .length
          : serviceController1.checklistRequiredPending.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$done / $total completed',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.hwSlate900,
                ),
              ),
              if (pending > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$pending required pending',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.red.shade700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (final item in items) _checklistItemTile(item),
          if (_isPrimaryEngineer && _checklistEdits.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton.icon(
                onPressed: _savingChecklist ? null : _saveChecklist,
                icon: _savingChecklist
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined, size: 18),
                label: Text(_savingChecklist
                    ? 'Saving…'
                    : 'Save Checklist (${_checklistEdits.length})'),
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
        ],
      );
    });
  }

  int? _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? ''}');
  }

  int _itemId(Map<String, dynamic> item) {
    final id = _asInt(item['id']) ?? 0;
    if (id > 0) return id;
    return _asInt(item['template_item_id']) ??
        _asInt(item['sort_order']) ??
        0;
  }

  Widget _checklistItemTile(Map<String, dynamic> item) {
    final id = _itemId(item);
    final edit = _checklistEdits[id];
    final unsaved = edit != null;
    final completed = _checklistItemCompleted(item, id);
    final required = item['is_required'] == 1 || item['is_required'] == true;
    final title = (item['title'] ?? '').toString();
    final value = (edit?['value'] ?? item['value'] ?? '').toString().trim();
    final remark = (edit?['remark'] ?? item['remark'] ?? '').toString().trim();
    final hasPhoto = edit?['photo'] != null ||
        (item['photo'] ?? '').toString().trim().isNotEmpty;
    final requireValue =
        item['require_value'] == 1 || item['require_value'] == true;
    final requireRemark =
        item['require_remark'] == 1 || item['require_remark'] == true;
    final requirePhoto =
        item['require_photo'] == 1 || item['require_photo'] == true;
    final needsSheet = requireValue || requireRemark || requirePhoto;

    return InkWell(
      onTap: !_isPrimaryEngineer
          ? null
          : () {
        if (needsSheet) {
          _openChecklistItemSheet(item);
        } else {
          setState(() {
            _checklistEdits[id] = {
              ..._checklistEdits[id] ?? {},
              'isCompleted': !completed,
            };
          });
        }
      },
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              completed
                  ? (unsaved ? Icons.check_circle_outline : Icons.check_circle)
                  : Icons.radio_button_unchecked,
              size: 20,
              color: completed
                  ? (unsaved ? Colors.orange : Colors.green)
                  : (required ? Colors.red.shade300 : AppColors.hwSlate200),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    required ? '$title *' : title,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.hwSlate900,
                    ),
                  ),
                  if (completed &&
                      (value.isNotEmpty || remark.isNotEmpty || hasPhoto ||
                          unsaved))
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        [
                          if (value.isNotEmpty) value,
                          if (remark.isNotEmpty) remark,
                          if (hasPhoto) 'Photo attached',
                          if (unsaved) 'not yet saved',
                        ].join(' · '),
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: unsaved ? Colors.orange.shade800 : AppColors.hwSlate,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (needsSheet)
              Icon(Icons.chevron_right, size: 18, color: AppColors.hwSlate200),
          ],
        ),
      ),
    );
  }

  Future<void> _openChecklistItemSheet(Map<String, dynamic> item) async {
    final itemId = _itemId(item);
    if (itemId <= 0) return;
    final existingEdit = _checklistEdits[itemId];
    final requireValue =
        item['require_value'] == 1 || item['require_value'] == true;
    final requireRemark =
        item['require_remark'] == 1 || item['require_remark'] == true;
    final requirePhoto =
        item['require_photo'] == 1 || item['require_photo'] == true;
    final alreadyCompleted = existingEdit != null
        ? existingEdit['isCompleted'] == true
        : (item['is_completed'] == 1 || item['is_completed'] == true);
    final valueCtrl = TextEditingController(
        text: (existingEdit?['value'] ?? item['value'] ?? '').toString());
    final remarkCtrl = TextEditingController(
        text: (existingEdit?['remark'] ?? item['remark'] ?? '').toString());
    final existingPhoto = (item['photo'] ?? '').toString().trim();
    File? pickedPhoto = existingEdit?['photo'] as File?;

    await showModalBottomSheet<void>(
      useSafeArea: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final bottom = MediaQuery.of(sheetCtx).viewInsets.bottom +
            hwNavBarInset(sheetCtx);
        return Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: StatefulBuilder(
            builder: (ctx, setSheet) {
              Future<void> pickPhoto(ImageSource source) async {
                final img = await _checklistImagePicker.pickImage(
                  source: source,
                  imageQuality: 70,
                );
                if (img != null) {
                  setSheet(() => pickedPhoto = File(img.path));
                }
              }

              void stage(bool markComplete) {
                if (markComplete) {
                  if (requireValue && valueCtrl.text.trim().isEmpty) {
                    CommonStyles.showSnackbar(
                        status: false,
                        message: 'A value is required for this item');
                    return;
                  }
                  if (requireRemark && remarkCtrl.text.trim().isEmpty) {
                    CommonStyles.showSnackbar(
                        status: false,
                        message: 'A remark is required for this item');
                    return;
                  }
                  if (requirePhoto &&
                      pickedPhoto == null &&
                      existingPhoto.isEmpty) {
                    CommonStyles.showSnackbar(
                        status: false,
                        message: 'A photo is required for this item');
                    return;
                  }
                }
                setState(() {
                  _checklistEdits[itemId] = {
                    'isCompleted': markComplete,
                    if (valueCtrl.text.trim().isNotEmpty)
                      'value': valueCtrl.text.trim(),
                    if (remarkCtrl.text.trim().isNotEmpty)
                      'remark': remarkCtrl.text.trim(),
                    if (pickedPhoto != null) 'photo': pickedPhoto,
                  };
                });
                Navigator.of(ctx).pop();
              }

              return Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.85,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (item['title'] ?? '').toString(),
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hwSlate900,
                        ),
                      ),
                      if ((item['description'] ?? '')
                          .toString()
                          .trim()
                          .isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item['description'].toString(),
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.hwSlate,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (requireValue) ...[
                        TextField(
                          controller: valueCtrl,
                          decoration: InputDecoration(
                            labelText: (item['value_unit'] ?? '')
                                    .toString()
                                    .trim()
                                    .isNotEmpty
                                ? 'Value (${item['value_unit']})'
                                : 'Value',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (requireRemark) ...[
                        TextField(
                          controller: remarkCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Remark',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (requirePhoto) ...[
                        if (pickedPhoto != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              pickedPhoto!,
                              height: 140,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          )
                        else if (existingPhoto.isNotEmpty)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              existingPhoto,
                              height: 140,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => pickPhoto(ImageSource.camera),
                                icon:
                                    const Icon(Icons.camera_alt_outlined, size: 18),
                                label: const Text('Camera'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => pickPhoto(ImageSource.gallery),
                                icon: const Icon(Icons.photo_outlined, size: 18),
                                label: const Text('Gallery'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      Row(
                        children: [
                          if (alreadyCompleted) ...[
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => stage(false),
                                child: const Text('Mark as Pending'),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: () => stage(true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Mark as Complete'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _saveChecklist() async {
    if (_checklistEdits.isEmpty) return;
    setState(() => _savingChecklist = true);

    final items = <Map<String, dynamic>>[];
    final photos = <int, File>{};
    _checklistEdits.forEach((id, edit) {
      if (id <= 0) return;
      items.add({
        'id': id,
        'is_completed': edit['isCompleted'] == true,
        if (edit['value'] != null) 'value': edit['value'],
        if (edit['remark'] != null) 'remark': edit['remark'],
      });
      if (edit['photo'] != null) photos[id] = edit['photo'] as File;
    });

    final sid = service.serviceRequestId ?? 0;
    final response = await serviceController1.saveChecklistBatch(
      context,
      items,
      photos,
      serviceId: sid > 0 ? sid : null,
    );
    if (!mounted) return;
    setState(() => _savingChecklist = false);
    final ok = response['success'] == true;
    CommonStyles.showSnackbar(
      status: ok,
      message: response['message']?.toString() ??
          (ok ? 'Checklist saved' : 'Failed to save checklist'),
    );
    if (ok) {
      setState(() => _checklistEdits.clear());
      if (sid > 0) {
        await serviceController1.getChecklist(context, sid);
      }
    }
  }

  Widget _feedbackSection() {
    return Obx(() {
      if (serviceController1.feedbackLoading.value) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Loading customer feedback…',
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.hwSlate),
          ),
        );
      }

      final list = serviceController1.feedback;
      final closing =
          (service.feedback ?? widget.data['feedback'] ?? '').toString().trim();

      if (list.isEmpty && closing.isEmpty) {
        return _emptyNote('No customer feedback yet');
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final fb in list) ...[
            _kv('Satisfaction (1-10)', '${fb['service_rating'] ?? '--'}'),
            _kv('Cause explained properly',
                _ynLabel(fb['explained_properly'])),
            _kv('Same engineer preference',
                '${fb['same_engineer_acceptance'] ?? '--'} / 5'),
            _kv('Impact on patient care',
                _ynLabel(fb['impact_on_patient_care'])),
            if ((fb['suggestions'] ?? '').toString().trim().isNotEmpty)
              _kv('Suggestions', fb['suggestions']?.toString()),
            if (list.length > 1) const SizedBox(height: 10),
          ],
          if (closing.isNotEmpty) ...[
            if (list.isNotEmpty) const SizedBox(height: 8),
            _kv('Closing comments', closing),
          ],
        ],
      );
    });
  }

  Future<void> _openServiceReport() async {
    final pdf = _resolvedPdfUrl();
    if (pdf.isEmpty) {
      CommonStyles.showSnackbar(
          status: false, message: 'Service report not available');
      return;
    }
    final uri = Uri.tryParse(pdf);
    if (uri == null) {
      CommonStyles.showSnackbar(status: false, message: 'Invalid report URL');
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  String _resolvedPdfUrl() {
    return URLConst.resolvePublicUrl(_localPdfUrl ??
        service.servicePdf ??
        widget.data['service_pdf'] ??
        '');
  }

  Future<Map<String, String>?> _askReportCounters() async {
    final shockCtrl = TextEditingController(
      text: '${widget.data['system_shock_count'] ?? ''}'.trim(),
    );
    final emseCtrl = TextEditingController(
      text: '${widget.data['system_EMSE_count'] ?? widget.data['system_emse_count'] ?? ''}'
          .trim(),
    );
    final arrivalCtrl = TextEditingController(
      text: '${widget.data['equipment_on_arrival'] ?? ''}'.trim(),
    );
    final departureCtrl = TextEditingController(
      text: '${widget.data['equipment_on_departure'] ?? ''}'.trim(),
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
              decoration: const InputDecoration(labelText: 'System Shock Count'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: emseCtrl,
              decoration: const InputDecoration(labelText: 'System EMSE Count'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: arrivalCtrl,
              decoration: const InputDecoration(labelText: 'Equipment on arrival'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: departureCtrl,
              decoration: const InputDecoration(labelText: 'Equipment on departure'),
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
    final sid = service.serviceRequestId;
    if (sid == null) return;
    final counts = await _askReportCounters();
    if (counts == null || !mounted) return;
    try {
      LoadingOverlay.show(service.serviceType == 2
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
                ? (service.serviceType == 2
                    ? 'PMS report generated'
                    : 'Service report generated')
                : 'Failed to generate report'),
      );
      if (ok && url.isNotEmpty) {
        setState(() {
          _localPdfUrl = url;
          widget.data['service_pdf'] = url;
          widget.data['system_shock_count'] = counts['shock'] ?? '';
          widget.data['system_EMSE_count'] = counts['emse'] ?? '';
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

  Widget _reportSection() {
    final pdf = _resolvedPdfUrl();
    final status = service.serviceStatus ??
        int.tryParse('${widget.data['service_status'] ?? 0}') ??
        0;
    final closed = status >= 9;

    if (pdf.isEmpty) {
      if (!closed) {
        return _emptyNote('Available after call is closed');
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _emptyNote('Report not generated yet'),
          if (_isPrimaryEngineer) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton.icon(
              onPressed: _generateServiceReport,
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: Text(service.serviceType == 2
                  ? 'Generate PMS Report'
                  : 'Generate Service Report'),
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
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          height: 40,
          child: OutlinedButton.icon(
            onPressed: _openServiceReport,
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: Text(service.serviceType == 2
                ? 'View PMS Report'
                : 'View Service Report'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
        if (_isPrimaryEngineer) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: TextButton.icon(
              onPressed: _generateServiceReport,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Regenerate Report'),
            ),
          ),
        ],
      ],
    );
  }

  Widget buildRow(String label, String? value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Text(label,
          //     style: GoogleFonts.roboto(
          //         fontSize: 14,
          //         fontWeight: FontWeight.w400,
          //         color: AppColors.primary)),
          // Text(value ?? '--',
          //     style: GoogleFonts.roboto(
          //         fontSize: 14, fontWeight: FontWeight.w300)),
          Text(
            label,
            style: CommonStyles.requestTextStyle(color: AppColors.text),
          ),
          Text(
            value ?? '--',
            style: CommonStyles.requestTextStyle(),
          ),
        ],
      );

  Widget buildText(String text) => Text(
        text,
        style: GoogleFonts.roboto(fontSize: 15, fontWeight: FontWeight.w400),
        overflow: TextOverflow.ellipsis,
        maxLines: 5,
      );

  /// Sticky bottom action bar — single source of truth for the
  /// engineer's primary action across all statuses.
  Widget _buildBottomActionBar() {
    if (widget.close) return const SizedBox.shrink();

    // Parse status defensively (may arrive as int OR String from API).
    int parseInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse('${v ?? ''}') ?? -1;
    }

    final int s = parseInt(_data['service_status']);
    final int sType = parseInt(widget.data['service_type']);
    final int myEng = widget.engineerStatus;
    const closed = [9, 10, 12];

    print(
        "[BottomBar] service_status=$s my_engineer_status=$myEng service_type=$sType");

    // Per-engineer ack: each assigned engineer must acknowledge/reject
    // themselves, even if another engineer already unlocked the call.
    if (myEng == 0 && !closed.contains(s)) {
      return _wrapBottom(_buildApproveRejectButtons());
    }
    if (myEng == 3) {
      return const SizedBox.shrink();
    }
    // Workflow actions only after this engineer has acknowledged.
    if (myEng != 2) {
      return const SizedBox.shrink();
    }
    if (!_isPrimaryEngineer) {
      return const SizedBox.shrink();
    }

    if (_fseStepBusy) {
      return _wrapBottom(
        const SizedBox(
          height: 48,
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
      );
    }

    // Status 1 / 2 / 4 / 11 don't depend on the workflow Rx.
    if (s == 1) {
      // Parent still assigned but this engineer already acked — wait for call unlock.
      return const SizedBox.shrink();
    }
    if (s == 11) {
      return _wrapBottom(
        Row(
          children: [
            Expanded(
              child: ButtonBS(
                title: 'Complete Service',
                onPressed: _openServiceCompleteFlow,
                textColor: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: Get.height * 0.055,
                backgroundColor: AppColors.primary,
                borderRadius: 30,
                padding: Get.width * 0.001,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ButtonBS(
                title: 'En route again',
                onPressed: () => handleServiceUpdate(4, null),
                textColor: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: Get.height * 0.055,
                backgroundColor: Colors.orange,
                borderRadius: 30,
                padding: Get.width * 0.001,
              ),
            ),
          ],
        ),
      );
    }
    if (s == 2) {
      return _wrapBottom(SwipeToConfirm(
        label: 'Swipe to En route',
        icon: Icons.directions_car,
        backgroundColor: Colors.orange,
        onConfirmed: () => handleServiceUpdate(4, null),
      ));
    }
    if (s == 4) {
      return _wrapBottom(SwipeToConfirm(
        label: 'Swipe to FSE Onsite',
        icon: Icons.location_on,
        backgroundColor: AppColors.primary,
        onConfirmed: () => handleServiceUpdate(5, null),
      ));
    }

    // Status 5 — depends on the workflow Rx (track_status).
    if (s == 5) {
      return Obx(() {
        final wf = serviceController1.workFlow;
        final track = wf.isNotEmpty
            ? parseInt(wf.last['track_status'])
            : trackStatus.value;
        final workId = wf.isNotEmpty ? wf.last['id'] as int? : null;
        final indexid = wf.isNotEmpty ? wf.length - 1 : 0;

        final child = track == 1
            ? Row(
                children: [
                  Expanded(
                    child: ButtonBS(
                      title: 'End Day Activity',
                      onPressed: () {
                        _isNextCall = false;
                        _pendingNextService = null;
                        _openEndDaySheet(workId);
                      },
                      textColor: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: Get.height * 0.055,
                      backgroundColor: Colors.orange,
                      borderRadius: 30,
                      padding: Get.width * 0.001,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ButtonBS(
                      title: 'Next Call',
                      onPressed: () => _pickNextThenEnd(workId),
                      textColor: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: Get.height * 0.055,
                      backgroundColor: Colors.red,
                      borderRadius: 30,
                      padding: Get.width * 0.001,
                    ),
                  ),
                ],
              )
            : SizedBox(
                width: double.infinity,
                child: ButtonBS(
                  title: 'Start Day Activity ${indexid + 1}',
                  onPressed: () => handleServiceUpdate(null, workId),
                  textColor: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: Get.height * 0.055,
                  backgroundColor: Colors.red,
                  borderRadius: 30,
                  padding: Get.width * 0.001,
                ),
              );
        return _wrapBottom(child);
      });
    }

    return const SizedBox.shrink();
  }

  Widget _wrapBottom(Widget child) {
    return HwSafeBottom(
      extra: 4,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
        ),
        child: child,
      ),
    );
  }

  Future<void> handleServiceUpdate(int? enrouteStatus, int? workId) async {
    if (_fseStepBusy || !_isPrimaryEngineer) return;
    if (mounted) setState(() => _fseStepBusy = true);
    try {
      await _handleServiceUpdate(enrouteStatus, workId);
    } finally {
      LoadingOverlay.hide();
      if (mounted) setState(() => _fseStepBusy = false);
    }
  }

  Future<void> _handleServiceUpdate(int? enrouteStatus, int? workId) async {
    final dateTime = DateTime.now();
    final formattedDateTime =
        '${dateTime.year.toString().padLeft(4, '0')}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} '
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';

    LoadingOverlay.show(enrouteStatus == 4
        ? 'Marking En route'
        : enrouteStatus == 5
            ? 'Marking onsite'
            : 'Updating FSE step');
    await getCurrentLocation();
    Map<String, dynamic>? body;

    if (location != null && address != null) {
      int status = service.serviceStatus ?? 0;

      // FSE Onsite → engineer_start (same endpoint as other steps)
      if (enrouteStatus == 5) {
        body = {
          'service_id': service.serviceRequestId,
          'fse_step': 'onsite',
          'onsite_date_time': formattedDateTime,
          'onsite_location': location,
          'onsite_address': address,
        };
      } else if (enrouteStatus == 4) {
        // Enroute
        body = {
          'service_id': widget.data['serviceRequestId'],
          'fse_step': 'enroute',
          'enroute_date_time': formattedDateTime,
          'enroute_location': location,
          'enroute_address': address,
          'updateStatus': status,
        };
      } else if (trackStatus.value == 1) {
        // End Day Activity — only after mandatory bottom sheet.
        final formErr = _validateEndDayForm();
        if (formErr != null) {
          LoadingOverlay.hide();
          CommonStyles.showSnackbar(status: false, message: formErr);
          return;
        }
        body = {
          'workId': workId,
          'service_id': widget.data['serviceRequestId'],
          'fse_step': 'end_day',
          'end_date_time': formattedDateTime,
          'end_location': location,
          'end_address': address,
          'action': _endController.text.trim(),
          'day': serviceController1.workFlow.length,
          'fault': _faultController.text.trim(),
          'activity': _activityController.text.trim(),
          'resolution': _resolutionController.text.trim(),
          'equ_status': selectedStatusCode,
          'spare_replaced': replaced == true ? 'Yes' : 'No',
          if (_pendingNextService != null)
            'next_service_id': _pendingNextService!['serviceRequestId'],
        };
      } else {
        // Start Day Activity
        body = {
          'workId': workId,
          'service_id': widget.data['serviceRequestId'],
          'fse_step': 'start_day',
          'start_date_time': formattedDateTime,
          'start_location': location,
          'start_address': address,
          'issue': _startController.text,
          'day': serviceController1.workFlow.length + 1,
          'updateStatus': status,
        };
      }

      if (body.isNotEmpty) {
        print(body);
        try {
          serviceController.isLoading3.value = true;
          LoadingOverlay.show('Updating FSE step');
          final type = (body['fse_step'] == 'end_day') ? 'end' : 'start';
          final response =
              await serviceController.PostWorkFlow(context, body, type);
          serviceController.isLoading3.value = false;
          LoadingOverlay.hide();

          if (response.isNotEmpty && response['success'] == true) {
            final wasNextCall = _isNextCall;
            final nextSvc = _pendingNextService;
            final wasEndDay = body['fse_step'] == 'end_day';
            _isNextCall = false;
            _pendingNextService = null;

            CommonStyles.showSnackbar(
                status: true, message: response['message']);

            // End day: refresh list, then leave detail once (no Get.back —
            // that was double-popping and leaving a blank dark screen).
            if (wasEndDay) {
              try {
                await serviceController.engineerServiceList(context, showLoader: false);
              } catch (_) {}
              if (!mounted) return;
              Navigator.of(context).pop({
                'refresh': true,
                'service_status': response['service_status'] ?? 11,
              });
              return;
            }

            if (wasNextCall && nextSvc != null) {
              if (!mounted) return;
              await Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => EngineerViewRequest(
                    data: nextSvc,
                    engineerStatus: widget.engineerStatus,
                    custid: widget.custid,
                    fromNextCall: true,
                  ),
                ),
              );
              return;
            }

            // Enroute / onsite / start day / enroute-again — stay on detail,
            // then refresh this screen AND the service list so swipe buttons
            // and listing stages match what was just posted.
            if (mounted) {
              await _reloadAfterStep(
                serviceStatus: response['service_status'],
              );
            }
          } else {
            CommonStyles.showSnackbar(
                status: false,
                message: response['message'] ?? 'Something went wrong');
          }
        } catch (e) {
          serviceController.isLoading3.value = false;
          LoadingOverlay.hide();
          CommonStyles.showSnackbar(
              status: false, message: 'Could not update this step. Please try again.');
        }
      } else {
        LoadingOverlay.hide();
        Get.snackbar(
          'Error',
          '',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppColors.white,
          colorText: Colors.black,
          borderColor: Colors.red,
          borderWidth: 1.5,
          duration: const Duration(seconds: 3),
          icon: Icon(Icons.error, color: Colors.green.shade900),
          snackStyle: SnackStyle.FLOATING,
          titleText: const Text(
            'Error',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87),
          ),
          messageText: const Text(
            'Failed to build update payload',
            style: TextStyle(fontSize: 14, color: Colors.black87),
          ),
        );
      }
    } else {
      LoadingOverlay.hide();
      CommonStyles.showSnackbar(
          status: false, message: 'Unable to fetch location');
    }
  }

  Widget rejectedWidget() {
    var matchedEngineer = service.engineers.firstWhere(
        (engineer) => engineer['id'] == widget.custid,
        orElse: () => null);

    String? reasonRej = matchedEngineer?['reason'];

    debugPrint('matchedEngineer: $matchedEngineer');
    debugPrint('Decline reason: $reasonRej');
    debugPrint('user: ${widget.custid}');
    debugPrint('Decline reason: $reasonRej');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.topLeft,
          child: Text(
            "Decline Job",
            style: CommonStyles.requestTextStyle(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Text(
            ('🔴$reasonRej' ?? '- -'),
            overflow: TextOverflow.ellipsis,
            maxLines: 5,
          ),
        ),
      ],
    );
  }

  Widget trackWidget() {
    return Column(
      children: [Text('Please wait while taking location')],
    );
  }

  // Widget workflow(){
  //   final  height = MediaQuery.of(context).size.height;
  //   return
  // }
  Widget _buildApproveRejectButtons() {
    return Padding(
      padding: const EdgeInsets.only(top: 16.0),
      child: Row(
        children: [
          Expanded(
            child: ButtonBS(
              title: 'Reject',
              onPressed: _rejectFlow,
              textColor: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: Get.height * 0.055,
              backgroundColor: AppColors.primary,
              borderRadius: 30,
              padding: Get.width * 0.001,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ButtonBS(
              title: 'Acknowledge',
              onPressed: _approveService,
              textColor: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: Get.height * 0.055,
              backgroundColor: Colors.green,
              borderRadius: 30,
              padding: Get.width * 0.001,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _returnToServiceList({int? serviceStatus}) async {
    await serviceController.engineerServiceList(context, showLoader: false);
    if (!mounted) return;
    Navigator.of(context).pop({
      'refresh': true,
      if (serviceStatus != null) 'service_status': serviceStatus,
    });
  }

  Future<void> _approveService() async {
    final body = {
      'id': service.serviceRequestId,
      'service_status': 2,
      'action': 'Engineer Approved',
      'engineer_status': 2,
    };
    try {
      LoadingOverlay.show('Approving service');
      final response =
          await serviceController1.updateServiceRequest(context, body);
      LoadingOverlay.hide();
      if (!mounted) return;
      final success = response['success'] == true;
      CommonStyles.showSnackbar(
        status: success,
        message: response['message']?.toString() ??
            (success ? 'Service approved' : 'Something went wrong'),
      );
      if (success) {
        await _returnToServiceList(serviceStatus: 2);
      }
    } catch (_) {
      LoadingOverlay.hide();
      CommonStyles.showSnackbar(
          status: false, message: 'Something went wrong');
    }
  }

  Future<void> _rejectFlow() async {
    final reasonController = TextEditingController();
    final errorText = ''.obs;

    final reason = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text('Reject Service',
            style: GoogleFonts.roboto(
                fontSize: 15, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Please enter the reason for rejecting this service.',
              style:
                  GoogleFonts.roboto(fontSize: 12, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonController,
              minLines: 2,
              maxLines: 4,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Reason for rejecting',
                isDense: true,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
            Obx(() => errorText.value.isEmpty
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(errorText.value,
                        style: TextStyle(
                            color: AppColors.primary, fontSize: 12)),
                  )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              final v = reasonController.text.trim();
              if (v.isEmpty) {
                errorText.value = 'Reason is required';
                return;
              }
              Navigator.of(context).pop(v);
            },
            child:
                const Text('Confirm', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (reason == null) return;

    final body = {
      'id': service.serviceRequestId,
      'service_status': 3,
      'action': 'Engineer Rejected',
      'engineer_status': 3,
      'reason': reason,
    };
    try {
      LoadingOverlay.show('Rejecting service');
      final response =
          await serviceController1.updateServiceRequest(context, body);
      LoadingOverlay.hide();
      if (!mounted) return;
      final success = response['success'] == true;
      CommonStyles.showSnackbar(
        status: success,
        message: response['message']?.toString() ??
            (success ? 'Service rejected' : 'Something went wrong'),
      );
      if (success) {
        await _returnToServiceList(serviceStatus: 3);
      }
    } catch (_) {
      LoadingOverlay.hide();
      CommonStyles.showSnackbar(
          status: false, message: 'Something went wrong');
    }
  }

  Future<void> _pickNextThenEnd(int? workId) async {
    await serviceController.engineerServiceList(context, showLoader: false);
    if (!mounted) return;

    final allServices = serviceController.filteredList
        .where((e) => e['serviceRequestId'] != service.serviceRequestId)
        .toList();

    if (allServices.isEmpty) {
      CommonStyles.showSnackbar(
          status: false, message: 'No other services available.');
      return;
    }

    final picked = await showModalBottomSheet<Map<String, dynamic>>(
      useSafeArea: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(builder: (sheetCtx, setSheetState) {
          String query = '';
          // Filter chips: enroute-ready (default), in-progress, all.
          int filter = 0; // 0=Enroute, 1=In Progress, 2=All
          final searchCtl = TextEditingController();

          return StatefulBuilder(builder: (innerCtx, setInner) {
            List<dynamic> visible = allServices.where((e) {
              final st = e['service_status'];
              if (filter == 0 && !(st == 2 || st == 11)) return false;
              if (filter == 1 && st != 5) return false;
              if (query.isEmpty) return true;
              final hay = ('${e['equipment_name'] ?? ''} '
                      '${e['service_no_prefix'] ?? ''} '
                      '${e['request_by'] ?? ''} '
                      '${e['request_mobile'] ?? ''}')
                  .toLowerCase();
              return hay.contains(query.toLowerCase());
            }).toList();

            return HwSafeBottom(
              child: Container(
              height: MediaQuery.of(innerCtx).size.height * 0.8,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(22),
                  topRight: Radius.circular(22),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      height: 3,
                      width: 80,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Select Next Service',
                    style: GoogleFonts.roboto(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  // Search field
                  Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search,
                            size: 18, color: Colors.grey.shade600),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: searchCtl,
                            onChanged: (v) =>
                                setInner(() => query = v.trim()),
                            style: GoogleFonts.roboto(fontSize: 13),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isCollapsed: true,
                              hintText: 'Search',
                            ),
                          ),
                        ),
                        if (query.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              searchCtl.clear();
                              setInner(() => query = '');
                            },
                            child: Icon(Icons.close,
                                size: 16, color: Colors.grey.shade600),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Filter chips
                  Row(
                    children: [
                      _filterChip('En route', filter == 0,
                          () => setInner(() => filter = 0)),
                      const SizedBox(width: 6),
                      _filterChip('In Progress', filter == 1,
                          () => setInner(() => filter = 1)),
                      const SizedBox(width: 6),
                      _filterChip('All', filter == 2,
                          () => setInner(() => filter = 2)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: visible.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: Text(
                                'No services match.',
                                style: GoogleFonts.roboto(
                                    color: Colors.grey.shade600),
                              ),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: visible.length,
                            separatorBuilder: (_, __) => Divider(
                                color: Colors.grey.shade200, height: 1),
                            itemBuilder: (_, i) {
                              final s = Map<String, dynamic>.from(
                                  visible[i] as Map);
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  '${s['equipment_name'] ?? '--'}',
                                  style: GoogleFonts.roboto(
                                      fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  '${s['service_no_prefix'] ?? '--'} • '
                                  '${s['request_by'] ?? '--'}',
                                  style: GoogleFonts.roboto(
                                      fontSize: 12,
                                      color: Colors.grey.shade700),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.primary.withOpacity(0.1),
                                    borderRadius:
                                        BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Pick',
                                    style: GoogleFonts.roboto(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                onTap: () =>
                                    Navigator.of(sheetCtx).pop(s),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            );
          });
        });
      },
    );

    if (picked == null) return;
    _pendingNextService = picked;
    _isNextCall = true;
    await _openEndDaySheet(workId);
  }

  /// End-day form is mandatory for End Day Activity and Next Call.
  Future<void> _openEndDaySheet(int? workId) async {
    // Keep trackStatus in sync for handleServiceUpdate.
    if (serviceController1.workFlow.isNotEmpty) {
      final t = serviceController1.workFlow.last['track_status'];
      final parsed = t is int ? t : int.tryParse('${t ?? ''}') ?? 0;
      trackStatus.value = parsed;
    }

    final confirmed = await showModalBottomSheet<bool>(
      useSafeArea: true,
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final bottom = MediaQuery.of(sheetCtx).viewInsets.bottom +
            hwNavBarInset(sheetCtx);
        return PopScope(
          canPop: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: StatefulBuilder(
              builder: (ctx, setSheet) {
                return Container(
                  height: MediaQuery.of(ctx).size.height * 0.9,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.hwSlate200,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _isNextCall
                                  ? 'End Day & Next Call'
                                  : 'End Day Activity',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.hwSlate900,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            onPressed: () =>
                                Navigator.of(sheetCtx).pop(false),
                            icon: Icon(
                              Icons.close_rounded,
                              color: AppColors.hwSlate900,
                            ),
                          ),
                        ],
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'All fields below are mandatory before closing the day.',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.hwSlate,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Is Spare Replaced?',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.hwSlate900,
                                    ),
                                  ),
                                  Switch(
                                    value: replaced,
                                    onChanged: (v) =>
                                        setSheet(() => replaced = v),
                                    activeColor: AppColors.primary,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _endDayField(_faultController, 'Fault *'),
                              const SizedBox(height: 8),
                              _endDayField(_activityController, 'Activity *'),
                              const SizedBox(height: 8),
                              _endDayField(
                                  _resolutionController, 'Resolution *'),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                      color: AppColors.hwSlate200),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    isExpanded: true,
                                    value: selectedStatusCode,
                                    hint: Text(
                                      'Select equipment status *',
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        color: AppColors.hwSlate,
                                      ),
                                    ),
                                    items: statusFilters
                                        .map(
                                          (e) => DropdownMenuItem(
                                            value: e,
                                            child: Text(e,
                                                style: GoogleFonts.inter(
                                                    fontSize: 13)),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) => setSheet(
                                        () => selectedStatusCode = v),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              _endDayField(
                                _endController,
                                'Work Done *',
                                maxLines: 3,
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: () {
                            final err = _validateEndDayForm();
                            if (err != null) {
                              CommonStyles.showSnackbar(
                                status: false,
                                message: err,
                              );
                              return;
                            }
                            Navigator.of(sheetCtx).pop(true);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isNextCall
                                ? AppColors.primary
                                : Colors.orange,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            _isNextCall
                                ? 'Confirm & Go Next'
                                : 'Confirm End Day',
                            style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );

    if (confirmed != true) {
      // Mandatory sheet cancelled — do not end day / next call.
      if (_isNextCall) {
        _isNextCall = false;
        _pendingNextService = null;
      }
      return;
    }
    await handleServiceUpdate(null, workId);
  }

  String? _validateEndDayForm() {
    if (_faultController.text.trim().isEmpty) return 'Fault is required';
    if (_activityController.text.trim().isEmpty) {
      return 'Activity is required';
    }
    if (_resolutionController.text.trim().isEmpty) {
      return 'Resolution is required';
    }
    if ((selectedStatusCode ?? '').trim().isEmpty) {
      return 'Equipment status is required';
    }
    if (_endController.text.trim().isEmpty) {
      return 'Work done is required';
    }
    return null;
  }

  Widget _endDayField(
    TextEditingController controller,
    String hint, {
    int maxLines = 2,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.hwSlate200),
        borderRadius: BorderRadius.circular(10),
        color: const Color(0xFFF8FAFC),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: GoogleFonts.inter(fontSize: 13),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          hintText: hint,
          hintStyle: GoogleFonts.inter(fontSize: 13, color: AppColors.hwSlate),
        ),
      ),
    );
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: GoogleFonts.roboto(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }


  bool get _canCompleteService {
    final s = service.serviceStatus ??
        int.tryParse('${widget.data['service_status'] ?? ''}') ??
        -1;
    // Hold after end-day, or explicit close mode from list.
    return widget.close || s == 11;
  }

  // Spare requests still "in flight" for this service: not yet
  // approved/rejected/cancelled, or approved but the engineer hasn't
  // recorded a disposition (Used/Return) for them yet. Mirrors the
  // server-side gate in SpareRequestService::openRequestsError().
  bool _isHoldingSpare(Map e) {
    final kind = '${e['row_kind'] ?? ''}'.toLowerCase();
    final usage = '${e['usage_type'] ?? ''}'.toLowerCase();
    return kind == 'holding' ||
        usage == 'holding' ||
        e['is_holding'] == true ||
        e['is_holding'] == 1;
  }

  int get _pendingSpareCount {
    final sid = service.serviceRequestId;
    return spareController.filteredList.where((e) {
      if (e is! Map) return false;
      if (_isHoldingSpare(e)) return false;
      final s = e['service_id'] ?? e['serviceId'];
      if (sid != null && s != sid && '$s' != '$sid') return false;
      final status =
          e['status'] is int ? e['status'] as int : int.tryParse('${e['status']}') ?? 0;
      if ([2, 4, 5].contains(status)) return false; // resolved/rejected/cancelled
      final fulfillment = e['fulfillment_status'] is int
          ? e['fulfillment_status'] as int
          : int.tryParse('${e['fulfillment_status']}') ?? 0;
      return ![3, 4].contains(fulfillment); // no disposition recorded yet
    }).length;
  }

  Widget close() {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Column(
        children: [
          Text(
            'Service Complete',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.hwSlate900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Sign, add customer comments, preview, then generate the ${service.serviceType == 2 ? 'PMS' : 'service'} report.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: AppColors.hwSlate,
            ),
          ),
          const SizedBox(height: 12),
          ButtonBS(
            title: 'Complete with Signatures',
            textColor: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            width: width * 0.85,
            height: height * 0.05,
            padding: 5.0,
            backgroundColor: AppColors.primary,
            borderRadius: 25,
            onPressed: _openServiceCompleteFlow,
          ),
        ],
      ),
    );
  }

  Future<void> _openServiceCompleteFlow() async {
    if (_checklistEdits.isNotEmpty ||
        serviceController1.checklistRequiredPending.value > 0) {
      CommonStyles.showSnackbar(
        status: false,
        message: _checklistEdits.isNotEmpty
            ? 'Save the checklist before closing this service.'
            : 'Complete all required checklist items before closing this service.',
      );
      setState(() => _expanded.add('checklist'));
      return;
    }
    final pendingSpares = _pendingSpareCount;
    if (pendingSpares > 0) {
      CommonStyles.showSnackbar(
        status: false,
        message: pendingSpares == 1
            ? 'Resolve (Used/Return) or cancel the pending spare request before closing this service.'
            : 'Resolve (Used/Return) or cancel the $pendingSpares pending spare requests before closing this service.',
      );
      setState(() => _expanded.add('spares'));
      return;
    }
    final engKey = GlobalKey<SignaturePadState>();
    final custKey = GlobalKey<SignaturePadState>();
    final nameCtrl = TextEditingController(
      text: _customerSignNameController.text.isNotEmpty
          ? _customerSignNameController.text
          : _customerSignerName(),
    );
    final commentsCtrl = TextEditingController(
      text: _remarksController.text,
    );
    final shockCtrl = TextEditingController(
      text: '${widget.data['system_shock_count'] ?? ''}'.trim(),
    );
    final emseCtrl = TextEditingController(
      text: '${widget.data['system_EMSE_count'] ?? widget.data['system_emse_count'] ?? ''}'
          .trim(),
    );
    final arrivalCtrl = TextEditingController(
      text: '${widget.data['equipment_on_arrival'] ?? ''}'.trim(),
    );
    final departureCtrl = TextEditingController(
      text: '${widget.data['equipment_on_departure'] ?? ''}'.trim(),
    );

    int step = 0; // 0 signs+comments, 1 preview, 2 done
    String? engB64;
    String? custB64;
    String engName = 'Engineer';
    String custName = 'Customer';
    String comments = '';
    String? pdfUrl;

    await showModalBottomSheet<void>(
      useSafeArea: true,
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final bottom = MediaQuery.of(sheetCtx).viewInsets.bottom +
            hwNavBarInset(sheetCtx);
        return PopScope(
          canPop: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottom),
            child: StatefulBuilder(
              builder: (ctx, setSheet) {
                Future<void> goPreview() async {
                  final engBytes = await engKey.currentState?.toPngBytes();
                  final custBytes = await custKey.currentState?.toPngBytes();
                  if (engBytes == null || custBytes == null) {
                    CommonStyles.showSnackbar(
                      status: false,
                      message:
                          'Both engineer and customer signatures are required',
                    );
                    return;
                  }
                  if (nameCtrl.text.trim().isEmpty) {
                    CommonStyles.showSnackbar(
                      status: false,
                      message: 'Customer name is required',
                    );
                    return;
                  }
                  if (commentsCtrl.text.trim().isEmpty) {
                    CommonStyles.showSnackbar(
                      status: false,
                      message: 'Customer comments are required',
                    );
                    return;
                  }
                  engB64 =
                      'data:image/png;base64,${base64Encode(engBytes)}';
                  custB64 =
                      'data:image/png;base64,${base64Encode(custBytes)}';
                  engName = (await SharedPreferences.getInstance())
                          .getString('name') ??
                      'Engineer';
                  custName = nameCtrl.text.trim();
                  comments = commentsCtrl.text.trim();
                  _customerSignNameController.text = custName;
                  _remarksController.text = comments;
                  setSheet(() => step = 1);
                }

                Future<void> submitComplete() async {
                  final now = DateTime.now();
                  final ts =
                      '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
                      '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

                  final body = <String, dynamic>{
                    'service_id': service.serviceRequestId,
                    'fse_step': 'call_completed',
                    'call_completed_at': ts,
                    'engineer_sign_image': engB64,
                    'engineer_sign_name': engName,
                    'customer_sign_image': custB64,
                    'customer_sign_name': custName,
                    'feedback': comments,
                    'service_status': 9,
                    'system_shock_count': shockCtrl.text.trim(),
                    'system_emse_count': emseCtrl.text.trim(),
                    'equipment_on_arrival': arrivalCtrl.text.trim(),
                    'equipment_on_departure': departureCtrl.text.trim(),
                  };

                  try {
                    LoadingOverlay.show(service.serviceType == 2
                        ? 'Generating PMS report'
                        : 'Generating service report');
                    final response = await serviceController.PostWorkFlow(
                        context, body, 'end');
                    LoadingOverlay.hide();
                    final ok = response['success'] == true;
                    if (!ok) {
                      CommonStyles.showSnackbar(
                        status: false,
                        message: response['message']?.toString() ??
                            'Unable to complete service',
                      );
                      return;
                    }
                    pdfUrl = (response['pdf_url'] ??
                            response['service_pdf'] ??
                            '')
                        .toString();
                    widget.data['service_status'] = 9;
                    widget.data['system_shock_count'] = shockCtrl.text.trim();
                    widget.data['system_EMSE_count'] = emseCtrl.text.trim();
                    if (pdfUrl != null && pdfUrl!.isNotEmpty) {
                      widget.data['service_pdf'] = pdfUrl;
                      _localPdfUrl = pdfUrl;
                    }
                    setSheet(() => step = 2);
                    if (mounted) setState(() {});
                    await serviceController.engineerServiceList(context, showLoader: false);
                  } catch (_) {
                    LoadingOverlay.hide();
                    CommonStyles.showSnackbar(
                        status: false, message: 'Something went wrong');
                  }
                }

                Widget stepDots() {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (i) {
                      final active = i == step;
                      final done = i < step;
                      return Container(
                        width: active ? 18 : 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: done || active
                              ? AppColors.primary
                              : AppColors.hwSlate200,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }),
                  );
                }

                String title = 'Signatures & Comments';
                if (step == 1) title = 'Preview & Confirm';
                if (step == 2) title = 'Service Completed';

                return Container(
                  height: MediaQuery.of(ctx).size.height * 0.92,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.hwSlate200,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.hwSlate900,
                              ),
                            ),
                          ),
                          if (step < 2)
                            IconButton(
                              tooltip: 'Close',
                              onPressed: () =>
                                  Navigator.of(sheetCtx).pop(),
                              icon: Icon(Icons.close_rounded,
                                  color: AppColors.hwSlate900),
                            ),
                        ],
                      ),
                      stepDots(),
                      const SizedBox(height: 12),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Offstage(
                                offstage: step != 0,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      'Engineer signature *',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    SignaturePad(
                                      key: engKey,
                                      height: 100,
                                      hint: 'Engineer sign',
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Customer signature *',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    SignaturePad(
                                      key: custKey,
                                      height: 100,
                                      hint: 'Customer sign',
                                    ),
                                    const SizedBox(height: 12),
                                    TextField(
                                      controller: nameCtrl,
                                      decoration: InputDecoration(
                                        isDense: true,
                                        labelText: 'Customer name *',
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    TextField(
                                      controller: commentsCtrl,
                                      maxLines: 3,
                                      decoration: InputDecoration(
                                        isDense: true,
                                        labelText: 'Customer comments *',
                                        alignLabelWithHint: true,
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    TextField(
                                      controller: shockCtrl,
                                      decoration: InputDecoration(
                                        isDense: true,
                                        labelText: 'System Shock Count',
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    TextField(
                                      controller: emseCtrl,
                                      decoration: InputDecoration(
                                        isDense: true,
                                        labelText: 'System EMSE Count',
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    TextField(
                                      controller: arrivalCtrl,
                                      decoration: InputDecoration(
                                        isDense: true,
                                        labelText: 'Equipment on arrival',
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    TextField(
                                      controller: departureCtrl,
                                      decoration: InputDecoration(
                                        isDense: true,
                                        labelText: 'Equipment on departure',
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (step == 1)
                                Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _previewRow('Equipment',
                                            '${service.equipmentName ?? '--'}'),
                                        _previewRow(
                                            'Service',
                                            '${service.serviceNoPrefix ?? '--'}'),
                                        _previewRow(
                                            'Customer', custName),
                                        _previewRow(
                                            'Engineer', engName),
                                        _previewRow('Shock count',
                                            shockCtrl.text.trim().isEmpty
                                                ? '--'
                                                : shockCtrl.text.trim()),
                                        _previewRow('EMSE count',
                                            emseCtrl.text.trim().isEmpty
                                                ? '--'
                                                : emseCtrl.text.trim()),
                                        _previewRow('On arrival',
                                            arrivalCtrl.text.trim().isEmpty
                                                ? '--'
                                                : arrivalCtrl.text.trim()),
                                        _previewRow('On departure',
                                            departureCtrl.text.trim().isEmpty
                                                ? '--'
                                                : departureCtrl.text.trim()),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Customer comments',
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.hwSlate,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          comments,
                                          style: GoogleFonts.inter(
                                            fontSize: 13,
                                            color: AppColors.hwSlate900,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          'Signatures',
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.hwSlate,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _signPreview(
                                                  'Engineer', engB64),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: _signPreview(
                                                  'Customer', custB64),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Confirm to close the call and generate the ${service.serviceType == 2 ? 'PMS' : 'service'} report PDF.',
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: AppColors.hwSlate,
                                          ),
                                        ),
                                      ],
                                    ),
                              if (step == 2)
                                Column(
                                      children: [
                                        Icon(Icons.check_circle_rounded,
                                            color: AppColors.pillGreenFg,
                                            size: 56),
                                        const SizedBox(height: 10),
                                        Text(
                                          '${service.serviceType == 2 ? 'PMS' : 'Service'} report generated',
                                          style: GoogleFonts.inter(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Call is closed with engineer & customer signatures.',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: AppColors.hwSlate,
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        if ((pdfUrl ?? '').isNotEmpty)
                                          SizedBox(
                                            width: double.infinity,
                                            height: 44,
                                            child: OutlinedButton.icon(
                                              onPressed: () async {
                                                final origin = URLConst
                                                    .baseURL
                                                    .replaceAll(
                                                        '/api/', '/')
                                                    .replaceAll(
                                                        '/api', '/');
                                                final raw = pdfUrl!;
                                                final url = raw
                                                        .startsWith(
                                                            'http')
                                                    ? raw
                                                    : '$origin$raw';
                                                final uri =
                                                    Uri.tryParse(url);
                                                if (uri != null) {
                                                  await launchUrl(uri,
                                                      mode: LaunchMode
                                                          .externalApplication);
                                                }
                                              },
                                              icon: const Icon(
                                                  Icons
                                                      .picture_as_pdf_outlined),
                                              label: Text(service.serviceType ==
                                                      2
                                                  ? 'View PMS Report'
                                                  : 'View Service Report'),
                                            ),
                                          )
                                        else
                                          SizedBox(
                                            width: double.infinity,
                                            height: 44,
                                            child: ElevatedButton.icon(
                                              onPressed: () async {
                                                await _generateServiceReport();
                                                final url = _resolvedPdfUrl();
                                                if (url.isNotEmpty) {
                                                  pdfUrl = url;
                                                  setSheet(() {});
                                                }
                                              },
                                              icon: const Icon(Icons
                                                  .picture_as_pdf_outlined),
                                              label: Text(service.serviceType ==
                                                      2
                                                  ? 'Generate PMS Report'
                                                  : 'Generate Service Report'),
                                              style: ElevatedButton
                                                  .styleFrom(
                                                backgroundColor:
                                                    AppColors.primary,
                                                foregroundColor:
                                                    Colors.white,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (step == 0)
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton(
                            onPressed: goPreview,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Preview'),
                          ),
                        )
                      else if (step == 1)
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    setSheet(() => step = 0),
                                style: OutlinedButton.styleFrom(
                                  minimumSize:
                                      const Size.fromHeight(46),
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text('Back'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                onPressed: submitComplete,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  minimumSize:
                                      const Size.fromHeight(46),
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text('Generate Report'),
                              ),
                            ),
                          ],
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(sheetCtx).pop();
                              if (mounted) Get.back();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('Done'),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );

    nameCtrl.dispose();
    commentsCtrl.dispose();
    shockCtrl.dispose();
    emseCtrl.dispose();
    arrivalCtrl.dispose();
    departureCtrl.dispose();
  }

  Widget _previewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.hwSlate,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.hwSlate900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _signPreview(String label, String? dataUrl) {
    Widget image = Container(
      height: 72,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.hwSlate100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.hwSlate200),
      ),
      child: Text('--', style: GoogleFonts.inter(color: AppColors.hwSlate)),
    );
    if (dataUrl != null && dataUrl.contains(',')) {
      try {
        final b64 = dataUrl.split(',').last;
        image = Container(
          height: 72,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.hwSlate200),
          ),
          padding: const EdgeInsets.all(6),
          child: Image.memory(
            base64Decode(b64),
            fit: BoxFit.contain,
          ),
        );
      } catch (_) {}
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            color: AppColors.hwSlate,
          ),
        ),
        const SizedBox(height: 4),
        image,
      ],
    );
  }

  Widget enquiryResponse() {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    return Column(
      children: [
        SizedBox(
          height: height * 0.01,
        ),
        Container(
          width: width,
          height: height * 0.15,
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
              hintText: 'Response',
              hintStyle: TextStyle(
                color: AppColors.container,
                fontSize: Get.height * 0.018,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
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
                padding: 5.0,
                backgroundColor: AppColors.primary,
                borderRadius: 25,
                onPressed: () async {
                  Navigator.pop(context);
                },
              ),
            ),
          ),
        ),
      ],
    );
  }


}
