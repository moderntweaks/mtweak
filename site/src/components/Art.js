// SPDX-License-Identifier: MIT
// The effects, drawn: the same arithmetic as tweaks/Tumble/Tumble.m, as SVG. Each icon moves
// between rest and its place under the effect (CSS in custom.css).
import React from 'react';

const COLORS = ['#34c759', '#ff9f0a', '#0a84ff', '#ff375f', '#5e5ce6', '#30b0c7', '#ffd60a', '#ff6482',
  '#64d2ff', '#bf5af2', '#ac8e68', '#32ade6', '#ff453a', '#30d158', '#a2845e', '#8e8e93'];

function noise(x, y, salt) {
  const v = Math.sin(x * 12.9898 + y * 78.233 + salt * 37.719) * 43758.5453;
  return (v - Math.floor(v)) * 2 - 1;
}

function transform(effect, x, y, away, reach, a) {
  const toward = away > 0 ? -1 : 1;
  const wobble = 0.6 + 0.4 * Math.sin(y * 0.07 + x * 0.03);
  if (effect === 'pour') return [-away * a * (0.92 - 0.25 * reach), 18 * a * reach * wobble, toward * 0.42 * a * wobble, 1 - 0.22 * a];
  if (effect === 'lean') return [toward * 12 * a, 4 * a, toward * 0.6 * a * (0.75 + 0.25 * wobble), 1];
  if (effect === 'scatter') return [noise(x, y, 1) * 46 * a + toward * 14 * a, noise(x, y, 2) * 46 * a, noise(x, y, 3) * 0.9 * a, 1];
  if (effect === 'wave') {
    const phase = x * 0.021 + y * 0.009 + a * 2 * Math.PI * toward;
    return [0, Math.sin(phase) * 22 * a, Math.cos(phase) * 0.18 * a, 1];
  }
  const turn = Math.max(0, Math.min(1, a * 1.5 - 0.5 * reach));
  return [0, 0, toward * Math.PI * turn, 1 - 0.18 * Math.sin(Math.PI * turn)];
}

export default function Art({ effect, a = 0.85, cols = 4, rows = 4, crease = false }) {
  const size = 54, gap = 26, pad = 28;
  const width = pad * 2 + cols * size + (cols - 1) * gap;
  const height = pad * 2 + rows * size + (rows - 1) * gap;
  const sink = crease ? width / 2 : width - 44;
  const span = crease ? width / 2 : width;
  const icons = [];
  for (let row = 0; row < rows; row++) {
    for (let col = 0; col < cols; col++) {
      const x = pad + col * (size + gap) + size / 2;
      const y = pad + row * (size + gap) + size / 2;
      const away = x - sink;
      const [tx, ty, turn, scale] = transform(effect, x, y, away, Math.min(Math.abs(away) / span, 1), a);
      const to = `translate(${tx.toFixed(1)}px,${ty.toFixed(1)}px) rotate(${((turn * 180) / Math.PI).toFixed(1)}deg) scale(${scale.toFixed(2)})`;
      icons.push(
        <rect key={`${row}-${col}`} className="icon" x={x - size / 2} y={y - size / 2} width={size} height={size} rx="13"
          fill={COLORS[(row * cols + col) % COLORS.length]} style={{ '--to': to }} />,
      );
    }
  }
  return (
    <svg className="mt-art" viewBox={`0 0 ${width} ${height}`} role="img" aria-label={`${effect}: icons moved by the effect`}>
      <rect className="screen" width={width} height={height} rx="30" />
      {crease && <line x1={width / 2} y1="8" x2={width / 2} y2={height - 8} stroke="currentColor" strokeOpacity="0.25" strokeDasharray="4 6" />}
      {icons}
    </svg>
  );
}
