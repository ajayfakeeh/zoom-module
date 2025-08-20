import 'package:flutter/material.dart';
import 'package:zoom_module/services/firebase_service.dart';

class ParticipantsWaitingScreen extends StatelessWidget {
  final String sessionName;
  final String displayName;
  final FirebaseService firebaseService;
  final Future<void> Function()? onCancel;

  const ParticipantsWaitingScreen({
    super.key,
    required this.sessionName,
    required this.displayName,
    required this.firebaseService,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.hourglass_bottom, color: Colors.white, size: 48),
          const SizedBox(height: 16),
          Text(
            'Hi $displayName,\nPlease wait while the host admits you.',
            style: const TextStyle(color: Colors.white, fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          const Text(
            'You’ll automatically join once approved.',
            style: TextStyle(color: Colors.white70, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          if (onCancel != null)
            OutlinedButton.icon(
              onPressed: onCancel,
              icon: const Icon(Icons.close, size: 18),
              label: const Text('Cancel Request'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white38),
              ),
            ),
        ],
      ),
    );
  }
}
