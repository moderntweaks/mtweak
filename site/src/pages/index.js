// SPDX-License-Identifier: MIT
import React from 'react';
import Layout from '@theme/Layout';
import Link from '@docusaurus/Link';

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
              tweaks worth knowing. Develop on the newest iOS without waiting for a jailbreak, by hand or by telling a coding agent
              what you want changed; ship to the devices that have a jailbreak.
            </p>
            <div className="mt-actions">
              <Link className="button button--primary button--lg" to="/docs/agent/">Make one with an agent</Link>
              <Link className="button button--secondary button--lg" to="/docs/learn/">Start the course</Link>
              <Link className="button button--secondary button--lg" to="/repo/">Add the source</Link>
            </div>
            <p className="mt-note">
              Built and previewed in <a href={CARRYSEED}>Carryseed</a>, iOS on an Apple Silicon Mac. If this is useful to
              you, <a href="https://github.com/everettjf/carryseed">★ star Carryseed on GitHub</a>.
            </p>
          </div>
          <div className="mt-shot">
            <div className="mt-video">
              <iframe src="https://www.youtube-nocookie.com/embed/OD_8J5LhfQ4" title="Use Carryseed to develop tweaks for iPhone Duo" loading="lazy" allow="accelerometer; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowFullScreen></iframe>
            </div>
            <Link to="/tweaks/tumble/">Tumble</Link> on an iPhone Duo in Carryseed, and how it was made
          </div>
        </section>

        <h2>Making a tweak got much simpler</h2>
        <section className="mt-grid">
          <div className="mt-card"><h3>1. Open the page</h3><p>In <a href={CARRYSEED}>Carryseed</a>, an iPhone on your Mac, open the app and go to the page you want to be different.</p></div>
          <div className="mt-card"><h3>2. Describe the change</h3><p>"Make today's circle blue and hide the search button." Your coding agent, with the mtweak skill, looks into the running app, writes the hook and installs it.</p></div>
          <div className="mt-card"><h3>3. Look, and say more</h3><p>The change is on the screen a minute or two later, and a package for jailbroken devices is in the folder. Not right? Say what is off.</p></div>
        </section>
        <pre className="mt-code"><code>npx mtweak skill install{'\n'}npx mtweak setup</code></pre>
        <p className="mt-note">
          No Objective-C needed to start: <Link to="/docs/agent/">how it works, and how far it goes</Link>. We gave an agent ten
          small tasks; six came out whole, three in part, one not at all. This is for fun and for learning: what comes
          out is an experiment, with no warranty. Try it in Carryseed, and read the one file before it goes onto a phone.
        </p>

        <h2>Play on your Home Screen</h2>
        <section className="mt-grid two">
          <Link className="mt-card" to="/tweaks/morph/"><h3>Morph</h3><p>A planet, a Möbius ribbon, an elastic surface and folded panels. Four shapes for your real app icons.</p></Link>
          <Link className="mt-card" to="/tweaks/trampoline/"><h3>Trampoline</h3><p>Pull a real app icon like a spring. Bounce a little traveller across the desktop and deliver a seed.</p></Link>
          <Link className="mt-card" to="/tweaks/gravity-well/"><h3>Gravity Well</h3><p>Hold to gather your actual app icons into orbit. Move the well and let go.</p></Link>
          <Link className="mt-card" to="/tweaks/wayfarer/"><h3>Wayfarer</h3><p>Move your app icons into a path and help a little traveller cross.</p></Link>
        </section>

        <h2>What is here</h2>
        <section className="mt-grid">
          <Link className="mt-card" to="/docs/"><h3>Docs</h3><p>Set up the tools, the background you need, and short, tested notes on techniques for current iOS.</p></Link>
          <Link className="mt-card" to="/repo/"><h3>Source</h3><p>A package source for Irisin, Sileo and Zebra. Every package is built by CI from one public repository.</p></Link>
          <Link className="mt-card" to="/tweaks/"><h3>Tweaks</h3><p>Tumble, made here, and a directory of open-source tweaks from elsewhere, each with where to get it and what we saw when we tried it.</p></Link>
        </section>

        <h2>One workflow, three places to run</h2>
        <section className="mt-grid">
          <div className="mt-card"><h3>Develop and preview</h3><p><a href={CARRYSEED}>Carryseed</a> runs iOS's user space on an Apple Silicon Mac. Install a tweak with one command, tilt, shake and fold the device with others, or let a coding agent do all of it.</p></div>
          <div className="mt-card"><h3>Carry it with you</h3><p><a href={IDROID}>iDroid</a>, which Carryseed comes from, runs the same iOS on Android phones and takes the same rootless packages. We have not tried this source there yet.</p></div>
          <div className="mt-card"><h3>Ship it</h3><p>Jailbroken iPhones and iPads add the source in Irisin, Sileo or Zebra. Packages are rootless, with a RootHide kind beside them, built for iOS 15 and later.</p></div>
        </section>

        <h2>Community</h2>
        <section className="mt-grid two">
          <a className="mt-card" href="https://t.me/moderntweaks"><h3>Telegram</h3><p>News of the site and its tweaks, and a place to ask.</p></a>
          <a className="mt-card" href="https://discord.gg/wBMKzuYubX"><h3>Discord</h3><p>Talk about making tweaks, show what you built, report what broke.</p></a>
        </section>

        <h2>Start here</h2>
        <ul className="mt-list">
          <li><Link to="/docs/getting-started/">Getting started: play with SpringBoard</Link><span>A first hour: two small tweaks for the Home Screen, with and without Theos, and how to choose.</span></li>
          <li><Link to="/docs/agent/">Tweaks with a coding agent</Link><span>Open the page, tell your coding agent what to change, and what we saw it manage.</span></li>
          <li><Link to="/docs/cli/">The mtweak command</Link><span><code>npx mtweak new</code>, <code>install</code>, <code>package</code>, and <code>inspect</code> to look into a running app.</span></li>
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
