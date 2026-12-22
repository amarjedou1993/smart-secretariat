import { fileURLToPath } from 'node:url';
import react from '@vitejs/plugin-react';
import { defineConfig, type Plugin } from 'vite';
import { viteSingleFile } from 'vite-plugin-singlefile';

const root = fileURLToPath(new URL('.', import.meta.url));

/** Flutter's .arb files are the one source of the French and Arabic words. */
function arb(): Plugin {
  return {
    name: 'arb',
    enforce: 'pre',
    transform(code, id) {
      if (!id.endsWith('.arb')) return null;
      const all = JSON.parse(code) as Record<string, unknown>;
      const words = Object.fromEntries(
        Object.entries(all).filter(([k]) => !k.startsWith('@')),
      );
      return { code: `export default ${JSON.stringify(words)}`, map: null };
    },
  };
}

/**
 * Content-Security-Policy of the built page: only our own files and the
 * Firebase demo project. The ministry's server will send the same policy as
 * a header, without the Google hosts.
 */
function csp(): Plugin {
  const policy = [
    "default-src 'self'",
    "script-src 'self'",
    "style-src 'self' 'unsafe-inline'",
    "img-src 'self' data: blob:",
    "media-src 'self' blob:",
    // A speech is a PDF read inside the page.
    "frame-src blob:",
    "font-src 'self'",
    "connect-src 'self' https://firestore.googleapis.com https://identitytoolkit.googleapis.com https://securetoken.googleapis.com",
    "object-src 'none'",
    "base-uri 'none'",
    "form-action 'self'",
  ].join('; ');
  return {
    name: 'csp',
    apply: 'build',
    transformIndexHtml: () => [
      {
        tag: 'meta',
        attrs: { 'http-equiv': 'Content-Security-Policy', content: policy },
        injectTo: 'head-prepend',
      },
    ],
  };
}

export default defineConfig(({ mode }) => {
  const single = mode === 'singlefile';
  return {
    root,
    plugins: [
      arb(),
      react(),
      ...(single ? [viteSingleFile()] : [csp()]),
    ],
    server: { fs: { allow: ['..'] } },
    build: single
      ? { outDir: 'dist-demo', copyPublicDir: false, assetsInlineLimit: 10_000_000 }
      : { outDir: 'dist', chunkSizeWarningLimit: 700 },
    test: { environment: 'jsdom', setupFiles: ['test/setup.ts'] },
  };
});
