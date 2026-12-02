--[[
    pixel-voicelock
    Copyright (c) 2026 Pixel Studio. All rights reserved.
    Free to use on your own servers. See LICENSE.
    Discord: https://discord.gg/H56VkFnpqe
]]

Config = {}

-- When does the voice lock kick in?
--   'on_downed'  as soon as the player is downed (last stand), and it stays locked if they die
--   'on_dead'    downed players can still talk, the lock starts once they are dead
Config.Mode = 'on_downed'

Config.Locale = 'en'    -- 'en' or 'ar', add your own in locales/
Config.Debug = false

-- What a locked player can't use. true = blocked.
-- pma-voice sends phone calls through the same targets as nearby voice,
-- so blocking proximity also blocks talking on a call.
Config.Channels = {
    proximity = true,
    radio = true,
}

-- Change the channels for certain jobs. Only the keys you write are changed.
Config.JobOverrides = {
    -- police = { radio = false },   -- a downed cop can still call for backup
}

-- Can a locked player still hear others? true = yes.
Config.Hearing = {
    proximity = true,
    radio = true,
    phone = true,
}

Config.Enforcement = {
    -- If both proximity and radio are blocked, the player is also muted on the
    -- voice server, so a modded client can't get around the lock.
    -- If an admin muted the player first, we leave that mute alone.
    serverMute = true,

    -- qb-ambulancejob clears "downed" a moment before it sets "dead".
    -- We wait this long before unlocking so the lock doesn't blink off in between.
    unlockGraceMs = 1200,

    -- Re-check everyone every X ms in case an update was missed. 0 = off.
    reconcileMs = 10000,
}

Config.Integration = {
    -- 'qb-ambulancejob'  reads the QBCore metadata below
    -- 'custom'           only listens to exports['pixel-voicelock']:SetDeathState(src, state)
    provider = 'qb-ambulancejob',

    metadata = {
        downed = 'inlaststand',
        dead = 'isdead',
    },

    playerUpdatedEvents = {
        'QBCore:Server:OnPlayerUpdated',    -- newer qb-core: (source, key, value)
        'QBCore:Player:SetPlayerData',       -- classic qb-core: (PlayerData)
    },
    playerLoadedEvent = 'QBCore:Server:PlayerLoaded',
    playerUnloadedEvent = 'QBCore:Server:OnPlayerUnload',
}

Config.Voice = {
    resource = 'pma-voice',
    voiceTarget = 1,                    -- same as voiceTarget in pma-voice/shared.lua
    proximityStateKey = 'disableProximity',
    radioStateKey = 'isDead',           -- pma-voice blocks radio talk while this is true
    radioCommand = '+radiotalk',
    pushToTalkControl = 249,
}

Config.Hud = {
    enabled = true,

    -- 'minimap' sits next to the minimap and follows the safezone
    -- 'screen'  uses the custom position (percent of the screen)
    anchor = 'minimap',
    side = 'right',                     -- 'right', 'left' or 'top' of the minimap
    offset = { x = 8, y = 0 },          -- pixels at 1080p, scales with resolution
    custom = { left = 1.5, bottom = 26.0 },

    size = 34,                          -- badge size in pixels at 1080p
    scale = 1.0,

    -- a short line of text next to the badge, off by default to keep it small
    showText = false,
    textDurationMs = 3500,
    attemptTextDurationMs = 2000,

    hideInPauseMenu = true,
    hideWhenRadarHidden = false,

    colors = {
        background = 'rgba(10, 12, 16, 0.62)',
        ring = '#ff4d5a',
        icon = '#ff4d5a',
        text = '#f2f4f7',
        subtext = 'rgba(242, 244, 247, 0.62)',
        pulse = 'rgba(255, 77, 90, 0.5)',
    },
}

-- the badge pulses when a locked player tries to talk
Config.Pulse = {
    enabled = true,
    checkIntervalMs = 100,
    cooldownMs = 600,
}

-- A player is in a group if any check passes.
Config.Permissions = {
    bypass = {                          -- never locked
        ace = 'pixelvoicelock.bypass',
        qbPermissions = {},
        jobs = {},
    },
    admin = {                           -- can use the commands below
        ace = 'pixelvoicelock.admin',
        qbPermissions = { 'admin', 'god' },
        jobs = {},
    },
}

Config.Commands = {
    status = 'voicelock',               -- /voicelock [id]
    resync = 'voicelockresync',         -- /voicelockresync [id]
}

-- Rename these only if they clash with another resource.
Config.Names = {
    stateBag = 'pxVoiceLock',
    requestSyncEvent = 'pixel-voicelock:server:requestSync',
    syncEvent = 'pixel-voicelock:client:sync',
    attemptEvent = 'pixel-voicelock:client:attempt',
    changedEvent = 'pixel-voicelock:changed',
    stateCallback = 'pixel-voicelock:server:getState',
}
