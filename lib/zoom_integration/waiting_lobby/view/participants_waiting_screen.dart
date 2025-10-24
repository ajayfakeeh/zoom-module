// import 'package:flutter/material.dart';
// import 'package:zoom_module/zoom_integration/services/firebase_service.dart';
// import 'package:zoom_module/zoom_integration/waiting_lobby/view/widgets/advertisement_section.dart';
//
// class ParticipantsWaitingScreen extends StatefulWidget {
//   final String displayName;
//   final FirebaseService firebaseService;
//   final Future<void> Function()? onCancel;
//
//   const ParticipantsWaitingScreen({
//     super.key,
//     required this.displayName,
//     required this.firebaseService,
//     this.onCancel,
//   });
//
//   @override
//   State<ParticipantsWaitingScreen> createState() =>
//       _ParticipantsWaitingScreenState();
// }
//
// class _ParticipantsWaitingScreenState extends State<ParticipantsWaitingScreen> {
//   @override
//   Widget build(BuildContext context) {
//     return StreamBuilder<List<Map<String, dynamic>>>(
//       stream: widget.firebaseService.getLobbyAds(),
//       builder: (context, snapshot) {
//         final ads = snapshot.data ?? [];
// print("ads    $ads");
//         return Scaffold(
//           backgroundColor: Colors.black,
//           body: SingleChildScrollView(
//             child: SafeArea(
//               child: Padding(
//                 padding: const EdgeInsets.all(16),
//                 child: Column(
//                   children: [
//
//                     // const SizedBox(height: 32),
//
//                     AdvertisementSection(ads: ads),
//
//
//                     const SizedBox(height: 24),
//
//                     // ✅ Welcome / Waiting Text
//                     Text(
//                       'Hi ${widget.displayName},\nPlease wait while the host admits you.',
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 16,
//                         height: 1.4,
//                       ),
//                       textAlign: TextAlign.center,
//                     ),
//
//                     const SizedBox(height: 16),
//
//                     // ✅ Cancel Button
//                     if (widget.onCancel != null)
//                       OutlinedButton.icon(
//                         onPressed: widget.onCancel,
//                         icon: const Icon(Icons.close, size: 18),
//                         label: const Text('Cancel Request'),
//                         style: OutlinedButton.styleFrom(
//                           foregroundColor: Colors.white,
//                           side: const BorderSide(color: Colors.white38),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(30),
//                           ),
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 20,
//                             vertical: 12,
//                           ),
//                         ),
//                       ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }
// }
