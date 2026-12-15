"""Memory by voice, matched before any model call (like instant commands).

    what did we decide about <topic>      -> team decisions on <topic>, spoken
    what's our decision on <topic>        -> same
    remind me what we decided about <t>   -> same
    tarfase, <question> | ask tarfase <q> -> same
    what are our decisions                -> the latest few, spoken
    remember (that) <note>                -> saved on this Mac, used in later tasks
    what do you remember                  -> your saved notes, spoken
    forget that                           -> removes the last note

Answers become `say` lines, so they are spoken and shown exactly like a
model's reply, in every mode (Guide included). No model, no screen frame.
"""
from __future__ import annotations

import json
import re
import time
from dataclasses import dataclass
from pathlib import Path

from .tarfase import TarfaseMemory

_POLITE = re.compile(r"^(?:(?:hey|ok|okay)\s+)?(?:skydiver[,\s]+)?(?:please\s+|can you\s+|could you\s+)?", re.I)
_ASK = [
    re.compile(r"^(?:what|which)\s+(?:did|have|has)\s+(?:we|i|the\s+team|my\s+team|our\s+team)\s+(?:decide|decided|agree|agreed|choose|chosen|chose|pick|picked|settle|settled)(?:\s+on)?\s+(?:about|on|for|regarding)\s+(?P<topic>.+)$", re.I),
    re.compile(r"^(?:what(?:'s|\s+is|\s+are|\s+was|\s+were))\s+(?:our|the\s+team'?s|my\s+team'?s|my)\s+(?:team\s+)?(?:decision|decisions|rule|rules|convention|conventions|standard|standards|policy)\s+(?:about|on|for|regarding)\s+(?P<topic>.+)$", re.I),
    re.compile(r"^(?:remind\s+me|tell\s+me)\s+(?:what|how)\s+(?:we|the\s+team)\s+(?:decided|agreed|chose|do|handle)\s+(?:about|on|for|with)?\s*(?P<topic>.+)$", re.I),
    re.compile(r"^(?:did\s+(?:we|the\s+team)\s+(?:decide|agree)\s+(?:anything\s+)?(?:about|on))\s+(?P<topic>.+)$", re.I),
    re.compile(r"^(?:ask\s+tarfase|tarfase)[,:\s]+(?P<topic>.+)$", re.I),
]
_LIST = re.compile(r"^(?:what\s+are|list|show(?:\s+me)?|read)\s+(?:our|the\s+team'?s|my\s+team'?s|my|the)\s+(?:latest\s+|recent\s+)?(?:team\s+)?decisions$", re.I)
_REMEMBER = re.compile(r"^(?:remember|note|keep\s+in\s+mind|save\s+a\s+note)(?:\s+that)?[,:\s]+(?P<note>.{3,280})$", re.I)
_RECALL = re.compile(r"^(?:what\s+do\s+you\s+remember|what\s+are\s+my\s+notes|list\s+(?:my\s+)?notes|read\s+(?:my\s+)?notes)$", re.I)
_FORGET = re.compile(r"^forget\s+(?:that|the\s+last\s+(?:one|note))$", re.I)


@dataclass(frozen=True)
class MemoryIntent:
    kind: str  # ask | list | remember | recall | forget
    text: str = ""


def _clean(text: str) -> str:
    s = " ".join(text.strip().replace("’", "'").split())
    s = _POLITE.sub("", s)
    return s.rstrip(" ?.!").strip()


def match(text: str) -> MemoryIntent | None:
    s = _clean(text)
    if not s:
        return None
    for rx in _ASK:
        m = rx.match(s)
        if m:
            return MemoryIntent("ask", m.group("topic").strip(" ?.!"))
    if _LIST.match(s):
        return MemoryIntent("list")
    m = _REMEMBER.match(s)
    if m:
        return MemoryIntent("remember", m.group("note").strip())
    if _RECALL.match(s):
        return MemoryIntent("recall")
    if _FORGET.match(s):
        return MemoryIntent("forget")
    return None


class Notes:
    """Notes the user asked Skydiver to remember. One JSON object per line."""

    def __init__(self, path: Path, limit: int = 200):
        self.path = Path(path)
        self.limit = limit

    def all(self) -> list[str]:
        try:
            lines = self.path.read_text(encoding="utf-8").splitlines()
        except OSError:
            return []
        out = []
        for line in lines:
            try:
                note = json.loads(line).get("note")
            except ValueError:
                continue
            if isinstance(note, str) and note.strip():
                out.append(note.strip())
        return out[-self.limit:]

    def add(self, note: str) -> None:
        self.path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        with self.path.open("a", encoding="utf-8") as fh:
            fh.write(json.dumps({"note": note[:280], "at": round(time.time())}) + "\n")
        self.path.chmod(0o600)

    def forget_last(self) -> str | None:
        notes = self.all()
        if not notes:
            return None
        last = notes.pop()
        self.path.write_text("".join(json.dumps({"note": n}) + "\n" for n in notes), encoding="utf-8")
        return last

    def relevant(self, request: str, n: int = 3) -> list[str]:
        from .tarfase import words

        want = words(request)
        notes = self.all()
        hits = [(len(want & words(x)), -i, x) for i, x in enumerate(notes)]
        hits = [h for h in hits if h[0] > 0]
        hits.sort(reverse=True)
        return [x for _, _, x in hits[:n]]


_OFF = "Tarfase memory is off. Turn it on in Skydiver, Memory."
_NO_KEY = "Tarfase memory isn't connected yet. Open Skydiver, Memory, and connect it: it takes one click if you ran tarfase connect."


async def answer(intent: MemoryIntent, memory: TarfaseMemory, notes: Notes) -> str:
    """What Skydiver says back. Short: it is read aloud."""
    if intent.kind == "remember":
        notes.add(intent.text)
        return "Got it. I'll remember that on this Mac."
    if intent.kind == "recall":
        saved = notes.all()
        if not saved:
            return "You haven't asked me to remember anything yet. Say: remember that, and the note."
        tail = saved[-3:]
        return "You asked me to remember: " + "; ".join(tail) + "."
    if intent.kind == "forget":
        gone = notes.forget_last()
        return f"Forgotten: {gone}." if gone else "There was nothing to forget."
    await memory.refresh()
    if memory.status == "off":
        return _OFF
    if memory.status == "no-key":
        return _NO_KEY
    if memory.status == "error":
        return memory.note or "I couldn't reach Tarfase memory right now."
    if intent.kind == "list":
        team = [d for d in memory.decisions if d.team] or memory.decisions
        if not team:
            return "Tarfase has no decisions for your team yet. They appear after your team reviews sessions at app.tarfase.com."
        return "Your latest team decisions: " + "; ".join(d.title.rstrip(".") for d in team[:3]) + "."
    picked = memory.relevant(intent.text, n=2)
    local = notes.relevant(intent.text, n=1)
    if not picked and not local:
        return f"I didn't find a team decision about {intent.text} in Tarfase."
    parts = []
    if picked:
        lead = "Your team decided: " if picked[0].team else "Your latest decision: "
        parts.append(lead + picked[0].spoken())
        if len(picked) > 1:
            parts.append("Also: " + picked[1].title.rstrip(".") + ".")
    if local:
        parts.append(f"Your note: {local[0]}.")
    return " ".join(parts)
