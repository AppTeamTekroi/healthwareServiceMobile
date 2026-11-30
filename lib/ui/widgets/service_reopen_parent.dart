import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/appColor.dart';
import '../../customerFeatures/controller/service_controller.dart';
import '../loading.dart';
import 'CommonWidget.dart';

/// Helpers for reopen calls linked to a parent service request.
class ServiceReopenParent {
  static int? parentServiceId(Map<String, dynamic> data) {
    final raw = data['parent_service_id'];
    final id = raw is int ? raw : int.tryParse('${raw ?? ''}');
    if (id == null || id <= 0) return null;
    return id;
  }

  static bool isReopen(Map<String, dynamic> data) {
    final requestType = '${data['request_type'] ?? ''}'.toLowerCase();
    return data['is_reopen'] == true ||
        parentServiceId(data) != null ||
        requestType == 'reopen';
  }

  static String parentCode(Map<String, dynamic> data) {
    return (data['parent_service_no_prefix'] ?? '').toString().trim();
  }

  static Future<Map<String, dynamic>?> loadParent(
    BuildContext context,
    ServiceController controller,
    Map<String, dynamic> data,
  ) async {
    final parentId = parentServiceId(data);
    if (parentId == null) return null;
    LoadingOverlay.show('Loading parent service');
    try {
      final parent = await controller.fetchServiceById(context, parentId);
      return parent;
    } finally {
      LoadingOverlay.hide();
    }
  }

  static Future<void> openParent(
    BuildContext context, {
    required Map<String, dynamic> data,
    required ServiceController controller,
    required Widget Function(Map<String, dynamic> parent) buildDetail,
  }) async {
    final parent = await loadParent(context, controller, data);
    if (!context.mounted) return;
    if (parent == null) {
      CommonStyles.showSnackbar(
        status: false,
        message: 'Unable to load parent service',
      );
      return;
    }
    final normalized = Map<String, dynamic>.from(parent);
    final id = normalized['id'] ??
        normalized['service_id'] ??
        normalized['serviceRequestId'];
    if (id != null) {
      normalized['id'] = id;
      normalized['service_id'] ??= id;
      normalized['serviceRequestId'] ??= id;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => buildDetail(normalized)),
    );
  }
}

class ServiceParentLinkRow extends StatelessWidget {
  final String parentCode;
  final VoidCallback onTap;

  const ServiceParentLinkRow({
    super.key,
    required this.parentCode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              'Parent Service',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.hwSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    parentCode.isEmpty ? 'View parent' : parentCode,
                    textAlign: TextAlign.end,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.hwBlue,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.hwBlue,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ServiceReopenParentBanner extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback? onViewParent;
  final bool showReopenHint;

  const ServiceReopenParentBanner({
    super.key,
    required this.data,
    this.onViewParent,
    this.showReopenHint = false,
  });

  @override
  Widget build(BuildContext context) {
    final isReopen = ServiceReopenParent.isReopen(data);
    final canReopen = data['can_reopen'] == true;
    // Must match what's actually rendered below — the reopen hint only
    // shows when the caller opted in via showReopenHint. Otherwise this
    // renders an empty bordered box (canReopen true, isReopen false, hint
    // off) with nothing inside it.
    if (!isReopen && !(showReopenHint && canReopen)) {
      return const SizedBox.shrink();
    }

    final parentCode = ServiceReopenParent.parentCode(data);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 0),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.hwSlate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isReopen)
            Text(
              parentCode.isEmpty
                  ? 'This service request was created as a reopen call.'
                  : 'Reopen call from parent service $parentCode.',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.hwSlate900,
                height: 1.35,
              ),
            ),
          if (showReopenHint && canReopen) ...[
            if (isReopen) const SizedBox(height: 8),
            Text(
              'The same call can be reopened within 30 days of closure.',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.hwSlate,
                height: 1.35,
              ),
            ),
          ],
          if (isReopen && onViewParent != null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onViewParent,
              icon: const Icon(Icons.call_split_outlined, size: 18),
              label: const Text('View Parent Service'),
            ),
          ],
        ],
      ),
    );
  }
}
