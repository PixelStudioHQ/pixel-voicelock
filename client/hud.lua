-- pixel-voicelock | Copyright (c) 2026 Pixel Studio | discord.gg/H56VkFnpqe
-- The small badge next to the minimap. It never takes NUI focus.

PxHud = {}

local hud = Config.Hud
local uiReady = false
local shown = false
local current = nil
local lastPosition = nil

local function send(message)
    if uiReady then SendNUIMessage(message) end
end

-- where the minimap is, as fractions of the screen
local function getMinimap()
    local safezone = GetSafeZoneSize()
    local margin = math.abs(safezone - 1.0) * 0.5
    local aspect = GetAspectRatio(false)
    local width = 1.0 / (4 * aspect)
    local height = 1.0 / 5.674

    return {
        left = margin,
        right = margin + width,
        bottom = 1.0 - margin,
        top = 1.0 - margin - height,
    }
end

local function getPosition()
    if hud.anchor == 'screen' then
        return { left = hud.custom.left, bottom = hud.custom.bottom, offsetX = hud.offset.x, offsetY = hud.offset.y }
    end

    local map = getMinimap()
    local pos = { side = hud.side, offsetX = hud.offset.x, offsetY = hud.offset.y }

    if hud.side == 'left' then
        pos.right = (1.0 - map.left) * 100
        pos.bottom = (1.0 - map.bottom) * 100
    elseif hud.side == 'top' then
        pos.left = map.left * 100
        pos.bottom = (1.0 - map.top) * 100
    else
        pos.left = map.right * 100
        pos.bottom = (1.0 - map.bottom) * 100
    end

    return pos
end

local function updatePosition(force)
    local pos = getPosition()
    local same = lastPosition
        and lastPosition.left == pos.left
        and lastPosition.right == pos.right
        and lastPosition.bottom == pos.bottom

    if force or not same then
        lastPosition = pos
        send({ action = 'position', position = pos })
    end
end

local function getTexts(state)
    local title = PxLang(state.state == 'dead' and 'hud_title_dead' or 'hud_title_downed')

    if state.proximity and state.radio then
        return title, PxLang('hud_sub_all')
    elseif state.radio then
        return title, PxLang('hud_sub_radio')
    end
    return title, PxLang('hud_sub_proximity')
end

local function isVisibleNow()
    if hud.hideInPauseMenu and IsPauseMenuActive() then return false end
    if hud.hideWhenRadarHidden and IsRadarHidden() then return false end
    return true
end

local function watchVisibility()
    CreateThread(function()
        local lastVisible = nil
        while shown do
            local visible = isVisibleNow()
            if visible ~= lastVisible then
                lastVisible = visible
                send({ action = 'visible', value = visible })
            end
            if visible then updatePosition(false) end
            Wait(250)
        end
    end)
end

RegisterNUICallback('ready', function(_, cb)
    uiReady = true

    SendNUIMessage({
        action = 'config',
        colors = hud.colors,
        size = hud.size,
        scale = hud.scale,
        showText = hud.showText == true,
        textMs = hud.textDurationMs,
        attemptMs = hud.attemptTextDurationMs,
        rtl = PxLangRtl(),
    })

    -- the lock came in before the page finished loading
    if current then
        local state = current
        current = nil
        shown = false
        PxHud.show(state)
    end

    cb('ok')
end)

function PxHud.show(state)
    if not hud.enabled then return end

    local changed = not current
        or current.state ~= state.state
        or current.proximity ~= state.proximity
        or current.radio ~= state.radio

    current = state
    if not uiReady or (shown and not changed) then return end

    local title, sub = getTexts(state)
    updatePosition(true)
    send({ action = 'show', title = title, sub = sub, state = state.state })

    if not shown then
        shown = true
        watchVisibility()
    end
end

function PxHud.hide()
    current = nil
    if not shown then return end
    shown = false
    send({ action = 'hide' })
end

function PxHud.attempt()
    if shown then
        send({ action = 'attempt', text = PxLang('hud_attempt') })
    end
end
