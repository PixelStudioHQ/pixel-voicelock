-- pixel-voicelock | Copyright (c) 2026 Pixel Studio | discord.gg/H56VkFnpqe

Locales = Locales or {}

function PxLang(key, vars)
    local pack = Locales[Config.Locale] or Locales.en or {}
    local text = pack[key] or (Locales.en and Locales.en[key]) or key

    if vars then
        text = text:gsub('{(%w+)}', function(name)
            if vars[name] == nil then return '{' .. name .. '}' end
            return tostring(vars[name])
        end)
    end

    return text
end

function PxLangRtl()
    local pack = Locales[Config.Locale]
    return pack ~= nil and pack._rtl == true
end
