import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/customerFeatures/controller/global_controller.dart';
import 'package:healthware/customerFeatures/controller/service_controller.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../ui/color/appColor.dart';
import '../../ui/Buttons/button.dart';
import '../../ui/ResponseDialogBox.dart';
import '../../ui/loading.dart';
import '../../ui/widgets/CommonWidget.dart';
import '../controller/equipment_controller.dart';

class ServiceRequestWidget extends StatefulWidget {
  final bool fromEquipment;
  final bool editService;
  final dynamic data;
  const ServiceRequestWidget({
    Key? key,
    this.data = '',
    this.editService = false,
    required this.fromEquipment,
  }) : super(key: key);

  @override
  State<ServiceRequestWidget> createState() => _AddAddressWidgetState();
}

class _AddAddressWidgetState extends State<ServiceRequestWidget> {
  var cc;
  // List<String> request_drop = <String>[
  //   'Select Service Type',
  //   'Book a Service',
  //   'PMS',
  //   'Enquiry',
  // ];

  final EquipmentController equipmentController = Get.find<EquipmentController>(); // ✅ Use Get.find()
  ServiceController serviceController = Get.put(ServiceController());

  GlobalController dc = Get.put(GlobalController());
  Map<String, String> request_drop = {
    "1": "Book a Service",
    "2": "PMS",
    "3": "Enquiry",
  };
  void clear() {
    tellusissue = '';
    selectedValue = '';
    enquirydetail = '';
    selectedValue = '';
    _issueController.clear();
    _remarksController.clear();
    _ConsumableController.clear();
    // productCategory = '';
    // hospitalValue = '';
    // productCategory = '';
  }
  void enquiryClear(){
    productCategory = null;
    hospitalValue = null;
    productCategory = null;
  }
  Future<void> _launchURL(url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception("Could not launch $url");
    }
  }
  String? hospitalValue;
  String? productCategory;
  String? departValue;

  String requestType = '1';
  String? tellusissue = '1';

  String? enquirydetail;

  String? selectedValue = '2';
  // String requestType = '1';
  // String tellusissue = '1';
  //
  // String enquirydetail = '2';
  //
  // String? selectedValue = '1';
  var ship_id = ''.obs;
  var contact_id = ''.obs;
  var error = false.obs;
  var errorText = ''.obs;
  final List<String> serviceTypes = ['Low','Medium','High'];
  final TextEditingController _dateController = TextEditingController();

  final TextEditingController _remarksController = TextEditingController();

  final TextEditingController _issueController = TextEditingController();
  final TextEditingController _ConsumableController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _check();
    _dateController.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
    //  _fetch();
  }

  bool isNotToday = false;

  Future<void> _fetch() async {
    await dc.addressList(context);
    await dc.contactList(context);
  }
  // void clear(){
  //   tellusissue = '';
  //   selectedValue = '';
  //   enquirydetail = '';
  //   selectedValue = '';
  //   _issueController.clear();
  //   _remarksController.clear();
  //   _ConsumableController.clear();
  // }
  void _check() {
    if (
        //widget.data['AMC'] == 1 ||
        widget.data['warranty_status'] == 1) {
      print(widget.data['warranty_status']);
      isNotToday = true;
    }
    if (widget.data['service_type'] != null) {
      _dateController.text = widget.data['service_date'] ?? '';
      _remarksController.text = widget.data['remarks'];
      requestType = widget.data['service_type'].toString();
      selectedValue = widget.data['priority'];
    }
  }
  // bool isSameDate(DateTime date1, DateTime date2) {
  //   return date1.year == date2.year && date1.month == date2.month && date1.day == date2.day;
  // }

  // void _check() {
  // DateTime? contractEndDate = widget.data['contract_end_date'] != null
  //     ? DateTime.tryParse(widget.data['contract_end_date'])
  //     : null;
  //
  // DateTime? expiryOfWarranty = widget.data['expiry_of_warranty'] != null
  //     ? DateTime.tryParse(widget.data['expiry_of_warranty'])
  //     : null;
  //
  // bool newIsNotToday = (contractEndDate != null &&
  //     !isSameDate(contractEndDate, DateTime.now())) ||
  //     (expiryOfWarranty != null &&
  //         !isSameDate(expiryOfWarranty, DateTime.now()));
  //
  // setState(() {
  //   isNotToday = newIsNotToday; // Ensure UI updates
  // });
  // }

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
        padding: const EdgeInsets.symmetric(horizontal: 6.0),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                child: Center(
                  child: Text(
                    widget.fromEquipment ? "Service Request" : 'Edit Request',
                    style: GoogleFonts.roboto(
                      fontSize: 17,
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              // (widget.editService)
              // ? Text('Equipment')
              // CommonWidget(
              //   child: DropdownButtonHideUnderline(
              //     child: DropdownButton<String>(
              //       isExpanded: true,
              //       icon: Icon(Icons.keyboard_arrow_down_outlined),
              //       value: (requestType[0] ?? widget.data['service_type']?.toString()) ?? '',
              //       hint: Text('Select Service Type'),
              //       onChanged: (String? newValue) {
              //         setState(() {
              //           requestType = newValue;
              //
              //           print(requestType);
              //
              //         });
              //       },
              //       items: request_drop.entries.map((entry) {
              //         return DropdownMenuItem<String>(
              //           value: entry.key,
              //           child: Text(entry.value,
              //
              //             style: GoogleFonts.roboto(
              //                 color: requestType == null ? AppColors.text : Colors.black
              //             ),),
              //         );
              //       }).toList(),
              //     ),
              //   ),
              // )
              // :
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Equipment Name',
                    style: CommonStyles.requestTextStyle(),
                  ),
                  Text((widget.data['equipment'] ?? '- -')),
                ],
              ),
              SizedBox(height: height * 0.009),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Service Number',
                    style: CommonStyles.requestTextStyle(),
                  ),
                  Text((widget.data['serial_no'] ?? '- -')),
                ],
              ),
              SizedBox(height: height * 0.009),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Purchased Date',
                    style: CommonStyles.requestTextStyle(),
                  ),
                  Text(widget.data['Date_of_installation'] ?? '- -')
                ],
              ),
              SizedBox(height: height * 0.009),
             if(widget.data['warranty_status'] == 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Warranty Till',
                    style: CommonStyles.requestTextStyle(),
                  ),
                  Text((widget.data['expiry_of_warranty'] ?? '- -')),
                ],
              ),
             if( widget.data['contract_status'] == 1 && widget.data['warranty_status'] == 0)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: height * 0.009),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.data['type_of_contract'],
                        style: CommonStyles.requestTextStyle(),
                      ),
                      Container(
                        height: 10,
                        child: Switch(
                          value:  true,
                          onChanged: (bool value) {
                            // Handle toggle action here
                          },
                          activeColor:
                              AppColors.primary,
                          inactiveThumbColor:
                              Colors.red.shade100,
                          activeTrackColor:
                              Color(0xFFEFF1F3),
                          inactiveTrackColor:
                              Color(0xFFEFF1F3),
                        ),
                      )
                    ],
                  ),

                  SizedBox(height: height * 0.009),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Contract Till',
                        style: CommonStyles.requestTextStyle(),
                      ),
                      Text((widget.data['contract_end_date'] ?? '- -')),
                    ],
                  ),
                  SizedBox(height: height * 0.009),
                  Text(
                    "Service Exclusions:",
                    style: GoogleFonts.roboto(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    "1. Spare parts cost is not included.\n2. Damage due to misuse is not covered.",
                    style: GoogleFonts.roboto(
                      fontWeight: FontWeight.w400,
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 4),

                ],

              ),

              // Row(
              //   mainAxisAlignment:
              //   MainAxisAlignment
              //       .spaceBetween,
              //   children: [
              //     Text(
              //         'Warranty From',style: CommonStyles.requestTextStyle(),),
              //     Text(('' ??
              //         '- -')
              //         .toString() ??
              //         '- -'),
              //   ],
              // ),

              SizedBox(height: height * 0.009),


              SizedBox(height: height * 0.015),
              // CommonWidget(
              //   child:

              Text(
                'Select Service Type',
                style: GoogleFonts.roboto(
                    fontSize: 16, fontWeight: FontWeight.w500),
              ),
              // Padding(
              //   padding: const EdgeInsets.symmetric(vertical: 4.0),
              //   child: Wrap(
              //       spacing: 20, // Space between radio groups
              //       runSpacing: 10,
              //       children: [
              //         Row(
              //           mainAxisSize: MainAxisSize.min,
              //           children: [
              //             Row(
              //               children: [
              //                 Radio<String>(
              //                   value: '1',
              //                   groupValue: requestType,
              //                   activeColor: Colors.red,
              //                   onChanged: (String? val) {
              //                     setState(() {
              //                       requestType = val!;
              //                       print(requestType);
              //                       clear();
              //                       enquiryClear();
              //                       tellusissue = '1';
              //                     });
              //                   },
              //                 ),
              //                 Text('Book a Service',
              //                     style: GoogleFonts.roboto(
              //                         fontSize: height * 0.017)),
              //               ],
              //             ),
              //             Row(
              //               children: [
              //                 Radio<String>(
              //                   value: '2',
              //                   groupValue: requestType,
              //                   activeColor: Colors.red,
              //                   onChanged: (String? val) {
              //                     setState(() {
              //                       requestType = val!;
              //                       print(requestType);
              //                       clear();
              //                       enquiryClear();
              //                     });
              //                   },
              //                 ),
              //                 Text('PMS',
              //                     style: GoogleFonts.roboto(
              //                         fontSize: height * 0.017)),
              //               ],
              //             ),
              //             Row(
              //               children: [
              //                 Radio<String>(
              //                   value: '3',
              //                   groupValue: requestType,
              //                   activeColor: Colors.red,
              //                   onChanged: (String? val) {
              //                     setState(() {
              //                       requestType = val!;
              //                       print(requestType);
              //                       clear();
              //                     });
              //                   },
              //                 ),
              //                 Text('Enquiry',
              //                     style: GoogleFonts.roboto(
              //                         fontSize: height * 0.017)),
              //               ],
              //             ),
              //           ],
              //         ),
              //       ]),
              // ),
// Helper widget
//               Radio<String>(
//                 value: value,
//
//                 groupValue: requestType,
//                 activeColor: Colors.red,
//                 onChanged: (String? val) {
//                   setState(() {
//                     requestType = val!;
//                     print(requestType);
//                     clear();
//                   });
//                 },
//               ),

              //  SizedBox(height: height * 0.015),
              if (requestType == '1')
                Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tell Us Issue',
                      style: GoogleFonts.roboto(
                          fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Wrap(
                          spacing: 20, // Space between radio groups
                          runSpacing: 10,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Radio<String>(
                                      value: '1',
                                      groupValue: tellusissue,
                                      activeColor: Colors.red,
                                      onChanged: (String? value) {
                                        setState(() {
                                          tellusissue = value!;
                                          print(tellusissue);
                                        });
                                      },
                                    ),
                                    Text('BreakDown',
                                        style: GoogleFonts.roboto(
                                            fontSize: height * 0.016)),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Radio<String>(
                                      value: '2',
                                      groupValue: tellusissue,
                                      activeColor: Colors.red,
                                      onChanged: (String? value) {
                                        setState(() {
                                          tellusissue = value!;
                                          print(tellusissue);
                                        });
                                      },
                                    ),
                                    Text('Functional Test',
                                        style: GoogleFonts.roboto(
                                            fontSize: height * 0.016)),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Radio<String>(
                                      value: '3',
                                      groupValue: tellusissue,
                                      activeColor: Colors.red,
                                      onChanged: (String? value) {
                                        setState(() {
                                          tellusissue = value!;
                                          print(tellusissue);
                                        });
                                      },
                                    ),
                                    Text('Others',
                                        style: GoogleFonts.roboto(
                                            fontSize: height * 0.016)),
                                  ],
                                ),
                              ],
                            ),
                          ]),
                    ),
                  ],
                ),

              if (tellusissue == '3' && requestType == '1')
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Container(
                    width: width,
                    // height: height * 0.075,
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: TextField(
                      maxLines: null,
                      controller: _issueController,
                      style: TextStyle(
                        fontSize: height * 0.02,
                        color: Colors.black,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Specify the issue',
                        hintStyle: TextStyle(
                          color: AppColors.container,
                          fontSize: Get.height * 0.018,
                          fontWeight: FontWeight.w500,
                        ),
                        //  padding: EdgeInsets.all(12),
                      ),
                    ),
                  ),
                ),

              if (requestType == '1')
                Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: height * 0.015),
                    Text(
                      'Select Priority Level',
                      style: GoogleFonts.roboto(
                          fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Row(
                        children: [
                          Row(
                            children: [
                              Radio<String>(
                                value: '1',
                                groupValue: selectedValue,
                                activeColor: Colors.red,
                                onChanged: (String? value) {
                                  setState(() {
                                    selectedValue = value!;
                                  });
                                },
                              ),
                              Text('Low', style: GoogleFonts.roboto()),
                            ],
                          ),
                          SizedBox(width: 16),
                          Row(
                            children: [
                              Radio<String>(
                                value: '2',
                                groupValue: selectedValue,
                                activeColor: Colors.red,
                                onChanged: (String? value) {
                                  setState(() {
                                    selectedValue = value!;
                                  });
                                },
                              ),
                              Text('Medium', style: GoogleFonts.roboto()),
                            ],
                          ),
                          SizedBox(width: 16),
                          Row(
                            children: [
                              Radio<String>(
                                value: '3',
                                groupValue: selectedValue,
                                activeColor: Colors.red,
                                onChanged: (String? value) {
                                  setState(() {
                                    selectedValue = value!;
                                  });
                                },
                              ),
                              Text('High', style: GoogleFonts.roboto()),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              if (requestType == '3')
                Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enquiry Detail On ',
                      style: GoogleFonts.roboto(
                          fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    Wrap(
                      spacing: 20,
                      runSpacing: 0,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Radio<String>(
                              value: '1',
                              groupValue: enquirydetail,
                              activeColor: Colors.red,
                              onChanged: (String? value) {
                                setState(() {
                                  enquirydetail = value!;
                                  enquiryClear();
                                });
                              },
                            ),
                            Text('Demonstration', style: GoogleFonts.roboto()),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Radio<String>(
                              value: '2',
                              groupValue: enquirydetail,
                              activeColor: Colors.red,
                              onChanged: (String? value) {
                                setState(() {
                                  enquirydetail = value!;
                                  enquiryClear();
                                });
                              },
                            ),
                            Text('Quotation', style: GoogleFonts.roboto()),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Radio<String>(
                              value: '3',
                              groupValue: enquirydetail,
                              activeColor: Colors.red,
                              onChanged: (String? value) {
                                setState(() {
                                  enquirydetail = value!;
                                  enquiryClear();
                                });
                              },
                            ),
                            Text('Product Info', style: GoogleFonts.roboto()),
                          ],
                        ),
                      ],
                    )
                  ],
                ),

              if (requestType == '3')
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: CommonWidget(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            icon: Icon(Icons.keyboard_arrow_down_outlined),
                            value: hospitalValue,
                            hint: Text('Hospital'),
                            onChanged: (String? newValue) {
                              setState(() {
                                hospitalValue = newValue;
                                // print(equipmentId);
                              });
                            },
                            items: ['Apollo', 'Test'].map((entry) {
                              return DropdownMenuItem<String>(
                                value: entry,
                                child: Text(
                                  entry,
                                  style: GoogleFonts.roboto(color: Colors.black
                                    //equipmentId == null ? AppColors.text :
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: CommonWidget(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            icon: Icon(Icons.keyboard_arrow_down_outlined),
                            value: departValue,
                            hint: Text('Department'),
                            onChanged: (String? newValue) {
                              setState(() {
                                departValue = newValue;
                                // print(equipmentId);
                              });
                            },
                            items: ['Test Department'].map((entry) {
                              return DropdownMenuItem<String>(
                                value: entry,
                                child: Text(
                                  entry,
                                  style: GoogleFonts.roboto(color: Colors.black
                                    //equipmentId == null ? AppColors.text :
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: CommonWidget(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            icon: Icon(Icons.keyboard_arrow_down_outlined),
                            value: productCategory,
                            hint: Text('Product Category'),
                            onChanged: (String? newValue) {
                              setState(() {
                                productCategory = newValue;
                                // print(equipmentId);
                              });
                            },
                            items: [
                              'BK 5000',
                              'BK Specto,','Thulium','Fibre','Laser','LCII','LCM',
                              'Therapy Devices (Aries)',
                              ' Spares & Consumables',
                              'Others'
                            ].map((entry) {
                              return DropdownMenuItem<String>(
                                value: entry,
                                child: Text(
                                  entry,
                                  style: GoogleFonts.roboto(color: Colors.black
                                    //equipmentId == null ? AppColors.text :
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                    if(enquirydetail == '3')
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4.0),
                        child:   GestureDetector(
                          onTap: () => _launchURL("https://healthwareindia.com/"),
                          child: Text(
                            "Follow link :- www.healthwareindia.com", // Equivalent to @string/diplomat
                            style: TextStyle(
                              fontSize: 14,  // Equivalent to android:textSize="16sp"
                              color: Colors.blue, // Blue color for link
                              decoration: TextDecoration.underline, // Underline for link effect
                              decorationColor: Colors.blue,
                              fontFamily: 'Roboto',
                              fontWeight: FontWeight.bold,
                              height: 1.0, // Equivalent to line height = box height
                            ),
                          ),
                        ),






                      ),
                ],),


              // if (requestType == '3' && enquirydetail == '2')
              //   Padding(
              //     padding: const EdgeInsets.symmetric(vertical: 8.0),
              //     child: Container(
              //       width: width,
              //       // height: height * 0.075,
              //       padding: EdgeInsets.symmetric(horizontal: 10),
              //       decoration: BoxDecoration(
              //         border: Border.all(color: Colors.grey),
              //         borderRadius: BorderRadius.circular(25),
              //       ),
              //       child: TextField(
              //         maxLines: null,
              //         controller: _ConsumableController,
              //         style: TextStyle(
              //           fontSize: height * 0.02,
              //           color: Colors.black,
              //         ),
              //         decoration: InputDecoration(
              //           border: InputBorder.none,
              //           hintText: 'Specify the Consumable ',
              //           hintStyle: TextStyle(
              //             color: AppColors.container,
              //             fontSize: Get.height * 0.018,
              //             fontWeight: FontWeight.w500,
              //           ),
              //           //  padding: EdgeInsets.all(12),
              //         ),
              //       ),
              //     ),
              //   ),

              if (requestType != "3")
                CommonWidget(
                  child: TextFormField(
                    controller: _dateController,
                    style: TextStyle(
                      fontSize: height * 0.02,
                      color: Colors.black,
                    ),
                    decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Service Date',
                        hintStyle: TextStyle(
                          color: Colors.grey.withOpacity(0.8),
                          fontSize: Get.height * 0.018,
                          fontWeight: FontWeight.w500,
                        ),
                        suffixIcon: Icon(Icons.calendar_month_outlined)
                      //  padding: EdgeInsets.all(12),
                    ),
                    readOnly: true,
                    onTap: () async {
                      // Pick the date when the user taps the field
                      if (tellusissue != '1') {
                        DateTime? pickedDate = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            // .add(Duration(
                            //     days:
                            //         8
                            //          )
                            // ), // Default 8 days forward
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(Duration(days: 14))
                        );

                        if (pickedDate != null) {
                          // If the user picks a date, format and update the controller text and validTillDate
                          String formattedDate =
                              "${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}";
                          setState(() {
                            _dateController.text =
                                formattedDate; // Update the date in the field
                          });
                        }
                      }
                    },
                  ),
                ),

              SizedBox(height: height * 0.015),

              Container(
                width: width,
                height: height * 0.095,
                //requestType == "3" ? height * 0.2 :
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
                    hintText: requestType == "3" ? 'Write Enquiry' : 'remarks',
                    hintStyle: TextStyle(
                      color: AppColors.container,
                      fontSize: Get.height * 0.018,
                      fontWeight: FontWeight.w500,
                    ),
                    //  padding: EdgeInsets.all(12),
                  ),
                ),
              ),
              Obx(() => (error.value)
                  ? Text(
                errorText.value,
                style: CommonStyles.requestTextStyle(
                    color: AppColors.primary),
              )
                  : SizedBox.shrink()),

              SizedBox(height: height * 0.015),
              //  (isNotToday != true) ?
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
                      // width: width * 0.39,
                      // height: height * 0.04,
                      padding: 5.0,
                      backgroundColor: AppColors.primary,
                      borderRadius: 25,
                      onPressed: () async {
                         if (widget.editService) {

                             final body = {
                            "customerId": widget.data['customerId'],
                               "equipmentId": widget.data['id'],
                            "service_type": requestType,
                            "priority": selectedValue,
                            "service_date": _dateController.text,
                            "remarks": _remarksController.text,

                            //new
                            "book_type": tellusissue,
                            "book_field": _issueController.text,
                            "enquiry_type": enquirydetail,
                            "enquiry_field": _ConsumableController.text,

                            "hospital" : hospitalValue,

                            "department":departValue,
                            "product":productCategory,
                          };
                          try {
                            serviceController.isLoading3.value == true;
                            LoadingOverlay.show('Posting service request');
                            final response =
                                await serviceController.updateServiceRequest(
                              context,
                              body,
                            );
                            if (response.isNotEmpty) {
                              if (response['success'] == true) {
                                serviceController.isLoading3.value == false;
                                LoadingOverlay.hide();
                                Get.back();
                                CommonStyles.showSnackbar(status: response['success'], message: response['message']);
                                serviceController.serviceList(context);
                              } else {
                                Get.back();

                                CommonStyles.showSnackbar(status: response['success'], message: response['message'] ??  "Something went wrong");
                                serviceController.isLoading3.value == false;
                                LoadingOverlay.hide();
                              }
                            } else {
                              Get.back();

                              CommonStyles.showSnackbar(status: false, message:   "Something went wrong");
                              serviceController.isLoading3.value == false;
                              LoadingOverlay.hide();
                            }
                          } catch (e) {
                            Get.back();

                            CommonStyles.showSnackbar(status: false, message:   "Something went wrong");
                            serviceController.isLoading3.value == false;
                            LoadingOverlay.hide();
                          }
                        }else{

                         if (requestType == null || _remarksController.text.isEmpty) {
                           error.value = true;
                           errorText.value = "Need all the fields to place a service request";
                         }

                         else if (requestType != '3' && _dateController.text.isEmpty) {
                           error.value = true;
                           errorText.value = "Required Service Date";
                         }else {
                           final body = {
                             "customerId": widget.data['customerId'],
                             "equipmentId": widget.data['id'],
                             "service_type": requestType,
                             "priority": selectedValue,
                             "service_date": _dateController.text,
                             // "AMC": 0,
                             "remarks": _remarksController.text,

                             "book_type" : tellusissue,
                             "book_field" : _issueController.text,
                             "enquiry_type" : enquirydetail,
                             "enquiry_field":_ConsumableController.text,
                           };

                           print(body);
                           try {
                             error.value = false;

                             equipmentController.isLoading3.value == true;
                             LoadingOverlay.show('Posting service request');
                             final response =
                             await equipmentController.storeServiceRequest(
                               context,
                               body,null
                             );
                             if (response.isNotEmpty) {
                               if (response['success'] == true) {
                                 equipmentController.isLoading3.value == false;
                                 LoadingOverlay.hide();
                                 Get.back();
                                 CommonStyles.showSnackbar(
                                     status: response['success'],
                                     message: response['message']);
                               } else {
                                 // Get.back();

                                 // CommonStyles.showSnackbar(status: response['success'], message: response['message'] ??  "Something went wrong");
                                 equipmentController.isLoading3.value == false;
                                 LoadingOverlay.hide();
                                 error.value = true;
                                 errorText.value = response['message'] ??
                                     "Something went wrong";
                               }
                             } else {
                               Get.back();

                               CommonStyles.showSnackbar(status: false,
                                   message: "Something went wrong");
                               equipmentController.isLoading3.value == false;
                               LoadingOverlay.hide();
                             }
                           } catch (e) {
                             Get.back();

                             CommonStyles.showSnackbar(status: false,
                                 message: "Something went wrong");

                             equipmentController.isLoading3.value == false;
                             LoadingOverlay.hide();
                           }
                         }
                        }
                      },
                    ),
                  ),
                ),
              )
              //  :Text('Kindly Book your Service At Service Screen')
            ],
          ),
        ),
      ),
    );
  }
}
