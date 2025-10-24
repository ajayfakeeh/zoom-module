import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
// import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:flutter_zoom_videosdk/native/zoom_videosdk_user.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk_event_listener.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:zoom_module/zoom_integration/lobby/host_admit_screen.dart';
import 'package:zoom_module/zoom_integration/lobby/waiting_count.dart';
import 'package:zoom_module/zoom_integration/mobile_view_single.dart';
import 'package:zoom_module/zoom_integration/services/zoom_singleton.dart';
import 'package:zoom_module/zoom_integration/tab_view_single.dart';
import 'package:zoom_module/zoom_integration/services/firebase_service.dart';
import 'package:zoom_module/zoom_integration/utils/chat_manager.dart';
import 'package:zoom_module/zoom_integration/utils/jwt.dart';
import 'package:zoom_module/zoom_integration/waiting_lobby/view/participants_waiting_screen.dart';
import 'package:zoom_module/zoom_integration/zoom_launcher.dart';

class Videochat extends StatefulWidget {
  final String jwtToken;
  final Map<String, String> sessionDetails;

  const Videochat({
    super.key,
    required this.jwtToken,
    required this.sessionDetails,
  });

  @override
  State<Videochat> createState() => _VideochatState();
}

class _VideochatState extends State<Videochat> {
  final zoom = ZoomSDK.instance;
  final eventListener = ZoomVideoSdkEventListener();

  bool isInSession = false;
  bool isLoading = false;

  List<ZoomVideoSdkUser> users = [];
  String? activeSpeakerId;
  bool isMuted = true;
  bool isVideoOn = false;
  bool isScreenSharing = false;
  List<StreamSubscription> subscriptions = [];

  // final FirebaseService fs = FirebaseService();

  // String? _firebaseUid;
  // DatabaseReference? _myWaitingDocRef;
  StreamSubscription? _myWaitingSub;
  bool _isWaiting = false;

  // Host waiting-room listener & counter
  StreamSubscription? _waitingRoomListener;
  int _waitingCount = 0;
  DateTime _lastSnackShownAt = DateTime.fromMillisecondsSinceEpoch(0);

  bool get _isHost {
    final role = widget.sessionDetails['roleType'] ?? '';
    return role.toLowerCase() == 'host' ||
        role == '1' ||
        role.toLowerCase() == 'admin';
  }

  bool get _isLobbyRequired {
    final lobbyFlag = widget.sessionDetails['isLobbyRequired'] ?? 'false';
    return lobbyFlag.toLowerCase() == 'true';
  }

  @override
  void initState() {
    super.initState();
    _initFirebase();
    if (Platform.isAndroid) _checkPermissions();

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.black,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarIconBrightness: Brightness.light,
    ));
  }

  // Future<void> _initFirebase() async {
  //   try {
  //     _firebaseUid = await fs.ensureSignedInAnonymously();
  //     if (_isHost && _isLobbyRequired) {
  //       await fs.createSessionDocIfNotExists(
  //         sessionName: widget.sessionDetails['sessionName']!,
  //         hostUid: _firebaseUid!,
  //       );
  //     }
  //     if (mounted) setState(() {});
  //   } catch (e) {
  //     debugPrint("Firebase init error: $e");
  //   }
  // }

  @override
  void dispose() {
    _stopWaitingRoomListener();
    _withdrawRequest();
    _leaveSession();
    super.dispose();
  }

  Future<void> _withdrawRequest() async {
    try {
      await _myWaitingSub?.cancel();
      _myWaitingSub = null;

      if (_myWaitingDocRef != null) {
        await _myWaitingDocRef!.remove();
        _myWaitingDocRef = null;
      }
    } catch (e) {
      debugPrint('withdraw request error: $e');
    } finally {
      if (mounted) {
        setState(() => _isWaiting = false);
      }
    }
  }

  Future<void> _checkPermissions() async {
    await Permission.camera.request();
    await Permission.microphone.request();
  }

  void _setupEventListeners() {
    subscriptions = [
      eventListener.addListener(EventType.onSessionJoin, _handleSessionJoin),
      eventListener.addListener(EventType.onSessionLeave, _handleSessionLeave),
      eventListener.addListener(EventType.onUserJoin, _updateUserList),
      eventListener.addListener(EventType.onUserLeave, _updateUserList),
      eventListener.addListener(
          EventType.onUserVideoStatusChanged, _handleVideoChange),
      eventListener.addListener(
          EventType.onUserAudioStatusChanged, _handleAudioChange),
      eventListener.addListener(
          EventType.onUserActiveAudioChanged, _handleActiveSpeakerChange),
      eventListener.addListener(
          EventType.onShareContentChanged, _handleShareChange),
    ];
  }

  Future<void> _handleSessionJoin(dynamic data) async {
    if (!mounted) return;

    final mySelf = ZoomVideoSdkUser.fromJson(jsonDecode(data['sessionUser']));
    final remoteUsers = await zoom.session.getRemoteUsers() ?? [];
    final isMutedState = await mySelf.audioStatus?.isMuted() ?? true;
    final isVideoOnState = await mySelf.videoStatus?.isOn() ?? false;

    ChatManager().initialize(mySelf.userId, eventListener);
    WakelockPlus.enable();

    setState(() {
      isInSession = true;
      isLoading = false;
      isMuted = isMutedState;
      isVideoOn = isVideoOnState;
      users = [mySelf, ...remoteUsers];
      _isWaiting = false;
    });

    if (_isHost && _isLobbyRequired) _startWaitingRoomListener();
  }

  Future<void> _handleSessionLeave(dynamic data) async {
    _leaveSession();
  }

  Future<void> _updateUserList(dynamic data) async {
    if (!mounted) return;

    final mySelf = await zoom.session.getMySelf();
    if (mySelf == null) return;

    final remoteUsers = await zoom.session.getRemoteUsers() ?? [];
    final allUsers = [mySelf, ...remoteUsers];

    setState(() {
      users = List<ZoomVideoSdkUser>.from(allUsers);
    });
  }

  Future<void> _handleVideoChange(dynamic data) async {
    if (!mounted) return;

    final mySelf = await zoom.session.getMySelf();
    final videoOn = await mySelf?.videoStatus?.isOn() ?? false;
    final remoteUsers = await zoom.session.getRemoteUsers() ?? [];
    final allUsers = [mySelf!, ...remoteUsers];

    setState(() {
      isVideoOn = videoOn;
      users = List<ZoomVideoSdkUser>.from(allUsers);
    });
  }

  Future<void> _handleAudioChange(dynamic data) async {
    if (!mounted) return;
    final mySelf = await zoom.session.getMySelf();
    final muted = await mySelf?.audioStatus?.isMuted() ?? true;
    setState(() {
      isMuted = muted;
    });
  }

  void _handleActiveSpeakerChange(dynamic data) {
    if (!mounted) return;
    final String? userId = data['userId'] as String?;
    setState(() {
      activeSpeakerId = userId;
    });
  }

  void _handleShareChange(dynamic data) {
    if (!mounted) return;
    final bool sharing = data['isSharing'] ?? false;
    setState(() {
      isScreenSharing = sharing;
    });
  }

  void _startWaitingRoomListener() {
    if (!_isHost || !_isLobbyRequired) return;
    _stopWaitingRoomListener();

    final waitingRef = fs.waitingRoomCollection(
      sessionName: widget.sessionDetails['sessionName']!,
    );

    _waitingRoomListener = waitingRef.onValue.listen((event) {
      if (!mounted) return;

      final value = event.snapshot.value;
      int newCount = 0;

      if (value is Map) {
        newCount = value.entries
            .where((e) => e.value is Map && (e.value['status'] == 'waiting'))
            .length;
      }

      if (_waitingCount != newCount) {
        setState(() => _waitingCount = newCount);

        final now = DateTime.now();
        final elapsed = now.difference(_lastSnackShownAt);
        if (newCount > 0 && elapsed.inSeconds >= 2) {
          _lastSnackShownAt = now;

          final messenger = ScaffoldMessenger.of(context);
          messenger.hideCurrentSnackBar();

          messenger.showSnackBar(
            SnackBar(
              content: Text('$newCount participant(s) waiting'),
              action: SnackBarAction(
                label: 'Admit Now',
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    isScrollControlled: true,
                    builder: (context) => HostAdmitScreen(
                      sessionName: widget.sessionDetails['sessionName'] ?? ",",
                    ),
                  );
                },
              ),
              duration: const Duration(seconds: 3),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    });
  }

  void _stopWaitingRoomListener() {
    _waitingRoomListener?.cancel();
    _waitingRoomListener = null;
    _waitingCount = 0;
  }

  Future<void> startSession() async {
    if (isLoading || isInSession) return;

    setState(() {
      isLoading = true;
    });

    try {
      for (var sub in subscriptions) {
        sub.cancel();
      }
      subscriptions.clear();

      // final token = generateJwt(
      //   widget.sessionDetails['sessionName']!,
      //   widget.sessionDetails['roleType']!,
      //   widget.appKey,
      //   widget.appSecret,
      // );
      _setupEventListeners();

      // ensure SDK was initialised
      if (!ZoomLauncher.isSDKInitialized) {
        debugPrint('Aborting join: SDK not initialised');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Zoom SDK is not initialised yet')),
        );
        setState(() => isLoading = false);
        return;
      }

      await zoom.joinSession(
        JoinSessionConfig(
          sessionName: widget.sessionDetails['sessionName']!,
          sessionPassword: widget.sessionDetails['sessionPassword']!,
          token: widget.jwtToken,
          userName: widget.sessionDetails['displayName']!,
          audioOptions: {"connect": true, "mute": true},
          videoOptions: {"localVideoOn": true},
          sessionIdleTimeoutMins:
              int.parse(widget.sessionDetails['sessionTimeout']!),
        ),
      );
    } catch (e) {
      debugPrint('Error joining session: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _leaveSession() async {
    WakelockPlus.disable();

    _stopWaitingRoomListener();

    for (var sub in subscriptions) {
      sub.cancel();
    }
    subscriptions.clear();

    if (isInSession) {
      try {
        await zoom.leaveSession(_isHost ? true : false);
      } catch (e) {
        debugPrint('Error leaving session: $e');
      }
    }

    if (mounted) {
      setState(() {
        isInSession = false;
        isLoading = false;
        users = [];
        activeSpeakerId = null;
        isMuted = true;
        isVideoOn = false;
        isScreenSharing = false;
        _isWaiting = false;
      });
    }
    ChatManager().dispose();
  }

  Future<void> _requestJoinViaFirebase() async {
    if (_firebaseUid == null) {
      await _initFirebase();
    }

    final sessionName = widget.sessionDetails['sessionName']!;
    final displayName = widget.sessionDetails['displayName'] ?? 'Guest';

    try {
      _myWaitingDocRef = fs.waitingRoomDocRef(
        sessionName: sessionName,
        uid: _firebaseUid!,
      );

      await _myWaitingDocRef!.update({
        'uid': _firebaseUid,
        'displayName': displayName,
        'status': 'waiting',
        'joinedAt': ServerValue.timestamp,
      });

      if (mounted) setState(() => _isWaiting = true);

      await _myWaitingSub?.cancel();
      _myWaitingSub = _myWaitingDocRef!.onValue.listen((event) async {
        if (!event.snapshot.exists) return;
        final data = event.snapshot.value;
        if (data is! Map) return;

        final status = (data['status'] as String?) ?? 'waiting';
        if (status == 'approved') {
          await _myWaitingSub?.cancel();
          _myWaitingSub = null;
          await startSession();
        } else if (status == 'denied') {
          await _myWaitingSub?.cancel();
          _myWaitingSub = null;
          if (mounted) {
            setState(() => _isWaiting = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Host denied your request')),
            );
          }
        }
      });
    } catch (e) {
      debugPrint("Error in _requestJoinViaFirebase: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    final aspectRatio = screen.width / screen.height;

    return WillPopScope(
      onWillPop: () async {
        if (isInSession) {
          await _leaveSession();
          return false;
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: isInSession == false
              ? isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _isWaiting
                      ? ParticipantsWaitingScreen(
                          // sessionName:
                          //     widget.sessionDetails['sessionName'] ?? "",
                          displayName:
                              widget.sessionDetails['displayName'] ?? "",
                          firebaseService: fs,
                          onCancel: _withdrawRequest,
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ElevatedButton(
                              onPressed: _isHost
                                  ? startSession
                                  : _isLobbyRequired
                                      ? _requestJoinViaFirebase
                                      : startSession,
                              child: Text(
                                _isHost
                                    ? 'Start Session (Host)'
                                    : _isLobbyRequired
                                        ? 'Request to Join'
                                        : 'Join Session',
                              ),
                            ),
                          ],
                        )
              : isInSession && users.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : aspectRatio > .5
                      ? Column(
                          children: [
                            Expanded(
                              child: TabViewSingle(
                                users: users,
                                activeSpeakerId: activeSpeakerId,
                                onSpeakerChange: (userId) {
                                  setState(() => activeSpeakerId = userId);
                                },
                                isMuted: isMuted,
                                isVideoOn: isVideoOn,
                                isScreenSharing: isScreenSharing,
                                onLeaveSession: _leaveSession,
                                zoom: zoom,
                                isTabView: true,
                                onStateUpdate: (muted, video, screen) {
                                  setState(() {
                                    isMuted = muted;
                                    isVideoOn = video;
                                    isScreenSharing = screen;
                                  });
                                },
                                sessionDetails: widget.sessionDetails,
                              ),
                            ),
                            WaitingCountFooter(
                              waitingCount: _isHost && _isLobbyRequired
                                  ? _waitingCount
                                  : 0,
                              onTapAdmit: _isHost &&
                                      _isLobbyRequired &&
                                      _waitingCount > 0
                                  ? () {
                                      showModalBottomSheet(
                                        context: context,
                                        backgroundColor: Colors.transparent,
                                        isScrollControlled: true,
                                        builder: (context) => HostAdmitScreen(
                                          sessionName: widget.sessionDetails[
                                                  'sessionName'] ??
                                              ",",
                                        ),
                                      );
                                    }
                                  : null,
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            Expanded(
                              child: MobileViewSingle(
                                users: users,
                                activeSpeakerId: activeSpeakerId,
                                onSpeakerChange: (userId) {
                                  setState(() => activeSpeakerId = userId);
                                },
                                isMuted: isMuted,
                                isVideoOn: isVideoOn,
                                isScreenSharing: isScreenSharing,
                                onLeaveSession: _leaveSession,
                                zoom: zoom,
                                onStateUpdate: (muted, video, screen) {
                                  setState(() {
                                    isMuted = muted;
                                    isVideoOn = video;
                                    isScreenSharing = screen;
                                  });
                                },
                                sessionDetails: widget.sessionDetails,
                              ),
                            ),
                            WaitingCountFooter(
                              waitingCount: _isHost && _isLobbyRequired
                                  ? _waitingCount
                                  : 0,
                              onTapAdmit: _isHost &&
                                      _isLobbyRequired &&
                                      _waitingCount > 0
                                  ? () {
                                      showModalBottomSheet(
                                        context: context,
                                        backgroundColor: Colors.transparent,
                                        isScrollControlled: true,
                                        builder: (context) => HostAdmitScreen(
                                          sessionName: widget.sessionDetails[
                                                  'sessionName'] ??
                                              ",",
                                        ),
                                      );
                                    }
                                  : null,
                            ),
                          ],
                        ),
        ),
      ),
    );
  }
}
