import 'dart:convert';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Foto yang dipilih dari galeri.
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;

  /// Batas aman ukuran foto setelah dikecilkan. Base64 membuat data
  /// sekitar 4/3 kali lebih besar, dan Django menolak isi permintaan
  /// di atas 2,5 MB (DATA_UPLOAD_MAX_MEMORY_SIZE bawaan).
  static const maxBytes = 1800 * 1024;

  bool get isTooLarge => bytes.length > maxBytes;

  /// "data:image/png;base64,...." untuk field `photo` di API.
  String toDataUrl() {
    final lower = name.toLowerCase();
    final mime = lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
            ? 'image/webp'
            : 'image/jpeg';
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }
}

/// Fungsi pemilih foto. Bisa diganti di test supaya tidak membuka galeri.
typedef PhotoPicker = Future<PickedPhoto?> Function();

/// Membuka galeri (Android) atau dialog pilih file (Chrome).
/// Foto dikecilkan dulu supaya cepat dikirim. null jika dibatalkan.
Future<PickedPhoto?> pickStorePhoto() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1280,
    maxHeight: 1280,
    imageQuality: 80,
  );
  if (file == null) return null;
  return PickedPhoto(bytes: await file.readAsBytes(), name: file.name);
}