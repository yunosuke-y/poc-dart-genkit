import 'package:flutter/foundation.dart';
import 'package:genkit/client.dart';

import 'package:poc_dart_genkit/schemas/schemas.dart';

/// Genkit Remote Actions Client の定義
///
/// バックエンドサーバー上の Flow を Flutter アプリから型安全に呼び出すための
/// インターフェースである Remote Action を定義する

/// デバイスに応じたデフォルトのサーバー URL を取得
String get _defaultBaseUrl {
  // コンパイル時に `--dart-define=API_URL=...` で渡されたURLがあればそれを優先する
  const envUrl = String.fromEnvironment('API_URL');
  if (envUrl.isNotEmpty) {
    return envUrl;
  }

  // Android シミュレータの場合
  if (defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:3400';
  }
  // iOS シミュレータの場合
  return 'http://127.0.0.1:3400';
}

Map<String, String>? get _defaultHeaders {
  const apiAuthToken = String.fromEnvironment('API_AUTH_TOKEN');
  if (apiAuthToken.isEmpty) {
    return null;
  }

  return {'X-API-Token': apiAuthToken};
}

/// レシート解析機能 Flow の Remote Action を定義
///
/// [baseUrl] でバックエンドサーバーの URL を指定
RemoteAction<ReceiptAnalysisInput, ReceiptAnalysisOutput, void, void>
createReceiptAnalysisAction({String? baseUrl}) {
  final url = baseUrl ?? _defaultBaseUrl;
  return defineRemoteAction<
    ReceiptAnalysisInput,
    ReceiptAnalysisOutput,
    void,
    void
  >(
    url: '$url/receiptAnalysisFlow',
    defaultHeaders: _defaultHeaders,
    inputSchema: ReceiptAnalysisInput.$schema,
    outputSchema: ReceiptAnalysisOutput.$schema,
  );
}
