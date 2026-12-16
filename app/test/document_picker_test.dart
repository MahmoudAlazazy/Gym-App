// What the receipt step accepts, and when it can show a preview.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/core/services/document_picker.dart';

void main() {
  test('a phone photo and a bank PDF are both accepted', () {
    expect(DocumentPicker.allowedExtensions,
        containsAll(<String>['jpg', 'jpeg', 'png', 'pdf']));
  });

  test('an image can be previewed, a PDF cannot', () {
    final bytes = Uint8List.fromList(const [1, 2, 3]);
    expect(
      StoredDocument(
              path: 'p', name: 'receipt.jpg', bytes: bytes, extension: 'jpg')
          .isImage,
      isTrue,
    );
    expect(
      StoredDocument(path: 'p', name: 'receipt.PNG', bytes: bytes).isImage,
      isTrue,
    );
    expect(
      StoredDocument(
              path: 'p', name: 'statement.pdf', bytes: bytes, extension: 'pdf')
          .isImage,
      isFalse,
    );
  });

  test('the bucket limit is the 10 MB the storage policy enforces', () {
    expect(DocumentPicker.maxBytes, 10 * 1024 * 1024);
  });
}
