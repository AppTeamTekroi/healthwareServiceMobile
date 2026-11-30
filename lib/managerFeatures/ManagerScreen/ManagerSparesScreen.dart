import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/core/logindetail.dart';
import 'package:healthware/core/engineer_status.dart';
import 'package:healthware/enginnerFeatures/Engcontroller/enginnerSpare_controlller.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../customerFeatures/controller/service_controller.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../ManagerController/managerService_controller.dart';
import 'ServiceDetailScreen.dart';

const _kCardBorder = Color(0xFFE2E8F0);
const _kHairline = Color(0xFFF1F5F9);
const _kRadius = 10.0;

class ManagerSparesScreen extends StatefulWidget {
  const ManagerSparesScreen({super.key});

  @override
  State<ManagerSparesScreen> createState() => _SparesScreenState();
}

class _SparesScreenState extends State<ManagerSparesScreen> {
  final EnginnerSpareController spareController =
      Get.put(EnginnerSpareController());
  final ServiceController serviceController1 = Get.put(ServiceController());
  final ManagerServiceController serviceController =
      Get.put(ManagerServiceController());

  int? role;
  int? _expandedIndex;
  final Set<int> _imageOpenIdx = {};
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  /// Default: all statuses / dates
  int? _statusFilter;
  DateTime? _dateFrom;
  DateTime? _dateTo;

  static const Map<int, String> _statusOptions = {
    0: 'Pending',
    1: 'Approved',
    2: 'Rejected',
    3: 'RMA Generated',
    4: 'RMA Closed',
    5: 'Cancelled',
    6: 'Holding',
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
      _dateFrom != null ||
      _dateTo != null;

  String _fmtDate(DateTime? d) {
    if (d == null) return 'Select';
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  @override
  void initState() {
    super.initState();
    _fetchData();
    ever(serviceController.pendingSpareStatusFilter, (status) {
      if (status == null || !mounted) return;
      setState(() {
        _statusFilter = status;
        _dateFrom = null;
        _dateTo = null;
        _searchQuery = '';
        _searchController.clear();
      });
      serviceController.pendingSpareStatusFilter.value = null;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    final user = await LoginHelper.getUser();
    if (!mounted) return;
    setState(() => role = jsonInt(user['role'] ?? user['loginType'], 0));
    await spareController.loadEngineerStock(context);
  }

  bool _inDateRange(dynamic raw) {
    if (_dateFrom == null && _dateTo == null) return true;
    final dt = DateTime.tryParse('${raw ?? ''}');
    if (dt == null) return true; // keep visible if date missing
    final day = DateTime(dt.year, dt.month, dt.day);
    if (_dateFrom != null && day.isBefore(_dateFrom!)) return false;
    if (_dateTo != null && day.isAfter(_dateTo!)) return false;
    return true;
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

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  bool _spareActionBusy = false;

  Future<void> handleSpareStatus(
      int id, int status, int service, int engineer, int equid) async {
    if (id < 0 || _spareActionBusy) return;
    _spareActionBusy = true;
    final loadingText = status == 1
        ? 'Approving spare…'
        : status == 2
            ? 'Rejecting spare…'
            : 'Updating spare…';
    try {
      LoadingOverlay.show(loadingText);
      final body = jsonEncode({
        'id': id,
        'service_id': service,
        'status': status,
        'engineer': engineer,
        'equipmentId': equid,
      });
      final response =
          await spareController.UpdateSpareRequest(context, body);
      if (!mounted) return;
      final ok = response['success'] == true;
      CommonStyles.showSnackbar(
        status: ok,
        message: response['message']?.toString() ??
            (ok ? 'Updated' : 'Something went wrong'),
      );
      if (ok) {
        await spareController.refreshSpareListing(context);
      }
    } catch (_) {
      if (!mounted) return;
      CommonStyles.showSnackbar(
          status: false, message: 'Something went wrong');
    } finally {
      _spareActionBusy = false;
      LoadingOverlay.hide();
    }
  }

  int _intOf(dynamic v, [int fallback = 0]) => jsonInt(v, fallback);

  List<Map<String, dynamic>> _approvedUnsent(int serviceId) {
    return spareController.filteredList.where((raw) {
      if (raw is! Map) return false;
      if (_intOf(raw['service_id']) != serviceId) return false;
      if (jsonInt(raw['status']) != 1) return false;
      if ('${raw['sap_doc_entry'] ?? ''}'.trim().isNotEmpty) return false;
      if ('${raw['source'] ?? ''}' == 'engineer_stock') return false;
      return true;
    }).map((raw) => Map<String, dynamic>.from(raw as Map)).toList();
  }

  Future<void> _syncServiceToSap(int serviceId) async {
    if (serviceId < 1 || _spareActionBusy) return;
    final lines = _approvedUnsent(serviceId);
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
                      final item = '${line['spare_item'] ?? line['item'] ?? line['partNo'] ?? line['part_no'] ?? 'Spare'}';
                      final part = '${line['partNo'] ?? line['part_no'] ?? line['item_code'] ?? ''}'.trim();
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
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: lines.isEmpty ? null : () => Navigator.pop(ctx, true),
            child: const Text('Sync these'),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    _spareActionBusy = true;
    try {
      LoadingOverlay.show('Syncing to SAP…');
      final response = await spareController.syncServiceToSap(context, serviceId);
      if (!mounted) return;
      final ok = response['success'] == true;
      CommonStyles.showSnackbar(
        status: ok,
        message: response['message']?.toString() ??
            (ok ? 'Synced' : 'SAP sync failed'),
      );
      if (ok) await spareController.refreshSpareListing(context);
    } catch (_) {
      if (mounted) {
        CommonStyles.showSnackbar(status: false, message: 'SAP sync failed');
      }
    } finally {
      _spareActionBusy = false;
      LoadingOverlay.hide();
    }
  }

  ({String label, Color bg, Color fg}) _fulfillmentBadge(
    int f, {
    bool isUnusedReturn = false,
  }) {
    switch (f) {
      case 1:
        return (
          label: 'Dispatched',
          bg: AppColors.pillBlueBg,
          fg: AppColors.pillBlueFg
        );
      case 2:
        return (
          label: 'Reached',
          bg: AppColors.pillGreenBg,
          fg: AppColors.pillGreenFg
        );
      case 3:
        return (
          label: 'Return pending',
          bg: AppColors.pillAmberBg,
          fg: AppColors.pillAmberFg
        );
      case 4:
        return (
          label: isUnusedReturn ? 'Returned' : 'Closed',
          bg: AppColors.pillGreenBg,
          fg: AppColors.pillGreenFg
        );
      case 5:
        return (
          label: 'On engineer',
          bg: AppColors.pillAmberBg,
          fg: AppColors.pillAmberFg
        );
      default:
        return (
          label: 'Awaiting dispatch',
          bg: AppColors.hwSlate100,
          fg: AppColors.hwSlate
        );
    }
  }

  /// One badge: Pending / Rejected / Cancelled, then the current dispatch
  /// step. No second "Approved" pill.
  ({String label, Color bg, Color fg}) _spareLifecycleBadge(
      int status, int fulfillment, bool isUnusedReturn,
      {bool syncedToSap = false}) {
    switch (status) {
      case 2:
        return (
          label: 'Rejected',
          bg: AppColors.pillRedBg,
          fg: AppColors.pillRedFg
        );
      case 4:
        return (
          label: 'RMA Closed',
          bg: AppColors.hwSlate100,
          fg: AppColors.hwSlate
        );
      case 5:
        return (
          label: 'Cancelled',
          bg: AppColors.hwSlate100,
          fg: AppColors.hwSlate
        );
      case 6:
        return (
          label: 'Holding',
          bg: AppColors.pillAmberBg,
          fg: AppColors.pillAmberFg
        );
      case 0:
        return (
          label: 'Pending',
          bg: AppColors.pillAmberBg,
          fg: AppColors.pillAmberFg
        );
      case 3:
        return (
          label: 'RMA generated',
          bg: AppColors.pillBlueBg,
          fg: AppColors.pillBlueFg
        );
      case 1:
        if (syncedToSap || fulfillment > 0) {
          return _fulfillmentBadge(fulfillment, isUnusedReturn: isUnusedReturn);
        }
        return (
          label: 'Approved',
          bg: AppColors.pillGreenBg,
          fg: AppColors.pillGreenFg
        );
    }
    return (
      label: 'Pending',
      bg: AppColors.pillAmberBg,
      fg: AppColors.pillAmberFg
    );
  }

  String _zone(Map product) =>
      '${product['region'] ?? product['Region'] ?? '--'}';

  String _serviceCode(Map product) =>
      '${product['service_no_prefix'] ?? product['service_id'] ?? '--'}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.hwBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: Column(
            children: [
              _filterBar(),
              const SizedBox(height: 10),
              Expanded(child: _list()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterBar() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(_kRadius),
              border: Border.all(color: _kCardBorder),
            ),
            child: Row(
              children: [
                Icon(Icons.search, size: 18, color: AppColors.hwSlate400),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    style: GoogleFonts.inter(fontSize: 13),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isCollapsed: true,
                      hintText: 'Search item, equipment, code, region',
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
        const SizedBox(width: 8),
        Material(
          color: _hasActiveFilters ? AppColors.pillRedBg : Colors.white,
          borderRadius: BorderRadius.circular(_kRadius),
          child: InkWell(
            onTap: _openFilters,
            borderRadius: BorderRadius.circular(_kRadius),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_kRadius),
                border: Border.all(
                  color: _hasActiveFilters
                      ? AppColors.primary.withOpacity(0.35)
                      : _kCardBorder,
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
    );
  }

  Future<void> _openFilters() async {
    int? status = _statusFilter;
    DateTime? dateFrom = _dateFrom;
    DateTime? dateTo = _dateTo;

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
                      color: selected ? AppColors.primary : _kCardBorder,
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
                      border: Border.all(color: _kCardBorder),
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
                              chip('Approved', status == 1, () {
                                setModal(() => status = 1);
                              }),
                              chip('Rejected', status == 2, () {
                                setModal(() => status = 2);
                              }),
                              chip('All', status == null, () {
                                setModal(() => status = null);
                              }),
                              ..._statusOptions.entries
                                  .where((e) =>
                                      e.key != 0 && e.key != 1 && e.key != 2)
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

  Widget _list() {
    return Obx(() {
      if (spareController.isLoading.value) {
        return Center(child: CommonStyles.shimmerWidget());
      }

      final q = _searchQuery.toLowerCase();
      final list = spareController.filteredList.where((p) {
        if (p is! Map) return false;
        final status = _intOf(p['status'], -1);
        if (_statusFilter != null && status != _statusFilter) return false;
        if (!_inDateRange(p['created_at'] ?? p['createdAt'])) return false;
        if (q.isNotEmpty) {
          final hay = [
            p['equipment'],
            p['spare_item'],
            p['model'],
            p['partNo'],
            p['region'],
            p['Region'],
            p['remark'],
            p['defective_sr_no'],
            p['service_no_prefix'],
            p['engineer_name'],
            p['manager_name'],
            p['enginnerId'],
            p['manager_id'],
          ].map((e) => '${e ?? ''}'.toLowerCase()).join(' ');
          if (!hay.contains(q)) return false;
        }
        return true;
      }).toList();

      if (spareController.errorMessage.isNotEmpty) {
        return Center(
          child: Text(
            'Something went wrong',
            style: GoogleFonts.inter(
                fontSize: 14, color: AppColors.hwSlate),
          ),
        );
      }

      if (list.isEmpty) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inventory_2_outlined,
                  size: 40, color: AppColors.hwSlate400),
              const SizedBox(height: 8),
              Text(
                'No spare requests match filters',
                style: GoogleFonts.inter(
                    fontSize: 14, color: AppColors.hwSlate),
              ),
            ],
          ),
        );
      }

      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => spareController.refreshSpareListing(context),
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final product = list[index];
            if (product is! Map) return const SizedBox.shrink();
            return _spareCard(Map<String, dynamic>.from(product), index);
          },
        ),
      );
    });
  }

  Widget _spareCard(Map<String, dynamic> product, int index) {
    final status = _intOf(product['status']);
    final fulfillment = _intOf(product['fulfillment_status'], 0);
    final isUnusedReturn =
        '${product['usage_type'] ?? ''}'.toLowerCase() == 'unused_return';
    final syncedToSap =
        '${product['sap_doc_entry'] ?? ''}'.trim().isNotEmpty;
    final badge = _spareLifecycleBadge(
      status,
      fulfillment,
      isUnusedReturn,
      syncedToSap: syncedToSap,
    );
    final showFulfillment = (status == 1 || status == 3) && fulfillment > 0;
    final isExpanded = _expandedIndex == index;
    final imagesOpen = _imageOpenIdx.contains(index);
    final qty = product['quantity'];
    final qtyLabel = qty == null || '$qty'.isEmpty ? '--' : '$qty';
    final engineer =
        '${product['engineer_name'] ?? product['enginnerId'] ?? '--'}';
    final manager =
        '${product['manager_name'] ?? product['manager_id'] ?? '--'}';
    final region = _zone(product);
    final warranty = product['warranty_status'] == 1;
    final contract =
        product['warranty_status'] == 0 && product['contract_status'] == 1;

    List<String> imageList = const [];
    if (product['image'] != null && '${product['image']}'.isNotEmpty) {
      try {
        imageList = List<String>.from(json.decode(product['image']));
      } catch (_) {
        imageList = const [];
      }
    }

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          setState(() {
            _expandedIndex = isExpanded ? null : index;
          });
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border(
              left: BorderSide(color: AppColors.primary, width: 4),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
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
                            '${product['equipment'] ?? '--'}',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.hwSlate900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _serviceCode(product),
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.hwSlate,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _pill(badge.label, bg: badge.bg, fg: badge.fg),
                  ],
                ),
                if (warranty || contract) ...[
                  const SizedBox(height: 8),
                  Text(
                    warranty
                        ? 'Under warranty till ${product['expiry_of_warranty'] ?? '--'}'
                        : '${product['type_of_contract'] ?? 'Under contract'}',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  '${product['spare_item'] ?? '--'}',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.hwSlate900,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _metaField(
                        'Part No',
                        '${product['partNo'] ?? '--'}',
                      ),
                    ),
                    Expanded(
                      child: _metaField('Qty', qtyLabel, alignEnd: true),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _metaField(
                        'Model',
                        '${product['model'] ?? '--'}',
                      ),
                    ),
                    Expanded(
                      child: _metaField('Region', region, alignEnd: true),
                    ),
                  ],
                ),
                if (isExpanded) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _kHairline),
                    ),
                    child: Column(
                      children: [
                        _kv('Engineer', engineer),
                        _kv('Manager', manager),
                        _kv('Remark', '${product['remark'] ?? '--'}'),
                        // _kv(
                        //   'Defective S/N',
                        //   '${product['defective_sr_no'] ?? '--'}',
                        // ),
                        _kv(
                          'Requested On',
                          '${product['created_at'] ?? '--'}',
                        ),
                        _kv('Request type', spareRequestTypeLabel(product)),
                        _kv(
                          'Spare Usage',
                          '${product['spare_usage'] ?? '--'}',
                        ),
                        if (showFulfillment) ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 6),
                            child: Divider(height: 1, color: _kHairline),
                          ),
                          if (fulfillment >= 1) ...[
                            _kv('Courier',
                                '${product['courier_name'] ?? '--'}'),
                            _kv('Tracking No',
                                '${product['tracking_no'] ?? '--'}'),
                            _kv('SAP Doc No',
                                '${product['sap_doc_no'] ?? '--'}'),
                            _kv('Dispatched On',
                                '${product['dispatch_date'] ?? '--'}'),
                            _kv('Dispatched By',
                                '${product['dispatched_by'] ?? '--'}'),
                            if ('${product['dispatch_remark'] ?? ''}'.trim().isNotEmpty)
                              _kv('Dispatch Remark',
                                  '${product['dispatch_remark']}'),
                          ],
                          if (fulfillment >= 2 ||
                              spareReceivedOn(product).isNotEmpty)
                            _kv(
                              'Received On',
                              spareReceivedOn(product).isEmpty
                                  ? '--'
                                  : spareReceivedOn(product),
                            ),
                          if (spareReceivedBy(product).isNotEmpty)
                            _kv('Received By', spareReceivedBy(product)),
                          if (fulfillment == 3 &&
                              '${product['usage_type'] ?? ''}'.toLowerCase() ==
                                  'unused_return')
                            _kv('Unused spare', 'Return pending'),
                          // if (fulfillment == 3)
                          //   _kv('Old part', 'Return pending'),
                          // if (fulfillment == 4 &&
                          //     _intOf(product['old_part_return_status']) == 1)
                          //   _kv('Old part',
                          //       'Returned ${product['old_part_returned_at'] ?? ''}'
                          //           .trim()),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _detailsLink(product, index),
                  ),
                  const SizedBox(height: 8),
                  _actionsRow(product, status, imageList),
                  if (imagesOpen && imageList.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _images(imageList),
                  ],
                ] else
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        Icon(Icons.person_outline,
                            size: 14, color: AppColors.hwSlate400),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            engineer,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: AppColors.hwSlate,
                            ),
                          ),
                        ),
                        Text(
                          'Details',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.hwSlate400,
                          ),
                        ),
                        Icon(Icons.keyboard_arrow_down_rounded,
                            size: 18, color: AppColors.hwSlate400),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _metaField(String label, String value, {bool alignEnd = false}) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.hwSlate400,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          textAlign: alignEnd ? TextAlign.end : TextAlign.start,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.hwSlate900,
          ),
        ),
      ],
    );
  }

  Widget _actionsRow(
      Map product, int status, List<String> imageList) {
    final actions = <Widget>[];

    if (status == 0 && (role == 4 || role == 5)) {
      actions.add(_actionButton(
        label: 'Approve',
        bg: AppColors.pillGreenFg,
        fg: Colors.white,
        icon: Icons.check_rounded,
        onTap: () => handleSpareStatus(
          _intOf(product['id'], -1),
          1,
          _intOf(product['service_id']),
          _intOf(product['enginnerId']),
          _intOf(product['equipmentId']),
        ),
      ));
      actions.add(const SizedBox(width: 8));
      actions.add(_actionButton(
        label: 'Reject',
        bg: Colors.white,
        fg: AppColors.pillRedFg,
        border: AppColors.pillRedFg,
        icon: Icons.close_rounded,
        onTap: () => handleSpareStatus(
          _intOf(product['id'], -1),
          2,
          _intOf(product['service_id']),
          _intOf(product['enginnerId']),
          _intOf(product['equipmentId']),
        ),
      ));
    } else if (status == 1 &&
        (role == 4 || role == 5) &&
        '${product['sap_doc_entry'] ?? ''}'.trim().isEmpty &&
        '${product['source'] ?? ''}' != 'engineer_stock' &&
        _intOf(product['service_id']) > 0) {
      actions.add(_actionButton(
        label: 'Sync to SAP',
        bg: AppColors.primary,
        fg: Colors.white,
        icon: Icons.cloud_upload_outlined,
        onTap: () => _syncServiceToSap(_intOf(product['service_id'])),
      ));
    } else if (status == 1 && role == 3) {
      actions.add(_actionButton(
        label: 'Approve RMA',
        bg: AppColors.primary,
        fg: Colors.white,
        icon: Icons.assignment_turned_in_outlined,
        onTap: () => handleSpareStatus(
          _intOf(product['id'], -1),
          3,
          _intOf(product['service_id']),
          _intOf(product['enginnerId']),
          _intOf(product['equipmentId']),
        ),
      ));
      actions.add(const SizedBox(width: 8));
      actions.add(_actionButton(
        label: 'Reject RMA',
        bg: Colors.white,
        fg: AppColors.pillRedFg,
        border: AppColors.pillRedFg,
        icon: Icons.cancel_outlined,
        onTap: () => handleSpareStatus(
          _intOf(product['id'], -1),
          4,
          _intOf(product['service_id']),
          _intOf(product['enginnerId']),
          _intOf(product['equipmentId']),
        ),
      ));
    }

    final imagesBtn = imageList.isNotEmpty
        ? IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: _imageOpenIdx.contains(_expandedIndex)
                ? 'Hide attachments'
                : 'View attachments',
            icon: Icon(
              _imageOpenIdx.contains(_expandedIndex)
                  ? Icons.image
                  : Icons.image_outlined,
              size: 20,
              color: AppColors.pillBlueFg,
            ),
            onPressed: () {
              setState(() {
                final i = _expandedIndex ?? -1;
                if (_imageOpenIdx.contains(i)) {
                  _imageOpenIdx.remove(i);
                } else {
                  _imageOpenIdx.add(i);
                }
              });
            },
          )
        : null;

    return Row(
      children: [
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: actions,
          ),
        ),
        if (imagesBtn != null) imagesBtn,
      ],
    );
  }

  Widget _detailsLink(Map product, int index) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () async {
        try {
          LoadingOverlay.show('Loading details');
          await serviceController1.getWorkflow(context, product['service_id']);
          await serviceController.serviceList(context, product['service_id']);
          final list = serviceController.filteredList;
          LoadingOverlay.hide();
          if (!mounted) return;
          if (list.isNotEmpty) {
            final result = list.first;
            if (result is Map && result.isNotEmpty) {
              await Get.to(() =>
                  ServiceDetailScreen(data: Map<String, dynamic>.from(result)));
              if (!mounted) return;
              await spareController.refreshSpareListing(context);
            }
          } else {
            CommonStyles.showSnackbar(
                status: false, message: 'No service details found');
          }
        } catch (_) {
          LoadingOverlay.hide();
          if (!mounted) return;
          CommonStyles.showSnackbar(
              status: false, message: 'Something went wrong');
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'View Service Details',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.pillBlueFg,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.arrow_forward_rounded,
                size: 14, color: AppColors.pillBlueFg),
          ],
        ),
      ),
    );
  }

  Widget _images(List<String> imageList) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: imageList.map((imgUrl) {
        return GestureDetector(
          onTap: () => _launchURL(imgUrl),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              imgUrl,
              height: 64,
              width: 64,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.hwSlate100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.broken_image_outlined,
                    color: AppColors.hwSlate400),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ───────────── Primitives ─────────────
  Widget _pill(String label, {required Color bg, required Color fg}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required Color bg,
    required Color fg,
    required IconData icon,
    Color? border,
    VoidCallback? onTap,
  }) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: border != null ? Border.all(color: border) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 5),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kv(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.hwSlate,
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
                fontWeight: FontWeight.w500,
                color: AppColors.hwSlate900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
