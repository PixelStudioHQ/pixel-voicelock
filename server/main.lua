-- pixel-voicelock | Copyright (c) 2026 Pixel Studio | discord.gg/H56VkFnpqe
-- The server decides who is locked. Clients only follow what it says.

local QBCore = exports['qb-core']:GetCoreObject()
local names = Config.Names
local metaKeys = Config.Integration.metadata

local players = {}      -- [src] = { payload, job, metaState, weMuted, pendingUnlock }
local pushed = {}       -- [src] = state set by another resource through SetDeathState
local lastSync = {}     -- [src] = time of the last sync request

local function debugPrint(...)
    if Config.Debug then print('[pixel-voicelock]', ...) end
end

-- some qb-core builds export GetPlayer, older ones only have it on the core object
local hasGetPlayerExport = nil

local function getPlayerData(src)
    if hasGetPlayerExport ~= false then
        local ok, player = pcall(function() return exports['qb-core']:GetPlayer(src) end)
        hasGetPlayerExport = ok
        if ok then return player and player.PlayerData end
    end

    local player = QBCore.Functions.GetPlayer(src)
    return player and player.PlayerData
end

local function stateFromMetadata(meta)
    if type(meta) ~= 'table' then return 'alive' end
    return PxLogic.stateFromFlags(meta[metaKeys.downed], meta[metaKeys.dead])
end

local function getEntry(src)
    if not players[src] then players[src] = {} end
    return players[src]
end

local function unlockedPayload()
    return { locked = false, state = 'alive', proximity = false, radio = false, muted = false }
end

-- permissions --------------------------------------------------------------

local function isInGroup(src, groupName, job)
    if src == 0 then return groupName == 'admin' end

    local group = Config.Permissions[groupName]
    if not group then return false end

    if group.ace and group.ace ~= '' and IsPlayerAceAllowed(src, group.ace) then
        return true
    end

    for _, permission in ipairs(group.qbPermissions or {}) do
        local ok, allowed = pcall(QBCore.Functions.HasPermission, src, permission)
        if ok and allowed then return true end
    end

    if group.jobs and #group.jobs > 0 then
        if not job then
            local data = getPlayerData(src)
            job = data and data.job and data.job.name
        end
        for _, name in ipairs(group.jobs) do
            if name == job then return true end
        end
    end

    return false
end

-- applying the lock --------------------------------------------------------

local function updateServerMute(src, entry, payload)
    local wantMute = Config.Enforcement.serverMute
        and payload.locked and payload.proximity and payload.radio

    if wantMute then
        if not entry.weMuted then
            -- an admin mute that was already there is not ours to manage
            if not MumbleIsPlayerMuted(src) then
                MumbleSetPlayerMuted(src, true)
                entry.weMuted = true
            end
        elseif not MumbleIsPlayerMuted(src) then
            -- someone lifted our mute while the player is still locked
            MumbleSetPlayerMuted(src, true)
        end
    elseif entry.weMuted then
        MumbleSetPlayerMuted(src, false)
        entry.weMuted = false
    end

    payload.muted = entry.weMuted == true
end

local function commit(src, entry, payload, forceSend)
    updateServerMute(src, entry, payload)

    if not forceSend and PxLogic.same(entry.payload, payload) then return end

    local wasLocked = entry.payload and entry.payload.locked
    entry.payload = payload

    Player(src).state:set(names.stateBag, payload, true)
    TriggerClientEvent(names.syncEvent, src, payload)

    if wasLocked ~= payload.locked then
        TriggerEvent(names.changedEvent, src, payload.locked, payload.state)
    end

    debugPrint(('%s: %s locked=%s proximity=%s radio=%s muted=%s'):format(
        src, payload.state, tostring(payload.locked), tostring(payload.proximity),
        tostring(payload.radio), tostring(payload.muted)))
end

local function evaluate(src, skipGrace, forceSend)
    local entry = players[src]
    if not entry then return end

    local state = 'alive'
    if Config.Integration.provider ~= 'custom' then
        state = entry.metaState or 'alive'
    end
    state = PxLogic.worst(state, pushed[src])

    local bypass = isInGroup(src, 'bypass', entry.job)
    local payload = PxLogic.build(PxLogic.mode(), state, entry.job, bypass)

    local isLocked = entry.payload and entry.payload.locked
    if isLocked and not payload.locked and not skipGrace then
        if entry.pendingUnlock then return end

        local token = {}
        entry.pendingUnlock = token
        SetTimeout(Config.Enforcement.unlockGraceMs or 0, function()
            if players[src] == entry and entry.pendingUnlock == token then
                entry.pendingUnlock = nil
                evaluate(src, true)
            end
        end)
        return
    end

    entry.pendingUnlock = nil
    commit(src, entry, payload, forceSend)
end

local function refresh(src, skipGrace, forceSend)
    local data = getPlayerData(src)
    if not data then return false end

    local entry = getEntry(src)
    entry.metaState = stateFromMetadata(data.metadata)
    entry.job = data.job and data.job.name or entry.job
    evaluate(src, skipGrace, forceSend)
    return true
end

local function release(src)
    local entry = players[src]
    if entry and entry.weMuted then
        MumbleSetPlayerMuted(src, false)
    end

    players[src] = nil
    pushed[src] = nil

    if GetPlayerName(src) then
        local payload = unlockedPayload()
        Player(src).state:set(names.stateBag, payload, true)
        TriggerClientEvent(names.syncEvent, src, payload)
    end
end

-- qb-core events -----------------------------------------------------------

local function onMetadata(src, meta)
    if not players[src] then
        refresh(src)
        return
    end
    players[src].metaState = stateFromMetadata(meta)
    evaluate(src)
end

for _, eventName in ipairs(Config.Integration.playerUpdatedEvents or {}) do
    if eventName == 'QBCore:Player:SetPlayerData' then
        AddEventHandler(eventName, function(data)
            if type(data) ~= 'table' or not data.source then return end
            local entry = getEntry(data.source)
            entry.job = data.job and data.job.name or entry.job
            onMetadata(data.source, data.metadata)
        end)
    else
        AddEventHandler(eventName, function(src, key, value)
            src = tonumber(src)
            if not src then return end

            if key == 'metadata' then
                onMetadata(src, value)
            elseif key == 'job' and type(value) == 'table' then
                getEntry(src).job = value.name
                evaluate(src)
            elseif key == 'all' and type(value) == 'table' then
                getEntry(src).job = value.job and value.job.name
                onMetadata(src, value.metadata)
            end
        end)
    end
end

-- also covers reconnecting while downed or dead, the metadata comes back from the database
AddEventHandler(Config.Integration.playerLoadedEvent, function(player)
    local src = player and player.PlayerData and player.PlayerData.source
    if src then refresh(src, true, true) end
end)

AddEventHandler(Config.Integration.playerUnloadedEvent, function(src)
    src = tonumber(src)
    if src then release(src) end
end)

AddEventHandler('playerDropped', function()
    players[source] = nil
    pushed[source] = nil
    lastSync[source] = nil
end)

-- the client asks for its state after it loads or the resource restarts
RegisterNetEvent(names.requestSyncEvent, function()
    local src = source
    local now = GetGameTimer()
    if lastSync[src] and now - lastSync[src] < 1000 then return end
    lastSync[src] = now
    refresh(src, true, true)
end)

AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end

    print(('[pixel-voicelock] v%s by Pixel Studio · discord.gg/H56VkFnpqe'):format(GetResourceMetadata(resource, 'version', 0) or '?'))

    if Config.Mode ~= PxLogic.mode() then
        print(('[pixel-voicelock] Config.Mode "%s" is not valid, using on_downed'):format(tostring(Config.Mode)))
    end

    for _, id in ipairs(GetPlayers()) do
        refresh(tonumber(id), true, true)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for src in pairs(players) do
        release(src)
    end
end)

if (Config.Enforcement.reconcileMs or 0) > 0 then
    CreateThread(function()
        while true do
            Wait(Config.Enforcement.reconcileMs)
            for _, id in ipairs(GetPlayers()) do
                local src = tonumber(id)
                if players[src] then refresh(src) end
            end
        end
    end)
end

-- exports ------------------------------------------------------------------

local function copyState(src)
    local entry = players[src]
    local p = entry and entry.payload
    if not p then return unlockedPayload() end
    return { locked = p.locked, state = p.state, proximity = p.proximity, radio = p.radio, muted = p.muted }
end

-- for death systems that don't use qb-ambulancejob metadata
exports('SetDeathState', function(src, state)
    src = tonumber(src)
    if not src or not PxLogic.isValidState(state) or not GetPlayerName(src) then
        return false
    end

    pushed[src] = state ~= 'alive' and state or nil
    getEntry(src)
    evaluate(src)
    return true
end)

exports('GetState', function(src)
    return copyState(tonumber(src))
end)

exports('IsLocked', function(src)
    return copyState(tonumber(src)).locked
end)

pcall(function()
    QBCore.Functions.CreateCallback(names.stateCallback, function(source, cb, target)
        target = tonumber(target) or source
        if target ~= source and not isInGroup(source, 'admin') then
            target = source
        end
        cb(copyState(target))
    end)
end)

-- admin commands -----------------------------------------------------------

local function reply(src, text)
    if src == 0 then
        print('[pixel-voicelock] ' .. text)
    else
        TriggerClientEvent('chat:addMessage', src, { args = { 'voicelock', text } })
    end
end

local function findTarget(src, args)
    local target = tonumber(args[1]) or src
    if target == 0 or not GetPlayerName(target) then
        return nil, args[1] or tostring(target)
    end
    return target
end

local function yesNo(value)
    return value and 'yes' or 'no'
end

RegisterCommand(Config.Commands.status, function(src, args)
    if not isInGroup(src, 'admin') then
        return reply(src, PxLang('cmd_no_permission'))
    end

    local target, badId = findTarget(src, args)
    if not target then
        return reply(src, PxLang('cmd_bad_player', { id = badId }))
    end

    local state = copyState(target)
    reply(src, PxLang('cmd_status', {
        id = target,
        state = PxLang('state_' .. state.state),
        locked = yesNo(state.locked),
        proximity = yesNo(state.proximity),
        radio = yesNo(state.radio),
        muted = yesNo(state.muted),
    }))
end, false)

RegisterCommand(Config.Commands.resync, function(src, args)
    if not isInGroup(src, 'admin') then
        return reply(src, PxLang('cmd_no_permission'))
    end

    local target, badId = findTarget(src, args)
    if not target then
        return reply(src, PxLang('cmd_bad_player', { id = badId }))
    end

    refresh(target, true, true)
    reply(src, PxLang('cmd_resynced', { id = target }))
end, false)
