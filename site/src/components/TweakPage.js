// SPDX-License-Identifier: MIT
// The page of a package from site/src/data/catalog.json: ours, or a fork of someone else's
// tweak (a port), which names and links the original first.
import React from 'react';
import Layout from '@theme/Layout';
import Link from '@docusaurus/Link';
import Risk from './Risk';
import catalog from '../data/catalog.json';
import packages from '../data/packages.json';

function Original({ entry }) {
  const o = entry.original;
  return (
    <div className="mt-original">
      <strong>Original project: <a href={o.url}>{o.name}</a></strong>
      {o.via && <> via <a href={o.via.url}>{o.via.name}</a></>}, by {entry.by}. All credit for the tweak goes to its authors;
      this is their work, changed only to run on today's iOS. Problems with this build go to{' '}
      <a href={`${entry.source}/issues`}>our fork</a>, not to them.
    </div>
  );
}

export default function TweakPage({ slug }) {
  const entry = catalog.find((e) => e.slug === slug);
  const pkg = packages.find((p) => p.id === slug);
  return (
    <Layout title={entry.name} description={entry.what}>
      <main className="mt-page">
        <h1>{entry.name}</h1>
        {entry.port && <Original entry={entry} />}
        <div className="mt-demo mt-tweak">
          <div>
            <p className="mt-lead">{entry.lead}</p>
            <div className="mt-actions">
              <Link className="button button--primary button--lg" to="/repo/">Get it from the source</Link>
              <a className="button button--secondary button--lg" href={entry.source}>{entry.port ? 'Our fork' : 'Read the source'}</a>
            </div>
            <p className="mt-meta">
              Version {pkg ? pkg.version : ''} · {entry.license} · iOS 15 and later · {entry.schemes} · package <code>{entry.package}</code>
            </p>
          </div>
          <figure className={entry.shot.wide ? 'mt-shot' : 'mt-shot phone'}>
            <img src={entry.shot.src} alt={entry.shot.alt} loading="lazy" />
            <figcaption>{entry.shot.caption}</figcaption>
          </figure>
        </div>

        <h2>How to use it</h2>
        <ul>{entry.use.map((u) => <li key={u}>{u}</li>)}</ul>
        {entry.note && <p>{entry.note}</p>}

        {entry.gallery && (
          <>
            <h2>Pictures</h2>
            <div className="mt-gallery">
              {entry.gallery.map((g) => (
                <figure key={g.src}>
                  <a href={g.src}><img src={g.src} alt={g.caption} loading="lazy" /></a>
                  <figcaption>{g.caption}</figcaption>
                </figure>
              ))}
            </div>
            <p className="mt-meta">Taken in Carryseed, on the devices named. Tap a picture for the full size.</p>
          </>
        )}

        {entry.also && (
          <>
            <h2>{entry.also.name}</h2>
            <p>
              {entry.also.text} Package <code>{entry.also.package}</code>, on this source; its{' '}
              <a href={entry.also.source}>source</a>.
            </p>
          </>
        )}

        {entry.changes && (
          <>
            <h2>What this build changes</h2>
            <ul>{entry.changes.map((c) => <li key={c}>{c}</li>)}</ul>
            <p>Every change is a commit in <a href={entry.source}>our fork</a>, under the original's license.</p>
          </>
        )}

        <h2>What it was tested on</h2>
        <ul>{entry.tested.map((t) => <li key={t}>{t}</li>)}</ul>

        <Risk />
      </main>
    </Layout>
  );
}
