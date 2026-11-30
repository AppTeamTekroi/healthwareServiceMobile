
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../ui/CommonBackground.dart';
import '../ManagerController/managerService_controller.dart';
class Serviceview extends StatefulWidget {
  const Serviceview({super.key});

  @override
  State<Serviceview> createState() => _ServiceviewState();
}

class _ServiceviewState extends State<Serviceview> {
  final ManagerServiceController mc = Get.find();
  String formatDateTime(String? timestamp) {
    if (timestamp == null || timestamp.isEmpty) return '--';
    try {
      final dateTime = DateTime.parse(timestamp);
      final formatted = DateFormat('dd MMM yyyy hh:mm a').format(dateTime);
      return formatted;
    } catch (e) {
      return '--';
    }
  }

  final List<Color> circleColors = [
  //  Color(0xFFCC934C),
  //   Color(0xFF17B54C),
  // Color(0xFFCC934C),
  //   Color(0xFF17B54C),
  // Color(0xFFCC934C),
    Colors.grey.shade200
  ];
  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(title: const Text('Service Actions',style: TextStyle(fontSize: 15),)),
      body:

        CommonBackground(withImage: false,
        //  padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Padding(
        padding: const EdgeInsets.all(8.0),
    child:
       Obx(() {
        if (mc.action.isEmpty) {
          return const Center(child: Text('No actions available'));
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: ListView.builder(
              shrinkWrap: true,
              physics: BouncingScrollPhysics(), // Optional: customize scroll behavior
              itemCount: mc.action.length,
              itemBuilder: (context, index) {
                final actionItem = mc.action[index];
                final isLast = index == mc.action.length - 1;

                return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 12),
                  Container(
                    width:width*0.2,
                    child: Text(
                      formatDateTime(actionItem['created_at']),
                      style: TextStyle(
                        fontSize: 12,

                        color: Colors.white,
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      CircleAvatar(
                        radius: 10,
                        backgroundColor: Colors.white54,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: circleColors[index % circleColors.length],
                          ),
                        ),
                      ),
                      if (!isLast)
                        Container(
                          width: 2,
                          height: 60,
                          color: Colors.white24,
                        ),
                    ],
                  ),

                  SizedBox(width: 12),

                  // Action Text + Timestamp
              Expanded(
                child: Card(
                elevation: 0.5,
                color: Colors.black12,
                child: Padding(
                padding: EdgeInsets.symmetric(
                horizontal: width * 0.02,
                vertical: height * 0.01),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            actionItem['action'],
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                          // SizedBox(height: 4),
                          // Text('BY User',
                          //   style: TextStyle(
                          //     fontSize: 12,
                          //     color: Colors.white54,
                          //   ),
                          // ),
                          // SizedBox(height: 20), // space before next timeline item
                        ],
                      ),
                    ),
                ),
              ),
                ],
              );


            }),
          );


       }),

    )
        )

    );
  }
}
