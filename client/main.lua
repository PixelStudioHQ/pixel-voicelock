-- pixel-voicelock | Copyright (c) 2026 Pixel Studio | discord.gg/H56VkFnpqe
-- Follows the lock state the server sends and keeps the player quiet while it lasts.
-- Nothing here runs while the player is unlocked.

local names = Config.Names
local voiceConfig = Config.Voice
local pulse = Config.Pulse
local pttControl = voiceConfig.pushToTalkControl

local current = nil
local lockRun = 0

local function debugPrint(...)
    if Config.Debug then print('[pixel-voicelock]', ...) end
end

-- a key mapping can be read as a control: the command hash with the top bit set
local function commandControl(command)
    local value = (GetHashKey(command) | 0x80000000) & 0xFFFFFFFF
    if value >= 0x80000000 then value = value - 0x100000000 end
    return value
end

local radioControl = commandControl(voiceConfig.radioCommand)

local function isPressed(control)
    return IsControlPressed(0, control) or IsDisabledControlPressed(0, control)
end

local function isTalking()
    local talking = MumbleIsPlayerTalking(PlayerId())
    return talking == true or talking == 1 or isPressed(pttControl)
end

-- while a radio the player is still allowed to use is in use,
-- push-to-talk belongs to pma-voice
local function usingAllowedRadio(state)
    return not state.radio and LocalPlayer.state.radioActive == true
end

local function startLockedThreads()
    lockRun = lockRun + 1
    local run = lockRun

    -- push-to-talk does nothing while locked, so the mic never opens and the lips don't move
    CreateThread(function()
        while run == lockRun and current and current.locked do
            if current.proximity and not usingAllowedRadio(current) then
                DisableControlAction(0, pttControl, true)
                Wait(0)
            else
                Wait(100)
            end
        end
    end)

    -- keeps the lock in place and pulses the badge when the player tries to talk
    CreateThread(function()
        local lastPulse = 0
        local lastCheck = 0
        local step = pulse.enabled and pulse.checkIntervalMs or 500

        while run == lockRun and current and current.locked do
            local now = GetGameTimer()

            if now - lastCheck >= 500 then
                lastCheck = now
                PxVoice.watchdog()
            end

            if pulse.enabled and now - lastPulse >= pulse.cooldownMs then
                local tried = (current.proximity and not usingAllowedRadio(current) and isTalking())
                    or (current.radio and isPressed(radioControl))

                if tried then
                    lastPulse = now
                    PxHud.attempt()
                    TriggerEvent(names.attemptEvent, current.state)
                end
            end

            Wait(step)
        end
    end)
end

local function onState(state)
    if type(state) ~= 'table' then state = nil end

    local wasLocked = current ~= nil and current.locked == true
    local locked = state ~= nil and state.locked == true
    current = state

    PxVoice.apply(state)

    if locked then
        PxHud.show(state)
    else
        PxHud.hide()
    end

    if locked ~= wasLocked then
        debugPrint('locked:', locked, state and state.state)
        TriggerEvent(names.changedEvent, locked, state and state.state or 'alive')

        if locked then
            startLockedThreads()
        else
            lockRun = lockRun + 1
        end
    end
end

RegisterNetEvent(names.syncEvent, onState)

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(250) end

    local bagName = ('player:%s'):format(GetPlayerServerId(PlayerId()))
    AddStateBagChangeHandler(names.stateBag, bagName, function(_, _, value)
        onState(value)
    end)

    -- after a resource restart the state bag is still there, use it right away
    onState(LocalPlayer.state[names.stateBag])
    TriggerServerEvent(names.requestSyncEvent)

    TriggerEvent('chat:addSuggestion', '/' .. Config.Commands.status, PxLang('cmd_status_help'),
        { { name = 'id', help = PxLang('cmd_arg_id') } })
    TriggerEvent('chat:addSuggestion', '/' .. Config.Commands.resync, PxLang('cmd_resync_help'),
        { { name = 'id', help = PxLang('cmd_arg_id') } })
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    TriggerServerEvent(names.requestSyncEvent)
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    onState(nil)
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    lockRun = lockRun + 1
    PxVoice.restoreAll()
end)

exports('IsLocked', function()
    return current ~= nil and current.locked == true
end)

exports('GetState', function()
    if not current then
        return { locked = false, state = 'alive', proximity = false, radio = false }
    end
    return { locked = current.locked, state = current.state, proximity = current.proximity, radio = current.radio }
end)
