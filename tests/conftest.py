"""Shared test setup."""
import pytest

import skydiver.memory.tarfase as tarfase


@pytest.fixture(autouse=True)
def no_real_tarfase(monkeypatch):
    """Tests never read the developer's own Tarfase key (in ~/.claude.json,
    ~/.cursor or ~/.codex) and never call Tarfase: memory is off unless a test
    builds its own TarfaseMemory with a fake fetcher."""
    monkeypatch.setenv("SKYDIVER_TARFASE", "off")
    monkeypatch.delenv("TARFASE_API_KEY", raising=False)
    tarfase._MEMORY = None
    yield
    tarfase._MEMORY = None
