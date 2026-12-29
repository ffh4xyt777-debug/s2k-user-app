import 'package:flutter/material.dart';

class UserMessage {
  static void show(BuildContext context, String message, {String type = 'info'}) {
    if (!context.mounted) return;

    Color bgColor;
    Color iconColor;
    IconData icon;

    if (type == 'success') {
      bgColor = const Color(0xFF143D14);
      iconColor = Colors.greenAccent;
      icon = Icons.check_circle;
    } else if (type == 'error') {
      bgColor = const Color(0xFF3D1414);
      iconColor = Colors.redAccent;
      icon = Icons.error_outline;
    } else {
      bgColor = const Color(0xFF2A1F08);
      iconColor = Colors.amber;
      icon = Icons.info_outline;
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: iconColor.withOpacity(0.5)),
        ),
        duration: const Duration(seconds: 2),
        margin: const EdgeInsets.all(16),
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
