import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/enginnerFeatures/Engcontroller/enginnerSpare_controlller.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/engineer_status.dart';
import '../../core/logindetail.dart';
import '../../customerFeatures/controller/service_controller.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../Engcontroller/enginnerService_controller.dart';
import '../EngineerWidget/EngineerView.dart';
import '../EngineerWidget/spareDispositionSheet.dart';

const _kCardBorder = Color(0xFFE2E8F0);
const _kHairline = Color(0xFFF1F5F9);
const _kRadius = 10.0;

class SparesScreen extends StatefulWidget {
  const SparesScreen({super.key});

  @override
  State<SparesScreen> createState() => _SparesScreenState();
}

class _SparesScreenState extends State<SparesScreen> {
  final EnginnerSpareController spareController =
      Get.put(EnginnerSpareController());
  final ServiceController serviceLookup = Get.put(ServiceController());
  final EnginnerserviceController serviceController =
      Get.put(EnginnerserviceController());

  int? _userId;
  int? _expandedIndex;
  final Set<int> _imageOpenIdx = {};

  /// Default: all statuses, all dates (so assigned spares always show)
  int? _statusFilter;
  DateTime? _dateFrom;
  DateTime? _dateTo;

  String _searchQuery = '';
  final _searchController = TextEditingController();

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const Map<int, String> _statusOptions = {
    0: 'Pending',
    1: 'Approved',
    2: 'Rejected',
    3: 'RMA Generated',
    4: 'RMA Closed',
    5: 'Cancelled',
    6: 'Holding',
  };

  DateTime get _monthStart =>
      DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime get _monthEnd =>
      DateTime(DateTime.now().year, DateTime.now().month + 1, 0);

  bool _sameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return a == b;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Highlight tune when anything differs from default (all).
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
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final user = await LoginHelper.getUser();
      if (mounted) setState(() => _userId = user['id'] as int?);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _inDateRange(dynamic raw) {
    if (_dateFrom == null && _dateTo == null) return true;
    final dt = _parseFlexibleDate(raw);
    // Missing/unparseable → keep visible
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

  List<dynamic> _visibleSpares(List<dynamic> source) {
    final q = _searchQuery.toLowerCase();
    return source.where((raw) {
      if (raw is! Map) return false;
      final p = Map<String, dynamic>.from(raw);
      final status = jsonInt(p['status'], -1);
      if (_statusFilter != null && status != _statusFilter) return false;
      if (!_inDateRange(p['created_at'] ?? p['createdAt'])) return false;
      if (q.isEmpty) return true;
      final hay = ('${p['equipment'] ?? ''} '
              '${p['spare_item'] ?? ''} '
              '${p['partNo'] ?? ''} '
              '${p['model'] ?? ''} '
              '${p['service_no_prefix'] ?? ''} '
              '${p['region'] ?? p['Region'] ?? ''} '
              '${p['engineer_name'] ?? ''} '
              '${p['manager_name'] ?? ''} '
              '${p['remark'] ?? ''} '
              '${p['defective_sr_no'] ?? ''}')
          .toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  Future<void> _openLinkedService(Map<String, dynamic> product) async {
    final rawId = product['service_id'];
    final serviceId = rawId is int ? rawId : int.tryParse('${rawId ?? ''}');
    if (serviceId == null) {
      CommonStyles.showSnackbar(
          status: false, message: 'No linked service found');
      return;
    }

    try {
      LoadingOverlay.show('Loading service');
      Map<String, dynamic>? service;

      final cached = serviceController.opplist.cast<dynamic>().firstWhere(
            (e) =>
                e is Map &&
                (e['serviceRequestId'] == serviceId || e['id'] == serviceId),
            orElse: () => null,
          );
      if (cached is Map) {
        service = Map<String, dynamic>.from(cached);
      } else {
        service = await serviceLookup.fetchServiceById(context, serviceId);
      }
      LoadingOverlay.hide();
      if (!mounted) return;

      if (service == null || service.isEmpty) {
        CommonStyles.showSnackbar(
            status: false, message: 'No service details found');
        return;
      }

      final serviceMap = Map<String, dynamic>.from(service as Map);
      final engineerStatus = myEngineerStatusOf(serviceMap, _userId);

      final result = await Navigator.push<Map<String, dynamic>?>(
        context,
        MaterialPageRoute(
          builder: (_) => EngineerViewRequest(
            data: serviceMap,
            engineerStatus: engineerStatus,
            custid: _userId ?? 0,
          ),
        ),
      );
      if (!mounted) return;
      if (result != null && result['refresh'] == true) {
        await serviceController.engineerServiceList(context);
      }
    } catch (_) {
      LoadingOverlay.hide();
      if (mounted) {
        CommonStyles.showSnackbar(
            status: false, message: 'Something went wrong');
      }
    }
  }

  Future<void> _launchURL(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _cancelSpare(Map<String, dynamic> product) async {
    final rawId = product['id'];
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
            child: Text('Yes, cancel',
                style: TextStyle(color: AppColors.primary)),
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
        await spareController.RequestedSpares(context, null);
      }
    } catch (_) {
      LoadingOverlay.hide();
      if (mounted) {
        CommonStyles.showSnackbar(
            status: false, message: 'Something went wrong');
      }
    }
  }

  int _intOf(dynamic v, [int fallback = 0]) => jsonInt(v, fallback);

  bool _ownedByMe(Map<String, dynamic> product) {
    if (_userId == null) return false;
    return _intOf(product['enginnerId'], -1) == _userId;
  }

  Future<void> _markReached(Map<String, dynamic> product) async {
    final spareId = _intOf(product['id'], -1);
    if (spareId < 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm spare received?'),
        content: const Text(
          'Confirm that this spare part has physically reached you.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Not yet'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Yes, received',
                style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await Future<void>.delayed(const Duration(milliseconds: 80));
    if (!mounted) return;

    try {
      LoadingOverlay.show('Updating spare status');
      final response = await spareController.MarkSpareReceived(context, {
        'id': spareId,
      });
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

  String _usageTypeLabel(String usageType) {
    switch (usageType) {
      case 'unused_return':
        return 'Return (Unused)';
      case 'from_stock':
        return 'From holding stock';
      case 'mixed':
        return 'Partial use';
      default:
        return 'Used';
    }
  }

  Future<void> _markUsed(Map<String, dynamic> product) async {
    final spareId = _intOf(product['id'], -1);
    if (spareId < 0) return;

    final qty = _intOf(product['quantity'], 1);
    final split = await showSpareDispositionDialog(
      context: context,
      receivedQty: qty < 1 ? 1 : qty,
      partLabel:
          '${product['spare_item'] ?? product['item_code'] ?? 'Spare'}',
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

  ({String label, Color bg, Color fg}) _fulfillmentBadge(int f) {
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
          label: 'Closed',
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

  // Single lifecycle badge instead of separate approval/fulfillment pills —
  // the header shows one state; the detailed Raised→Used→Return progress
  // is already covered by _spareTimeline further down in the card.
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
      case 6:
        return (label: 'Holding', bg: AppColors.pillAmberBg, fg: AppColors.pillAmberFg);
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
      case 5:
        return (
          label: 'On engineer',
          bg: AppColors.pillAmberBg,
          fg: AppColors.pillAmberFg
        );
      default:
        return (label: 'Awaiting dispatch', bg: AppColors.hwSlate100, fg: AppColors.hwSlate);
    }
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
            crossAxisAlignment: CrossAxisAlignment.start,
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
                    onChanged: (v) =>
                        setState(() => _searchQuery = v.trim()),
                    style: GoogleFonts.inter(fontSize: 13),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isCollapsed: true,
                  hintText: 'Search item, equipment, code, region',
                      hintStyle: GoogleFonts.inter(
                          fontSize: 13, color: AppColors.hwSlate400),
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
        _iconFilterBtn(
          active: _hasActiveFilters,
          onTap: _openFilters,
        ),
      ],
    );
  }

  Widget _iconFilterBtn({required bool active, required VoidCallback onTap}) {
    return Material(
      color: active ? AppColors.pillRedBg : Colors.white,
      borderRadius: BorderRadius.circular(_kRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_kRadius),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_kRadius),
            border: Border.all(
              color: active ? AppColors.primary.withOpacity(0.35) : _kCardBorder,
            ),
          ),
          child: Icon(
            Icons.tune_rounded,
            size: 20,
            color: active ? AppColors.primary : AppColors.hwSlate,
          ),
        ),
      ),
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

      final list = _visibleSpares(spareController.filteredList);
      if (list.isEmpty) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inventory_2_outlined,
                  size: 40, color: AppColors.hwSlate400),
              const SizedBox(height: 8),
              Text(
                spareController.errorMessage.value.isNotEmpty
                    ? spareController.errorMessage.value
                    : 'No spare requests match filters',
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
    final status = jsonInt(product['status']);
    final fulfillment = _intOf(product['fulfillment_status'], 0);
    // Dispatch lifecycle only matters once the spare is approved/RMA.
    final showFulfillment = (status == 1 || status == 3) &&
        (fulfillment > 0 || _ownedByMe(product));
    final fBadge = _fulfillmentBadge(fulfillment);
    final usageType = '${product['usage_type'] ?? ''}'.toLowerCase();
    final isHolding = usageType == 'holding' ||
        '${product['row_kind'] ?? ''}' == 'holding' ||
        product['is_holding'] == true;
    final isUnusedReturn = usageType == 'unused_return';
    final badge = isHolding
        ? (
            label: 'Holding',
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
    final isExpanded = _expandedIndex == index;
    final imagesOpen = _imageOpenIdx.contains(index);
    final qty = product['quantity'];
    final usedQ = _intOf(product['used_qty']);
    final holdQ = _intOf(product['held_qty']);
    final retQ = _intOf(product['returned_qty']);
    final qtyLabel = qty == null || '$qty'.isEmpty
        ? '--'
        : (usedQ + holdQ + retQ > 0
            ? '$qty  (U$usedQ H$holdQ R$retQ)'
            : '$qty');
    final engineer =
        '${product['engineer_name'] ?? product['enginnerId'] ?? '--'}';
    final manager =
        '${product['manager_name'] ?? product['manager_id'] ?? '--'}';
    final region = _zone(product);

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
            border: Border.all(color: AppColors.hwSlate100),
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
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.hwSlate900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _serviceCode(product),
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppColors.hwSlate,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _pill(badge.label, bg: badge.bg, fg: badge.fg),
                    const SizedBox(width: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _openLinkedService(product),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(Icons.visibility_outlined,
                            size: 18, color: AppColors.pillBlueFg),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${product['spare_item'] ?? '--'}',
                  style: GoogleFonts.inter(
                    fontSize: 13,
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
                        'Qty available',
                        '${product['sap_stock'] ?? '--'}',
                      ),
                    ),
                    Expanded(
                      child: _metaField(
                        'Price',
                        formatSpareMoney(product['sap_price']),
                        alignEnd: true,
                      ),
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
                // _spareTimeline(product, status, fulfillment),
                if (isExpanded) ...[
                  const SizedBox(height: 6),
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
                        if (product['warranty_status'] == 1)
                          _kv(
                            'Warranty',
                            'Valid till ${product['expiry_of_warranty'] ?? '--'}',
                          ),
                        if (product['warranty_status'] == 0 &&
                            product['contract_status'] == 1)
                          _kv(
                            'Contract',
                            '${product['type_of_contract'] ?? '--'}',
                          ),
                        if (showFulfillment) ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 6),
                            child: Divider(height: 1, color: _kHairline),
                          ),
                          _kv('Dispatch', fBadge.label),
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
                          if ('${product['usage_type'] ?? ''}'.trim().isNotEmpty)
                            _kv(
                              'Usage',
                              _usageTypeLabel(
                                  '${product['usage_type']}'.toLowerCase()),
                            ),
                          if (fulfillment == 3 &&
                              '${product['usage_type'] ?? ''}'.toLowerCase() ==
                                  'unused_return')
                            _kv('Unused spare', 'Return pending'),
                          // if (fulfillment == 3)
                          //   _kv(
                          //     '${product['usage_type'] ?? ''}'.toLowerCase() ==
                          //             'unused_return'
                          //         ? 'Unused spare'
                          //         : 'Old part',
                          //     'Return pending',
                          //   ),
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
                  Row(
                    children: [
                      if (imageList.isNotEmpty)
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              if (_imageOpenIdx.contains(index)) {
                                _imageOpenIdx.remove(index);
                              } else {
                                _imageOpenIdx.add(index);
                              }
                            });
                          },
                          icon: Icon(
                            imagesOpen
                                ? Icons.visibility_off_outlined
                                : Icons.attach_file_outlined,
                            size: 16,
                          ),
                          label: Text(imagesOpen
                              ? 'Hide attachments'
                              : 'Attachments (${imageList.length})'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.pillAmberFg,
                            padding: EdgeInsets.zero,
                          ),
                        ),
                      const Spacer(),
                      InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => _openLinkedService(product),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View service',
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
                      ),
                    ],
                  ),
                  if (imagesOpen && imageList.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _images(imageList),
                  ],
                  if (status == 0) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 42,
                      child: OutlinedButton.icon(
                        onPressed: () => _cancelSpare(product),
                        icon: const Icon(Icons.cancel_outlined, size: 16),
                        label: const Text('Cancel spare request'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.pillRedFg,
                          side: BorderSide(
                              color: AppColors.pillRedFg.withOpacity(0.35)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (fulfillment == 1 && _ownedByMe(product)) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 42,
                      child: ElevatedButton.icon(
                        onPressed: () => _markReached(product),
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('Spare reached'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (fulfillment == 2 && _ownedByMe(product)) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 42,
                      child: ElevatedButton(
                        onPressed: () => _markUsed(product),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Record used / hold / return'),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Raised → Approve → Dispatch → Reached → Used → Return
  Widget _spareTimeline(
    Map<String, dynamic> product,
    int status,
    int fulfillment,
  ) {
    final rejected = status == 2;
    final cancelled = status == 5;
    final approved = status == 1 || status == 3 || status == 4;
    final used = fulfillment >= 3 ||
        (fulfillment == 4) ||
        '${product['usage_type'] ?? ''}'.trim().isNotEmpty;
    final returned = fulfillment >= 4 ||
        (fulfillment >= 3 && _intOf(product['old_part_return_status']) == 1);

    String shortDate(dynamic raw) {
      final s = '${raw ?? ''}'.trim();
      if (s.isEmpty || s == '--' || s == 'null') return '';
      // Prefer YYYY-MM-DD HH:mm → show DD MMM or first 10 chars.
      final dt = DateTime.tryParse(s);
      if (dt != null) {
        const months = [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
        ];
        return '${dt.day} ${months[dt.month - 1]}';
      }
      return s.length >= 10 ? s.substring(0, 10) : s;
    }

    final steps = <({
      String label,
      bool done,
      bool active,
      bool failed,
      String date,
    })>[
      (
        label: 'Raised',
        done: true,
        active: status == 0,
        failed: false,
        date: shortDate(product['created_at']),
      ),
      (
        label: 'Approve',
        done: approved,
        active: status == 0 && !cancelled,
        failed: rejected,
        date: approved || rejected
            ? shortDate(product['updated_at'] ?? product['approved_at'])
            : '',
      ),
      (
        label: 'Dispatch',
        done: fulfillment >= 1,
        active: approved && fulfillment == 0 && !cancelled,
        failed: false,
        date: shortDate(product['dispatch_date']),
      ),
      (
        label: 'Reached',
        done: fulfillment >= 2,
        active: fulfillment == 1,
        failed: false,
        date: shortDate(
            product['received_on'] ?? product['received_at']),
      ),
      (
        label: 'Used',
        done: used,
        active: fulfillment == 2,
        failed: false,
        date: shortDate(product['used_at']),
      ),
      (
        label: 'Return',
        done: returned,
        active: fulfillment == 3,
        failed: false,
        date: shortDate(product['old_part_returned_at']),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'TIMELINE',
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.hwSlate400,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = 0; i < steps.length; i++) ...[
              if (i > 0)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Container(
                      height: 2,
                      color: steps[i - 1].done && !steps[i - 1].failed
                          ? AppColors.primary
                          : steps[i - 1].failed
                              ? AppColors.pillRedFg
                              : const Color(0xFFE2E8F0),
                    ),
                  ),
                ),
              SizedBox(
                width: 52,
                child: Column(
                  children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: steps[i].failed
                            ? AppColors.pillRedFg
                            : steps[i].done
                                ? AppColors.primary
                                : steps[i].active
                                    ? Colors.white
                                    : const Color(0xFFF1F5F9),
                        border: Border.all(
                          color: steps[i].failed
                              ? AppColors.pillRedFg
                              : steps[i].done || steps[i].active
                                  ? AppColors.primary
                                  : const Color(0xFFCBD5E1),
                          width: 2,
                        ),
                      ),
                      child: steps[i].done || steps[i].failed
                          ? Icon(
                              steps[i].failed ? Icons.close : Icons.check,
                              size: 10,
                              color: Colors.white,
                            )
                          : steps[i].active
                              ? Center(
                                  child: Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                )
                              : null,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      steps[i].failed && i == 1 ? 'Rejected' : steps[i].label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: steps[i].done ||
                                steps[i].active ||
                                steps[i].failed
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: steps[i].failed
                            ? AppColors.pillRedFg
                            : steps[i].done || steps[i].active
                                ? AppColors.hwSlate900
                                : AppColors.hwSlate400,
                      ),
                    ),
                    if (steps[i].date.isNotEmpty)
                      Text(
                        steps[i].date,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 8,
                          color: AppColors.hwSlate400,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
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

  Widget _pill(String label, {required Color bg, required Color fg}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: fg,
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
            fontSize: 9,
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
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.hwSlate900,
          ),
        ),
      ],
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
                fontSize: 11,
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
                fontSize: 12,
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
