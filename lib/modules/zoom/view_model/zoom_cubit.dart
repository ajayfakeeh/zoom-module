import 'dart:async';
import 'dart:convert';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk_user.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:zoom_module/Modules/zoom/repository/zoom_repository.dart';
import 'package:zoom_module/Modules/zoom/view_model/zoom_state.dart';
import 'package:zoom_module/utils/chat_manager.dart';
import 'package:zoom_module/utils/jwt.dart';

class ZoomCubit extends Cubit<ZoomState> {
  final ZoomRepository repo;
  final String appKey;
  final String appSecret;
  final Map<String, String> sessionDetails;

  List<StreamSubscription> _subs = [];
  StreamSubscription? _waitingListener;
  StreamSubscription? _myWaitingSub;
  DateTime _lastSnackAt = DateTime.fromMillisecondsSinceEpoch(0);

  ZoomCubit({
    required this.repo,
    required this.appKey,
    required this.appSecret,
    required this.sessionDetails,
  }) : super(const ZoomState()) {
    _bootstrap();
  }

  bool get _isHost {
    final role = sessionDetails['roleType'] ?? '';
    return role.toLowerCase() == 'host' ||
        role == '1' ||
        role.toLowerCase() == 'admin';
  }

  bool get _isLobbyRequired {
    final flag = sessionDetails['isLobbyRequired'] ?? 'false';
    return flag.toLowerCase() == 'true';
  }

  Future<void> _bootstrap() async {
    emit(state.copyWith(isLoading: true));
    await _checkPermissions();

    await repo.initSdk(domain: 'zoom.us');

    final uid = await repo.ensureSignedInAnonymously();
    if (_isHost && _isLobbyRequired && uid != null) {
      await repo.createSessionDocIfNotExists(
        sessionName: sessionDetails['sessionName']!,
        hostUid: uid,
      );
    }
    emit(state.copyWith(firebaseUid: uid, isLoading: false));
  }

  Future<void> _checkPermissions() async {
    await Permission.camera.request();
    await Permission.microphone.request();
  }

  // Public actions
  Future<void> startOrRequest() async {
    if (_isHost) {
      return startSession();
    }
    if (_isLobbyRequired) {
      return _requestJoinViaFirebase();
    }
    return startSession();
  }

  Future<void> startSession() async {
    if (state.isLoading || state.isInSession) return;
    emit(state.copyWith(isLoading: true));

    try {
      for (final s in _subs) {
        await s.cancel();
      }
      _subs.clear();

      final token = generateJwt(
        sessionDetails['sessionName']!,
        sessionDetails['roleType']!,
        appKey,
        appSecret,
      );

      _subs = repo.addCoreEventListeners(
        onSessionJoin: _onSessionJoin,
        onSessionLeave: _onSessionLeave,
        onUserJoin: _onUserListChange,
        onUserLeave: _onUserListChange,
        onUserVideoStatusChanged: _onVideoChange,
        onUserAudioStatusChanged: _onAudioChange,
        onUserActiveAudioChanged: _onActiveSpeaker,
        onShareContentChanged: _onShareChange,
      );

      await repo.joinSession(
        JoinSessionConfig(
          sessionName: sessionDetails['sessionName']!,
          sessionPassword: sessionDetails['sessionPassword']!,
          token: token,
          userName: sessionDetails['displayName']!,
          audioOptions: {"connect": true, "mute": true},
          videoOptions: {"localVideoOn": true},
          sessionIdleTimeoutMins: int.parse(sessionDetails['sessionTimeout']!),
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: 'Join failed: $e'));
    }
  }

  Future<void> leaveSession() async {
    try {
      WakelockPlus.disable();
      await _stopWaitingListener();
      await _withdrawRequestInternal();
      for (final s in _subs) {
        await s.cancel();
      }
      _subs.clear();

      if (state.isInSession) {
        await repo.leaveSession(endForAll: _isHost);
      }
    } catch (e) {
      // ignore
    } finally {
      ChatManager().dispose();
      emit(const ZoomState());
    }
  }

  // Firebase Request/Lobby (participant)
  Future<void> _requestJoinViaFirebase() async {
    if (state.firebaseUid == null) {
      final uid = await repo.ensureSignedInAnonymously();
      emit(state.copyWith(firebaseUid: uid));
    }

    final ref = repo.waitingRoomDocRef(
      sessionName: sessionDetails['sessionName']!,
      uid: state.firebaseUid!,
    );

    await ref.update({
      'uid': state.firebaseUid,
      'displayName': sessionDetails['displayName'] ?? 'Guest',
      'status': 'waiting',
      'joinedAt': ServerValue.timestamp,
    });

    emit(state.copyWith(isWaiting: true, myWaitingDocPath: ref.path));

    await _myWaitingSub?.cancel();
    _myWaitingSub = ref.onValue.listen((event) async {
      final data = event.snapshot.value;
      if (data is! Map) return;
      final status = (data['status'] as String?) ?? 'waiting';
      if (status == 'approved') {
        await _myWaitingSub?.cancel();
        await startSession();
      } else if (status == 'denied') {
        await _myWaitingSub?.cancel();
        emit(state.copyWith(isWaiting: false));
      }
    });
  }

  Future<void> _withdrawRequestInternal() async {
    try {
      await _myWaitingSub?.cancel();
      _myWaitingSub = null;
      if (state.myWaitingDocPath != null) {
        await repo
            .waitingRoomDocRef(
              sessionName: sessionDetails['sessionName']!,
              uid: state.firebaseUid!,
            )
            .remove();
      }
    } catch (_) {
    } finally {
      emit(state.copyWith(isWaiting: false, myWaitingDocPath: null));
    }
  }

  // Host waiting count
  Future<void> _startWaitingListener() async {
    if (!_isHost || !_isLobbyRequired) return;
    await _stopWaitingListener();

    final ref = repo.waitingRoomCollection(
      sessionName: sessionDetails['sessionName']!,
    );

    _waitingListener = ref.onValue.listen((event) {
      int count = 0;
      final value = event.snapshot.value;
      if (value is Map) {
        count = value.entries
            .where((e) => e.value is Map && (e.value['status'] == 'waiting'))
            .length;
      }
      if (state.waitingCount != count) {
        emit(state.copyWith(waitingCount: count));
        _lastSnackAt = DateTime.now();
      }
    });
  }

  Future<void> _stopWaitingListener() async {
    await _waitingListener?.cancel();
    emit(state.copyWith(waitingCount: 0));
  }

  // Zoom event callbacks
  Future<void> _onSessionJoin(dynamic data) async {
    final me = ZoomVideoSdkUser.fromJson(jsonDecode(data['sessionUser']));
    final remote = await repo.getRemoteUsers();
    final muted = await me.audioStatus?.isMuted() ?? true;
    final videoOn = await me.videoStatus?.isOn() ?? false;

    ChatManager().initialize(me.userId, repo.eventListener);
    WakelockPlus.enable();

    emit(
      state.copyWith(
        isInSession: true,
        isLoading: false,
        isMuted: muted,
        isVideoOn: videoOn,
        users: [me, ...remote],
        isWaiting: false,
      ),
    );

    if (_isHost && _isLobbyRequired) {
      await _startWaitingListener();
    }
  }

  Future<void> _onSessionLeave(dynamic _) async => leaveSession();

  Future<void> _onUserListChange(dynamic _) async {
    final me = await repo.getMySelf();
    if (me == null) return;
    final remote = await repo.getRemoteUsers();
    emit(state.copyWith(users: [me, ...remote]));
  }

  Future<void> _onVideoChange(dynamic _) async {
    final me = await repo.getMySelf();
    final on = await me?.videoStatus?.isOn() ?? false;
    final remote = await repo.getRemoteUsers();
    emit(state.copyWith(isVideoOn: on, users: [me!, ...remote]));
  }

  Future<void> _onAudioChange(dynamic _) async {
    final me = await repo.getMySelf();
    final muted = await me?.audioStatus?.isMuted() ?? true;
    emit(state.copyWith(isMuted: muted));
  }

  Future<void> toggleAudio() async {
    final me = await repo.getMySelf();
    if (me?.audioStatus == null) return;
    final isMuted = await me!.audioStatus!.isMuted();
    if (isMuted) {
      await repo.zoom.audioHelper.unMuteAudio(me.userId);
    } else {
      await repo.zoom.audioHelper.muteAudio(me.userId);
    }
    emit(state.copyWith(isMuted: !isMuted));
  }

  Future<void> toggleVideo() async {
    final me = await repo.getMySelf();
    if (me?.videoStatus == null) return;
    final isOn = await me!.videoStatus!.isOn();
    if (isOn) {
      await repo.zoom.videoHelper.stopVideo();
    } else {
      await repo.zoom.videoHelper.startVideo();
    }
    emit(state.copyWith(isVideoOn: !isOn));
  }

  Future<void> toggleScreenShare() async {
    final sharing = state.isScreenSharing;
    if (sharing) {
      await repo.zoom.shareHelper.stopShare();
    } else {
      await repo.zoom.shareHelper.shareScreen();
    }
    emit(state.copyWith(isScreenSharing: !sharing));
  }

  void _onActiveSpeaker(dynamic data) {
    emit(state.copyWith(activeSpeakerId: data['userId'] as String?));
  }

  void setActiveSpeaker(String? userId) {
    emit(state.copyWith(activeSpeakerId: userId));
  }

  void _onShareChange(dynamic data) {
    emit(state.copyWith(isScreenSharing: (data['isSharing'] ?? false)));
  }

  @override
  Future<void> close() async {
    await leaveSession();
    return super.close();
  }
}
