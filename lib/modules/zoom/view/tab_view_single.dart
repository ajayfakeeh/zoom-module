import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk_user.dart';
import 'package:zoom_module/modules/zoom/view/tab_view_multiple.dart';
import 'package:zoom_module/modules/zoom/view/widget/floating_user_widget.dart';
import 'package:zoom_module/modules/zoom/view/widget/footer_button_widget.dart';
import 'package:zoom_module/modules/zoom/view/widget/user_name_bottom.dart';
import 'package:zoom_module/modules/zoom/view/widget/video_widget.dart';

class TabViewSingle extends StatefulWidget {
  final List<ZoomVideoSdkUser> users;
  final String? activeSpeakerId;
  final Function(String) onSpeakerChange;
  final bool isMuted;
  final bool isVideoOn;
  final bool isScreenSharing;
  final VoidCallback onLeaveSession;
  final Function(bool, bool, bool) onStateUpdate;
  final ZoomVideoSdk zoom;
  final bool isTabView;
  final Map<String, String> sessionDetails;

  const TabViewSingle({
    super.key,
    required this.users,
    this.activeSpeakerId,
    required this.onSpeakerChange,
    required this.isMuted,
    required this.isVideoOn,
    required this.isScreenSharing,
    required this.onLeaveSession,
    required this.onStateUpdate,
    required this.zoom,
    required this.isTabView,
    required this.sessionDetails,
  });

  @override
  State<TabViewSingle> createState() => _TabViewSingleState();
}

class _TabViewSingleState extends State<TabViewSingle> {
  ZoomVideoSdkUser? activeSpeaker;
  bool _isManualSpeakerChange = false;
  String? localUserId;

  @override
  void initState() {
    super.initState();
    findActiveSpeaker();
    identifyLocalUser();

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.black,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant TabViewSingle oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Skip auto speaker update if user changed it manually
    if (_isManualSpeakerChange) return;

    if (oldWidget.users != widget.users ||
        oldWidget.activeSpeakerId != widget.activeSpeakerId) {
      findActiveSpeaker();
    }
  }

  void findActiveSpeaker() {
    ZoomVideoSdkUser? newActiveSpeaker;

    if (widget.users.length == 2) {
      newActiveSpeaker = widget.users[1];
    } else if (widget.activeSpeakerId != null) {
      try {
        newActiveSpeaker = widget.users
            .firstWhere((user) => user.userId == widget.activeSpeakerId);
      } catch (_) {
        newActiveSpeaker = widget.users.first;
      }
    } else {
      newActiveSpeaker = widget.users.first;
    }

    if (newActiveSpeaker.userId != activeSpeaker?.userId) {
      setState(() {
        activeSpeaker = newActiveSpeaker;
      });
    }

    debugPrint(
        'Active speaker updated: ${activeSpeaker?.userId}, Total users: ${widget.users.length}');
  }

  Future<void> identifyLocalUser() async {
    final self = await widget.zoom.session.getMySelf();
    if (self != null) {
      setState(() {
        localUserId = self.userId;
      });
    }
  }

  void _handleManualSwitch(ZoomVideoSdkUser user) {
    setState(() {
      _isManualSpeakerChange = true;
      widget.onSpeakerChange(user.userId);
      activeSpeaker = user;

      // Optional: reset manual override after 10 seconds
      Future.delayed(const Duration(seconds: 10), () {
        if (mounted) {
          setState(() {
            _isManualSpeakerChange = false;
          });
        }
      });
    });
  }

  Future switchCamera() async {
    try {
      // Pass null to switch to next available camera (front/back)
      bool success = await widget.zoom.videoHelper.switchCamera(null);
      debugPrint('Camera switch success: $success');
    } catch (e) {
      debugPrint('Error switching camera: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.users.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (widget.users.length > 2) {
      return TabViewMultiple(
        users: widget.users,
        isMuted: widget.isMuted,
        isVideoOn: widget.isVideoOn,
        onLeaveSession: widget.onLeaveSession,
        isScreenSharing: widget.isScreenSharing,
        onStateUpdate: widget.onStateUpdate,
        zoom: widget.zoom,
        localUserId: localUserId ?? "",
        sessionDetails: widget.sessionDetails,
      );
    }

    final otherUsers = widget.users
        .where((user) => user.userId != activeSpeaker?.userId)
        .toList();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                if (activeSpeaker != null)
                  Positioned.fill(
                    child: VideoWidget(
                      user: activeSpeaker!,
                      isMainView: true,
                      onCameraFlip: switchCamera,
                      isLocalUser: activeSpeaker!.userId == localUserId,
                      isTabView: true,
                    ),
                  ),
                UserNameBottom(
                  userName: activeSpeaker?.userName ?? "",
                  position: 16,
                ),
                if (otherUsers.isNotEmpty)
                  Positioned(
                    bottom: 16,
                    right: 16,
                    child: FloatingUserWidget(
                      otherUsers: otherUsers,
                      onTap: _handleManualSwitch,
                      switchCamera: switchCamera,
                      localUserId: localUserId ?? "",
                    ),
                  ),
              ],
            ),
          ),
          FooterButtonWidget(
            isMuted: widget.isMuted,
            isVideoOn: widget.isVideoOn,
            isScreenSharing: widget.isScreenSharing,
            onLeaveSession: widget.onLeaveSession,
            zoom: widget.zoom,
            onStateUpdate: widget.onStateUpdate,
            users: widget.users,
            sessionDetails: widget.sessionDetails,
          ),
        ],
      ),
    );
  }
}
