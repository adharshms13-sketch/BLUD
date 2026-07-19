import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'ocr_helper_stub.dart'
    if (dart.library.io) 'ocr_helper_mobile.dart'
    if (dart.library.html) 'ocr_helper_web.dart';

class OcrResult {
  final String text;
  final DateTime donationDate;
  OcrResult({required this.text, required this.donationDate});
}

Future<OcrResult?> processCertificate(BuildContext context, XFile image) async {
  return await platformProcessCertificate(context, image);
}

Future<void> uploadCertificate(XFile image, Reference storageRef) async {
  await platformUploadCertificate(image, storageRef);
}
