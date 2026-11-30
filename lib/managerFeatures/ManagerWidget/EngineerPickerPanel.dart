import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';

/// Local / Outstation + searchable engineer dropdown (name, phone, region).
class EngineerPickerPanel extends StatefulWidget {
  final List<dynamic> engineers;
  final bool loading;
  final String? equipmentRegion;
  final String? locationStatus;
  final ValueChanged<String> onLocationChanged;
  final Set<int> selectedIds;
  final bool multiSelect;
  final void Function(int id) onSelect;
  final bool Function(int id)? isDisabled;
  final Widget? Function(int id)? trailing;

  const EngineerPickerPanel({
    super.key,
    required this.engineers,
    required this.loading,
    required this.locationStatus,
    required this.onLocationChanged,
    required this.selectedIds,
    required this.onSelect,
    this.equipmentRegion,
    this.multiSelect = false,
    this.isDisabled,
    this.trailing,
  });

  @override
  State<EngineerPickerPanel> createState() => _EngineerPickerPanelState();
}

class _EngineerPickerPanelState extends State<EngineerPickerPanel> {
  int? _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? ''}');
  }

  String _regionOf(Map e) {
    final s = '${e['region'] ?? e['Region'] ?? e['zone'] ?? ''}'.trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return '';
    return s;
  }

  String _labelOf(Map e) {
    final name = '${e['name'] ?? '—'}'.trim();
    final phone = '${e['mobile'] ?? e['phone'] ?? ''}'.trim();
    final region = _regionOf(e);
    final tag = staffAssignTag(e);
    return [
      name,
      if (tag.isNotEmpty) tag,
      if (phone.isNotEmpty) phone,
      if (region.isNotEmpty) region,
    ].join(' · ');
  }

  Map<String, dynamic>? _byId(int id) {
    for (final raw in widget.engineers) {
      if (raw is! Map) continue;
      final m = Map<String, dynamic>.from(raw);
      if (_asInt(m['id']) == id) return m;
    }
    return null;
  }

  List<Map<String, dynamic>> _all() {
    final out = <Map<String, dynamic>>[];
    final seen = <int>{};
    for (final raw in widget.engineers) {
      if (raw is! Map) continue;
      final e = Map<String, dynamic>.from(raw);
      final id = _asInt(e['id']);
      if (id == null || !seen.add(id)) continue;
      out.add(e);
    }
    final eq = (widget.equipmentRegion ?? '').trim().toLowerCase();
    out.sort((a, b) {
      if (eq.isNotEmpty) {
        final ar = _regionOf(a).toLowerCase() == eq ? 0 : 1;
        final br = _regionOf(b).toLowerCase() == eq ? 0 : 1;
        if (ar != br) return ar - br;
      }
      return '${a['name'] ?? ''}'
          .toLowerCase()
          .compareTo('${b['name'] ?? ''}'.toLowerCase());
    });
    return out;
  }

  Future<void> _openSearch() async {
    if (widget.loading) return;
    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => _EngineerSearchSheet(
        engineers: _all(),
        isDisabled: widget.isDisabled,
        selectedIds: widget.selectedIds,
        trailing: widget.trailing,
      ),
    );
    if (picked != null) widget.onSelect(picked);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selectedIds
        .map(_byId)
        .whereType<Map<String, dynamic>>()
        .toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Location',
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.hwSlate900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Local = 24h attend · Outstation = 48h',
          style: GoogleFonts.inter(fontSize: 11, color: AppColors.hwSlate),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _locChip('local', 'Local', '24h')),
            const SizedBox(width: 8),
            Expanded(child: _locChip('outstation', 'Outstation', '48h')),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          widget.multiSelect ? 'Engineers' : 'Engineer',
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.hwSlate900,
          ),
        ),
        const SizedBox(height: 8),
        if (widget.multiSelect && selected.isNotEmpty) ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: selected.map((e) {
              final id = _asInt(e['id']) ?? 0;
              return InputChip(
                label: Text(
                  _labelOf(e),
                  style: GoogleFonts.inter(fontSize: 11),
                ),
                onDeleted: (widget.isDisabled?.call(id) ?? false)
                    ? null
                    : () => widget.onSelect(id),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
        ],
        InkWell(
          onTap: widget.loading ? null : _openSearch,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: double.infinity,
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.hwSlate200),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.loading
                        ? 'Loading engineers…'
                        : !widget.multiSelect && selected.isNotEmpty
                            ? _labelOf(selected.first)
                            : widget.multiSelect
                                ? 'Search and select engineer'
                                : 'Search engineer (name, phone, region)',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: selected.isNotEmpty && !widget.multiSelect
                          ? AppColors.hwSlate900
                          : AppColors.hwSlate400,
                      fontWeight: selected.isNotEmpty && !widget.multiSelect
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
                ),
                Icon(Icons.keyboard_arrow_down,
                    color: AppColors.hwSlate400),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _locChip(String value, String label, String sla) {
    final selected = widget.locationStatus == value;
    return InkWell(
      onTap: () => widget.onLocationChanged(value),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.pillRedBg : AppColors.hwSlate100,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.hwSlate200,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.primary : AppColors.hwSlate900,
              ),
            ),
            Text(
              sla,
              style:
                  GoogleFonts.inter(fontSize: 11, color: AppColors.hwSlate),
            ),
          ],
        ),
      ),
    );
  }
}

class _EngineerSearchSheet extends StatefulWidget {
  final List<Map<String, dynamic>> engineers;
  final Set<int> selectedIds;
  final bool Function(int id)? isDisabled;
  final Widget? Function(int id)? trailing;

  const _EngineerSearchSheet({
    required this.engineers,
    required this.selectedIds,
    this.isDisabled,
    this.trailing,
  });

  @override
  State<_EngineerSearchSheet> createState() => _EngineerSearchSheetState();
}

class _EngineerSearchSheetState extends State<_EngineerSearchSheet> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  int? _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? ''}');
  }

  String _regionOf(Map e) {
    final s = '${e['region'] ?? e['Region'] ?? e['zone'] ?? ''}'.trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return '';
    return s;
  }

  List<Map<String, dynamic>> get _filtered {
    final q = _query.toLowerCase();
    if (q.isEmpty) return widget.engineers;
    return widget.engineers.where((e) {
      final name = '${e['name'] ?? ''}'.toLowerCase();
      final phone = '${e['mobile'] ?? e['phone'] ?? ''}'.toLowerCase();
      final region = _regionOf(e).toLowerCase();
      final tag = staffAssignTag(e).toLowerCase();
      return name.contains(q) ||
          phone.contains(q) ||
          region.contains(q) ||
          tag.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.hwSlate200,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _search,
                autofocus: true,
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: InputDecoration(
                  hintText: 'Search name, phone, region',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        ),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'No engineers match',
                        style: GoogleFonts.inter(
                            fontSize: 13, color: AppColors.hwSlate),
                      ),
                    )
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final e = filtered[i];
                        final id = _asInt(e['id']) ?? -1;
                        final disabled =
                            widget.isDisabled?.call(id) ?? false;
                        final selected = widget.selectedIds.contains(id);
                        final region = _regionOf(e);
                        final phone =
                            '${e['mobile'] ?? e['phone'] ?? ''}'.trim();
                        return ListTile(
                          enabled: !disabled,
                          selected: selected,
                          title: Text(
                            '${e['name'] ?? '—'}',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            [
                              if (staffAssignTag(e).isNotEmpty) staffAssignTag(e),
                              if (phone.isNotEmpty) phone,
                              if (region.isNotEmpty) region,
                            ].join(' · '),
                            style: GoogleFonts.inter(
                                fontSize: 12, color: AppColors.hwSlate),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (widget.trailing != null)
                                widget.trailing!(id) ?? const SizedBox.shrink(),
                              if (selected)
                                Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: Icon(Icons.check,
                                      color: AppColors.primary),
                                ),
                            ],
                          ),
                          onTap: disabled
                              ? null
                              : () => Navigator.pop(context, id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

String staffAssignTag(Map e) {
  final raw = e['role'];
  final role = raw is int ? raw : int.tryParse('${raw ?? ''}');
  switch (role) {
    case 3:
      return 'RSM';
    case 4:
      return 'NSM';
    case 5:
      return 'Coordinator';
    default:
      return '';
  }
}
