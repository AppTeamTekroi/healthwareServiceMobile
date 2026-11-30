import 'package:flutter/material.dart';
import 'package:flutter_rating_stars/flutter_rating_stars.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/API/URLConst.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/ResponseDialogBox.dart';
import '../../ui/color/appColor.dart';
import '../../ui/commonStatus.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../../managerFeatures/ManagerScreen/ServiceMilestoneSheet.dart';
import '../controller/service_controller.dart';
import 'feedback.dart';
import 'package:intl/intl.dart';

class ViewRequest extends StatefulWidget {
  final bool hold;
  final bool close;
  final dynamic data;
  final String page;
  final bool call;
  const ViewRequest(
      {super.key,
      this.data,
      this.hold = false,
      this.close = false,
      this.page = '',
      this.call = false});

  @override
  State<ViewRequest> createState() => _ViewRequestState();
}

class _ViewRequestState extends State<ViewRequest> {
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    int id = widget.data['serviceRequestId'];
    await serviceController.getWorkflow(context, id);
    //  await serviceController.getfeedback(context, id);

    int status = widget.data['service_status'];
    if (status == 9) {
      await serviceController.getfeedback(context, id);
    }
  }

  TextEditingController _remarksController = TextEditingController();
  ServiceController serviceController = Get.put(ServiceController());

  Future<void> _openMilestones() async {
    final id = widget.data['serviceRequestId'] ?? widget.data['id'];
    final serviceId = id is int ? id : int.tryParse('${id ?? ''}');
    if (serviceId == null) {
      CommonStyles.showSnackbar(
          status: false, message: 'Service id missing');
      return;
    }
    await serviceController.fetchServiceActions(context, serviceId);
    if (!mounted) return;
    showModalBottomSheet(
      useSafeArea: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ServiceMilestoneSheet(
        actions: serviceController.serviceActions,
      ),
    );
  }
  Future<void> _openPdf(String? url) async {
    final resolved = URLConst.resolvePublicUrl(url);
    if (resolved.isEmpty) {
      CommonStyles.showSnackbar(status: false, message: 'PDF not available');
      return;
    }
    final uri = Uri.tryParse(resolved);
    if (uri == null || !uri.hasScheme) {
      CommonStyles.showSnackbar(status: false, message: 'Invalid PDF link');
      return;
    }
    final launched =
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      CommonStyles.showSnackbar(status: false, message: 'Unable to open PDF');
    }
  }

  Widget _pdfButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.roboto(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pdfActions() {
    final servicePdf = widget.data['service_pdf']?.toString();
    final sparesPdf = widget.data['spares_pdf']?.toString();
    final hasService = servicePdf != null && servicePdf.trim().isNotEmpty;
    final hasSpares = sparesPdf != null && sparesPdf.trim().isNotEmpty;
    if (!hasService && !hasSpares) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          if (hasService)
            _pdfButton(
              label: (int.tryParse('${widget.data['service_type']}') ?? 0) == 2
                  ? 'View PMS Report'
                  : 'View Service Report',
              icon: Icons.description_outlined,
              onTap: () => _openPdf(servicePdf),
            ),
          if (hasSpares)
            _pdfButton(
              label: 'View Spares PDF',
              icon: Icons.inventory_2_outlined,
              onTap: () => _openPdf(sparesPdf),
            ),
        ],
      ),
    );
  }

  String formatDateTime(String? timestamp) {
    if (timestamp == null || timestamp.isEmpty) return '--';
    try {
      final dateTime = DateTime.parse(timestamp);
      final formatted = DateFormat('d MMM yyyy h a').format(dateTime);
      return formatted;
    } catch (e) {
      return '--';
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    return Container(
      width: width,
      height: height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(22),
          topRight: Radius.circular(22),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                height: 3,
                width: 80,
                decoration: BoxDecoration(
                  color: Colors.grey,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Center(
                      child: Text(
                        "View Service Request -${widget.data['service_no_prefix']}",
                        style: GoogleFonts.roboto(
                          fontSize: 15,
                          color: Colors.black,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            details(),
            _pdfActions(),
            SizedBox(
              height: height * 0.01,
            ),
            if ([5, 6, 7, 8, 9].contains(widget.data['service_status']))
              workflow(),
            if (widget.data['service_status'] == 9) feedback()
          ]),
        ),
      ),
    );
  }

  Widget workflow() {
    final height = MediaQuery.of(context).size.height;
    return Obx(() {
      final workflow = serviceController.workFlow;
      final firstItem = workflow.isNotEmpty ? workflow.first : {};
      final lastItem = workflow.isNotEmpty ? workflow.last : {};


      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11.0),
            child: Center(
              child: Text(
                "Work Flow",
                style: GoogleFonts.roboto(
                  fontSize: 15,
                  color: Colors.black,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),

          // START
          _buildRow('Service Start', formatDateTime(firstItem['start_date_time'])),

          // END
          _buildRow(
            'Service End',
            widget.data['service_status'] == 9
                ? formatDateTime(lastItem['end_date_time'])
                : '--',
          ),

          // ISSUE
          _buildRow('Issue Noticed', widget.data['remarks'] ?? '--'),

          // ACTION
          _buildRow(
            'Action Taken ',
            widget.data['service_status'] == 9
                ? (lastItem['action'] ?? '--')
                : '--',
          ),
        ],
      );

    });
  }
  Widget _buildRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: CommonStyles.requestTextStyle(color: Colors.black),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: null,
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget feedback() {
    final height = MediaQuery.of(context).size.height;
    return Obx(() {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11.0),
            child: Center(
              child: Text(
                "Feedback",
                style: GoogleFonts.roboto(
                  fontSize: 15,
                  color: Colors.black,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          ListView.builder(
              physics: NeverScrollableScrollPhysics(),
              // controller: _scrollController,
              shrinkWrap: true,

              // controller: _scrollController,
              itemCount: serviceController.feedback.length,
              //+ (equipmentController.isLoadingMore.value ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == serviceController.feedback.length) {
                  return Center(child: CircularProgressIndicator());
                }

                final product = serviceController.feedback[index];
                // int status = product['service_status'];
                // if (![0, 1, 3].contains(status)) {
                // }
                return Padding(
                    padding: EdgeInsets.symmetric(
                        // vertical: h * 0.01
                        ),
                    child: Container(
                      // width: w,
                      height: height * 0.14,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            const BorderRadius.all(Radius.circular(22)),
                        // border: Border.all(
                        //   color: Colors.red,
                        //   // Change this to any color you want
                        //   width: 1.0, // Adjust border width if needed
                        // ),
                      ),

                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Service Rating Stars
                            Row(
                              children: [
                                Text(
                                  "OverAll Service Rating :  ",
                                  style: GoogleFonts.roboto(
                                    fontSize: 16,
                                    color: Colors.black,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),

                            // ⭐ Interactive Rating (optional)
                            RatingStars(
                              value: double.tryParse(
                                      product['service_rating'].toString()) ??
                                  0.0,
                              // onValueChanged: (v) {
                              //   setState(() {
                              //     value = v;
                              //   });
                              // },
                              starBuilder: (index, color) => Icon(
                                Icons.star,
                                color: color,
                                size: 25,
                              ),
                              starCount: 5,
                              starSize: 25,
                              maxValue: 5,
                              starSpacing: 0,
                              maxValueVisibility: false,
                              valueLabelVisibility: false,
                              animationDuration: Duration(milliseconds: 1000),
                              starOffColor: const Color(0xFFCCCCCC),
                              starColor: Color(0xffFEB602),
                            ),
                              ],
                            ),
                            if(product['suggestions'] != null)
                            Padding(
                                padding: const EdgeInsets.only(top: 17.0),
                                child: Row(
                                  children: [
                                    Text(
                                      'Remarks:  ',
                                      style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500),
                                    ),
                                    Flexible(
                                      child: Text(
                                        ' ${product['suggestions'].toString()}',maxLines: 5,overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w400),
                                      ),
                                    ),
                                  ],
                                )),
                          ],
                        ),
                      ),
                    ));
              }),
        ],
      );
    });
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
              style: CommonStyles.requestTextStyle(color: Colors.black),
            ),
            Text((widget.data['equipment'] ?? '- -').toString() ?? '- -'),
          ],
        ),
        SizedBox(height: height * 0.009),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Service Type',
              style: CommonStyles.requestTextStyle(),
            ),
            Text(getServiceText(widget.data['service_type'])),
            // Text(((widget.data['service_type'] == 1)
            //     ? "Book a Service"
            //     : (widget.data['service_type'] == 2)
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

        SizedBox(height: height * 0.009),
        if (widget.data['service_type'] != 3)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Service Date',
                style: CommonStyles.requestTextStyle(),
              ),
              Text((widget.data['service_date'] ?? '- -').toString() ?? '- -'),
            ],
          ),
        SizedBox(
          height: 10,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Status',
              style: CommonStyles.requestTextStyle(),
            ),
            Text(
              getStatusText(widget.data['service_status'],null),
              style: TextStyle(
                  color: getStatusColor(widget.data['service_status']),
                  fontSize: 15),
            ),
          ],
        ),
        SizedBox(
          height: 10,
        ),
        (widget.data['engineer_name'] != null)
            ? Column(
                children: [
                  Center(
                    child: Text(
                      "Engineer Details ",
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
                      Text((widget.data['engineer_name'] ??
                                  widget.data['customer_name']) ??
                              '--'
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
                      Text(((widget.data['engineer_mobile'] ??
                              widget.data['customer_mobile']) ??
                          '- -')),
                    ],
                  ),
                  SizedBox(
                    height: 10,
                  ),
                ],
              )
            : SizedBox.shrink(),

        if (widget.data['service_type'] == 1)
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
                      widget.data['book_type'] == "1"
                          ? 'Breakdown'
                          : widget.data['book_type'] == "2"
                              ? 'Functional Issue'
                              : 'Others',
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
              if (widget.data['book_field'] != null)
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
                        '  ${widget.data['book_field']}',
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 5,
                      ),
                    ],
                  ),
                )
            ],
          ),
        if (widget.data['service_type'] == 3)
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
                    widget.data['enquiry_type'] == '1'
                        ? 'Demonstration'
                        : widget.data['enquiry_type'] == '2'
                            ? 'Quotation'
                            : 'Product Info',
                    textAlign: TextAlign.end,
                  ),
                ],
              ),
              // Row(
              //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //   children: [
              //     Text(
              //       'Hospital',
              //       style: CommonStyles.requestTextStyle(),
              //     ),
              //     Text(widget.data['hospital'] ?? '--'),
              //   ],
              // ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Department',
                    style: CommonStyles.requestTextStyle(),
                  ),
                  Text(widget.data['department'] ?? '--'),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Product                 ',
                    style: CommonStyles.requestTextStyle(),
                  ),
                  Flexible(child: Text(widget.data['product'] ?? '--',maxLines: 2,overflow: TextOverflow.ellipsis,)),
                ],
              ),
              Align(
                alignment: Alignment.topLeft,
                child: Text(
                 // '${widget.data['product'] }Remarks : ${widget.data['remarks'] ?? '- -'}',
                   widget.data["service_type"] == 3 ? 'Enquiry' : "Summary",
                  style: CommonStyles.requestTextStyle(),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 5,
                ),
              ),
              if (widget.data['enquiry_field'] != null)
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
                            widget.data['enquiry_field'] ?? '--',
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
        // Align(
        //   alignment: Alignment.topLeft,
        //   child: Text(
        //     'Remarks : ${widget.data['remarks'] ?? '- -'}',
        //     //  widget.data["service_type"] == 3 ? 'Query' : "Remarks",
        //     style: CommonStyles.requestTextStyle(),
        //     overflow: TextOverflow.ellipsis,
        //     maxLines: 5,
        //   ),
        // ),
      ],
    );
  }
}
