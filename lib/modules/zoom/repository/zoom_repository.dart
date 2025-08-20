import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk_event_listener.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk_user.dart';
import 'package:zoom_module/services/firebase_service.dart';

class ZoomRepository {
  final ZoomVideoSdk zoom = ZoomVideoSdk();
  final ZoomVideoSdkEventListener eventListener = ZoomVideoSdkEventListener();
  final FirebaseService fs;

  ZoomRepository({required this.fs});

  // --- SDK lifecycle ---
  Future<void> initSdk({required String domain}) async {
    await zoom.initSdk(InitConfig(domain: domain, enableLog: true));
  }

  Future<void> joinSession(JoinSessionConfig config) =>
      zoom.joinSession(config);

  Future<void> leaveSession({required bool endForAll}) =>
      zoom.leaveSession(endForAll);

  Future<ZoomVideoSdkUser?> getMySelf() => zoom.session.getMySelf();
  Future<List<ZoomVideoSdkUser>> getRemoteUsers() async =>
      (await zoom.session.getRemoteUsers()) ?? [];

  // --- Firebase passthrough ---
  Future<String?> ensureSignedInAnonymously() => fs.ensureSignedInAnonymously();

  DatabaseReference waitingRoomDocRef({
    required String sessionName,
    required String uid,
  }) => fs.waitingRoomDocRef(sessionName: sessionName, uid: uid);

  DatabaseReference waitingRoomCollection({required String sessionName}) =>
      fs.waitingRoomCollection(sessionName: sessionName);

  Future<void> createSessionDocIfNotExists({
    required String sessionName,
    required String hostUid,
  }) => fs.createSessionDocIfNotExists(
    sessionName: sessionName,
    hostUid: hostUid,
  );

  // --- zoom event subscription helpers ---
  List<StreamSubscription> addCoreEventListeners({
    required Future<void> Function(dynamic) onSessionJoin,
    required Future<void> Function(dynamic) onSessionLeave,
    required Future<void> Function(dynamic) onUserJoin,
    required Future<void> Function(dynamic) onUserLeave,
    required Future<void> Function(dynamic) onUserVideoStatusChanged,
    required Future<void> Function(dynamic) onUserAudioStatusChanged,
    required void Function(dynamic) onUserActiveAudioChanged,
    required void Function(dynamic) onShareContentChanged,
  }) {
    return [
      eventListener.addListener(EventType.onSessionJoin, onSessionJoin),
      eventListener.addListener(EventType.onSessionLeave, onSessionLeave),
      eventListener.addListener(EventType.onUserJoin, onUserJoin),
      eventListener.addListener(EventType.onUserLeave, onUserLeave),
      eventListener.addListener(
        EventType.onUserVideoStatusChanged,
        onUserVideoStatusChanged,
      ),
      eventListener.addListener(
        EventType.onUserAudioStatusChanged,
        onUserAudioStatusChanged,
      ),
      eventListener.addListener(
        EventType.onUserActiveAudioChanged,
        onUserActiveAudioChanged,
      ),
      eventListener.addListener(
        EventType.onShareContentChanged,
        onShareContentChanged,
      ),
    ];
  }
}
