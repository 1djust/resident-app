import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Utility for capturing widgets as images and sharing via system share sheet.
class ShareUtils {
  /// Capture a widget wrapped in a RepaintBoundary and share as PNG.
  ///
  /// Usage:
  /// 1. Wrap your target widget in `RepaintBoundary(key: _boundaryKey)`
  /// 2. Call `ShareUtils.shareWidget(_boundaryKey, title: 'Report')`
  static Future<void> shareWidget(
    GlobalKey boundaryKey, {
    String title = 'Report',
    double pixelRatio = 3.0,
  }) async {
    try {
      final boundary =
          boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final directory = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath =
          '${directory.path}/${title.replaceAll(' ', '_')}_$timestamp.png';
      final file = File(filePath);

      await file.writeAsBytes(byteData.buffer.asUint8List());

      await Share.shareXFiles(
        [XFile(filePath)],
        subject: title,
        text: '$title — Generated from JustIn Admin',
      );
    } catch (e) {
      debugPrint('ShareUtils error: $e');
    }
  }

  /// Share plain text content via system share sheet.
  static Future<void> shareText({
    required String text,
    String subject = 'JustIn Report',
  }) async {
    await Share.share(text, subject: subject);
  }
}
