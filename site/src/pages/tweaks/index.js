// SPDX-License-Identifier: MIT
import React from 'react';
import Layout from '@theme/Layout';
import Link from '@docusaurus/Link';
import useBaseUrl from '@docusaurus/useBaseUrl';
import Risk from '../../components/Risk';
import entries from '../../data/directory.json';

const GITHUB = 'https://github.com/moderntweaks/mtweak';

export default function Tweaks() {
  return (
    <Layout title="Tweaks" description="Featured tweaks from this source, and a directory of open-source tweaks: where to get them, and what we saw when we tried them.">
      <main className="mt-page">
        <h1>Tweaks</h1>

        <h2>Featured</h2>
        <section className="mt-demo mt-featured">
          <div className="mt-shot">
            <div className="mt-video">
              <iframe src="https://www.youtube-nocookie.com/embed/OD_8J5LhfQ4" title="Use Carryseed to develop tweaks for iPhone Duo" loading="lazy" allow="accelerometer; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" allowFullScreen></iframe>
            </div>
          </div>
          <div>
            <h3><Link to="/tweaks/tumble/">Tumble</Link></h3>
            <p>
              The Home Screen's icons follow how the device is held. Tilt and they pour to the low side, lean, scatter, ripple or
              spin; on an iPhone Duo the hinge moves them toward the crease.
            </p>
            <p className="mt-meta">Modern Tweaks · MIT · iOS 15 and later · rootless and RootHide</p>
            <div className="mt-actions">
              <Link className="button button--primary" to="/tweaks/tumble/">See Tumble</Link>
              <Link className="button button--secondary" to="/repo/">Get it from the source</Link>
            </div>
          </div>
        </section>

        <h2 id="directory">Directory</h2>
        <p>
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
