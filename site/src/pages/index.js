// SPDX-License-Identifier: MIT
import React from 'react';
import Layout from '@theme/Layout';
import Link from '@docusaurus/Link';
import useBaseUrl from '@docusaurus/useBaseUrl';

const CARRYSEED = 'https://carryseed.com/';
const IDROID = 'https://idroid.run/';

export default function Home() {
  return (
    <Layout description="Tweaks for the iOS of today: how to make them, a package source built in the open, and a directory.">
      <main className="mt-page">
        <section className="mt-hero">
          <div>
            <h1>Tweaks for the iOS of today.</h1>
            <p className="mt-lead">
              Modern Tweaks is a place to learn how tweaks are made now, a package source built in the open, and a directory of
              tweaks worth knowing. Develop on the newest iOS without waiting for a jailbreak; ship to the devices that have one.
            </p>
            <div className="mt-actions">
              <Link className="button button--primary button--lg" to="/docs/getting-started/">Start developing</Link>
              <Link className="button button--secondary button--lg" to="/repo/">Add the source</Link>
            </div>
          </div>
          <Link to="/tweaks/tumble/" className="mt-shot" aria-label="Tumble">
            <img src={useBaseUrl('/tweaks/tumble/fold.gif')} width="480" height="338" alt="An iPhone Duo's inner screen: as the hinge closes, the Home Screen's icons move toward the crease" />
            Tumble on an iPhone Duo in Carryseed: closing the hinge, then tilting
          </Link>
        </section>

        <h2>What is here</h2>
        <section className="mt-grid">
          <Link className="mt-card" to="/docs/"><h3>Docs</h3><p>Set up the tools, the background you need, and short, tested notes on techniques for current iOS.</p></Link>
          <Link className="mt-card" to="/repo/"><h3>Source</h3><p>A package source for Sileo and Zebra. Every package is built by CI from one public repository.</p></Link>
          <Link className="mt-card" to="/directory/"><h3>Directory</h3><p>Open-source tweaks from here and elsewhere, each with where to get it and what we saw when we tried it.</p></Link>
        </section>

        <h2>One workflow, three places to run</h2>
        <section className="mt-grid">
          <div className="mt-card"><h3>Develop and preview</h3><p><a href={CARRYSEED}>Carryseed</a> runs iOS's user space on an Apple Silicon Mac. Install a tweak with one command, tilt, shake and fold the device with others, and let a coding agent run the loop.</p></div>
          <div className="mt-card"><h3>Carry it with you</h3><p><a href={IDROID}>iDroid</a>, which Carryseed comes from, runs the same iOS on Android phones and takes the same rootless packages. We have not tried this source there yet.</p></div>
          <div className="mt-card"><h3>Ship it</h3><p>Jailbroken iPhones and iPads add the source in Sileo or Zebra. Packages are rootless, with a RootHide kind beside them, built for iOS 15 and later.</p></div>
        </section>

        <h2>Community</h2>
        <section className="mt-grid two">
          <a className="mt-card" href="https://t.me/moderntweaks"><h3>Telegram</h3><p>News of the site and its tweaks, and a place to ask.</p></a>
          <a className="mt-card" href="https://discord.gg/wBMKzuYubX"><h3>Discord</h3><p>Talk about making tweaks, show what you built, report what broke.</p></a>
        </section>

        <h2>Start here</h2>
        <ul className="mt-list">
          <li><Link to="/docs/getting-started/">Getting started: play with SpringBoard</Link><span>A first hour: two small tweaks for the Home Screen, with and without Theos, and how to choose.</span></li>
          <li><Link to="/docs/setup/toolchain/">Set up the tools</Link><span>Xcode alone is enough for a tweak that hooks little.</span></li>
          <li><Link to="/docs/setup/theos/">Set up Theos</Link><span>Logos hooks and <code>make package</code>, with an example built and installed step by step.</span></li>
          <li><Link to="/docs/setup/carryseed/">Set up Carryseed for tweaks</Link><span>A device on your Mac to install into, with the newest iOS and no jailbreak.</span></li>
          <li><Link to="/docs/background/how-tweaks-work/">How a tweak works</Link><span>What gets loaded where, by what, and why a filter file decides it.</span></li>
          <li><Link to="/docs/techniques/one-file/">A tweak is one file and a compiler</Link><span>The first of the technique notes.</span></li>
        </ul>
      </main>
    </Layout>
  );
}
