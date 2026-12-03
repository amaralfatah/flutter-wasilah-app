import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:gal/gal.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

typedef ShareFileDelegate =
    Future<ShareResult> Function({
      required String filePath,
      Rect? sharePositionOrigin,
    });

typedef SaveImageBytesDelegate =
    Future<void> Function({
      required Uint8List bytes,
      required String name,
    });

enum SaveGalleryResult { saved, permissionDenied }

/// Merender widget di dalam [RepaintBoundary] menjadi PNG resolusi tinggi lalu
/// membagikan lewat share sheet bawaan atau menyimpannya ke galeri perangkat.
class ShareImageExporter {
  const ShareImageExporter({
    ShareFileDelegate? shareFile,
    SaveImageBytesDelegate? saveImageBytes,
  }) : _shareFile = shareFile ?? _defaultShareFile,
       _saveImageBytes = saveImageBytes ?? _defaultSaveImageBytes;

  final ShareFileDelegate _shareFile;
  final SaveImageBytesDelegate _saveImageBytes;

  static Future<ShareResult> _defaultShareFile({
    required String filePath,
    Rect? sharePositionOrigin,
  }) {
    return SharePlus.instance.share(
      ShareParams(
        files: [XFile(filePath, mimeType: 'image/png')],
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  static Future<void> _defaultSaveImageBytes({
    required Uint8List bytes,
    required String name,
  }) {
    return Gal.putImageBytes(bytes, name: name);
  }

  /// Menangkap [boundaryKey] sebagai PNG pada [pixelRatio] (default `3.0`
  /// agar hasilnya tajam di layar retina & sosial media).
  Future<Uint8List> capturePng(
    GlobalKey boundaryKey, {
    double pixelRatio = 3.0,
  }) async {
    final renderObject = boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      throw StateError('Share card boundary is not ready to capture.');
    }

    final image = await renderObject.toImage(pixelRatio: pixelRatio);
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Failed to encode share card image as PNG.');
      }
      return byteData.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<ShareResult> exportAndShare({
    required GlobalKey boundaryKey,
    required String fileName,
    Rect? sharePositionOrigin,
    double pixelRatio = 3.0,
  }) async {
    final pngBytes = await capturePng(boundaryKey, pixelRatio: pixelRatio);
    final tempDir = await getTemporaryDirectory();
    final safeName = fileName.endsWith('.png') ? fileName : '$fileName.png';
    final file = File(p.join(tempDir.path, safeName));
    await file.writeAsBytes(pngBytes, flush: true);
    return _shareFile(
      filePath: file.path,
      sharePositionOrigin: sharePositionOrigin,
    );
  }

  /// Menyimpan kartu PNG langsung ke galeri perangkat.
  Future<SaveGalleryResult> saveToGallery({
    required GlobalKey boundaryKey,
    required String fileName,
    double pixelRatio = 3.0,
  }) async {
    final pngBytes = await capturePng(boundaryKey, pixelRatio: pixelRatio);
    final baseName = fileName.endsWith('.png')
        ? fileName.substring(0, fileName.length - 4)
        : fileName;
    try {
      await _saveImageBytes(bytes: pngBytes, name: baseName);
      return SaveGalleryResult.saved;
    } on GalException catch (error) {
      if (error.type == GalExceptionType.permissionDenied) {
        return SaveGalleryResult.permissionDenied;
      }
      rethrow;
    }
  }
}
