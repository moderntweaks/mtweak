// SPDX-License-Identifier: MIT
import React from 'react';
import Layout from '@theme/Layout';
import Link from '@docusaurus/Link';
import Risk from '../../components/Risk';
import packages from '../../data/packages.json';
import {releaseMediaUrl} from '../../components/releaseMedia';

function Demo({file, label, poster}) {
  return <video controls playsInline preload="metadata" poster={poster} aria-label={label} style={{width:'100%',maxHeight:'78vh',objectFit:'contain',display:'block',borderRadius:16,background:'#08121e'}}>
    <source src={releaseMediaUrl(`tweaks/morph/${file}`)} type="video/mp4" />
    <a href={releaseMediaUrl(`tweaks/morph/${file}`)}>Download the video</a>
  </video>;
}

export default function Morph() {
  const pkg = packages.find(p => p.id === 'morph');
  return <Layout title="Morph — four shapes for your real app icons" description="A planet, a Möbius ribbon, an elastic surface and folded panels. Switch between four mathematical Home Screen playgrounds, made and tested in Carryseed.">
    <main className="mt-page">
      <p className="mt-meta" style={{letterSpacing:'.14em',fontWeight:700,color:'#279dac'}}>DESKTOP PLAYTHINGS · MORPH</p>
      <h1>Your Home Screen is the playground.</h1>
      <p className="mt-lead">Four mathematical shapes. Your icons, on your own desktop.</p>
      <p>在 Morph App 里设置，在原桌面上体验。壁纸、组件和 Dock 底板留在原处。</p>
      <div className="mt-actions">
        <Link className="button button--primary button--lg" to="/repo/">Get Morph</Link>
        <a className="button button--secondary button--lg" href="https://github.com/moderntweaks/mtweak/tree/main/tweaks/Morph">Read the source</a>
      </div>
      <p className="mt-meta">Version {pkg?.version} · MIT · iOS 15 and later · rootless and RootHide packages</p>
      <div style={{margin:'2rem 0'}}><Demo file="morph-demo.mp4" label="Morph running on iPhone 14 and iPhone Duo in Carryseed" poster="/tweaks/morph/morph-poster.jpg" /></div>
      <p className="mt-meta">Actual Carryseed recordings. Effects first; settings at the end. Silent, with idle waits removed. <a href={releaseMediaUrl('tweaks/morph/morph-demo.mp4')}>Download the original edit</a>.</p>
      <div className="mt-grid two">
        <section className="mt-card"><h2>01 · Planet</h2><p>Your icons gather into a globe. Drag to turn it, release for a little inertia, or pinch to change its size. A fine wireframe makes the curved surface visible.</p></section>
        <section className="mt-card"><h2>02 · Möbius</h2><p>A ribbon with a half twist, built from your app icons. Turn it to reveal the twist while the icons travel along the surface.</p></section>
        <section className="mt-card"><h2>03 · Wave</h2><p>The icon grid becomes an elastic surface. Hold to press into it, drag the depression across the grid and release to let it recover.</p></section>
        <section className="mt-card"><h2>04 · Fold</h2><p>Columns become folded panels. Drag sideways to open or fold the accordion; move vertically to tilt it and see the depth.</p></section>
      </div>
      <h2>One set of icons, four shapes</h2>
      <p>Open the Morph settings app to choose a shape and set its size and strength. Return to your Home Screen and tap the small ◈ button to start. Tap ↺ to restore your icons. Hold the button for Pause or Settings. Optional guides and slow rotation are configured in the app.</p>
      <p>The effect lives on your original desktop: wallpaper, widgets, status bar, search and Dock background stay visible. Morph uses the actual backing layers of the visible SpringBoard app icons, including the Dock, while their view objects stay with SpringBoard. The sculpture fits inside the existing app grid. There is no full-screen control panel over the Home Screen.</p>
      <h2>On both devices</h2>
      <div className="mt-grid two">
        <section><h3>iPhone 14</h3><Demo file="morph-iphone.mp4" label="Four Morph modes on an iPhone 14 in Carryseed" poster="/tweaks/morph/iphone-poster.jpg" /></section>
        <section><h3>iPhone Duo</h3><Demo file="morph-duo.mp4" label="Morph on iPhone Duo outer and inner displays in Carryseed" poster="/tweaks/morph/duo-poster.jpg" /></section>
      </div>
      <h2>Before you play</h2>
      <p>Install with a tweak loader such as ElleKit and restart SpringBoard. The package also installs the Morph settings app. On RootHide, choose SpringBoard in the apps allowed to load tweaks. Open a Home Screen page with at least six visible app icons. Use one icon-transforming tweak at a time.</p>
      <h2>What we tested</h2>
      <p>iPhone 14 and iPhone Duo running iOS 27.2.1 in Carryseed 0.18.5, with RootHide and ElleKit, using independent test disks. All four modes were exercised through actual UI input, including the separate settings app, unchanged wallpaper and widget pixels, dragging, the pause/resume menu, mode persistence, restoration, normal app use and Duo display changes. The geometric checks cover the Möbius reversed seam, surface frames, projection bounds, sphere orientation and fold continuity.</p>
      <p>Both package kinds are built from the same source. Rootless runtime loading, physical jailbroken devices, other iOS versions and combinations with other icon-transforming tweaks have not been tested for this release.</p>
      <p>Made and played in <a href="https://carryseed.com/">Carryseed</a>. Also try <Link to="/tweaks/gravity-well/">Gravity Well</Link> and <Link to="/tweaks/trampoline/">Trampoline</Link>.</p>
      <Risk />
    </main>
  </Layout>;
}
