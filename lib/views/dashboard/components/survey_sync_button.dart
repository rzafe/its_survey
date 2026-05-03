//
// import 'package:flutter/material.dart';
//
// import '../../../utilities/_utils.dart';
// import '../../widgets/_widget.dart';
//
// class SurveySyncButton extends StatelessWidget {
//   const SurveySyncButton({
//     super.key,
//     required this.count,
//     required this.surveys,
//     required this.syncToday,
//     required this.iconImage,
//     this.buttonColor,
//     this.buttonWidth,
//     this.buttonHeight,
//     this.visible = true,
//     this.margin = EdgeInsets.zero,
//     this.onTap,
//   });
//
//   final String count;
//   final String surveys;
//   final String syncToday;
//   final String iconImage;
//   final Color? buttonColor;
//   final double? buttonWidth;
//   final double? buttonHeight;
//   final bool visible;
//   final EdgeInsets margin;
//   final Function()? onTap;
//
//   @override
//   Widget build(BuildContext context) {
//     return Visibility(
//       visible: visible,
//       child: Padding(
//         padding: margin,
//         child: GestureDetector(
//           onTap: onTap,
//           child: Container(
//             padding: EdgeInsets.all(16),
//             width: buttonWidth,
//             height: buttonHeight,
//             decoration: BoxDecoration(
//               color: buttonColor ?? primaryColor,
//               borderRadius: BorderRadius.circular(20),
//             ),
//             child: Stack(
//               children: [
//                 Column(
//                   mainAxisAlignment: MainAxisAlignment.end,
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     CustomText(
//                       title: count,
//                       fontSize: 20,
//                       fontWeight: FontWeight.bold,
//                     ),
//                     CustomText(
//                       title: surveys,
//                       fontSize: 15,
//                       fontWeight: FontWeight.normal,
//                     ),
//                     CustomText(
//                       title: syncToday,
//                       fontSize: isExtraSmallDevice(context) ? 12 : 15,
//                       fontWeight: FontWeight.normal,
//                     ),
//                   ],
//                 ),
//                 Positioned(
//                   top: 0,
//                   right: 0,
//                   child: Image.asset(
//                     iconImage,
//                     fit: BoxFit.fill,
//                     width: width(context) * .05,
//                     height: width(context) * .05,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
