import 'dart:io';

import 'package:dotenv/dotenv.dart';
import 'package:genkit/genkit.dart';
import 'package:genkit_google_genai/genkit_google_genai.dart';
import 'package:genkit_shelf/genkit_shelf.dart';
import 'package:poc_dart_genkit/server/flows/receipt_analysis_flow.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';

/// Genkit Dart PoC サーバーのエントリポイント。
///
/// 開発環境: `fvm dart run bin/server.dart`
/// 本番環境: Dockerfile 内で AOT コンパイル後に Cloud Run で実行
void main() async {
  // .env ファイルの読み込み（ローカル開発用）
  // ファイルが存在しない場合は無視してシステム環境変数を参照する
  final env = DotEnv()..load();

  // ポートの設定（Cloud Run では PORT 環境変数が設定される）
  final port = int.parse(env['PORT'] ?? Platform.environment['PORT'] ?? '3400');
  final apiAuthToken =
      env['API_AUTH_TOKEN'] ?? Platform.environment['API_AUTH_TOKEN'];
  final rateLimitWindow = Duration(
    seconds: int.parse(
      env['RATE_LIMIT_WINDOW_SECONDS'] ??
          Platform.environment['RATE_LIMIT_WINDOW_SECONDS'] ??
          '60',
    ),
  );
  final maxRequestsPerWindow = int.parse(
    env['RATE_LIMIT_MAX_REQUESTS'] ??
        Platform.environment['RATE_LIMIT_MAX_REQUESTS'] ??
        '20',
  );
  final requestTimeout = Duration(
    seconds: int.parse(
      env['REQUEST_TIMEOUT_SECONDS'] ??
          Platform.environment['REQUEST_TIMEOUT_SECONDS'] ??
          '90',
    ),
  );
  final maxImageBytes = int.parse(
    env['MAX_IMAGE_BYTES'] ??
        Platform.environment['MAX_IMAGE_BYTES'] ??
        '${1024 * 1024}',
  );

  // Genkit の初期化（Google AI プラグインを使用）
  // .env または環境変数から API キーを取得して渡す
  final ai = Genkit(
    plugins: [
      googleAI(
        apiKey: env['GEMINI_API_KEY'] ?? Platform.environment['GEMINI_API_KEY'],
      ),
    ],
  );

  // Flow の登録
  final receiptAnalysisFlow = defineReceiptAnalysisFlow(
    ai,
    requestTimeout: requestTimeout,
    maxImageBytes: maxImageBytes,
  );

  // ルーターの設定
  // 各 Flow を HTTP エンドポイントとして公開する
  // genkit_shelf の shelfHandler を使用して、自動的に JSON のパースと実行を行う
  final router = Router()
    ..post('/receiptAnalysisFlow', shelfHandler(receiptAnalysisFlow))
    ..get('/health', (Request request) => Response.ok('OK'));

  // Pipeline の構築
  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(_requestSizeLimitMiddleware())
      .addMiddleware(
        _rateLimitMiddleware(
          window: rateLimitWindow,
          maxRequestsPerWindow: maxRequestsPerWindow,
        ),
      )
      .addMiddleware(_authMiddleware(apiAuthToken: apiAuthToken))
      .addHandler(router.call);

  // HTTP サーバーの起動
  final server = await shelf_io.serve(handler, InternetAddress.anyIPv4, port);

  // ignore: avoid_print
  print('🚀 Genkit Server is running on http://localhost:${server.port}');
  // ignore: avoid_print
  print('📋 Endpoints:');
  // ignore: avoid_print
  print('   POST /receiptAnalysisFlow');
  // ignore: avoid_print
  print('   GET  /health');
  // ignore: avoid_print
  print(
    apiAuthToken == null
        ? '🔓 API_AUTH_TOKEN is not set. Authentication is disabled.'
        : '🔐 Authentication is enabled for POST /receiptAnalysisFlow.',
  );
  // ignore: avoid_print
  print('⏱️  Flow timeout: ${requestTimeout.inSeconds}s');
}

Middleware _authMiddleware({required String? apiAuthToken}) {
  return (Handler innerHandler) {
    return (Request request) async {
      // 認証対象は Flow の実行エンドポイントだけに限定する。
      if (request.url.path != 'receiptAnalysisFlow' ||
          request.method != 'POST') {
        return innerHandler(request);
      }

      // トークン未設定時は PoC 用に認証を無効化する。
      if (apiAuthToken == null || apiAuthToken.isEmpty) {
        return innerHandler(request);
      }

      // ローカル開発時はエミュレータや localhost からの呼び出しを通す。
      if (_isLocalRequest(request)) {
        return innerHandler(request);
      }

      final suppliedToken = request.headers['x-api-token'];
      if (suppliedToken != apiAuthToken) {
        return Response.forbidden(
          '{"error":{"message":"Unauthorized"}}',
          headers: {'Content-Type': 'application/json; charset=utf-8'},
        );
      }

      return innerHandler(request);
    };
  };
}

Middleware _requestSizeLimitMiddleware() {
  const maxRequestBytes = 2 * 1024 * 1024;

  return (Handler innerHandler) {
    return (Request request) async {
      // 画像を含む Flow 呼び出しだけをサイズ制限の対象にする。
      if (request.url.path != 'receiptAnalysisFlow' ||
          request.method != 'POST') {
        return innerHandler(request);
      }

      final contentLengthHeader =
          request.headers[HttpHeaders.contentLengthHeader];
      final contentLength = int.tryParse(contentLengthHeader ?? '');
      if (contentLength != null && contentLength > maxRequestBytes) {
        return Response(
          HttpStatus.requestEntityTooLarge,
          body: '{"error":{"message":"Request body is too large."}}',
          headers: {'Content-Type': 'application/json; charset=utf-8'},
        );
      }

      return innerHandler(request);
    };
  };
}

Middleware _rateLimitMiddleware({
  required Duration window,
  required int maxRequestsPerWindow,
}) {
  final requestLog = <String, List<DateTime>>{};

  return (Handler innerHandler) {
    return (Request request) async {
      // レート制限は Flow 実行 API にだけ適用する。
      if (request.url.path != 'receiptAnalysisFlow' ||
          request.method != 'POST') {
        return innerHandler(request);
      }

      // IP 相当の識別子ごとに直近 window 内のリクエスト数を数える。
      final clientId = _clientIdentifier(request);
      final now = DateTime.now();
      final entries = requestLog.putIfAbsent(clientId, () => []);
      entries.removeWhere((timestamp) => now.difference(timestamp) > window);
      if (entries.length >= maxRequestsPerWindow) {
        return Response(
          HttpStatus.tooManyRequests,
          body:
              '{"error":{"message":"Too many requests. Please try again later."}}',
          headers: {
            'Content-Type': 'application/json; charset=utf-8',
            'Retry-After': '${window.inSeconds}',
          },
        );
      }

      entries.add(now);
      return innerHandler(request);
    };
  };
}

String _clientIdentifier(Request request) {
  final forwardedFor = request.headers['x-forwarded-for'];
  if (forwardedFor != null && forwardedFor.isNotEmpty) {
    return forwardedFor.split(',').first.trim();
  }

  final connectionInfo = request.context['shelf.io.connection_info'];
  if (connectionInfo is HttpConnectionInfo) {
    return connectionInfo.remoteAddress.address;
  }

  return 'unknown';
}

bool _isLocalRequest(Request request) {
  final origin = request.headers['origin'];
  if (origin != null &&
      (origin.startsWith('http://localhost:') ||
          origin.startsWith('http://127.0.0.1:'))) {
    return true;
  }

  final host = request.requestedUri.host;
  if (host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2') {
    return true;
  }

  final connectionInfo = request.context['shelf.io.connection_info'];
  if (connectionInfo is HttpConnectionInfo) {
    final remoteAddress = connectionInfo.remoteAddress.address;
    return remoteAddress == '127.0.0.1' ||
        remoteAddress == '::1' ||
        remoteAddress == '10.0.2.2';
  }

  return false;
}
