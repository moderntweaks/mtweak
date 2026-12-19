// SPDX-License-Identifier: MIT
import React from 'react';
import Layout from '@theme/Layout';
import Link from '@docusaurus/Link';
import useBaseUrl from '@docusaurus/useBaseUrl';
import Art from '../../components/Art';
import Risk from '../../components/Risk';
import packages from '../../data/packages.json';

const GITHUB = 'https://github.com/moderntweaks/mtweak';
const EFFECTS = [
  ['pour', 'Pour', 'Icons slide down the slope and pile up at the low edge, tilting and shrinking a little as they go.'],
  ['lean', 'Lean', 'Every icon stays in its place and hangs toward the low side.'],
  ['scatter', 'Scatter', 'Knocked loose: each icon drifts and turns its own way.'],
  ['wave', 'Wave', 'A ripple that travels across the screen as the tilt changes.'],
  ['spin', 'Spin', 'Each icon turns over, the near ones first.'],
];

export default function Tumble() {
  const tumble = packages.find((p) => p.id === 'tumble');
  return (
    <Layout title="Tumble" description={tumble.what}>
      <main className="mt-page">
        <h1>Tumble</h1>
        <p className="mt-lead">
          The Home Screen's icons follow how the device is held. Tilt an iPhone or an iPad and they pour to the low side, lean,
          scatter, ripple or spin. On an iPhone Duo the hinge moves them too, toward the crease as it closes. Shake the device and they jump apart, then spring back.
        </p>
        <div className="mt-actions">
          <Link className="button button--primary button--lg" to="/repo/">Get it from the source</Link>
          <a className="button button--secondary button--lg" href={`${GITHUB}/tree/main/tweaks/Tumble`}>Read the source</a>
          <a className="button button--secondary button--lg" href="https://github.com/everettjf/carryseed">★ Star Carryseed</a>
        </div>
        <p className="mt-meta">Version {tumble.version} · MIT · iOS 15 and later · rootless and RootHide</p>

        <h2>See it</h2>
        <div className="mt-video">
          <iframe src="https://www.youtube-nocookie.com/embed/OD_8J5LhfQ4" title="Use Carryseed to develop tweaks for iPhone Duo" loading="lazy" allow="accelerometer; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowFullScreen></iframe>
        </div>
        <p className="mt-meta">The video: Tumble on an iPhone Duo in Carryseed, and how it was made. <a href="https://youtu.be/OD_8J5LhfQ4">Watch on YouTube</a></p>
        <div className="mt-demo">
          <figure className="mt-shot">
            <img src={useBaseUrl('/tweaks/tumble/fold.gif')} width="480" height="338" loading="lazy" alt="An iPhone Duo's inner screen: as the hinge closes the icons move toward the crease, with Pour and then Scatter; flat again, a tilt pours them to one side" />
            <figcaption>The inner screen of an iPhone Duo: the hinge closing with Pour, then Scatter, then a tilt</figcaption>
          </figure>
          <figure className="mt-shot phone">
            <img src={useBaseUrl('/tweaks/tumble/tilt.gif')} width="300" height="436" loading="lazy" alt="An iPhone Duo's outer screen tilted right and left: Pour, Scatter, Spin and Wave in turn" />
            <figcaption>The outer screen, tilted: Pour, Scatter, Spin, Wave</figcaption>
          </figure>
        </div>
        <p className="mt-meta">
          Recorded on an iPhone Duo running iOS 27.2.1 in <a href="https://carryseed.com/">Carryseed</a> (<a href="https://github.com/everettjf/carryseed">★ star it on GitHub</a>), moved with its{' '}
          <code>hinge</code> and <code>tilt</code> commands.
        </p>

        <h2>Five effects</h2>
        <div className="mt-grid five">
          {EFFECTS.map(([key, name, text]) => (
            <figure className="mt-card mt-effect" key={key}>
              <Art effect={key} />
              <figcaption><strong>{name}</strong>{text}</figcaption>
            </figure>
          ))}
        </div>

        <h2>On a foldable</h2>
        <p>
          On an iPhone Duo's inner screen the hinge leads while the device is part closed: icons from both halves move toward the
          crease, further the more it closes. Flat again, they spring back, and tilt takes over. The outer screen follows tilt
          like any phone.
        </p>

        <h2>Settings</h2>
        <p>
          Tap an empty part of the Home Screen three times. A panel opens: on or off, the effect, its strength, whether the Dock's
          apps move too, and on a Duo whether the hinge leads. Where PreferenceLoader adds pages to the Settings app, Tumble has
          one there as well.
        </p>

        <h2>What it was tested on</h2>
        <ul>
          <li>iOS and iPadOS 27.2.1 in <a href="https://carryseed.com/">Carryseed</a>: iPhone Duo (both screens, hinge and tilt), iPhone 14 and iPad mini (upright and turned; Carryseed 0.9.3 or later for an iPad).</li>
          <li>Installed from this source with Sileo on a Carryseed iPhone Duo: add the source, Get, Restart SpringBoard.</li>
          <li>RootHide: on a RootHide iPhone 14 in Carryseed with RootHide's ElleKit and the Home Screen picked, installed from this source with RootHide's Sileo: loaded, and the tilt effect works.</li>
          <li>Built for iOS 15 and later and for jailbroken devices with ElleKit or Substitute. We have not yet run it on a jailbroken device ourselves; if you do, <a href={`${GITHUB}/issues`}>tell us what you see</a>.</li>
        </ul>

        <h2>How it works</h2>
        <p>
          Tumble hooks nothing. It finds the Home Screen's icon views and sets their transforms, so SpringBoard's own layout is
          untouched and turning Tumble off puts everything back. The techniques are written up in the docs:{' '}
          <Link to="/docs/techniques/no-hooks/">moving views</Link>, <Link to="/docs/techniques/constructor/">loading safely</Link>,{' '}
          <Link to="/docs/techniques/hinge/">the hinge</Link> and <Link to="/docs/techniques/settings/">settings</Link>.
        </p>

        <Risk />
      </main>
    </Layout>
  );
}
