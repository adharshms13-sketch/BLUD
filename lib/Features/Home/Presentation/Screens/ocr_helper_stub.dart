import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'ocr_helper.dart';

Future<OcrResult?> platformProcessCertificate(BuildContext context, XFile image) async {
  throw UnsupportedError('Platform not supported');
}

Future<void> platformUploadCertificate(XFile image, Reference storageRef) async {
  throw UnsupportedError('Platform not supported');
}
