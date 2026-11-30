import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/visit_location.dart';
import '../../core/engineer_status.dart';
import '../../core/logindetail.dart';
import '../../customerFeatures/controller/service_controller.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/color/appColor.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/SwipeToConfirm.dart';
import '../Engcontroller/enginnerService_controller.dart';

/// Compact FSE workflow on the engineer service dashboard:
/// En route → Onsite → Start → End (End opens detail form).
class EngineerDashboardWorkflowBar extends StatefulWidget {
  final Map<String, dynamic> data;
  final Future<void> Function(int? newStatus) onStepComplete;
  final VoidCallback onEndDay;

  const EngineerDashboardWorkflowBar({
    super.key,
    required this.data,
    required this.onStepComplete,
    required this.onEndDay,
  });

  @override
  State<EngineerDashboardWorkflowBar> createState() =>
      _EngineerDashboardWorkflowBarState();
}

class _EngineerDashboardWorkflowBarState
    extends State<EngineerDashboardWorkflowBar> {
  final EnginnerserviceController _controller =
      Get.put(EnginnerserviceController());
  final ServiceController _serviceLookup = Get.put(ServiceController());

  bool _busy = false;
  List<dynamic> _workflow = [];
  bool _workflowLoading = false;
  int? _userId;

  int get _serviceId {
    final raw = widget.data['serviceRequestId'] ?? widget.data['id'];
    if (raw is int) return raw;
    return int.tryParse('${raw ?? ''}') ?? 0;
  }

  int get _status {
    final raw = widget.data['service_status'];
    if (raw is int) return raw;
    return int.tryParse('${raw ?? ''}') ?? 0;
  }

  int get _trackStatus {
    if (_workflow.isEmpty) return 0;
    final last = _workflow.last;
    if (last is! Map) return 0;
    final t = last['track_status'];
    if (t is int) return t;
    return int.tryParse('${t ?? ''}') ?? 0;
  }

  int? get _workId {
    if (_workflow.isEmpty) return null;
    final last = _workflow.last;
    if (last is! Map) return null;
    final id = last['id'];
    if (id is int) return id;
    return int.tryParse('${id ?? ''}');
  }

  void _scheduleWorkflowLoad() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadWorkflow();
    });
  }

  @override
  void initState() {
    super.initState();
    LoginHelper.getUser().then((user) {
      if (!mounted) return;
      setState(() => _userId = user['id'] is int
          ? user['id'] as int
          : int.tryParse('${user['id'] ?? ''}'));
    });
    if (_status == 5) _scheduleWorkflowLoad();
  }

  @override
  void didUpdateWidget(covariant EngineerDashboardWorkflowBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldStatus = oldWidget.data['service_status'];
    final newStatus = widget.data['service_status'];
    final oldId = oldWidget.data['serviceRequestId'] ?? oldWidget.data['id'];
    final newId = widget.data['serviceRequestId'] ?? widget.data['id'];
    // A new Map is built on every list redraw. Reloading then fires one
    // workflow request per open call and the API answers Too Many Attempts.
    if ('$oldId' != '$newId') {
      if (_status == 5) {
        _scheduleWorkflowLoad();
      } else if (mounted) {
        setState(() => _workflow = []);
      }
      return;
    }
    if ('$oldStatus' == '$newStatus') return;
    if (_status == 5) {
      _scheduleWorkflowLoad();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _workflow = []);
      });
    }
  }

  Future<void> _loadWorkflow() async {
    if (_serviceId <= 0) return;
    if (mounted) setState(() => _workflowLoading = true);
    await _serviceLookup.getWorkflow(
      context,
      _serviceId,
      showLoader: false,
    );
    if (!mounted) return;
    setState(() {
      _workflow = List<dynamic>.from(_serviceLookup.workFlow);
      _workflowLoading = false;
    });
  }

  String _nowFormatted() {
    final dt = DateTime.now();
    return '${dt.year.toString().padLeft(4, '0')}-'
        '${dt.month.toString().padLeft(2, '0')}-'
        '${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _runStep(Future<Map<String, dynamic>> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final response = await action();
      if (!mounted) return;
      final success = response['success'] == true;
      CommonStyles.showSnackbar(
        status: success,
        message: response['message']?.toString() ??
            (success ? 'Updated' : 'Something went wrong'),
      );
      if (success) {
        final newStatus = response['service_status'] is int
            ? response['service_status'] as int
            : int.tryParse('${response['service_status'] ?? ''}');
        if (newStatus != null) {
          widget.data['service_status'] = newStatus;
        }
        if (newStatus == 5 || newStatus == 4 || newStatus == 11) {
          await _loadWorkflow();
        }
        await widget.onStepComplete(newStatus);
        if (mounted) setState(() {});
      }
    } catch (_) {
      if (mounted) {
        CommonStyles.showSnackbar(
            status: false, message: 'Something went wrong');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _postEnroute() async {
    LoadingOverlay.show('Fetching location');
    final loc = await VisitLocation.fetch();
    LoadingOverlay.hide();
    if (loc.location == null) {
      CommonStyles.showSnackbar(
          status: false, message: 'Unable to fetch location');
      return;
    }

    await _runStep(() => _controller.PostWorkFlow(context, {
          'service_id': _serviceId,
          'fse_step': 'enroute',
          'enroute_date_time': _nowFormatted(),
          'enroute_location': loc.location,
          'enroute_address': loc.address ?? loc.location,
          'updateStatus': _status,
        }, 'start'));
  }

  Future<void> _postOnsite() async {
    LoadingOverlay.show('Fetching location');
    final loc = await VisitLocation.fetch();
    LoadingOverlay.hide();
    if (loc.location == null) {
      CommonStyles.showSnackbar(
          status: false, message: 'Unable to fetch location');
      return;
    }

    await _runStep(() => _controller.PostWorkFlow(context, {
          'service_id': _serviceId,
          'fse_step': 'onsite',
          'onsite_date_time': _nowFormatted(),
          'onsite_location': loc.location,
          'onsite_address': loc.address ?? loc.location,
        }, 'start'));
  }

  Future<void> _postStartDay() async {
    LoadingOverlay.show('Fetching location');
    final loc = await VisitLocation.fetch();
    LoadingOverlay.hide();
    if (loc.location == null) {
      CommonStyles.showSnackbar(
          status: false, message: 'Unable to fetch location');
      return;
    }

    await _runStep(() => _controller.PostWorkFlow(context, {
          'workId': _workId,
          'service_id': _serviceId,
          'fse_step': 'start_day',
          'start_date_time': _nowFormatted(),
          'start_location': loc.location,
          'start_address': loc.address ?? loc.location,
          'issue': '${widget.data['remarks'] ?? ''}',
          'day': _workflow.length + 1,
          'updateStatus': _status,
        }, 'start'));
  }

  Widget _stepRow() {
    final track = _trackStatus;
    final nextVisit = _status == 11;
    final steps = [
      _StepIcon(
        label: 'En route',
        icon: Icons.directions_car_outlined,
        done: !nextVisit && _status >= 4,
        active: _status == 2 || nextVisit,
      ),
      _StepIcon(
        label: 'Onsite',
        icon: Icons.location_on_outlined,
        done: !nextVisit && _status >= 5,
        active: _status == 4,
      ),
      _StepIcon(
        label: 'Start',
        icon: Icons.play_arrow_rounded,
        done: !nextVisit && track == 1,
        active: _status == 5 && track != 1,
      ),
      _StepIcon(
        label: 'End',
        icon: Icons.flag_outlined,
        done: false,
        active: _status == 5 && track == 1,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            if (i > 0)
              Expanded(
                child: Container(
                  height: 2,
                  color: steps[i - 1].done
                      ? AppColors.primary.withOpacity(0.35)
                      : AppColors.hwSlate200,
                ),
              ),
            steps[i],
          ],
        ],
      ),
    );
  }

  Widget? _actionWidget() {
    if (_busy) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (_status == 2 || _status == 11) {
      return SwipeToConfirm(
        key: ValueKey('enroute-$_serviceId-$_status'),
        label: _status == 11 ? 'Swipe to En route (next visit)' : 'Swipe to En route',
        icon: Icons.directions_car,
        backgroundColor: Colors.orange,
        height: 48,
        onConfirmed: _postEnroute,
      );
    }

    if (_status == 4) {
      return SwipeToConfirm(
        key: ValueKey('onsite-$_serviceId'),
        label: 'Swipe to FSE Onsite',
        icon: Icons.location_on,
        backgroundColor: AppColors.primary,
        height: 48,
        onConfirmed: _postOnsite,
      );
    }

    if (_status == 5) {
      if (_trackStatus == 1) {
        return SizedBox(
          width: double.infinity,
          child: ButtonBS(
            title: 'End Day Activity',
            onPressed: widget.onEndDay,
            textColor: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            height: 48,
            backgroundColor: Colors.orange,
            borderRadius: 24,
            padding: 0,
          ),
        );
      }

      final dayNo = _workflow.isEmpty ? 1 : _workflow.length;
      return SwipeToConfirm(
        key: ValueKey('start-$_serviceId-$dayNo'),
        label: 'Swipe to Start Day $dayNo',
        icon: Icons.play_arrow_rounded,
        backgroundColor: AppColors.primary,
        height: 48,
        onConfirmed: _postStartDay,
      );
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_userId != null && !isPrimaryEngineer(widget.data, _userId)) {
      return const SizedBox.shrink();
    }
    if (![2, 4, 5, 11].contains(_status)) return const SizedBox.shrink();

    final action = _actionWidget();
    if (action == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(top: BorderSide(color: AppColors.hwSlate100)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Field workflow',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.hwSlate400,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 8),
          _stepRow(),
          action,
        ],
      ),
    );
  }
}

class _StepIcon extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool done;
  final bool active;

  const _StepIcon({
    required this.label,
    required this.icon,
    required this.done,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    final color = done
        ? const Color(0xFF16A34A)
        : active
            ? AppColors.primary
            : AppColors.hwSlate200;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: done || active ? color.withOpacity(0.12) : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: active ? 2 : 1),
          ),
          child: Icon(icon, size: 14, color: color),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 9,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? AppColors.primary : AppColors.hwSlate400,
          ),
        ),
      ],
    );
  }
}
