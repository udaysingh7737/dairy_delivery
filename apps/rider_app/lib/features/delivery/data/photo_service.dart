import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Optional proof photo. Compressed by image_picker (≤ 1280 px, quality 70)
/// and copied to app storage, because the picker's cache file may be
/// cleaned up before we get signal to upload it.
class PhotoService {
  PhotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<String?> takePhoto() async {
    final shot = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1280, maxHeight: 1280, imageQuality: 70);
    if (shot == null) return null;
    final dir = Directory('${(await getApplicationSupportDirectory()).path}/proofs');
    await dir.create(recursive: true);
    final saved = await File(shot.path).copy('${dir.path}/${const Uuid().v4()}.jpg');
    return saved.path;
  }
}
