(function (global) {
    function svg(body) {
        return '<svg class="icon" viewBox="0 0 64 64" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round">' + body + '</svg>';
    }

    const ICONS = {
        duty_pistol: svg('<path d="M10 28h28l6 6v6H34l-4 10h-8l2-10H10z"/><path d="M38 28V20h8v8"/><circle cx="20" cy="34" r="2"/>'),
        taser: svg('<rect x="14" y="18" width="28" height="16" rx="3"/><path d="M42 26h8l4 8H46"/><path d="M22 34v12M32 34v12"/><path d="M18 46h20"/>'),
        shotgun: svg('<path d="M8 34h40l8-6v8H48l-4 10H34l2-10H8z"/><path d="M12 30h28"/>'),
        carbine: svg('<path d="M6 32h44l8-4v8H46l-6 12h-8l3-12H6z"/><path d="M20 32v-8h10v8"/><path d="M50 28v-6"/>'),
        flashlight: svg('<rect x="26" y="8" width="12" height="10" rx="2"/><path d="M24 18h16l4 8v26H20V26z"/><path d="M28 30h8"/>'),
        handcuffs: svg('<circle cx="22" cy="34" r="10"/><circle cx="42" cy="34" r="10"/><path d="M30 28h4M30 40h4"/>'),
        zip_ties: svg('<path d="M18 14h8v36h-8z"/><path d="M18 22h20l6 6-6 6H18"/><path d="M38 14h8v12"/>'),
        police_radio: svg('<rect x="20" y="16" width="24" height="36" rx="4"/><path d="M32 16V8"/><circle cx="32" cy="30" r="5"/><path d="M26 42h12"/>'),
        rugged_tablet: svg('<rect x="16" y="8" width="32" height="48" rx="4"/><path d="M22 16h20v28H22z"/><circle cx="32" cy="50" r="1.6"/>'),
        body_camera: svg('<rect x="14" y="20" width="36" height="24" rx="4"/><circle cx="32" cy="32" r="7"/><path d="M22 20v-6h8"/>'),
        speed_radar: svg('<path d="M12 40h28l10-16H28z"/><circle cx="22" cy="44" r="4"/><path d="M40 24l10-8"/><path d="M46 18h8"/>'),
        first_aid_kit: svg('<rect x="12" y="18" width="40" height="30" rx="4"/><path d="M32 24v18M23 33h18"/><path d="M24 18v-4h16v4"/>'),
        armor: svg('<path d="M20 12h24l6 10v22l-18 10-18-10V22z"/><path d="M32 22v22"/>'),
        ammo: svg('<rect x="14" y="20" width="36" height="26" rx="3"/><path d="M20 20v-6h8v6M36 20v-6h8v6"/><path d="M22 30h20M22 38h20"/>'),
        slim_jim: svg('<path d="M18 50L46 14"/><path d="M40 14h10v8"/><path d="M16 46l8 6"/>'),
        fingerprint_kit: svg('<path d="M32 12c10 0 16 8 16 18 0 12-6 22-16 22S16 42 16 30c0-10 6-18 16-18z"/><path d="M32 20c5 0 8 4 8 10s-3 12-8 12-8-6-8-12 3-10 8-10z"/><path d="M32 28v8"/>'),
        evidence_bags: svg('<path d="M18 16h28l4 10v24H14V26z"/><path d="M18 16l4-6h20l4 6"/><path d="M24 34h16"/>'),
        pry_bar: svg('<path d="M14 48L42 16l8 6-8 8 8 8-6 6-8-8-16 16z"/>'),
        halligan_bar: svg('<path d="M12 50L46 16"/><path d="M40 12l12 8-6 8"/><path d="M18 44l-8 8 8 4"/>'),
        traffic_cones: svg('<path d="M32 10l14 40H18z"/><path d="M24 34h16M22 42h20"/><path d="M14 52h36"/>'),
        road_flares: svg('<path d="M28 8h8v28h-8z"/><path d="M24 36h16v16H24z"/><path d="M32 8V4M26 12l-4-4M38 12l4-4"/>'),
        binoculars: svg('<circle cx="22" cy="34" r="10"/><circle cx="42" cy="34" r="10"/><path d="M32 30v8"/><path d="M18 22l4-8h6M46 22l-4-8h-6"/>'),
        camera: svg('<rect x="10" y="20" width="44" height="28" rx="4"/><circle cx="32" cy="34" r="8"/><path d="M22 20l4-6h12l4 6"/>'),
        tactical_light: svg('<rect x="22" y="10" width="20" height="12" rx="2"/><path d="M26 22h12v28H26z"/><path d="M32 30v12"/>'),
        nightstick: svg('<path d="M20 50L44 14"/><path d="M40 12h10v8"/><path d="M16 46l8 8"/>'),
        spike_strip: svg('<path d="M8 40h48"/><path d="M14 40l4-16 4 16 4-16 4 16 4-16 4 16 4-16 4 16"/>'),
        radio: svg('<rect x="20" y="16" width="24" height="36" rx="4"/><path d="M32 16V8"/><circle cx="32" cy="30" r="5"/>'),
    };

    const ALIASES = {
        medkit: 'first_aid_kit',
        radio: 'police_radio',
        combat_pistol: 'duty_pistol',
        pistol: 'duty_pistol',
        stun_gun: 'taser',
        pump_shotgun: 'shotgun',
        carbine_rifle: 'carbine',
        speed_radar_gun: 'speed_radar',
        bodycam: 'body_camera',
        tablet: 'rugged_tablet',
        body_armor: 'armor',
        pistol_ammo_box: 'ammo',
        rifle_ammo_box: 'ammo',
        shotgun_shells: 'ammo',
    };

    function normalize(name) {
        return String(name || '').trim().toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, '');
    }

    function resolve(item) {
        if (!item) return null;
        const explicit = item.meta && item.meta.icon;
        const keys = [normalize(explicit), normalize(item.name)];
        for (const key of keys) {
            if (key && ICONS[key]) return ICONS[key];
            if (key && ALIASES[key] && ICONS[ALIASES[key]]) return ICONS[ALIASES[key]];
        }
        return null;
    }

    function fallback(item) {
        const letter = String((item && item.name) || '?').trim().charAt(0).toUpperCase() || '?';
        return '<div class="fallback">' + letter + '</div>';
    }

    global.DelibIcons = { resolve, fallback, ICONS, normalize };
})(window);
