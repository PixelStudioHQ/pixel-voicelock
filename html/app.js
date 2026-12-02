// pixel-voicelock | Copyright (c) 2026 Pixel Studio | discord.gg/H56VkFnpqe

(() => {
    const badge = document.getElementById('vl');
    const titleEl = document.getElementById('vl-title');
    const subEl = document.getElementById('vl-sub');
    const resourceName = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'pixel-voicelock';
    const rootStyle = document.documentElement.style;

    const settings = { scale: 1, size: 34, showText: false, textMs: 3500, attemptMs: 2000 };
    const colorVars = {
        background: '--vl-bg',
        ring: '--vl-ring',
        icon: '--vl-icon',
        text: '--vl-text',
        subtext: '--vl-subtext',
        pulse: '--vl-pulse',
    };

    let position = null;
    let textTimer = null;
    let pulseTimer = null;

    // everything is sized against a 1080p screen
    const unit = () => (window.innerHeight / 1080) * settings.scale;

    function applySize() {
        rootStyle.setProperty('--vl-unit', unit() + 'px');
        rootStyle.setProperty('--vl-size', String(settings.size));
    }

    function place() {
        if (!position) return;

        const u = unit();
        const offsetX = (position.offsetX || 0) * u;
        const offsetY = (position.offsetY || 0) * u;

        badge.style.left = 'auto';
        badge.style.right = 'auto';
        badge.style.bottom = `calc(${position.bottom}% + ${offsetY}px)`;
        badge.classList.toggle('from-left', position.side === 'left');

        if (position.right != null) {
            badge.style.right = `calc(${position.right}% + ${offsetX}px)`;
        } else {
            badge.style.left = `calc(${position.left}% + ${offsetX}px)`;
        }
    }

    function showText(title, sub, ms) {
        if (!settings.showText) return;

        titleEl.textContent = title;
        subEl.textContent = sub || '';
        subEl.style.display = sub ? '' : 'none';
        badge.classList.add('has-text');

        clearTimeout(textTimer);
        if (ms > 0) textTimer = setTimeout(() => badge.classList.remove('has-text'), ms);
    }

    function playPulse() {
        badge.classList.remove('is-pulse');
        void badge.offsetWidth; // restarts the animation
        badge.classList.add('is-pulse');

        clearTimeout(pulseTimer);
        pulseTimer = setTimeout(() => badge.classList.remove('is-pulse'), 650);
    }

    const actions = {
        config(data) {
            settings.scale = Number(data.scale) || 1;
            settings.size = Number(data.size) || 34;
            settings.showText = data.showText === true;
            settings.textMs = Number(data.textMs) || 0;
            settings.attemptMs = Number(data.attemptMs) || 0;

            for (const [key, cssVar] of Object.entries(colorVars)) {
                if (data.colors && data.colors[key]) rootStyle.setProperty(cssVar, data.colors[key]);
            }

            badge.classList.toggle('is-rtl', data.rtl === true);
            applySize();
            place();
        },

        position(data) {
            position = data.position;
            place();
        },

        show(data) {
            badge.classList.add('is-on');
            showText(data.title || '', data.sub || '', settings.textMs);
        },

        hide() {
            clearTimeout(textTimer);
            badge.classList.remove('is-on', 'has-text', 'is-pulse');
        },

        visible(data) {
            badge.classList.toggle('is-hidden', !data.value);
        },

        attempt(data) {
            playPulse();
            if (settings.attemptMs > 0) showText(data.text || '', '', settings.attemptMs);
        },
    };

    window.addEventListener('message', (event) => {
        const data = event.data;
        if (data && actions[data.action]) actions[data.action](data);
    });

    window.addEventListener('resize', () => {
        applySize();
        place();
    });

    // tell the client script we're loaded, try again if it isn't listening yet
    function sayReady(attempt) {
        fetch(`https://${resourceName}/ready`, { method: 'POST', body: '{}' })
            .then((response) => {
                if (!response.ok) throw new Error('not ready');
            })
            .catch(() => {
                if (attempt < 10) setTimeout(() => sayReady(attempt + 1), 1000);
            });
    }

    applySize();
    sayReady(0);
})();
