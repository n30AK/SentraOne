import { defineConfig } from 'vite';

export default defineConfig({
  // Relative asset URLs work on GitHub Pages project paths and root-hosted static deploys.
  base: './',
  // Three.js is loaded only when users open the optional 3D design mode.
  build: { chunkSizeWarningLimit: 900 },
  server: {
    host: '0.0.0.0',
    allowedHosts: ['.e2b.app'],
  },
  preview: {
    host: '0.0.0.0',
    allowedHosts: ['.e2b.app'],
  },
});
