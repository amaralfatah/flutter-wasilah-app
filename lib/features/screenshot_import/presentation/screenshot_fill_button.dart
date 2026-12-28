import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sararia_portfolio/core/theme/app_spacing.dart';
import 'package:sararia_portfolio/features/screenshot_import/data/gemini_screenshot_reader.dart';
import 'package:sararia_portfolio/features/screenshot_import/providers/screenshot_reader_provider.dart';
import 'package:sararia_portfolio/l10n/l10n_extensions.dart';

/// Tombol "Isi dari screenshot": pilih screenshot dari galeri, baca dengan
/// Gemini, lalu serahkan angkanya ke [onRead] untuk mengisi form. Tidak
/// tampil bila app dibangun tanpa API key Gemini.
class ScreenshotFillButton extends ConsumerStatefulWidget {
  const ScreenshotFillButton({
    required this.purpose,
    required this.assetName,
    required this.assetCode,
    required this.onRead,
    this.marketSymbol,
    this.enabled = true,
    this.centered = false,
    super.key,
  });

  final ScreenshotPurpose purpose;
  final String assetName;
  final String assetCode;
  final String? marketSymbol;
  final bool enabled;

  /// Pesan hasil di tengah (sheet beli/jual) atau rata kiri.
  final bool centered;

  /// Mengisi form; mengembalikan `false` bila tak satu angka pun bisa
  /// dipakai (mis. mata uangnya tidak cocok).
  final bool Function(ScreenshotReading reading) onRead;

  @override
  ConsumerState<ScreenshotFillButton> createState() =>
      _ScreenshotFillButtonState();
}

class _ScreenshotFillButtonState extends ConsumerState<ScreenshotFillButton> {
  bool _reading = false;

  /// Hasil terakhir, tampil di bawah tombol. Bukan snackbar: snackbar
  /// tertutup bottom sheet dan cepat hilang, padahal penjelasan AI perlu
  /// dibaca.
  String? _message;
  bool _isError = false;

  @override
  Widget build(BuildContext context) {
    if (ref.watch(screenshotReaderProvider) == null) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final message = _message;
    final centered = widget.centered;
    // Aksi teks hijau seperti "+ Aset baru": tenang, tidak bersaing dengan
    // tombol Simpan.
    final button = TextButton.icon(
      onPressed: widget.enabled && !_reading
          ? () => unawaited(_pickAndRead())
          : null,
      icon: _reading
          ? const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.document_scanner_outlined, size: 18),
      label: Text(
        _reading
            ? context.l10n.screenshotReadingLabel
            : context.l10n.screenshotFillButton,
      ),
    );
    if (message == null) {
      return button;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        button,
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: centered ? 0 : AppSpacing.md,
          ),
          child: Text(
            message,
            textAlign: centered ? TextAlign.center : TextAlign.start,
            style: theme.textTheme.bodySmall?.copyWith(
              color: _isError
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  void _show(String message, {required bool isError}) {
    if (mounted) {
      setState(() {
        _message = message;
        _isError = isError;
      });
    }
  }

  Future<void> _pickAndRead() async {
    final reader = ref.read(screenshotReaderProvider);
    if (reader == null) {
      return;
    }
    final l10n = context.l10n;
    final languageCode = Localizations.localeOf(context).languageCode;

    final XFile? file;
    try {
      // Tanpa metadata lengkap iOS tidak perlu izin akses seluruh galeri.
      // Diperkecil supaya unggahan ringan; angka tetap terbaca.
      file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
        requestFullMetadata: false,
      );
    } on Exception catch (_) {
      _show(l10n.screenshotPickFailedMessage, isError: true);
      return;
    }
    if (file == null || !mounted) {
      return;
    }

    setState(() {
      _reading = true;
      _message = null;
    });
    try {
      final reading = await reader.read(
        image: await file.readAsBytes(),
        mimeType: _mimeTypeOf(file),
        purpose: widget.purpose,
        assetName: widget.assetName,
        assetCode: widget.assetCode,
        marketSymbol: widget.marketSymbol,
        languageCode: languageCode,
      );
      if (!mounted) {
        return;
      }
      final feedback = reading.feedback;
      if (!reading.found || reading.isEmpty) {
        _show(
          feedback ?? l10n.screenshotNotFoundMessage(widget.assetName),
          isError: true,
        );
      } else if (!widget.onRead(reading)) {
        _show(
          feedback ?? l10n.screenshotUnusableMessage(widget.assetName),
          isError: true,
        );
      } else if (feedback != null) {
        _show(l10n.screenshotPartlyFilledMessage(feedback), isError: false);
      } else {
        _show(l10n.screenshotFilledMessage, isError: false);
      }
    } on ScreenshotQuotaException catch (_) {
      _show(l10n.screenshotQuotaMessage, isError: true);
    } on ScreenshotBusyException catch (_) {
      _show(l10n.screenshotBusyMessage, isError: true);
    } on ScreenshotReadException catch (error) {
      debugPrint('Baca screenshot gagal: ${error.message}');
      _show(l10n.screenshotReadFailedMessage, isError: true);
    } finally {
      if (mounted) {
        setState(() => _reading = false);
      }
    }
  }

  String _mimeTypeOf(XFile file) {
    final mimeType = file.mimeType;
    if (mimeType != null && mimeType.startsWith('image/')) {
      return mimeType;
    }
    final path = file.path.toLowerCase();
    if (path.endsWith('.png')) {
      return 'image/png';
    }
    if (path.endsWith('.webp')) {
      return 'image/webp';
    }
    if (path.endsWith('.heic')) {
      return 'image/heic';
    }
    return 'image/jpeg';
  }
}
