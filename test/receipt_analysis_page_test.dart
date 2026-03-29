import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poc_dart_genkit/ui/receipt_analysis_page.dart';

void main() {
  testWidgets('preset selector and analyze button are shown', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReceiptAnalysisPage()));

    expect(find.text('🧾 レシート画像の解析'), findsOneWidget);
    expect(find.text('📸 プリセットから選択 (テスト用)'), findsOneWidget);
    expect(find.text('解析を実行'), findsOneWidget);

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '解析を実行'),
    );
    expect(button.onPressed, isNull);
  });
}
