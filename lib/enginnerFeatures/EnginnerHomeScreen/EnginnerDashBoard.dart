import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/engineer_status.dart';
import '../../core/logindetail.dart';
import '../../customerFeatures/controller/service_controller.dart';
import '../../ui/MilestoneScreen.dart';
import '../../ui/color/appColor.dart';
import '../../ui/widgets/ServiceTicketCard.dart';
import '../../ui/widgets/service_reopen_parent.dart';
import '../Engcontroller/enginnerService_controller.dart';
import '../Engcontroller/enginnerSpare_controlller.dart';
import '../EngineerWidget/EngineerView.dart';
import '../EngineerWidget/engineer_dashboard_workflow_bar.dart';
import '../EngineerWidget/spareRequest.dart';

const _kBg = Color(0xFFF6F7F9);
const _kSubtle = Color(0xFF6B7280);
const _kNavy = Color(0xFF1E3A5F);

class EngineerDashboard extends StatefulWidget {
  final VoidCallback? onOpenAllServices;

  const EngineerDashboard({super.key, this.onOpenAllServices});

  @override
  State<EngineerDashboard> createState() => _EngineerDashboardState();
}

class _EngineerDashboardState extends State<EngineerDashboard> {
  final EnginnerserviceController _serviceController =
      Get.put(EnginnerserviceController());
  final EnginnerSpareController _spareController =
      Get.put(EnginnerSpareController());
  final ServiceController _serviceLookup = Get.put(ServiceController());

  static const _fieldWorkStatuses = [2, 4, 5, 11];

  String? _userName;
  int? _userId;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user = await LoginHelper.getUser();
    if (!mounted) return;
    setState(() {
      _userName = user['name']?.toString();
      _userId = user['id'] is int ? user['id'] as int : int.tryParse('${user['id']}');
    });
    if (mounted) _spareController.loadEngineerStock(context);
  }

  Future<void> _refresh() async {
    await Future.wait([
      _serviceController.engineerServiceList(context, showLoader: false),
      _spareController.RequestedSpares(context, null),
      _spareController.loadEngineerStock(context),
    ]);
  }

  int _statusOf(dynamic item) {
    if (item is! Map) return -1;
    final raw = item['service_status'];
    if (raw is int) return raw;
    return int.tryParse('${raw ?? ''}') ?? -1;
  }

  int _countStatus(int status) {
    return _serviceController.opplist
        .where((e) => _statusOf(e) == status)
        .length;
  }

  int _spareInt(dynamic raw) {
    if (raw is int) return raw;
    return int.tryParse('${raw ?? ''}') ?? -1;
  }

  /// Spares the warehouse has dispatched and the engineer has not received yet.
  int _dispatchCount() {
    return _spareController.requestedSpares.where((e) {
      if (e['is_holding'] == true || '${e['row_kind'] ?? ''}' == 'holding') {
        return false;
      }
      return _spareInt(e['fulfillment_status']) == 1;
    }).length;
  }

  List<Map<String, dynamic>> get _pendingAckTickets {
    return _serviceController.opplist
        .where((e) {
          if (e is! Map) return false;
          final map = Map<String, dynamic>.from(e);
          final st = _statusOf(map);
          return myEngineerStatusOf(map, _userId) == 0 &&
              ![9, 10, 12].contains(st);
        })
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  List<Map<String, dynamic>> get _fieldWorkTickets {
    return _serviceController.opplist
        .where((e) {
          if (e is! Map) return false;
          final map = Map<String, dynamic>.from(e);
          // Active field work only for engineers who have acknowledged.
          return _fieldWorkStatuses.contains(_statusOf(map)) &&
              myEngineerStatusOf(map, _userId) == 2;
        })
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning';
    if (h < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  Future<void> _onWorkflowStepComplete(int? newStatus) async {
    await Future.wait([
      _serviceController.engineerServiceList(context, showLoader: false),
      _spareController.RequestedSpares(context, null),
    ]);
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
          custid: _userId ?? 0,
          openEndDayOnLoad: true,
          dashboardEndDay: true,
        ),
      ),
    );
    if (!mounted) return;
    await Future.wait([
      _serviceController.engineerServiceList(context, showLoader: false),
      _spareController.RequestedSpares(context, null),
    ]);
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
          custid: _userId ?? 0,
        ),
      ),
    );
    if (!mounted) return;
    await Future.wait([
      _serviceController.engineerServiceList(context, showLoader: false),
      _spareController.RequestedSpares(context, null),
    ]);
    if (mounted) setState(() {});
  }

  int _engineerStatus(Map<String, dynamic> product) {
    return myEngineerStatusOf(product, _userId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _refresh,
          child: Obx(() {
            final _ = _serviceController.opplist.length;
            final ___ = _serviceController.listVersion.value;
            _spareController.requestedSpares.length;
            final pendingAck = _pendingAckTickets;
            final fieldWork = _fieldWorkTickets;
            final hasCards = pendingAck.isNotEmpty || fieldWork.isNotEmpty;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _welcomeCard(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Active field work',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hwSlate900,
                        ),
                      ),
                    ),
                    // if (widget.onOpenAllServices != null)
                    //   TextButton(
                    //     onPressed: widget.onOpenAllServices,
                    //     child: Text(
                    //       'All services',
                    //       style: GoogleFonts.inter(
                    //         fontSize: 13,
                    //         fontWeight: FontWeight.w600,
                    //         color: AppColors.primary,
                    //       ),
                    //     ),
                    //   ),
                  ],
                ),
                // const SizedBox(height: 4),
                // Text(
                //   'Swipe on each card to progress: En route → Onsite → Start → End',
                //   style: GoogleFonts.inter(
                //     fontSize: 12,
                //     color: _kSubtle,
                //   ),
                // ),
                const SizedBox(height: 12),
                if (_serviceController.isLoading.value)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (!hasCards)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.check_circle_outline,
                            size: 40, color: Colors.grey.shade400),
                        const SizedBox(height: 10),
                        Text(
                          'No active field tickets',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.hwSlate,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Acknowledge assigned calls or check All services.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: _kSubtle,
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  ...pendingAck.map((product) {
                    final engineerStatus = _engineerStatus(product);
                    return ServiceTicketCard(
                      data: product,
                      footerText: '${product['createdAt'] ?? ''}',
                      onViewDetails: () =>
                          _openServiceDetail(product, engineerStatus),
                    );
                  }),
                  ...fieldWork.map((product) {
                    final engineerStatus = _engineerStatus(product);
                    final sid =
                        product['serviceRequestId'] ?? product['id'];
                    final serviceId =
                        sid is int ? sid : int.tryParse('${sid ?? ''}');

                    return ServiceTicketCard(
                      data: product,
                      footerText: '${product['createdAt'] ?? ''}',
                      bottomBar: isPrimaryEngineer(product, _userId)
                          ? EngineerDashboardWorkflowBar(
                        key: ValueKey(
                          'wf-$serviceId-${_statusOf(product)}-${_serviceController.listVersion.value}',
                        ),
                        data: product,
                        onStepComplete: _onWorkflowStepComplete,
                        onEndDay: () =>
                            _openEndDayDetail(product, engineerStatus),
                      )
                          : null,
                      onViewParent: ServiceReopenParent.isReopen(product)
                          ? () => ServiceReopenParent.openParent(
                                context,
                                data: product,
                                controller: _serviceLookup,
                                buildDetail: (parent) => EngineerViewRequest(
                                  data: parent,
                                  engineerStatus: engineerStatus,
                                  custid: _userId ?? 0,
                                ),
                              )
                          : null,
                      onViewDetails: () =>
                          _openServiceDetail(product, engineerStatus),
                      onMilestone: serviceId == null
                          ? null
                          : () {
                              Get.to(() => MilestoneScreen(
                                    serviceCode:
                                        '${product['service_no_prefix'] ?? '--'}',
                                    actions: _serviceController.serviceActions,
                                    loading:
                                        _serviceController.isLoadingActions,
                                    onLoad: () =>
                                        _serviceController.fetchServiceActions(
                                            context, serviceId),
                                  ));
                            },
                      onAction: ![3, 1, 9, 2]
                              .contains(product['service_status'])
                          ? () async {
                              final raised = await showModalBottomSheet<bool>(
                                useSafeArea: true,
                                isScrollControlled: true,
                                context: context,
                                backgroundColor: Colors.white,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(16)),
                                ),
                                builder: (ctx) => Padding(
                                  padding: EdgeInsets.only(
                                    bottom:
                                        MediaQuery.of(ctx).viewInsets.bottom,
                                  ),
                                  child: SpareRequest(
                                    serviceId: product['serviceRequestId'],
                                    data: product,
                                  ),
                                ),
                              );
                              if (!mounted) return;
                              if (raised == true) {
                                await _spareController
                                    .refreshSpareListing(context);
                              }
                            }
                          : null,
                      actionLabel: 'SPARE',
                    );
                  }),
                ],
              ],
            );
          }),
        ),
      ),
    );
  }

  Future<void> _openHoldingStock() async {
    await _spareController.loadEngineerStock(context);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Obx(() {
          final stock = _spareController.engineerStock.where((e) {
            final q = e['qty'];
            final n = q is int ? q : int.tryParse('${q ?? ''}') ?? 0;
            return n > 0;
          }).toList();
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                const SizedBox(height: 14),
                Text(
                  'Holding stock',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.hwSlate900,
                  ),
                ),
                const SizedBox(height: 12),
                if (stock.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'No holding quantity.',
                      style: GoogleFonts.inter(color: AppColors.hwSlate),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(ctx).size.height * 0.5,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: stock.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final row = stock[i];
                        final qty = row['qty'];
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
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
                                      '${row['spare_item'] ?? row['item_code'] ?? 'Spare'}',
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.hwSlate900,
                                      ),
                                    ),
                                    if ('${row['part_no'] ?? row['item_code'] ?? ''}'
                                        .trim()
                                        .isNotEmpty)
                                      Text(
                                        '${row['part_no'] ?? row['item_code']}',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: AppColors.hwSlate,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Text(
                                'Hold $qty',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.pillAmberFg,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        });
      },
    );
  }

  String _todayLabel() {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final now = DateTime.now();
    return '${now.day} ${months[now.month - 1]} ${now.year}';
  }

  Widget _welcomeCard() {
    final name = (_userName ?? 'Engineer').split(' ').first;
    final assigned = _countStatus(1);
    final enroute = _countStatus(4);
    final onhold = _countStatus(11);
    final dispatch = _dispatchCount();

    // final active = assigned + enroute + onsite;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: _kNavy,
        borderRadius: BorderRadius.circular(16),
        border: Border(
          left: BorderSide(color: AppColors.primary, width: 4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _greeting(),
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withOpacity(0.72),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      style: GoogleFonts.inter(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Holding stock',
                onPressed: _openHoldingStock,
                icon: const Icon(Icons.inventory_2_outlined, color: Colors.white),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _todayLabel(),
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
              ),
            ],
          ),
          // const SizedBox(height: 8),
          // Text(
          //   active == 0
          //       ? 'No open field tickets right now'
          //       : '$active open ticket${active == 1 ? '' : 's'} for today',
          //   style: GoogleFonts.inter(
          //     fontSize: 13,
          //     color: Colors.white.withOpacity(0.78),
          //   ),
          // ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _statCell(
                  label: 'Assigned',
                  count: assigned,
                  icon: Icons.assignment_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statCell(
                  label: 'En route',
                  count: enroute,
                  icon: Icons.directions_car_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statCell(
                  label: 'On Hold',
                  count: onhold,
                  icon: Icons.location_on_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statCell(
                  label: 'Dispatch',
                  count: dispatch,
                  icon: Icons.workspace_premium,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statCell({
    required String label,
    required int count,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.white.withOpacity(0.75)),
          const SizedBox(height: 8),
          Text(
            '$count',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.white.withOpacity(0.65),
            ),
          ),
        ],
      ),
    );
  }
}
