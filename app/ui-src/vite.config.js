import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import { fileURLToPath } from 'node:url';
import notices from './notices.js';

const here = p => fileURLToPath(new URL(p, import.meta.url));

export default defineConfig({
  plugins: [react(), notices(here('.'), here('../../THIRD-PARTY-NOTICES.txt'))],
  base: './',
  build: { outDir: '../web', emptyOutDir: true, assetsInlineLimit: 0, chunkSizeWarningLimit: 900 },
  server: { proxy: { '/api': 'http://127.0.0.1:8787' } }
});
