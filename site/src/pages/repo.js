// SPDX-License-Identifier: MIT
import React from 'react';
import Layout from '@theme/Layout';
import Link from '@docusaurus/Link';
import Risk from '../components/Risk';
import packages from '../data/packages.json';

const SOURCE = 'https://mtweak.dev/repo/';
// Irisin's link: irisin://repository/add?url=… (the address percent-encoded).
const IRISIN = `irisin://repository/add?url=${encodeURIComponent(SOURCE)}`;
const GITHUB = 'https://github.com/moderntweaks/mtweak';

export default function Repo() {
  return (
    <Layout title="Source" description="The Modern Tweaks package source for Irisin, Sileo and Zebra, and how its packages are built.">
      <main className="mt-page">
        <h1>The package source</h1>
        <p className="mt-lead">Add this address in Irisin, Sileo, Zebra or any package manager that reads APT sources:</p>
        <p className="mt-address"><code>{SOURCE}</code></p>
        <div className="mt-actions">
          <a className="button button--primary button--lg" href={IRISIN}>Add to Irisin</a>
          <a className="button button--secondary button--lg" href={`sileo://source/${SOURCE}`}>Add to Sileo</a>
          <a className="button button--secondary button--lg" href={`zbra://sources/add/${SOURCE}`}>Add to Zebra</a>
        </div>
        <p>
          Opened on the device itself, a button opens the package manager with the source ready to add. Irisin is the
          package manager of a new device in Carryseed; its button was tried there, with Irisin open and closed. By hand in
          Sileo: Sources, then +, and paste the address. The Sileo 2.5.1 of RootHide's source answers its button with
          "Invalid URL": add the address by hand there. Not yet tried with Zebra.
        </p>

        <Risk />

        <h2>Packages</h2>
        <ul className="mt-list">
          {packages.map((p) => (
            <li key={p.id}>
              <Link to={p.page}>{p.name}</Link> <span className="mt-meta" style={{ display: 'inline' }}>{p.version}</span>
              <span>{p.what}</span>
            </li>
          ))}
        </ul>

        <h2>How packages get here</h2>
        <p>
          Each package is built by GitHub Actions from the source under <a href={`${GITHUB}/tree/main/tweaks`}>tweaks/</a> in
          this site's repository, packed by <a href={`${GITHUB}/blob/main/tools/mkdeb.py`}>a script you can read</a>, and
          published with the site. Nothing is uploaded by hand, and nothing is here that you cannot build yourself.
        </p>
        <p>
          Some are others' open-source tweaks that we forked to make them work on today's iOS: Cylinder Reborn, Kayoko,
          BatteryBuddy and Atria. Each is built with Theos from our fork at the commit{' '}
          <a href={`${GITHUB}/blob/main/ports/ports.json`}>ports/ports.json</a> names, and its page names the original
          project and its authors. Those come in both kinds, rootless and RootHide (built with{' '}
          <a href="https://github.com/roothide/theos">RootHide's Theos</a>).
        </p>
        <p>
          Our own packages come in two kinds: rootless (under <code>/var/jb</code>, architecture <code>iphoneos-arm64</code>) and
          RootHide (<code>iphoneos-arm64e</code>); your package manager takes the one for your system. The rootless ones are
          what we develop with. The RootHide ones hold the same library, and we have seen Tumble's install and load on a
          RootHide system in Carryseed
          (<Link to="/docs/background/rootless-roothide/">the details</Link>).
          The source is not signed yet; your package manager checks each download against the hashes in the index, which it
          fetches over HTTPS.
        </p>

        <h2>With apt</h2>
        <pre><code>{`echo "deb [trusted=yes] ${SOURCE} ./" > /var/jb/etc/apt/sources.list.d/mtweak.list\napt update && apt install dev.mtweak.tumble`}</code></pre>
      </main>
    </Layout>
  );
}
