// lib/zoom_launcher.dart
// import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_zoom_videosdk/native/zoom_videosdk.dart';
import 'package:zoom_module/zoom_integration/services/zoom_singleton.dart';
import 'package:zoom_module/zoom_integration/video_chat.dart';

class ZoomLauncher {
  static bool isSDKInitialized = false;

  /// Initializes SDK (only once) and returns the Videochat widget.
  /// Throws on init failure.
  static Future<Widget> initializeAndGetVideoChatWidget({
    required String jwtToken,
    required Map<String, String> sessionDetails,
  }) async {
    if (!isSDKInitialized) {
      try {
        final initConfig = InitConfig(
          domain: "zoom.us",
          enableLog: true,
        );
        final result = await ZoomSDK.instance.initSdk(initConfig);
        debugPrint("SDK Init result: $result");

        if (result == "Success" ||
            result == "SDK is already initialized." ||
            result == "SDK initialized successfully") {
          isSDKInitialized = true;
        } else {
          // Fail loudly — do not allow proceeding to joinSession in bad state
          throw Exception("Zoom SDK init failed: $result");
        }
      } catch (e, st) {
        debugPrint("SDK initialization error: $e");
        isSDKInitialized = false; // don't lie about state
        rethrow;
      }
    }

    // Only return Videochat after successful init
    return Videochat(
      jwtToken: jwtToken,
      sessionDetails: sessionDetails,
    );
  }

  static void resetSDKState() {
    isSDKInitialized = false;
  }

  // Future<void> signInWithFirebase() async {
  //   await FirebaseAuth.instance.signInAnonymously();
  // }
}
