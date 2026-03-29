import 'dart:io';

import 'package:genkit/genkit.dart';
import 'package:genkit_google_genai/genkit_google_genai.dart';

import 'package:poc_dart_genkit/schemas/schemas.dart';
import 'package:poc_dart_genkit/server/tools/store_lookup_tool.dart';

/// レシート画像解析 Flow の定義
///
/// Base64 エンコードされたレシート画像を受け取り、Gemini マルチモーダル API で
/// 家計簿データとして構造化解析し [ReceiptAnalysisOutput] として返す
Action<ReceiptAnalysisInput, ReceiptAnalysisOutput, void, void>
defineReceiptAnalysisFlow(
  Genkit ai, {
  int maxImageBytes = 1024 * 1024,
  Duration requestTimeout = const Duration(seconds: 90),
}) {
  // 依存するツールを初期化
  final storeLookupTool = defineStoreLookupTool(ai);

  return ai.defineFlow<ReceiptAnalysisInput, ReceiptAnalysisOutput, void, void>(
    name: 'receiptAnalysisFlow',
    inputSchema: ReceiptAnalysisInput.$schema,
    outputSchema: ReceiptAnalysisOutput.$schema,
    fn: (input, context) async {
      // MIME タイプのバリデーション（image/jpeg または image/png のみ許可）
      const allowedMimeTypes = ['image/jpeg', 'image/png'];
      if (!allowedMimeTypes.contains(input.mimeType)) {
        throw Exception(
          '対応していない MIME タイプです: ${input.mimeType}。'
          'image/jpeg または image/png を指定してください。',
        );
      }

      final estimatedImageBytes = (input.imageBase64.length * 3) ~/ 4;
      if (estimatedImageBytes > maxImageBytes) {
        throw Exception('画像サイズが大きすぎます。1MB 以下の画像を指定してください。');
      }

      try {
        // マルチモーダル入力: テキストプロンプト + 画像データ を組み合わせてリクエスト
        final response = await ai
            .generate(
              model: googleAI.gemini('gemini-3-flash-preview'),
              // 画像から読み取れない情報を補完するためにツールを渡す
              tools: [storeLookupTool],
              // outputSchema を指定することで LLM が JSON 形式以外を返さないよう強制する
              outputSchema: ReceiptAnalysisOutput.$schema,
              messages: [
                Message(
                  role: Role.user,
                  content: [
                    // 役割の定義と抽出ルールを含むテキストプロンプト
                    TextPart(
                      text: '''
あなたはプロの会計補助AIです。提供されたレシート画像から、家計簿アプリに必要な情報を正確に抽出してください。

## 抽出ルール
- **数値の正規化**: 通貨記号（¥、\$）やカンマを除去し、数値型として抽出すること
- **ノイズ除去**: レシート特有の「※」「＊」「軽」などの記号や、店舗ロゴ、広告文、クーポン情報は無視すること
- **商品名のクリーニング**: 軽減税率記号（※・軽 等）を除去したクリーンな商品名を設定すること
- **数量の補完**: 数量が明記されていない品目は quantity を 1 にすること
- **整合性チェック**: 各品目の合計（unit_price × quantity）と total_amount が矛盾していないか検証してから出力すること
- **未検出時の処理**: 
  - 画像から店舗名しか読み取れず、住所や電話番号が不明な場合は、必ず `storeLookupTool` を呼び出して情報を取得・補完してください。
  - それでも読み取れない項目は null または空文字を返すこと
- **日時フォーマット**: timestamp は ISO8601 形式（例: 2024-03-25T10:30:00+09:00）で出力すること
''',
                    ),
                    // 画像データをマルチモーダル入力として添付
                    MediaPart(
                      media: Media(
                        url:
                            'data:${input.mimeType};base64,${input.imageBase64}',
                        contentType: input.mimeType,
                      ),
                    ),
                  ],
                ),
              ],
            )
            .timeout(
              requestTimeout,
              onTimeout: () {
                throw Exception('レシート解析がタイムアウトしました。');
              },
            );

        // outputSchema を指定しているため response.output は型安全に取得できる
        final output = response.output;
        if (output == null) {
          throw Exception('レシート解析結果が取得できませんでした。');
        }

        return output;
      } on Exception {
        // Exception をそのまま再スロー（呼び出し元でハンドリング）
        rethrow;
      } catch (e) {
        stderr.writeln('receiptAnalysisFlow failed: $e');
        throw Exception('レシート画像の解析に失敗しました。時間をおいて再試行してください。');
      }
    },
  );
}
