import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

// The registries don't answer a browser's requests from another site, so the dev server forwards them,
// without the browser's origin, referrer or cookies: only the illness's English name goes out, as in the app.
const withoutBrowserHeaders = (proxy) =>
  proxy.on('proxyReq', (request) => {
    request.removeHeader('origin');
    request.removeHeader('referer');
    request.removeHeader('cookie');
  });

export default defineConfig({
  plugins: [react()],
  // The same open data the iPhone app bundles, served from where the app keeps it.
  publicDir: '../ios/FarmacoSicuro/Content/Data',
  server: {
    port: 5173,
    proxy: {
      '/api/ctgov': {
        target: 'https://clinicaltrials.gov',
        changeOrigin: true,
        rewrite: (path) => path.replace(/^\/api\/ctgov/, '/api/v2'),
        configure: withoutBrowserHeaders,
      },
      '/api/ctis': {
        target: 'https://euclinicaltrials.eu',
        changeOrigin: true,
        rewrite: (path) => path.replace(/^\/api\/ctis/, '/ctis-public-api'),
        configure: withoutBrowserHeaders,
      },
    },
  },
});
