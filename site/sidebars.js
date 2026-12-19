// SPDX-License-Identifier: MIT
export default {
  docs: [
    'index',
    'getting-started',
    'tools-tutorial',
    'agent',
    'cli',
    { type: 'category', label: 'Set up', collapsed: false, items: ['setup/toolchain', 'setup/theos', 'setup/carryseed', 'setup/device', 'setup/tools'] },
    { type: 'category', label: 'Background', collapsed: false, items: ['background/how-tweaks-work', 'background/hooks', 'background/packages', 'background/rootless-roothide', 'background/words'] },
    {
      type: 'category', label: 'Techniques', collapsed: false,
      items: ['techniques/one-file', 'techniques/constructor', 'techniques/no-hooks', 'techniques/hinge', 'techniques/rootless-deb', 'techniques/settings', 'techniques/loop'],
    },
  ],
};
