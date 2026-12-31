// SPDX-License-Identifier: MIT
import media from '../../media.json';

// Logical media names stay stable; the player loads the versioned Release asset directly.
export function releaseMediaUrl(path) {
  const entry = media.find(row => row.path === path.replace(/^\//, ''));
  if (!entry) throw new Error(`Unknown Release media: ${path}`);
  return entry.url;
}
