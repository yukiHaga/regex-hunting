# Regex Hunting フロントエンド

React + TypeScript + Vite。Node.js と pnpm のバージョンは、ルートの `.node-version` と `package.json` の `packageManager` に従う。

## セットアップ

```sh
pnpm install
cp .env.example .env # 値を設定する
pnpm dev             # http://localhost:3001
```

APIサーバー(Rails)は別途起動しておく。CORSの設定上、開発サーバーのポートは3001に固定している。

## コマンド

| コマンド         | 内容                                                 |
| ---------------- | ---------------------------------------------------- |
| `pnpm dev`       | 開発サーバーを起動する                               |
| `pnpm build`     | 型チェックのあと、`dist/` に本番用ファイルを出力する |
| `pnpm build:dev` | 検証用環境dev向けに、`dist/` へ出力する              |
| `pnpm preview`   | `dist/` の内容をローカルで確認する                   |
| `pnpm typecheck` | 型チェック                                           |
| `pnpm check`     | Biomeでlintと整形の確認をする                        |
| `pnpm lint`      | Biomeでlintだけを実行する                            |
| `pnpm format`    | Biomeで整形する                                      |
| `pnpm test`      | Vitestでテストを実行する                             |

## 環境

| 環境        | 用途               | コマンド         | 値を書くファイル  |
| ----------- | ------------------ | ---------------- | ----------------- |
| development | 手元のローカル環境 | `pnpm dev`       | `.env`            |
| dev         | AWS上の検証用環境  | `pnpm build:dev` | `.env.dev`        |
| production  | 本番環境           | `pnpm build`     | `.env.production` |

値はファイルの代わりに、同じ名前の環境変数でも渡せる。両方あれば環境変数が優先される。`.env` はどの環境でも読み込まれるため、`.env.dev` や `.env.production` に書き忘れた値は `.env` の値になる。

### 環境変数

| 名前                  | dev  | production | 内容                                                                                           |
| --------------------- | ---- | ---------- | ---------------------------------------------------------------------------------------------- |
| `VITE_SERVER_URL`     | 必須 | 必須       | APIのURL(`/api/v1` は付けない)                                                                 |
| `VITE_SITE_URL`       | 必須 | 任意       | 画面を公開するURL。OAuthの戻り先と結果のシェアに使う。省略時は `https://www.regex-hunting.com` |
| `VITE_GITHUB_APP_ID`  | 必須 | 必須       | GitHubのOAuthアプリのクライアントID                                                            |
| `VITE_GOOGLE_APP_ID`  | 必須 | 必須       | GoogleのOAuthアプリのクライアントID                                                            |
| `VITE_G_TRACKING_ID`  | 不要 | 任意       | GoogleアナリティクスのID                                                                       |
| `VITE_UA_TRACKING_ID` | 不要 | 任意       | GoogleアナリティクスのID(旧形式)                                                               |

必須の値が無いと、足りない名前を表示してビルドを止める。devの `VITE_SERVER_URL` と `VITE_SITE_URL` は、`https://ドメイン` の形でなければ止める。

devのビルドでは、`index.html` の `production-only` で囲んだ部分(Googleアナリティクス、LogRocket、Search Consoleの確認タグ)を取り除く。

### S3 + CloudFrontで配信するとき

画面とAPIを同じドメインに置く場合は、`VITE_SERVER_URL` と `VITE_SITE_URL` に同じURLを指定し、次のように振り分ける。

| パス                                | 転送先 | 設定                                                                                                                         |
| ----------------------------------- | ------ | ---------------------------------------------------------------------------------------------------------------------------- |
| `/api/*`、`/rails/active_storage/*` | Rails  | キャッシュしない。全メソッドを許可し、Cookie、クエリ、`Host`、`X-CSRF-Token` を転送する。`X-Forwarded-Proto: https` を付ける |
| `/assets/*`                         | S3     | ファイル名にハッシュが付くため、長期間キャッシュしてよい                                                                     |
| それ以外                            | S3     | `/my-page` のような画面のパスは、CloudFront Functionsで `/index.html` に書き換える。`index.html` はキャッシュさせない        |

画面のパスの対応に、CloudFrontのカスタムエラーレスポンス(403や404を `index.html` に置き換える設定)は使わない。ディストリビューション全体に効くため、APIの404まで置き換わり、ログイン失敗などのエラーが表示されなくなる。
