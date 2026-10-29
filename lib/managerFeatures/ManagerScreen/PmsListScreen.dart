import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';
import '../ManagerController/managerService_controller.dart';
import '../ManagerWidget/PmConvertSheet.dart';

const _kBg = Color(0xFFF6F7F9);
const _kOnSurface = Color(0xFF111827);
const _kSubtle = Color(0xFF6B7280);
const _kCardBorder = Color(0xFFE5E7EB);
const _kIndigo = Color(0xFF6366F1);
const _kGreen = Color(0xFF10B981);

class PmsListScreen extends StatefulWidget {
  const PmsListScreen({super.key});

  @override
  State<PmsListScreen> createState() => _PmsListScreenState();
}

class _PmsListScreenState extends State<PmsListScreen> {
  final ManagerServiceController controller =
      Get.put(ManagerServiceController());

  int _withinDays = 30;
  String _query = '';
  // null = all, else filter by status string
  String? _statusFilter;
  final TextEditingController _searchController = TextEditingController();

  static const List<int> _windowOptions = [7, 15, 30, 60, 90];
  static const List<String> _statusOptions = [
    'upcoming',
    'today',
    'overdue',
    'completed',
  ];

  /// Status purely from `next_service_date` vs today, unless backend already
  /// marks it completed.
  static String pmStatusOf(Map<String, dynamic> pm) {
    final raw = '${pm['status'] ?? ''}'.toLowerCase();
    if (raw == 'completed') return 'completed';
    final next = DateTime.tryParse('${pm['next_service_date'] ?? ''}');
    if (next == null) return 'upcoming';
    final today = DateTime.now();
    final delta = DateTime(next.year, next.month, next.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    if (delta < 0) return 'overdue';
    if (delta == 0) return 'today';
    return 'upcoming';
  }

  static String scheduleLabel(String dateStr) {
    final d = DateTime.tryParse(dateStr);
    if (d == null) return dateStr.isEmpty ? '—' : dateStr;
    final today = DateTime.now();
    final delta = DateTime(d.year, d.month, d.day)
        .difference(DateTime(today.year, today.month, today.day))
        .inDays;
    if (delta == 0) return 'Today';
    if (delta == 1) return 'Tomorrow';
    if (delta == -1) return 'Yesterday';
    if (delta > 0) return 'In $delta days';
    return '${-delta} days overdue';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        controller.fetchUpcomingPms(context, withinDays: _withinDays);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() =>
      controller.fetchUpcomingPms(context, withinDays: _withinDays);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _kOnSurface,
        elevation: 0.5,
        title: Text(
          'All PMs',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _kOnSurface,
          ),
        ),
        centerTitle: false,
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refresh,
        child: Column(
          children: [
            // Search + window dropdown
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _kCardBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search, size: 18, color: _kSubtle),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (v) =>
                                  setState(() => _query = v.trim()),
                              style: GoogleFonts.inter(
                                  fontSize: 13, color: _kOnSurface),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                isCollapsed: true,
                                hintText: 'Search PMs',
                                hintStyle: GoogleFonts.inter(
                                    fontSize: 13, color: _kSubtle),
                              ),
                            ),
                          ),
                          if (_query.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              child:
                                  Icon(Icons.close, size: 16, color: _kSubtle),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _kCardBorder),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _withinDays,
                        items: _windowOptions
                            .map((d) => DropdownMenuItem<int>(
                                  value: d,
                                  child: Text('$d d',
                                      style: GoogleFonts.inter(
                                          fontSize: 13,
                                          color: _kOnSurface,
                                          fontWeight: FontWeight.w600)),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          setState(() => _withinDays = v);
                          controller.fetchUpcomingPms(context,
                              withinDays: v);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Status filter chips
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SizedBox(
                height: 30,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _filterChip('All', _statusFilter == null,
                        () => setState(() => _statusFilter = null)),
                    const SizedBox(width: 6),
                    ..._statusOptions.map((s) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: _filterChip(
                            _label(s),
                            _statusFilter == s,
                            () => setState(() => _statusFilter = s),
                          ),
                        )),
                  ],
                ),
              ),
            ),
            // List
            Expanded(
              child: Obx(() {
                final loading = controller.isLoadingPms.value;
                final list = controller.pmsUpcomingList;
                final q = _query.toLowerCase();
                final visible = list.where((p) {
                  if (p is! Map) return false;
                  final m = Map<String, dynamic>.from(p);
                  final s = pmStatusOf(m);
                  if (_statusFilter != null && s != _statusFilter) {
                    return false;
                  }
                  if (q.isEmpty) return true;
                  final hay = ('${p['equipment_name'] ?? ''} '
                          '${p['hospital'] ?? ''} '
                          '${p['department'] ?? ''} '
                          '${p['frequency_type'] ?? ''}')
                      .toLowerCase();
                  return hay.contains(q);
                }).toList()
                  ..sort((a, b) {
                    int rank(Map x) {
                      switch (pmStatusOf(Map<String, dynamic>.from(x))) {
                        case 'overdue':
                          return 0;
                        case 'today':
                          return 1;
                        case 'upcoming':
                          return 2;
                        case 'completed':
                          return 3;
                        default:
                          return 4;
                      }
                    }

                    final ra = rank(a as Map);
                    final rb = rank(b as Map);
                    if (ra != rb) return ra - rb;
                    // Within same group, soonest date first.
                    final da = DateTime.tryParse(
                            '${(a)['next_service_date'] ?? ''}') ??
                        DateTime(9999);
                    final db = DateTime.tryParse(
                            '${(b)['next_service_date'] ?? ''}') ??
                        DateTime(9999);
                    return da.compareTo(db);
                  });

                if (loading && visible.isEmpty) {
                  return const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                }
                if (visible.isEmpty) {
                  return Center(
                    child: Text(
                      'No PMs match.',
                      style: GoogleFonts.inter(
                          fontSize: 13, color: _kSubtle),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: visible.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) =>
                      _pmCard(Map<String, dynamic>.from(visible[i] as Map)),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  String _label(String raw) {
    if (raw.isEmpty) return raw;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: selected ? AppColors.primary : _kCardBorder),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : _kOnSurface,
          ),
        ),
      ),
    );
  }

  Widget _pmCard(Map<String, dynamic> pm) {
    final equipment =
        '${pm['equipment_name'] ?? pm['equipment'] ?? '—'}';
    final dept = '${pm['customer_id'] ?? pm['customer_id'] ?? '—'}';
    final dateRaw = '${pm['next_service_date'] ?? pm['due_date'] ?? ''}';
    final date = scheduleLabel(dateRaw);
    final freq = '${pm['frequency_type'] ?? '—'}'.toUpperCase();
    final status = pmStatusOf(pm);

    final isOverdue = status == 'overdue';
    final isToday = status == 'today';
    final isCompleted = status == 'completed';
    final iconColor = isOverdue
        ? AppColors.primary
        : isCompleted
            ? _kGreen
            : isToday
                ? const Color(0xFFF59E0B)
                : _kIndigo;
    final icon = isCompleted
        ? Icons.verified_outlined
        : isOverdue
            ? Icons.error_outline
            : isToday
                ? Icons.event
                : Icons.build;
    final badge = isOverdue
        ? 'OVERDUE'
        : isCompleted
            ? 'COMPLETED'
            : isToday
                ? 'TODAY'
                : 'UPCOMING';
    final badgeColor = isOverdue
        ? AppColors.primary
        : isCompleted
            ? _kGreen
            : isToday
                ? const Color(0xFFF59E0B)
                : _kIndigo;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openPmAsService(pm),
      child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      equipment,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _kOnSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dept,
                      style: GoogleFonts.inter(
                          fontSize: 12, color: _kSubtle),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.schedule, size: 14, color: _kSubtle),
              const SizedBox(width: 4),
              Text(date,
                  style: GoogleFonts.inter(fontSize: 12, color: _kSubtle)),
              const SizedBox(width: 12),
              Icon(Icons.repeat, size: 14, color: _kSubtle),
              const SizedBox(width: 4),
              Text(freq,
                  style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: _kSubtle)),
            ],
          ),
        ],
      ),
      ),
    );
  }

  void _openPmAsService(Map<String, dynamic> pm) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: PmConvertSheet(pm: pm),
      ),
    );
  }
}
