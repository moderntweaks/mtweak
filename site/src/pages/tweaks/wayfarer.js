// SPDX-License-Identifier: MIT
import React from 'react';
import Layout from '@theme/Layout';
import Link from '@docusaurus/Link';
import Risk from '../../components/Risk';
import packages from '../../data/packages.json';
import {releaseMediaUrl} from '../../components/releaseMedia';

export default function Wayfarer() {
  const pkg = packages.find(p => p.id === 'wayfarer');
  return <Layout title="Wayfarer — a little life on your desktop" description="Move your app icons. Deliver a seed. A tiny original Home Screen adventure, built and tested in Carryseed.">
    <main className="mt-page">
      <p style={{letterSpacing:'.15em',fontSize:12,fontWeight:700,color:'#54aa85'}}>DESKTOP LITTLE WORLDS · FIRST CROSSING</p>
      <h1>Wayfarer</h1>
      <p className="mt-lead">A little traveller. A path made of your apps. A seed brought home.</p>
      <p>桌面小旅人 · 移动真实桌面图标，拼出一条路，送一颗种子回家。</p>
      <div className="mt-actions">
        <Link className="button button--primary button--lg" to="/repo/">Get Wayfarer</Link>
        <a className="button button--secondary button--lg" href="https://github.com/moderntweaks/mtweak/tree/main/tweaks/Wayfarer">Read the source</a>
      </div>
      <p className="mt-meta">Version {pkg?.version} · MIT · Original vector artwork · No account or network needed to play</p>
      <div style={{margin:'2rem 0',borderRadius:24,overflow:'hidden',background:'#0b1820',padding:16}}>
        <video controls playsInline preload="metadata" poster="/tweaks/wayfarer/crossing.jpg" style={{width:'100%',maxHeight:'76vh',display:'block',borderRadius:14}} aria-label="Wayfarer gameplay recorded in Carryseed">
          <source src={releaseMediaUrl('/tweaks/wayfarer/wayfarer-demo.mp4')} type="video/mp4" />
          <a href={releaseMediaUrl('/tweaks/wayfarer/wayfarer-demo.mp4')}>Download the gameplay video</a>
        </video>
      </div>
      <p className="mt-meta">Actual gameplay on an iPhone Duo running iOS 27.2.1 in Carryseed 0.18.5. Silent recording. <a href={releaseMediaUrl('/tweaks/wayfarer/wayfarer-demo.mp4')}>Download the video</a>.</p>
      <h2>Your first delivery</h2>
      <div className="mt-grid">
        <section className="mt-card"><h3>01 · Make a way</h3><p>Tap Trail on your Home Screen. Drag the three highlighted app icons onto the dotted places. These are your actual Home Screen icons, moved into a little path.</p></section>
        <section className="mt-card"><h3>02 · Bring it home</h3><p>Tap Start journey. A little enamel robot carries its precious cargo across the tops of the icons to the destination flag.</p></section>
        <section className="mt-card"><h3>03 · Leave a little life</h3><p>A plant appears, and your delivery count is saved. Try another journey, or Close to return to your apps.</p></section>
      </div>
      <h2>A small beginning</h2>
      <p>This first version has one crossing. Drag three actual app icons into stepping stones for the traveller. Try again and Close restore their original transforms, without changing the saved Home Screen arrangement. Choose a page with at least five visible app icons. There is no fold-controlled gameplay yet.</p>
      <p>Wayfarer is an original experiment inspired by the idea of playing on your Home Screen. The character, artwork and game logic were made for this project.</p>
      <h2>Built in Carryseed</h2>
      <p>The tweak is a single Objective-C source file, built with the iOS SDK. It loads into SpringBoard through ElleKit, draws with UIKit and Core Graphics, and animates the crossing with CADisplayLink.</p>
      <p>Tested on an iPhone Duo in Carryseed 0.18.5 using RootHide and ElleKit. Rootless and RootHide packages are built from the same source. Physical jailbroken devices and other models have not been tested.</p>
      <p><a href="https://carryseed.com/">Carryseed</a> runs iOS user space on an Apple silicon Mac, so you can build, install and test a tweak without a physical jailbroken phone.</p>
      <Risk />
    </main>
  </Layout>;
}
