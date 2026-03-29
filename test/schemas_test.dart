import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poc_dart_genkit/schemas/schemas.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('receipt1 mock input preserves json keys and values', () async {
    final jsonString = await rootBundle.loadString('assets/receipt1.json');
    final json = jsonDecode(jsonString) as Map<String, dynamic>;

    final input = ReceiptAnalysisInput.fromJson(json);

    expect(json.keys, containsAll(['image_base64', 'mime_type']));
    expect(json.keys.length, 2);
    expect(input.mimeType, 'image/jpeg');
    expect(input.imageBase64, isNotEmpty);
    expect(input.imageBase64.startsWith('/9j/'), isTrue);
    expect(input.imageBase64.length, greaterThan(1000));
    expect(input.toJson().keys, containsAll(['image_base64', 'mime_type']));
  });

  test('receipt2 mock input preserves json keys and values', () async {
    final jsonString = await rootBundle.loadString('assets/receipt2.json');
    final json = jsonDecode(jsonString) as Map<String, dynamic>;

    final input = ReceiptAnalysisInput.fromJson(json);

    expect(json.keys, containsAll(['image_base64', 'mime_type']));
    expect(json.keys.length, 2);
    expect(input.mimeType, 'image/jpeg');
    expect(input.imageBase64, isNotEmpty);
    expect(input.imageBase64.startsWith('/9j/'), isTrue);
    expect(input.imageBase64.length, greaterThan(1000));
    expect(input.toJson().keys, containsAll(['image_base64', 'mime_type']));
  });
}
