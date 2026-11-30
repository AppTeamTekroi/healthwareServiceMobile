import 'package:flutter/material.dart';
// import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../ui/CommonBackground.dart';
import '../../ui/assets/app_assets.dart';
import '../../ui/color/appColor.dart';
import '../../ui/headers.dart';

class EngContactScreen extends StatefulWidget {
  const EngContactScreen({super.key});

  @override
  State<EngContactScreen> createState() => _ContactscreenState();
}

class _ContactscreenState extends State<EngContactScreen> {
  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;
    final LatLng _healthwareLocation = LatLng(17.422517, 78.447174);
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

    return Scaffold(
        body: CommonBackground(withImage: false,
      // padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: h * 0.019,
          ),
          CommonHeader(Colors.white),

          SizedBox(
            height: h * 0.012,
          ),
          Container(
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                color: Colors.black12,
                border: Border.all(color: Colors.white)),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child:
                  Column(mainAxisAlignment: MainAxisAlignment.start, children: [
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
                          fontSize: 16, // Equivalent to android:textSize="16sp"
                          // color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                          fontFamily: 'Roboto',
                          fontWeight: FontWeight.bold,
                          height: 1.0, // Equivalent to line height = box height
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
                      fontSize: 14, // Equivalent to android:textSize="16sp"
                      // color: AppColors.text,  // Equivalent to android:textColor="#212124"
                      fontFamily: 'Roboto',
                      fontWeight: FontWeight.w500,
                      height: 1.0, // Equivalent to line height = box height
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
                          fontSize: 16, // Equivalent to android:textSize="16sp"
                          // color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                          fontFamily: 'Roboto',
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          height: 1.0, // Equivalent to line height = box height
                        ),
                      ),
                      Text(
                        "+91 40-2331-8224",
                        style: TextStyle(
                          fontSize: 14, // Equivalent to android:textSize="16sp"
                          // color: Color(0xFF969696),  // Equivalent to android:textColor="#212124"
                          fontFamily: 'Roboto',
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          height: 1.0, // Equivalent to line height = box height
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
                          fontSize: 16, // Equivalent to android:textSize="16sp"
                          // color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                          fontFamily: 'Roboto',
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          height: 1.0, // Equivalent to line height = box height
                        ),
                      ),
                      Text(
                        "+91 40-2331-8227", // Equivalent to @string/diplomat
                        style: TextStyle(
                          fontSize: 14, // Equivalent to android:textSize="16sp"
                          //  color: Color(0xFF969696),  // Equivalent to android:textColor="#212124"
                          fontFamily: 'Roboto',
                          color: Colors.white,

                          fontWeight: FontWeight.bold,
                          height: 1.0, // Equivalent to line height = box height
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
                          fontSize: 16, // Equivalent to android:textSize="16sp"
                          // color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                          fontFamily: 'Roboto',
                          color: Colors.white,

                          fontWeight: FontWeight.bold,
                          height: 1.0, // Equivalent to line height = box height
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
                        onTap: () => _launchEmail("info@healthwareindia.com"),
                        child: Text(
                          "info@healthwareindia.com", // Equivalent to @string/diplomat
                          style: TextStyle(
                            fontSize:
                                14, // Equivalent to android:textSize="16sp"
                            color: Colors.white, // Blue color for link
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
                          fontSize: 16, // Equivalent to android:textSize="16sp"
                          //  color: Color(0xFF212124),  // Equivalent to android:textColor="#212124"
                          fontFamily: 'Roboto',
                          color: Colors.white,

                          fontWeight: FontWeight.bold,
                          height: 1.0, // Equivalent to line height = box height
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
                        onTap: () => _launchURL("https://healthwareindia.com/"),
                        child: Text(
                          "www.healthwareindia.com", // Equivalent to @string/diplomat
                          style: TextStyle(
                            fontSize:
                                14, // Equivalent to android:textSize="16sp"
                            color: Colors.white, // Blue color for link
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
              ]),
            ),
          ),
          SizedBox(
            height: h * 0.05,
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
        ]),
      ),
    ));
  }
}
