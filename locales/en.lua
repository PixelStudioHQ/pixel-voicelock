-- pixel-voicelock | Copyright (c) 2026 Pixel Studio | discord.gg/H56VkFnpqe

Locales = Locales or {}

Locales.en = {
    _rtl = false,

    hud_title_downed = 'You are down',
    hud_title_dead = 'You are dead',
    hud_sub_all = 'You can’t talk or use the radio',
    hud_sub_proximity = 'You can’t talk',
    hud_sub_radio = 'You can’t use the radio',
    hud_attempt = 'Your voice is locked',

    cmd_status_help = 'Show a player’s voice lock state',
    cmd_resync_help = 'Re-read and re-apply a player’s voice lock',
    cmd_arg_id = 'player id (optional)',
    cmd_no_permission = 'You do not have permission.',
    cmd_bad_player = 'Player {id} is not online.',
    cmd_status = 'Player {id}: {state} | locked: {locked} | proximity: {proximity} | radio: {radio} | server mute: {muted}',
    cmd_resynced = 'Voice lock re-synced for player {id}.',

    state_alive = 'alive',
    state_downed = 'downed',
    state_dead = 'dead',
}
