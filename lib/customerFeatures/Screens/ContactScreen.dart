import 'package:flutter/material.dart';
// import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:healthware/customerFeatures/equipmentWidget/ContactWidget.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../ui/Buttons/button.dart';
import '../../ui/CommonBackground.dart';
import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/headers.dart';
import '../controller/global_controller.dart';
import '../equipmentWidget/NewServiceRequestWidget.dart';
import 'package:get/get.dart';

class Contactscreen extends StatefulWidget {
  const Contactscreen({super.key});

  @override
  State<Contactscreen> createState() => _ContactscreenState();
}

class _ContactscreenState extends State<Contactscreen> {
  void showBottomSheetWidget(BuildContext context, Widget childWidget) {
    showModalBottomSheet(
      useSafeArea: true,
      isScrollControlled: true,
      context: context,
      builder: (context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: childWidget,
      ),
    );
  }

  Future<void> _launchURL(url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception("Could not launch $url");
    }
  }

  Future<void> _launchEmail(email) async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: email,
    );
    if (!await launchUrl(emailUri)) {
      throw Exception("Could not launch $emailUri");
    }
  }

  Future<void> _launchPhone(String phone) async {
    final Uri uri = Uri(scheme: 'tel', path: phone);
    if (!await launchUrl(uri)) {
      throw Exception("Could not launch $uri");
    }
  }

  Widget _supportRow({
    required String label,
    String? value,
    IconData icon = Icons.info_outline,
    VoidCallback? onTap,
  }) {
    final display = (value == null || value.trim().isEmpty) ? '--' : value;
    final tappable = onTap != null && display != '--';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.white70),
          const SizedBox(width: 8),
          Text(
            "$label: ",
            style: GoogleFonts.roboto(
              fontWeight: FontWeight.w600,
              color: Colors.white,
              fontSize: 14,
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: tappable ? onTap : null,
              child: Text(
                display,
                style: GoogleFonts.roboto(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  decoration:
                      tappable ? TextDecoration.underline : TextDecoration.none,
                  decorationColor: Colors.white70,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _supportContactCard({
    required String title,
    required String name,
    String? phone,
    String? email,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black12,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.roboto(
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 8),
          _supportRow(label: 'Name', value: name, icon: Icons.person_outline),
          _supportRow(
            label: 'Phone',
            value: phone,
            icon: Icons.phone_outlined,
            onTap: phone != null && phone.trim().isNotEmpty
                ? () => _launchPhone(phone)
                : null,
          ),
          _supportRow(
            label: 'Email',
            value: email,
            icon: Icons.email_outlined,
            onTap: email != null && email.trim().isNotEmpty
                ? () => _launchEmail(email)
                : null,
          ),
        ],
      ),
    );
  }

  Widget _customerSupportSection() {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: Colors.black12,
        border: Border.all(color: Colors.white),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Customer Support',
              style: GoogleFonts.roboto(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: Colors.white,
              ),
            ),
          ),
          // Item 2: respective RSM (zone_manager_* from Profile API).
          Obx(() {
            final p = dc.profile;
            return _supportContactCard(
              title: 'Regional Service Manager (RSM)',
              name: p['zone_manager_name']?.toString() ?? '',
              phone: p['zone_manager_mobile']?.toString(),
              email: p['zone_manager_email']?.toString(),
            );
          }),
          _supportContactCard(
            title: 'National Service Manager (NSM)',
            name: 'Mr. Sudarshan Jawale',
            phone: '+919987785118',
            email: 'sudarshan@healthwareindia.com',
          ),

        ],
      ),
    );
  }

  GlobalController dc = Get.put(GlobalController());
  @override
  void initState() {
    super.initState();
    //   _check();
    _fetch();
  }

  Future<void> _fetch() async {
    // await dc.addressList(context);
    await dc.contactList(context);
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;
    //  final LatLng _healthwareLocation = LatLng(17.422517, 78.447174);

    return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: Text(
            "Contact",
            style:
                GoogleFonts.roboto(fontWeight: FontWeight.w700, fontSize: 18),
          ),
        ),
        body: CommonBackground(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _fetch,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: h * 0.019,
                      ),
                      CommonHeader(Colors.white),

                      SizedBox(
                        height: h * 0.012,
                      ),
                      // Row(
                      //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      //   children: [
                      //     Text("Contact",style: GoogleFonts.roboto(fontWeight: FontWeight.w700,fontSize: 18),),
                      //     // GestureDetector(
                      //     //   onTap: ()=>
                      //     //       showBottomSheetWidget(context, ContactWidget(customerId: 2,),),
                      //     //
                      //     //   child: Container(
                      //     //     decoration: BoxDecoration(
                      //     //         borderRadius: BorderRadius.circular(7),
                      //     //         color: AppColors.primary
                      //     //     ),
                      //     //     child: Icon(
                      //     //       Icons.add,
                      //     //       size: 24,
                      //     //       color: Colors.white,
                      //     //     ),
                      //     //   ),
                      //     // ),
                      //     SizedBox(
                      //       height: h * 0.027,
                      //       child: Image.asset(AppImagePaths.whatsup),
                      //     ),
                      //   ],
                      // ),

                      // Obx(() {
                      //   // Check if data is loading
                      //   if (dc.isLoading.value) {
                      //     return Center(child: CircularProgressIndicator());
                      //   }
                      //   // Show error message if any
                      //   else if (dc.errorMessage.value.isNotEmpty) {
                      //     return Center(child: Text(dc.errorMessage.value));
                      //   } else {
                      //     // Get shipping data
                      //     final shiplist = dc.contact;
                      //
                      //     if (shiplist.isEmpty) {
                      //       return Center(child: Text("No addresses found"));
                      //     }
                      //
                      //     return ListView.builder(
                      //       shrinkWrap: true,
                      //       itemCount: shiplist.length,
                      //       physics:
                      //           NeverScrollableScrollPhysics(), // Disables scrolling
                      //
                      //       itemBuilder: (context, index) {
                      //         final item = shiplist[index];
                      //
                      //         return Container(
                      //           // width: w,
                      //           // height: h * 0.7,
                      //           decoration: BoxDecoration(
                      //             color: Colors.black12,
                      //             borderRadius: BorderRadius.circular(15),
                      //             border:
                      //                 Border.all(color: Colors.grey.shade300),
                      //           ),
                      //
                      //           child: Padding(
                      //             padding: const EdgeInsets.all(8.0),
                      //             child: Column(
                      //                 mainAxisAlignment:
                      //                     MainAxisAlignment.start,
                      //                 crossAxisAlignment:
                      //                     CrossAxisAlignment.start,
                      //                 children: [
                      //                   // Text(
                      //                   //   "${item["equipment_name"]}",
                      //                   //   style: GoogleFonts.roboto(
                      //                   //     fontSize: 20,
                      //                   //       fontWeight:
                      //                   //       FontWeight.w700),
                      //                   // ),
                      //
                      //                   Padding(
                      //                     padding: const EdgeInsets.all(8.0),
                      //                     child: Text(
                      //                       "Name:  ${item["name"]}",
                      //                       style: GoogleFonts.roboto(
                      //                           fontWeight: FontWeight.w500,
                      //                           color: Colors.white),
                      //                     ),
                      //                   ),
                      //                   Padding(
                      //                     padding:
                      //                         const EdgeInsets.only(left: 8.0),
                      //                     child: Text(
                      //                       "Phone:  ${item["cellolar"]}",
                      //                       style: GoogleFonts.roboto(
                      //                           fontWeight: FontWeight.w500,
                      //                           color: Colors.white),
                      //                     ),
                      //                   ),
                      //                   Padding(
                      //                     padding: const EdgeInsets.all(8.0),
                      //                     child: Text(
                      //                       "Email:  ${item["email"] ?? "--"}",
                      //                       style: GoogleFonts.roboto(
                      //                           fontWeight: FontWeight.w500,
                      //                           color: Colors.white),
                      //                     ),
                      //                   ),
                      //                 ]
                      //
                      //                 // subtitle: Text(
                      //                 //   "${item["state"] ?? ""}, ${item["zip_code"] ?? ""}, ${item["country"] ?? ""}",
                      //                 // ),
                      //
                      //                 ),
                      //           ),
                      //         );
                      //       },
                      //     );
                      //   }
                      // }),
                      _customerSupportSection(),
                      Container(
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            color: Colors.black12,
                            border: Border.all(color: Colors.white)),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    "Company",
                                    style: GoogleFonts.roboto(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 18,
                                        color: Colors.white),
                                  ),
                                ],
                              ),

                              Row(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Text(
                                      "Address", // Equivalent to @string/diplomat
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize:
                                            16, // Equivalent to android:textSize="16sp"
                                        // color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                                        fontFamily: 'Roboto',
                                        fontWeight: FontWeight.bold,
                                        height:
                                            1.0, // Equivalent to line height = box height
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text(
                                  "Serene Towers, 8-2-623/A, Road No.10, Banjara Hills, Hyderabad – 500 034. Telangana, India.", // Equivalent to @string/diplomat
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize:
                                        14, // Equivalent to android:textSize="16sp"
                                    // color: AppColors.text,  // Equivalent to android:textColor="#212124"
                                    fontFamily: 'Roboto',
                                    fontWeight: FontWeight.w500,
                                    height:
                                        1.0, // Equivalent to line height = box height
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Row(
                                  children: [
                                    Text(
                                      "Phone", // Equivalent to @string/diplomat
                                      style: TextStyle(
                                        fontSize:
                                            16, // Equivalent to android:textSize="16sp"
                                        // color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                                        fontFamily: 'Roboto',
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        height:
                                            1.0, // Equivalent to line height = box height
                                      ),
                                    ),
                                    Text(
                                      "+91 40-2331-8224",
                                      style: TextStyle(
                                        fontSize:
                                            14, // Equivalent to android:textSize="16sp"
                                        // color: Color(0xFF969696),  // Equivalent to android:textColor="#212124"
                                        fontFamily: 'Roboto',
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        height:
                                            1.0, // Equivalent to line height = box height
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Row(
                                  children: [
                                    Text(
                                      "Fax", // Equivalent to @string/diplomat
                                      style: TextStyle(
                                        fontSize:
                                            16, // Equivalent to android:textSize="16sp"
                                        // color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                                        fontFamily: 'Roboto',
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        height:
                                            1.0, // Equivalent to line height = box height
                                      ),
                                    ),
                                    Text(
                                      "+91 40-2331-8227", // Equivalent to @string/diplomat
                                      style: TextStyle(
                                        fontSize:
                                            14, // Equivalent to android:textSize="16sp"
                                        //  color: Color(0xFF969696),  // Equivalent to android:textColor="#212124"
                                        fontFamily: 'Roboto',
                                        color: Colors.white,

                                        fontWeight: FontWeight.bold,
                                        height:
                                            1.0, // Equivalent to line height = box height
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Row(children: [
                                    Text(
                                      "Email", // Equivalent to @string/diplomat
                                      style: TextStyle(
                                        fontSize:
                                            16, // Equivalent to android:textSize="16sp"
                                        // color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                                        fontFamily: 'Roboto',
                                        color: Colors.white,

                                        fontWeight: FontWeight.bold,
                                        height:
                                            1.0, // Equivalent to line height = box height
                                      ),
                                    ),
                                  ])),

                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Row(
                                  children: [
                                    // Text(
                                    //   "Email", // Equivalent to @string/diplomat
                                    //   style: TextStyle(
                                    //     fontSize: 16,  // Equivalent to android:textSize="16sp"
                                    //     color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                                    //     fontFamily: 'Roboto',
                                    //     fontWeight: FontWeight.bold,
                                    //     height: 1.0, // Equivalent to line height = box height
                                    //   ),
                                    // ),
                                    // SizedBox(width: 10),

                                    GestureDetector(
                                      onTap: () => _launchEmail(
                                          "info@healthwareindia.com"),
                                      child: Text(
                                        "info@healthwareindia.com", // Equivalent to @string/diplomat
                                        style: TextStyle(
                                          fontSize:
                                              14, // Equivalent to android:textSize="16sp"
                                          color: Colors
                                              .white, // Blue color for link
                                          decoration: TextDecoration
                                              .underline, // Underline for link effect
                                          decorationColor: Colors.white70,
                                          fontWeight: FontWeight.bold,
                                          height:
                                              1.0, // Equivalent to line height = box height
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Text(
                                      "Website", // Equivalent to @string/diplomat
                                      style: TextStyle(
                                        fontSize:
                                            16, // Equivalent to android:textSize="16sp"
                                        //  color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                                        fontFamily: 'Roboto',
                                        color: Colors.white,

                                        fontWeight: FontWeight.bold,
                                        height:
                                            1.0, // Equivalent to line height = box height
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Row(
                                  children: [
                                    //  SizedBox(width: 10),
                                    GestureDetector(
                                      onTap: () => _launchURL(
                                          "https://healthwareindia.com/"),
                                      child: Text(
                                        "www.healthwareindia.com", // Equivalent to @string/diplomat
                                        style: TextStyle(
                                          fontSize:
                                              14, // Equivalent to android:textSize="16sp"
                                          color: Colors
                                              .white, // Blue color for link
                                          decoration: TextDecoration
                                              .underline, // Underline for link effect
                                          decorationColor: Colors.white70,
                                          fontFamily: 'Roboto',
                                          fontWeight: FontWeight.bold,
                                          height:
                                              1.0, // Equivalent to line height = box height
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(
                                height: h * 0.01,
                              ),
                              // Container(
                              //   height: h * 0.3,
                              //   width: w * 0.9,
                              //   child: ClipRRect(
                              //     borderRadius: BorderRadius.circular(12),
                              //     child: FlutterMap(
                              //       options: MapOptions(
                              //         initialCenter: _healthwareLocation,
                              //         initialZoom: 15.0,
                              //       ),
                              //       children: [
                              //         TileLayer(
                              //           urlTemplate: "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
                              //           subdomains: ['a', 'b', 'c'],
                              //         ),
                              //         MarkerLayer(
                              //           markers: [
                              //             Marker(
                              //               point: _healthwareLocation,
                              //               width: 40,
                              //               height: 40,
                              //               child: Icon(
                              //                 Icons.location_pin,
                              //                 color: Colors.red,
                              //                 size: 40,
                              //               ),
                              //             ),
                              //           ],
                              //         ),
                              //       ],
                              //     ),
                              //   ),
                              // ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        // padding: EdgeInsets.symmetric(horizontal: height*0.017,vertical: width*0.07),
                        // padding: EdgeInsets.symmetric(
                        //     vertical: height * 0.01,
                        //     horizontal: width * 0.07),
                        padding: EdgeInsets.symmetric(vertical: w * 0.07),
                        child: Center(
                          child: ButtonBS(
                            title: 'Contact US',
                            textColor: AppColors.primary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            width: w * 0.8,
                            height: h * 0.055,
                            // width: width * 0.39,
                            // height: height * 0.04,
                            padding: 5.0,
                            backgroundColor: AppColors.white,
                            borderRadius: 25,
                            // suffixIcon: Icons.arrow_forward_ios,
                            // suffixIconColor: Colors.white,
                            // suffixIconSize: 18,
                            // prefixIconSize: 0,
                            // separateSuffixIcon: 5,
                            onPressed: () async {
                              //    _codewidget.value = false;
                            },
                          ),
                        ),
                      ),
                    ]),
              ),
            ),
          ),
        ));
  }
}
