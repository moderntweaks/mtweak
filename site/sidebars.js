// SPDX-License-Identifier: MIT
export default {
  docs: [
    'index',
    {
      type: 'category', label: 'Learn', collapsed: false,
      link: { type: 'doc', id: 'learn' },
      items: ['getting-started', 'tools-tutorial', 'agent'],
    },
    { type: 'link', label: 'Examples', href: '/examples/' },
    { type: 'category', label: 'Set up', collapsed: false, items: ['setup/toolchain', 'setup/theos', 'setup/carryseed', 'setup/device', 'setup/tools'] },
    { type: 'category', label: 'Background', collapsed: false, items: ['background/how-tweaks-work', 'background/hooks', 'background/packages', 'background/rootless-roothide', 'background/words'] },
    {
      type: 'category', label: 'Techniques', collapsed: false,
      items: ['techniques/one-file', 'techniques/constructor', 'techniques/no-hooks', 'techniques/hinge', 'techniques/rootless-deb', 'techniques/settings', 'techniques/loop'],
    },
    'cli',
  ],
};
