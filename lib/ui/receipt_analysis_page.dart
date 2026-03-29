import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:poc_dart_genkit/client/genkit_client.dart';
import 'package:poc_dart_genkit/schemas/schemas.dart';

/// レシート解析ページ
///
/// ユーザーがローカルのレシート画像を選択し、Genkit マルチモーダル API で
/// 解析するメイン画面
class ReceiptAnalysisPage extends StatefulWidget {
  const ReceiptAnalysisPage({super.key});

  @override
  State<ReceiptAnalysisPage> createState() => _ReceiptAnalysisPageState();
}

class _ReceiptAnalysisPageState extends State<ReceiptAnalysisPage> {
  static const _presetAssets = [
    ('receipt1', 'assets/receipt1.jpg'),
    ('receipt2', 'assets/receipt2.jpg'),
  ];

  final _receiptAnalysisAction = createReceiptAnalysisAction();

  /// アプリの状態管理
  bool _isAnalyzing = false;
  ReceiptAnalysisOutput? _analysisResult;
  String? _errorMessage;

  /// 選択された画像データ (画面表示と送信の両方で使用)
  Uint8List? _selectedImageBytes;
  String? _selectedMimeType;
  String? _selectedFileName;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _receiptAnalysisAction.dispose();
    super.dispose();
  }

  /// プリセット画像を選択する
  Future<void> _selectPreset(String assetPath) async {
    try {
      setState(() {
        _isAnalyzing = true;
        _errorMessage = null;
      });

      final ByteData data = await rootBundle.load(assetPath);
      final Uint8List bytes = data.buffer.asUint8List();

      final String fileName = assetPath.split('/').last;
      String mimeType = 'image/png';
      if (fileName.endsWith('.jpg') || fileName.endsWith('.jpeg')) {
        mimeType = 'image/jpeg';
      }

      setState(() {
        _selectedImageBytes = bytes;
        _selectedMimeType = mimeType;
        _selectedFileName = fileName;
        _analysisResult = null;
        _isAnalyzing = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'プリセットの読み込みに失敗しました: $e';
        _isAnalyzing = false;
      });
    }
  }

  /// レシートの解析処理を実行する
  Future<void> _runAnalysis() async {
    if (_selectedImageBytes == null || _selectedMimeType == null) return;

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
      _analysisResult = null;
    });

    try {
      final base64String = base64Encode(_selectedImageBytes!);

      final result = await _receiptAnalysisAction.call(
        input: ReceiptAnalysisInput(
          imageBase64: base64String,
          mimeType: _selectedMimeType!,
        ),
      );

      setState(() {
        _analysisResult = result;
        _isAnalyzing = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'レシート解析に失敗しました。時間をおいて再試行してください。';
        _isAnalyzing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Genkit Dart PoC - 家計簿'),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 画像選択セクション
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('🧾 レシート画像の解析', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 12),

                      if (_selectedImageBytes != null) ...[
                        Center(
                          child: Container(
                            constraints: const BoxConstraints(maxHeight: 300),
                            clipBehavior: Clip.hardEdge,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: theme.colorScheme.outlineVariant,
                              ),
                            ),
                            child: Image.memory(
                              _selectedImageBytes!,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '選択中: $_selectedFileName',
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                      ],

                      // プリセット選択セクション
                      Text(
                        '📸 プリセットから選択 (テスト用)',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 110,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: _presetAssets.map((preset) {
                            final label = preset.$1;
                            final path = preset.$2;
                            final isSelected =
                                _selectedFileName == path.split('/').last;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: InkWell(
                                onTap: _isAnalyzing
                                    ? null
                                    : () => _selectPreset(path),
                                child: Container(
                                  width: 92,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isSelected
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.outlineVariant,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  clipBehavior: Clip.hardEdge,
                                  child: Column(
                                    children: [
                                      Expanded(
                                        child: Image.asset(
                                          path,
                                          fit: BoxFit.cover,
                                          width: double.infinity,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                                return Center(
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.all(8),
                                                    child: Text(
                                                      label,
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: theme
                                                          .textTheme
                                                          .labelSmall,
                                                    ),
                                                  ),
                                                );
                                              },
                                        ),
                                      ),
                                      Container(
                                        width: double.infinity,
                                        color: isSelected
                                            ? theme.colorScheme.primary
                                            : theme
                                                  .colorScheme
                                                  .surfaceContainerHighest,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4,
                                        ),
                                        child: Text(
                                          label,
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: isSelected
                                                    ? theme
                                                          .colorScheme
                                                          .onPrimary
                                                    : theme
                                                          .colorScheme
                                                          .onSurfaceVariant,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 16),

                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed:
                              (_selectedImageBytes == null || _isAnalyzing)
                              ? null
                              : _runAnalysis,
                          icon: _isAnalyzing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.auto_awesome),
                          label: Text(_isAnalyzing ? '解析中...' : '解析を実行'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // エラーメッセージ
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Card(
                  color: theme.colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              // 解析結果セクション
              if (_analysisResult != null) ...[
                const SizedBox(height: 16),
                _buildAnalysisResultCard(context, _analysisResult!),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// 結果表示用のカードウィジェットを構築
  Widget _buildAnalysisResultCard(
    BuildContext context,
    ReceiptAnalysisOutput result,
  ) {
    final theme = Theme.of(context);

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.store, size: 28),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    result.storeName,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // メタデータ
            _buildInfoRow(Icons.calendar_today, '日時', result.timestamp ?? '不明'),
            _buildInfoRow(Icons.location_on, '住所', result.address ?? '不明'),
            _buildInfoRow(Icons.phone, '電話', result.phone ?? '不明'),

            const Divider(height: 32),

            // 品目リスト
            Text(
              '購入品目',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: theme.colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: result.items.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = result.items[index];
                  return ListTile(
                    title: Text(
                      item.name,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    subtitle: Text(
                      '¥${item.unitPrice.toInt()} × ${item.quantity}',
                    ),
                    trailing: Text(
                      '¥${item.amount.toInt()}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // 合計金額
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '合計金額',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  Text(
                    '¥${result.totalAmount.toInt()}',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey.shade600),
          const SizedBox(width: 8),
          SizedBox(
            width: 60,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }
}
