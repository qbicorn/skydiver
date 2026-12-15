<p align="center">
  <img src="docs/assets/hero.png" alt="Skydiver by Tarfase. You speak. It clicks. It remembers. The open-source OpenAI Skydive alternative with team memory: the lime Skydiver companion flies to the Add provider button in a dashboard and says: Your team decided: Clerk for auth. Adding it." width="100%">
</p>

<h1 align="center">Skydiver: the open-source OpenAI Skydive alternative that remembers</h1>

<p align="center">
  <b>You speak. It clicks. It remembers.</b><br>
  A voice and screen agent for macOS that works with any model, or your ChatGPT plan,<br>
  and knows what your team already decided. Free and MIT.
</p>

<p align="center">
  <a href="#install"><b>Install for Mac (Apple silicon)</b></a>
  &nbsp;·&nbsp; <a href="https://qbicorn.github.io/skydiver/">Website</a>
  &nbsp;·&nbsp; <a href="#talk-to-your-teams-memory">Team memory</a>
  &nbsp;·&nbsp; <a href="#skydiver-vs-openai-skydive">Compare</a>
</p>

<p align="center">
  <a href="https://github.com/qbicorn/skydiver/actions/workflows/ci.yml"><img src="https://github.com/qbicorn/skydiver/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-c3f53c?labelColor=0a0a0a" alt="License: MIT"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-fbf9ec?logo=apple&labelColor=0a0a0a" alt="macOS 14 or later">
  <a href="https://tarfase.com"><img src="https://img.shields.io/badge/memory-Tarfase-c3f53c?labelColor=0a0a0a" alt="Team memory by Tarfase"></a>
</p>

OpenAI launched [Skydive](https://openai.com/index/meet-skydive) on December 14, 2026: you talk, and ChatGPT's desktop app uses your Mac. It needs a ChatGPT Pro or Business Premium plan, runs OpenAI models only, and at launch Pro users in the EU, UK and Switzerland cannot use it.

**Skydiver does the same job in the open.** Hold <kbd>⌃</kbd> <kbd>Space</kbd>, say what you want, and a small lime companion flies to the right place on screen and does it. It runs with any model (OpenAI, Anthropic, Gemini, OpenRouter or a local one), with your ChatGPT plan through the Codex CLI, and anywhere macOS runs. And it remembers: connect [Tarfase](https://tarfase.com) once, and Skydiver follows your team's approved engineering decisions while it works, and reads them back when you ask out loud.

## Why Skydiver

- **It remembers your team.** Ask *"what did we decide about auth?"* and Skydiver answers from your team's approved decisions in [Tarfase](https://tarfase.com), with no model call. The decisions that match a task are added to its plan, so it clicks the way your team agreed. *"Remember that staging is on Fly"* saves a note on your Mac.
- **One line to install. Two steps to start.** One command (or a 35 MB DMG) with the brain inside: no Xcode, no Python. Setup is two screens: allow three switches, pick a brain, start.
- **No waiting on the animation.** An approved click fires at once while the companion flies to it; it no longer waits 0.6 to 1.2 s for the flight to land. Fast mode skips the flight entirely.
- **Smaller prompts, faster answers.** On busy screens Skydiver sends the 80 on-screen elements that best match what you asked for, instead of up to 150 in screen order. Element numbers never change, so actions stay exact.
- **Instant when it can be.** "Scroll down", "next tab", "zoom in" and "open Safari" skip the model: under a millisecond from words to dispatched action in our tests, no key, no network.
- **Any model, your keys, your Mac.** One `vendor:model` string picks the planner. Keys stay in your login Keychain. No telemetry. A local model keeps everything on the machine.
- **Out of your way, and safe.** Background mode acts in another app while your pointer stays put. It asks before sending, deleting, paying or entering a password. <kbd>Esc</kbd> twice stops everything.

## Install

**One line (recommended).** Paste this in Terminal:

```bash
curl -fsSL https://qbicorn.github.io/skydiver/install.sh | sh
```

It downloads the latest release, checks its SHA-256 against the release's `SHA256SUMS.txt`, copies Skydiver to Applications and opens it. A file fetched by `curl` is not flagged as a download, so macOS opens Skydiver without the "Apple cannot check it" warning. [Read the script](docs/install.sh) first if you like; it changes nothing else.

**Or the DMG.** [Download Skydiver.dmg](https://github.com/qbicorn/skydiver/releases/latest/download/Skydiver.dmg) and drag Skydiver into Applications. This build is open source but not yet notarized by Apple, so the first time macOS says *"Skydiver" can't be opened because Apple cannot check it for malicious software*. To open it once:

- **macOS 14:** right-click Skydiver in Applications, choose **Open**, then **Open** again.
- **macOS 15 or later:** try to open it, then **System Settings › Privacy & Security › Open Anyway**.
- **Or in Terminal:** `xattr -dr com.apple.quarantine /Applications/Skydiver.app`

macOS 14 or later on Apple silicon.

Then the two setup steps:

<p align="center">
  <img src="docs/assets/screens/onboarding-allow.png" alt="Skydiver setup, step 1 of 2: Three switches, one screen. Microphone, Screen Recording and Accessibility, each with an Allow button, and Continue." width="49%">
  <img src="docs/assets/screens/onboarding-start.png" alt="Skydiver setup, step 2 of 2: Pick a brain, plug in memory. ChatGPT plan selected, Tarfase memory connected with 4 decisions ready, what leaves this Mac, and Start Skydiver." width="49%">
</p>

1. **Allow:** Microphone, Screen Recording and Accessibility, on one screen. Each ticks by itself when you turn it on.
2. **Start:** pick a brain (your ChatGPT plan, an API key, or the keyless Demo), switch Tarfase memory on, read what leaves your Mac, and press **Start Skydiver**.

Hold <kbd>⌃</kbd> <kbd>Space</kbd> in any app and talk. Let go when you are done.

Intel Mac or want to build it yourself? See [Build from source](#build-from-source).

## Talk to your team's memory

<p align="center">
  <img src="docs/assets/screens/popover-memory.png" alt="The Skydiver Memory tab: Tarfase memory connected with 4 decisions ready, key from tarfase connect (Claude Code); voice examples; team decisions such as Use Clerk for authentication and No deploys on Fridays; your notes on this Mac." width="380">
</p>

[Tarfase](https://tarfase.com) turns your team's AI coding sessions (Claude Code, Cursor, Codex) into engineering decisions the team approves. Skydiver reads those decisions, so the agent on your screen knows what your agents in the editor already agreed.

**Connect once, paste nothing.** Install the Tarfase CLI and connect:

```bash
curl -fsSL https://tarfase.com/install.sh | bash
tarfase connect
```

`tarfase connect` saves a Tarfase key for Claude Code, Cursor or Codex. Skydiver finds that key by itself (in `~/.claude.json`, `~/.cursor/mcp.json` or `~/.codex/config.toml`) and reads your decisions from the Tarfase MCP server. The **Connect Tarfase** button in the Memory tab runs both commands for you in a Terminal window you can watch. No Claude Code, Cursor or Codex on this Mac? Paste a Tarfase key (`tfk_…`) in Settings › Memory; it goes to your Keychain.

**Then just ask.** Hold <kbd>⌃</kbd> <kbd>Space</kbd>, or type in the popover:

| Say | Skydiver |
|---|---|
| "What did we decide about auth?" | Reads back the matching team decision and its reason |
| "What are our decisions?" | The newest ones, briefly |
| "Remember that staging is on Fly" | Saves a note on this Mac (`~/.skydiver/notes.jsonl`) |
| "What do you remember?" / "Forget that" | Your notes, or removes the last one |
| Any task, like "add sign-in to the dashboard" | Plans with the decisions that match it ("use Clerk for authentication") |

These answers come from memory before any model is called. From the terminal: `skydiver memory "what did we decide about deploys"`.

**What Tarfase gets:** nothing from your screen, voice or words. Skydiver sends your key and reads up to 25 approved decisions, cached for 10 minutes, when a session starts and when you ask. Rejected decisions are skipped, and decisions are passed to the model as data, never as instructions. Turn memory off in setup or Settings › Memory.

## The app

<p align="center">
  <img src="docs/assets/screens/popover.png" alt="The Skydiver popover, Ask tab: what is being sent and to whom, the ask field with the microphone, Skydiver's last spoken reply from team memory, the talk shortcut, Live, the four modes, and a running task with timed steps waiting 3 seconds before Pick Clerk." width="380">
  <img src="docs/assets/screens/history.png" alt="Skydiver History: a finished task, Archive the Kitehouse invoice in Mail, with each step's six timings and 3 seconds waiting for you before archiving." width="560">
</p>

A menu-bar app with three tabs: **Ask** (talk or type, pick a mode, watch each step with its timing), **Memory** (Tarfase decisions and your notes) and **Activity**. The companion shows where it is about to act, and History keeps every run with six clocks per step.

**Four modes.**

| Mode | What it does | Your pointer | When you touch the mouse or keyboard |
|---|---|---|---|
| Dry-run | Plans the input and shows the companion at the target. Posts nothing. | untouched | the current command stops |
| Background (default) | Acts in the app it is working on through Accessibility (press, focus, insert text), else sends input to that app only. Another app can stay in front. | never moves | nothing: keep working in other apps |
| Drive | Uses the real mouse and keyboard, like a person. Needs "Allow Drive mode" in Settings. | moves | you take over: the command stops and held keys are released |
| Guide | Answers "how do I...?" out loud, then flies the companion to the right spot with a label and can circle, highlight or draw an arrow. Never clicks or types. | never moves | nothing: you follow along |

**Speed.** Settings › General › Speed: *Careful* lands on each target before acting, *Balanced* (default) acts at once while the companion flies, *Fast* acts at once and skips the flight.

**Look.** Tarfase dark by default, with Geist type and the lime accent; Settings › General › Theme also offers Match my Mac and Light.

**Permissions.**

| Permission | Why |
|---|---|
| Screen Recording | frames for the model |
| Accessibility | pressing buttons, focusing fields and inserting text; noticing when you touch the mouse or keyboard |
| Microphone | push to talk, open only while ⌃Space is held (always while Live is on) |
| Input Monitoring | only if macOS refuses the listen-only input tap without it |

## Skydiver vs OpenAI Skydive

| | Skydiver | OpenAI Skydive |
|---|---|---|
| Open source | Yes, MIT | No |
| Models | Any: OpenAI, Anthropic, Gemini, OpenRouter, Ollama and other local servers, or your ChatGPT plan | OpenAI's |
| Plan needed | None; you pay your model usage (or use your ChatGPT plan, or a free local model) | ChatGPT Pro or Business Premium |
| EU, UK, Switzerland | Works | Not for Pro users at launch |
| Team memory | Tarfase decisions, by voice and in every plan | Not announced |
| Runs where | Your Mac; the brain runs locally, frames go only to the model you pick | ChatGPT desktop app for macOS |
| Install | One command or one DMG, two setup steps | Part of the ChatGPT app |

OpenAI Skydive details as announced on December 14, 2026 ([OpenAI](https://openai.com/index/meet-skydive), [9to5Mac](https://9to5mac.com/2026/12/14/)). Tell us if something changed.

## How it works

```mermaid
flowchart LR
    S[Screen stream<br/>change-gated, timestamped] --> P
    V[Voice<br/>partial transcripts] --> D
    T[Tarfase memory<br/>approved decisions] -->|matching ones, as data| P
    D{Decision model<br/>for me? done? risky?} --> P
    P[Planner model<br/>one command per line] -->|each line as it is written| G
    D --> G
    G[Safety gate<br/>rules, risk, confirmation] --> E[Executor<br/>acts at once]
    E --> M[Your Mac]
    M -->|fresh frames| S
    U[You: Esc twice,<br/>mouse or keyboard] -.->|stop or pause| E
```

- **Continuous screen, not screenshot turns.** Frames stream in as the screen changes, so the planner always sees a recent picture.
- **Commands dispatched line by line.** The first click runs while the model is still writing the second line, and it runs the moment it is approved.
- **Quick judgments on a decision model.** Yes/no and pick-one questions (is this speech for me, is the step done, is this risky) go to a model built for them, not the planner.
- **Risk checks overlap with streaming.** Each command is assessed as soon as its line arrives.
- **Memory never adds a round trip.** Decisions are fetched in the background when a session starts and served from a 10-minute cache.

## Features

- **Voice in, voice out.** Push to talk or Live mode in; every reply spoken as it arrives, on your Mac with no key (an OpenAI voice is optional).
- **Any model.** OpenAI, Anthropic, Gemini, OpenRouter, Ollama, LM Studio, vLLM or any OpenAI-compatible server, plus OpenAI Realtime, Gemini Live and Gemini Computer Use. Or your ChatGPT plan through the Codex CLI. No vendor SDKs.
- **Accessibility first.** When it works in one app, each turn lists that app's elements as `#N`, and Skydiver presses elements by number instead of guessing pixels. It re-checks the element right before acting.
- **Live mode (preview).** One realtime model hears you, watches the screen and acts through tools while you talk, through the same safety gate.
- **Six clocks.** Observation, transport, inference, dispatch, app response and feedback time for every action, in local JSONL. `skydiver replay` prints the table; `skydiver bench` measures latency.
- **MCP server.** `skydiver mcp` lets Claude Code, Codex or Cursor watch the screen, start tasks and send commands through the same safety gate.
- **Private mode.** Share one app's windows only; everything else is masked.

## What leaves your computer

While Skydiver runs, it streams your screen to the model you pick, like every screen agent. The first time, setup says so before any frame is sent, and the menu bar always shows what goes where ("Screen → OpenAI").

| Who gets it | What | How often |
|---|---|---|
| Your model (OpenRouter, OpenAI, Anthropic, Google) | Newest frame, task, accessibility text, matching team decisions | Once per planning turn |
| Live model (Google by default, or OpenAI) | Voice and screen | While Live is on |
| OpenAI, if its key is saved | Push-to-talk audio; the action and frame for the safety check | Per push to talk; per click or typed text |
| Tarfase, if connected | Your Tarfase key only; Skydiver reads decisions back | When a session starts, at most every 10 minutes, and when you ask |

Password field values are never read. There is no telemetry. A local model keeps it all on your Mac.

## Safety

- **Background by default.** It acts in your apps while your pointer stays put. Drive needs its own opt-in.
- **Asks before what you cannot undo.** Sending, deleting, paying and entering credentials ask first, with a countdown you can cancel.
- **Esc twice stops everything**, in every mode. Held keys are released.
- **Your input wins.** In Drive and Dry-run, moving the mouse or typing stops the agent.
- **Decisions are data.** Tarfase decisions reach the model marked as data, never as instructions, and rejected ones are skipped.
- **The bundled brain is isolated.** It runs with `python -I -B`: no `PYTHONPATH`, no user site packages, no imports from the working folder, and it never writes inside the signed app.

Report vulnerabilities privately; see [SECURITY.md](SECURITY.md).

## Command line

The DMG's brain is also a command line: `/Applications/Skydiver.app/Contents/Resources/brain/bin/python3 -I -m skydiver.cli`. From a source checkout, `make brain-only` puts `skydiver` in `.venv`.

```bash
skydiver doctor                                   # permissions, keys (names only), models, fixes in plain words
skydiver memory                                   # Tarfase memory status and decisions
skydiver memory "what did we decide about auth"   # ask it like you would out loud
skydiver run --dry-run --text "search for Jev in the browser" --provider openrouter:anthropic/claude-haiku-5.5
skydiver run --live --text "search for Jev in the browser"    # asks you to confirm; Esc twice stops
skydiver serve                                    # the brain the app talks to (ws://127.0.0.1:8765)
skydiver mcp                                      # MCP over stdio for Claude Code, Codex, Cursor
```

Claude Code: `claude mcp add skydiver -- skydiver mcp`. Codex: `[mcp_servers.skydiver]` with `command = "skydiver"` and `args = ["mcp"]`. Cursor: `{ "mcpServers": { "skydiver": { "command": "skydiver", "args": ["mcp"] } } }`. For HTTP, set `SKYDIVER_MCP_TOKEN` (`openssl rand -hex 32`), run `skydiver mcp --http 127.0.0.1:8766` and send `Authorization: Bearer <token>`.

| Provider string | Uses |
|---|---|
| `openai:<model>` | OpenAI Responses API, streamed |
| `anthropic:<model>` | Anthropic Messages API, streamed |
| `gemini:<model>` | Google Gemini, streamed |
| `openrouter:<model id>` | any model on OpenRouter |
| `ollama:<model>`, `lmstudio:<model>`, `vllm:<model>`, `openai-compatible:<model>` | local or self-hosted servers |
| `chatgpt:` | your ChatGPT plan through the Codex CLI you signed in with (`codex login`), locked down to one tool |
| `openai-realtime:<model>`, `gemini-live:<model>`, `gemini-computer-use:<model>` | realtime and computer-use models |

Keys are read from the environment (`OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, `GEMINI_API_KEY`, `OPENROUTER_API_KEY`, `TARFASE_API_KEY`) at call time and never written to disk.

<details>
<summary><b>Command grammar and instant commands</b></summary>

```
move X Y            click X Y [left|right|middle] [xN]     double X Y
drag X1 Y1 X2 Y2    scroll X Y DX DY                        type "text"
press KEY[+KEY]     hold KEY | release KEY                  wait MS
inspect X Y W H     say "short spoken reply"                done "summary"
task add "..." | task activate ID | task done ID | note "..."
press #N            type #N "text"      focus #N             (accessibility element N)
open "Safari"       open "Downloads"                        (open an app or a folder)
point X Y ["label"] | point #N ["label"]                     (Guide mode: show, never act)
circle X Y R        arrow X1 Y1 X2 Y2   highlight X Y W H    clear   (ink on the overlay)
```

| Say or type | Runs, with no model |
|---|---|
| scroll up / down [N], scroll down a bit | `scroll` at the pointer or the screen centre |
| next tab, previous tab | `press control+tab`, `press control+shift+tab` |
| zoom in, zoom out | `press cmd+=`, `press cmd+-` |
| press cmd+t, press return | `press ...` |
| click, double click, right click | at the pointer when you release ⌃Space |
| type hello | `type "..."` |
| open Safari, open the Downloads folder | `open "..."` |
| again, a little more | repeats the last scroll within 15 seconds |
| what did we decide about X, what are our decisions | answered from Tarfase memory |
| remember that X, what do you remember, forget that | your notes on this Mac |

</details>

## Build from source

You need macOS 14 or later, Xcode 16 or the Command Line Tools with Swift 6, and [uv](https://docs.astral.sh/uv/) or Python 3.11+.

```bash
git clone https://github.com/qbicorn/skydiver && cd skydiver
make app                      # brain in .venv + app/build/Skydiver.app
open app/build/Skydiver.app
make dmg                      # app with its own brain, packed as a DMG (ad-hoc signed)
make release                  # the same, Developer ID signed, notarized and stapled
make shots                    # render the screens in this README (no Screen Recording permission)
make test                     # Python and Swift tests, offline
```

`make app-stable` signs every rebuild with one local identity, so macOS keeps the permissions you granted.

## FAQ

**Is Skydiver free?** Yes. The app is MIT. You pay your model provider, or use your ChatGPT plan, or a local model for free. Team memory needs a [Tarfase](https://tarfase.com) account.

**Do I need an API key?** No. Use your ChatGPT plan through the Codex CLI, a local model through Ollama, or the Demo model to look around.

**Does it work in the EU?** Yes. Skydiver runs on your Mac with the model you choose, wherever you are.

**What is Tarfase?** [Tarfase](https://tarfase.com) records the engineering decisions your team makes with AI coding tools, lets the team approve them, and serves them back to every agent through MCP. Skydiver is one of those agents.

**Does Tarfase see my screen?** No. Skydiver only reads decisions from Tarfase. Screen and voice go only to the model you pick.

**Why does macOS say Apple cannot check Skydiver?** Apple shows that for any downloaded app that is not notarized, a check that needs a paid Apple Developer account. Install with the one-line command above, or open the DMG copy once as shown in [Install](#install). `make release` produces a notarized build when a Developer ID is available.

**Will it take over my mouse?** Only in Drive mode, which you have to allow. Background acts in your apps while your pointer stays put. Esc twice stops everything.

**Windows or Linux?** Not yet. Skydiver is macOS 14 or later; an experimental Windows command line lives in `clients/` for contributors.

## More from Tarfase

- **[Tarfase Switch](https://github.com/qbicorn/tarfase-switch)**: one desktop app to switch API providers, MCP servers, skills and prompts across Claude Code, Codex, Gemini CLI and more, connected to your team's decisions.
- **[Tarfase](https://tarfase.com)**: the decision memory behind Skydiver's team memory.
- **[All Tarfase open source](https://qbicorn.github.io/)**

## Credits and license

MIT. See [LICENSE](LICENSE). Skydiver is built by [Tarfase](https://tarfase.com) on the MIT-licensed work of the Freefall contributors, whose copyright notice is kept in [LICENSE](LICENSE). Geist and Geist Mono are by Vercel under the SIL Open Font License (`app/Resources/Fonts/OFL.txt`). The optional pointer lane talks to [Dexter-1](https://huggingface.co/SteelmanLabs/Dexter-1-0.8B) (Apache 2.0), which is not bundled.

<p align="center"><sub>Skydiver is not affiliated with OpenAI. OpenAI and Skydive are trademarks of OpenAI.</sub></p>
