// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'schemas.dart';

// **************************************************************************
// SchemaGenerator
// **************************************************************************

base class ReceiptItem {
  factory ReceiptItem.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  ReceiptItem._(this._json);

  ReceiptItem({
    required String name,
    required int quantity,
    required double unitPrice,
    required double amount,
  }) {
    _json = {
      'name': name,
      'quantity': quantity,
      'unit_price': unitPrice,
      'amount': amount,
    };
  }

  late final Map<String, dynamic> _json;

  static const SchemanticType<ReceiptItem> $schema = _ReceiptItemTypeFactory();

  String get name {
    return _json['name'] as String;
  }

  set name(String value) {
    _json['name'] = value;
  }

  int get quantity {
    return _json['quantity'] as int;
  }

  set quantity(int value) {
    _json['quantity'] = value;
  }

  double get unitPrice {
    return (_json['unit_price'] as num).toDouble();
  }

  set unitPrice(double value) {
    _json['unit_price'] = value;
  }

  double get amount {
    return (_json['amount'] as num).toDouble();
  }

  set amount(double value) {
    _json['amount'] = value;
  }

  @override
  String toString() {
    return _json.toString();
  }

  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _ReceiptItemTypeFactory extends SchemanticType<ReceiptItem> {
  const _ReceiptItemTypeFactory();

  @override
  ReceiptItem parse(Object? json) {
    return ReceiptItem._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'ReceiptItem',
    definition: $Schema
        .object(
          properties: {
            'name': $Schema.string(),
            'quantity': $Schema.integer(),
            'unit_price': $Schema.number(),
            'amount': $Schema.number(),
          },
          required: ['name', 'quantity', 'unit_price', 'amount'],
        )
        .value,
    dependencies: [],
  );
}

base class ReceiptAnalysisInput {
  factory ReceiptAnalysisInput.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  ReceiptAnalysisInput._(this._json);

  ReceiptAnalysisInput({
    required String imageBase64,
    required String mimeType,
  }) {
    _json = {'image_base64': imageBase64, 'mime_type': mimeType};
  }

  late final Map<String, dynamic> _json;

  static const SchemanticType<ReceiptAnalysisInput> $schema =
      _ReceiptAnalysisInputTypeFactory();

  String get imageBase64 {
    return _json['image_base64'] as String;
  }

  set imageBase64(String value) {
    _json['image_base64'] = value;
  }

  String get mimeType {
    return _json['mime_type'] as String;
  }

  set mimeType(String value) {
    _json['mime_type'] = value;
  }

  @override
  String toString() {
    return _json.toString();
  }

  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _ReceiptAnalysisInputTypeFactory
    extends SchemanticType<ReceiptAnalysisInput> {
  const _ReceiptAnalysisInputTypeFactory();

  @override
  ReceiptAnalysisInput parse(Object? json) {
    return ReceiptAnalysisInput._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'ReceiptAnalysisInput',
    definition: $Schema
        .object(
          properties: {
            'image_base64': $Schema.string(),
            'mime_type': $Schema.string(),
          },
          required: ['image_base64', 'mime_type'],
        )
        .value,
    dependencies: [],
  );
}

base class ReceiptAnalysisOutput {
  factory ReceiptAnalysisOutput.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  ReceiptAnalysisOutput._(this._json);

  ReceiptAnalysisOutput({
    required String storeName,
    String? address,
    String? phone,
    String? timestamp,
    required double totalAmount,
    required List<ReceiptItem> items,
  }) {
    _json = {
      'store_name': storeName,
      'address': ?address,
      'phone': ?phone,
      'timestamp': ?timestamp,
      'total_amount': totalAmount,
      'items': items.map((e) => e.toJson()).toList(),
    };
  }

  late final Map<String, dynamic> _json;

  static const SchemanticType<ReceiptAnalysisOutput> $schema =
      _ReceiptAnalysisOutputTypeFactory();

  String get storeName {
    return _json['store_name'] as String;
  }

  set storeName(String value) {
    _json['store_name'] = value;
  }

  String? get address {
    return _json['address'] as String?;
  }

  set address(String? value) {
    if (value == null) {
      _json.remove('address');
    } else {
      _json['address'] = value;
    }
  }

  String? get phone {
    return _json['phone'] as String?;
  }

  set phone(String? value) {
    if (value == null) {
      _json.remove('phone');
    } else {
      _json['phone'] = value;
    }
  }

  String? get timestamp {
    return _json['timestamp'] as String?;
  }

  set timestamp(String? value) {
    if (value == null) {
      _json.remove('timestamp');
    } else {
      _json['timestamp'] = value;
    }
  }

  double get totalAmount {
    return (_json['total_amount'] as num).toDouble();
  }

  set totalAmount(double value) {
    _json['total_amount'] = value;
  }

  List<ReceiptItem> get items {
    return (_json['items'] as List)
        .map((e) => ReceiptItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  set items(List<ReceiptItem> value) {
    _json['items'] = value.toList();
  }

  @override
  String toString() {
    return _json.toString();
  }

  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _ReceiptAnalysisOutputTypeFactory
    extends SchemanticType<ReceiptAnalysisOutput> {
  const _ReceiptAnalysisOutputTypeFactory();

  @override
  ReceiptAnalysisOutput parse(Object? json) {
    return ReceiptAnalysisOutput._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'ReceiptAnalysisOutput',
    definition: $Schema
        .object(
          properties: {
            'store_name': $Schema.string(),
            'address': $Schema.string(),
            'phone': $Schema.string(),
            'timestamp': $Schema.string(),
            'total_amount': $Schema.number(),
            'items': $Schema.list(
              items: $Schema.fromMap({'\$ref': r'#/$defs/ReceiptItem'}),
            ),
          },
          required: ['store_name', 'total_amount', 'items'],
        )
        .value,
    dependencies: [ReceiptItem.$schema],
  );
}

base class StoreLookupInput {
  factory StoreLookupInput.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  StoreLookupInput._(this._json);

  StoreLookupInput({required String storeName}) {
    _json = {'store_name': storeName};
  }

  late final Map<String, dynamic> _json;

  static const SchemanticType<StoreLookupInput> $schema =
      _StoreLookupInputTypeFactory();

  String get storeName {
    return _json['store_name'] as String;
  }

  set storeName(String value) {
    _json['store_name'] = value;
  }

  @override
  String toString() {
    return _json.toString();
  }

  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _StoreLookupInputTypeFactory
    extends SchemanticType<StoreLookupInput> {
  const _StoreLookupInputTypeFactory();

  @override
  StoreLookupInput parse(Object? json) {
    return StoreLookupInput._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'StoreLookupInput',
    definition: $Schema
        .object(
          properties: {'store_name': $Schema.string()},
          required: ['store_name'],
        )
        .value,
    dependencies: [],
  );
}

base class StoreLookupOutput {
  factory StoreLookupOutput.fromJson(Map<String, dynamic> json) =>
      $schema.parse(json);

  StoreLookupOutput._(this._json);

  StoreLookupOutput({
    required String storeName,
    required String address,
    required String phone,
    required String category,
  }) {
    _json = {
      'store_name': storeName,
      'address': address,
      'phone': phone,
      'category': category,
    };
  }

  late final Map<String, dynamic> _json;

  static const SchemanticType<StoreLookupOutput> $schema =
      _StoreLookupOutputTypeFactory();

  String get storeName {
    return _json['store_name'] as String;
  }

  set storeName(String value) {
    _json['store_name'] = value;
  }

  String get address {
    return _json['address'] as String;
  }

  set address(String value) {
    _json['address'] = value;
  }

  String get phone {
    return _json['phone'] as String;
  }

  set phone(String value) {
    _json['phone'] = value;
  }

  String get category {
    return _json['category'] as String;
  }

  set category(String value) {
    _json['category'] = value;
  }

  @override
  String toString() {
    return _json.toString();
  }

  Map<String, dynamic> toJson() {
    return _json;
  }
}

base class _StoreLookupOutputTypeFactory
    extends SchemanticType<StoreLookupOutput> {
  const _StoreLookupOutputTypeFactory();

  @override
  StoreLookupOutput parse(Object? json) {
    return StoreLookupOutput._(json as Map<String, dynamic>);
  }

  @override
  JsonSchemaMetadata get schemaMetadata => JsonSchemaMetadata(
    name: 'StoreLookupOutput',
    definition: $Schema
        .object(
          properties: {
            'store_name': $Schema.string(),
            'address': $Schema.string(),
            'phone': $Schema.string(),
            'category': $Schema.string(),
          },
          required: ['store_name', 'address', 'phone', 'category'],
        )
        .value,
    dependencies: [],
  );
}
