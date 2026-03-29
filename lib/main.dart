import 'package:flutter/material.dart';

import 'package:poc_dart_genkit/ui/receipt_analysis_page.dart';

void main() {
  runApp(const GenkitPocApp());
}

/// Genkit Dart PoC アプリケーションのルートウィジェット
class GenkitPocApp extends StatelessWidget {
  const GenkitPocApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Genkit Dart PoC',
      theme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        overscroll: false,
      ),
      home: const ReceiptAnalysisPage(),
    );
  }
}
