import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import { VitePWA } from 'vite-plugin-pwa'

export default defineConfig({
  plugins: [
    react(),
    VitePWA({
      registerType: 'autoUpdate',
      includeAssets: ['icon-180.png', 'favicon.png'],
      manifest: {
        name: 'Elite Ballistics',
        short_name: 'Elite Ballistics',
        description: 'Ballistics calculator with live weather, compass, and BDC holdovers.',
        theme_color: '#1c1f1a',
        background_color: '#f2f2f7',
        display: 'standalone',
        orientation: 'portrait',
        icons: [
          { src: 'icon-192.png', sizes: '192x192', type: 'image/png' },
          { src: 'icon-512.png', sizes: '512x512', type: 'image/png' },
          { src: 'icon-512.png', sizes: '512x512', type: 'image/png', purpose: 'maskable' },
        ],
      },
      workbox: {
        globPatterns: ['**/*.{js,css,html,png,svg}'],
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
