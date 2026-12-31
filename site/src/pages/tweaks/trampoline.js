// SPDX-License-Identifier: MIT
import React from 'react';
import Layout from '@theme/Layout';
import Link from '@docusaurus/Link';
import Risk from '../../components/Risk';
import packages from '../../data/packages.json';
import {releaseMediaUrl} from '../../components/releaseMedia';

export default function Trampoline() {
  const pkg = packages.find(p => p.id === 'trampoline');
  return <Layout title="Trampoline — bounce across your app icons" description="Pull real Home Screen icons like springs. Let go, land on the next icon, and deliver a seed.">
    <main className="mt-page">
      <p style={{letterSpacing:'.14em',fontWeight:700,fontSize:12,color:'#279dac'}}>DESKTOP PLAYTHINGS · TRAMPOLINE</p>
      <h1>Trampoline</h1>
      <p className="mt-lead">Your app icons have a little spring in them.</p>
      <p>桌面蹦床 · 拉动真实 App 图标蓄力，松手弹跳，把种子送到终点。</p>
      <div className="mt-actions">
        <Link className="button button--primary button--lg" to="/repo/">Get Trampoline</Link>
        <a className="button button--secondary button--lg" href="https://github.com/moderntweaks/mtweak/tree/main/tweaks/Trampoline">Read the source</a>
      </div>
      <p className="mt-meta">Version {pkg?.version} · MIT · iOS 15 and later · rootless and RootHide packages</p>
      <div style={{margin:'2rem 0',borderRadius:24,overflow:'hidden',background:'#071521',padding:16}}>
        <video controls playsInline preload="metadata" poster="/tweaks/trampoline/trampoline-poster.jpg" style={{width:'100%',maxHeight:'80vh',display:'block',borderRadius:14}} aria-label="Trampoline gameplay with actual Home Screen icons in Carryseed">
          <source src={releaseMediaUrl('/tweaks/trampoline/desktop-trampoline.mp4')} type="video/mp4" />
          <a href={releaseMediaUrl('/tweaks/trampoline/desktop-trampoline.mp4')}>Download the gameplay video</a>
        </video>
      </div>
      <p className="mt-meta">Actual Carryseed gameplay: a 20-second silent excerpt showing two successful jumps and a missed jump with parachute recovery. Idle waits removed. <a href={releaseMediaUrl('tweaks/trampoline/desktop-trampoline.mp4')}>Original video on GitHub Releases</a>.</p>
      <div className="mt-grid">
        <section className="mt-card"><h2>Pull</h2><p>Tap Bounce on the Home Screen. Pull the glowing icon down and left. The actual icon stretches with your finger, and a dotted trajectory shows where your jump will go.</p></section>
        <section className="mt-card"><h2>Bounce</h2><p>Release to launch. Your pull sets the direction and speed. Land on the next glowing icon: it squashes, springs back, and becomes your checkpoint.</p></section>
        <section className="mt-card"><h2>Keep going</h2><p>Two hops deliver the seed. Miss a landing and a parachute brings you back to your last checkpoint. Try again restarts the level; Close returns to your Home Screen.</p></section>
      </div>
      <h2>Your actual icons are the platforms</h2>
      <p>Trampoline temporarily transforms three visible SpringBoard icon views. The traveller follows gravity and the velocity from your drag, with the same physics behind the aim preview. Saved icon ordering stays intact. Closing restores the original transforms, and the animation clock pauses while idle.</p>
      <h2>Before you play</h2>
      <p>Install with a tweak loader such as ElleKit and restart SpringBoard. On RootHide, select SpringBoard in the apps allowed to load tweaks. Choose a Home Screen page with at least three app icons in one visible row. Use one icon-transforming tweak at a time.</p>
      <h2>Tested in Carryseed</h2>
      <p>Tested on an iPhone Duo, iOS 27.2.1, in Carryseed 0.18.5 with RootHide and ElleKit, using an isolated copy of the test disk. Twelve checks passed: two-hop delivery, restart, missed-jump recovery, input on an inactive icon, launcher and icon restoration, normal app opening and reentry.</p>
      <p>This first release has one level with three icons and two jumps. Both rootless and RootHide packages are built. Physical devices, other models and combinations with other icon-transforming tweaks have not been tested.</p>
      <p>Made and played in <a href="https://carryseed.com/">Carryseed</a>. Also try <Link to="/tweaks/gravity-well/">Gravity Well</Link> and <Link to="/tweaks/wayfarer/">Wayfarer</Link>.</p>
      <Risk />
    </main>
  </Layout>;
}
