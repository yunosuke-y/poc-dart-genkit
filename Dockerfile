# --- Build Stage ---
FROM ghcr.io/cirruslabs/flutter:stable AS build

# 作業ディレクトリの設定
WORKDIR /app

# pubspec.yaml をコピーして依存関係を解決
COPY pubspec.yaml ./
RUN flutter pub get

# プロジェクトファイルをコピー
COPY . .

# build_runner でスキーマを生成（lib/schemas/schemas.g.dart）
RUN dart run build_runner build --delete-conflicting-outputs

# AOT コンパイル (bin/server.dart を実行バイナリ server に変換)
RUN dart compile exe bin/server.dart -o bin/server

# --- Runtime Stage ---
FROM debian:bookworm-slim

# ランタイムに必要な証明書などをインストール
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# ビルドステージから実行バイナリをコピー
COPY --from=build /app/bin/server /app/bin/server

# 非ルートユーザーで実行するための設定（セキュリティ・ベストプラクティス）
RUN useradd -m appuser
USER appuser

# ポートの露出 (Cloud Run はデフォルトで 8080 を使用するが、環境変数で変更可能)
EXPOSE 8080

# サーバーの起動
# PORT 環境変数は Cloud Run によって自動的に設定される
CMD ["/app/bin/server"]
