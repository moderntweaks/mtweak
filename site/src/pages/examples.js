// SPDX-License-Identifier: MIT
import React from 'react';
import Layout from '@theme/Layout';
import Link from '@docusaurus/Link';
import CodeBlock from '@theme/CodeBlock';
import useBrokenLinks from '@docusaurus/useBrokenLinks';

const GITHUB = 'https://github.com/moderntweaks/mtweak';

// The finished code of the course's lessons, smallest first. `checked` is where and on what it
// was last run as shown. The pictures are from an iPhone 14 in Carryseed 0.10.16, taken with
// `carryseed screen` (Tumble after `carryseed tilt roll=30`).
const examples = [
  {
    name: 'SpringPlay',
    image: '/img/examples/springplay.jpg',
    alt: 'The Home Screen with every icon and widget leaning a little, each its own way',
    what: 'Lists what SpringBoard has on screen, then leans every Home Screen icon and widget a little, each its own way.',
    teaches: 'Changing views that are already there: no hooks, no Theos. One .m file built with Xcode’s compiler.',
    size: '1 file, 53 lines',
    lesson: { label: 'Lesson 2: Getting started, steps 1 and 2', to: '/docs/getting-started/' },
    source: `${GITHUB}/tree/main/examples/SpringPlay`,
    run: 'cd examples/SpringPlay\n./build.sh\ncarryseed tweak install file=SpringPlay.dylib',
    checked: 'iPhone Duo, Carryseed 0.9.3; again on an iPhone 14, iOS 27.2.1, Carryseed 0.10.16.',
  },
  {
    name: 'HelloIcons',
    image: '/img/examples/helloicons.jpg',
    alt: 'The Home Screen with every icon and widget half see-through, the wallpaper showing through them',
    what: 'Every Home Screen icon is drawn half see-through.',
    teaches: 'A hook in Logos: replace a method, call the original, change the result. Built and packaged with Theos.',
    size: '1 file, 19 lines',
    lesson: { label: 'Lesson 3: Getting started, step 3', to: '/docs/getting-started/' },
    source: `${GITHUB}/tree/main/examples/HelloIcons`,
    run: 'cd examples/HelloIcons\nmake package THEOS_PACKAGE_SCHEME=rootless FINALPACKAGE=1\ncarryseed tweak install file=packages/dev.mtweak.helloicons_0.0.1_iphoneos-arm64.deb',
    checked: 'iPhone Duo, Carryseed 0.9.3; again on an iPhone 14, iOS 27.2.1, Carryseed 0.10.16, with Theos from its installer.',
  },
  {
    name: 'LoudNotes',
    image: '/img/examples/loudnotes.jpg',
    alt: 'Notes with every label in capitals: FOLDERS, ON MY IPHONE, NOTES, SEARCH',
    what: 'Every label in Notes says its text in capitals, styled text included, run by run.',
    teaches: 'Two hooks on UILabel with the Objective-C runtime, no Theos; a tweak for one app, started with mtweak new --template app.',
    size: '1 file, 121 lines with the template’s helpers',
    lesson: { label: 'Lesson 5: Tutorial with the tools on the device', to: '/docs/tools-tutorial/' },
    source: `${GITHUB}/tree/main/examples/LoudNotes`,
    run: 'cd examples/LoudNotes\nnpx mtweak install --log',
    checked: 'iPhone Duo, Carryseed 0.10.10; again on an iPhone 14, iOS 27.2.1, Carryseed 0.10.16.',
  },
  {
    name: 'Tumble',
    image: '/img/examples/tumble.jpg',
    alt: 'An iPhone tilted to the right: the Home Screen icons poured to the right side, overlapping',
    what: 'The Home Screen’s icons follow how the device is held: they pour, lean, scatter, ripple or spin; on an iPhone Duo the hinge moves them toward the crease.',
    teaches: 'A whole tweak that hooks nothing: motion, the hinge looked up at run time, a settings panel of its own, packages for rootless and RootHide built by CI.',
    size: '1 file, 479 lines',
    lesson: { label: 'After the course: Tumble, and the techniques it is made of', to: '/tweaks/tumble/' },
    source: `${GITHUB}/tree/main/tweaks/Tumble`,
    run: 'cd tweaks/Tumble\n./build.sh\ncarryseed tweak install file=Tumble.dylib\ncarryseed tilt roll=30',
    checked: 'iPhone Duo, iPhone 14 and iPad mini, iOS 27.2.1, in Carryseed; not yet on a jailbroken device.',
  },
];

const starters = [
  ['reach', 'Finds the views on screen, logs their classes and changes some. No hooks.', 'Xcode'],
  ['hook', 'Replaces a method with the Objective-C runtime and calls the original.', 'Xcode'],
  ['app', 'A tweak for one app, empty but for the helpers a hook needs: hook, hookClass, viewsOfClass.', 'Xcode'],
  ['theos', 'A Makefile and a Tweak.x with the same hook in Logos.', 'Xcode and Theos'],
];

function Example({ e }) {
  const id = e.name.toLowerCase();
  useBrokenLinks().collectAnchor(id);  // the course links to each example by its name
  return (
    <article className="mt-card mt-example" id={id}>
      {e.image
        ? <img className="mt-example-shot" src={e.image} alt={e.alt} loading="lazy" />
        : <div className="mt-example-code"><CodeBlock language="objectivec">{e.code}</CodeBlock></div>}
      <div>
        <h3>{e.name}</h3>
        <p>{e.what}</p>
        <p><strong>Teaches:</strong> {e.teaches}</p>
        <p className="mt-meta">{e.size} · run on {e.checked}</p>
        <CodeBlock language="bash">{e.run}</CodeBlock>
        <p className="mt-links"><a href={e.source}>Source code</a><Link to={e.lesson.to}>{e.lesson.label}</Link></p>
      </div>
    </article>
  );
}

export default function Examples() {
  return (
    <Layout title="Examples" description="The finished code of every lesson in the course, each with a picture, what it teaches, how to run it, and where it was run; and the templates mtweak new starts from.">
      <main className="mt-page">
        <h1>Examples</h1>
        <p className="mt-lead">
          The finished code of the <Link to="/docs/learn/">course</Link>, smallest first. Each one builds as it is, says
          what it teaches and where it was run, and links to the lesson that builds it step by step. All of it is MIT:
          copy what you need.
        </p>
        <p>
          Get them with <code>git clone {GITHUB}</code>. The commands below install into a{' '}
          <Link to="/docs/setup/carryseed/">Carryseed device set up for tweaks</Link>.
        </p>

        <div className="mt-examples">
          {examples.map((e) => <Example e={e} key={e.name} />)}
        </div>

        <h2 id="starting-points">Starting points</h2>
        <p>
          To start your own, <code>mtweak new</code> makes a project from one of four templates: the tweak’s file, its
          filter, its package’s <code>control</code> file, ready to <code>mtweak install</code>.{' '}
          <Link to="/docs/cli/">The mtweak command</Link> has the rest.
        </p>
        <CodeBlock language="bash">{'npx mtweak new MyTweak --template app --bundle com.apple.mobilenotes'}</CodeBlock>
        <ul className="mt-list">
          {starters.map(([name, what, needs]) => (
            <li key={name}>
              <a href={`${GITHUB}/tree/main/cli/templates/${name}`}><code>--template {name}</code></a>
              <span>{what} Needs {needs}.</span>
            </li>
          ))}
        </ul>

        <h2>More</h2>
        <p>
          Short pieces of code, each from something we built and ran, are on the technique pages:{' '}
          <Link to="/docs/techniques/no-hooks/">moving views without breaking the layout</Link>,{' '}
          <Link to="/docs/techniques/hinge/">reading the hinge</Link>,{' '}
          <Link to="/docs/techniques/settings/">settings of a tweak’s own</Link>. Open-source tweaks by others are in
          the <Link to="/tweaks/">directory</Link>.
        </p>
      </main>
    </Layout>
  );
}
