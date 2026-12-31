// SPDX-License-Identifier: MIT
import React from 'react';
import Layout from '@theme/Layout';
import Link from '@docusaurus/Link';
import Risk from '../../components/Risk';
import packages from '../../data/packages.json';
import {releaseMediaUrl} from '../../components/releaseMedia';

export default function GravityWell() {
  const pkg = packages.find(p => p.id === 'gravity-well');
  return <Layout title="Gravity Well — your Home Screen in orbit" description="Hold to attract your real app icons, move the gravity well, and release them into a burst.">
    <main className="mt-page">
      <p style={{letterSpacing:'.14em',fontWeight:700,fontSize:12,color:'#279dac'}}>DESKTOP PLAYTHINGS · GRAVITY WELL</p>
      <h1>Gravity Well</h1>
      <p className="mt-lead">Hold. Pull the whole desktop into orbit. Let go.</p>
      <p>桌面引力井 · 按住吸引，拖动引力中心，松手让真实图标散开。</p>
      <div className="mt-actions">
        <Link className="button button--primary button--lg" to="/repo/">Get Gravity Well</Link>
        <a className="button button--secondary button--lg" href="https://github.com/moderntweaks/mtweak/tree/main/tweaks/GravityWell">Read the source</a>
      </div>
      <p className="mt-meta">Version {pkg?.version} · MIT · iOS 15 and later · rootless and RootHide packages</p>
      <div style={{margin:'2rem 0',borderRadius:24,overflow:'hidden',background:'#071521',padding:16}}>
        <video controls playsInline preload="metadata" poster="/tweaks/gravity-well/gravity-well-poster.jpg" style={{width:'100%',maxHeight:'80vh',display:'block',borderRadius:14}} aria-label="Gravity Well running on real Home Screen icons in Carryseed">
          <source src={releaseMediaUrl('/tweaks/gravity-well/gravity-well.mp4')} type="video/mp4" />
          <a href={releaseMediaUrl('/tweaks/gravity-well/gravity-well.mp4')}>Download the demo video</a>
        </video>
      </div>
      <p className="mt-meta">Actual Carryseed gameplay. A 25-second silent excerpt, with idle waits removed. <a href={releaseMediaUrl('/tweaks/gravity-well/gravity-well.mp4')}>Download the video</a>.</p>
      <div className="mt-grid">
        <section className="mt-card"><h2>Pull</h2><p>Tap Gravity on the Home Screen. Hold anywhere. Nearby icons move first, then the whole desktop gathers around your touch. The Dock joins in.</p></section>
        <section className="mt-card"><h2>Move</h2><p>Drag your finger and take the orbit with you. The real icon views move, rotate and collide. Your original wallpaper remains visible.</p></section>
        <section className="mt-card"><h2>Let go</h2><p>Release to send the icons flying. They bounce at the screen edges and spring home. Close restores their original positions immediately.</p></section>
      </div>
      <h2>Your actual icons</h2>
      <p>Gravity Well moves SpringBoard’s visible app icon views, including the Dock, through temporary transforms. A transparent input window draws the small controls, light trails and the well. Saved Home Screen ordering stays intact, and the animation clock pauses while idle.</p>
      <h2>Before you play</h2>
      <p>Install with a tweak loader such as ElleKit and restart SpringBoard. On RootHide, select SpringBoard in the apps allowed to load tweaks. For this first release, use one icon-transforming tweak at a time.</p>
      <h2>Tested in Carryseed</h2>
      <p>Tested on an iPhone Duo, iOS 27.2.1, in Carryseed 0.18.5 with RootHide and ElleKit. Twenty real icons participated. Stationary and moving holds, release, automatic restoration and normal app opening were checked.</p>
      <p>Both rootless and RootHide packages are built. Physical jailbroken devices, other models and combinations with other icon-transforming tweaks have not been tested.</p>
      <p><a href="https://carryseed.com/">Carryseed</a> runs iOS user space on an Apple silicon Mac. The <a href="https://github.com/moderntweaks/mtweak/tree/main/tweaks/GravityWell">source and build script</a> are available to try and change.</p>
      <Risk />
    </main>
  </Layout>;
}
