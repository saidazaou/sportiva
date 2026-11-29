import 'dart:convert';

import 'package:file_picker/file_picker.dart';

import '../../data/remote/supabase_service.dart';

/// Sceglie un'immagine dal dispositivo e restituisce un URL utilizzabile:
/// - con Supabase: carica il file nello Storage e restituisce l'URL pubblico;
/// - in modalità locale: la converte in data URI salvato nel database locale
///   (limite 1,5 MB per non appesantire il database).
class MediaUploadResult {
  const MediaUploadResult({this.url, this.error});
  final String? url;
  final String? error;
}

Future<MediaUploadResult?> pickAndUploadImage(String folder) async {
  final file = await FilePicker.pickFile(type: FileType.image);
  if (file == null) return null;
  final bytes = await file.xFile.readAsBytes();
  final ext = (file.extension ?? 'jpg').toLowerCase();
  final mime = ext == 'png' ? 'image/png' : (ext == 'webp' ? 'image/webp' : 'image/jpeg');
  final remote = SupabaseService.instance;
  if (remote.isEnabled && remote.currentUser != null) {
    try {
      final url = await remote.uploadMedia(
        '$folder/${DateTime.now().millisecondsSinceEpoch}.$ext',
        bytes,
        contentType: mime,
      );
      return MediaUploadResult(url: url);
    } catch (e) {
      return MediaUploadResult(error: 'Caricamento non riuscito: $e');
    }
  }
  if (bytes.length > 1500 * 1024) {
    return const MediaUploadResult(error: 'Immagine troppo grande per la modalità locale (max 1,5 MB).');
  }
  return MediaUploadResult(url: 'data:$mime;base64,${base64Encode(bytes)}');
}
