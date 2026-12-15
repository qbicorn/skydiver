"""Tarfase memory: key discovery, parsing, ranking, voice intents. Offline."""
import asyncio
import json

from skydiver.memory import intents
from skydiver.memory.tarfase import Decision, TarfaseMemory, find_key, parse_context

SAMPLE = {
    "team_decisions": [
        {"title": "Use Clerk for authentication", "choice": "All new apps sign in with Clerk", "rationale": "SSO for enterprise customers", "workspace_name": "web"},
        {"title": "Deploy on Tuesdays and Thursdays", "choice": "No Friday deploys", "rationale": "Weekend on-call is thin"},
    ],
    "decisions": [
        {"title": "Use pnpm, not npm", "rationale": "Faster installs", "review_status": "accepted"},
        {"title": "Rejected idea", "review_status": "rejected"},
        {"title": "Use Clerk for authentication"},  # duplicate of a team decision
    ],
    "team_note": "",
}


def memory_with(data):
    async def fetch(url, key):
        return data
    return TarfaseMemory(mode="auto", fetcher=fetch)


def test_parse_keeps_team_first_and_drops_rejected_and_duplicates():
    found, meta = parse_context(SAMPLE)
    assert [d.title for d in found] == ["Use Clerk for authentication", "Deploy on Tuesdays and Thursdays", "Use pnpm, not npm"]
    assert found[0].team and not found[2].team
    assert parse_context("nope") == ([], {})


def test_find_key_order(tmp_path):
    key = "tfk_" + "a" * 32
    (tmp_path / ".cursor").mkdir()
    (tmp_path / ".cursor" / "mcp.json").write_text(json.dumps({"mcpServers": {"tarfase": {"url": "x", "headers": {"Authorization": f"Bearer {key}"}}}}))
    assert find_key("auto", home=tmp_path, env={}) == (key, "tarfase connect (Cursor)")
    assert find_key("key", home=tmp_path, env={}) == (None, "none")
    assert find_key("off", home=tmp_path, env={"TARFASE_API_KEY": key}) == (None, "off")
    other = "tfk_" + "b" * 32
    assert find_key("auto", home=tmp_path, env={"TARFASE_API_KEY": other}) == (other, "Skydiver")


def test_find_key_codex_and_claude_projects(tmp_path):
    key = "tfk_" + "c" * 30
    (tmp_path / ".codex").mkdir()
    (tmp_path / ".codex" / "config.toml").write_text(
        f'[other]\nx = 1\n\n[mcp_servers.tarfase]\nurl = "https://mcp.tarfase.com/mcp"\nhttp_headers = {{ Authorization = "Bearer {key}" }}\n')
    assert find_key("auto", home=tmp_path, env={})[0] == key
    nested = {"projects": {"/a": {"mcpServers": {"tarfase": {"headers": {"Authorization": f"Bearer {key}"}}}}}}
    (tmp_path / ".claude.json").write_text(json.dumps(nested))
    assert find_key("auto", home=tmp_path, env={}) == (key, "tarfase connect (Claude Code)")


def test_relevant_ranks_by_request_and_stays_empty_without_overlap(monkeypatch):
    monkeypatch.setenv("TARFASE_API_KEY", "tfk_" + "d" * 20)
    m = memory_with(SAMPLE)
    asyncio.run(m.refresh())
    assert m.status == "ready"
    assert m.relevant("set up authentication for the signup page")[0].title.startswith("Use Clerk")
    assert m.relevant("deployment on friday")[0].title.startswith("Deploy")
    assert m.prompt_block("open Safari") == ""
    block = m.prompt_block("add auth to the app")
    assert block.startswith("Team decisions from Tarfase") and "Clerk" in block and len(block) <= 900


def test_intents():
    assert intents.match("What did we decide about auth?") == intents.MemoryIntent("ask", "auth")
    assert intents.match("hey skydiver, what's our decision on deploys").kind == "ask"
    assert intents.match("remember that staging is on Fly").text == "staging is on Fly"
    assert intents.match("what are our decisions").kind == "list"
    for t in ("scroll down", "open Safari", "click", "what did you do", "type hello"):
        assert intents.match(t) is None


def test_answers(tmp_path, monkeypatch):
    monkeypatch.setenv("TARFASE_API_KEY", "tfk_" + "e" * 20)
    notes = intents.Notes(tmp_path / "notes.jsonl")
    m = memory_with(SAMPLE)
    said = asyncio.run(intents.answer(intents.MemoryIntent("ask", "authentication"), m, notes))
    assert said.startswith("Your team decided: Use Clerk for authentication")
    assert "didn't find" in asyncio.run(intents.answer(intents.MemoryIntent("ask", "kubernetes"), m, notes))
    asyncio.run(intents.answer(intents.MemoryIntent("remember", "staging lives on Fly"), m, notes))
    assert notes.all() == ["staging lives on Fly"]
    assert "staging lives on Fly" in asyncio.run(intents.answer(intents.MemoryIntent("recall"), m, notes))
    assert asyncio.run(intents.answer(intents.MemoryIntent("forget"), m, notes)).startswith("Forgotten")
    assert notes.all() == []


def test_answer_without_key_says_how_to_connect(tmp_path, monkeypatch):
    monkeypatch.delenv("TARFASE_API_KEY", raising=False)
    m = TarfaseMemory(mode="key")
    said = asyncio.run(intents.answer(intents.MemoryIntent("ask", "auth"), m, intents.Notes(tmp_path / "n")))
    assert "isn't connected" in said


def test_errors_never_leak_the_key(monkeypatch):
    key = "tfk_" + "f" * 20
    monkeypatch.setenv("TARFASE_API_KEY", key)

    async def boom(url, k):
        raise RuntimeError(f"401 Unauthorized for {k}")
    m = TarfaseMemory(fetcher=boom)
    asyncio.run(m.refresh())
    assert m.status == "error" and key not in m.note and "401" in m.note


def test_rejects_non_https_url(monkeypatch):
    monkeypatch.setenv("TARFASE_API_KEY", "tfk_" + "g" * 20)
    m = TarfaseMemory(url="http://evil.example/mcp", fetcher=lambda u, k: None)
    asyncio.run(m.refresh())
    assert m.status == "error"


def test_decision_spoken():
    d = Decision("Use Clerk for authentication", "All new apps sign in with Clerk", "SSO for enterprise customers")
    assert d.spoken() == "Use Clerk for authentication. All new apps sign in with Clerk, because SSO for enterprise customers."
    assert Decision("No Friday deploys", rationale="Weekend on-call is thin").spoken().endswith("because weekend on-call is thin.")
