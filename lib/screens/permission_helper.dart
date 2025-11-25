import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';

class PermissionHelper {
  static Future<bool> requestStoragePermission() async {
    // Android versiyasiga qarab
    if (await Permission.photos.isGranted ||
        await Permission.storage.isGranted) {
      return true;
    }

    // Android 13+ uchun
    if (await Permission.photos.request().isGranted) {
      return true;
    }

    // Android 12 va past uchun
    if (await Permission.storage.request().isGranted) {
      return true;
    }

    return false;
  }

  static Future<bool> requestCameraPermission() async {
    if (await Permission.camera.isGranted) {
      return true;
    }

    return await Permission.camera.request().isGranted;
  }

  static Future<void> showPermissionDialog(BuildContext context) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Ruxsat kerak'),
        content: Text(
            'Rasmlar bilan ishlash uchun ruxsat berish kerak. Sozlamalarga o\'ting?'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Yo\'q'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: Text('Sozlamalar'),
          ),
        ],
      ),
    );
  }
}