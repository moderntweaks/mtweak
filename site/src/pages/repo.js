// SPDX-License-Identifier: MIT
import React from 'react';
import Layout from '@theme/Layout';
import Link from '@docusaurus/Link';
import Risk from '../components/Risk';
import packages from '../data/packages.json';

const SOURCE = 'https://mtweak.dev/repo/';
const GITHUB = 'https://github.com/moderntweaks/mtweak';

export default function Repo() {
  return (
    <Layout title="Source" description="The Modern Tweaks package source for Sileo and Zebra, and how its packages are built.">
      <main className="mt-page">
        <h1>The package source</h1>
        <p className="mt-lead">Add this address in Sileo, Zebra or any package manager that reads APT sources:</p>
        <p className="mt-address"><code>{SOURCE}</code></p>
        <div className="mt-actions">
          <a className="button button--primary button--lg" href={`sileo://source/${SOURCE}`}>Add to Sileo</a>
          <a className="button button--secondary button--lg" href={`zbra://sources/add/${SOURCE}`}>Add to Zebra</a>
        </div>
        <p>
          Opened on the device itself, the buttons add the source for you. By hand in Sileo: Sources, then +, and paste the
          address. Tried with Sileo in Carryseed; not yet with Zebra.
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
          Each package comes in two kinds: rootless (under <code>/var/jb</code>, architecture <code>iphoneos-arm64</code>) and
          RootHide (<code>iphoneos-arm64e</code>); your package manager takes the one for your system. The rootless ones are
          what we develop and test with. The RootHide ones hold the same library: we have seen them install on a RootHide
          system in Carryseed, but not yet seen a tweak from them loaded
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
