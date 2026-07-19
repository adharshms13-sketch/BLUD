import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'ocr_helper.dart';

Future<OcrResult?> platformProcessCertificate(BuildContext context, XFile image) async {
  // Since OCR is not supported on Web, prompt the user for the donation date manually.
  final DateTime? selectedDate = await showDatePicker(
    context: context,
    initialDate: DateTime.now(),
    firstDate: DateTime(2000),
    lastDate: DateTime.now(),
    helpText: "Select Donation Date (OCR not supported on Web)",
    builder: (BuildContext context, Widget? child) {
      return Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Colors.red,
            onPrimary: Colors.white,
            onSurface: Colors.black,
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
          ),
        ),
        child: child!,
      );
    },
  );

  if (selectedDate == null) {
    return null;
  }

  return OcrResult(
    text: "Web Manual Verification. Selected Date: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}",
    donationDate: selectedDate,
  );
}

Future<void> platformUploadCertificate(XFile image, Reference storageRef) async {
  final bytes = await image.readAsBytes();
  await storageRef.putData(bytes);
}
