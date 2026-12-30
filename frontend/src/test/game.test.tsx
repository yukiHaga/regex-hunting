import { act, fireEvent, screen } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { type ApiCall, mockApi, user } from './api';
import { renderApp } from './renderApp';

const advance = (ms: number) => act(() => vi.advanceTimersByTimeAsync(ms));

const answer = (regex: string) => {
  for (const key of regex) {
    fireEvent(document, new KeyboardEvent('keypress', { key }));
  }
  fireEvent.keyDown(document, { key: 'Enter' });
};

const startGame = async (options?: { loggedIn: boolean }): Promise<ApiCall[]> => {
  const calls = mockApi(options);
  renderApp('/games/elementary/start');
  await advance(500);
  fireEvent.click(screen.getByText('スライドを見ずに始める'));
  await advance(3000);
  return calls;
};

describe('ゲーム', () => {
  beforeEach(() => {
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout', 'performance'] });
  });

  it('開始すると1問目とヒントが表示される', async () => {
    const calls = await startGame();
    expect(calls.find((c) => c.key === 'GET /start')?.query).toBe('?difficulty=elementary');
    expect(screen.getByText('Q1')).toBeInTheDocument();
    expect(screen.getByText('問題1')).toBeInTheDocument();
    expect(screen.getByText('ヒント1')).toBeInTheDocument();
  });

  it('不正解なら一致した部分だけを強調し、次の問題に進まない', async () => {
    await startGame();
    answer('c[a]t');
    const marked = document.querySelectorAll('span[style*="background-color"]');
    expect([...marked].map((e) => e.textContent)).toEqual(['cat']);
    await advance(2500);
    expect(screen.getByText('Q1')).toBeInTheDocument();
  });

  it('正しくない正規表現を入力しても止まらない', async () => {
    await startGame();
    answer('c[');
    expect(screen.getByText('Q1')).toBeInTheDocument();
  });

  it('正解するとダメージを与えて次の問題に進む', async () => {
    await startGame();
    answer('c[ao]t');
    expect(screen.getByText('Good')).toBeInTheDocument();
    expect(screen.getByText(/に10ダメージ/)).toBeInTheDocument();
    await advance(2000);
    expect(screen.getByText('Q2')).toBeInTheDocument();
  });

  it('ログイン中に10問正解するとクリアになり、結果を送信する', async () => {
    const calls = await startGame({ loggedIn: true });
    for (let i = 0; i < 10; i++) {
      answer('c[ao]t');
      await advance(2000);
    }
    expect(screen.getAllByText('GAME CLEAR').length).toBeGreaterThan(0);
    expect(screen.getByText('獲得経験値')).toBeInTheDocument();
    await advance(6900);
    const finish = calls.filter((c) => c.key === 'POST /finish');
    expect(finish).toHaveLength(1);
    expect(finish[0].withCredentials).toBe(true);
    expect(finish[0].body).toMatchObject({
      game_management: { difficulty: 'elementary', game_result: 'win' },
      current_user: {
        rank: user.rank,
        total_experience: user.total_experience + 200,
        temporary_experience: user.temporary_experience + 200,
      },
    });
    expect(
      (finish[0].body as { judgement: { correct: unknown[] } }).judgement.correct,
    ).toHaveLength(10);
  });

  it('5回時間切れになるとゲームオーバーになる', async () => {
    const calls = await startGame();
    for (let i = 0; i < 5; i++) {
      const label = screen.getAllByText('TIME')[0].closest('div') as HTMLElement;
      const gauge = label.nextElementSibling?.firstElementChild?.firstElementChild as HTMLElement;
      // jsdomはanimationに対応しておらず、Reactは接頭辞付きのイベントを待ち受ける
      fireEvent(gauge, new Event('webkitAnimationEnd', { bubbles: true }));
      await advance(2000);
    }
    expect(screen.getAllByText('GAME OVER').length).toBeGreaterThan(0);
    await advance(6900);
    expect(calls.find((c) => c.key === 'POST /finish')?.body).toMatchObject({
      game_management: { game_result: 'lose' },
    });
  });
});
