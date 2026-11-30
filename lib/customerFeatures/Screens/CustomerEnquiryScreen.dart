import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../../core/API/URLConst.dart';
import '../../core/headerfiles.dart';
import '../../ui/color/appColor.dart';

class CustomerEnquiryScreen extends StatefulWidget {
  const CustomerEnquiryScreen({super.key});

  @override
  State<CustomerEnquiryScreen> createState() => _CustomerEnquiryScreenState();
}

class _CustomerEnquiryScreenState extends State<CustomerEnquiryScreen> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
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
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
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
          'My enquiries',
          style: GoogleFonts.roboto(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: AppColors.hwSlate900,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _rows.isEmpty
                  ? ListView(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            'No enquiries yet.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.roboto(color: AppColors.hwSlate),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                      itemCount: _rows.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _tile(_rows[index]),
                    ),
            ),
    );
  }

  Widget _tile(Map<String, dynamic> row) {
    final files = <Map<String, dynamic>>[];
    final raw = row['files'];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) files.add(Map<String, dynamic>.from(item));
      }
    }
    final remarks = '${row['manager_remarks'] ?? ''}'.trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hwSlate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${row['enquiry_for'] ?? ''}' == 'consumables' ? 'Consumables' : 'Equipment',
            style: GoogleFonts.roboto(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.hwBlue,
            ),
          ),
          if ('${row['equipment_name'] ?? ''}'.trim().isNotEmpty)
            Text(
              '${row['equipment_name']}',
              style: GoogleFonts.roboto(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.hwSlate900,
              ),
            ),
          if ('${row['request_type'] ?? ''}'.trim().isNotEmpty)
            Text('${row['request_type']}', style: GoogleFonts.roboto(fontSize: 13)),
          const SizedBox(height: 6),
          Text('${row['remarks'] ?? ''}', style: GoogleFonts.roboto(fontSize: 13, color: AppColors.hwSlate)),
          if (remarks.isNotEmpty || files.isNotEmpty) ...[
            const Divider(height: 18),
            Text(
              'From your manager',
              style: GoogleFonts.roboto(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.hwSlate900,
              ),
            ),
            if (remarks.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(remarks, style: GoogleFonts.roboto(fontSize: 13.5, color: AppColors.hwSlate900)),
            ],
            ...files.map((file) {
              final url = '${file['file_url'] ?? ''}';
              return ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.insert_drive_file_outlined, color: AppColors.hwBlue),
                title: Text('${file['label'] ?? 'File'}', style: GoogleFonts.roboto(fontSize: 13.5)),
                subtitle: Text(
                  '${file['file_name'] ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: url.isEmpty ? null : () => _openUrl(url),
              );
            }),
          ],
        ],
      ),
    );
  }
}
