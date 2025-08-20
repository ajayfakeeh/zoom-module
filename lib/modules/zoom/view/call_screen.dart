import 'package:flutter/material.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk_user.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zoom_module/modules/zoom/view/host_admit_screen.dart';
import 'package:zoom_module/modules/zoom/view/mobile_view_single.dart';
import 'package:zoom_module/modules/zoom/view/tab_view_single.dart';
import 'package:zoom_module/modules/zoom/view/widget/waiting_count_bottom.dart';
import 'package:zoom_module/Modules/zoom/view_model/zoom_cubit.dart';
import 'package:zoom_module/Modules/zoom/view_model/zoom_state.dart';

class CallScreen extends StatelessWidget {
  final List<ZoomVideoSdkUser> users;
  final ZoomVideoSdk zoom;
  final String? activeSpeakerId;
  final bool isMuted;
  final bool isVideoOn;
  final bool isScreenSharing;
  final VoidCallback onLeaveSession;
  final Function(bool muted, bool video, bool screen) onStateUpdate;
  final Function(String userId) onSpeakerChange;
  final Map<String, String> sessionDetails;

  const CallScreen({
    super.key,
    required this.users,
    required this.zoom,
    required this.isMuted,
    required this.isVideoOn,
    required this.isScreenSharing,
    required this.onLeaveSession,
    required this.onStateUpdate,
    required this.onSpeakerChange,
    this.activeSpeakerId,
    required this.sessionDetails,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final aspectRatio = size.width / size.height;
    final bool isTab = aspectRatio > 0.5;

    // derive role parameters
    final bool isHost =
        (sessionDetails['roleType'] ?? '').toLowerCase() == 'host' ||
        sessionDetails['roleType'] == '1' ||
        sessionDetails['roleType']?.toLowerCase() == 'admin';

    final bool isLobbyRequired =
        (sessionDetails['isLobbyRequired'] ?? 'false').toLowerCase() == 'true';

    return BlocBuilder<ZoomCubit, ZoomState>(
      builder: (context, state) {
        final waitingCount = state.waitingCount;

        final footerWaitingCountWidget = WaitingCountFooter(
          waitingCount: (isHost && isLobbyRequired) ? waitingCount : 0,
          onTapAdmit: (isHost && isLobbyRequired && waitingCount > 0)
              ? () {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    isScrollControlled: true,
                    builder: (_) => HostAdmitScreen(
                      sessionName: sessionDetails['sessionName'] ?? ",",
                    ),
                  );
                }
              : null,
        );

        if (users.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (isTab) {
          return Column(
            children: [
              Expanded(
                child: TabViewSingle(
                  users: users,
                  activeSpeakerId: activeSpeakerId,
                  onSpeakerChange: onSpeakerChange,
                  isMuted: isMuted,
                  isVideoOn: isVideoOn,
                  isScreenSharing: isScreenSharing,
                  onLeaveSession: onLeaveSession,
                  onStateUpdate: onStateUpdate,
                  zoom: zoom,
                  isTabView: true,
                  sessionDetails: sessionDetails,
                ),
              ),
              footerWaitingCountWidget,
            ],
          );
        }

        return Column(
          children: [
            Expanded(
              child: MobileViewSingle(
                users: users,
                activeSpeakerId: activeSpeakerId,
                onSpeakerChange: onSpeakerChange,
                isMuted: isMuted,
                isVideoOn: isVideoOn,
                isScreenSharing: isScreenSharing,
                onLeaveSession: onLeaveSession,
                onStateUpdate: onStateUpdate,
                zoom: zoom,
                sessionDetails: sessionDetails,
              ),
            ),
            footerWaitingCountWidget,
          ],
        );
      },
    );
  }
}
