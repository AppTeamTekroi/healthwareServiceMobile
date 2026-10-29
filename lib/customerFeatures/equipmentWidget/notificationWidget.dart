import 'dart:convert';

// import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../notification_service.dart';


class Notificationwidget extends StatefulWidget {
  const Notificationwidget({super.key});

  @override
  State<Notificationwidget> createState() => _NotificationwidgetState();
}

class _NotificationwidgetState extends State<Notificationwidget> {


  @override
  void initState() {
    super.initState();
    loadNotifications();
  }
  List<Map<String, dynamic>> notifications = [];

  Future<void> loadNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    const key = 'local_notifications';
    List<String> stored = prefs.getStringList(key) ?? [];

    setState(() {
      notifications = stored
          .map((e) => jsonDecode(e) as Map<String, dynamic>)
          .toList();
    });
  }

  Future<void> clearAllNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('local_notifications');
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = MediaQuery.of(context).size.height;
    return  Container(
        width: width,
        height: height * 0.6,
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
                child: Column(
                    // crossAxisAlignment: CrossAxisAlignment.start,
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
                        padding: const EdgeInsets.symmetric(vertical: 10.0),
                        child: Center(
                          child: Text("Notifications",
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF212124))),
                        ),
                      ),
                      SizedBox(
                        height: height * 0.5,

                        child: ListView.builder(

                                            shrinkWrap: true,
                                            physics: const NeverScrollableScrollPhysics(),

                                            itemCount: notifications.length,
                                            itemBuilder: (context, index) {
                                            final item = notifications[index];
                                            final timestamp = item['timestamp']?.toString() ?? '';
                                            final time = timestamp.length >= 16 ? timestamp.substring(11, 16) : '';

                                            return Column(
                                             // mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                             Padding(
                              padding: const EdgeInsets.all(5.0),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,

                                children: [
                                  Text('🔺'),
                                  const SizedBox(width: 6), // Add spacing between icon and text

                                  Expanded(
                                    child: Text(
                                    "️${item['body']} $time.",

                                      style: TextStyle(
                                        fontSize:
                                            12, // Equivalent to android:textSize="16sp"
                                        color: Color(
                                            0xFF858CAB), // Equivalent to android:textColor="#212124"
                                        fontFamily: 'Roboto',
                                        fontWeight: FontWeight.bold,

                                       // Equivalent to line height = box height
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,

                                    ),
                                  ),
                                ],
                              ),
                            ),
                             SizedBox(height: 6),
                            //
                            // Padding(
                            //   padding: const EdgeInsets.only(left: 5.0),
                            //   child: Text(" For any queries, contact [Support Contact]. Thank you! – HEALTHWARE",
                            //     style: TextStyle(
                            //       fontSize:
                            //           14, // Equivalent to android:textSize="16sp"
                            //       color: Color(
                            //           0xFF858CAB),
                            //
                            //
                            //
                            //       // Equivalent to android:textColor="#212124"
                            //       fontFamily: 'Roboto',
                            //       fontWeight: FontWeight.w500,
                            //       height:
                            //           1.0, // Equivalent to line height = box height
                            //     ),
                            //   ),
                            // ),
                          ],
                        );

                                            }
                            ),
                      )

    ])
    )
    ),

    );
  }

}
