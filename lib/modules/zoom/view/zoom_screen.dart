import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zoom_module/Modules/zoom/view_model/zoom_cubit.dart';
import 'package:zoom_module/Modules/zoom/view_model/zoom_state.dart';
import 'package:zoom_module/modules/zoom/view/host_lobby_screen.dart';
import 'package:zoom_module/modules/zoom/view/call_screen.dart';
import 'package:zoom_module/modules/zoom/view/participants_waiting_screen.dart';

class ZoomScreen extends StatelessWidget {
  const ZoomScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        final cubit = context.read<ZoomCubit>();
        if (cubit.state.isInSession) {
          await cubit.leaveSession();
          return false;
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: BlocConsumer<ZoomCubit, ZoomState>(
            listenWhen: (p, c) => p.waitingCount != c.waitingCount,
            listener: (context, state) {
              final cubit = context.read<ZoomCubit>();
              final isHost =
                  cubit.sessionDetails['roleType'] == 'host' ||
                  cubit.sessionDetails['roleType'] == '1';
              final lobbyFlag =
                  (cubit.sessionDetails['isLobbyRequired'] ?? 'false');
              final isLobbyRequired = lobbyFlag.toLowerCase() == 'true';

              if (isHost && isLobbyRequired && state.waitingCount > 0) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(
                        '${state.waitingCount} participant(s) waiting',
                      ),
                      behavior: SnackBarBehavior.floating,
                      action: SnackBarAction(
                        label: 'Admit Now',
                        onPressed: () {
                          showModalBottomSheet(
                            context: context,
                            backgroundColor: Colors.transparent,
                            isScrollControlled: true,
                            builder: (_) => HostAdmitScreen(
                              sessionName:
                                  cubit.sessionDetails['sessionName'] ?? ",",
                            ),
                          );
                        },
                      ),
                    ),
                  );
              }
            },
            builder: (context, state) {
              final cubit = context.read<ZoomCubit>();

              final isHost =
                  cubit.sessionDetails['roleType'] == 'host' ||
                  cubit.sessionDetails['roleType'] == '1';
              final lobbyFlag =
                  (cubit.sessionDetails['isLobbyRequired'] ?? 'false');
              final isLobbyRequired = lobbyFlag.toLowerCase() == 'true';

              // ---------- LOADING -------------
              if (!state.isInSession) {
                if (state.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.isWaiting) {
                  return ParticipantsWaitingScreen(
                    sessionName: cubit.sessionDetails['sessionName'] ?? '',
                    displayName: cubit.sessionDetails['displayName'] ?? '',
                    firebaseService: cubit.repo.fs,
                    onCancel: cubit.leaveSession,
                  );
                }
                return Center(
                  child: ElevatedButton(
                    onPressed: cubit.startOrRequest,
                    child: Text(
                      isHost
                          ? 'Start Session (Host)'
                          : isLobbyRequired
                          ? 'Request to Join'
                          : 'Join Session',
                    ),
                  ),
                );
              }

              // ---------- IN SESSION UI -------------
              if (state.users.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              return CallScreen(
                users: state.users,
                zoom: cubit.repo.zoom,
                isMuted: state.isMuted,
                isVideoOn: state.isVideoOn,
                isScreenSharing: state.isScreenSharing,
                onLeaveSession: cubit.leaveSession,
                onStateUpdate: (muted, video, screen) {
                  cubit.emit(
                    state.copyWith(
                      isMuted: muted,
                      isVideoOn: video,
                      isScreenSharing: screen,
                    ),
                  );
                },
                onSpeakerChange: cubit.setActiveSpeaker,
                sessionDetails: cubit.sessionDetails,
              );
            },
          ),
        ),
      ),
    );
  }
}
