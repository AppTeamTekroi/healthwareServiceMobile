import 'package:flutter/material.dart';
import 'package:flutter_rating_stars/flutter_rating_stars.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/widgets/ServiceTicketCard.dart';
import '../controller/service_controller.dart';

const _kSurface = Color(0xFFF8F9FB);
const _kCardBorder = Color(0xFFE2E8F0);
const _kHairline = Color(0xFFF1F5F9);
const _kRadius = 8.0;

class CustomerServiceDetailScreen extends StatefulWidget {
  final Map<String, dynamic> data;
  const CustomerServiceDetailScreen({super.key, required this.data});

  @override
  State<CustomerServiceDetailScreen> createState() =>
      _CustomerServiceDetailScreenState();
}

class _CustomerServiceDetailScreenState
    extends State<CustomerServiceDetailScreen> {
  final ServiceController serviceController = Get.put(ServiceController());
  final isWorkExpanded = true.obs;

  Map<String, dynamic> get data => widget.data;

  int get _status => (data['service_status'] is int)
      ? data['service_status'] as int
      : int.tryParse('${data['service_status']}') ?? 0;

  int get _serviceType => (data['service_type'] is int)
      ? data['service_type'] as int
      : int.tryParse('${data['service_type']}') ?? 0;

  @override
  void initState() {
    super.initState();
    serviceController.workFlow.value = [];
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final rawId = data['serviceRequestId'] ?? data['id'];
      final id = rawId is int ? rawId : int.tryParse('${rawId ?? ''}');
      if (id == null) return;
      await serviceController.getWorkflow(context, id);
      if (_status == 9 && mounted) {
        await serviceController.getfeedback(context, id);
      }
    });
  }

  @override
  void dispose() {
    serviceController.workFlow.value = [];
    super.dispose();
  }

  Future<void> _openPdf(String? url) async {
    if (url == null || url.trim().isEmpty) return;
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final equipment =
        (data['equipment_name'] ?? data['equipment'] ?? '--').toString();
    final code = (data['service_no_prefix'] ?? '--').toString();

    return Scaffold(
      backgroundColor: _kSurface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              size: 18, color: AppColors.hwSlate900),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Service Details',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.hwSlate900,
          ),
        ),
        shape: const Border(
          bottom: BorderSide(color: _kCardBorder, width: 1),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ticketSummary(equipment, code),
              const SizedBox(height: 16),
              _section('SERVICE INFO', _serviceInfoCard()),
              _equipmentCard(),
              const SizedBox(height: 20),
              _engineerBlock(),
              const SizedBox(height: 20),
              _workflowCard(),
              _feedbackCard(),
              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _bottomFooter(),
    );
  }

  // ───────────── Header card ─────────────
  Widget _ticketSummary(String equipment, String code) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _kHairline, width: 1)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  equipment,
                  style: GoogleFonts.inter(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.hwSlate900,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  code,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.hwSlate,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusPill(status: _status),
              const SizedBox(height: 6),
              Text(
                getServiceText(_serviceType),
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.pillBlueFg,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ───────────── Section wrapper ─────────────
  Widget _section(String title, Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.hwSlate900,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }

  Widget _card({required Widget child, EdgeInsets? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kCardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: child,
    );
  }

  // ───────────── Service Info ─────────────
  Widget _serviceInfoCard() {
    final priority = '${data['priority'] ?? '--'}';
    final remarks = '${data['remarks'] ?? '--'}';
    final bookText = data['book_type'] == '1'
        ? 'Breakdown'
        : data['book_type'] == '2'
            ? 'Functional Issue'
            : 'Others';

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_serviceType != 3)
            _kv('Service Date', '${data['service_date'] ?? '--'}'),
          if (_serviceType == 1) _kv('Book For', bookText),
          if (_serviceType == 1 && data['book_field'] != null)
            _bullet('${data['book_field']}'),
          if (data['priority'] != null)
            _kv('Priority', priority,
                valueColor: AppColors.primary, valueBold: true),
          if (data['fault_category'] != null)
            _kv('Fault Category', '${data['fault_category']}'),
          _kv('Requested On', '${data['createdAt'] ?? '--'}'),
          if (_serviceType == 3) ...[
            _kv(
              'Enquiry On',
              data['enquiry_type'] == '1'
                  ? 'Demonstration'
                  : data['enquiry_type'] == '2'
                      ? 'Quotation'
                      : 'Product Info',
            ),
            _kv('Department', '${data['department'] ?? '--'}'),
            _kv('Product', '${data['product'] ?? '--'}'),
            if (data['enquiry_field'] != null)
              _bullet('${data['enquiry_field']}'),
          ],
          const SizedBox(height: 8),
          Text(
            'Remarks',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.hwSlate,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            remarks,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.hwSlate900,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────── Equipment Details ─────────────
  Widget _equipmentCard() {
    final warranty = data['warranty_status'] == 1;
    final contract =
        data['warranty_status'] == 0 && data['contract_status'] == 1;
    final equipmentName =
        (data['equipment_name'] ?? data['equipment'] ?? '--').toString();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 4, bottom: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'EQUIPMENT DETAILS',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.hwSlate900,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                if (warranty || contract)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _brandTag(
                          warranty ? 'Under Warranty' : 'Under Contract'),
                    ),
                  ),
              ],
            ),
          ),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _kv('Equipment Name', equipmentName),
                _kv('Model', '${data['model'] ?? '--'}'),
                _kv('Serial No', '${data['serial_no'] ?? '--'}'),
                _kv('Installation Date',
                    '${data['Date_of_installation'] ?? '--'}'),
                _kv('Region', '${data['Region'] ?? '--'}'),
                _kv('Warranty Expiry',
                    '${data['expiry_of_warranty'] ?? '--'}'),
                _kv('Contract Type',
                    '${data['type_of_contract'] ?? '--'}'.toUpperCase()),
                _kv('Contract End Date',
                    '${data['contract_end_date'] ?? '--'}'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _brandTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.pillRedBg,
        border: Border.all(color: AppColors.primary.withOpacity(0.15)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
          letterSpacing: -0.2,
        ),
      ),
    );
  }

  // ───────────── Engineer block (read-only for customer) ─────────────
  Widget _engineerBlock() {
    final engineers = (data['engineers'] as List?) ?? const [];
    final hasMulti = engineers.isNotEmpty;
    final hasSingle = data['engineer_name'] != null;
    if (!hasMulti && !hasSingle) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 4, bottom: 10),
            child: Text(
              'ENGINEER',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.hwSlate900,
                letterSpacing: 0.2,
              ),
            ),
          ),
          _card(
            padding: EdgeInsets.zero,
            child: hasMulti
                ? Column(
                    children: [
                      for (int i = 0; i < engineers.length; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, color: _kHairline),
                        _engineerRow(engineers[i] as Map),
                      ],
                    ],
                  )
                : _engineerRow({
                    'name': data['engineer_name'],
                    'mobile': data['engineer_mobile'],
                    'email': data['engineer_email'],
                  }),
          ),
        ],
      ),
    );
  }

  Widget _engineerRow(Map e) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${e['name'] ?? '--'}',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.hwSlate900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${e['mobile'] ?? '--'}',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: AppColors.hwSlate,
                  ),
                ),
                if (e['email'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '${e['email']}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.hwSlate,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (e['mobile'] != null)
            IconButton(
              icon: Icon(Icons.phone, color: AppColors.primary, size: 20),
              onPressed: () => launchUrl(
                Uri(scheme: 'tel', path: '${e['mobile']}'),
              ),
            ),
        ],
      ),
    );
  }

  // ───────────── Workflow timeline ─────────────
  Widget _workflowCard() {
    return Obx(() {
      if (serviceController.workFlow.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: _card(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(_kRadius),
                onTap: () => isWorkExpanded.value = !isWorkExpanded.value,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Work Flow',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.hwSlate900,
                        ),
                      ),
                      Icon(
                        isWorkExpanded.value
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: AppColors.hwSlate400,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
              if (isWorkExpanded.value) ...[
                const Divider(height: 1, color: _kHairline),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int i = 0;
                          i < serviceController.workFlow.length;
                          i++)
                        _timelineEntry(
                          serviceController.workFlow[i],
                          isLast: i ==
                              serviceController.workFlow.length - 1,
                          isActive: i == 0,
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _timelineEntry(dynamic w,
      {required bool isLast, required bool isActive}) {
    return Opacity(
      opacity: isActive ? 1 : 0.65,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 16,
              child: Column(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isActive
                            ? AppColors.primary
                            : AppColors.hwSlate200,
                        width: 2,
                      ),
                    ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(width: 2, color: _kHairline),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 18, top: 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _tlRow('Service Start', '${w['start_date_time'] ?? '--'}'),
                    _tlRow('Service End', '${w['end_date_time'] ?? '--'}'),
                    _tlRow('Enroute', '${w['enroute_date_time'] ?? '--'}',
                        valueColor: AppColors.primary),
                    if (w['equ_status'] != null)
                      _tlRow('Equipment Status', '${w['equ_status']}'),
                    if (w['spare_replaced'] != null)
                      _tlRow('Spare Replaced', '${w['spare_replaced']}'),
                    if (w['fault'] != null)
                      _tlSmall('Fault Issue: ${w['fault']}'),
                    if (w['activity'] != null)
                      _tlSmall('Activity: ${w['activity']}'),
                    if (w['resolution'] != null)
                      _tlSmall('Resolution: ${w['resolution']}'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tlRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.hwSlate400,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: valueColor ?? AppColors.hwSlate900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tlSmall(String text, {Color? labelColor}) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 11,
          color: labelColor ?? AppColors.hwSlate,
          height: 1.45,
        ),
      ),
    );
  }

  // ───────────── Feedback (closed only) ─────────────
  Widget _feedbackCard() {
    if (_status != 9) return const SizedBox.shrink();
    return Obx(() {
      if (serviceController.feedback.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        child: _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Feedback',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.hwSlate900,
                ),
              ),
              const SizedBox(height: 10),
              for (final fb in serviceController.feedback) ...[
                Row(
                  children: [
                    Text(
                      'Rating',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.hwSlate,
                      ),
                    ),
                    const SizedBox(width: 8),
                    RatingStars(
                      value: double.tryParse(
                              fb['service_rating']?.toString() ?? '0') ??
                          0,
                      starBuilder: (i, c) => Icon(Icons.star, color: c, size: 18),
                      starCount: 5,
                      starSize: 18,
                      maxValue: 5,
                      starSpacing: 0,
                      maxValueVisibility: false,
                      valueLabelVisibility: false,
                      starOffColor: const Color(0xFFCCCCCC),
                      starColor: const Color(0xFFFEB602),
                    ),
                  ],
                ),
                if (fb['suggestions'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${fb['suggestions']}',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.hwSlate900,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      );
    });
  }

  // ───────────── Footer (PDFs + Attachment) ─────────────
  Widget _bottomFooter() {
    final servicePdf = data['service_pdf']?.toString() ?? '';
    final sparesPdf = data['spares_pdf']?.toString() ?? '';
    final image = data['image']?.toString() ?? '';
    final hasService = servicePdf.isNotEmpty;
    final hasSpares = sparesPdf.isNotEmpty;
    final hasImage = image.isNotEmpty;

    if (!hasService && !hasSpares && !hasImage) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _kCardBorder)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 6,
            offset: Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (hasImage)
              Expanded(
                child: _footerButton(
                  icon: Icons.image_outlined,
                  label: 'Attachment',
                  bg: AppColors.pillBlueBg,
                  fg: AppColors.pillBlueFg,
                  border: AppColors.pillBlueFg.withOpacity(0.25),
                  onTap: () => _openPdf(image),
                ),
              ),
            if (hasImage && (hasService || hasSpares))
              const SizedBox(width: 10),
            if (hasService)
              Expanded(
                child: _footerButton(
                  icon: Icons.picture_as_pdf_outlined,
                  label: 'Service Report',
                  bg: AppColors.pillGreenBg,
                  fg: AppColors.pillGreenFg,
                  border: AppColors.pillGreenFg.withOpacity(0.25),
                  onTap: () => _openPdf(servicePdf),
                ),
              ),
            if (hasService && hasSpares) const SizedBox(width: 10),
            if (hasSpares)
              Expanded(
                child: _footerButton(
                  icon: Icons.inventory_2_outlined,
                  label: 'Spares PDF',
                  bg: AppColors.pillAmberBg,
                  fg: AppColors.pillAmberFg,
                  border: AppColors.pillAmberFg.withOpacity(0.25),
                  onTap: () => _openPdf(sparesPdf),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _footerButton({
    required IconData icon,
    required String label,
    required Color bg,
    required Color fg,
    Color? border,
    VoidCallback? onTap,
  }) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(_kRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_kRadius),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_kRadius),
            border: border != null ? Border.all(color: border) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: fg),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────── Shared primitives ─────────────
  Widget _kv(String label, String value,
      {Color? valueColor, bool valueBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.hwSlate,
                fontWeight: FontWeight.w500,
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
                fontWeight: valueBold ? FontWeight.w700 : FontWeight.w500,
                color: valueColor ?? AppColors.hwSlate900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6, right: 6),
            child: Icon(Icons.circle, size: 6, color: AppColors.primary),
          ),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.hwSlate900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
