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
| `pnpm preview`   | `dist/` の内容をローカルで確認する                   |
| `pnpm typecheck` | 型チェック                                           |
| `pnpm check`     | Biomeでlintと整形の確認をする                        |
| `pnpm lint`      | Biomeでlintだけを実行する                            |
| `pnpm format`    | Biomeで整形する                                      |
| `pnpm test`      | Vitestでテストを実行する                             |
