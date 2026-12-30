import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import { VitePWA } from 'vite-plugin-pwa'
import { execSync } from 'node:child_process'
import pkg from './package.json'

// Version shown in Settings: package version + commit; Vercel provides git info on its builds.
const git = (cmd: string) => { try { return execSync(cmd).toString().trim() } catch { return '' } }
const commit = (process.env.VERCEL_GIT_COMMIT_SHA || git('git rev-parse HEAD')).slice(0, 7)
const branch = process.env.VERCEL_GIT_COMMIT_REF || git('git rev-parse --abbrev-ref HEAD')

export default defineConfig({
  define: {
    __APP_VERSION__: JSON.stringify(pkg.version),
    __APP_COMMIT__: JSON.stringify(commit),
    __APP_BRANCH__: JSON.stringify(branch),
  },
  plugins: [
    react(),
    VitePWA({
      registerType: 'autoUpdate',
      includeAssets: ['icon-180.png', 'favicon.png'],
      manifest: {
        name: 'Elite Ballistics',
        short_name: 'Elite Ballistics',
        description: 'Ballistics calculator with live weather, compass, and BDC holdovers.',
        theme_color: '#1e1e1e',
        background_color: '#f2f2f7',
        display: 'standalone',
        orientation: 'portrait',
        icons: [
          { src: 'icon-192.png', sizes: '192x192', type: 'image/png' },
          { src: 'icon-512.png', sizes: '512x512', type: 'image/png' },
          { src: 'icon-maskable-512.png', sizes: '512x512', type: 'image/png', purpose: 'maskable' },
        ],
      },
      workbox: {
        globPatterns: ['**/*.{js,css,html,png,svg,woff2}'],
        runtimeCaching: [{
          urlPattern: /^https:\/\/api\.open-meteo\.com\//,
          handler: 'NetworkFirst',
          options: { cacheName: 'weather', expiration: { maxEntries: 20, maxAgeSeconds: 6 * 3600 } },
        }],
      },
    }),
  ],
  test: { environment: 'node' },
})
