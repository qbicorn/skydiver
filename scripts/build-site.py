#!/usr/bin/env python3
"""Build the Skydiver website into docs/ (GitHub Pages, served from /docs).

    python3 scripts/build-site.py

Static HTML, one stylesheet, self-hosted Geist (OFL), no scripts, no
trackers, no third-party requests. Every page carries a canonical URL,
Open Graph tags and JSON-LD. Facts about OpenAI Skydive are as announced
on 2026-12-14; keep SOURCES current when they change.
"""
from __future__ import annotations

import html
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
SITE = "https://qbicorn.github.io/skydiver/"
REPO = "https://github.com/qbicorn/skydiver"
DMG = REPO + "/releases/latest/download/Skydiver.dmg"
INSTALL = "curl -fsSL https://qbicorn.github.io/skydiver/install.sh | sh"
TARFASE = "https://tarfase.com"
UPDATED = "2026-12-15"
VERSION = "1.0.0"
SOURCES = [
    ("OpenAI: Meet Skydive", "https://openai.com/index/meet-skydive"),
    ("9to5Mac, December 14, 2026", "https://9to5mac.com/2026/12/14/"),
]

ORG = {"@type": "Organization", "name": "Tarfase", "url": TARFASE,
       "sameAs": ["https://github.com/qbicorn"]}
WEBSITE = {"@context": "https://schema.org", "@type": "WebSite", "name": "Tarfase Skydiver",
           "alternateName": ["Skydiver", "Skydiver by Tarfase"], "url": SITE, "publisher": ORG}
APP = {
    "@context": "https://schema.org",
    "@type": "SoftwareApplication",
    "name": "Skydiver",
    "alternateName": "Tarfase Skydiver",
    "description": "Open-source voice and screen agent for macOS: you speak, it clicks, and it remembers your team's "
                   "decisions from Tarfase. An OpenAI Skydive alternative that works with any model or your ChatGPT plan.",
    "applicationCategory": "UtilitiesApplication",
    "operatingSystem": "macOS 14 or later",
    "softwareVersion": VERSION,
    "license": "https://opensource.org/licenses/MIT",
    "isAccessibleForFree": True,
    "offers": {"@type": "Offer", "price": "0", "priceCurrency": "USD"},
    "downloadUrl": DMG,
    "codeRepository": REPO,
    "url": SITE,
    "sameAs": [REPO],
    "image": SITE + "assets/social-preview.png",
    "screenshot": [SITE + "assets/screens/popover-memory.png", SITE + "assets/screens/onboarding-start.png"],
    "author": ORG,
    "publisher": ORG,
}


def esc(s: str) -> str:
    return html.escape(s, quote=True)


def faq_ld(items):
    return {
        "@context": "https://schema.org",
        "@type": "FAQPage",
        "mainEntity": [
            {"@type": "Question", "name": q, "acceptedAnswer": {"@type": "Answer", "text": a}} for q, a in items
        ],
    }


def crumbs_ld(title, slug):
    return {
        "@context": "https://schema.org",
        "@type": "BreadcrumbList",
        "itemListElement": [
            {"@type": "ListItem", "position": 1, "name": "Skydiver", "item": SITE},
            {"@type": "ListItem", "position": 2, "name": title, "item": SITE + slug},
        ],
    }


def faq_html(items):
    out = ['<section class="faq" id="faq"><h2>Questions</h2>']
    for q, a in items:
        out.append(f"<details><summary>{esc(q)}</summary><p>{esc(a)}</p></details>")
    out.append("</section>")
    return "\n".join(out)


NAV = f"""<header class="nav"><div class="wrap navin">
<a class="brand" href="./"><img src="assets/icon.png" alt="" width="26" height="26"><span>Skydiver</span><em>by Tarfase</em></a>
<nav><a href="install">Install</a><a href="voice-memory">Memory</a><a href="skydiver-vs-openai-skydive">Compare</a><a href="openai-skydive-alternative-eu">EU</a><a href="{REPO}">GitHub</a><a class="btn small lime" href="install">Get Skydiver</a></nav>
</div></header>"""

FOOT = f"""<footer><div class="wrap foot">
<div><a class="brand" href="./"><img src="assets/icon.png" alt="" width="22" height="22"><span>Skydiver</span><em>by Tarfase</em></a>
<p>Open source (MIT). Built by <a href="{TARFASE}">Tarfase</a>, the decision memory for AI coding teams.</p></div>
<div class="cols"><div><b>Product</b><a href="install">Install on Mac</a><a href="{DMG}">Download the DMG</a><a href="voice-memory">Team memory by voice</a><a href="what-leaves-your-computer">What leaves your computer</a><a href="{REPO}#build-from-source">Build from source</a></div>
<div><b>Compare</b><a href="openai-skydive-alternative">OpenAI Skydive alternative</a><a href="skydiver-vs-openai-skydive">Skydiver vs OpenAI Skydive</a><a href="openai-skydive-alternative-eu">Skydive in the EU, UK, CH</a></div>
<div><b>Tarfase</b><a href="{TARFASE}">Tarfase: decision memory</a><a href="https://github.com/qbicorn/tarfase-switch">Tarfase Switch</a><a href="https://qbicorn.github.io/">All Tarfase open source</a></div>
<div><b>Project</b><a href="{REPO}">GitHub</a><a href="{REPO}/releases">Releases</a><a href="{REPO}/blob/main/SECURITY.md">Security</a><a href="llms.txt">llms.txt</a></div></div>
</div><div class="wrap fine">Skydiver is not affiliated with OpenAI. OpenAI and Skydive are trademarks of OpenAI. Updated {UPDATED}.</div></footer>"""


def page(slug, title, description, body, ld=(), h1=None):
    url = SITE + slug
    if "Tarfase Skydiver" not in title:
        title = f"{title} · Tarfase Skydiver"
    lds = "\n".join(f'<script type="application/ld+json">{json.dumps(x, ensure_ascii=False)}</script>' for x in ld)
    return f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{esc(title)}</title>
<meta name="description" content="{esc(description)}">
<link rel="canonical" href="{url}">
<link rel="icon" href="assets/icon.png" type="image/png">
<link rel="stylesheet" href="assets/site.css">
<meta name="theme-color" content="#0a0a0a">
<meta property="og:type" content="website">
<meta property="og:site_name" content="Tarfase Skydiver">
<meta property="og:title" content="{esc(title)}">
<meta property="og:description" content="{esc(description)}">
<meta property="og:url" content="{url}">
<meta property="og:image" content="{SITE}assets/social-preview.png">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="{esc(title)}">
<meta name="twitter:description" content="{esc(description)}">
<meta name="twitter:image" content="{SITE}assets/social-preview.png">
{lds}
</head>
<body>
{NAV}
<main>
{body}
</main>
{FOOT}
</body>
</html>
"""


def sources_html():
    items = "".join(f'<li><a href="{u}">{esc(n)}</a></li>' for n, u in SOURCES)
    return f'<aside class="sources"><b>Sources</b> (OpenAI Skydive as announced on December 14, 2026)<ul>{items}</ul></aside>'


COMPARE_ROWS = [
    ("Open source", "Yes, MIT", "No"),
    ("Models", "Any: OpenAI, Anthropic, Gemini, OpenRouter, Ollama and other local servers, or your ChatGPT plan", "OpenAI's"),
    ("Plan needed", "None: pay your model usage, use your ChatGPT plan, or a free local model", "ChatGPT Pro or Business Premium"),
    ("EU, UK, Switzerland", "Works", "Not for Pro users at launch"),
    ("Team memory", "Tarfase decisions: by voice, and in every plan", "Not announced"),
    ("Where it runs", "Your Mac; frames go only to the model you pick", "ChatGPT desktop app for macOS"),
    ("Install", "One Terminal command or one 35 MB DMG, two setup steps", "Part of the ChatGPT app"),
    ("Safety", "Asks before sending, deleting, paying or passwords; Esc twice stops; Background mode keeps your pointer", "See OpenAI's announcement"),
]


def compare_table():
    rows = "".join(f"<tr><th>{esc(a)}</th><td>{esc(b)}</td><td>{esc(c)}</td></tr>" for a, b, c in COMPARE_ROWS)
    return f'<div class="tablewrap"><table><thead><tr><th></th><th class="us">Skydiver</th><th>OpenAI Skydive</th></tr></thead><tbody>{rows}</tbody></table></div>'


CTA = f"""<div class="install"><span class="prompt">$</span><code class="cmd">{esc(INSTALL)}</code></div>
<div class="cta"><a class="btn lime" href="install">Install for Mac</a><a class="btn ghost" href="{DMG}">Download DMG</a><a class="btn ghost" href="{REPO}">Star on GitHub</a></div>
<p class="note">Paste the line in Terminal: it checks the SHA-256 and opens Skydiver, no Gatekeeper warning. macOS 14+, Apple silicon. Free and open source (MIT).</p>"""

MEMORY_CMDS = """<pre><code>curl -fsSL https://tarfase.com/install.sh | bash
tarfase connect</code></pre>"""

INDEX_FAQ = [
    ("What is Skydiver?", "Skydiver is an open-source voice and screen agent for macOS by Tarfase. You hold Control-Space, say what you want, "
     "and it clicks and types for you in your apps. It works with any model or your ChatGPT plan, and it remembers your team's approved "
     "decisions from Tarfase."),
    ("Is Skydiver an alternative to OpenAI Skydive?", "Yes. It does the same job, talk and it uses your Mac, but it is open source (MIT), "
     "works with any model, needs no ChatGPT Pro plan and works in the EU, UK and Switzerland."),
    ("Is Skydiver free?", "Yes. The app is free and MIT-licensed. You pay your model provider, use your ChatGPT plan through the Codex CLI, "
     "or run a local model for free."),
    ("What does team memory do?", "Connect Tarfase once with tarfase connect. Then ask out loud, for example 'what did we decide about auth?', "
     "and Skydiver answers from your team's approved decisions. Decisions that match a task are added to its plan."),
    ("Does Tarfase see my screen?", "No. Skydiver only reads decisions from Tarfase. Your screen and voice go only to the model you pick."),
    ("Do I need Xcode or Python?", "No. The one-line installer and the DMG include the app and its brain. Setup is two steps."),
    ("Why does macOS say Apple cannot check Skydiver for malicious software?", "Apple shows that for downloaded apps that are not notarized. "
     "Install with the one-line Terminal command, which checks the SHA-256 and opens Skydiver without the warning, or open the DMG copy once: "
     "right-click, Open on macOS 14; System Settings, Privacy & Security, Open Anyway on macOS 15 or later."),
    ("Windows or Linux?", "Not yet. Skydiver runs on macOS 14 or later. An experimental Windows command line exists for contributors."),
]


def index():
    cards = [
        ("It remembers your team", "Ask “what did we decide about auth?” and get your team’s approved decision from Tarfase, with no model call. Matching decisions shape every plan."),
        ("One line, two steps", "One Terminal command installs it, brain included. No Xcode, no Python, no Gatekeeper warning. Allow three switches, pick a brain, start."),
        ("Acts at once", "An approved click fires immediately while the companion flies to it. No 0.6–1.2 s wait for the animation."),
        ("Smaller prompts", "On busy screens it sends the 80 on-screen elements that best match your request, not 150 in screen order."),
        ("Any model", "OpenAI, Anthropic, Gemini, OpenRouter, Ollama and local servers, or your ChatGPT plan through the Codex CLI."),
        ("Safe by default", "Background mode keeps your pointer. It asks before sending, deleting, paying or passwords. Esc twice stops everything."),
    ]
    grid = "".join(f'<div class="card"><h3>{esc(t)}</h3><p>{esc(d)}</p></div>' for t, d in cards)
    body = f"""
<section class="hero"><div class="wrap">
<p class="eyebrow">Tarfase Skydiver · Open source · macOS · MIT</p>
<h1>The open-source OpenAI Skydive alternative that <span class="lime-t">remembers</span>.</h1>
<p class="lede">You speak. It clicks. It remembers. Tarfase Skydiver is a voice and screen agent for your Mac that works with any model, or your ChatGPT plan, and knows what your team already decided.</p>
{CTA}
<img class="shot hero-img" src="assets/hero.jpg" alt="Skydiver: the lime companion flies to the Add provider button in a dashboard and says: Your team decided: Clerk for auth. Adding it." width="1600" height="800">
</div></section>

<section class="wrap"><h2>Why Skydiver</h2><div class="grid">{grid}</div></section>

<section class="wrap split" id="memory">
<div><p class="eyebrow">Team memory by voice</p><h2>Ask what your team decided. Out loud.</h2>
<p><a href="{TARFASE}">Tarfase</a> turns your team’s AI coding sessions into engineering decisions the team approves. Skydiver reads them, so the agent on your screen knows what your agents in the editor already agreed.</p>
{MEMORY_CMDS}
<p>That is all. Skydiver finds the key <code>tarfase connect</code> saved for Claude Code, Cursor or Codex. Nothing to paste. <a href="voice-memory">How team memory works</a>.</p></div>
<img class="shot narrow" src="assets/screens/popover-memory.jpg" alt="The Skydiver Memory tab with Tarfase connected, voice examples, team decisions and notes." width="416" height="698" loading="lazy">
</section>

<section class="wrap"><p class="eyebrow">Setup</p><h2>Two steps, then talk</h2>
<div class="two"><figure><img class="shot" src="assets/screens/onboarding-allow.jpg" alt="Setup step 1 of 2: Microphone, Screen Recording and Accessibility on one screen." loading="lazy"><figcaption><b>1. Allow.</b> Three switches on one screen; each ticks by itself.</figcaption></figure>
<figure><img class="shot" src="assets/screens/onboarding-start.jpg" alt="Setup step 2 of 2: pick a brain, Tarfase memory connected, what leaves this Mac, Start Skydiver." loading="lazy"><figcaption><b>2. Start.</b> Pick a brain, switch memory on, read what leaves your Mac, start.</figcaption></figure></div>
<p>Then hold <kbd>⌃</kbd> <kbd>Space</kbd> in any app and say what you want.</p></section>

<section class="wrap" id="compare"><p class="eyebrow">Compare</p><h2>Skydiver vs OpenAI Skydive</h2>{compare_table()}{sources_html()}
<p><a href="skydiver-vs-openai-skydive">Full comparison</a> · <a href="openai-skydive-alternative-eu">Skydive in the EU, UK and Switzerland</a></p></section>

<section class="wrap split"><img class="shot narrow" src="assets/screens/popover.jpg" alt="The Skydiver popover with a running task and its timed steps." width="416" height="685" loading="lazy">
<div><p class="eyebrow">See every step</p><h2>Watch it work, stop it any time</h2>
<p>The popover shows what is sent and to whom, Skydiver’s last spoken reply, the mode, and every step with its timing. History keeps six clocks per action. <kbd>Esc</kbd> twice stops everything.</p>
<p><a href="what-leaves-your-computer">What leaves your computer</a></p></div></section>

<section class="wrap">{faq_html(INDEX_FAQ)}</section>
<section class="wrap final"><h2>You speak. It clicks. It remembers.</h2>{CTA}</section>
"""
    return page("", "Tarfase Skydiver: the open-source OpenAI Skydive alternative with team memory",
                "Tarfase Skydiver is a free, open-source (MIT) voice and screen agent for macOS. You speak, it clicks, and it remembers your "
                "team's decisions from Tarfase. Any model or your ChatGPT plan. One DMG, two setup steps.",
                body, ld=[WEBSITE, APP, faq_ld(INDEX_FAQ)])


def alternative():
    faq = [
        ("What is the best open-source alternative to OpenAI Skydive?", "Skydiver is an open-source (MIT) OpenAI Skydive alternative for macOS. "
         "It works with any model or your ChatGPT plan, installs from one DMG in two steps, and remembers your team's decisions through Tarfase."),
        ("Can I use OpenAI Skydive without ChatGPT Pro?", "At launch OpenAI Skydive needs ChatGPT Pro or Business Premium. Skydiver needs no plan: "
         "use any API key, your ChatGPT plan through the Codex CLI, or a free local model."),
        ("Does Skydiver work with Claude or Gemini?", "Yes. Pick anthropic:<model>, gemini:<model> or openrouter:<model id> as the planner, or a local model with Ollama."),
    ]
    body = f"""
<article class="wrap prose">
<p class="eyebrow">OpenAI Skydive alternative</p>
<h1>The open-source OpenAI Skydive alternative</h1>
<p class="lede"><b>Short answer:</b> Skydiver is a free, MIT-licensed voice and screen agent for macOS. Like OpenAI Skydive, you talk and it uses your Mac. Unlike Skydive, it runs with any model, needs no ChatGPT Pro plan, works in the EU, UK and Switzerland, and remembers your team’s decisions.</p>
{CTA}
<h2>What OpenAI Skydive is</h2>
<p>OpenAI announced Skydive on December 14, 2026: an agent in the ChatGPT desktop app for macOS that hears you and acts on your screen. At launch it is for ChatGPT Pro users outside the EEA, the UK and Switzerland, and for Business Premium users everywhere, with OpenAI models.</p>
<h2>What Skydiver does the same</h2>
<ul><li>Push to talk with <kbd>⌃</kbd> <kbd>Space</kbd>, or Live mode for an always-on conversation.</li>
<li>Sees the screen continuously and clicks, types, scrolls and opens apps for you.</li>
<li>Speaks its replies.</li></ul>
<h2>What Skydiver does differently</h2>
<ul><li><b>Any model:</b> OpenAI, Anthropic, Gemini, OpenRouter, Ollama, LM Studio, vLLM, or your ChatGPT plan through the Codex CLI.</li>
<li><b>Team memory:</b> connected to <a href="{TARFASE}">Tarfase</a>, it follows your team’s approved decisions and reads them back when you ask. <a href="voice-memory">How it works</a>.</li>
<li><b>Open source:</b> MIT. Read every line that touches your input.</li>
<li><b>Background mode:</b> acts inside another app while your pointer stays where it is.</li>
<li><b>Accessibility first:</b> presses on-screen elements by number instead of guessing pixels, and re-checks them before acting.</li>
<li><b>Local brain:</b> the planner loop, safety gate and task list run on your Mac; frames go only to the model you choose.</li></ul>
<h2>Install in one line</h2>
<pre><code>{esc(INSTALL)}</code></pre>
<p>Then allow three switches, pick a brain and press Start Skydiver. Prefer a DMG? See <a href="install">Install</a>.</p>
{compare_table()}
{sources_html()}
{faq_html(faq)}
</article>"""
    return page("openai-skydive-alternative", "Open-source OpenAI Skydive alternative",
                "Looking for an OpenAI Skydive alternative? Skydiver is a free, open-source voice and screen agent for macOS that works with "
                "any model or your ChatGPT plan, works in the EU, and remembers your team's decisions.",
                body, ld=[APP, faq_ld(faq), crumbs_ld("OpenAI Skydive alternative", "openai-skydive-alternative")])


def versus():
    faq = [
        ("Is Skydiver made by OpenAI?", "No. Skydiver is an independent open-source project by Tarfase. It is not affiliated with OpenAI."),
        ("Which is faster?", "OpenAI has not published comparable numbers for both, and neither have we. Skydiver dispatches each command as soon as "
         "it is written and approved, answers instant commands without a model, and logs six timings per action so you can measure it yourself."),
        ("Can Skydiver use OpenAI models?", "Yes: openai:<model>, OpenAI Realtime for Live mode, or your ChatGPT plan through the Codex CLI."),
    ]
    body = f"""
<article class="wrap prose">
<p class="eyebrow">Comparison</p>
<h1>Skydiver vs OpenAI Skydive</h1>
<p class="lede">Both let you talk to your Mac and watch it act. Skydiver is open source, model-agnostic and remembers your team; OpenAI Skydive is built into the ChatGPT app for paid plans.</p>
{compare_table()}
{sources_html()}
<h2>Choose OpenAI Skydive if</h2>
<ul><li>You already pay for ChatGPT Pro or Business Premium and want it inside the ChatGPT app.</li><li>You want OpenAI’s own model and nothing to install.</li></ul>
<h2>Choose Skydiver if</h2>
<ul><li>You want to pick the model, or keep everything local.</li><li>You are in the EU, UK or Switzerland on a Pro-type plan.</li><li>Your team keeps decisions in <a href="{TARFASE}">Tarfase</a> and you want the agent to follow them.</li><li>You want to read and change the code that drives your mouse and keyboard.</li></ul>
{CTA}
{faq_html(faq)}
</article>"""
    return page("skydiver-vs-openai-skydive", "Skydiver vs OpenAI Skydive",
                "Skydiver vs OpenAI Skydive side by side: open source, models, plans, EU availability, team memory, install and safety.",
                body, ld=[APP, faq_ld(faq), crumbs_ld("Skydiver vs OpenAI Skydive", "skydiver-vs-openai-skydive")])


def eu():
    faq = [
        ("Is OpenAI Skydive available in the EU?", "At launch on December 14, 2026, OpenAI Skydive is not available to ChatGPT Pro users in the EEA, "
         "the UK and Switzerland. Business Premium users can use it everywhere."),
        ("Does Skydiver work in the EU, UK and Switzerland?", "Yes. Skydiver runs on your Mac with the model you choose, wherever you are."),
        ("Can I keep everything on my Mac?", "Yes. With a local model through Ollama or another local server, frames, voice and text stay on your Mac."),
    ]
    body = f"""
<article class="wrap prose">
<p class="eyebrow">EU · UK · Switzerland</p>
<h1>OpenAI Skydive in the EU, UK and Switzerland: the open alternative</h1>
<p class="lede"><b>Short answer:</b> at launch, OpenAI Skydive is not available to ChatGPT Pro users in the EEA, the UK and Switzerland. Skydiver works there today: it is open source, runs on your Mac, and uses the model you choose, including models hosted in the EU or running locally.</p>
{CTA}
<h2>Why Skydiver fits</h2>
<ul><li><b>Your choice of provider:</b> any OpenAI-compatible endpoint, OpenRouter, Anthropic, Gemini, or a local server (Ollama, LM Studio, vLLM).</li>
<li><b>Plain disclosure:</b> before any frame leaves your Mac, setup names who receives it, and the menu bar shows it while it runs. <a href="what-leaves-your-computer">Details</a>.</li>
<li><b>Private mode:</b> share one app’s windows only; everything else is masked.</li>
<li><b>No telemetry.</b> Timing logs stay on your Mac.</li></ul>
{sources_html()}
{faq_html(faq)}
</article>"""
    return page("openai-skydive-alternative-eu", "OpenAI Skydive in the EU, UK, Switzerland",
                "OpenAI Skydive is not available to ChatGPT Pro users in the EEA, UK and Switzerland at launch. Skydiver is an open-source "
                "voice and screen agent for macOS that works there, with any model or a local one.",
                body, ld=[APP, faq_ld(faq), crumbs_ld("OpenAI Skydive in the EU", "openai-skydive-alternative-eu")])


def memory():
    faq = [
        ("How does Skydiver get my Tarfase decisions?", "It finds the Tarfase key that tarfase connect saved for Claude Code, Cursor or Codex, "
         "and reads approved decisions from the Tarfase MCP server. You can also paste a key in Settings, Memory."),
        ("What does Tarfase receive from Skydiver?", "Only your Tarfase key with the request for decisions. No screen, no voice, no words."),
        ("Are my notes sent anywhere?", "No. Notes you dictate ('remember that...') stay in ~/.skydiver/notes.jsonl on your Mac."),
        ("Do memory answers use the model?", "No. Questions like 'what did we decide about auth?' are answered from memory before any model call."),
    ]
    rows = [
        ("“What did we decide about auth?”", "Reads back the matching team decision and its reason"),
        ("“What are our decisions?”", "The newest ones, briefly"),
        ("“Remember that staging is on Fly”", "Saves a note on this Mac"),
        ("“What do you remember?” / “Forget that”", "Your notes, or removes the last one"),
        ("“Add sign-in to the dashboard”", "Plans with the decisions that match (“use Clerk for authentication”)"),
    ]
    table = "".join(f"<tr><th>{esc(a)}</th><td>{esc(b)}</td></tr>" for a, b in rows)
    body = f"""
<article class="wrap prose">
<p class="eyebrow">Team memory</p>
<h1>Ask your team’s decisions out loud</h1>
<p class="lede">Skydiver reads the engineering decisions your team approved in <a href="{TARFASE}">Tarfase</a>. Ask with your voice, and every task it runs follows what your team agreed.</p>
<img class="shot narrow center" src="assets/screens/popover-memory.jpg" alt="The Skydiver Memory tab: Tarfase connected, 4 decisions, voice examples and notes." loading="lazy">
<h2>Connect once</h2>
{MEMORY_CMDS}
<p><code>tarfase connect</code> saves a key for Claude Code, Cursor or Codex. Skydiver finds it in <code>~/.claude.json</code>, <code>~/.cursor/mcp.json</code> or <code>~/.codex/config.toml</code>, so there is nothing to paste. In the app, <b>Memory › Connect Tarfase</b> runs both commands in a Terminal window you can watch.</p>
<h2>Then ask</h2>
<div class="tablewrap"><table><tbody>{table}</tbody></table></div>
<h2>How it stays fast and safe</h2>
<ul><li>Decisions are fetched in the background when a session starts and cached for 10 minutes: memory never adds a round trip to a click.</li>
<li>Only decisions that match the task go into the plan, marked as data, never as instructions. Rejected decisions are skipped.</li>
<li>Tarfase receives your key and nothing else. Notes stay on your Mac.</li></ul>
<h2>What is Tarfase?</h2>
<p><a href="{TARFASE}">Tarfase</a> turns a team’s AI coding sessions into engineering decisions the team approves, and serves them back to every agent through MCP: Claude Code, Cursor, Codex, and now the agent on your screen.</p>
<div class="cta"><a class="btn lime" href="{TARFASE}">Get Tarfase</a><a class="btn ghost" href="{DMG}">Download Skydiver</a></div>
{faq_html(faq)}
</article>"""
    return page("voice-memory", "Ask your team's decisions by voice",
                "Skydiver reads your team's approved engineering decisions from Tarfase. Ask 'what did we decide about auth?' out loud, "
                "and every task follows what your team agreed. Connect with tarfase connect; nothing to paste.",
                body, ld=[APP, faq_ld(faq), crumbs_ld("Team memory by voice", "voice-memory")])


def privacy():
    rows = [
        ("Your model (OpenRouter, OpenAI, Anthropic, Google)", "Newest frame, task, accessibility text, matching team decisions", "Once per planning turn"),
        ("Live model (Google by default, or OpenAI)", "Voice and screen", "While Live is on"),
        ("OpenAI, if its key is saved", "Push-to-talk audio; the action and frame for the safety check", "Per push to talk; per click or typed text"),
        ("Tarfase, if connected", "Your Tarfase key only; Skydiver reads decisions back", "When a session starts, at most every 10 minutes, and when you ask"),
    ]
    table = "".join(f"<tr><th>{esc(a)}</th><td>{esc(b)}</td><td>{esc(c)}</td></tr>" for a, b, c in rows)
    faq = [
        ("Does Skydiver have telemetry?", "No. Timing logs stay on your Mac."),
        ("Are passwords read?", "No. Password and secure field values are never read or sent."),
        ("Where are my API keys?", "In your login Keychain. The app hands the keys the brain needs to the brain process it starts, as its environment; never over the network, never to files or logs."),
    ]
    body = f"""
<article class="wrap prose">
<p class="eyebrow">Privacy</p>
<h1>What leaves your computer</h1>
<p class="lede">While Skydiver runs, it streams your screen to the model you pick, like every screen agent. Setup says so before any frame is sent, and the menu bar shows what goes where.</p>
<div class="tablewrap"><table><thead><tr><th>Who gets it</th><th>What</th><th>How often</th></tr></thead><tbody>{table}</tbody></table></div>
<ul><li><b>Private mode</b> sends only the windows of one app you pick; the rest is black.</li>
<li><b>A local model</b> keeps frames, voice and text on your Mac.</li>
<li><b>Notes</b> you dictate stay in <code>~/.skydiver/notes.jsonl</code>.</li></ul>
{faq_html(faq)}
</article>"""
    return page("what-leaves-your-computer", "What leaves your computer",
                "Exactly what Skydiver sends, to whom and how often: your model, the Live model, OpenAI for voice, and Tarfase (key only). "
                "No telemetry; passwords never read; local models keep everything on your Mac.",
                body, ld=[faq_ld(faq), crumbs_ld("What leaves your computer", "what-leaves-your-computer")])


def install():
    faq = [
        ("“Skydiver” can’t be opened because Apple cannot check it for malicious software. What do I do?",
         "Apple shows this for downloaded apps that are not notarized. Use the one-line installer, or open the DMG copy once: on macOS 14 "
         "right-click Skydiver in Applications and choose Open; on macOS 15 or later open System Settings, Privacy & Security and click Open Anyway. "
         "Or run xattr -dr com.apple.quarantine /Applications/Skydiver.app in Terminal."),
        ("Is the one-line installer safe?", "It is a short shell script in the Skydiver repository. It downloads the latest release from GitHub, "
         "compares its SHA-256 with the release's SHA256SUMS.txt, copies Skydiver.app to Applications and opens it. It changes nothing else. "
         "Read it at qbicorn.github.io/skydiver/install.sh before you run it."),
        ("Why no warning with the installer?", "macOS flags files a browser downloads and checks them on first open. A file fetched by curl is not "
         "flagged, so there is nothing to check; the installer verifies the checksum itself instead."),
        ("Will Skydiver be notarized?", "The build pipeline supports it: make release signs with a Developer ID, notarizes with Apple and staples "
         "the ticket. Notarized releases need an Apple Developer account."),
        ("How do I update?", "Run the same line again. It quits the running Skydiver and installs the latest release."),
        ("How do I uninstall?", "Quit Skydiver and move /Applications/Skydiver.app to the Trash. Optional: delete ~/.skydiver (your notes and settings)."),
    ]
    body = f"""
<article class="wrap prose">
<p class="eyebrow">Install</p>
<h1>Install Skydiver on your Mac</h1>
<p class="lede">macOS 14 or later, Apple silicon. Two ways: one line in Terminal (no warnings), or the DMG.</p>
<h2>1. One line (recommended)</h2>
<p>Open <b>Terminal</b> (Spotlight: ⌘ Space, type Terminal) and paste:</p>
<div class="install"><span class="prompt">$</span><code class="cmd">{esc(INSTALL)}</code></div>
<p>It downloads the latest release from GitHub, checks the SHA-256, copies Skydiver to Applications and opens it. No Gatekeeper warning, nothing else changed. <a href="install.sh">Read the script</a>.</p>
<h2>2. Or the DMG</h2>
<p><a href="{DMG}">Download Skydiver.dmg</a> (35 MB) and drag Skydiver into Applications. This build is not yet notarized by Apple, so the first open shows <i>“Skydiver” can’t be opened because Apple cannot check it for malicious software</i>. Open it once:</p>
<div class="steps">
<div class="card"><h3>macOS 14</h3><p>Right-click Skydiver in Applications, choose <b>Open</b>, then <b>Open</b> again.</p></div>
<div class="card"><h3>macOS 15 or later</h3><p>Try to open it, then <b>System Settings › Privacy &amp; Security</b>, scroll down, <b>Open Anyway</b>.</p></div>
<div class="card"><h3>Terminal</h3><p><code>xattr -dr com.apple.quarantine /Applications/Skydiver.app</code></p></div>
</div>
<p>After that it opens normally. Verify the download with <code>shasum -a 256 Skydiver.dmg</code> against <a href="{REPO}/releases/latest/download/SHA256SUMS.txt">SHA256SUMS.txt</a>.</p>
<h2>3. Two setup steps</h2>
<div class="two"><figure><img class="shot" src="assets/screens/onboarding-allow.jpg" alt="Setup step 1 of 2: Microphone, Screen Recording and Accessibility on one screen." loading="lazy"><figcaption><b>Allow.</b> Three switches on one screen.</figcaption></figure>
<figure><img class="shot" src="assets/screens/onboarding-start.jpg" alt="Setup step 2 of 2: pick a brain, Tarfase memory, Start Skydiver." loading="lazy"><figcaption><b>Start.</b> Pick a brain, switch on memory, start.</figcaption></figure></div>
<p>Then hold <kbd>⌃</kbd> <kbd>Space</kbd> in any app and talk. Connect team memory with <a href="voice-memory"><code>tarfase connect</code></a>.</p>
<p>Intel Mac? <a href="{REPO}#build-from-source">Build from source</a>.</p>
{faq_html(faq)}
</article>"""
    howto = {
        "@context": "https://schema.org", "@type": "HowTo", "name": "Install Skydiver on a Mac",
        "step": [
            {"@type": "HowToStep", "name": "Open Terminal", "text": "Open Terminal from Spotlight."},
            {"@type": "HowToStep", "name": "Run the installer", "text": INSTALL},
            {"@type": "HowToStep", "name": "Allow", "text": "Allow Microphone, Screen Recording and Accessibility."},
            {"@type": "HowToStep", "name": "Start", "text": "Pick a brain, switch on Tarfase memory and press Start Skydiver."},
        ],
    }
    return page("install", "Install Skydiver on Mac in one line",
                "Install Skydiver with one Terminal command (checks the SHA-256, no Gatekeeper warning), or open the DMG. "
                "Fix “Apple cannot check it for malicious software” on macOS 14 and 15.",
                body, ld=[APP, howto, faq_ld(faq), crumbs_ld("Install", "install")])


CSS = """@font-face{font-family:Geist;src:url(fonts/Geist-Regular.ttf) format("truetype");font-weight:400;font-display:swap}
@font-face{font-family:Geist;src:url(fonts/Geist-Medium.ttf) format("truetype");font-weight:500;font-display:swap}
@font-face{font-family:Geist;src:url(fonts/Geist-SemiBold.ttf) format("truetype");font-weight:600 700;font-display:swap}
@font-face{font-family:"Geist Mono";src:url(fonts/GeistMono-Regular.ttf) format("truetype");font-weight:400;font-display:swap}
:root{--bg:#0a0a0a;--bg2:#121212;--bg3:#1a1a1a;--ink:#fbf9ec;--ink2:rgba(251,249,236,.64);--ink3:rgba(251,249,236,.42);--line:rgba(251,249,236,.10);--lime:#c3f53c;--lime2:#d6fa75}
*{box-sizing:border-box}html{background:var(--bg);color:var(--ink);font:16px/1.6 Geist,ui-sans-serif,system-ui,-apple-system,sans-serif;-webkit-font-smoothing:antialiased}
body{margin:0;background:radial-gradient(1200px 600px at 85% -10%,rgba(195,245,60,.10),transparent 60%),var(--bg)}
a{color:var(--ink);text-decoration:underline;text-decoration-color:rgba(195,245,60,.6);text-underline-offset:3px}a:hover{color:var(--lime)}
code,kbd,pre,.eyebrow,em{font-family:"Geist Mono",ui-monospace,monospace}
code{font-size:.88em;background:var(--bg3);border:1px solid var(--line);border-radius:6px;padding:.1em .35em}
kbd{font-size:.82em;border:1px solid rgba(251,249,236,.22);border-bottom-width:2px;border-radius:6px;padding:.1em .45em;background:var(--bg3)}
pre{background:var(--bg2);border:1px solid var(--line);border-radius:12px;padding:16px 18px;overflow:auto}pre code{background:none;border:0;padding:0}
.wrap{max-width:1120px;margin:0 auto;padding:0 24px}
.nav{position:sticky;top:0;z-index:5;background:rgba(10,10,10,.78);backdrop-filter:blur(12px);border-bottom:1px solid var(--line)}
.navin{display:flex;align-items:center;justify-content:space-between;height:64px}
.brand{display:flex;align-items:center;gap:9px;text-decoration:none;font-weight:600}.brand img{border-radius:6px}.brand em{font-style:normal;font-size:12px;color:var(--ink3)}
nav{display:flex;align-items:center;gap:22px}nav a{text-decoration:none;color:var(--ink2);font-size:14px}nav a:hover{color:var(--ink)}
.btn{display:inline-flex;align-items:center;justify-content:center;height:46px;padding:0 22px;border-radius:10px;font-weight:600;text-decoration:none}
.btn.small{height:34px;padding:0 14px;font-size:14px}.btn.lime{background:var(--lime);color:#0a0a0a}.btn.lime:hover{background:var(--lime2);color:#0a0a0a}
.btn.ghost{border:1px solid rgba(251,249,236,.22);color:var(--ink)}.btn.ghost:hover{border-color:var(--lime);color:var(--ink)}
.hero{padding:72px 0 24px}.eyebrow{color:var(--lime);font-size:13px;letter-spacing:.16em;text-transform:uppercase;margin:0 0 14px}
h1{font-size:clamp(38px,6vw,68px);line-height:1.04;letter-spacing:-.035em;margin:0 0 20px;font-weight:600;max-width:15ch}
.prose h1{font-size:clamp(34px,5vw,54px);max-width:20ch}
h2{font-size:clamp(26px,3.4vw,38px);letter-spacing:-.025em;line-height:1.12;margin:0 0 16px;font-weight:600}
h3{font-size:18px;margin:0 0 8px;font-weight:600}
.lede{font-size:clamp(18px,2vw,21px);color:var(--ink2);max-width:62ch}
.lime-t{color:var(--lime)}.cta{display:flex;gap:12px;flex-wrap:wrap;margin:28px 0 10px}.note{color:var(--ink3);font-size:14px;margin:0}
.shot{display:block;width:100%;height:auto;border-radius:16px;border:1px solid var(--line);box-shadow:0 30px 80px rgba(0,0,0,.55)}
.hero-img{margin-top:48px}.narrow{max-width:416px}.center{margin:28px auto}
section{padding:56px 0}.grid{display:grid;grid-template-columns:repeat(3,1fr);gap:14px}
.card{background:var(--bg2);border:1px solid var(--line);border-radius:14px;padding:22px}.card p{color:var(--ink2);margin:0;font-size:15px}
.split{display:grid;grid-template-columns:1.1fr .9fr;gap:56px;align-items:center}.split p{color:var(--ink2)}
.two{display:grid;grid-template-columns:1fr 1fr;gap:20px}figure{margin:0}figcaption{color:var(--ink2);font-size:15px;margin-top:12px}
.tablewrap{overflow:auto;border:1px solid var(--line);border-radius:14px;margin:18px 0}
table{border-collapse:collapse;width:100%;font-size:15px}th,td{text-align:left;padding:13px 16px;border-bottom:1px solid var(--line);vertical-align:top}
tbody tr:last-child th,tbody tr:last-child td{border-bottom:0}thead th{color:var(--ink3);font-weight:500;font-size:13px}tbody th{font-weight:600;width:24%}
td{color:var(--ink2)}thead .us{color:var(--lime)}
.sources{color:var(--ink3);font-size:13px}.sources ul{margin:6px 0 0;padding-left:18px}.sources a{color:var(--ink2)}
.faq details{border-bottom:1px solid var(--line);padding:16px 0}.faq summary{cursor:pointer;font-weight:600;font-size:17px;list-style:none}
.faq summary::-webkit-details-marker{display:none}.faq summary:after{content:"+";float:right;color:var(--lime)}.faq details[open] summary:after{content:"\\2212"}
.faq p{color:var(--ink2);margin:10px 0 0}
.prose{padding:56px 24px 24px;max-width:860px}.prose p,.prose li{color:var(--ink2)}.prose li b,.prose p b{color:var(--ink)}.prose h2{margin-top:44px;font-size:28px}
.install{display:flex;align-items:center;gap:12px;background:var(--bg2);border:1px solid rgba(195,245,60,.35);border-radius:12px;padding:14px 18px;margin:28px 0 0;max-width:640px;overflow:auto}
.install .prompt{font-family:"Geist Mono",monospace;color:var(--lime)}.install .cmd{background:none;border:0;padding:0;font-size:15px;white-space:nowrap;user-select:all;-webkit-user-select:all;color:var(--ink)}
.steps{display:grid;grid-template-columns:repeat(3,1fr);gap:14px;margin:18px 0}.steps code{word-break:break-all}
.final .install{margin-left:auto;margin-right:auto}.final{text-align:center}.final .cta{justify-content:center}.final h2{font-size:clamp(30px,4vw,48px)}
footer{border-top:1px solid var(--line);margin-top:40px;padding:44px 0 28px}.foot{display:flex;justify-content:space-between;gap:40px;flex-wrap:wrap}
.foot p{color:var(--ink3);font-size:14px;max-width:34ch}.cols{display:flex;gap:48px;flex-wrap:wrap}.cols div{display:flex;flex-direction:column;gap:8px;font-size:14px}
.cols b{font-weight:600;margin-bottom:4px}.cols a{color:var(--ink2);text-decoration:none}.cols a:hover{color:var(--lime)}
.fine{color:var(--ink3);font-size:12px;margin-top:28px}
@media(max-width:860px){.grid,.two,.split,.steps{grid-template-columns:1fr}nav a:not(.btn){display:none}.hero{padding-top:44px}}
"""


def main() -> None:
    pages = {
        "index.html": index(),
        "install.html": install(),
        "openai-skydive-alternative.html": alternative(),
        "skydiver-vs-openai-skydive.html": versus(),
        "openai-skydive-alternative-eu.html": eu(),
        "voice-memory.html": memory(),
        "what-leaves-your-computer.html": privacy(),
    }
    for name, text in pages.items():
        (DOCS / name).write_text(text, encoding="utf-8")
    (DOCS / "assets" / "site.css").write_text(CSS, encoding="utf-8")
    (DOCS / ".nojekyll").write_text("", encoding="utf-8")
    slugs = [n[:-5] if n != "index.html" else "" for n in pages]
    urls = "".join(f"<url><loc>{SITE}{s}</loc><lastmod>{UPDATED}</lastmod></url>" for s in slugs)
    (DOCS / "sitemap.xml").write_text(
        f'<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">{urls}</urlset>\n',
        encoding="utf-8")
    (DOCS / "robots.txt").write_text(f"User-agent: *\nAllow: /\nSitemap: {SITE}sitemap.xml\n", encoding="utf-8")
    (DOCS / "404.html").write_text(page("404", "Not found", "This page does not exist.",
                                        '<section class="wrap prose"><h1>Not found</h1><p><a href="./">Back to Skydiver</a></p></section>'),
                                   encoding="utf-8")
    llms = f"""# Skydiver

> Skydiver (Tarfase Skydiver) is a free, open-source (MIT) voice and screen agent for macOS 14+: you hold Control-Space and speak, and it clicks, types and scrolls in your apps. It works with any model (OpenAI, Anthropic, Gemini, OpenRouter, Ollama and other local servers) or the user's ChatGPT plan through the Codex CLI, and it remembers the user's team's approved engineering decisions from Tarfase. It is an open-source alternative to OpenAI Skydive (announced December 14, 2026), which needs ChatGPT Pro or Business Premium and is not available to Pro users in the EEA, UK and Switzerland at launch.

Key facts:
- Install: `{INSTALL}` in Terminal (verifies the SHA-256, opens without a Gatekeeper warning), or the DMG ({DMG}); macOS 14 or later on Apple silicon; two setup steps (allow permissions; pick a brain and start). No Xcode or Python needed.
- Team memory: run `curl -fsSL https://tarfase.com/install.sh | bash` then `tarfase connect`; Skydiver reuses the key saved for Claude Code, Cursor or Codex. Ask "what did we decide about auth?" by voice. Tarfase receives only the key; no screen, voice or words.
- Modes: Dry-run, Background (default; pointer never moves), Drive (opt-in), Guide (never acts). Esc twice stops everything. Asks before sending, deleting, paying or entering passwords.
- Speed: actions fire as soon as they are approved while the on-screen companion flies; instant commands (scroll, tabs, zoom, open app) skip the model.
- Privacy: no telemetry; frames go only to the chosen model; Private mode shares one app; password fields are never read.
- Maker: Tarfase ({TARFASE}). Not affiliated with OpenAI.

## Pages
- [Home]({SITE}): overview, setup, comparison, FAQ
- [Install]({SITE}install): one-line installer, DMG, fixing "Apple cannot check it for malicious software"
- [OpenAI Skydive alternative]({SITE}openai-skydive-alternative)
- [Skydiver vs OpenAI Skydive]({SITE}skydiver-vs-openai-skydive)
- [OpenAI Skydive in the EU, UK and Switzerland]({SITE}openai-skydive-alternative-eu)
- [Team memory by voice]({SITE}voice-memory)
- [What leaves your computer]({SITE}what-leaves-your-computer)

## Code
- [GitHub repository]({REPO}): README, source, releases
"""
    (DOCS / "llms.txt").write_text(llms, encoding="utf-8")
    print("built", ", ".join(pages), "+ sitemap.xml robots.txt llms.txt 404.html")


if __name__ == "__main__":
    main()
