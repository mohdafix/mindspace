import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final mediaStorageProvider = Provider<MediaStorage>((ref) => MediaStorage());

class MediaStorage {
  final FirebaseStorage _storage;

  MediaStorage({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  Reference _userMediaRef(String userId, String filename) =>
      _storage.ref('users/$userId/media/$filename');

  Future<String> uploadImage(
    String userId,
    String filename,
    Uint8List bytes, {
    String contentType = 'image/jpeg',
  }) async {
    final ref = _userMediaRef(userId, filename);
    await ref.putData(bytes, SettableMetadata(contentType: contentType));
    return ref.getDownloadURL();
  }

  Future<Uint8List> downloadBytes(String url) async {
    final ref = _storage.refFromURL(url);
    final data = await ref.getData();
    if (data == null) throw Exception('Empty file at $url');
    return data;
  }

  Future<void> deleteImage(String url) async {
    final ref = _storage.refFromURL(url);
    await ref.delete();
  }
}