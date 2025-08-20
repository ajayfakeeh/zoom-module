import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  final FirebaseAuth auth = FirebaseAuth.instance;

  // ✅ Explicitly use your asia-southeast1 database URL
  final db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: 'https://zoom-a5cf9-default-rtdb.asia-southeast1.firebasedatabase.app',
  );

  Future<String> ensureSignedInAnonymously() async {
    final user = auth.currentUser;
    print("user $user");
    if (user != null) return user.uid;

    final cred = await auth.signInAnonymously();
    return cred.user!.uid;
  }

  DatabaseReference waitingRoomDocRef({
    required String sessionName,
    required String uid,
  }) {
    return db.ref("sessions/$sessionName/waiting_room/$uid");
  }

  DatabaseReference waitingRoomCollection({
    required String sessionName,
  }) {
    return db.ref("sessions/$sessionName/waiting_room");
  }

  Future<void> createSessionDocIfNotExists({
    required String sessionName,
    required String hostUid,
  }) async {
    final ref = db.ref("sessions/$sessionName");
    final snapshot = await ref.get();
    if (!snapshot.exists) {
      await ref.set({
        'hostUid': hostUid,
        'createdAt': ServerValue.timestamp,
      });
    }
  }
}
