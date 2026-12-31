import { afterEach, describe, expect, it, vi } from 'vitest';
import html from '../../index.html?raw';
import { findEnvProblems, transformHtml } from '../../vite/environment';

const valid = {
  VITE_SERVER_URL: 'https://dev-api.regex-hunting.com',
  VITE_SITE_URL: 'https://dev.regex-hunting.com',
  VITE_GITHUB_APP_ID: 'github',
  VITE_GOOGLE_APP_ID: 'google',
};

describe('ビルド時の環境変数の確認', () => {
  it('必須の値がそろっていれば、トラッキングIDがなくても問題にしない', () => {
    expect(findEnvProblems('dev', valid)).toEqual([]);
    expect(findEnvProblems('production', { ...valid, VITE_SITE_URL: undefined })).toEqual([]);
  });

  it('足りない名前をすべて返す。空文字も足りないとみなす', () => {
    expect(findEnvProblems('dev', { VITE_SERVER_URL: '' })).toEqual([
      'VITE_SERVER_URL がありません',
      'VITE_GITHUB_APP_ID がありません',
      'VITE_GOOGLE_APP_ID がありません',
      'VITE_SITE_URL がありません',
    ]);
  });

  it.each(['http://localhost:3000', 'https://dev.regex-hunting.com/', 'dev.example.com'])(
    'devでは %s をURLとして認めない',
    (url) => {
      expect(findEnvProblems('dev', { ...valid, VITE_SERVER_URL: url })).toHaveLength(1);
    },
  );
});

describe('index.htmlの加工', () => {
  it('devでは解析タグと本番のドメインを残さない', () => {
    const result = transformHtml('dev', valid, html);
    expect(result).not.toMatch(
      /googletagmanager|gtag|LogRocket|lr-in|google-site-verification|www\.regex-hunting\.com|production-only/,
    );
    expect(result).toContain('content="https://dev.regex-hunting.com/ogp.jpg"');
    expect(result).toContain('<div id="root"></div>');
  });

  it.each(['production', 'development'])('%s では目印のコメントだけを消す', (mode) => {
    const expected = html
      .split('\n')
      .filter((line) => !line.includes('production-only'))
      .join('\n');
    expect(transformHtml(mode, valid, html)).toBe(expected);
    expect(expected).toContain('googletagmanager');
  });
});

describe('OAuthの戻り先', () => {
  afterEach(() => vi.unstubAllEnvs());

  it.each([
    ['', 'https://www.regex-hunting.com'],
    ['https://dev.regex-hunting.com', 'https://dev.regex-hunting.com'],
  ])('VITE_SITE_URLが「%s」なら %s に戻る', async (value, origin) => {
    vi.stubEnv('VITE_SITE_URL', value);
    vi.resetModules();
    const { gitHubOAuth, googleOAuth } = await import('../urls/index');
    expect(gitHubOAuth).toContain(`redirect_url=${origin}/callback/github/&`);
    expect(googleOAuth).toContain(`redirect_uri=${origin}/callback/google/&`);
  });
});
