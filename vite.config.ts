import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

/** React, its JSX runtime and lucide-react come from the app (peer dependencies), never bundled here. */
const PEERS = /^(react|react-dom|lucide-react)(\/|$)/

// Library build: dist/index.js (ES module) and dist/player-kit.css. The types come from tsc
// (tsconfig.build.json) into the same folder.
export default defineConfig({
  plugins: [react()],
  build: {
    lib: {
      entry: 'src/index.ts',
      formats: ['es'],
      fileName: 'index',
      cssFileName: 'player-kit',
    },
    rolldownOptions: {
      external: (id) => PEERS.test(id),
    },
    sourcemap: true,
    // The app minifies its own bundle; a readable build is easier to debug from it.
    minify: false,
    emptyOutDir: true,
  },
})
