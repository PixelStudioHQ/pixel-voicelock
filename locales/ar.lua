-- pixel-voicelock | Copyright (c) 2026 Pixel Studio | discord.gg/H56VkFnpqe

Locales = Locales or {}

Locales.ar = {
    _rtl = true,

    hud_title_downed = 'أنت طايح',
    hud_title_dead = 'أنت ميت',
    hud_sub_all = 'ما تقدر تتكلم ولا تستخدم الراديو',
    hud_sub_proximity = 'ما تقدر تتكلم',
    hud_sub_radio = 'ما تقدر تستخدم الراديو',
    hud_attempt = 'صوتك مقفول',

    cmd_status_help = 'يعرض حالة قفل الصوت للاعب',
    cmd_resync_help = 'يعيد قراءة وتطبيق قفل الصوت للاعب',
    cmd_arg_id = 'رقم اللاعب (اختياري)',
    cmd_no_permission = 'ما عندك صلاحية.',
    cmd_bad_player = 'اللاعب {id} مو متصل.',
    cmd_status = 'اللاعب {id}: {state} | مقفول: {locked} | القريب: {proximity} | الراديو: {radio} | كتم السيرفر: {muted}',
    cmd_resynced = 'تمت إعادة مزامنة قفل الصوت للاعب {id}.',

    state_alive = 'حي',
    state_downed = 'طايح',
    state_dead = 'ميت',
}
