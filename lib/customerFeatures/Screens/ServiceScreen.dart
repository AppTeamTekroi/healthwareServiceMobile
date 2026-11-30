import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/customerFeatures/controller/service_controller.dart';
import 'package:healthware/customerFeatures/equipmentWidget/ViewRequest.dart';
import 'package:healthware/customerFeatures/Screens/CustomerServiceDetailScreen.dart';

import '../../Login/login_controller.dart';
import '../../ui/MilestoneScreen.dart';
import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/headers.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/richtext.dart';
import '../../ui/loading.dart';
import 'package:get/get.dart';

import '../equipmentWidget/NewServiceRequestWidget.dart';
import '../equipmentWidget/ProductWidget.dart';
import '../equipmentWidget/ServiceRequest.dart';
import '../equipmentWidget/feedback.dart';

class Servicescreen extends StatefulWidget {
  const Servicescreen({super.key});

  @override
  State<Servicescreen> createState() => _ServicescreenState();
}

class _ServicescreenState extends State<Servicescreen> {
  String _searchQuery = '';
  int? _statusFilter;
  DateTime? _dateFrom;
  DateTime? _dateTo;
  dynamic _typeFilter;
  final TextEditingController _searchController = TextEditingController();

  static const Map<int, String> _statusOptions = {
    0: 'Pending',
    4: 'En route',
    5: 'On Site',
    9: 'Closed',
    10: 'Waiting to close',
    11: 'On Hold',
    12: 'Cancelled',
  };

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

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

  bool _inDateRange(Map product) {
    if (_dateFrom == null && _dateTo == null) return true;
    final raw = product['createdAt'] ??
        product['created_at'] ??
        product['service_date'];
    final dt = DateTime.tryParse('${raw ?? ''}');
    if (dt == null) return false;
    final day = DateTime(dt.year, dt.month, dt.day);
    if (_dateFrom != null && day.isBefore(_dateFrom!)) return false;
    if (_dateTo != null && day.isAfter(_dateTo!)) return false;
    return true;
  }

  bool _matchesType(Map product) {
    if (_typeFilter == null) return true;
    if (_typeFilter == 'reopen') {
      return product['is_reopen'] == true ||
          product['parent_service_id'] != null;
    }
    final t = product['service_type'];
    final ti = t is int ? t : int.tryParse('${t ?? ''}');
    return ti == _typeFilter;
  }

  List<dynamic> _visibleServices(List<dynamic> source) {
    final q = _searchQuery.toLowerCase();
    return source.where((item) {
      if (item is! Map) return false;
      final product = Map<String, dynamic>.from(item);
      final st = product['service_status'] is int
          ? product['service_status'] as int
          : int.tryParse('${product['service_status']}') ?? -1;
      if (_statusFilter != null && st != _statusFilter) return false;
      if (!_inDateRange(product)) return false;
      if (!_matchesType(product)) return false;
      if (q.isEmpty) return true;
      final hay = [
        product['equipment'],
        product['service_no_prefix'],
        product['remarks'],
      ].map((e) => '${e ?? ''}'.toLowerCase()).join(' ');
      return hay.contains(q);
    }).toList();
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
    // Loaded once from BottomNav prefetch; use AppBar refresh to reload.
  }

  bool _canCancelService(int status) => [0, 1, 2].contains(status);

  Future<void> _cancelService(Map<String, dynamic> product) async {
    final rawId = product['serviceRequestId'] ?? product['id'];
    final sid = rawId is int ? rawId : int.tryParse('${rawId ?? ''}');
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

  ServiceController serviceController = Get.put(ServiceController());
  LoginController loginController = Get.put(LoginController());
bool call = false;
  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 42,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: CommonStyles.listingPanel(border: Colors.white70),
                        child: Row(
                          children: [
                            const Icon(Icons.search,
                                size: 18, color: Colors.white70),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                onChanged: (v) =>
                                    setState(() => _searchQuery = v.trim()),
                                cursorColor: Colors.white,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: Colors.white,
                                ),
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  isCollapsed: true,
                                  hintText: 'Search services',
                                  hintStyle: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: Colors.white70,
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
                                child: const Icon(Icons.close,
                                    size: 16, color: Colors.white70),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap: _openFilters,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: CommonStyles.listingPanel(
                            border: _hasActiveFilters
                                ? Colors.white
                                : Colors.white70,
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            size: 20,
                            color: _hasActiveFilters
                                ? Colors.white
                                : Colors.white70,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Padding(
              //   padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              //   child: _quickStatusChips(),
              // ),

              Obx(() {
                final loading = serviceController.isLoading.value &&
                    serviceController.filteredList.isEmpty;
                if (loading) {
                  return Expanded(child: CommonStyles.shimmerWidget());
                }
                final visible =
                    _visibleServices(serviceController.filteredList);
                final empty = visible.isEmpty ||
                    serviceController.errorMessage.isNotEmpty;
                return Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => serviceController.serviceList(
                      context,
                      showLoader: false,
                    ),
                    child: empty
                        ? CommonStyles.listingEmpty(
                            visible.isEmpty
                                ? 'No services match filters'
                                : 'Something Went Wrong',
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            itemCount: visible.length,
                                      itemBuilder: (context, index) {
                                        if (index == visible.length) {
                                          return Center(
                                              child: CircularProgressIndicator());
                                        }

                                        final product = visible[index];
                                        int status = product['service_status'];
                                        if (![0, 1, 3].contains(status)) {
                                            call == true;
                                        }
                                        return Padding(
                                            padding: EdgeInsets.symmetric(
                                                vertical: h * 0.002
                                            ),
                                            child: Card(
                                              elevation: 0,
                                              clipBehavior: Clip.antiAlias,
                                            color: CommonStyles.listingFill,
                                              shape: CommonStyles.listingCardShape(),
                                              child: InkWell(
                                                onTap: () => _openServiceActions(
                                                  Map<String, dynamic>.from(product),
                                                  status,
                                                ),
                                              child: Padding(
                                                padding: EdgeInsets.symmetric(
                                                    horizontal: w * 0.02,
                                                    vertical: h * 0.01
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Expanded(
                                                          child: Text(
                                                          '${product['equipment'] ?? ''}',
                                                          maxLines: 1,
                                                          overflow:
                                                              TextOverflow.ellipsis,
                                                          style: GoogleFonts
                                                              .roboto(
                                                            fontSize: 16,
                                                            color: Colors.white,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w700,
                                                          ),
                                                        ),
                                                        ),
                                                        SizedBox(
                                                          width: 10,
                                                        ),
                                                        Text(
                                                          getStatusText(
                                                              status),
                                                          style: CommonStyles
                                                              .requestTextStyle(
                                                            color:
                                                                getStatusColor(
                                                                    status)
                                                          ),
                                                        ),
                                                        IconButton(
                                                          tooltip: 'Actions',
                                                          padding: EdgeInsets.zero,
                                                          visualDensity:
                                                              VisualDensity.compact,
                                                          constraints:
                                                              const BoxConstraints.tightFor(
                                                            width: 44,
                                                            height: 44,
                                                          ),
                                                          icon: const Icon(
                                                            Icons.more_horiz_outlined,
                                                            size: 24,
                                                            color: Colors.white,
                                                          ),
                                                          onPressed: () =>
                                                              _openServiceActions(
                                                            Map<String, dynamic>.from(
                                                                product),
                                                            status,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    Padding(
                                                      padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                      child: CommonRichText(
                                                        label:
                                                        'Service Code:',
                                                        value:
                                                        "${product['service_no_prefix'] ?? '--'}",
                                                      ),
                                                    ),
                                                    if (status != 3)
                                                      Column(
                                                        children: [
                                                          Padding(
                                                            padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                            child: CommonRichText(
                                                              label:
                                                                  'Service Date:',
                                                              value:
                                                                  "${product['service_date'] ?? '--'}",
                                                            ),
                                                          ),
                                                        ],
                                                      ),

                                                    if (product[
                                                            'request_by'] !=
                                                        null) ...[
                                                      Padding(
                                                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                        child: CommonRichText(
                                                            label:
                                                                'Request By:   ',
                                                            value: product[
                                                                    'request_by'] ??
                                                                '--'),
                                                      ),
                                                      Padding(
                                                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                        child: CommonRichText(
                                                            label:
                                                                'Request PH:  ',
                                                            value: "${product[
                                                                       'request_mobile'] ??
                                                                          '00000XX000'}"),
                                                      ),

                                                      // Text("Purchased Date: @5/01/2025",
                                                      //   style: GoogleFonts.roboto(fontWeight: FontWeight.w400),)
                                                    ],
                                                    // if (![3, 2, 1, 0
                                                    // ].contains(status)) ...[
                                                    //   Padding(
                                                    //     padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                    //     child: CommonRichText(
                                                    //         label:
                                                    //             'Engineer:       ',
                                                    //         value: product[
                                                    //                 'engineer_name'] ??
                                                    //             '--'),
                                                    //   ),
                                                    //   Padding(
                                                    //     padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                    //     child: CommonRichText(
                                                    //         label:
                                                    //             'Engineer PH: ',
                                                    //         value: "${
                                                    //           product['engineer_mobile'] ??
                                                    //               '00000XX000'
                                                    //         }"),
                                                    //   ),
                                                    //
                                                    //   // Text("Purchased Date: @5/01/2025",
                                                    //   //   style: GoogleFonts.roboto(fontWeight: FontWeight.w400),)
                                                    // ],
                                                    Padding(
                                                      padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                      child: CommonRichText(
                                                        label: 'Issue:             ',
                                                        value: product['fault_category'] != null
                                                            ? "${product['fault_category']} - ${product['fault_category_others'] ?? ''}"
                                                            : (product['remarks'] ?? '--'),
                                                      ),
                                                    ),
                                                    Padding(
                                                      padding: const EdgeInsets.symmetric(vertical: 2.0),
                                                      child: CommonRichText(
                                                        label:
                                                        'Requested At:',
                                                        value:
                                                        "${product['createdAt'] ?? '--'}",
                                                      ),
                                                    ),
                                                    Align(
                                                      alignment: Alignment
                                                          .bottomRight,
                                                      child: Text(
                                                        getServiceText(product[
                                                            'service_type']),
                                                        style: CommonStyles
                                                            .requestTextStyle(
                                                                color: Colors
                                                                    .white,
                                                                weight:
                                                                    FontWeight
                                                                        .w400),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            ));
                                      },
                          ),
                  ),
                );
              })
            ],
          ),
        ),
    );
  }

  Future<void> _openServiceActions(
    Map<String, dynamic> product,
    int status,
  ) async {
    final value = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        Widget action({
          required int id,
          required IconData icon,
          required String label,
          Color? color,
        }) {
          return ListTile(
            leading: Icon(icon, color: color ?? AppColors.hwSlate),
            title: Text(
              label,
              style: GoogleFonts.roboto(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: color ?? Colors.black,
              ),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
            minVerticalPadding: 12,
            onTap: () => Navigator.pop(ctx, id),
          );
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${product['equipment'] ?? 'Service'}  ${product['service_no_prefix'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.roboto(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
              action(
                id: 1,
                icon: Icons.visibility_outlined,
                label: 'View',
              ),
              if (status == 9)
                action(
                  id: 4,
                  icon: Icons.rate_review_outlined,
                  label: 'Feedback',
                ),
              action(
                id: 5,
                icon: Icons.flag_outlined,
                label: 'Milestone',
              ),
              if (_canCancelService(status))
                action(
                  id: 6,
                  icon: Icons.cancel_outlined,
                  label: 'Cancel Request',
                  color: Colors.red.shade700,
                ),
              if (product['parent_service_id'] != null)
                action(
                  id: 7,
                  icon: Icons.account_tree_outlined,
                  label: 'View Parent Service',
                ),
              if (product['can_reopen'] == true)
                action(
                  id: 8,
                  icon: Icons.replay_outlined,
                  label: 'Open Reopen Actions',
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (value == null || !mounted) return;
    await _onServiceCardMenu(value, product);
  }

  Future<void> _onServiceCardMenu(int value, Map product) async {
    switch (value) {
      case 1:
        Get.to(
          () => CustomerServiceDetailScreen(
            data: Map<String, dynamic>.from(product),
          ),
        );
        break;
      case 2:
        showBottomSheetWidget(
          context,
          ServiceRequestWidget(
            data: product,
            fromEquipment: false,
            editService: true,
          ),
        );
        break;
      case 3:
        showBottomSheetWidget(
          context,
          ViewRequest(
            data: product,
            hold: true,
          ),
        );
        break;
      case 4:
        showBottomSheetWidget(
          context,
          FeedbackSurvey(data: product),
        );
        break;
      case 5:
        final id = product['serviceRequestId'] ?? product['id'];
        final sid = id is int ? id : int.tryParse('${id ?? ''}');
        if (sid == null) break;
        Get.to(
          () => MilestoneScreen(
            serviceCode: '${product['service_no_prefix'] ?? '--'}',
            actions: serviceController.serviceActions,
            loading: serviceController.isLoadingActions,
            onLoad: () =>
                serviceController.fetchServiceActions(context, sid),
          ),
        );
        break;
      case 6:
        await _cancelService(Map<String, dynamic>.from(product));
        break;
      case 7:
        final parentId = product['parent_service_id'];
        final parsedParentId =
            parentId is int ? parentId : int.tryParse('${parentId ?? ''}');
        if (parsedParentId == null) break;
        final parent =
            await serviceController.fetchServiceById(context, parsedParentId);
        if (parent is Map<String, dynamic>) {
          Get.to(() => CustomerServiceDetailScreen(data: parent));
        }
        break;
      case 8:
        Get.to(
          () => CustomerServiceDetailScreen(
            data: Map<String, dynamic>.from(product),
          ),
        );
        break;
    }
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
        final maxH = MediaQuery.of(ctx).size.height * 0.72;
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

            return SafeArea(
              child: SizedBox(
                height: maxH,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Text(
                        'Filters',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            sectionTitle('Status'),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                chip('Pending', status == 0,
                                    () => setModal(() => status = 0)),
                                chip('On Site', status == 5,
                                    () => setModal(() => status = 5)),
                                chip('Closed', status == 9,
                                    () => setModal(() => status = 9)),
                                chip('All', status == null,
                                    () => setModal(() => status = null)),
                                ..._statusOptions.entries
                                    .where((e) => ![0, 5, 9].contains(e.key))
                                    .map((e) => chip(
                                          e.value,
                                          status == e.key,
                                          () => setModal(() => status = e.key),
                                        )),
                              ],
                            ),
                            const SizedBox(height: 14),
                            sectionTitle('Date'),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () async {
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
                                    icon: const Icon(Icons.calendar_today,
                                        size: 16),
                                    label: Text('From: ${_fmtDate(dateFrom)}'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () async {
                                      final picked = await _pickDate(
                                        current: dateTo,
                                        min: dateFrom,
                                      );
                                      if (picked == null) return;
                                      setModal(() => dateTo = picked);
                                    },
                                    icon: const Icon(Icons.calendar_today,
                                        size: 16),
                                    label: Text('To: ${_fmtDate(dateTo)}'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            sectionTitle('Type'),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                chip('All types', type == null,
                                    () => setModal(() => type = null)),
                                chip('Breakdown', type == 1,
                                    () => setModal(() => type = 1)),
                                chip('PMS', type == 2,
                                    () => setModal(() => type = 2)),
                                chip('Enquiry', type == 3,
                                    () => setModal(() => type = 3)),
                                chip('Reopen', type == 'reopen',
                                    () => setModal(() => type = 'reopen')),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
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

  String getServiceText(int status) {
    switch (status) {
      case 1:
        return "Service";
      case 2:
        return "PMS";
      case 3: //Reject
        return "Enquiry";
      default:
        return "unk";
    }
  }

  String getStatusText(int status) {
    switch (status) {
      case 0:
        return "Pending";
      case 1:
        return "Pending";
      case 2:
        return "Approved";
      case 3: //Reject
        return "Pending";
      case 4:
        return "En route";
      case 5:
        return "On Site";
      case 6:
        return "Part Await";
      case 7:
        return "Part Approval";
      case 8:
        return "Part Reject";
      case 9:
        return "Closed";
      case 10:
        return "Waiting to close";
      case 12:
        return "Cancelled";
      default:
        return "issue";
    }
  }

  Color getStatusColor(int status) {
    switch (status) {
      case 0:
        return Color(0xFFCC934C); // Pending
      case 1:
        return Color(0xFFCC934C); // Assigned
      case 2:
        return Color(0xFF17B54C); // Approved
      case 3:
        return Color(0xFFCC934C); // Reject
      case 4:
        return Color(0xFFCC934C); // Enroute
      case 5:
        return Color(0xFF17B54C); // In Progress
      case 6:
        return Color(0xFFFA5C52); // Part Request/Await
      case 7:
        return Color(0xFF17B54C); // Part Approval
      case 8:
        return Color(0xFFFA5C52); // Part Reject
      case 9:
        return AppColors.primary;
      case 10:
        return AppColors.primary; // Closed
      default:
        return Colors.grey;
    }
  }
}
