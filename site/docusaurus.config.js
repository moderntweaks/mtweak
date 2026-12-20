// SPDX-License-Identifier: MIT
import { themes as prismThemes } from 'prism-react-renderer';

const github = 'https://github.com/moderntweaks/mtweak';
const telegram = 'https://t.me/moderntweaks';
const discord = 'https://discord.gg/wBMKzuYubX';

export default {
  title: 'Modern Tweaks',
  tagline: 'Tweaks for the iOS of today: how to make them, a package source built in the open, and a directory.',
  favicon: 'mt-favicon.png',
  headTags: [
    { tagName: 'link', attributes: { rel: 'apple-touch-icon', href: '/apple-touch-icon.png' } },
    { tagName: 'link', attributes: { rel: 'icon', type: 'image/png', sizes: '512x512', href: '/img/mt-icon-512.png' } },
  ],
  url: 'https://mtweak.dev',
  baseUrl: '/',
  trailingSlash: true,
  onBrokenLinks: 'throw',
  onBrokenAnchors: 'warn',
  markdown: { format: 'detect', hooks: { onBrokenMarkdownLinks: 'throw' } },
  i18n: { defaultLocale: 'en', locales: ['en'] },
  // llms.txt, llms-full.txt and a .md beside every page, for language models (plugins/llms.mjs).
  plugins: [['./plugins/llms.mjs', { intro: 'llms-intro.md' }]],
  presets: [
    [
      'classic',
      {
        docs: { sidebarPath: './sidebars.js', editUrl: `${github}/edit/main/site/` },
        blog: {
          showReadingTime: true,
          blogSidebarTitle: 'All posts',
          blogSidebarCount: 'ALL',
          feedOptions: { type: ['rss', 'atom'], xslt: true },
          onInlineAuthors: 'ignore',
          onUntruncatedBlogPosts: 'ignore',
        },
        theme: { customCss: './src/css/custom.css' },
      },
    ],
  ],
  themeConfig: {
    colorMode: { defaultMode: 'light', respectPrefersColorScheme: false },
    image: 'img/social.jpg',
    metadata: [{ name: 'description', content: 'How tweaks are made for current iOS, a package source built in the open, and a directory of open-source tweaks.' }],
    navbar: {
      title: 'Modern Tweaks',
      logo: { alt: '', src: 'img/mt-logo.png', width: 32, height: 32 },
      items: [
        { type: 'docSidebar', sidebarId: 'docs', position: 'left', label: 'Docs' },
        { to: '/examples/', label: 'Examples', position: 'left' },
        { to: '/repo/', label: 'Source', position: 'left' },
        { to: '/tweaks/', label: 'Tweaks', position: 'left' },
        { to: '/blog/', label: 'Blog', position: 'left' },
        {
          label: 'Community', position: 'right',
          items: [{ href: telegram, label: 'Telegram' }, { href: discord, label: 'Discord' }, { href: `${github}/issues`, label: 'Issues on GitHub' }],
        },
        { href: 'https://carryseed.com/', label: 'Carryseed', position: 'right' },
        { href: github, label: 'GitHub', position: 'right' },
      ],
    },
    footer: {
      style: 'light',
      links: [
        {
          title: 'Learn',
          items: [
            { label: 'The course', to: '/docs/learn/' },
            { label: 'Examples', to: '/examples/' },
            { label: 'Getting started', to: '/docs/getting-started/' },
            { label: 'Set up', to: '/docs/setup/toolchain/' },
            { label: 'Background', to: '/docs/background/how-tweaks-work/' },
            { label: 'Techniques', to: '/docs/techniques/one-file/' },
          ],
        },
        {
          title: 'Tweaks',
          items: [
            { label: 'The package source', to: '/repo/' },
            { label: 'Tumble', to: '/tweaks/tumble/' },
            { label: 'Tweaks', to: '/tweaks/' },
          ],
        },
        {
          title: 'Community',
          items: [
            { label: 'Telegram', href: telegram },
            { label: 'Discord', href: discord },
            { label: 'Issues on GitHub', href: `${github}/issues` },
          ],
        },
        {
          title: 'More',
          items: [
            { label: 'Carryseed: develop and preview on a Mac', href: 'https://carryseed.com/' },
            { label: 'iDroid: iOS on Android', href: 'https://idroid.run/' },
            { label: 'Blog', to: '/blog/' },
            { label: 'GitHub', href: github },
            { label: 'llms.txt (for AI agents)', href: 'https://mtweak.dev/llms.txt' },
          ],
        },
      ],
      copyright:
        'Modern Tweaks is an independent project under the MIT license, not affiliated with or endorsed by Apple or the iDroid project. iOS, iPhone and iPad are trademarks of Apple Inc.',
    },
    prism: { theme: prismThemes.github, darkTheme: prismThemes.dracula, additionalLanguages: ['bash', 'objectivec', 'makefile'] },
  },
};
