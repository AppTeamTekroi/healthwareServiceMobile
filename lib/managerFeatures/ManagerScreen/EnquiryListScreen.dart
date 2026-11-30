import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

import '../../core/API/URLConst.dart';
import '../../core/headerfiles.dart';
import '../../ui/color/appColor.dart';
import 'EnquiryReplyScreen.dart';

class EnquiryListScreen extends StatefulWidget {
  const EnquiryListScreen({super.key});

  @override
  State<EnquiryListScreen> createState() => _EnquiryListScreenState();
}

class _EnquiryListScreenState extends State<EnquiryListScreen> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final headers = await ApiHelper.getHeaders();
      final response = await http.get(
        Uri.parse('${URLConst.baseURL}${URLConst.enquiries}'),
        headers: headers,
      );
      final decoded = json.decode(response.body);
      final data = decoded is Map ? decoded['data'] : null;
      final rows = <Map<String, dynamic>>[];
      if (data is List) {
        for (final item in data) {
          if (item is Map) rows.add(Map<String, dynamic>.from(item));
        }
      }
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
        if (response.statusCode == 401) _error = 'Session expired.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load enquiries.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.hwBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.hwSlate900,
        elevation: 0,
        title: Text(
          'Check enquiry',
          style: GoogleFonts.roboto(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: AppColors.hwSlate900,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _body(),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(_error!, style: GoogleFonts.roboto(color: AppColors.hwSlate)),
          ),
        ],
      );
    }
    if (_rows.isEmpty) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              'No enquiries yet.',
              textAlign: TextAlign.center,
              style: GoogleFonts.roboto(color: AppColors.hwSlate, fontSize: 15),
            ),
          ),
        ],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      itemCount: _rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final row = _rows[index];
        final handled = '${row['status']}' == '1';
        final files = row['files'];
        final fileCount = files is List ? files.length : 0;
        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () async {
              final changed = await EnquiryReplyScreen.show(context, row);
              if (changed == true) _load();
            },
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.hwSlate200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${row['customer_name'] ?? 'Customer'}',
                          style: GoogleFonts.roboto(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.hwSlate900,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: handled ? AppColors.pillGreenBg : AppColors.pillAmberBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          handled ? 'Handled' : 'Raised',
                          style: GoogleFonts.roboto(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: handled ? AppColors.pillGreenFg : AppColors.pillAmberFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _summary(row),
                    style: GoogleFonts.roboto(fontSize: 13, color: AppColors.hwSlate900),
                  ),
                  if ('${row['remarks'] ?? ''}'.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${row['remarks']}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.roboto(fontSize: 12.5, color: AppColors.hwSlate),
                    ),
                  ],
                  if (fileCount > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      [
                        if (fileCount > 0) '$fileCount file${fileCount == 1 ? '' : 's'} sent',
                      ].join('  ·  '),
                      style: GoogleFonts.roboto(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.hwBlue,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _summary(Map<String, dynamic> row) {
    final kind = '${row['enquiry_for'] ?? ''}' == 'consumables'
        ? 'Consumables'
        : 'Equipment';
    final equipment = '${row['equipment_name'] ?? ''}'.trim();
    final request = '${row['request_type'] ?? ''}'.trim();
    final parts = <String>[kind];
    if (equipment.isNotEmpty) parts.add(equipment);
    if (request.isNotEmpty) parts.add(request);
    return parts.join(' · ');
  }
}
