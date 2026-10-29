 import 'package:flutter/material.dart';
// import 'package:healthware/ui/color/appColor.dart';
//
class CommonRichEquipmentText extends StatelessWidget {
  final String label;
  final dynamic value;

  const CommonRichEquipmentText({Key? key, required this.label, required this.value}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return RichText(
      maxLines: 20,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        text: '$label    ',
        style: TextStyle(color: Colors.white,fontWeight: FontWeight.w400,fontSize: 11),

      //  style: TextStyle(color: AppColors.blues, fontWeight: FontWeight.w500, fontSize: 15),
        children: [
          TextSpan(
            text: value.toString(), // Convert value to string
            style: TextStyle(color: Colors.white,fontWeight: FontWeight.w500,fontSize: 12),
          ),
        ],
      ),
    );
  }
}
 class CommonRichText extends StatelessWidget {
   final String label;
   final String value;

   const CommonRichText({
     super.key,
     required this.label,
     required this.value,
   });

   @override
   Widget build(BuildContext context) {
     return Row(
       crossAxisAlignment: CrossAxisAlignment.start,
       children: [
         SizedBox(
           width: 100, // Adjust this width as needed for your labels
           child: Text(
             label,
             style: const TextStyle(color: Colors.white,fontWeight: FontWeight.w400,fontSize: 11
             ),
           ),
         ),
         Expanded(
           child: Text(
             maxLines: 20,
             overflow: TextOverflow.ellipsis,
             value,
           style: TextStyle(color: Colors.white,fontWeight: FontWeight.w500,fontSize: 12),
           ),
         ),
       ],
     );
   }
 }

