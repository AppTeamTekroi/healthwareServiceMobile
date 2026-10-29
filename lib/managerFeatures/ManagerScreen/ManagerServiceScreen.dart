import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../Login/loginScreen.dart';
import '../../Login/login_controller.dart';
import '../../enginnerFeatures/Engcontroller/enginnerSpare_controlller.dart';
import '../../customerFeatures/controller/service_controller.dart';
import '../../customerFeatures/equipmentWidget/notificationWidget.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/CommonBackground.dart';
import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/headers.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../ui/widgets/ServiceTicketCard.dart';
import '../../ui/widgets/richtext.dart';
import 'package:get/get.dart';

import '../ManagerController/managerService_controller.dart';
import 'EngineerAssignSheet.dart';
import 'ServiceDetailScreen.dart';
import 'ServiceMilestoneSheet.dart';

class ManagerServicescreen extends StatefulWidget {
  const ManagerServicescreen({super.key});

  @override
  State<ManagerServicescreen> createState() => _ManagerServicescreenState();
}

class _ManagerServicescreenState extends State<ManagerServicescreen> {
  ManagerServiceController serviceController =
      Get.put(ManagerServiceController());
  ServiceController serviceController1 = Get.put(ServiceController());
  EnginnerSpareController spareController = Get.put(EnginnerSpareController());

  LoginController lc = Get.put(LoginController());

  int? selectedStatusTab;
  bool _dialogShown = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Map<int, String> statusFilters = {
    0: "Pending",
    1: "Assigned",
    2: "Reject",
    3: "En route",
    4: "Working",
    5: "Closed",
    6: "All Services"
  };
  int? selectedStatusCode;

  void showBottomSheetWidget(BuildContext context, Widget childWidget) {
    showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      builder: (context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: childWidget,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // Data is prefetched globally in ManagerBottomNav._prefetch.
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: AppColors.hwBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 42,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.hwSlate200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search,
                              size: 18, color: AppColors.hwSlate400),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (v) =>
                                  setState(() => _searchQuery = v.trim()),
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppColors.hwSlate900,
                              ),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                isCollapsed: true,
                                hintText: 'Search tickets',
                                hintStyle: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: AppColors.hwSlate400,
                                ),
                              ),
                            ),
                          ),
                          if (_searchQuery.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              child: Icon(Icons.close,
                                  size: 16, color: AppColors.hwSlate400),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.hwSlate200),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: selectedStatusCode,
                        iconEnabledColor: AppColors.hwSlate400,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.hwSlate,
                        ),
                        items: statusFilters.entries.map((entry) {
                          return DropdownMenuItem<int>(
                            value: entry.key,
                            child: Text(entry.value),
                          );
                        }).toList(),
                        onChanged: (int? newValue) {
                          if (newValue != null) {
                            setState(() {
                              selectedStatusCode = newValue;
                            });
                          }
                        },
                        hint: Text(
                          'All Statuses',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: AppColors.hwSlate,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(0.0),
                  child: Obx(() {
                              // Move filteredList OUTSIDE of itemBuilder
                              final q = _searchQuery.toLowerCase();
                              List<Map<String, dynamic>> filteredList =
                                  serviceController.opplist
                                      .cast<Map<String, dynamic>>()
                                      .where((product) {
                                if (q.isNotEmpty) {
                                  final hay = [
                                    product['equipment_name'],
                                    product['service_no_prefix'],
                                    product['request_by'],
                                    product['request_mobile'],
                                    product['remarks'],
                                  ].map((e) => '${e ?? ''}'.toLowerCase()).join(' ');
                                  if (!hay.contains(q)) return false;
                                }
                                int status = product['service_status'];
                                switch (selectedStatusCode) {
                                  case 0:
                                    return status == 0;
                                  case 1:
                                    return status == 1;
                                  case 2:
                                    return status == 3;
                                  case 3:
                                    return status == 4;
                                  case 4:
                                    return status == 5;
                                  case 5:
                                    return status == 9;
                                  case 5:
                                    return true;
                                  default:
                                    return true;
                                }
                              }).toList();

                              return (filteredList.isEmpty ||
                                      serviceController.errorMessage.isNotEmpty)
                                  ? Center(
                                      child: (filteredList.isEmpty)
                                          ? Text(
                                              'No Services found',
                                              style: TextStyle(
                                                  fontSize: 18,
                                                  color: Colors.white),
                                            )
                                          :
                                          //Image.asset(AppImagePaths.empty, width: width * 0.4, height: height*1):

                                          Text(
                                              'Something Went Wrong',
                                              style: TextStyle(
                                                  fontSize: 18,
                                                  color: Colors.white),
                                            ),
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      itemCount: filteredList.length,
                                      itemBuilder: (context, index) {
                                        final product = filteredList[index];

                                        return ServiceTicketCard(
                                          data: product,
                                          footerText: product['createdAt'],
                                          onViewDetails: () async {
                                            if ((product['service_status'] ?? 0) >
                                                3) {
                                              await spareController
                                                  .RequestedSpares(
                                                      context, product['id']);
                                              await serviceController1
                                                  .getWorkflow(
                                                      context, product['id']);
                                            }
                                            Get.to(() => ServiceDetailScreen(
                                                data: product));
                                          },
                                          onMilestone: () async {
                                            await serviceController.actionList(
                                                context, product['id']);
                                            showBottomSheetWidget(
                                              context,
                                              const ServiceMilestoneSheet(),
                                            );
                                          },
                                          onEngineers: () {
                                            showBottomSheetWidget(
                                              context,
                                              EngineerAssignSheet(
                                                  service: product),
                                            );
                                          },
                                        );
                                      },
                                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
