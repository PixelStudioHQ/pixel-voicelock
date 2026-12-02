fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'pixel-voicelock'
author 'Pixel Studio'
description 'Blocks voice while a player is downed or dead. QBCore + pma-voice. By Pixel Studio - discord.gg/H56VkFnpqe'
version '1.0.1'
repository 'https://github.com/PixelStudioHQ/pixel-voicelock'

shared_scripts {
    'config.lua',
    'shared/locale.lua',
    'locales/*.lua',
    'shared/logic.lua',
}

server_scripts {
    'server/main.lua',
}

client_scripts {
    'client/voice.lua',
    'client/hud.lua',
    'client/main.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

dependencies {
    'qb-core',
    'pma-voice',
}
