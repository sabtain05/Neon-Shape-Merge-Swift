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
