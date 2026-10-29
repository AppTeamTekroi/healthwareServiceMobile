import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
// import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/customerFeatures/controller/service_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/logindetail.dart';
import '../../core/models/service_model.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/ResponseDialogBox.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/SwipeToConfirm.dart';
import '../../managerFeatures/ManagerScreen/ServiceMilestoneSheet.dart';
import '../Engcontroller/enginnerService_controller.dart';

class EngineerViewRequest extends StatefulWidget {
  final dynamic data;
  final String page;
  final bool close;
  final int engineerStatus;
  final int custid;
  /// If true and the service is at status 2/11 on open, automatically fire
  /// the En route transition (used by "Next Call" so the engineer doesn't
  /// have to swipe again on the picked service).
  final bool autoEnroute;

  /// When true, this screen was opened immediately after a Next Call
  /// engineer_start POST. The backend already recorded the transition via
  /// `next_service_id`, so the screen MUST NOT fire any further APIs on
  /// init (no workflow fetch, no auto-enroute).
  final bool fromNextCall;

  const EngineerViewRequest(
      {Key? key,
      this.data,
      this.page = '',
      this.close = false,
      this.engineerStatus = 0,
      this.autoEnroute = false,
      this.fromNextCall = false,
      required this.custid})
      : super(key: key);

  @override
  State<EngineerViewRequest> createState() => _ViewRequestState();
}

class _ViewRequestState extends State<EngineerViewRequest> {
  // Typed view of widget.data. Initialised once when first read.
  late final ServiceModel service = ServiceModel.fromMap(
        Map<String, dynamic>.from(widget.data as Map),
      );

  @override
  void initState() {
    super.initState();
    var statusValue = service.serviceStatus;
    // Defer Rx mutation until after the current build pass so Obx ancestors
    // (still being built) don't get marked dirty mid-build.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      serviceController1.workFlow.value = [];
      // Arrival from "Next Call" — backend already handled the transition
      // through engineer_start with next_service_id. Render only, no APIs.
      if (widget.fromNextCall) {
        _workflowLoaded.value = true;
        return;
      }
      try {
        if (![0, 1, 2, 3].contains(statusValue) && widget.close == false) {
          await _fetchData();
        }
      } finally {
        if (mounted) _workflowLoaded.value = true;
      }
      // Auto-enroute (legacy Next Call flow).
      if (!mounted) return;
      if (widget.autoEnroute && [2, 11].contains(statusValue)) {
        handleServiceUpdate(4, null);
      }
    });
  }

  final List<TextEditingController> otpControllers =
      List.generate(4, (index) => TextEditingController());
  String? otp;

  Future<void> _fetchData() async {
    await serviceController1.getWorkflow(
        context, service.serviceRequestId ?? 0);

    if (serviceController1.workFlow.isNotEmpty) {
      final lastStatus = serviceController1.workFlow.last['track_status'];
      if (trackStatus.value != lastStatus) {
        trackStatus.value = lastStatus;
      }
    }
  }

  String? location;
  String? address;

  Future<void> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      print('Location services are disabled.');
      return;
    }

    // Check and request permission
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        print('Location permissions are denied.');
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      print('Location permissions are permanently denied.');
      return;
    }

    // Get current position
    Position position = await Geolocator.getCurrentPosition();

    // Print to console
    print("Latitude: ${position.latitude}");
    print("Longitude: ${position.longitude}");

    setState(() {
      location =
          'Latitude: ${position.latitude}, Longitude: ${position.longitude}';
    });

    // placemarkFromCoordinates(position.latitude, position.longitude)
    //     .then((placemarks) {
    //   var output;
    //   print(output);
    //
    //   if (placemarks.isNotEmpty) {
    //     output = placemarks[0].toString();
    //   }
    //
    //   setState(() {
    //     address = output;
    //   });
    // });
    String formatAddress(Placemark place) {
      List<String> parts = [];

      if (place.street != null && place.street!.isNotEmpty)
        parts.add(place.street!);
      if (place.subLocality != null && place.subLocality!.isNotEmpty)
        parts.add(place.subLocality!);
      if (place.locality != null && place.locality!.isNotEmpty)
        parts.add(place.locality!);
      if (place.postalCode != null && place.postalCode!.isNotEmpty)
        parts.add(place.postalCode!);
      if (place.country != null && place.country!.isNotEmpty)
        parts.add(place.country!);

      return parts.join(', ');
    }

    List<Placemark> placemarks =
        await placemarkFromCoordinates(position.latitude, position.longitude);
    print(placemarks);

    if (placemarks.isNotEmpty) {
      Placemark place = placemarks[0];
      print(place);

      String output = formatAddress(place);

      setState(() {
        address = output;
        print("hgfdxdcfgh$address");
      });
    }
  }

  bool _showOtpTextField = false;

  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _startController = TextEditingController();
  final TextEditingController _endController = TextEditingController();
  final TextEditingController _faultController = TextEditingController();
  final TextEditingController _activityController = TextEditingController();
  final TextEditingController _resolutionController = TextEditingController();

  EnginnerserviceController serviceController =
      Get.put(EnginnerserviceController());
  ServiceController serviceController1 = Get.put(ServiceController());
  var rejected = false.obs;
  var trackStatus = 0.obs;
  final RxBool _isOnsite = false.obs;
  // Flipped true once the initial workflow fetch completes (or is skipped).
  final RxBool _workflowLoaded = false.obs;
  // True when "Next Call" pressed — after end, prompt user to pick next service.
  bool _isNextCall = false;
  // The next service picked BEFORE ending current one (Next Call flow).
  Map<String, dynamic>? _pendingNextService;

  Timer? _timer;
  int _secondsRemaining = 30;
  bool _canResend = false;

  void _startCountdown() {
    setState(() {
      _secondsRemaining = 30;
      _canResend = false;
    });

    _timer?.cancel(); // Cancel previous timer if any
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
        setState(() {
          _canResend = true;
        });
      }
    });
  }

  void _resendOtp() {
    if (!_canResend) return;

    // Call your OTP API here
    print("Resending OTP...");

    // Restart countdown
    _startCountdown();
  }

  List<String> statusFilters = [
    'Functional',
    'Non-Functional',
    'Partially Functional'
  ];

  String? selectedStatusCode;
  bool replaced = false;

  bool isWorkexpanded = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _openMilestones() async {
    final id = service.serviceRequestId;
    if (id == null) {
      CommonStyles.showSnackbar(
          status: false, message: 'Service id missing');
      return;
    }
    await serviceController.fetchServiceActions(context, id);
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ServiceMilestoneSheet(
        actions: serviceController.serviceActions,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
        centerTitle: true,
        title: Text(
          "View Service Request -${service.serviceNoPrefix}",
          style: GoogleFonts.roboto(
            fontSize: 17,
            color: Colors.black,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Call Milestones',
            icon: const Icon(Icons.timeline),
            onPressed: () => _openMilestones(),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.only(left: 20.0, right: 20.0, bottom: 35),
        child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                details(),
                engineerDetails(),
                if (widget.engineerStatus == 3) rejectedWidget(),
                Obx(() => serviceController1.workFlow.isNotEmpty
                    ? Column(
                          children: [
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  isWorkexpanded = !isWorkexpanded;
                                });
                              },
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 11.0),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      "Work Flow",
                                      style: GoogleFonts.roboto(
                                        fontSize: 15,
                                        color: Colors.black,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    // isWorkexpanded
                                    //     ? Icon(Icons.keyboard_arrow_up_rounded)
                                    //     : Icon(
                                    //         Icons.keyboard_arrow_down_rounded)
                                  ],
                                ),
                              ),
                            ),
                            // if (isWorkexpanded == true)
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(15),
                                  // border: Border.all(color: Colors.red.shade200),
                                ),
                                child: ListView.builder(
                                  itemCount: serviceController1.workFlow.length,
                                  shrinkWrap: true,
                                  physics: NeverScrollableScrollPhysics(),
                                  itemBuilder: (context, index) {
                                    final product =
                                        serviceController1.workFlow[index];

                                    return Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 4.0, vertical: 0.0),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          buildRow("Service Start Time:",
                                              product['start_date_time']),
                                          buildRow("Service End Time:",
                                              product['end_date_time']),
                                          buildRow("Equipment Status:",
                                              product['equ_status']),
                                          buildRow("Spare Replaced:",
                                              product['spare_replaced']),
                                          buildText(
                                              "Fault Issue: ${product['fault'] ?? '--'}"),
                                          buildText(
                                              "Activity: ${product['activity'] ?? '--'}"),
                                          buildText(
                                              "Resolution : ${product['resolution'] ?? '--'}"),
                                          if (product['issue'] != null)
                                            buildText(
                                                "Remarks1 : ${product['issue'] ?? '--'}"),
                                          if (product['action'] != null)
                                            buildText(
                                                "Remarks2 : ${product['action'] ?? '--'}"),
                                          if (index !=
                                              serviceController1
                                                      .workFlow.length -
                                                  1)
                                            Divider(color: AppColors.primary),
                                          if (index ==
                                                  serviceController1
                                                          .workFlow.length -
                                                      1 &&
                                              [5].contains(widget
                                                  .data['service_status']) &&
                                              service.serviceType != 3 &&
                                              widget.close == false)
                                            buildServiceInputAndButton(
                                                product['track_status'],
                                                product['id'],
                                                  index),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                          ],
                        )
                      : SizedBox.shrink()),
                Obx(() {
                  // Touch observables on every path so Obx tracks them.
                  final wfEmpty = serviceController1.workFlow.isEmpty;
                  final track = trackStatus.value;
                  final s = service.serviceStatus ?? -1;
                  final sType = service.serviceType ?? 0;
                  final showOuter =
                      ([1, 2, 4, 11].contains(s) ||
                              (s == 5 && wfEmpty)) &&
                          sType != 3;
                  if (!showOuter) return const SizedBox.shrink();
                  return buildServiceInputAndButton(track, null, 0);
                }),
                if (widget.close) close(),
                if ([2].contains(service.serviceStatus))
                  buildServiceInputAndButton(0, null, 0),
                // if ([2].contains(service.serviceStatus) &&
                //     service.serviceType == 3)
                //   enquiryResponse(),
              ],
            )

            //  ])
            ),
      ),
      bottomNavigationBar: _buildBottomActionBar(),
    );
  }

  Widget buildRow(String label, String? value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Text(label,
          //     style: GoogleFonts.roboto(
          //         fontSize: 14,
          //         fontWeight: FontWeight.w400,
          //         color: AppColors.primary)),
          // Text(value ?? '--',
          //     style: GoogleFonts.roboto(
          //         fontSize: 14, fontWeight: FontWeight.w300)),
          Text(
            label,
            style: CommonStyles.requestTextStyle(),
          ),
          Text(
            value ?? '--',
            style: CommonStyles.requestTextStyle(),
          ),
        ],
      );

  Widget buildText(String text) => Text(
        text,
        style: GoogleFonts.roboto(fontSize: 15, fontWeight: FontWeight.w400),
        overflow: TextOverflow.ellipsis,
        maxLines: 5,
      );

  /// Sticky bottom action bar — single source of truth for the
  /// engineer's primary action across all statuses.
  Widget _buildBottomActionBar() {
    if (widget.close) return const SizedBox.shrink();

    // Parse status defensively (may arrive as int OR String from API).
    int parseInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse('${v ?? ''}') ?? -1;
    }

    final int s = parseInt(widget.data['service_status']);
    final int sType = parseInt(widget.data['service_type']);

    print("[BottomBar] service_status=$s service_type=$sType");
    // Note: previously gated on service_type != 3 (Enquiry) — removed so the
    // action bar renders regardless of service_type.

    // Status 1 / 2 / 4 / 11 don't depend on the workflow Rx.
    if (s == 1) {
      return _wrapBottom(_buildApproveRejectButtons());
    }
    if (s == 2 || s == 11) {
      return _wrapBottom(SwipeToConfirm(
        label: 'Swipe to En route',
        icon: Icons.directions_car,
        backgroundColor: Colors.orange,
        onConfirmed: () => handleServiceUpdate(4, null),
      ));
    }
    if (s == 4) {
      return _wrapBottom(SwipeToConfirm(
        label: 'Swipe to Onsite',
        icon: Icons.location_on,
        backgroundColor: AppColors.primary,
        onConfirmed: () => handleServiceUpdate(5, null),
      ));
    }

    // Status 5 — depends on the workflow Rx (track_status).
    if (s == 5) {
      return Obx(() {
        final wf = serviceController1.workFlow;
        final track = wf.isNotEmpty
            ? parseInt(wf.last['track_status'])
            : trackStatus.value;
        final workId = wf.isNotEmpty ? wf.last['id'] as int? : null;
        final indexid = wf.isNotEmpty ? wf.length - 1 : 0;

        final child = track == 1
            ? Row(
                children: [
                  Expanded(
                    child: ButtonBS(
                      title: 'Return',
                      onPressed: () {
                        _isNextCall = false;
                        handleServiceUpdate(null, workId);
                      },
                      textColor: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: Get.height * 0.055,
                      backgroundColor: Colors.orange,
                      borderRadius: 30,
                      padding: Get.width * 0.001,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ButtonBS(
                      title: 'Next Call',
                      onPressed: () => _pickNextThenEnd(workId),
                      textColor: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: Get.height * 0.055,
                      backgroundColor: Colors.red,
                      borderRadius: 30,
                      padding: Get.width * 0.001,
                    ),
                  ),
                ],
              )
            : SizedBox(
                width: double.infinity,
                child: ButtonBS(
                  title: 'Start Day Activity ${indexid + 1}',
                  onPressed: () => handleServiceUpdate(null, workId),
                  textColor: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: Get.height * 0.055,
                  backgroundColor: Colors.red,
                  borderRadius: 30,
                  padding: Get.width * 0.001,
                ),
              );
        return _wrapBottom(child);
      });
    }

    return const SizedBox.shrink();
  }

  Widget _wrapBottom(Widget child) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
        ),
        child: child,
      ),
    );
  }

  /// Inline form fields shown inside the body (only for status 5 / track==1).
  /// Action buttons live in the bottom action bar.
  Widget buildServiceInputAndButton(status, int? workId, int indexid) {
    final width = MediaQuery.of(context).size.width;
    final int svcStatus = service.serviceStatus ?? -1;

    // Statuses with no form fields - action lives only in the bottom bar.
    if (svcStatus != 5) return const SizedBox.shrink();

    return Column(
            children: [
              if (status == 1)
                Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Is Spare Replaced ?',
                          style: CommonStyles.requestTextStyle(),
                        ),
                        SizedBox(
                          height: 10,
                          child: Switch(
                            value: replaced,
                            onChanged: (bool value) {
                              setState(() {
                                replaced = !replaced;
                              });
                            },
                            activeColor: AppColors.primary,
                            inactiveThumbColor: Colors.red.shade100,
                            activeTrackColor: Color(0xFFEFF1F3),
                            inactiveTrackColor: Color(0xFFEFF1F3),
                          ),
                        )
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 12.0),
                      child: Container(
                        width: Get.width,
                        height: 60,
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: TextField(
                          maxLines: 5,
                          controller: _faultController,
                          style: TextStyle(fontSize: Get.height * 0.02),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: 'Fault',
                            hintStyle: TextStyle(
                              color: AppColors.container,
                              fontSize: Get.height * 0.018,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Container(
                        width: Get.width,
                        height: 60,
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: TextField(
                          maxLines: 5,
                          controller: _activityController,
                          style: TextStyle(fontSize: Get.height * 0.02),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: 'Activity',
                            hintStyle: TextStyle(
                              color: AppColors.container,
                              fontSize: Get.height * 0.018,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Container(
                        width: width,
                        height: 60,
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: TextField(
                          maxLines: 5,
                          controller: _resolutionController,
                          style: TextStyle(fontSize: Get.height * 0.02),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: 'Resolution',
                            hintStyle: TextStyle(
                              color: AppColors.container,
                              fontSize: Get.height * 0.018,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Container(
                        width: width,
                        height: 40,
                        padding: EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: DropdownButton<String>(
                          value: selectedStatusCode,
                          iconEnabledColor: Colors.black,
                          dropdownColor: AppColors.white,
                          items: statusFilters.map((entry) {
                            return DropdownMenuItem<String>(
                              value: entry,
                              child: Text(entry,
                                  style: TextStyle(color: Colors.black)),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            if (newValue != null) {
                              setState(() {
                                selectedStatusCode = newValue;
                              });
                            }
                          },
                          hint: Text(
                            'Select Status',
                            style: TextStyle(color: Colors.black),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Container(
                  width: Get.width,
                  height: Get.height * 0.1,
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: TextField(
                    maxLines: 5,
                    controller: status == 1 ? _endController : _startController,
                    style: TextStyle(fontSize: Get.height * 0.02),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: status == 1
                          ? 'response eg: work by clearing the blocks'
                          : 'response eg: initial observations',
                      hintStyle: TextStyle(
                        color: AppColors.container,
                        fontSize: Get.height * 0.018,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
  }

  void handleServiceUpdate(int? enrouteStatus, int? workId) async {
    // final responseText =
    //     trackStatus.value == 1 ? _endController.text : _startController.text;
    // if (responseText == "" || responseText.isEmpty) {
    //   CommonStyles.showSnackbar(
    //       status: false, message: "Action for the service required");
    //   return;
    // }
    final dateTime = DateTime.now();
    final formattedDateTime =
        '${dateTime.year.toString().padLeft(4, '0')}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} '
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';

    LoadingOverlay.show('Fetching Location');
    await getCurrentLocation();
    Map<String, dynamic>? body;

    if (location != null && address != null) {
      int status = service.serviceStatus ?? 0; //status is 4

      // Onsite → use updateService endpoint to move service to In Progress (5).
      if (enrouteStatus == 5) {
        final onsiteBody = {
          'id': service.serviceRequestId,
          'service_id': service.serviceRequestId,
          'service_status': 5,
          'action': 'Onsite',
          'onsite_date_time': formattedDateTime,
          'onsite_location': location,
          'onsite_address': address,
          'customerId': service.customerId,
        };
        try {
          LoadingOverlay.show('Updating to Onsite');
          final response =
              await serviceController1.updateServiceRequest(context, onsiteBody);
          LoadingOverlay.hide();
          final success = response['success'] == true;
          if (success && mounted) Get.back();
          CommonStyles.showSnackbar(
            status: success,
            message: response['message']?.toString() ??
                (success ? 'Onsite updated' : 'Something went wrong'),
          );
          serviceController.engineerServiceList(context);
        } catch (_) {
          LoadingOverlay.hide();
          CommonStyles.showSnackbar(
              status: false, message: 'Something went wrong');
        }
        return;
      }

      if (enrouteStatus == 4) {
        body = {
          "service_id": widget.data["serviceRequestId"],
          "enroute_date_time": formattedDateTime,
          "enroute_location": location,
          "enroute_address": address,
          'updateStatus': status,
        };
      } else{
        if (trackStatus.value == 1) {
          // End service
          body = {
            "workId": workId,

            "service_id": widget.data["serviceRequestId"],
            "end_date_time": formattedDateTime,
            "end_location": location,
            "end_address": address,
            "action": _endController.text,
            "day": serviceController1.workFlow.length,
            "fault": _faultController.text,
            "activity": _activityController.text,
            "resolution": _resolutionController.text,
            "equ_status": selectedStatusCode,
            "spare_replaced": replaced == true ? 'Yes' : 'No',
            if (_pendingNextService != null)
              "next_service_id":
                  _pendingNextService!['serviceRequestId'],
          };
        } else {
          // Start service
          body = {
            "workId": workId,
            "service_id": widget.data["serviceRequestId"],
            "start_date_time": formattedDateTime,
            "start_location": location,
            "start_address": address,
            "issue": _startController.text,
            "day": serviceController1.workFlow.length + 1,
            'updateStatus': status,
          };
        }
      }

      if (body.isNotEmpty) {
        print(body);
        try {
          serviceController.isLoading3.value == true;
          LoadingOverlay.show('Updating your Acceptance');
          String type = trackStatus.value == 1 ? 'end' : 'start';
          final response =
              await serviceController.PostWorkFlow(context, body, type);
          if (response.isNotEmpty) {
            if (response['success'] == true) {
              serviceController.isLoading3.value == false;
              LoadingOverlay.hide();
              final wasNextCall = _isNextCall;
              final nextSvc = _pendingNextService;
              _isNextCall = false;
              _pendingNextService = null;
              Get.back();
              CommonStyles.showSnackbar(
                  status: response['success'], message: response['message']);
              if (wasNextCall && nextSvc != null) {
                // Next Call: backend already handled the transition via
                // engineer_start (next_service_id). Open the next service
                // without any further API calls.
                Get.to(() => EngineerViewRequest(
                      data: nextSvc,
                      engineerStatus: widget.engineerStatus,
                      custid: widget.custid,
                      fromNextCall: true,
                    ));
              } else if (mounted) {
                await serviceController.engineerServiceList(context);
              }
            } else {
              Get.back();

              CommonStyles.showSnackbar(
                  status: response['success'],
                  message: response['message'] ?? "Something went wrong");
              serviceController.isLoading3.value == false;
              LoadingOverlay.hide();
            }
          } else {
            Get.back();

            CommonStyles.showSnackbar(
                status: false, message: "Something went wrong");
            serviceController.isLoading3.value == false;
            LoadingOverlay.hide();
          }
        } catch (e) {
          Get.back();

          CommonStyles.showSnackbar(
              status: false, message: "Something went wrong");
          serviceController.isLoading3.value == false;
          LoadingOverlay.hide();
          serviceController.isLoading3.value == false;
          LoadingOverlay.hide();
        }
      } else {
        Get.snackbar(
          "Error", "",
          snackPosition: SnackPosition.BOTTOM,
          // ✅ Display at the bottom
          backgroundColor: AppColors.white,
          // ✅ Success (green) or error color
          colorText: Colors.black,
          borderColor: Colors.red,
          borderWidth: 1.5,
          duration: Duration(seconds: 3),
          // ✅ Auto-dismiss after 3 seconds
          icon: Icon(
            Icons.error, // ✅ Tick icon for success, error icon otherwise
            color: Colors.green.shade900,
          ),
          snackStyle: SnackStyle.FLOATING,
          // ✅ Floating style snackbar
          titleText: Text(
            "Error",
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87),
          ),
          messageText: Text(
            'Failed to fetch location',
            style: TextStyle(fontSize: 14, color: Colors.black87),
          ),
        );
      }
// Refresh workflow list
    }
  }

  Widget rejectedWidget() {
    var matchedEngineer = service.engineers.firstWhere(
        (engineer) => engineer['id'] == widget.custid,
        orElse: () => null);

    String? reasonRej = matchedEngineer?['reason'];

    debugPrint('matchedEngineer: $matchedEngineer');
    debugPrint('Decline reason: $reasonRej');
    debugPrint('user: ${widget.custid}');
    debugPrint('Decline reason: $reasonRej');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.topLeft,
          child: Text(
            "Decline Job",
            style: CommonStyles.requestTextStyle(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Text(
            ('🔴$reasonRej' ?? '- -'),
            overflow: TextOverflow.ellipsis,
            maxLines: 5,
          ),
        ),
      ],
    );
  }

  static Widget trackWidget() {
    return Column(
      children: [Text('Please wait while taking location')],
    );
  }

  // Widget workflow(){
  //   final  height = MediaQuery.of(context).size.height;
  //   return
  // }
  Widget _buildApproveRejectButtons() {
    return Padding(
      padding: const EdgeInsets.only(top: 16.0),
      child: Row(
        children: [
          Expanded(
            child: ButtonBS(
              title: 'Reject',
              onPressed: _rejectFlow,
              textColor: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: Get.height * 0.055,
              backgroundColor: AppColors.primary,
              borderRadius: 30,
              padding: Get.width * 0.001,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ButtonBS(
              title: 'Approve',
              onPressed: _approveService,
              textColor: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: Get.height * 0.055,
              backgroundColor: Colors.green,
              borderRadius: 30,
              padding: Get.width * 0.001,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _approveService() async {
    final body = {
      'id': service.serviceRequestId,
      'service_status': 2,
      'action': 'Engineer Approved',
      'customerId': service.customerId,
      'engineer_status': 2,
    };
    try {
      LoadingOverlay.show('Approving service');
      final response =
          await serviceController1.updateServiceRequest(context, body);
      LoadingOverlay.hide();
      if (!mounted) return;
      final success = response['success'] == true;
      if (success) Get.back();
      CommonStyles.showSnackbar(
        status: success,
        message: response['message']?.toString() ??
            (success ? 'Service approved' : 'Something went wrong'),
      );
      serviceController.engineerServiceList(context);
    } catch (_) {
      LoadingOverlay.hide();
      CommonStyles.showSnackbar(
          status: false, message: 'Something went wrong');
    }
  }

  Future<void> _rejectFlow() async {
    final reasonController = TextEditingController();
    final errorText = ''.obs;

    final reason = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text('Reject Service',
            style: GoogleFonts.roboto(
                fontSize: 15, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Please enter the reason for rejecting this service.',
              style:
                  GoogleFonts.roboto(fontSize: 12, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonController,
              minLines: 2,
              maxLines: 4,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Reason for rejecting',
                isDense: true,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
            Obx(() => errorText.value.isEmpty
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(errorText.value,
                        style: TextStyle(
                            color: AppColors.primary, fontSize: 12)),
                  )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              final v = reasonController.text.trim();
              if (v.isEmpty) {
                errorText.value = 'Reason is required';
                return;
              }
              Navigator.of(context).pop(v);
            },
            child:
                const Text('Confirm', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (reason == null) return;

    final body = {
      'id': service.serviceRequestId,
      'service_status': 3,
      'action': 'Engineer Rejected',
      'customerId': service.customerId,
      'engineer_status': 3,
      'reason': reason,
    };
    try {
      LoadingOverlay.show('Rejecting service');
      final response =
          await serviceController1.updateServiceRequest(context, body);
      LoadingOverlay.hide();
      if (!mounted) return;
      final success = response['success'] == true;
      if (success) Get.back();
      CommonStyles.showSnackbar(
        status: success,
        message: response['message']?.toString() ??
            (success ? 'Service rejected' : 'Something went wrong'),
      );
      serviceController.engineerServiceList(context);
    } catch (_) {
      LoadingOverlay.hide();
      CommonStyles.showSnackbar(
          status: false, message: 'Something went wrong');
    }
  }

  Future<void> _pickNextThenEnd(int? workId) async {
    await serviceController.engineerServiceList(context);
    if (!mounted) return;

    final allServices = serviceController.filteredList
        .where((e) => e['serviceRequestId'] != service.serviceRequestId)
        .toList();

    if (allServices.isEmpty) {
      CommonStyles.showSnackbar(
          status: false, message: 'No other services available.');
      return;
    }

    final picked = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(builder: (sheetCtx, setSheetState) {
          String query = '';
          // Filter chips: enroute-ready (default), in-progress, all.
          int filter = 0; // 0=Enroute, 1=In Progress, 2=All
          final searchCtl = TextEditingController();

          return StatefulBuilder(builder: (innerCtx, setInner) {
            List<dynamic> visible = allServices.where((e) {
              final st = e['service_status'];
              if (filter == 0 && !(st == 2 || st == 11)) return false;
              if (filter == 1 && st != 5) return false;
              if (query.isEmpty) return true;
              final hay = ('${e['equipment_name'] ?? ''} '
                      '${e['service_no_prefix'] ?? ''} '
                      '${e['request_by'] ?? ''} '
                      '${e['request_mobile'] ?? ''}')
                  .toLowerCase();
              return hay.contains(query.toLowerCase());
            }).toList();

            return Container(
              constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(innerCtx).size.height * 0.8),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(22),
                  topRight: Radius.circular(22),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      height: 3,
                      width: 80,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Select Next Service',
                    style: GoogleFonts.roboto(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  // Search field
                  Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search,
                            size: 18, color: Colors.grey.shade600),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: searchCtl,
                            onChanged: (v) =>
                                setInner(() => query = v.trim()),
                            style: GoogleFonts.roboto(fontSize: 13),
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isCollapsed: true,
                              hintText: 'Search',
                            ),
                          ),
                        ),
                        if (query.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              searchCtl.clear();
                              setInner(() => query = '');
                            },
                            child: Icon(Icons.close,
                                size: 16, color: Colors.grey.shade600),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Filter chips
                  Row(
                    children: [
                      _filterChip('En route', filter == 0,
                          () => setInner(() => filter = 0)),
                      const SizedBox(width: 6),
                      _filterChip('In Progress', filter == 1,
                          () => setInner(() => filter = 1)),
                      const SizedBox(width: 6),
                      _filterChip('All', filter == 2,
                          () => setInner(() => filter = 2)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Flexible(
                    child: visible.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: Text(
                                'No services match.',
                                style: GoogleFonts.roboto(
                                    color: Colors.grey.shade600),
                              ),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: visible.length,
                            separatorBuilder: (_, __) => Divider(
                                color: Colors.grey.shade200, height: 1),
                            itemBuilder: (_, i) {
                              final s = Map<String, dynamic>.from(
                                  visible[i] as Map);
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  '${s['equipment_name'] ?? '--'}',
                                  style: GoogleFonts.roboto(
                                      fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  '${s['service_no_prefix'] ?? '--'} • '
                                  '${s['request_by'] ?? '--'}',
                                  style: GoogleFonts.roboto(
                                      fontSize: 12,
                                      color: Colors.grey.shade700),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.primary.withOpacity(0.1),
                                    borderRadius:
                                        BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Pick',
                                    style: GoogleFonts.roboto(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                onTap: () =>
                                    Navigator.of(sheetCtx).pop(s),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          });
        });
      },
    );

    if (picked == null) return;
    _pendingNextService = picked;
    _isNextCall = true;
    handleServiceUpdate(null, workId);
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: GoogleFonts.roboto(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }


  Widget close() {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    return Column(
      children: [
        SizedBox(
          height: height * 0.01,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11.0),
          child: Center(
            child: Text(
              "OTP Verification",
              style: GoogleFonts.roboto(
                fontSize: 15,
                color: Colors.black,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        (_showOtpTextField)
            ? Container(
                width: width,
                height: height * 0.08,
                padding: EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: TextField(
                  controller: _remarksController,
                  style: TextStyle(
                    fontSize: height * 0.02,
                    color: Colors.black,
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'response eg: due the network issue',
                    hintStyle: TextStyle(
                      color: AppColors.container,
                      fontSize: Get.height * 0.018,
                      fontWeight: FontWeight.w500,
                    ),
                    //  padding: EdgeInsets.all(12),
                  ),
                ),
              )
            : Padding(
                padding: EdgeInsets.symmetric(
                    vertical: height * 0.008, horizontal: width * 0.02),
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  // height: height * 0.06,
                  //  width: width * 0.85,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (index) {
                      return Container(
                        width: width * 0.13,
                        height: width * 0.13,
                        margin: EdgeInsets.symmetric(horizontal: width * 0.02),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle, // Ensures a circular shape
                          color: Colors.grey.shade300,
                          border:
                              Border.all(color: Colors.grey.shade400, width: 1),
                        ),
                        alignment: Alignment.center,
                        child: TextField(
                          controller: otpControllers[index],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          maxLength: 1,
                          style: GoogleFonts.urbanist(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.black),
                          decoration: InputDecoration(
                              counterText: "", // Hides 0/1 character count
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.all(2)),
                          onChanged: (value) {
                            if (value.isNotEmpty && index < 4) {
                              String updateotp = otpControllers
                                  .map((controller) => controller.text)
                                  .join();
                              otp = updateotp;
                              FocusScope.of(context)
                                  .nextFocus(); // Auto move to next field
                            }
                          },
                        ),
                      );
                    }),
                  ),
                ),
              ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _canResend
                ? Text(
                    " $_secondsRemaining sec",
                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                  )
                : TextButton(
                    onPressed: () {
                      if (service.customerId != null) {
                        List<dynamic> customerIdList =
                            jsonDecode(service.customerId!);
                        if (customerIdList.isNotEmpty) {
                          int? id = int.tryParse(customerIdList[0].toString());
                          if (id != null) {
                            serviceController.getverificatiobOtp(
                              context,
                              id,
                              service.serviceRequestId ?? 0,
                            );
                            _startCountdown();
                          }
                        }
                      }
                    },
                    child: Text(
                      "SEND OTP",
                      style: GoogleFonts.roboto(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold),
                    )),
            TextButton(
              onPressed: () {
                setState(() {
                  _showOtpTextField = !_showOtpTextField;
                });
              },
              child: Text(
                _showOtpTextField ? " OTP Received !" : "OTP not received?",
                style: TextStyle(
                  color: Colors.blueAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        if (_showOtpTextField) Text('Escalation to Manager For Closing'),
        Container(
          height: 90,
          decoration: const BoxDecoration(
            color: Colors.white,
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0.0),
              child: ButtonBS(
                title: 'Close Service',
                textColor: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                width: width * 0.8,
                height: height * 0.055,
                // width: width * 0.39,
                // height: height * 0.04,
                padding: 5.0,
                backgroundColor: AppColors.primary,
                borderRadius: 25,
                // suffixIcon: Icons.arrow_forward_ios,
                // suffixIconColor: Colors.white,
                // suffixIconSize: 18,
                // prefixIconSize: 0,
                // separateSuffixIcon: 5,
                onPressed: () async {
                  if (_showOtpTextField) {
                    otp = "";
                    otpControllers.clear();
                  } else {
                    _remarksController.clear();
                  }
                  final body = {
                    'id': service.serviceRequestId,
                    'feedback': _remarksController.text,
                    'generated_code': otp,
                    'service_status': _showOtpTextField ? 10 : 9,
                    "action": _showOtpTextField ? "Escalate to close" : "Close",
                    "customerId": service.customerId,
                  };
                  print(body);
                  try {
                    serviceController.isLoading3.value == true;
                    LoadingOverlay.show('Generating satisfaction code');
                    final response =
                        await serviceController1.updateServiceRequest(
                      context,
                      body,
                    );
                    if (response.isNotEmpty) {
                      if (response['success'] == true) {
                        serviceController.isLoading3.value == false;
                        LoadingOverlay.hide();
                        Get.back();
                        CommonStyles.showSnackbar(
                            status: response['success'],
                            message: response['message']);
                        // serviceController.serviceList(context);
                        serviceController.engineerServiceList(context);
                      } else {
                        Get.back();

                        CommonStyles.showSnackbar(
                            status: response['success'],
                            message:
                                response['message'] ?? "Something went wrong");
                        serviceController.isLoading3.value == false;
                        LoadingOverlay.hide();
                      }
                    } else {
                      Get.back();

                      CommonStyles.showSnackbar(
                          status: false, message: "Something went wrong");
                      serviceController.isLoading3.value == false;
                      LoadingOverlay.hide();
                    }
                  } catch (e) {
                    Get.back();

                    CommonStyles.showSnackbar(
                        status: false, message: "Something went wrong");
                    serviceController.isLoading3.value == false;
                    LoadingOverlay.hide();
                    serviceController.isLoading3.value == false;
                    LoadingOverlay.hide();
                  }
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget enquiryResponse() {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;
    return Column(
      children: [
        SizedBox(
          height: height * 0.01,
        ),
        Container(
          width: width,
          height: height * 0.15,
          padding: EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(25),
          ),
          child: TextField(
            controller: _remarksController,
            style: TextStyle(
              fontSize: height * 0.02,
              color: Colors.black,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: 'Response',
              hintStyle: TextStyle(
                color: AppColors.container,
                fontSize: Get.height * 0.018,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
        Container(
          height: 90,
          decoration: const BoxDecoration(
            color: Colors.white,
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0.0),
              child: ButtonBS(
                title: 'Submit',
                textColor: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                width: width * 0.8,
                height: height * 0.055,
                padding: 5.0,
                backgroundColor: AppColors.primary,
                borderRadius: 25,
                onPressed: () async {
                  Navigator.pop(context);
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget details() {
    final height = MediaQuery.of(context).size.height;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Equipment Name',
              style: CommonStyles.requestTextStyle(),
            ),
            Text((service.equipmentName ?? '- -').toString() ?? '- -'),
          ],
        ),

        // const SizedBox(height: 10),

        // buildRow('Spare Usage', service.spareUsage.toString()),

        // SizedBox(height: height * 0.009),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Service Type',
              style: CommonStyles.requestTextStyle(),
            ),
            Text(getServiceText(service.serviceType ?? 0)),
            // Text(((service.serviceType == 1)
            //     ? "Book a Service"
            //     : (service.serviceType == 2)
            //     ? "PMS"
            //     : "Enquiry")),
          ],
        ),
        // SizedBox(height: height * 0.009),

        // "book_type": "3",
        // "book_field": "some modules are not working",
        //
        // "enquiry_type": null,
        // "enquiry_field": null,

        // SizedBox(height: height * 0.009),
        if (service.serviceType != 3)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Service Date',
                style: CommonStyles.requestTextStyle(),
              ),
              Text((service.serviceDate ?? '- -').toString() ?? '- -'),
            ],
          ),
        if (service.priority != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Priority',
                  style: CommonStyles.requestTextStyle(),
                ),
                Text(
                  service.priority ?? '--',
                  textAlign: TextAlign.end,
                ),
              ],
            ),
          ),
        (service.requestBy != null)
            ? Column(
                children: [
                  Center(
                    child: Text(
                      "Customer Details",
                      style: GoogleFonts.roboto(
                        fontSize: 15,
                        color: Colors.black,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Name',
                        style: CommonStyles.requestTextStyle(),
                      ),
                      Text((service.requestBy) ?? '--'
                          //   widget.data['customer_name'] != null
                          // ? widget.data['customer_name'].toString()
                          // :  widget.data['customer_name'] != null
                          // ? widget.data['enginner_name']
                          // : '- -',
                          )
                    ],
                  ),
                  SizedBox(
                    height: 10,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Contact',
                        style: CommonStyles.requestTextStyle(),
                      ),
                      Text(
                        ((service.requestMobile ?? '- -')),
                      )
                    ],
                  ),
                  SizedBox(
                    height: 10,
                  ),
                ],
              )
            : SizedBox.shrink(),

        if (service.serviceType == 1)
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Book For',
                    style: CommonStyles.requestTextStyle(),
                  ),
                  Expanded(
                    child: Text(
                      service.bookType == "1"
                          ? 'Breakdown'
                          : service.bookType == "2"
                              ? 'Functional Issue'
                              : 'Others',
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
              if (service.bookField != null)
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.circle,
                        size: 9,
                        color: Colors.red,
                      ),
                      Text(
                        '  ${service.bookField}',
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 5,
                      ),
                    ],
                  ),
                ),
              (widget.engineerStatus == 2)
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Service Status',
                          style: CommonStyles.requestTextStyle(),
                        ),
                        Text(
                          getStatusText(service.serviceStatus ?? 0, null),
                          style: TextStyle(
                              color:
                                  getStatusColor(service.serviceStatus ?? 0),
                              fontSize: 15),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Status',
                          style: CommonStyles.requestTextStyle(),
                        ),
                        Text(
                          widget.engineerStatus == 0 ? 'Pending' : 'Rejected',
                          style: TextStyle(color: Colors.red, fontSize: 15),
                        ),
                      ],
                    )
            ],
          ),
        if (service.serviceType == 3)
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Enquiry On',
                    style: CommonStyles.requestTextStyle(),
                  ),
                  Text(
                    service.enquiryType == '1'
                        ? 'Demonstration'
                        : service.enquiryType == '2'
                            ? 'Quotation'
                            : 'Product Info',
                    textAlign: TextAlign.end,
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Hospital',
                    style: CommonStyles.requestTextStyle(),
                  ),
                  Text(service.hospital ?? '--'),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Department',
                    style: CommonStyles.requestTextStyle(),
                  ),
                  Text(service.department ?? '--'),
                ],
              ),
              // Row(
              //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //   children: [
              //     Text(
              //       'Product',
              //       style: CommonStyles.requestTextStyle(),
              //     ),
              //     Flexible(
              //       child: Text(
              //         service.product ?? '--',
              //         overflow: TextOverflow.ellipsis,
              //         maxLines: 1,
              //         textAlign: TextAlign.right,
              //       ),
              //     ),
              //   ],
              // ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Product                 ',
                    style: CommonStyles.requestTextStyle(),
                  ),
                  Flexible(
                      child: Text(
                    service.product ?? '--',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  )),
                ],
              ),
              Align(
                alignment: Alignment.topLeft,
                child: Text(
                  'Remarks : ${service.remarks ?? '- -'}',
                  //  widget.data["service_type"] == 3 ? 'Query' : "Remarks",
                  style: CommonStyles.requestTextStyle(),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 5,
                ),
              ),
              if (service.enquiryField != null)
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.circle,
                            size: 9,
                            color: Colors.red,
                          ),
                          Text(
                            service.enquiryField ?? '--',
                            textAlign: TextAlign.end,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 5,
                          ),
                        ],
                      ),
                    )
                  ],
                ),
            ],
          ),
        SizedBox(
          height: 5,
        ),

        Center(
          child: Text(
            "Equipment Details",
            style: GoogleFonts.roboto(
              fontSize: 15,
              color: Colors.black,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),

        buildRow('Model', service.model),

        buildRow('Serial No', service.serialNo),
        // buildRow('Installation Date', service.dateOfInstallation),
        buildRow('Region', service.region),
        buildRow('Warranty Expiry', service.expiryOfWarranty),
        buildRow('Contract Type', service.typeOfContract),
        buildRow('Contract End Date', service.contractEndDate),
        if (service.warrantyStatus == 1)
          Align(
            alignment: Alignment.bottomRight,
            child: Text(
              'Under Warranty ',
              style: CommonStyles.requestTextStyle(color: AppColors.primary),
            ),
          ),

        if (service.warrantyStatus == 0 &&
            service.contractStatus == 1)
          Align(
            alignment: Alignment.bottomRight,
            child: Text(
              'Under Contract ',
              style: CommonStyles.requestTextStyle(color: AppColors.primary),
            ),
          ),
        SizedBox(
          height: 10,
        ),

        // Align(
        //   alignment: Alignment.topLeft,
        //   child: Text(
        //     'Remarks : ${service.remarks ?? '- -'}',
        //     //  widget.data["service_type"] == 3 ? 'Query' : "Remarks",
        //     style: CommonStyles.requestTextStyle(),
        //     overflow: TextOverflow.ellipsis,
        //     maxLines: 5,
        //   ),
        // ),
      ],
    );
  }

  Widget engineerDetails() {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Column(
      children: [
        Center(
          child: Text(
            "Engineer Details",
            style: GoogleFonts.roboto(
              fontSize: 15,
              color: Colors.black,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (service.engineers.isNotEmpty)
          ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: service.engineers.length,
              itemBuilder: (context, index) {
                final product = service.engineers[index];
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            product['name'].toString().length > 16
                                ? product['name'].toString().substring(0, 16) +
                                    '...'
                                : product['name'].toString(),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                          Text(product['mobile'] ?? '0000000000'),
                          Text(product['status'] == 3
                              ? 'Rej'
                              : product['status'] == 2
                                  ? 'App'
                                  : '--')
                        ],
                      ),
                    )
                  ],
                );
              }),
        // if ([0].contains(widget.engineerStatus))
        //   Column(
        //     children: [
        //       // SizedBox(
        //       //   height: height * 0.05,
        //       // ),
        //       Obx(() => (rejected.value)
        //           ? Column(
        //               children: [
        //                 Container(
        //                   width: width,
        //                   height: height * 0.15,
        //                   padding: EdgeInsets.symmetric(horizontal: 10),
        //                   decoration: BoxDecoration(
        //                     border: Border.all(color: Colors.grey),
        //                     borderRadius: BorderRadius.circular(25),
        //                   ),
        //                   child: TextField(
        //                     maxLines: 5,
        //                     controller: _remarksController,
        //                     style: TextStyle(
        //                       fontSize: height * 0.02,
        //                       color: Colors.black,
        //                     ),
        //                     decoration: InputDecoration(
        //                       border: InputBorder.none,
        //                       hintText: 'Response',
        //                       hintStyle: TextStyle(
        //                         color: AppColors.container,
        //                         fontSize: Get.height * 0.018,
        //                         fontWeight: FontWeight.w500,
        //                       ),
        //                     ),
        //                   ),
        //                 ),
        //                 Container(
        //                   height: 90,
        //                   decoration: const BoxDecoration(
        //                     color: Colors.white,
        //                   ),
        //                   child: Center(
        //                     child: Padding(
        //                       padding:
        //                           const EdgeInsets.symmetric(horizontal: 0.0),
        //                       child: ButtonBS(
        //                         title: 'Decline',
        //                         textColor: Colors.white,
        //                         fontSize: 16,
        //                         fontWeight: FontWeight.w600,
        //                         width: width * 0.8,
        //                         height: height * 0.055,
        //                         padding: 5.0,
        //                         backgroundColor: AppColors.primary,
        //                         borderRadius: 25,
        //                         onPressed: () async {
        //                           final body = {
        //                             'id': service.serviceRequestId,
        //                             'reason': _remarksController.text,
        //                             'service_status': 3,
        //                             "action": "Declined",
        //                             "customerId": service.customerId
        //                           };
        //                           print(body);
        //                           try {
        //                             serviceController.isLoading3.value == true;
        //                             LoadingOverlay.show(
        //                                 'Updating your Decline');
        //                             final response = await serviceController
        //                                 .updateEngineerServiceRequest(
        //                               context,
        //                               body,
        //                             );
        //                             if (response.isNotEmpty) {
        //                               if (response['success'] == true) {
        //                                 serviceController.isLoading3.value ==
        //                                     false;
        //                                 LoadingOverlay.hide();
        //                                 Get.back();
        //                                 CommonStyles.showSnackbar(
        //                                     status: response['success'],
        //                                     message: response['message']);
        //                                 serviceController
        //                                     .engineerServiceList(context);
        //                               } else {
        //                                 Get.back();
        //
        //                                 CommonStyles.showSnackbar(
        //                                     status: response['success'],
        //                                     message: response['message'] ??
        //                                         "Something went wrong");
        //                                 serviceController.isLoading3.value ==
        //                                     false;
        //                                 LoadingOverlay.hide();
        //                               }
        //                             } else {
        //                               Get.back();
        //
        //                               CommonStyles.showSnackbar(
        //                                   status: false,
        //                                   message: "Something went wrong");
        //                               serviceController.isLoading3.value ==
        //                                   false;
        //                               LoadingOverlay.hide();
        //                             }
        //                           } catch (e) {
        //                             Get.back();
        //
        //                             CommonStyles.showSnackbar(
        //                                 status: false,
        //                                 message: "Something went wrong");
        //                             serviceController.isLoading3.value == false;
        //                             LoadingOverlay.hide();
        //                             serviceController.isLoading3.value == false;
        //                             LoadingOverlay.hide();
        //                           }
        //                         },
        //                       ),
        //                     ),
        //                   ),
        //                 ),
        //               ],
        //             )
        //           : Row(
        //               mainAxisAlignment: MainAxisAlignment.spaceAround,
        //               children: [
        //                 ButtonBS(
        //                   title: 'Acknowledge',
        //                   textColor: Colors.white,
        //                   fontSize: 15,
        //                   fontWeight: FontWeight.w600,
        //                   width: width * 0.4,
        //                   height: height * 0.048,
        //                   // width: width * 0.39,
        //                   // height: height * 0.04,
        //                   padding: width * 0.001,
        //                   backgroundColor: Colors.green,
        //                   borderRadius: 30,
        //                   // suffixIcon: Icons.arrow_forward_ios,
        //                   // suffixIconColor: Colors.white,
        //                   // suffixIconSize: 18,
        //                   // prefixIconSize: 0,
        //                   // separateSuffixIcon: 5,
        //                   onPressed: () async {
        //                     final body = {
        //                       'id': service.serviceRequestId,
        //                       'service_status': 2,
        //                       "action": "Acknowledge",
        //                       "customerId": service.customerId
        //                     };
        //                     print(body);
        //                     try {
        //                       serviceController.isLoading3.value == true;
        //                       LoadingOverlay.show('Updating your Acceptance');
        //                       final response = await serviceController
        //                           .updateEngineerServiceRequest(
        //                         context,
        //                         body,
        //                       );
        //                       if (response.isNotEmpty) {
        //                         if (response['success'] == true) {
        //                           serviceController.isLoading3.value == false;
        //                           LoadingOverlay.hide();
        //                           Get.back();
        //                           CommonStyles.showSnackbar(
        //                               status: response['success'],
        //                               message: response['message']);
        //                           serviceController
        //                               .engineerServiceList(context);
        //                         } else {
        //                           Get.back();
        //
        //                           CommonStyles.showSnackbar(
        //                               status: response['success'],
        //                               message: response['message'] ??
        //                                   "Something went wrong");
        //                           serviceController.isLoading3.value == false;
        //                           LoadingOverlay.hide();
        //                         }
        //                       } else {
        //                         Get.back();
        //
        //                         CommonStyles.showSnackbar(
        //                             status: false,
        //                             message: "Something went wrong");
        //                         serviceController.isLoading3.value == false;
        //                         LoadingOverlay.hide();
        //                       }
        //                     } catch (e) {
        //                       Get.back();
        //
        //                       CommonStyles.showSnackbar(
        //                           status: false,
        //                           message: "Something went wrong");
        //                       serviceController.isLoading3.value == false;
        //                       LoadingOverlay.hide();
        //                       serviceController.isLoading3.value == false;
        //                       LoadingOverlay.hide();
        //                     }
        //                   },
        //                 ),
        //                 SizedBox(
        //                   width: 5,
        //                 ),
        //                 ButtonBS(
        //                     title: 'Decline',
        //                     textColor: Colors.white,
        //                     fontSize: 15,
        //                     fontWeight: FontWeight.w600,
        //                     width: width * 0.38,
        //                     height: height * 0.048,
        //                     // width: width * 0.39,
        //                     // height: height * 0.04,
        //                     padding: width * 0.001,
        //                     backgroundColor: AppColors.primary,
        //                     borderRadius: 30,
        //                     // suffixIcon: Icons.arrow_forward_ios,
        //                     // suffixIconColor: Colors.white,
        //                     // suffixIconSize: 18,
        //                     // prefixIconSize: 0,
        //                     // separateSuffixIcon: 5,
        //                     onPressed: () => {
        //                           rejected.value = true,
        //                         }),
        //               ],
        //             )),
        //     ],
        //   ),
      ],
    );
  }
}
