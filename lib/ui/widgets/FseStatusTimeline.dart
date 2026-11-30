import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/appColor.dart';
import 'ServiceTicketCard.dart';

/// DMS-style FSE visit status flow for service detail screens.
class FseStatusTimeline extends StatelessWidget {
  final int serviceStatus;
  final Map<String, dynamic>? workflow;
  final bool embedded;

  const FseStatusTimeline({
    super.key,
    required this.serviceStatus,
    this.workflow,
    this.embedded = false,
  });

  bool _has(String key) {
    final v = workflow?[key];
    if (v == null) return false;
    final s = '$v'.trim();
    return s.isNotEmpty && s != 'null' && s != '--';
  }

  String _when(String key) {
    final v = workflow?[key];
    if (v == null) return '';
    final s = '$v'.trim();
    if (s.isEmpty || s == 'null') return '';
    return s;
  }

  List<_StepData> _steps() {
    final closed = serviceStatus >= 9;
    final track = int.tryParse('${workflow?['track_status'] ?? ''}') ?? 0;

    final enrouteDone =
        _has('enroute_date_time') || serviceStatus > 4 || closed;
    final onsiteDone = _has('onsite_date_time') ||
        _has('start_date_time') ||
        (serviceStatus >= 5 && enrouteDone && serviceStatus != 4) ||
        closed;
    // Start day: has start time OR currently tracking the day
    final startDone =
        _has('start_date_time') || track == 1 || _has('end_date_time') || closed;
    final endDone =
        (_has('end_date_time') && track != 1) || _has('call_completed_at') || closed;
    final signedDone = _has('call_completed_at') ||
        _has('engineer_sign_at') ||
        _has('customer_sign_at') ||
        closed;

    return [
      _StepData(
        title: 'Assigned',
        desc: 'Call accepted by engineer',
        icon: Icons.assignment_turned_in_outlined,
        done: serviceStatus >= 2 || closed,
        time: '',
      ),
      _StepData(
        title: 'En route',
        desc: 'Traveling to site',
        icon: Icons.directions_car_outlined,
        done: enrouteDone,
        time: _when('enroute_date_time'),
      ),
      _StepData(
        title: 'FSE Onsite',
        desc: 'Arrived at customer site',
        icon: Icons.location_on_outlined,
        done: (onsiteDone && serviceStatus >= 5) || closed,
        time: _when('onsite_date_time'),
      ),
      _StepData(
        title: 'Day Activity',
        desc: track == 1 ? 'Work in progress' : 'Start / continue service work',
        icon: Icons.build_outlined,
        done: startDone && (track == 1 || endDone || closed),
        time: _when('start_date_time'),
      ),
      _StepData(
        title: 'Day Ended',
        desc: 'Activity closed for the day',
        icon: Icons.flag_outlined,
        done: endDone,
        time: _when('end_date_time'),
      ),
      _StepData(
        title: 'Signed & Closed',
        desc: 'Engineer + customer sign on report',
        icon: Icons.draw_outlined,
        done: signedDone,
        time: _when('call_completed_at').isNotEmpty
            ? _when('call_completed_at')
            : _when('engineer_sign_at'),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps();
    int activeIndex = steps.indexWhere((s) => !s.done);
    if (activeIndex < 0) activeIndex = steps.length - 1;

    // Mark previous as done already handled; set active highlight
    for (var i = 0; i < steps.length; i++) {
      if (i == activeIndex && !steps[i].done) {
        steps[i] = steps[i].copyWith(active: true);
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: embedded
          ? null
          : BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.hwSlate200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Service Status',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.hwSlate900,
                ),
              ),
              const Spacer(),
              StatusPill(status: serviceStatus),
            ],
          ),
          const SizedBox(height: 12),
          ...steps.asMap().entries.map((e) {
            final i = e.key;
            final step = e.value;
            final isLast = i == steps.length - 1;
            final Color circleBg = step.done
                ? const Color(0xFF16A34A)
                : step.active
                    ? AppColors.primary
                    : AppColors.hwSlate200;
            final Color titleColor = step.done || step.active
                ? AppColors.hwSlate900
                : AppColors.hwSlate400;

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 36,
                    child: Column(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: circleBg,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            step.icon,
                            size: 16,
                            color: step.done || step.active
                                ? Colors.white
                                : AppColors.hwSlate,
                          ),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 2,
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              color: step.done
                                  ? const Color(0xFF86EFAC)
                                  : AppColors.hwSlate200,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      margin: EdgeInsets.only(bottom: isLast ? 8 : 14),
                      padding: step.active
                          ? const EdgeInsets.all(10)
                          : const EdgeInsets.only(top: 4, bottom: 2),
                      decoration: step.active
                          ? BoxDecoration(
                              color: const Color(0xFFFFF7ED),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: const Color(0xFFFDBA74)),
                            )
                          : null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  step.title,
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: titleColor,
                                  ),
                                ),
                              ),
                              if (step.time.isNotEmpty)
                                Text(
                                  step.time,
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    color: AppColors.hwSlate,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            step.desc,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: step.done || step.active
                                  ? AppColors.hwSlate
                                  : AppColors.hwSlate400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _StepData {
  final String title;
  final String desc;
  final IconData icon;
  final bool done;
  final bool active;
  final String time;

  const _StepData({
    required this.title,
    required this.desc,
    required this.icon,
    required this.done,
    required this.time,
    this.active = false,
  });

  _StepData copyWith({bool? active}) => _StepData(
        title: title,
        desc: desc,
        icon: icon,
        done: done,
        time: time,
        active: active ?? this.active,
      );
}
