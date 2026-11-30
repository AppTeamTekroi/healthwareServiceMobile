import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/API/URLConst.dart';
import '../../core/headerfiles.dart';
import '../../ui/color/appColor.dart';
import '../../ui/hw_safe.dart';
import '../../ui/loading.dart';

class EnquiryReplyScreen extends StatefulWidget {
  final Map<String, dynamic> enquiry;

  const EnquiryReplyScreen({super.key, required this.enquiry});

  static Future<bool?> show(BuildContext context, Map<String, dynamic> enquiry) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => EnquiryReplyScreen(enquiry: enquiry),
    );
  }

  @override
  State<EnquiryReplyScreen> createState() => _EnquiryReplyScreenState();
}

class _PendingFile {
  final String path;
  final String name;
  String label;

  _PendingFile({required this.path, required this.name, required this.label});
}

class _EnquiryReplyScreenState extends State<EnquiryReplyScreen> {
  static const _labels = ['Brochure', 'Technical datasheet', 'Other', 'Image'];

  late final TextEditingController _remarks;
  late final TextEditingController _time;
  final List<_PendingFile> _pending = [];
  late List<Map<String, dynamic>> _sent;

  @override
  void initState() {
    super.initState();
    final row = widget.enquiry;
    _remarks = TextEditingController(text: '${row['manager_remarks'] ?? ''}');
    _time = TextEditingController(text: '${row['customer_time'] ?? ''}');
    _sent = _fileMaps(row['files']);
  }

  @override
  void dispose() {
    _remarks.dispose();
    _time.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _fileMaps(dynamic raw) {
    final out = <Map<String, dynamic>>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) out.add(Map<String, dynamic>.from(item));
      }
    }
    return out;
  }

  Future<void> _addImages() async {
    final picked = await ImagePicker().pickMultiImage(
      imageQuality: 70,
      maxWidth: 1600,
    );
    if (picked.isEmpty || !mounted) return;
    setState(() {
      for (final file in picked) {
        _pending.add(_PendingFile(
          path: file.path,
          name: file.name,
          label: 'Image',
        ));
      }
    });
  }

  Future<void> _addFiles() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'jpg', 'jpeg', 'png'],
    );
    if (result == null || !mounted) return;
    setState(() {
      for (final file in result.files) {
        final path = file.path;
        if (path == null || path.isEmpty) continue;
        _pending.add(_PendingFile(
          path: path,
          name: file.name,
          label: 'Brochure',
        ));
      }
    });
  }

  Future<void> _send() async {
    final remarks = _remarks.text.trim();
    if (remarks.isEmpty && _pending.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add remarks or a file for the customer.')),
      );
      return;
    }

    LoadingOverlay.show('Sending to customer...');
    try {
      final headers = await ApiHelper.getHeaders();
      headers.remove(HttpHeaders.contentTypeHeader);
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${URLConst.baseURL}${URLConst.enquiryReply}'),
      );
      request.headers.addAll(headers);
      request.fields['id'] = '${widget.enquiry['id']}';
      request.fields['manager_remarks'] = remarks;
      for (var i = 0; i < _pending.length; i++) {
        final file = _pending[i];
        request.files.add(await http.MultipartFile.fromPath(
          'files[$i]',
          file.path,
          filename: file.name,
        ));
        request.fields['file_labels[$i]'] = file.label;
      }
      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      LoadingOverlay.hide();
      if (!mounted) return;
      final decoded = json.decode(response.body);
      final ok = decoded is Map && decoded['success'] == true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_apiMessage(decoded, 'Could not send the reply'))),
      );
      if (ok) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      LoadingOverlay.hide();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not send the reply')),
      );
    }
  }

  String _apiMessage(dynamic decoded, String fallback) {
    if (decoded is! Map) return fallback;
    final message = '${decoded['message'] ?? ''}'.trim();
    final error = '${decoded['error'] ?? ''}'.trim();
    if (message.isEmpty) return error.isEmpty ? fallback : error;
    if (error.isNotEmpty && !message.contains(error)) return '$message $error';
    return message;
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.enquiry;
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final sheetHeight = (media.size.height - keyboard - media.padding.top - 8)
        .clamp(280.0, media.size.height * 0.9);
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: HwSafeBottom(
        child: SizedBox(
        height: sheetHeight,
        child: Scaffold(
          backgroundColor: Colors.white,
          resizeToAvoidBottomInset: false,
          body: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.hwSlate200,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 2, 4, 4),
              child: Row(
                children: [
                  const SizedBox(width: 40),
                  Expanded(
                    child: Text(
                      '${row['customer_name'] ?? 'Enquiry'}',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.roboto(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.hwSlate900,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close, size: 20, color: AppColors.hwSlate),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.hwSlate200),
            Expanded(
              child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
        children: [
          _card(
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
                Text('${row['equipment_name']}', style: _title),
              if ('${row['request_type'] ?? ''}'.trim().isNotEmpty)
                Text('${row['request_type']}', style: _body),
              const SizedBox(height: 8),
              Text('${row['remarks'] ?? ''}', style: _body),
            ],
          ),
          const SizedBox(height: 12),
          _card(
            children: [
              Text('For the customer', style: _title),
              const SizedBox(height: 10),
              Text('Remarks', style: _label),
              const SizedBox(height: 6),
              TextField(
                controller: _remarks,
                minLines: 3,
                maxLines: 6,
                decoration: _input('Brochure details, visit notes, or any reply'),
              ),
              const SizedBox(height: 14),
              Text('Images and files', style: _label),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _addImages,
                      icon: const Icon(Icons.image_outlined, size: 18),
                      label: const Text('Images'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _addFiles,
                      icon: const Icon(Icons.attach_file, size: 18),
                      label: const Text('Files'),
                    ),
                  ),
                ],
              ),
              if (_pending.isNotEmpty) ...[
                const SizedBox(height: 10),
                ..._pending.map(_pendingTile),
              ],
              if (_sent.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Already sent', style: _label),
                const SizedBox(height: 6),
                ..._sent.map(_sentTile),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.hwBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _send,
                  child: Text(
                    'Send to customer',
                    style: GoogleFonts.roboto(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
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

  Widget _pendingTile(_PendingFile file) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _body,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _pending.remove(file)),
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
          DropdownButtonFormField<String>(
            value: _labels.contains(file.label) ? file.label : 'Other',
            isExpanded: true,
            decoration: _input('Label'),
            items: _labels
                .map((label) => DropdownMenuItem(value: label, child: Text(label)))
                .toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() => file.label = value);
            },
          ),
        ],
      ),
    );
  }

  Widget _sentTile(Map<String, dynamic> file) {
    final url = '${file['file_url'] ?? ''}';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: const Icon(Icons.insert_drive_file_outlined, color: AppColors.hwBlue),
      title: Text('${file['label'] ?? 'File'}', style: _body),
      subtitle: Text(
        '${file['file_name'] ?? ''}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.roboto(fontSize: 12, color: AppColors.hwSlate),
      ),
      onTap: url.isEmpty ? null : () => _openUrl(url),
    );
  }

  Widget _card({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hwSlate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  InputDecoration _input(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.roboto(fontSize: 13, color: AppColors.hwSlate400),
      filled: true,
      fillColor: AppColors.hwSlate100,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
    );
  }

  TextStyle get _title => GoogleFonts.roboto(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.hwSlate900,
      );

  TextStyle get _label => GoogleFonts.roboto(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: AppColors.hwSlate,
      );

  TextStyle get _body => GoogleFonts.roboto(
        fontSize: 13.5,
        color: AppColors.hwSlate900,
      );
}
