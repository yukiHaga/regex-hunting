import type { Plugin } from 'vite';

type Env = Record<string, string | undefined>;

const PRODUCTION_SITE_URL = 'https://www.regex-hunting.com';
const PRODUCTION_ONLY =
  /[ \t]*<!-- production-only:start -->\n([\s\S]*?)[ \t]*<!-- production-only:end -->\n/g;

const REQUIRED = ['VITE_SERVER_URL', 'VITE_GITHUB_APP_ID', 'VITE_GOOGLE_APP_ID'];
// VITE_SITE_URLを省略すると本番のドメインになるため、devでは必須にする
const REQUIRED_IN_DEV = [...REQUIRED, 'VITE_SITE_URL'];

// 足りない値や、devで使えない値の説明を返す。問題がなければ空の配列になる
export const findEnvProblems = (mode: string, env: Env): string[] => {
  const required = mode === 'dev' ? REQUIRED_IN_DEV : REQUIRED;
  const problems = required.filter((name) => !env[name]).map((name) => `${name} がありません`);

  // .env の手元用の値(http://localhost:3000 など)も読み込まれるため、devでは混入を止める
  const origins = mode === 'dev' ? ['VITE_SERVER_URL', 'VITE_SITE_URL'] : ['VITE_SITE_URL'];
  for (const name of origins) {
    const value = env[name];
    if (value && !/^https:\/\/[^/?#\s]+$/.test(value)) {
      problems.push(`${name} は https://ドメイン の形にしてください(末尾の / は不要)`);
    }
  }
  return problems;
};

// devでは本番用の解析タグなどを取り除き、URLを差し替える。それ以外では目印のコメントだけを消す
export const transformHtml = (mode: string, env: Env, html: string): string => {
  if (mode !== 'dev') return html.replace(PRODUCTION_ONLY, '$1');
  return html
    .replace(PRODUCTION_ONLY, '')
    .replaceAll(PRODUCTION_SITE_URL, env.VITE_SITE_URL || PRODUCTION_SITE_URL);
};

export const environment = (): Plugin => {
  let mode = '';
  let env: Env = {};
  return {
    name: 'environment',
    configResolved(config) {
      mode = config.mode;
      env = config.env;
      if (config.command !== 'build') return;
      const problems = findEnvProblems(mode, env);
      if (problems.length > 0) {
        throw new Error(
          `環境変数を確認してください(mode: ${mode})\n${problems.map((p) => `  - ${p}`).join('\n')}`,
        );
      }
    },
    transformIndexHtml: {
      order: 'pre',
      handler: (html) => transformHtml(mode, env, html),
    },
  };
};
