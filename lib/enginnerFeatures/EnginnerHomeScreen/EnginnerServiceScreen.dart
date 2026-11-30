import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/engineer_status.dart';
import '../../core/logindetail.dart';
import '../../customerFeatures/controller/service_controller.dart';
import '../../ui/CommonBackground.dart';
import '../../ui/MilestoneScreen.dart';
import '../../ui/color/appColor.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/ServiceTicketCard.dart';
import '../../ui/widgets/service_reopen_parent.dart';
import '../Engcontroller/enginnerService_controller.dart';
import '../Engcontroller/enginnerSpare_controlller.dart';
import '../EngineerWidget/EngineerView.dart';
import '../EngineerWidget/engineer_dashboard_workflow_bar.dart';
import '../EngineerWidget/spareRequest.dart';

class Enginnerservicescreen extends StatefulWidget {
  const Enginnerservicescreen({super.key});

  @override
  State<Enginnerservicescreen> createState() => _ServicescreenState();
}

class _ServicescreenState extends State<Enginnerservicescreen> {
  EnginnerserviceController serviceController =
      Get.put(EnginnerserviceController());
  final ServiceController serviceLookup = Get.put(ServiceController());

  String _query = '';
  static const List<int> _fieldWorkStatuses = [2, 4, 5, 11];
  /// Default: all tickets (no date/status filter) so assigned work always shows.
  int? _statusFilter;
  List<int>? _statusFilterIn;
  DateTime? _dateFrom;
  DateTime? _dateTo;
  /// null = all, 1 = service, 2 = pms, 3 = enquiry, 'reopen' = reopen
  dynamic _typeFilter;
  final TextEditingController _searchController = TextEditingController();

  static const Map<int, String> _statusOptions = {
    0: 'Pending',
    1: 'Assigned',
    2: 'Approved',
    3: 'Rejected',
    4: 'En route',
    5: 'On Site',
    6: 'Part Await',
    7: 'Part Approval',
    8: 'Part Reject',
    9: 'Closed',
    10: 'Waiting to close',
    11: 'On Hold',
    12: 'Cancelled',
  };

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  DateTime get _monthStart =>
      DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime get _monthEnd =>
      DateTime(DateTime.now().year, DateTime.now().month + 1, 0);

  bool _sameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return a == b;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _sameFieldWorkFilter(List<int>? values) {
    if (values == null || values.length != _fieldWorkStatuses.length) {
      return false;
    }
    return _fieldWorkStatuses.every(values.contains);
  }

  bool get _isDefaultFilters =>
      _statusFilter == null &&
      _statusFilterIn == null &&
      _typeFilter == null &&
      _dateFrom == null &&
      _dateTo == null;

  /// Highlight tune when anything differs from default (all tickets).
  bool get _hasActiveFilters => !_isDefaultFilters;

  bool _matchesStatus(int st, int myEng) {
    // Assigned = this engineer still needs to ack/reject (even if another
    // engineer already unlocked the parent call to status 2).
    if (_statusFilter == 1) {
      return myEng == 0 && ![9, 10, 12].contains(st);
    }
    // Rejected = this engineer declined.
    if (_statusFilter == 3) {
      return myEng == 3;
    }
    if (_statusFilterIn != null) {
      // Field Work: my pending acks + my active field tickets.
      if (myEng == 0 && ![9, 10, 12].contains(st)) return true;
      return _statusFilterIn!.contains(st) && myEng == 2;
    }
    if (_statusFilter != null) {
      if (_statusFilter == 2) return st == 2 && myEng == 2;
      return st == _statusFilter && myEng != 3;
    }
    // Default (All): show every ticket assigned to this engineer.
    return true;
  }

  String _fmtDate(DateTime? d) {
    if (d == null) return 'Select';
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    final user = await LoginHelper.getUser();
    userid = user['id'];
  }

  int? userid;

  bool _inDateRange(dynamic raw) {
    if (_dateFrom == null && _dateTo == null) return true;
    final dt = _parseFlexibleDate(raw);
    // Missing/unparseable date → keep the ticket visible (don't hide assigned work)
    if (dt == null) return true;
    final day = DateTime(dt.year, dt.month, dt.day);
    if (_dateFrom != null && day.isBefore(_dateFrom!)) return false;
    if (_dateTo != null && day.isAfter(_dateTo!)) return false;
    return true;
  }

  DateTime? _parseFlexibleDate(dynamic raw) {
    if (raw == null) return null;
    final s = '$raw'.trim();
    if (s.isEmpty || s == 'null') return null;
    final iso = DateTime.tryParse(s);
    if (iso != null) return iso;
    // "14-08-2026" / "14/08/2026"
    final parts = s.split(RegExp(r'[\/\-.]'));
    if (parts.length >= 3) {
      final a = int.tryParse(parts[0]);
      final b = int.tryParse(parts[1]);
      final c = int.tryParse(parts[2].split(' ').first);
      if (a != null && b != null && c != null) {
        if (parts[0].length == 4) return DateTime(a, b, c);
        if (parts[2].length == 4) return DateTime(c, b, a);
      }
    }
    return null;
  }

  Future<DateTime?> _pickDate({
    required DateTime? current,
    DateTime? min,
    DateTime? max,
  }) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? min ?? now,
      firstDate: min ?? DateTime(now.year - 5),
      lastDate: max ?? DateTime(now.year + 1),
      builder: (ctx, child) {
        return Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.hwSlate,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return null;
    return DateTime(picked.year, picked.month, picked.day);
  }

  bool _matchesType(Map p) {
    if (_typeFilter == null) return true;
    if (_typeFilter == 'reopen') {
      return p['is_reopen'] == true ||
          p['parent_service_id'] != null ||
          '${p['request_type'] ?? ''}'.toLowerCase() == 'reopen';
    }
    final t = p['service_type'];
    final ti = t is int ? t : int.tryParse('${t ?? ''}');
    return ti == _typeFilter;
  }

  Future<void> showBottomSheetWidget(BuildContext context, Widget childWidget) async {
    final raised = await showModalBottomSheet<bool>(
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: childWidget,
      ),
    );
    if (!mounted) return;
    if (raised == true) {
      await Get.find<EnginnerSpareController>().refreshSpareListing(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.hwBg,
      body: CommonBackground(
        withImage: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.hwSlate200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search,
                              size: 18, color: Colors.grey.shade600),
                          const SizedBox(width: 6),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (v) =>
                                  setState(() => _query = v.trim()),
                              style: GoogleFonts.inter(fontSize: 13),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                isCollapsed: true,
                                hintText: 'Search equipment, code, client',
                              ),
                            ),
                          ),
                          if (_query.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              child: Icon(Icons.close,
                                  size: 16, color: Colors.grey.shade600),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color:
                        _hasActiveFilters ? AppColors.pillRedBg : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      onTap: _openFilters,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _hasActiveFilters
                                ? AppColors.primary.withOpacity(0.35)
                                : AppColors.hwSlate200,
                          ),
                        ),
                        child: Icon(
                          Icons.tune_rounded,
                          size: 20,
                          color: _hasActiveFilters
                              ? AppColors.primary
                              : AppColors.hwSlate,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Obx(() {
                final _ = serviceController.opplist.length;
                final ___ = serviceController.listVersion.value;
                if (serviceController.isLoading.value &&
                    serviceController.filteredList.isEmpty) {
                  return Expanded(
                    child: Center(child: CommonStyles.shimmerWidget()),
                  );
                }

                final q = _query.toLowerCase();
                final visible = serviceController.filteredList.where((p) {
                  if (p is! Map) return false;
                  final map = Map<String, dynamic>.from(p);
                  final st = map['service_status'] is int
                      ? map['service_status'] as int
                      : int.tryParse('${map['service_status']}') ?? -1;
                  final myEng = myEngineerStatusOf(map, userid);

                  if (!_matchesStatus(st, myEng)) {
                    return false;
                  }
                  if (!_inDateRange(map['createdAt'] ??
                      map['created_at'] ??
                      map['service_date'])) {
                    return false;
                  }
                  if (!_matchesType(map)) return false;
                  if (q.isEmpty) return true;
                  final hay = ('${map['equipment_name'] ?? ''} '
                          '${map['service_no_prefix'] ?? ''} '
                          '${map['request_by'] ?? ''} '
                          '${map['request_mobile'] ?? ''} '
                          '${map['remarks'] ?? ''}')
                      .toLowerCase();
                  return hay.contains(q);
                }).toList();

                if (visible.isEmpty ||
                    serviceController.errorMessage.isNotEmpty) {
                  return Expanded(
                    child: Center(
                      child: Text(
                        visible.isEmpty
                            ? 'No Services Found'
                            : 'Something Went Wrong',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          color: AppColors.hwSlate,
                        ),
                      ),
                    ),
                  );
                }

                return Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () =>
                        serviceController.engineerServiceList(
                          context,
                          showLoader: false,
                        ),
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final product = visible[index];
                        final productMap = Map<String, dynamic>.from(product);
                        final engineerStatus =
                            myEngineerStatusOf(productMap, userid);
                        final sid =
                            product['serviceRequestId'] ?? product['id'];
                        final serviceId =
                            sid is int ? sid : int.tryParse('${sid ?? ''}');

                        final st = productMap['service_status'] is int
                            ? productMap['service_status'] as int
                            : int.tryParse(
                                    '${productMap['service_status']}') ??
                                0;
                        // Workflow only for the primary engineer after they acknowledge.
                        final showWorkflow = engineerStatus == 2 &&
                            _fieldWorkStatuses.contains(st) &&
                            isPrimaryEngineer(productMap, userid);

                        return ServiceTicketCard(
                          data: productMap,
                          footerText: '${product['createdAt'] ?? ''}',
                          bottomBar: showWorkflow
                              ? EngineerDashboardWorkflowBar(
                                  key: ValueKey(
                                    'wf-$serviceId-$st-${serviceController.listVersion.value}',
                                  ),
                                  data: productMap,
                                  onStepComplete: _onWorkflowStepComplete,
                                  onEndDay: () => _openEndDayDetail(
                                    productMap,
                                    engineerStatus,
                                  ),
                                )
                              : null,
                          onViewParent: ServiceReopenParent.isReopen(
                                  Map<String, dynamic>.from(product))
                              ? () => ServiceReopenParent.openParent(
                                    context,
                                    data: Map<String, dynamic>.from(product),
                                    controller: serviceLookup,
                                    buildDetail: (parent) =>
                                        EngineerViewRequest(
                                      data: parent,
                                      engineerStatus: engineerStatus,
                                      custid: userid ?? 0,
                                    ),
                                  )
                              : null,
                          onViewDetails: () => _openServiceDetail(
                            product,
                            engineerStatus,
                          ),
                          onMilestone: serviceId == null
                              ? null
                              : () {
                                  Get.to(() => MilestoneScreen(
                                        serviceCode:
                                            '${product['service_no_prefix'] ?? '--'}',
                                        actions:
                                            serviceController.serviceActions,
                                        loading:
                                            serviceController.isLoadingActions,
                                        onLoad: () => serviceController
                                            .fetchServiceActions(
                                                context, serviceId),
                                      ));
                                },
                          onAction: ![3, 1, 9, 2]
                                  .contains(product['service_status'])
                              ? () {
                                  showBottomSheetWidget(
                                    context,
                                    SpareRequest(
                                      serviceId: product['serviceRequestId'],
                                      data: product,
                                    ),
                                  );
                                }
                              : null,
                          actionLabel: 'SPARE',
                        );
                      },
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onWorkflowStepComplete(int? newStatus) async {
    await serviceController.engineerServiceList(context, showLoader: false);
    if (mounted) setState(() {});
  }

  Future<void> _openEndDayDetail(
    Map<String, dynamic> product,
    int engineerStatus,
  ) async {
    final result = await Navigator.push<Map<String, dynamic>?>(
      context,
      MaterialPageRoute(
        builder: (_) => EngineerViewRequest(
          data: product,
          engineerStatus: engineerStatus,
          custid: userid ?? 0,
          openEndDayOnLoad: true,
          dashboardEndDay: true,
        ),
      ),
    );
    if (!mounted) return;
    await serviceController.engineerServiceList(context, showLoader: false);
    if (mounted) setState(() {});
  }

  Future<void> _openServiceDetail(
    Map<String, dynamic> product,
    int engineerStatus,
  ) async {
    final result = await Navigator.push<Map<String, dynamic>?>(
      context,
      MaterialPageRoute(
        builder: (_) => EngineerViewRequest(
          data: product,
          engineerStatus: engineerStatus,
          custid: userid ?? 0,
        ),
      ),
    );
    if (!mounted) return;
    await serviceController.engineerServiceList(context, showLoader: false);
    if (mounted) setState(() {});
  }

  Future<void> _openFilters() async {
    int? status = _statusFilter;
    List<int>? statusIn =
        _statusFilterIn != null ? List<int>.from(_statusFilterIn!) : null;
    DateTime? dateFrom = _dateFrom;
    DateTime? dateTo = _dateTo;
    dynamic type = _typeFilter;

    bool fieldWorkSelected(List<int>? values) => _sameFieldWorkFilter(values);

    await showModalBottomSheet<void>(
      useSafeArea: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final maxH = MediaQuery.of(ctx).size.height * 0.78;
        return StatefulBuilder(
          builder: (ctx, setModal) {
            Widget sectionTitle(String label) => Padding(
                  padding: const EdgeInsets.only(bottom: 8, top: 4),
                  child: Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.hwSlate,
                    ),
                  ),
                );

            Widget chip(String label, bool selected, VoidCallback onTap) {
              return GestureDetector(
                onTap: onTap,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : AppColors.hwSlate200,
                    ),
                  ),
                  child: Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : AppColors.hwSlate,
                    ),
                  ),
                ),
              );
            }

            Widget chipWrap(List<Widget> children) => Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: children,
                );

            Widget dateField({
              required String label,
              required DateTime? value,
              required VoidCallback onTap,
              VoidCallback? onClear,
            }) {
              return Expanded(
                child: GestureDetector(
                  onTap: onTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.hwSlate200),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                label,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: AppColors.hwSlate,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _fmtDate(value),
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: value != null
                                      ? AppColors.hwSlate
                                      : AppColors.hwSlate400,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (value != null && onClear != null)
                          GestureDetector(
                            onTap: onClear,
                            child: Icon(Icons.close,
                                size: 16, color: AppColors.hwSlate400),
                          )
                        else
                          Icon(Icons.calendar_today_outlined,
                              size: 16, color: AppColors.hwSlate400),
                      ],
                    ),
                  ),
                ),
              );
            }

            return SafeArea(
              child: SizedBox(
                height: maxH,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppColors.hwSlate200,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Filters',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            sectionTitle('Status'),
                            chipWrap([
                              chip('Field Work', fieldWorkSelected(statusIn),
                                  () {
                                setModal(() {
                                  statusIn =
                                      List<int>.from(_fieldWorkStatuses);
                                  status = null;
                                });
                              }),
                              chip('Assigned',
                                  statusIn == null && status == 1, () {
                                setModal(() {
                                  statusIn = null;
                                  status = 1;
                                });
                              }),
                              chip('Approved',
                                  statusIn == null && status == 2, () {
                                setModal(() {
                                  statusIn = null;
                                  status = 2;
                                });
                              }),
                              chip('En route',
                                  statusIn == null && status == 4, () {
                                setModal(() {
                                  statusIn = null;
                                  status = 4;
                                });
                              }),
                              chip('On Site', statusIn == null && status == 5,
                                  () {
                                setModal(() {
                                  statusIn = null;
                                  status = 5;
                                });
                              }),
                              chip('Closed', statusIn == null && status == 9,
                                  () {
                                setModal(() {
                                  statusIn = null;
                                  status = 9;
                                });
                              }),
                              chip('Waiting to close',
                                  statusIn == null && status == 10, () {
                                setModal(() {
                                  statusIn = null;
                                  status = 10;
                                });
                              }),
                              chip('All', statusIn == null && status == null,
                                  () {
                                setModal(() {
                                  statusIn = null;
                                  status = null;
                                });
                              }),
                              ..._statusOptions.entries
                                  .where((e) =>
                                      e.key != 1 &&
                                      e.key != 2 &&
                                      e.key != 4 &&
                                      e.key != 5 &&
                                      e.key != 9 &&
                                      e.key != 10)
                                  .map(
                                    (e) => chip(
                                        e.value,
                                        statusIn == null && status == e.key,
                                        () {
                                      setModal(() {
                                        statusIn = null;
                                        status = e.key;
                                      });
                                    }),
                                  ),
                            ]),
                            const SizedBox(height: 14),
                            sectionTitle('Date'),
                            Row(
                              children: [
                                dateField(
                                  label: 'From',
                                  value: dateFrom,
                                  onTap: () async {
                                    final picked = await _pickDate(
                                      current: dateFrom,
                                      max: dateTo,
                                    );
                                    if (picked == null) return;
                                    setModal(() {
                                      dateFrom = picked;
                                      if (dateTo != null &&
                                          dateTo!.isBefore(picked)) {
                                        dateTo = picked;
                                      }
                                    });
                                  },
                                  onClear: () =>
                                      setModal(() => dateFrom = null),
                                ),
                                const SizedBox(width: 10),
                                dateField(
                                  label: 'To',
                                  value: dateTo,
                                  onTap: () async {
                                    final picked = await _pickDate(
                                      current: dateTo,
                                      min: dateFrom,
                                    );
                                    if (picked == null) return;
                                    setModal(() {
                                      dateTo = picked;
                                      if (dateFrom != null &&
                                          dateFrom!.isAfter(picked)) {
                                        dateFrom = picked;
                                      }
                                    });
                                  },
                                  onClear: () =>
                                      setModal(() => dateTo = null),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            sectionTitle('Type'),
                            chipWrap([
                              chip('All types', type == null, () {
                                setModal(() => type = null);
                              }),
                              chip('Breakdown', type == 1, () {
                                setModal(() => type = 1);
                              }),
                              chip('PMS', type == 2, () {
                                setModal(() => type = 2);
                              }),
                              chip('Enquiry', type == 3, () {
                                setModal(() => type = 3);
                              }),
                              chip('Reopen', type == 'reopen', () {
                                setModal(() => type = 'reopen');
                              }),
                            ]),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _statusFilter = null;
                                  _statusFilterIn = null;
                                  _dateFrom = null;
                                  _dateTo = null;
                                  _typeFilter = null;
                                });
                                Navigator.pop(ctx);
                              },
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(44),
                              ),
                              child: const Text('Clear'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  _statusFilter = status;
                                  _statusFilterIn = statusIn != null
                                      ? List<int>.from(statusIn!)
                                      : null;
                                  _dateFrom = dateFrom;
                                  _dateTo = dateTo;
                                  _typeFilter = type;
                                });
                                Navigator.pop(ctx);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(44),
                              ),
                              child: const Text('Apply'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
