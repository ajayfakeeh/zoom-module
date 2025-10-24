// import 'package:firebase_database/firebase_database.dart';
// import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
// import 'package:zoom_module/zoom_integration/services/firebase_service.dart';
//
// class HostAdmitScreen extends StatefulWidget {
//   final String sessionName;
//
//   const HostAdmitScreen({super.key, required this.sessionName});
//
//   @override
//   State<HostAdmitScreen> createState() => _HostAdmitScreenState();
// }
//
// class _HostAdmitScreenState extends State<HostAdmitScreen> {
//   late DatabaseReference sessionWaitingRef;
//   bool _hadDataBefore = false;
//
//   @override
//   void initState() {
//     super.initState();
//     sessionWaitingRef = FirebaseService()
//         .db
//         .ref()
//         .child('sessions')
//         .child(widget.sessionName)
//         .child('waiting_room');
//   }
//
//   Future<void> _approveRequest(String participantUid) async {
//     await sessionWaitingRef
//         .child(participantUid)
//         .update({'status': 'approved'});
//   }
//
//   Future<void> _denyRequest(String participantUid) async {
//     await sessionWaitingRef.child(participantUid).update({'status': 'denied'});
//   }
//
//   String _formatDateTime(dynamic dateTimeValue) {
//     if (dateTimeValue == null) return '';
//     try {
//       DateTime dateTime;
//       if (dateTimeValue is String) {
//         dateTime = DateTime.tryParse(dateTimeValue) ?? DateTime.now();
//       } else if (dateTimeValue is int) {
//         dateTime = DateTime.fromMillisecondsSinceEpoch(dateTimeValue);
//       } else {
//         return '';
//       }
//       return DateFormat("dd MMM yyyy hh:mm a").format(dateTime.toLocal());
//     } catch (_) {
//       return '';
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       decoration: const BoxDecoration(
//         color: Colors.black,
//         borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
//       ),
//       child: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: StreamBuilder<DatabaseEvent>(
//           stream: sessionWaitingRef.onValue,
//           builder: (context, snapshot) {
//             if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
//               if (_hadDataBefore) {
//                 Future.microtask(() {
//                   if (Navigator.canPop(context)) Navigator.pop(context);
//                 });
//               }
//               return const SizedBox(
//                 height: 80,
//                 child: Center(
//                   child: Text(
//                     "No pending requests",
//                     style: TextStyle(color: Colors.white70, fontSize: 16),
//                   ),
//                 ),
//               );
//             }
//
//             final data = Map<String, dynamic>.from(
//               snapshot.data!.snapshot.value as Map,
//             );
//
//             final pendingRequests = data.entries
//                 .where((e) =>
//                     e.value is Map &&
//                     ((e.value['status'] == 'waiting'))) // tolerate old writes
//                 .toList();
//
//             if (pendingRequests.isEmpty) {
//               if (_hadDataBefore) {
//                 Future.microtask(() {
//                   if (Navigator.canPop(context)) Navigator.pop(context);
//                 });
//               }
//               return const SizedBox(
//                 height: 80,
//                 child: Center(
//                   child: Text(
//                     "No pending requests",
//                     style: TextStyle(color: Colors.white70, fontSize: 16),
//                   ),
//                 ),
//               );
//             }
//
//             _hadDataBefore = true;
//
//             return Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 ...pendingRequests.map((entry) {
//                   final participantUid = entry.key;
//                   final request = Map<String, dynamic>.from(entry.value);
//
//                   return Padding(
//                     padding: const EdgeInsets.only(bottom: 16.0),
//                     child: Container(
//                       decoration: BoxDecoration(
//                         color: const Color(0xFF1A1A1A),
//                         borderRadius: BorderRadius.circular(12),
//                       ),
//                       padding: const EdgeInsets.all(12),
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             request['displayName'] ?? 'Unknown',
//                             style: const TextStyle(
//                               color: Colors.white,
//                               fontSize: 18,
//                               fontWeight: FontWeight.w600,
//                             ),
//                           ),
//                           const SizedBox(height: 4),
//                           Text(
//                             'Requested at: ${_formatDateTime(request['joinedAt'])}',
//                             style: const TextStyle(
//                                 color: Colors.grey, fontSize: 14),
//                           ),
//                           const SizedBox(height: 12),
//                           Row(
//                             children: [
//                               Expanded(
//                                 child: ElevatedButton(
//                                   style: ElevatedButton.styleFrom(
//                                     backgroundColor: Colors.green,
//                                     shape: RoundedRectangleBorder(
//                                       borderRadius: BorderRadius.circular(8),
//                                     ),
//                                     padding: const EdgeInsets.symmetric(
//                                         vertical: 12),
//                                   ),
//                                   onPressed: () =>
//                                       _approveRequest(participantUid),
//                                   child: const Text(
//                                     "Admit",
//                                     style: TextStyle(
//                                         fontSize: 16, color: Colors.white),
//                                   ),
//                                 ),
//                               ),
//                               const SizedBox(width: 12),
//                               Expanded(
//                                 child: ElevatedButton(
//                                   style: ElevatedButton.styleFrom(
//                                     backgroundColor: Colors.red,
//                                     shape: RoundedRectangleBorder(
//                                       borderRadius: BorderRadius.circular(8),
//                                     ),
//                                     padding: const EdgeInsets.symmetric(
//                                         vertical: 12),
//                                   ),
//                                   onPressed: () => _denyRequest(participantUid),
//                                   child: const Text(
//                                     "Reject",
//                                     style: TextStyle(
//                                         fontSize: 16, color: Colors.white),
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ],
//                       ),
//                     ),
//                   );
//                 }),
//               ],
//             );
//           },
//         ),
//       ),
//     );
//   }
// }
