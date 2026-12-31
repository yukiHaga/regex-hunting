import react from '@vitejs/plugin-react';
import { defineConfig } from 'vitest/config';
import { environment } from './vite/environment.ts';

export default defineConfig({
  plugins: [react(), environment()],
  server: {
    // Rails側のCORS設定(config/initializers/cors.rb)がこのポートを許可している
    port: 3001,
    strictPort: true,
  },
  preview: {
    port: 3001,
    strictPort: true,
  },
  test: {
    environment: 'jsdom',
    setupFiles: ['./src/test/setup.ts'],
    env: { VITE_SERVER_URL: 'http://api.test' },
    restoreMocks: true,
  },
});
