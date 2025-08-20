// lib/models/zoom_session_model.dart
class ZoomSessionModel {
  final String appKey;
  final String appSecret;
  final Map<String, String> sessionDetails;

  ZoomSessionModel({
    required this.appKey,
    required this.appSecret,
    required this.sessionDetails,
  });
}
