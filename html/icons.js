(function (global) {
    function svg(body) {
        return '<svg class="icon" viewBox="0 0 64 64" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round">' + body + '</svg>';
    }

    const PNG = {
        balaclava: 1, ballistic_vest_plate: 1, ballpoint_pen: 1, bandage_pack: 1, basic_tool_kit: 1,
        baton: 1, binoculars: 1, blotter_paper: 1, body_armor: 1, body_camera: 1, bolt_cutters: 1,
        brass_knuckles: 1, burnt_spoon: 1, camera: 1, cannabis_vape_cartridge: 1, carbine_rifle: 1,
        cash_brick: 1, cash_roll: 1, child_car_seat: 1, cigarettes: 1, cloned_or_stolen_credit_card: 1,
        cocaine_baggie: 1, coin_pocket: 1, commuter_transit_pass: 1, concealed_handgun: 1, cordless_drill: 1,
        credit_card_skimmer: 1, disposable_face_mask: 1, duct_and_electrical_tape: 1, duty_pistol: 1,
        earbuds_in_case: 1, event_ticket: 1, evidence_bags: 1, explosive_device_component: 1,
        fast_food_bag: 1, fentanyl_foil: 1, filed_serial_firearm: 1, fingerprint_kit: 1, first_aid_kit: 1,
        fixed_blade_knife: 1, flashlight: 1, folded_pay_stub: 1, folded_store_receipt: 1,
        forged_government_id: 1, glass_pipe: 1, glass_punch: 1, grocery_tote: 1, gum_or_mints: 1,
        gym_bag: 1, halligan_bar: 1, hand_drawn_property_map: 1, hand_sanitizer: 1, handcuffs: 1,
        heat_sealed_baggies: 1, heroin_bundle: 1, homemade_suppressor: 1, hoodie: 1, house_keys: 1,
        hydrocodone_pills: 1, insulin_pen: 1, jumper_cables: 1, liquor_bottle: 1, loaded_magazine: 1,
        lock_picks: 1, long_gun: 1, loose_change: 1, low_capacity_powerbank: 1, medkit: 1,
        mismatched_license_plate: 1, modified_powerbank: 1, motor_oil: 1, naloxone: 1, nightstick: 1,
        obd_device: 1, open_beer_can: 1, oxycodone_pills: 1, paperback_book: 1, pcp_vial: 1,
        pepper_spray: 1, phone_charging_cable: 1, pistol_ammo_box: 1, pocket_knife: 1,
        pocket_notebook_and_pen: 1, police_radio: 1, portable_power_bank: 1, prepaid_cell_phones: 1,
        pry_bar: 1, pump_shotgun: 1, registration_and_insurance: 1, reusable_water_bottle: 1,
        rifle_ammo_box: 1, road_flares: 1, roadside_safety_triangle: 1, rugged_tablet: 1,
        school_backpack: 1, scraped_vin_tag: 1, shop_towels: 1, shotgun_shells: 1, slim_jim: 1,
        slim_notebook: 1, small_flashlight: 1, smartphone_notification: 1, speed_radar: 1,
        sunglasses_hard_case: 1, sunglasses_soft_case: 1, syringe: 1, tactical_light: 1,
        tampered_serial_handgun: 1, taser: 1, tire_inflator: 1, tourniquet: 1, tow_strap: 1,
        tracker_device: 1, traffic_cones: 1, transit_pass: 1, trunk_blanket: 1, umbrella: 1,
        unlabelled_pills: 1, vacuum_sealed_cannabis: 1, vehicle_title_paperwork: 1, walkie_talkie_set: 1,
        wallet_drivers_license: 1, wallet_photo_id: 1, windshield_phone_mount: 1, work_gloves: 1,
        work_id_lanyard: 1, zip_ties: 1,
    };

    const ICONS = {
        duty_pistol: svg('<path d="M10 28h28l6 6v6H34l-4 10h-8l2-10H10z"/><path d="M38 28V20h8v8"/><circle cx="20" cy="34" r="2"/>'),
        taser: svg('<rect x="14" y="18" width="28" height="16" rx="3"/><path d="M42 26h8l4 8H46"/><path d="M22 34v12M32 34v12"/><path d="M18 46h20"/>'),
        pump_shotgun: svg('<path d="M8 34h40l8-6v8H48l-4 10H34l2-10H8z"/><path d="M12 30h28"/>'),
        carbine_rifle: svg('<path d="M6 32h44l8-4v8H46l-6 12h-8l3-12H6z"/><path d="M20 32v-8h10v8"/><path d="M50 28v-6"/>'),
        flashlight: svg('<rect x="26" y="8" width="12" height="10" rx="2"/><path d="M24 18h16l4 8v26H20V26z"/><path d="M28 30h8"/>'),
        handcuffs: svg('<circle cx="22" cy="34" r="10"/><circle cx="42" cy="34" r="10"/><path d="M30 28h4M30 40h4"/>'),
        zip_ties: svg('<path d="M18 14h8v36h-8z"/><path d="M18 22h20l6 6-6 6H18"/><path d="M38 14h8v12"/>'),
        police_radio: svg('<rect x="20" y="16" width="24" height="36" rx="4"/><path d="M32 16V8"/><circle cx="32" cy="30" r="5"/><path d="M26 42h12"/>'),
        rugged_tablet: svg('<rect x="16" y="8" width="32" height="48" rx="4"/><path d="M22 16h20v28H22z"/><circle cx="32" cy="50" r="1.6"/>'),
        body_camera: svg('<rect x="14" y="20" width="36" height="24" rx="4"/><circle cx="32" cy="32" r="7"/><path d="M22 20v-6h8"/>'),
        speed_radar: svg('<path d="M12 40h28l10-16H28z"/><circle cx="22" cy="44" r="4"/><path d="M40 24l10-8"/><path d="M46 18h8"/>'),
        first_aid_kit: svg('<rect x="12" y="18" width="40" height="30" rx="4"/><path d="M32 24v18M23 33h18"/><path d="M24 18v-4h16v4"/>'),
        body_armor: svg('<path d="M20 12h24l6 10v22l-18 10-18-10V22z"/><path d="M32 22v22"/>'),
        pistol_ammo_box: svg('<rect x="14" y="20" width="36" height="26" rx="3"/><path d="M20 20v-6h8v6M36 20v-6h8v6"/><path d="M22 30h20M22 38h20"/>'),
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
        first_aid: 'first_aid_kit',
        radio: 'police_radio',
        combat_pistol: 'duty_pistol',
        pistol: 'duty_pistol',
        stun_gun: 'taser',
        stungun: 'taser',
        speed_radar_gun: 'speed_radar',
        radar_gun: 'speed_radar',
        bodycam: 'body_camera',
        tablet: 'rugged_tablet',
        casing: 'loaded_magazine',
    };

    const EVERYDAY = [
        ['photo id', 'wallet_photo_id'], ["driver's license", 'wallet_drivers_license'],
        ['registration and insurance', 'registration_and_insurance'], ['house keys', 'house_keys'],
        ['cigarettes', 'cigarettes'], ['bandage', 'bandage_pack'], ['first aid kit', 'first_aid_kit'],
        ['flashlight', 'small_flashlight'],
    ];
    const EVIDENCE = [
        ['tampered serial', 'tampered_serial_handgun'], ['filed', 'filed_serial_firearm'],
        ['long gun', 'long_gun'], ['handgun', 'concealed_handgun'], ['magazine', 'loaded_magazine'],
        ['fentanyl', 'fentanyl_foil'], ['heroin', 'heroin_bundle'], ['cocaine', 'cocaine_baggie'],
        ['cannabis', 'vacuum_sealed_cannabis'], ['pills', 'unlabelled_pills'], ['slim jim', 'slim_jim'],
        ['pry bar', 'pry_bar'], ['baton', 'baton'], ['pepper spray', 'pepper_spray'],
    ];

    function normalize(name) {
        return String(name || '').trim().toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_|_$/g, '');
    }

    function evidenceKey(name) {
        const t = String(name || '').toLowerCase() + ' ';
        for (let i = 0; i < EVERYDAY.length; i++) if (t.indexOf(EVERYDAY[i][0]) >= 0) return EVERYDAY[i][1];
        for (let i = 0; i < EVIDENCE.length; i++) if (t.indexOf(EVIDENCE[i][0]) >= 0) return EVIDENCE[i][1];
        return '';
    }

    function candidates(item) {
        const explicit = item && item.meta && item.meta.icon;
        const keys = [];
        function add(k) {
            k = normalize(k);
            if (k && keys.indexOf(k) < 0) keys.push(k);
        }
        add(explicit);
        add(item && item.name);
        keys.slice().forEach(function (k) { if (ALIASES[k]) add(ALIASES[k]); });
        add(evidenceKey(item && item.name));
        return keys;
    }

    function pngHtml(key) {
        return '<img class="icon png" alt="" src="assets/icons/' + key + '.png" draggable="false" onerror="this.replaceWith(Object.assign(document.createElement(\'div\'),{className:\'fallback\',textContent:\'?\'}))" />';
    }

    function resolve(item) {
        if (!item) return null;
        const keys = candidates(item);
        for (let i = 0; i < keys.length; i++) {
            if (PNG[keys[i]]) return pngHtml(keys[i]);
        }
        for (let i = 0; i < keys.length; i++) {
            if (ICONS[keys[i]]) return ICONS[keys[i]];
        }
        return null;
    }

    function fallback(item) {
        const cat = String((item && item.category) || '').toLowerCase();
        const glyph = ({ evidence: 'EV', weapon: 'WP', drug: 'DR', ammo: 'AM', money: '$', id: 'ID', phone: 'PH', medical: '+', alcohol: 'AL', tool: 'TL', food: 'FD' })[cat] || '?';
        return '<div class="fallback cat-' + (cat || 'misc') + '">' + glyph + '</div>';
    }

    global.DelibIcons = { resolve, fallback, ICONS, PNG, normalize };
})(window);
