// lib/screens/scan/qr_scanner.dart
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'qr_scanner_mobile.dart';
import 'qr_scanner_web.dart';

class QRScannerScreen extends StatelessWidget {
  final bool captureOnly;

  const QRScannerScreen({super.key, this.captureOnly = false});

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb && (Platform.isIOS || Platform.isAndroid)) {
      return QRScannerMobile(captureOnly: captureOnly);
    } else {
      return QRScannerWeb(captureOnly: captureOnly);
    }
  }
}