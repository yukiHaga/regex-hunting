import axios, { AxiosHeaders, type InternalAxiosRequestConfig } from 'axios';

export const user = {
  id: 1,
  name: 'テストハンター',
  email: 'hunter@example.com',
  rank: 3,
  total_experience: 900,
  maximum_experience_per_rank: 700,
  temporary_experience: 350,
  prev_temporary_experience: 100,
  active_title: '見習いハンター',
  open_rank: true,
  image: null,
};

const question = (id: number) => ({
  id,
  sentence: `問題${id}`,
  target_sentence: 'cat cot cut',
  sample_answer: 'c[ao]t',
  hint: `ヒント${id}`,
  commentary: '解説',
  difficulty: 'elementary',
  created_at: '',
  updated_at: '',
});

const responses = (loggedIn: boolean): Record<string, unknown> => ({
  'GET /current_user_logged_in': { session: loggedIn, user: loggedIn ? user : {} },
  'GET /ranking': {
    top_ten_elementary: [
      {
        min_result_time: 65000,
        user: { name: '一位の人', rank: 9, active_title: '達人', image: null },
      },
    ],
    top_ten_intermediate: [],
    top_ten_advanced: [],
  },
  'GET /users/1/my-page': {
    game_frequencies_per_day: {},
    total_time_per_difficulty: { elementary: 0, intermediate: 0, advanced: 0 },
    game_clear_count_per_difficulty: { elementary: 7, intermediate: 0, advanced: 0 },
    fast_time_per_difficulty: { elementary: 0, intermediate: 0, advanced: 0 },
    owned_titles: [],
  },
  'GET /start': {
    game_management: { difficulty: 'elementary', game_result: 'progress' },
    questions: Array.from({ length: 14 }, (_, i) => question(i + 1)),
    monster: { attack: 50, defence: 10, max_hp: 100 },
    user,
  },
  'POST /finish': { send_game_data: true, session: true, user: { ...user, rank_up: false } },
  'POST /login': { session: true, user },
});

export type ApiCall = {
  key: string;
  query: string;
  body: unknown;
  csrfToken: unknown;
  withCredentials: boolean | undefined;
};

// 実際の通信はせず、axiosの設定とヘッダーを記録して決まった応答を返す
export const mockApi = ({ loggedIn = false } = {}): ApiCall[] => {
  const calls: ApiCall[] = [];
  const table = responses(loggedIn);
  delete axios.defaults.headers.common['X-CSRF-Token'];
  axios.defaults.adapter = async (config: InternalAxiosRequestConfig) => {
    const url = new URL(config.url ?? '');
    const key = `${config.method?.toUpperCase()} ${url.pathname.replace('/api/v1', '')}`;
    calls.push({
      key,
      query: url.search,
      body: config.data ? JSON.parse(config.data) : undefined,
      csrfToken: config.headers.get('X-CSRF-Token'),
      withCredentials: config.withCredentials,
    });
    if (url.origin !== 'http://api.test' || !(key in table)) {
      throw new Error(`想定外のリクエスト: ${key}`);
    }
    return {
      data: table[key],
      status: 200,
      statusText: 'OK',
      headers: new AxiosHeaders({ 'x-csrf-token': `token-${calls.length}` }),
      config,
    };
  };
  return calls;
};
