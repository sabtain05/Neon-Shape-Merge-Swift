import 'package:flutter/material.dart';

import '../engine/constants.dart';

Future<String?> showNeonNameModal(
  BuildContext context, {
  required String currentName,
  required bool isEdit,
}) {
  final TextEditingController controller =
      TextEditingController(text: isEdit ? currentName : '');

  return showDialog<String>(
    context: context,
    barrierDismissible: isEdit,
    barrierColor: const Color(0xCC060A16),
    builder: (ctx) {
      return Dialog(
        backgroundColor: const Color(0xF50F162C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: kNeonCyan.withValues(alpha: 0.55)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'NEON NETWORK',
                style: TextStyle(
                  color: kNeonCyan,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Enter your username for Global & Daily Leaderboards',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.68),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                maxLength: 15,
                autofocus: true,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'Type username...',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                  filled: true,
                  fillColor: const Color(0xF2080D1C),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: kNeonCyan.withValues(alpha: 0.45),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: kNeonCyan, width: 1.6),
                  ),
                ),
                onSubmitted: (value) => Navigator.of(ctx).pop(value),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white.withValues(alpha: 0.85),
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.28),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop(isEdit ? null : '');
                    },
                    child: Text(isEdit ? 'CANCEL' : 'GUEST'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kNeonCyan,
                        foregroundColor: const Color(0xFF06101F),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(controller.text),
                      child: const Text(
                        'SAVE & PLAY',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
