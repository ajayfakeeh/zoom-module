// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:firebase_database/firebase_database.dart';
//
// class FirebaseService {
//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
//   static final FirebaseService _instance = FirebaseService._internal();
//   factory FirebaseService() => _instance;
//   FirebaseService._internal();
//
//   final FirebaseAuth auth = FirebaseAuth.instance;
//
//
//   // If you use a regional RTDB instance, ensure it's configured in your app initialization.
//   // final db = FirebaseDatabase.instanceFor(app: Firebase.app(), databaseURL: 'https://<yourdb>.asia-southeast1.firebasedatabase.app');
//   final db = FirebaseDatabase.instance;
//
//   Future<String> ensureSignedInAnonymously() async {
//     final user = auth.currentUser;
//     print("user $user");
//     if (user != null) return user.uid;
//
//     final cred = await auth.signInAnonymously();
//     return cred.user!.uid;
//   }
//
//   DatabaseReference waitingRoomDocRef({
//     required String sessionName,
//     required String uid,
//   }) {
//     return db.ref("sessions/$sessionName/waiting_room/$uid");
//   }
//
//   DatabaseReference waitingRoomCollection({required String sessionName}) {
//     return db.ref("sessions/$sessionName/waiting_room");
//   }
//
//   Future<void> createSessionDocIfNotExists({
//     required String sessionName,
//     required String hostUid,
//   }) async {
//     final ref = db.ref("sessions/$sessionName");
//     final snapshot = await ref.get();
//     if (!snapshot.exists) {
//       await ref.set({'hostUid': hostUid, 'createdAt': ServerValue.timestamp});
//     }
//   }
//
//   Stream<List<Map<String, dynamic>>> getLobbyAds() {
//     return _firestore
//         .collection('zoom_lobby')
//         .snapshots()
//         .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
//   }
// }
