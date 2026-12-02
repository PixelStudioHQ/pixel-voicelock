# Changelog

## 1.0.1 (2026-12-02)

- New official Discord invite: https://discord.gg/H56VkFnpqe (in the licence, README, every file header and the server start line).

## 1.0.0 (2026-12-01)

First public release.

- Two modes: lock voice when the player is downed (`on_downed`) or only when they are dead (`on_dead`).
- Choose which channels to block (nearby voice, radio, or both), with per-job overrides.
- Players can still hear others; each kind of hearing can be turned off.
- The server decides who is locked. When both channels are blocked, the player is also muted on the voice server.
- Push-to-talk is turned off while locked, so the mic doesn't open and the lips don't move.
- Revive gives back exactly what the player had: mic mode, radio channel and volumes are never touched.
- Re-syncs after a reconnect or a restart of the resource.
- Small badge next to the minimap that pulses when a locked player tries to talk, and never takes keyboard focus.
- English and Arabic, with right-to-left support.
