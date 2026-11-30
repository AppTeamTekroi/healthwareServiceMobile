import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../Login/loginScreen.dart';
import '../../Login/login_controller.dart';
import '../../enginnerFeatures/Engcontroller/enginnerSpare_controlller.dart';
import '../../customerFeatures/controller/service_controller.dart';
import '../../customerFeatures/equipmentWidget/notificationWidget.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/CommonBackground.dart';
import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/headers.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/ServiceTicketCard.dart';
import '../../ui/widgets/richtext.dart';
import '../../ui/widgets/service_reopen_parent.dart';
import 'package:get/get.dart';

import '../ManagerController/managerService_controller.dart';
import 'EngineerAssignSheet.dart';
import 'ServiceDetailScreen.dart';
import 'ServiceMilestoneSheet.dart';

class ManagerServicescreen extends StatefulWidget {
  const ManagerServicescreen({super.key});

  @override
  State<ManagerServicescreen> createState() => _ManagerServicescreenState();
}

class _ManagerServicescreenState extends State<ManagerServicescreen> {
  ManagerServiceController serviceController =
      Get.put(ManagerServiceController());
  ServiceController serviceController1 = Get.put(ServiceController());
  EnginnerSpareController spareController = Get.put(EnginnerSpareController());

  LoginController lc = Get.put(LoginController());

  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  /// Default: all statuses / dates (so region services always show)
  int? _statusFilter;
  DateTime? _dateFrom;
  DateTime? _dateTo;
  dynamic _typeFilter;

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

  bool get _hasActiveFilters =>
      _statusFilter != null ||
      _typeFilter != null ||
      _dateFrom != null ||
      _dateTo != null;

  String _fmtDate(DateTime? d) {
    if (d == null) return 'Select';
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void showBottomSheetWidget(BuildContext context, Widget childWidget) {
    showModalBottomSheet(
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      builder: (context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: childWidget,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // Data is prefetched globally in ManagerBottomNav._prefetch.
    // Dashboard "Rejected" KPI → open this tab filtered for reassignment.
    ever(serviceController.pendingServiceStatusFilter, (status) {
      if (status == null || !mounted) return;
      setState(() {
        _statusFilter = status;
        // Show all matching calls, not only this month.
        _dateFrom = null;
        _dateTo = null;
        _typeFilter = null;
        _searchQuery = '';
        _searchController.clear();
      });
      serviceController.pendingServiceStatusFilter.value = null;
    });
  }

  bool _hasRejectedEngineer(Map product) {
    final engineers = (product['engineers'] as List?) ?? const [];
    return engineers.any((e) {
      if (e is! Map) return false;
      final s = e['status'] ?? e['service_status'];
      final si = s is int ? s : int.tryParse('${s ?? ''}');
      return si == 3;
    });
  }

  bool _matchesStatusFilter(Map product) {
    final shown = displayServiceStatus(Map<String, dynamic>.from(product));
    if (_statusFilter == null) return true;
    // Rejected queue: call rejected, or an engineer declined and it needs reassign.
    if (_statusFilter == 3) {
      if ([9, 10, 12].contains(shown)) return false;
      return shown == 3 || _hasRejectedEngineer(product);
    }
    return shown == _statusFilter;
  }

  bool _inDateRange(dynamic raw) {
    if (_dateFrom == null && _dateTo == null) return true;
    final dt = DateTime.tryParse('${raw ?? ''}');
    if (dt == null) return true; // keep visible if date missing / unparseable
    final day = DateTime(dt.year, dt.month, dt.day);
    if (_dateFrom != null && day.isBefore(_dateFrom!)) return false;
    if (_dateTo != null && day.isAfter(_dateTo!)) return false;
    return true;
  }

  bool _matchesType(Map product) {
    if (_typeFilter == null) return true;
    if (_typeFilter == 'reopen') {
      return product['is_reopen'] == true ||
          product['parent_service_id'] != null ||
          '${product['request_type'] ?? ''}'.toLowerCase() == 'reopen';
    }
    final t = product['service_type'];
    final ti = t is int ? t : int.tryParse('${t ?? ''}');
    return ti == _typeFilter;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.hwBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 42,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.hwSlate200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search,
                              size: 18, color: AppColors.hwSlate400),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (v) =>
                                  setState(() => _searchQuery = v.trim()),
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppColors.hwSlate900,
                              ),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                isCollapsed: true,
                                hintText: 'Search tickets',
                                hintStyle: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: AppColors.hwSlate400,
                                ),
                              ),
                            ),
                          ),
                          if (_searchQuery.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              child: Icon(Icons.close,
                                  size: 16, color: AppColors.hwSlate400),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Material(
                    color: _hasActiveFilters
                        ? AppColors.pillRedBg
                        : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      onTap: _openFilters,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 42,
                        height: 42,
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
              // const SizedBox(height: 8),
              // _quickStatusChips(),
              const SizedBox(height: 8),
              Expanded(
                child: Obx(() {
                  final q = _searchQuery.toLowerCase();
                  final filteredList = serviceController.opplist
                      .whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .where((product) {
                    if (q.isNotEmpty) {
                      final hay = [
                        product['equipment_name'],
                        product['service_no_prefix'],
                        product['request_by'],
                        product['request_mobile'],
                        product['remarks'],
                      ]
                          .map((e) => '${e ?? ''}'.toLowerCase())
                          .join(' ');
                      if (!hay.contains(q)) return false;
                    }
                    if (!_matchesStatusFilter(product)) {
                      return false;
                    }
                    if (!_inDateRange(
                        product['created_at'] ??
                            product['createdAt'] ??
                            product['service_date'] ??
                            product['serviceDate'])) {
                      return false;
                    }
                    if (!_matchesType(product)) return false;
                    return true;
                  }).toList();

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () =>
                        serviceController.refreshServiceDashboard(context),
                    child: filteredList.isEmpty ||
                            serviceController.errorMessage.isNotEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            children: [
                              SizedBox(height: MediaQuery.of(context).size.height * 0.22),
                              Center(
                                child: Text(
                                  filteredList.isEmpty
                                      ? 'No services match filters'
                                      : 'Something Went Wrong',
                                  style: GoogleFonts.inter(
                                    fontSize: 15,
                                    color: AppColors.hwSlate,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 12),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    itemCount: filteredList.length,
                    itemBuilder: (context, index) {
                      final product = filteredList[index];

                      return ServiceTicketCard(
                        data: product,
                        footerText: product['createdAt'],
                        onViewParent: ServiceReopenParent.isReopen(
                                Map<String, dynamic>.from(product))
                            ? () => ServiceReopenParent.openParent(
                                  context,
                                  data: Map<String, dynamic>.from(product),
                                  controller: serviceController1,
                                  buildDetail: (parent) =>
                                      ServiceDetailScreen(data: parent),
                                )
                            : null,
                        onViewDetails: () async {
                          if ((product['service_status'] ?? 0) > 3) {
                            await spareController.RequestedSpares(
                                context, product['id']);
                            await serviceController1.getWorkflow(
                                context, product['id']);
                          }
                          Get.to(() => ServiceDetailScreen(data: product));
                        },
                        onMilestone: () async {
                          await serviceController.actionList(
                              context, product['id']);
                          showBottomSheetWidget(
                            context,
                            const ServiceMilestoneSheet(),
                          );
                        },
                        onEngineers: ![9, 10, 12]
                                .contains(product['service_status'] ?? -1)
                            ? () async {
                                await showModalBottomSheet(
                                  useSafeArea: true,
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                  builder: (_) => EngineerAssignSheet(
                                    service:
                                        Map<String, dynamic>.from(product),
                                  ),
                                );
                                if (mounted) {
                                  await serviceController.serviceList(
                                      context, null);
                                }
                              }
                            : null,
                      );
                    },
                  ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickStatusChips() {
    Widget chip(String label, int? value) {
      final selected = _statusFilter == value;
      return GestureDetector(
        onTap: () => setState(() => _statusFilter = value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.hwSlate200,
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

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          chip('Pending', 0),
          const SizedBox(width: 8),
          chip('On Site', 5),
          const SizedBox(width: 8),
          chip('Closed', 9),
          const SizedBox(width: 8),
          chip('All', null),
        ],
      ),
    );
  }

  Future<void> _openFilters() async {
    int? status = _statusFilter;
    DateTime? dateFrom = _dateFrom;
    DateTime? dateTo = _dateTo;
    dynamic type = _typeFilter;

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
                              chip('Pending', status == 0, () {
                                setModal(() => status = 0);
                              }),
                              chip('On Site', status == 5, () {
                                setModal(() => status = 5);
                              }),
                              chip('Closed', status == 9, () {
                                setModal(() => status = 9);
                              }),
                              chip('Waiting to close', status == 10, () {
                                setModal(() => status = 10);
                              }),
                              chip('All', status == null, () {
                                setModal(() => status = null);
                              }),
                              ..._statusOptions.entries
                                  .where((e) =>
                                      e.key != 0 &&
                                      e.key != 5 &&
                                      e.key != 9 &&
                                      e.key != 10)
                                  .map(
                                    (e) => chip(e.value, status == e.key, () {
                                      setModal(() => status = e.key);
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
