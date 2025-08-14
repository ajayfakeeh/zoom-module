import 'package:flutter/material.dart';

class WaitingCountFooter extends StatelessWidget {
  final int waitingCount;
  final VoidCallback? onTapAdmit;

  const WaitingCountFooter({
    super.key,
    required this.waitingCount,
    this.onTapAdmit,
  });

  @override
  Widget build(BuildContext context) {
    if (waitingCount <= 0) return const SizedBox.shrink();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTapAdmit,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: const BoxDecoration(
            color: Colors.black54,
            border: Border(
              top: BorderSide(color: Colors.white24, width: 0.5),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.hourglass_bottom, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$waitingCount participant(s) waiting for approval'
                      '${onTapAdmit != null ? ' • Tap to admit' : ''}',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
