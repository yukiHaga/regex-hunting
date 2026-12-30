import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it, vi } from 'vitest';
import { mockApi } from './api';
import { renderApp } from './renderApp';

describe('主要画面の表示', () => {
  it('トップページに3つのクエストが表示される', async () => {
    mockApi();
    renderApp('/');
    expect(await screen.findByText('正規表現を学ぶ狩りに出よう')).toBeInTheDocument();
    for (const title of ['初級編', '中級編', '上級編']) {
      expect(screen.getByText(title)).toBeInTheDocument();
    }
  });

  it('ログインすると、入力値を送信してマイページに移動する', async () => {
    const calls = mockApi();
    const u = userEvent.setup();
    renderApp('/');
    // jsdomでは画面幅によるCSSの出し分けで非表示と判定されるため、hiddenも対象にする
    await u.click(await screen.findByRole('button', { name: 'ログイン', hidden: true }));
    const dialog = await screen.findByRole('dialog');
    await u.type(within(dialog).getByLabelText('メールアドレス'), 'hunter@example.com');
    await u.type(within(dialog).getByLabelText('パスワード'), 'Password1');
    await u.click(within(dialog).getByRole('button', { name: 'ログイン' }));

    expect(await screen.findByText('学習カレンダー')).toBeInTheDocument();
    expect(calls.find((c) => c.key === 'POST /login')).toMatchObject({
      body: { email: 'hunter@example.com', password: 'Password1' },
      csrfToken: 'token-1',
      withCredentials: true,
    });
  });

  it('マイページにユーザー情報とクリア回数が表示される', async () => {
    mockApi({ loggedIn: true });
    renderApp('/my-page');
    expect(await screen.findByText('テストハンター')).toBeInTheDocument();
    expect(await screen.findByText('7')).toBeInTheDocument();
  });

  it('ランキングに名前とクリアタイムが表示される', async () => {
    mockApi();
    renderApp('/rankings');
    expect(await screen.findByText('一位の人')).toBeInTheDocument();
    expect(screen.getByText('01:05')).toBeInTheDocument();
  });

  it('アカウント設定に現在の名前が入っている', async () => {
    mockApi({ loggedIn: true });
    renderApp('/account-settings');
    expect(await screen.findByDisplayValue('テストハンター')).toBeInTheDocument();
  });

  it.each([
    ['/users/password/new', 'パスワードを忘れた場合'],
    ['/users/password/edit?token=t', '新しいパスワードを入力してください。'],
    ['/privacy-policy', '4. アクセス解析ツール'],
    ['/no-such-page', 'Back to Top'],
  ])('%s が表示される', async (path, title) => {
    mockApi();
    renderApp(path);
    expect(await screen.findByText(title)).toBeInTheDocument();
  });

  it('OAuthのstateが一致しなければAPIを呼ばずトップに戻る', async () => {
    const calls = mockApi();
    renderApp('/callback/github/?code=c&state=bad');
    await waitFor(() => expect(window.location.pathname).toBe('/'));
    expect(await screen.findByText('ログインに失敗しました。')).toBeInTheDocument();
    expect(calls.some((c) => c.key.includes('oauth'))).toBe(false);
  });

  it('画面の表示中にReactの警告やエラーが出ない', async () => {
    const error = vi.spyOn(console, 'error').mockReturnValue();
    mockApi({ loggedIn: true });
    renderApp('/my-page');
    await screen.findByText('テストハンター');
    expect(error.mock.calls).toEqual([]);
  });
});
