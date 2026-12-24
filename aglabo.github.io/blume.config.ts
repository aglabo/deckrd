// src: blume.config.ts
// @(#) : blume basic settings
//
// Copyright (c) 2026- atsushifx <http://github.com/atsushifx>
//
// This software is released under the MIT License.
// https://opensource.org/licenses/MIT

import { defineConfig } from 'blume';

export default defineConfig({
  title: 'deckrd',
  description: 'Goals to Requirements, Specifications, Implementation, and Tasks.',
  deployment: {
    site: 'https://aglabo.github.io/deckrd',
    base: '/deckrd',
  },
  seo: {
    og: {
      // Takumi's built-in font covers only Latin; Japanese titles need their own.
      // Geist comes first so that Latin text is not drawn with Noto Sans JP.
      fonts: [
        { name: 'Geist', weight: [400, 600] },
        { name: 'Noto Sans JP', weight: [400, 600] },
      ],
    },
  },
  i18n: {
    defaultLocale: 'en',
    locales: [
      { code: 'en', label: 'English' },
      { code: 'ja', label: '日本語' },
    ],
  },
  integrations: [
    {
      name: 'deckrd-chunk-size-limit',
      hooks: {
        'astro:config:setup': ({ updateConfig }) => {
          // Mermaid's lazy-loaded parser chunk is about 661 kB and cannot be split here.
          updateConfig({ vite: { build: { chunkSizeWarningLimit: 700 } } });
        },
      },
    },
  ],
});
