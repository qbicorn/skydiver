"""Tarfase memory for Skydiver: team decisions you can ask about by voice.

Two parts, both local-first and never in the way of a click:

- `tarfase.TarfaseMemory` reads the team's approved decisions from the
  Tarfase MCP server (https://mcp.tarfase.com/mcp, tool get_tarfase_context)
  and keeps them in memory for a few minutes. The planner gets only the few
  decisions that match the request, so prompts stay small and fast.
- `intents.match` answers memory questions ("what did we decide about
  auth?", "remember that we deploy on Fridays") without any model call.

Notes you ask Skydiver to remember stay on this Mac (notes.jsonl in the
data directory). Tarfase itself is read-only from here.
"""
from .tarfase import Decision, TarfaseMemory, find_key, get_memory  # noqa: F401
