import 'package:genkit/genkit.dart';
import 'package:poc_dart_genkit/schemas/schemas.dart';

/// 店舗情報データベース（モック）
const _storeDatabase = {
  'ダート・スーパー': {
    'address': '東京都江東区111-222-333',
    'phone': '03-1234-5678',
    'category': 'スーパー',
  },
  'ドラッグストア フラッター': {
    'address': '東京都渋谷区444-555-666',
    'phone': '03-9876-5432',
    'category': 'ドラッグストア',
  },
};

/// 店舗情報を検索するツールを定義する
Tool<StoreLookupInput, StoreLookupOutput> defineStoreLookupTool(Genkit ai) {
  return ai.defineTool(
    name: 'storeLookupTool',
    description:
        '店舗名から住所、電話番号、カテゴリなどの詳細情報を取得します。'
        'レシートから店舗名しか読み取れない場合に、このツールを使用して情報を補完してください。',
    inputSchema: StoreLookupInput.$schema,
    outputSchema: StoreLookupOutput.$schema,
    fn: (input, context) async {
      // 部分一致で検索（簡易実装）
      final storeName = input.storeName;
      final entry = _storeDatabase.entries.firstWhere(
        (e) => storeName.contains(e.key),
        orElse: () => const MapEntry('不明', {
          'address': '不明',
          'phone': '不明',
          'category': 'その他',
        }),
      );

      return StoreLookupOutput(
        storeName: entry.key,
        address: entry.value['address']!,
        phone: entry.value['phone']!,
        category: entry.value['category']!,
      );
    },
  );
}
