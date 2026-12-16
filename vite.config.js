import { defineConfig } from 'vite';

export default defineConfig({
  // Relative asset URLs work on GitHub Pages project paths and root-hosted static deploys.
  base: './',
  server: {
    host: '0.0.0.0',
    allowedHosts: ['.e2b.app'],
  },
  preview: {
    host: '0.0.0.0',
    allowedHosts: ['.e2b.app'],
  },
});
