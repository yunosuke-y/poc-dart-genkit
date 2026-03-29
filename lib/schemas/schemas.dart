import 'package:schemantic/schemantic.dart';

part 'schemas.g.dart';

// ---------------------------------------------------------------------------
// レシート解析スキーマ
// ---------------------------------------------------------------------------

/// レシートの購入品目スキーマ
@Schema()
abstract class $ReceiptItem {
  /// 商品名（記号類を除去したクリーンな名称）
  String get name;

  /// 数量（明記がない場合は 1）
  int get quantity;

  /// 単価（通貨記号・カンマを除去した数値）
  @DoubleField(name: 'unit_price')
  double get unitPrice;

  /// その品目の小計（unit_price * quantity）
  @DoubleField(name: 'amount')
  double get amount;
}

/// レシート解析 Flow の入力スキーマ
@Schema()
abstract class $ReceiptAnalysisInput {
  /// Base64 エンコードされたレシート画像データ
  @StringField(name: 'image_base64')
  String get imageBase64;

  /// 画像の MIME タイプ（image/jpeg または image/png）
  @StringField(name: 'mime_type')
  String get mimeType;
}

/// レシート解析 Flow の出力スキーマ
@Schema()
abstract class $ReceiptAnalysisOutput {
  /// 店舗名
  @StringField(name: 'store_name')
  String get storeName;

  /// 住所（読み取れない場合は null）
  String? get address;

  /// 電話番号（読み取れない場合は null）
  String? get phone;

  /// 取引日時（ISO8601 形式、読み取れない場合は null）
  String? get timestamp;

  /// 最終支払金額
  @DoubleField(name: 'total_amount')
  double get totalAmount;

  /// 購入品目一覧
  List<$ReceiptItem> get items;
}

// ---------------------------------------------------------------------------
// 店舗情報検索 (Tool 用) スキーマ
// ---------------------------------------------------------------------------

/// 店舗情報検索ツールの入力スキーマ
@Schema()
abstract class $StoreLookupInput {
  /// 検索対象の店舗名
  @StringField(name: 'store_name')
  String get storeName;
}

/// 店舗情報検索ツールの出力スキーマ
@Schema()
abstract class $StoreLookupOutput {
  /// 正式な店舗名
  @StringField(name: 'store_name')
  String get storeName;

  /// 住所
  String get address;

  /// 電話番号
  String get phone;

  /// カテゴリ (例: スーパー, コンビニ, 飲食店)
  String get category;
}
