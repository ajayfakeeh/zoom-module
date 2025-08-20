import 'package:equatable/equatable.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk_user.dart';

class ZoomState extends Equatable {
  final bool isLoading;
  final bool isInSession;

  final List<ZoomVideoSdkUser> users;
  final String? activeSpeakerId;
  final bool isMuted;
  final bool isVideoOn;
  final bool isScreenSharing;

  final bool isWaiting;
  final int waitingCount;
  final String? firebaseUid;
  final String? myWaitingDocPath;

  final String? error;

  const ZoomState({
    this.isLoading = false,
    this.isInSession = false,
    this.users = const [],
    this.activeSpeakerId,
    this.isMuted = true,
    this.isVideoOn = false,
    this.isScreenSharing = false,
    this.isWaiting = false,
    this.waitingCount = 0,
    this.firebaseUid,
    this.myWaitingDocPath,
    this.error,
  });

  ZoomState copyWith({
    bool? isLoading,
    bool? isInSession,
    List<ZoomVideoSdkUser>? users,
    String? activeSpeakerId,
    bool? isMuted,
    bool? isVideoOn,
    bool? isScreenSharing,
    bool? isWaiting,
    int? waitingCount,
    String? firebaseUid,
    String? myWaitingDocPath,
    String? error,
  }) {
    return ZoomState(
      isLoading: isLoading ?? this.isLoading,
      isInSession: isInSession ?? this.isInSession,
      users: users ?? this.users,
      activeSpeakerId: activeSpeakerId ?? this.activeSpeakerId,
      isMuted: isMuted ?? this.isMuted,
      isVideoOn: isVideoOn ?? this.isVideoOn,
      isScreenSharing: isScreenSharing ?? this.isScreenSharing,
      isWaiting: isWaiting ?? this.isWaiting,
      waitingCount: waitingCount ?? this.waitingCount,
      firebaseUid: firebaseUid ?? this.firebaseUid,
      myWaitingDocPath: myWaitingDocPath ?? this.myWaitingDocPath,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
    isLoading,
    isInSession,
    users,
    activeSpeakerId,
    isMuted,
    isVideoOn,
    isScreenSharing,
    isWaiting,
    waitingCount,
    firebaseUid,
    myWaitingDocPath,
    error,
  ];
}
