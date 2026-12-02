-- pixel-voicelock | Copyright (c) 2026 Pixel Studio | discord.gg/H56VkFnpqe
-- The lock rules. No natives in here, so the same code runs on both sides.

PxLogic = {}

local severity = { alive = 0, downed = 1, dead = 2 }

function PxLogic.mode()
    if Config.Mode == 'on_dead' then return 'on_dead' end
    return 'on_downed'
end

function PxLogic.isValidState(state)
    return severity[state] ~= nil
end

function PxLogic.stateFromFlags(downed, dead)
    if dead == true then return 'dead' end
    if downed == true then return 'downed' end
    return 'alive'
end

-- pick the worse of two states
function PxLogic.worst(a, b)
    if not severity[a] then a = 'alive' end
    if not severity[b] then b = 'alive' end
    if severity[a] >= severity[b] then return a end
    return b
end

function PxLogic.shouldLock(mode, state)
    if state == 'dead' then return true end
    return state == 'downed' and mode == 'on_downed'
end

function PxLogic.channelsFor(job)
    local channels = {
        proximity = Config.Channels.proximity == true,
        radio = Config.Channels.radio == true,
    }

    local override = job and Config.JobOverrides[job]
    if type(override) == 'table' then
        for key, value in pairs(override) do
            if channels[key] ~= nil then
                channels[key] = value == true
            end
        end
    end

    return channels
end

function PxLogic.build(mode, state, job, bypass)
    if not severity[state] then state = 'alive' end

    local channels = PxLogic.channelsFor(job)
    local locked = not bypass
        and PxLogic.shouldLock(mode, state)
        and (channels.proximity or channels.radio)
        or false

    return {
        locked = locked,
        state = state,
        proximity = locked and channels.proximity,
        radio = locked and channels.radio,
    }
end

function PxLogic.same(a, b)
    if not a or not b then return a == b end
    return a.locked == b.locked
        and a.state == b.state
        and a.proximity == b.proximity
        and a.radio == b.radio
        and a.muted == b.muted
end
