#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""mksite.py OUT_DIR [DEBS_DIR]: builds mtweak.dev into OUT_DIR: the pages below, the articles
in content/learn, the directory in content/directory.json, the files in site/ as they are and,
with DEBS_DIR, the package source in OUT_DIR/repo. Python alone."""
import html
import json
import math
import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SITE = "https://mtweak.dev"
SOURCE = SITE + "/repo/"
GITHUB = "https://github.com/moderntweaks/mtweak"
CARRYSEED = "https://carryseed.com/"
IDROID = "https://idroid.run/"

RISK = """<aside class="risk"><h3>Before you install anything</h3>
<p>A tweak runs inside system processes. A faulty one can hang or crash the Home Screen, drain the battery or lose
data, and a new iOS can break one that worked. Install only what you know how to remove, know your system's safe
mode, and keep a backup of what matters.</p>
<p>Everything here is provided as is, with no warranty. Nothing on this site removes protections, payments or
licensing, and we do not list tweaks that do.</p></aside>"""


def esc(text):
    return html.escape(text, quote=True)


# ---- A small Markdown: headings, paragraphs, lists, fenced code, `code`, **bold**, [links](url) ----

def inline(text):
    parts = re.split(r"(`[^`]+`)", text)
    out = []
    for part in parts:
        if part.startswith("`") and part.endswith("`") and len(part) > 1:
            out.append(f"<code>{esc(part[1:-1])}</code>")
            continue
        part = esc(part)
        part = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", part)
        part = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r'<a href="\2">\1</a>', part)
        out.append(part)
    return "".join(out)


def markdown(text):
    out, lines, i = [], text.split("\n"), 0
    while i < len(lines):
        line = lines[i]
        if line.startswith("```"):
            code = []
            i += 1
            while i < len(lines) and not lines[i].startswith("```"):
                code.append(lines[i])
                i += 1
            out.append(f"<pre><code>{esc(chr(10).join(code))}</code></pre>")
        elif line.startswith("## "):
            out.append(f"<h2>{inline(line[3:])}</h2>")
        elif line.startswith("- "):
            items = []
            while i < len(lines) and lines[i].startswith("- "):
                items.append(f"<li>{inline(lines[i][2:])}</li>")
                i += 1
            out.append("<ul>" + "".join(items) + "</ul>")
            continue
        elif line.strip():
            para = []
            while i < len(lines) and lines[i].strip() and not lines[i].startswith(("```", "## ", "- ")):
                para.append(lines[i])
                i += 1
            out.append(f"<p>{inline(' '.join(para))}</p>")
            continue
        i += 1
    return "\n".join(out)


# ---- The effects, drawn: the same arithmetic as tweaks/Tumble/Tumble.m, as SVG ----

COLORS = ["#34c759", "#ff9f0a", "#0a84ff", "#ff375f", "#5e5ce6", "#30b0c7", "#ffd60a", "#ff6482",
          "#64d2ff", "#bf5af2", "#ac8e68", "#32ade6", "#ff453a", "#30d158", "#a2845e", "#8e8e93"]


def noise(x, y, salt):
    v = math.sin(x * 12.9898 + y * 78.233 + salt * 37.719) * 43758.5453
    return (v - math.floor(v)) * 2 - 1


def transform(effect, x, y, away, reach, a):
    toward = -1 if away > 0 else 1
    wobble = 0.6 + 0.4 * math.sin(y * 0.07 + x * 0.03)
    if effect == "pour":
        return (-away * a * (0.92 - 0.25 * reach), 18 * a * reach * wobble, toward * 0.42 * a * wobble, 1 - 0.22 * a)
    if effect == "lean":
        return (toward * 12 * a, 4 * a, toward * 0.6 * a * (0.75 + 0.25 * wobble), 1)
    if effect == "scatter":
        return (noise(x, y, 1) * 46 * a + toward * 14 * a, noise(x, y, 2) * 46 * a, noise(x, y, 3) * 0.9 * a, 1)
    if effect == "wave":
        phase = x * 0.021 + y * 0.009 + a * 2 * math.pi * toward
        return (0, math.sin(phase) * 22 * a, math.cos(phase) * 0.18 * a, 1)
    turn = max(0, min(1, a * 1.5 - 0.5 * reach))
    return (0, 0, toward * math.pi * turn, 1 - 0.18 * math.sin(math.pi * turn))


def art(effect, a=0.85, cols=4, rows=4, crease=False):
    """A screen of icons with the effect on; each icon moves between rest and there (CSS)."""
    size, gap, pad = 54, 26, 28
    width = pad * 2 + cols * size + (cols - 1) * gap
    height = pad * 2 + rows * size + (rows - 1) * gap
    sink, span = (width / 2, width / 2) if crease else (width - 44, width)
    icons = []
    for row in range(rows):
        for col in range(cols):
            x = pad + col * (size + gap) + size / 2
            y = pad + row * (size + gap) + size / 2
            away = x - sink
            tx, ty, turn, scale = transform(effect, x, y, away, min(abs(away) / span, 1), a)
            color = COLORS[(row * cols + col) % len(COLORS)]
            move = f"translate({tx:.1f}px,{ty:.1f}px) rotate({math.degrees(turn):.1f}deg) scale({scale:.2f})"
            icons.append(f'<rect class="icon" x="{x - size / 2:.0f}" y="{y - size / 2:.0f}" width="{size}" height="{size}" '
                         f'rx="13" fill="{color}" style="--to:{move}"/>')
    line = f'<line x1="{width / 2}" y1="8" x2="{width / 2}" y2="{height - 8}" class="crease"/>' if crease else ""
    return (f'<svg class="art" viewBox="0 0 {width} {height}" role="img" aria-label="{effect.title()}: icons moved by the effect">'
            f'<rect class="screen" width="{width}" height="{height}" rx="30"/>{line}{"".join(icons)}</svg>')


# ---- Pages ----

NAV = [("/learn/", "Learn"), ("/repo/", "Source"), ("/directory/", "Directory")]


def page(path, title, body, summary):
    nav = "".join(f'<a href="{href}"{" aria-current=page" if path.startswith(href) else ""}>{name}</a>' for href, name in NAV)
    full = "Modern Tweaks" if path == "/" else f"{title} · Modern Tweaks"
    return f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{esc(full)}</title>
<meta name="description" content="{esc(summary)}">
<meta property="og:title" content="{esc(full)}">
<meta property="og:description" content="{esc(summary)}">
<meta property="og:url" content="{SITE}{path}">
<link rel="canonical" href="{SITE}{path}">
<link rel="icon" href="/favicon.svg" type="image/svg+xml">
<link rel="stylesheet" href="/style.css">
</head>
<body>
<header class="top"><div class="wrap">
<a class="brand" href="/"><img src="/favicon.svg" alt="" width="26" height="26">Modern Tweaks</a>
<nav>{nav}<a href="{GITHUB}">GitHub</a></nav>
</div></header>
<main class="wrap">
{body}
</main>
<footer class="wrap">
<p><a href="{CARRYSEED}">Carryseed</a>: develop and preview on a Mac · <a href="{IDROID}">iDroid</a>: iOS on Android ·
<a href="{GITHUB}">Source of this site and its packages</a></p>
<p class="fine">Modern Tweaks is an independent project, not affiliated with or endorsed by Apple or the iDroid project. iOS, iPhone and iPad are trademarks of Apple Inc.</p>
</footer>
</body>
</html>
"""


def home(articles):
    latest = "".join(f'<li><a href="/learn/{a["slug"]}/">{esc(a["title"])}</a><span>{esc(a["summary"])}</span></li>' for a in articles[:4])
    return f"""<section class="hero">
<div>
<h1>Tweaks for the iOS of today.</h1>
<p class="lead">Modern Tweaks is a place to learn how tweaks are made now, a package source built in the open,
and a directory of tweaks worth knowing. Develop on the newest iOS without waiting for a jailbreak; ship to the
devices that have one.</p>
<p class="actions"><a class="button" href="/repo/">Add the source</a><a class="button quiet" href="/learn/">Read the techniques</a></p>
</div>
<a class="shot" href="/tweaks/tumble/" aria-label="Tumble">{art("pour")}<span>Tumble · tilt the device, the icons pour</span></a>
</section>

<section class="three">
<a href="/learn/"><h2>Learn</h2><p>Short, tested notes on making tweaks for current iOS: one-file builds, loading safely,
foldables, packaging, settings.</p></a>
<a href="/repo/"><h2>Source</h2><p>A package source for Sileo and Zebra. Every package is built by CI from the source in
one public repository.</p></a>
<a href="/directory/"><h2>Directory</h2><p>Open-source tweaks from here and elsewhere, each with where to get it and what
we saw when we tried it.</p></a>
</section>

<section>
<h2>One workflow, three places to run</h2>
<div class="flow">
<div><h3>Develop and preview</h3><p><a href="{CARRYSEED}">Carryseed</a> runs iOS's user space on an Apple Silicon Mac.
Install a tweak with one command, tilt, shake and fold the device with others, and let a coding agent run the loop.</p></div>
<div><h3>Carry it with you</h3><p><a href="{IDROID}">iDroid</a>, which Carryseed comes from, runs the same iOS on Android
phones and takes the same rootless packages. We have not tried this source there yet.</p></div>
<div><h3>Ship it</h3><p>Jailbroken iPhones and iPads add the source in Sileo or Zebra. Packages are rootless
(<code>iphoneos-arm64</code>), built for iOS 15 and later.</p></div>
</div>
</section>

<section>
<h2>Start reading</h2>
<ul class="list">{latest}</ul>
<p><a href="/learn/">All techniques</a></p>
</section>"""


def repo_page(packages):
    rows = "".join(f'<li><a href="{p["page"]}">{esc(p["name"])}</a> <span class="version">{esc(p["version"])}</span>'
                   f'<span>{esc(p["what"])}</span></li>' for p in packages)
    return f"""<h1>The package source</h1>
<p class="lead">Add this address in Sileo, Zebra or any package manager that reads APT sources:</p>
<p class="address"><code>{SOURCE}</code></p>
<p class="actions"><a class="button" href="sileo://source/{SOURCE}">Add to Sileo</a>
<a class="button quiet" href="zbra://sources/add/{SOURCE}">Add to Zebra</a></p>
<p>Opened on the device itself, the buttons add the source for you. By hand in Sileo: Sources, then +, and paste the address.
Tried with Sileo in Carryseed; not yet with Zebra.</p>

{RISK}

<h2>Packages</h2>
<ul class="list">{rows}</ul>

<h2>How packages get here</h2>
<p>Each package is built by GitHub Actions from the source under <a href="{GITHUB}/tree/main/tweaks">tweaks/</a> in this
site's repository, packed by <a href="{GITHUB}/blob/main/tools/mkdeb.py">a script you can read</a>, and published with
the site. Nothing is uploaded by hand, and nothing is here that you cannot build yourself.</p>
<p>Packages are rootless: they install under <code>/var/jb</code> and their architecture is <code>iphoneos-arm64</code>.
The source is not signed yet; your package manager checks each download against the hashes in the index, which it
fetches over HTTPS.</p>

<h2>With apt</h2>
<pre><code>echo "deb [trusted=yes] {SOURCE} ./" > /var/jb/etc/apt/sources.list.d/mtweak.list
apt update && apt install dev.mtweak.tumble</code></pre>"""


EFFECTS = [("pour", "Pour", "Icons slide down the slope and pile up at the low edge, tilting and shrinking a little as they go."),
           ("lean", "Lean", "Every icon stays in its place and hangs toward the low side."),
           ("scatter", "Scatter", "Knocked loose: each icon drifts and turns its own way."),
           ("wave", "Wave", "A ripple that travels across the screen as the tilt changes."),
           ("spin", "Spin", "Each icon turns over, the near ones first.")]


def tumble_page(version):
    cards = "".join(f'<figure>{art(key)}<figcaption><strong>{name}</strong>{esc(text)}</figcaption></figure>' for key, name, text in EFFECTS)
    return f"""<h1>Tumble</h1>
<p class="lead">The Home Screen's icons follow how the device is held. Tilt an iPhone or an iPad and they pour to the
low side, lean, scatter, ripple or spin. On an iPhone Duo the hinge moves them too, toward the crease as it closes.</p>
<p class="actions"><a class="button" href="/repo/">Get it from the source</a>
<a class="button quiet" href="{GITHUB}/tree/main/tweaks/Tumble">Read the source</a></p>
<p class="meta">Version {esc(version)} · MIT · iOS 15 and later · rootless</p>

<h2>Five effects</h2>
<div class="effects">{cards}</div>

<h2>On a foldable</h2>
<div class="fold">{art("pour", cols=6, rows=3, crease=True)}
<p>On an iPhone Duo's inner screen the hinge leads while the device is part closed: icons from both halves move
toward the crease, further the more it closes. Flat again, they spring back, and tilt takes over. The outer screen
follows tilt like any phone.</p></div>

<h2>Settings</h2>
<p>Tap an empty part of the Home Screen three times. A panel opens: on or off, the effect, its strength, whether the
Dock's apps move too, and on a Duo whether the hinge leads. Where PreferenceLoader adds pages to the Settings app,
Tumble has one there as well.</p>

<h2>What it was tested on</h2>
<ul>
<li>iOS and iPadOS 27.2.1 in <a href="{CARRYSEED}">Carryseed</a>: iPhone Duo (both screens, hinge and tilt), iPhone 14
and iPad mini (upright and turned; Carryseed 0.9.3 or later for an iPad).</li>
<li>Installed from this source with Sileo on a Carryseed iPhone Duo: add the source, Get, Restart SpringBoard.</li>
<li>Built for iOS 15 and later and for jailbroken devices with ElleKit or Substitute. We have not yet run it on a
jailbroken device ourselves; if you do, <a href="{GITHUB}/issues">tell us what you see</a>.</li>
</ul>

<h2>How it works</h2>
<p>Tumble hooks nothing. It finds the Home Screen's icon views and sets their transforms, so SpringBoard's own layout is
untouched and turning Tumble off puts everything back. The techniques are written up under <a href="/learn/">Learn</a>:
<a href="/learn/no-hooks/">moving views</a>, <a href="/learn/constructor/">loading safely</a>,
<a href="/learn/hinge/">the hinge</a> and <a href="/learn/settings/">settings</a>.</p>

{RISK}"""


def directory_page(entries):
    cards = []
    for e in entries:
        name = f'<a href="{e["page"]}">{esc(e["name"])}</a>' if e.get("page") else esc(e["name"])
        cards.append(f'<article><h3>{name}</h3><p class="meta">{esc(e["by"])} · {esc(e["license"])}</p><p>{esc(e["what"])}</p>'
                     f'<p class="checked">{esc(e["checked"])}</p>'
                     f'<p class="links"><a href="{e["get"]}">{esc(e["getLabel"])}</a><a href="{e["source"]}">Source code</a></p></article>')
    return f"""<h1>Directory</h1>
<p class="lead">Open-source tweaks, from here and from others. Each entry says who made it, under which license, where
to get it, and what we saw when we tried it.</p>
<div class="cards">{"".join(cards)}</div>

<h2>What gets listed</h2>
<ul>
<li>Tweaks whose source is public under an open-source license. We link to the author's own source and packages;
we host only what we build from source ourselves.</li>
<li>No tweaks that remove protections, payments or licensing, and none that exist to hide a modified system from apps.</li>
<li>"What we saw" is one check on one system, with the version and device named. It is not a promise about yours.</li>
</ul>
<p>To suggest a tweak or correct an entry, <a href="{GITHUB}/issues">open an issue</a>.</p>

{RISK}"""


def learn_index(articles):
    rows = "".join(f'<li><a href="/learn/{a["slug"]}/">{esc(a["title"])}</a><span>{esc(a["summary"])}</span></li>' for a in articles)
    return f"""<h1>Learn</h1>
<p class="lead">How tweaks are made for current iOS, in short notes. Each one comes from something we built and ran,
and says what it was run on.</p>
<ul class="list">{rows}</ul>"""


def sileo_depiction(version):
    text = ("Tilt an iPhone or an iPad and the Home Screen's icons pour to the low side, lean, scatter, ripple or spin. "
            "On an iPhone Duo the hinge moves them too.\n\n**Settings:** tap an empty part of the Home Screen three times.\n\n"
            "**Before you install:** a tweak runs inside system processes and can hang or crash the Home Screen. "
            "Install only what you know how to remove. Provided as is, with no warranty.\n\n"
            "Tested on iOS 27.2.1 in Carryseed (iPhone Duo, iPhone 14, iPad mini). Built for iOS 15 and later.")
    return {"minVersion": "0.1", "class": "DepictionTabView", "tintColor": "#0a84ff", "tabs": [{
        "tabname": "Details", "class": "DepictionStackView", "views": [
            {"class": "DepictionMarkdownView", "markdown": text},
            {"class": "DepictionSeparatorView"},
            {"class": "DepictionTableTextView", "title": "Version", "text": version},
            {"class": "DepictionTableTextView", "title": "License", "text": "MIT"},
            {"class": "DepictionTableButtonView", "title": "Source code", "action": GITHUB + "/tree/main/tweaks/Tumble"},
            {"class": "DepictionTableButtonView", "title": "More at mtweak.dev", "action": SITE + "/tweaks/tumble/"}]}]}


def control_fields(path):
    out = {}
    for line in path.read_text().splitlines():
        if line[:1] not in " \t" and ":" in line:
            key, value = line.split(":", 1)
            out[key] = value.strip()
    return out


def build(out, debs=None):
    out = pathlib.Path(out)
    if out.exists():
        shutil.rmtree(out)
    shutil.copytree(ROOT / "site", out)

    def write(path, title, body, summary):
        target = out / path.strip("/") / "index.html"
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(page(path, title, body, summary))

    articles = []
    for file in sorted((ROOT / "content/learn").glob("*.md")):
        head, _, body = file.read_text().partition("\n---\n")
        meta = dict(line.split(": ", 1) for line in head.splitlines() if ": " in line)
        articles.append({"slug": re.sub(r"^\d+-", "", file.stem), "title": meta["title"], "summary": meta["summary"], "body": body})
    for i, a in enumerate(articles):
        after = articles[i + 1] if i + 1 < len(articles) else None
        more = f'<p class="next">Next: <a href="/learn/{after["slug"]}/">{esc(after["title"])}</a></p>' if after else ""
        body = (f'<article class="prose"><p class="crumb"><a href="/learn/">Learn</a></p><h1>{esc(a["title"])}</h1>'
                f'<p class="lead">{esc(a["summary"])}</p>{markdown(a["body"])}{more}</article>')
        write(f'/learn/{a["slug"]}/', a["title"], body, a["summary"])

    tumble = control_fields(ROOT / "tweaks/Tumble/control")
    packages = [{"name": "Tumble", "version": tumble["Version"], "page": "/tweaks/tumble/", "what": tumble["Description"]}]
    lead = "Tweaks for the iOS of today: techniques, a package source built in the open, and a directory."
    write("/", "Modern Tweaks", home(articles), lead)
    write("/learn/", "Learn", learn_index(articles), "Short, tested notes on making tweaks for current iOS.")
    write("/repo/", "Source", repo_page(packages), "The Modern Tweaks package source for Sileo and Zebra, and how its packages are built.")
    write("/tweaks/tumble/", "Tumble", tumble_page(tumble["Version"]), tumble["Description"])
    write("/directory/", "Directory", directory_page(json.loads((ROOT / "content/directory.json").read_text())),
          "Open-source tweaks, where to get them, and what we saw when we tried them.")
    (out / "tweaks/tumble/sileo.json").write_text(json.dumps(sileo_depiction(tumble["Version"]), indent=1))
    missing = page("/404.html", "Not found", '<h1>Not found</h1><p class="lead">There is nothing at this address. <a href="/">Start at the front page.</a></p>', lead)
    (out / "404.html").write_text(missing)
    if debs:
        sys.path.insert(0, str(pathlib.Path(__file__).parent))
        import mkrepo
        mkrepo.build(debs, out / "repo")
    return out


if __name__ == "__main__":
    print(build(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None))
