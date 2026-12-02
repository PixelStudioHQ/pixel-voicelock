-- pixel-voicelock | Copyright (c) 2026 Pixel Studio | discord.gg/H56VkFnpqe
-- Turns the lock on and off through pma-voice.
-- We never touch the mic mode, the radio channel or the volume the player picked,
-- and on unlock we only undo what we changed ourselves.

PxVoice = {}

local voiceConfig = Config.Voice

local active = {
    proximity = false,
    radio = false,
    deafRadio = false,
    deafPhone = false,
    deafProximity = false,
}

-- true when the state was already set by someone else before we locked,
-- in that case it is theirs to clear, not ours
local notOurs = {}
local savedVolume = {}
local silenced = {}         -- [serverId] = true for players we turned down to 0

local function callPma(name, ...)
    local ok, result = pcall(exports[voiceConfig.resource][name], exports[voiceConfig.resource], ...)
    if ok then return result end
end

local function setLocal(key, value)
    LocalPlayer.state:set(key, value, false)
end

local function lockKey(name, key)
    notOurs[name] = LocalPlayer.state[key] == true
    if not notOurs[name] then setLocal(key, true) end
    active[name] = true
end

local function unlockKey(name, key)
    if not notOurs[name] and LocalPlayer.state[key] == true then
        setLocal(key, nil)
    end
    notOurs[name] = nil
    active[name] = false
end

-- talking ------------------------------------------------------------------

local function lockProximity()
    lockKey('proximity', voiceConfig.proximityStateKey)

    -- pma-voice only refreshes targets every ~200ms, clear them now so the lock is instant
    MumbleClearVoiceTargetChannels(voiceConfig.voiceTarget)

    -- pma-voice stops re-listening to our own channel while proximity is disabled,
    -- listen once here so we keep hearing the people around us
    local channel = LocalPlayer.state.assignedChannel
    if channel then MumbleAddVoiceChannelListen(channel) end
end

local function lockRadio()
    -- this is pma-voice's own death hook: it blocks radio talk but still plays incoming radio
    lockKey('radio', voiceConfig.radioStateKey)
end

-- hearing (only used when Config.Hearing turns something off) --------------

local function setVolumeOff(name, getter, setter, off)
    if off and not active[name] then
        savedVolume[name] = callPma(getter)
        callPma(setter, 0)
        active[name] = true
    elseif not off and active[name] then
        if savedVolume[name] then
            callPma(setter, math.floor(savedVolume[name] + 0.5))
        end
        savedVolume[name] = nil
        active[name] = false
    end
end

local function unsilenceAll()
    for serverId in pairs(silenced) do
        -- radio voices are handled by pma-voice, leave them
        if not Player(serverId).state.radioActive then
            MumbleSetVolumeOverrideByServerId(serverId, -1.0)
        end
        silenced[serverId] = nil
    end
end

local deafRun = 0

local function setNearbyHearing(off)
    if off and not active.deafProximity then
        active.deafProximity = true
        deafRun = deafRun + 1
        local run = deafRun

        CreateThread(function()
            local myId = GetPlayerServerId(PlayerId())
            while active.deafProximity and run == deafRun do
                local present = {}
                for _, player in ipairs(GetActivePlayers()) do
                    local serverId = GetPlayerServerId(player)
                    if serverId ~= myId then
                        present[serverId] = true
                        if not Player(serverId).state.radioActive then
                            MumbleSetVolumeOverrideByServerId(serverId, 0.0)
                            silenced[serverId] = true
                        end
                    end
                end
                for serverId in pairs(silenced) do
                    if not present[serverId] then silenced[serverId] = nil end
                end
                Wait(250)
            end
            if run == deafRun then unsilenceAll() end
        end)
    elseif not off then
        active.deafProximity = false
    end
end

-- public -------------------------------------------------------------------

function PxVoice.apply(payload)
    local locked = payload ~= nil and payload.locked == true
    local blockProximity = locked and payload.proximity == true
    local blockRadio = locked and payload.radio == true

    if blockProximity and not active.proximity then
        lockProximity()
    elseif not blockProximity and active.proximity then
        unlockKey('proximity', voiceConfig.proximityStateKey)
    end

    if blockRadio and not active.radio then
        lockRadio()
    elseif not blockRadio and active.radio then
        unlockKey('radio', voiceConfig.radioStateKey)
    end

    setVolumeOff('deafRadio', 'getRadioVolume', 'setRadioVolume', locked and not Config.Hearing.radio)
    setVolumeOff('deafPhone', 'getCallVolume', 'setCallVolume', locked and not Config.Hearing.phone)
    setNearbyHearing(locked and not Config.Hearing.proximity)
end

-- put the lock back if another script reset it while we're still locked
function PxVoice.watchdog()
    if active.proximity and not notOurs.proximity
        and LocalPlayer.state[voiceConfig.proximityStateKey] ~= true then
        setLocal(voiceConfig.proximityStateKey, true)
        MumbleClearVoiceTargetChannels(voiceConfig.voiceTarget)
    end

    if active.radio and not notOurs.radio
        and LocalPlayer.state[voiceConfig.radioStateKey] ~= true then
        setLocal(voiceConfig.radioStateKey, true)
    end
end

function PxVoice.restoreAll()
    PxVoice.apply(nil)
    deafRun = deafRun + 1
    unsilenceAll()
end
