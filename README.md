<p align="center">
  <img src="docs/cover.png" alt="Pixel Voicelock" width="100%">
</p>

# Pixel Voicelock

When a player goes down or dies, they can't talk. Free FiveM resource by **Pixel Studio** for QBCore, pma-voice and qb-ambulancejob.

The usual way around this, a mute command or an emote, doesn't stop anyone talking on the radio while they are bleeding out. Voicelock reads the death state on the server, blocks nearby voice and radio, and gives everything back exactly as it was when the player is revived.

## Features

- **Two modes.**
  - `on_downed`: voice locks as soon as the player is downed and stays locked if they die.
  - `on_dead`: downed players can still call for help, and the lock starts when they die.
- **Pick the channels.** Block nearby voice, radio, or both. Per-job overrides let downed police keep their radio, for example.
- **They still hear you.** A locked player still hears everyone around them and on the radio. You can turn each kind of hearing off.
- **Hard to get around.** The server decides who is locked. With both channels blocked, the player is also muted on the voice server, so a modded client can't talk through it.
- **Mic stays shut.** Push-to-talk does nothing while locked: no open mic and no moving lips.
- **Clean revive.** The mic mode, radio channel and volumes are never touched, so revive leaves them as they were.
- **No blinking.** qb-ambulancejob clears "downed" a moment before it sets "dead". A short grace period keeps the lock from switching off in between.
- **Survives reconnects and restarts.** Reconnecting while dead, or restarting the resource, puts the lock back on its own.
- **Small HUD.**
  - A round badge next to the minimap that follows the safezone.
  - It pulses when a locked player tries to talk.
  - It never takes keyboard focus.
  - You can add a line of text if you want it.
- **Light.** It runs no loops while the player is alive. While locked, it runs one frame loop for push-to-talk and one 100 ms check.
- **Everything in config.** Mode, channels, colours, position, size, timings, permissions, commands, event names and the state bag name.
- **English and Arabic** (right-to-left). Add your own language in `locales/`.

## Requirements

- [qb-core](https://github.com/qbcore-framework/qb-core)
- [pma-voice](https://github.com/AvarianKnight/pma-voice)
- [qb-ambulancejob](https://github.com/qbcore-framework/qb-ambulancejob), or any death script through the export below

## Install

1. Download the latest release and put the `pixel-voicelock` folder in your `resources`.
2. Add it to `server.cfg` after qb-core, pma-voice and your ambulance job:
   ```cfg
   ensure pixel-voicelock
   ```
3. Open `config.lua` and set `Config.Mode` and `Config.Locale`.

That's it. There is nothing to add to your database and no items to create.

## Config

| Option | What it does |
|---|---|
| `Config.Mode` | `'on_downed'` or `'on_dead'` |
| `Config.Channels` | `proximity` / `radio`. `true` means blocked while locked. |
| `Config.JobOverrides` | Per-job channel changes, e.g. `police = { radio = false }` |
| `Config.Hearing` | Whether a locked player still hears `proximity`, `radio` and `phone` |
| `Config.Enforcement.serverMute` | Also mute on the voice server when both channels are blocked |
| `Config.Enforcement.unlockGraceMs` | Delay before unlocking. This stops the downed-to-dead blink. |
| `Config.Hud` | Position (`anchor`, `side`, `offset`), `size`, `colors`, `showText`, timings |
| `Config.Permissions` | `bypass` (never locked) and `admin` (commands), by ACE, QBCore permission or job |
| `Config.Names` | Event, callback and state bag names, if they clash with something |

Full comments are in `config.lua`.

## Other death scripts

Set `Config.Integration.provider = 'custom'`, then tell Voicelock about the state from your server code:

```lua
exports['pixel-voicelock']:SetDeathState(source, 'downed') -- 'alive', 'downed' or 'dead'
```

With the default provider, you can still push a state. The more serious of the two wins.

## For developers

```lua
-- server
exports['pixel-voicelock']:IsLocked(source)   -- true / false
exports['pixel-voicelock']:GetState(source)   -- { locked, state, proximity, radio, muted }

-- client
exports['pixel-voicelock']:IsLocked()
exports['pixel-voicelock']:GetState()
```

| Event | Side | Arguments |
|---|---|---|
| `pixel-voicelock:changed` | server | `src, locked, state` |
| `pixel-voicelock:changed` | client | `locked, state` |
| `pixel-voicelock:client:attempt` | client | `state`. Fired when a locked player tries to talk. |

A QBCore callback, `pixel-voicelock:server:getState`, returns the same table as `GetState`.

## Commands

You need the ACE `pixelvoicelock.admin` or the QBCore `admin` or `god` permission.

| Command | |
|---|---|
| `/voicelock [id]` | Shows a player's lock state |
| `/voicelockresync [id]` | Reads the state again and re-applies it |

```cfg
add_ace group.admin pixelvoicelock.admin allow
```

## Good to know

- With pma-voice, a phone call uses the same voice targets as nearby voice, so blocking nearby voice also blocks talking on a call.
- Players using voice activation (open mic) instead of push-to-talk may still see their own lips move, but nobody hears them because the server mute stops the sound.

## Support

Questions or bugs: open a ticket on the [Pixel Studio Discord](https://discord.gg/R8vTax6Xdv), or an issue here.

More from Pixel Studio: [pxdev.tebex.io](https://pxdev.tebex.io)

## Licence

Free to use and change on your own servers. Don't sell it or re-upload it. See [LICENSE](LICENSE).

© 2026 Pixel Studio
