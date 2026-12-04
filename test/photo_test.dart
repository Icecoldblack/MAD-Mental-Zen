import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/data/photo_repository.dart';

void main() {
  test('upload progress is done only once a URL is set', () {
    expect(const UploadProgress(0.5).done, isFalse);
    expect(const UploadProgress(1, url: 'https://x/p.jpg').done, isTrue);
  });

  test('photo size limit matches the Storage rules (under 5 MB)', () {
    expect(PhotoRepository.maxBytes, 5 * 1024 * 1024);
  });
}
