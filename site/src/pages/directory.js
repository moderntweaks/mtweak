// SPDX-License-Identifier: MIT
import React from 'react';
import Layout from '@theme/Layout';
import Link from '@docusaurus/Link';
import Risk from '../components/Risk';
import entries from '../data/directory.json';

const GITHUB = 'https://github.com/moderntweaks/mtweak';

export default function Directory() {
  return (
    <Layout title="Directory" description="Open-source tweaks, where to get them, and what we saw when we tried them.">
      <main className="mt-page">
        <h1>Directory</h1>
        <p className="mt-lead">
          Open-source tweaks, from here and from others. Each entry says who made it, under which license, where to get it, and
          what we saw when we tried it.
        </p>
        <div className="mt-grid two">
          {entries.map((e) => (
            <article className="mt-card" key={e.name}>
              <h3>{e.page ? <Link to={e.page}>{e.name}</Link> : e.name}</h3>
              <p className="mt-meta">{e.by} · {e.license}</p>
              <p>{e.what}</p>
              <p><em>{e.checked}</em></p>
              <p className="mt-links"><a href={e.get}>{e.getLabel}</a><a href={e.source}>Source code</a></p>
            </article>
          ))}
        </div>

        <h2>What gets listed</h2>
        <ul>
          <li>Tweaks whose source is public under an open-source license. We link to the author's own source and packages; we host only what we build from source ourselves.</li>
          <li>No tweaks that remove protections, payments or licensing, and none that exist to hide a modified system from apps.</li>
          <li>"What we saw" is one check on one system, with the version and device named. It is not a promise about yours.</li>
        </ul>
        <p>To suggest a tweak or correct an entry, <a href={`${GITHUB}/issues`}>open an issue</a>.</p>

        <Risk />
      </main>
    </Layout>
  );
}
