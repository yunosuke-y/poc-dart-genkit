# Cloud Run デプロイと Secret Manager 設定ガイド (PoC 向け)

Gemini API Key を発行し、Google Cloud の Secret Manager で管理し、Cloud Run にデプロイしたアプリから利用するまでの一連の手順を解説する。

本ドキュメントは **PoC 向けの最小構成** を対象としている。実際に動くところまでを主眼としており、一般公開向けの認証・レート制限・監査・CI/CD 設計までは含まない。

一般公開する場合は、Cloud Run の未認証公開を避け、IAM または API Gateway による認証、Cloud Armor 等によるレート制限、入力サイズ制限、モニタリング、鍵ローテーション等を別途設計すること。

## 事前に決める値

本手順では以下の変数を使用する。先に決めておくこと。

| 変数名               | 例                 | 用途                                       |
| :------------------- | :----------------- | :----------------------------------------- |
| `PROJECT_ID`         | `my-genkit-poc`    | デプロイ先の Google Cloud プロジェクト ID  |
| `REGION`             | `asia-northeast1`  | Cloud Run / Artifact Registry のリージョン |
| `SERVICE_NAME`       | `receipt-analyzer` | Cloud Run サービス名                       |
| `IMAGE_REPO`         | `receipt-analyzer` | Artifact Registry のリポジトリ名           |
| `GEMINI_SECRET_NAME` | `GEMINI_API_KEY`   | Gemini API Key を格納する Secret 名        |
| `AUTH_SECRET_NAME`   | `API_AUTH_TOKEN`   | 共有トークンを格納する Secret 名           |

必要に応じて事前に環境変数へ設定しておく。

```bash
export PROJECT_ID="<your-project-id>"
export REGION="asia-northeast1"
export SERVICE_NAME="receipt-analyzer"
export IMAGE_REPO="receipt-analyzer"
export GEMINI_SECRET_NAME="GEMINI_API_KEY"
export AUTH_SECRET_NAME="API_AUTH_TOKEN"
```

## 全体の処理の流れ

本ドキュメントで解説する処理全体の流れは図の通りである。

![システム構成](images/system-architecture.drawio.png)

## 0. 各種 API の有効化

本手順で登場する Google Cloud サービスは、Gemini API, Cloud Run, Cloud Build, Artifact Registry, Secret Manager である。
これらの API を CLI で一括有効化するコマンドを下記に示す。

```bash
gcloud services enable \
    generativelanguage.googleapis.com \
    run.googleapis.com \
    cloudbuild.googleapis.com \
    artifactregistry.googleapis.com \
    secretmanager.googleapis.com \
    --project $PROJECT_ID
```

コンソールで逐次確認しながら有効化したい場合は下記の手順を実行する。

1. **[API とサービス] > [ライブラリ]** ページへ移動する。
2. 検索窓に対象の API 名を入力して、**[有効にする]** をクリックする。
   - Generative Language API
   - Cloud Run Admin API
   - Cloud Build API
   - Artifact Registry API
   - Secret Manager API

## 1. Gemini API Key の発行方法

API Key の発行方法は、Google AI Studio を使用する方法と、Google Cloud Console を使用する方法の 2 通りがある。

### 1.1 Google AI Studio での API Key 発行

Google AI Studio は、Google の生成AIモデルをサクッと試せる開発者向けツールである。
無料枠の制限内で、簡単に Gemini API Key を発行することができる。

1.  [Google AI Studio](https://aistudio.google.com/) にアクセスする。
2.  左メニューの **"Get API key"** をクリックする。
3.  **"Create API key in new project"** を選択して API Key を発行する（既存のプロジェクトがある場合はそちらを選択してもよい）。
4.  発行された `API_KEY` をコピーしておく。

### 1.2 Google Cloud Console での API Key 発行

Google AI Studio では、API Key のアクセス制御など、細かな管理を実施しづらい。
長期運用を想定する場合は、Google Cloud Console で発行し、設定値を管理することが推奨される。
(Google AI Studio で発行した API Key についても、Google Cloud プロジェクトに紐づけることで、Google Cloud Console 上で同様の管理が可能となる。)

コマンド手順：

```bash
# API キーを作成する
gcloud services api-keys create \
  --display-name="<KEY_NAME>" \
  --api-target=service=generativelanguage.googleapis.com \
  --project $PROJECT_ID

# 出力結果の keyString（実際の API Key の値）を確認する
```

コンソール手順：

1.  **[API とサービス] > [認証情報] > [認証情報を作成] > [API キー]** をクリックする。
2.  **[API キーの作成]** ダイアログが表示されるので、必要項目を入力して **[作成]** をクリックする。
    - **名前**: 任意の名前を入力 (`gemini-api-key-main` など)
    - **サービス アカウントを介して API 呼び出しを認証する**: API Key 方式のため使用しない
    - **アプリケーションの制限**: PoC では未設定でもよいが、長期利用や公開用途では必ず検討する
    - **API の制限**: `Generative Language API` のみにチェックを入れる (これによって、万が一の漏洩時でも Gemini 以外の Google Cloud リソースへのアクセスを制限できる)
3.  作成された API Key がダイアログに表示されるので、コピーしておく。

## 2. Secret Manager へのシークレット保存 (図中①)

Cloud Run では `.env` を使わず、機密情報は Secret Manager に保存する。
本プロジェクトでは最低限、以下の 2 つを登録する。

- `GEMINI_API_KEY`: Gemini API Key
- `API_AUTH_TOKEN`: Cloud Run でのみ使用する共有トークン

コマンド手順：

```bash
# シークレットとして Gemini API Key を保存する
# <SECRET_NAME> は任意だが、Google の公式ドキュメントに合わせて GEMINI_API_KEY とすることを推奨する
# 入力を求められるので、キーを貼り付けてEnterを押す（入力内容は表示されない）
read -s YOUR_GEMINI_API_KEY
echo -n "$YOUR_GEMINI_API_KEY" | gcloud secrets create "$GEMINI_SECRET_NAME" \
  --data-file=- \
  --project $PROJECT_ID
unset YOUR_GEMINI_API_KEY

# シークレットとして PoC 用共有トークンを生成して保存する
AUTH_TOKEN="$(openssl rand -base64 32 | tr '+/' '-_' | tr -d '=')"
echo -n "$AUTH_TOKEN" | gcloud secrets create "$AUTH_SECRET_NAME" \
  --data-file=- \
  --project $PROJECT_ID
unset AUTH_TOKEN
```

コンソール手順：

1.  **[セキュリティ] > [Secret Manager] > [シークレットを作成]** をクリックする。
2.  必要項目を入力して **[シークレットを作成]** をクリックする。
    - **名前**: `GEMINI_API_KEY` (Google が[公式ドキュメント](https://ai.google.dev/gemini-api/docs/api-key?hl=ja)で推奨する命名)
    - **シークレットの値**: 発行した API Key を貼り付け
    - **その他のフィールド**: デフォルトでOK
3.  同様に、`API_AUTH_TOKEN` という名前で共有トークンも登録する。

## 3. Cloud Build と Cloud Run のサービスアカウント作成と権限付与

デフォルトで用意されているサービスアカウント `[プロジェクト番号]-compute@developer.gserviceaccount.com` へ安易に権限を積むのではなく、最小権限の原則に従って **ビルド時** と **実行時** の責務を分離したサービスアカウントを用意し、必要最小限のロールのみを付与する。

### 3.1 Cloud Build 用サービスアカウント（`cloud-build-sa`）

`gcloud run deploy --source .` 実行時のビルド工程で使用する。

| ロール                          | 用途                                |
| :------------------------------ | :---------------------------------- |
| `roles/logging.logWriter`       | ビルドログの出力                    |
| `roles/artifactregistry.writer` | Artifact Registry へのイメージ push |
| `roles/storage.objectViewer`    | GCS 上のソースコードの読み取り      |

コマンド手順：

```bash
gcloud iam service-accounts create cloud-build-sa \
  --project $PROJECT_ID

gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:cloud-build-sa@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/logging.logWriter"

gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:cloud-build-sa@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/artifactregistry.writer"

gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:cloud-build-sa@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/storage.objectViewer"
```

コンソール手順：

1. **[IAM と管理] > [サービスアカウント]** ページへ移動する。
2. **[サービスアカウントを作成]** をクリックし、`cloud-build-sa` を作成する。
3. `cloud-build-sa` に以下のロールを付与する。
   - `Logging のログ書き込み (roles/logging.logWriter)`
   - `Artifact Registry のライター (roles/artifactregistry.writer)`
   - `Storage のオブジェクト閲覧者 (roles/storage.objectViewer)`

### 3.2 Cloud Run 実行用サービスアカウント（`cloud-run-sa`）

デプロイされたコンテナの実行時に使用する。

Secret Manager へのアクセス権限は **プロジェクトレベルではなく、特定のシークレットに対して付与する** のがベストプラクティスである点に注意する。

| ロール                               | 用途                                                             |
| :----------------------------------- | :--------------------------------------------------------------- |
| `roles/secretmanager.secretAccessor` | Secret Manager の `GEMINI_API_KEY` / `API_AUTH_TOKEN` の読み取り |

コマンド手順：

```bash
gcloud iam service-accounts create cloud-run-sa \
  --project $PROJECT_ID

# `projects` ではなく `secrets` を指定する点に注意
gcloud secrets add-iam-policy-binding "$GEMINI_SECRET_NAME" \
    --member="serviceAccount:cloud-run-sa@${PROJECT_ID}.iam.gserviceaccount.com" \
    --role="roles/secretmanager.secretAccessor" \
    --project $PROJECT_ID

gcloud secrets add-iam-policy-binding "$AUTH_SECRET_NAME" \
    --member="serviceAccount:cloud-run-sa@${PROJECT_ID}.iam.gserviceaccount.com" \
    --role="roles/secretmanager.secretAccessor" \
    --project $PROJECT_ID
```

コンソール手順：

1. **[IAM と管理] > [サービスアカウント]** ページへ移動する。
2. **[サービスアカウントを作成]** をクリックし、必要項目を入力して **[完了]** をクリックする。
   - **サービスアカウント名**: 任意の名前を入力 (`cloud-run-sa`)
   - **サービスアカウントID**: 一意のIDを入力
   - **サービスアカウントの説明**: 任意の説明を入力
   - **ロール**: 指定しない
   - **サービスアカウントユーザーロール**: 指定しない
   - **サービスアカウント管理者ロール**: 指定しない
3. **[セキュリティ] > [Secret Manager] > [対象シークレット] > [権限] > [アクセスを許可]** をクリックし、`cloud-run-sa` に `roles/secretmanager.secretAccessor` を付与する。
4. 上記を `GEMINI_API_KEY` と `API_AUTH_TOKEN` の両方に対して実施する。

## 4. Artifact Registry リポジトリの作成

`gcloud run deploy --source .` を実行する前に、コンテナイメージの保存先として Artifact Registry リポジトリを作成する。

```bash
gcloud artifacts repositories create "$IMAGE_REPO" \
  --repository-format=docker \
  --location "$REGION" \
  --project "$PROJECT_ID"
```

## 5. Cloud Run へのアプリケーションのデプロイとシークレットの紐付け (図中②~⑥)

Cloud Run へアプリケーションをデプロイする。
下記コマンドを実行すると、実際には図中②〜⑥の一連の操作が実行される。

```bash
gcloud run deploy "$SERVICE_NAME" \
  --source . \
  --region "$REGION" \
  --project "$PROJECT_ID" \
  --build-service-account "projects/${PROJECT_ID}/serviceAccounts/cloud-build-sa@${PROJECT_ID}.iam.gserviceaccount.com" \
  --service-account "cloud-run-sa@${PROJECT_ID}.iam.gserviceaccount.com" \
  --allow-unauthenticated \
  --set-secrets="GEMINI_API_KEY=${GEMINI_SECRET_NAME}:latest,API_AUTH_TOKEN=${AUTH_SECRET_NAME}:latest" \
  --set-env-vars="REQUEST_TIMEOUT_SECONDS=90,MAX_IMAGE_BYTES=1048576"
```

上記のポイントは以下の通りである。

- `--build-service-account=...` により、Cloud Build 実行時に `cloud-build-sa` を使用する。
- `--service-account=...` により、Cloud Run 実行時に `cloud-run-sa` を使用する。
- `--set-secrets=...` により、Secret Manager の値をコンテナ環境変数として注入する。コンテナ起動時にマウントされる。
- `--set-env-vars=...` により、アプリ実装が参照する追加設定値を渡す。

アプリケーション内からは Dart の `Platform.environment['GEMINI_API_KEY']` や `Platform.environment['API_AUTH_TOKEN']` として読み取るだけでよい。

デプロイ完了後、下記コマンドで疎通確認を実施する。

```bash
curl -i https://[Cloud Run の URL]/health
```

## 6. 補足: PoC における Cloud Run のアクセス制御

この章は追加の設定手順ではなく、**2章で作成した共有トークン**と**5章で Cloud Run へ注入したシークレット**を、PoC のアクセス制御としてどのように使うかを補足するものである。

本来、Cloud Run は認証を必須とすべきサービスだが、今回は PoC 向けの最小構成として `--allow-unauthenticated` を指定している。
ただし、これでは URL さえ知っていれば誰でもアクセスできてしまうため、「URL + トークン」の組み合わせによって無差別アクセスを防止することで、最低限のアクセス制御を設定する。

クライアントアプリ側では `API_AUTH_TOKEN` を `--dart-define=API_AUTH_TOKEN=...` として渡し、リクエストヘッダー `X-API-Token` に含めて送信する。
Cloud Run 側では Secret Manager から同じ値を注入し、受信時に検証する。

あくまで PoC 向けの最小構成であり、モバイルアプリからのリバースエンジニアリング、ログ漏れ、端末上の通信観測などでトークンが漏洩した場合は、想定外のクライアントからも呼ぶことができてしまう。
一般公開する場合は、Cloud Run の未認証公開を避け、IAM または API Gateway による認証と、Cloud Armor 等によるレート制限、加えて入力サイズ制限を導入するなど、パフォーマンスやセキュリティの観点から、プロジェクトの要件に合わせて適切な構成を必ず検討する必要がある。

## 7. 管理とモニタリング

異常なアクセスや予期せぬコストの発生を防ぐため、使用しない時は Cloud Run を停止するか、定期的なモニタリングを推奨する。

コンソール手順：

- **[API とサービス] > [有効な API とサービス]** で、Gemini API のトラフィック、エラー率、レイテンシを確認できる。
- **[Cloud Run] > [サービス] > [対象サービス] > [ログ]** で、アプリケーションのログを確認できる。
