# Genkit for Dart PoC - Receipt Analyzer

このプロジェクトは、Google の AI フレームワークである **Genkit の Dart版** を利用し、Gemini 3 Flash を用いたレシート画像の解析・構造化の機能を概念実証 (PoC) するアプリケーションである。

解説記事を Zenn: [Genkit for Dart × Flutter × Google Cloud で AI 機能をフル Dart で実装しよう！](https://zenn.dev/nttdata_tech/articles/genkit-dart-poc) で公開している。

## はじめに

本サンプルアプリの構成は **PoC 向けの最小構成**である。
一般公開する場合は、Cloud Run の未認証公開を避け、IAM または API Gateway による認証と、Cloud Armor 等によるレート制限、加えて入力サイズ制限を導入するなど、パフォーマンスやセキュリティの観点から、**プロジェクトの要件に合わせて適切な構成を必ず検討する必要がある**点に留意すること。

## Quick Start

最短で試す場合は、以下の 3 ステップで動作確認できる。

1. `.env.example` を元に `.env` を作成し、`GEMINI_API_KEY` を設定する。
2. `fvm dart run bin/server.dart` でバックエンドをローカル起動する。
3. 別ターミナルで `fvm flutter run -d <emulator-id>` を実行し、アプリからレシート解析を試す。

## 環境情報

Flutter アプリケーションおよびバックエンドは、下記のパッケージバージョンで構築されている。
実行環境は Android / iOS を想定している。

※ Genkit for Dart は Preview 版であるため、バージョン毎に大きな変更が入りうる点に留意すること。

| 項目                | バージョン |
| :------------------ | :--------- |
| Flutter             | 3.41.4     |
| Dart                | 3.11.1     |
| genkit              | 0.12.0     |
| genkit_google_genai | 0.2.3      |
| schemantic          | 0.1.1      |
| genkit_shelf        | 0.1.3      |

また、用途に応じて下記の CLI ツールを利用している。

| 項目                      | バージョン |
| :------------------------ | :--------- |
| fvm                       | 4.0.5      |
| npm                       | 11.12.1    |
| genkit-cli                | 1.31.0     |
| gcloud (Google Cloud SDK) | 562.0.0    |

- `genkit-cli`: Developer UI を使う場合に必要
- `gcloud`: Cloud Run へデプロイする場合に必要

## アプリケーション概要

レシート画像（JPG/PNG）をバックエンドの Genkit Flow へ送信し、マルチモーダルモデル（Gemini）によって以下の項目を JSON 形式で抽出する。

- **店舗情報**: 名称、住所、電話番号
- **取引情報**: 日時、合計金額
- **品目リスト**: 各商品の名称、単価、数量、金額

店舗情報については、欠損情報がある場合に Genkit Tool を利用して補完を試行する。

## セットアップ

### 1. Flutter SDK のインストール

このプロジェクトでは、Flutter のバージョン管理に [fvm](https://fvm.app/) を使用している。

```bash
# .fvmrc に記載された Flutter バージョンのインストール
fvm install

# 依存関係の取得
fvm flutter pub get
```

### 2. Genkit のインストール

Genkit の Developer UI を使用する場合は、Genkit CLI をインストールする必要がある。

```bash
# Genkit CLI をインストール
npm install -g genkit-cli
```

### 3. API Key の取得

本サンプルアプリの実行には、実行者自身が取得した API Key が必要である。
Gemini API に関する API Key の取得方法の例は、[docs/SETUP.md](docs/SETUP.md) を参照すること。

ローカルで試す場合は、`.env.example` をコピーして `.env` を作成し、少なくとも `GEMINI_API_KEY` を設定する。

```bash
cp .env.example .env
```

## アプリケーションの実行方法

動作確認のためには、バックエンドとフロントエンドの両方を起動する必要がある。
なお、バックエンドは2通りの起動方法を想定している。

- ローカルで起動する簡易的な方法
- Cloud Run にデプロイして起動する実践的な方法

### 1. バックエンドサーバーの起動

ローカルでバックエンドサーバーを起動する場合、以下のコマンドを実行する。

```bash
# ポート 3400 で起動する
fvm dart run bin/server.dart
```

Cloud Run にデプロイしたバックエンドサーバーを起動する場合は、[docs/SETUP.md](docs/SETUP.md) を参照すること。

### 2. フロントエンド(Flutterアプリ)の起動

バックエンドの接続先に応じて起動コマンドが異なる。

#### ローカル起動したバックエンドに接続する場合

```bash
# 実行デバイスの <emulator-id> を確認
fvm flutter devices

# 実行デバイスを指定して起動
fvm flutter run -d <emulator-id>
```

#### Cloud Run のバックエンドに接続する場合

Cloud Run のバックエンドに接続する場合のみ `--dart-define=API_URL=https://[Cloud RunのURL]` および `--dart-define=API_AUTH_TOKEN=[Cloud Run側に設定した値]` を指定する。

```bash
# Cloud Run 上のバックエンドへ接続して起動
fvm flutter run -d <emulator-id> --dart-define=API_URL=https://[Cloud RunのURL] --dart-define=API_AUTH_TOKEN=[Cloud Run側に設定した値]
```

### 3. Genkit Developer UI の利用 (オプション)

バックエンドの Flow のトレース確認やデバッグを行う場合は、[Genkit CLI](https://www.npmjs.com/package/genkit-cli) を使用してサーバーを起動する。

```bash
# genkit CLI をインストール
npm install -g genkit-cli

# Genkit CLI でサーバーを起動
genkit start -- fvm dart run bin/server.dart
```

起動後、ブラウザで [http://localhost:4000](http://localhost:4000) にアクセスすることで、Flow の実行履歴や各ステップの入出力を確認できる。

Genkit Developer UI で `receiptAnalysisFlow` を手動実行するための入力 JSON は、`assets/` フォルダに格納している。

## アプリケーションの動作確認の手順

1. アプリケーションが起動したら、プリセットのレシート画像を1つ選択する。
2. 「レシート解析」ボタンを押す。
3. AI によるレシート解析が行われ、結果が表示されることを確認する。

## 構成概要

- **バックエンド**: [Shelf](https://pub.dev/packages/shelf) をラップした `genkit_shelf` を使用した HTTP サーバー。Genkit Flow を提供する。
- **フロントエンド(Flutter)**: `genkit_client` を使用してバックエンドの Flow を型安全に呼び出す。
- **共有スキーマ**: `schemantic` を使用し、バックエンドとフロントエンドで同一の型定義を共有する。

```mermaid
flowchart LR
    subgraph Frontend["Frontend (Flutter App)"]
        UI["receipt_analysis_page.dart"]
        Client["genkit_client.dart"]
    end

    subgraph Shared["Shared Schema"]
        Schema["schemas.dart / schemas.g.dart"]
    end

    subgraph Backend["Backend (Dart + Shelf)"]
        Server["bin/server.dart"]
        Flow["receiptAnalysisFlow"]
        Tool["storeLookupTool"]
    end

    Gemini["Google AI API (Gemini)"]

    UI --> Client
    Client -->|HTTP / Remote Action| Server
    Server --> Flow
    Flow --> Tool
    Flow --> Gemini
    Schema -.shared types.-> Client
    Schema -.shared types.-> Flow
    Schema -.tool input/output.-> Tool
```

ローカルでは `bin/server.dart` を直接起動して接続し、外部公開や共有用途では Cloud Run へのデプロイを想定している。

## ディレクトリ構成

```text
poc-dart-genkit/
├── assets/
│   ├── receipt1.jpg                        # アプリ用プリセットレシート画像
│   ├── receipt2.jpg                        # アプリ用プリセットレシート画像
│   ├── receipt1.json                       # Developer UI 用 Flow 入力
│   └── receipt2.json                       # Developer UI 用 Flow 入力
├── bin/
│   └── server.dart                         # バックエンドサーバー エントリポイント
├── lib/
│   ├── client/
│   │   └── genkit_client.dart              # フロントエンド ロジック
│   ├── schemas/
│   │   ├── schemas.dart                    # 共通スキーマ定義
│   │   └── schemas.g.dart                  # 自動生成されたスキーマコード
│   ├── server/                             # バックエンド ロジック
│   │   ├── flows/
│   │   │   └── receipt_analysis_flow.dart  # レシート画像解析 Flow
│   │   └── tools/
│   │       └── store_lookup_tool.dart      # 店舗情報検索 Tool
│   ├── ui/
│   │   └── receipt_analysis_page.dart      # フロントエンド UI
│   └── main.dart                           # Flutter アプリ エントリポイント
├── README.md                               # 本ドキュメント
└── Dockerfile                              # Cloud Run デプロイ用イメージファイル
```

## 関連リンク

- [Zenn記事: Genkit for Dart でフル Dart な AI 機能開発](https://zenn.dev/yunosuke/articles/genkit-dart-poc)
- [Genkit 公式ドキュメント Dart版](https://genkit.dev/docs/dart/overview/)
- [Genkit Dart版 (GitHub)](https://github.com/genkit-ai/genkit-dart)

## ライセンス

このプロジェクトは [MIT License](LICENSE) の下で公開している。

本プロジェクトのコードおよび付随する成果物は、現状有姿 (`AS IS`) で提供される。
作者は、動作保証、特定用途への適合性、正確性、継続的な利用可能性を含め、明示または黙示を問わず一切の保証を行わない。

本プロジェクトの利用、改変、再配布、またはこれに起因する不具合、損害、データ消失、第三者との紛争等について、作者は責任を負わない。
詳細は [LICENSE](LICENSE) を参照すること。
