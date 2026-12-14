import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import tailwindcss from '@tailwindcss/vite';

/** GitHub Pages serves a project site under /<repo>/, so every asset URL has to
 * carry that prefix. A hard refresh on a deep link is handled by 404.html, which
 * this plugin writes as a copy of index.html: Pages answers an unknown path with
 * it, the app boots, and the router takes over. */
function pagesFallback(): import('vite').Plugin {
  return {
    name: 'pages-404',
    enforce: 'post',
    generateBundle(_options, bundle) {
      const index = bundle['index.html'];
      if (index && index.type === 'asset') {
        this.emitFile({ type: 'asset', fileName: '404.html', source: index.source });
      }
    },
  };
}

export default defineConfig({
  base: '/Gym-App/',
  plugins: [react(), tailwindcss(), pagesFallback()],
  build: {
    target: 'es2022',
    rollupOptions: {
      output: {
        // Three stable vendors, cached across deploys, so a change to one screen
        // never re-downloads React or the Supabase client.
        manualChunks(id: string) {
          if (!id.includes('node_modules')) return undefined;
          if (id.includes('@supabase')) return 'supabase';
          if (id.includes('react-router') || id.includes('@remix-run')) return 'router';
          if (id.includes('@tanstack')) return 'query';
          if (id.includes('react') || id.includes('scheduler')) return 'react';
          return 'vendor';
        },
      },
    },
  },
});
