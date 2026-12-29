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
