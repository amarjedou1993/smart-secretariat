import 'package:flutter_test/flutter_test.dart';
import 'package:smart_secretariat/core/photo.dart';

void main() {
  test('a stored photo is decoded once, not at every rebuild', () {
    const photo = 'data:image/jpeg;base64,AAECAw==';
    expect(photoProvider(photo), same(photoProvider(photo)));
    expect(
      photoProvider(photo),
      isNot(photoProvider('data:image/jpeg;base64,AAECBA==')),
    );
  });
}
