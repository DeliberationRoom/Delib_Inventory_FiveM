DelibInventory = DelibInventory or {}

local Items = {}
DelibInventory.Items = Items

-- Canonical item -> LSPDFR PNG key (html/assets/icons/<key>.png).
-- Keys match DeliberationRoom/DELIB_Inventory assets/icons.
Items.Catalog = {
    ['Combat Pistol'] = { category = 'weapon', icon = 'duty_pistol' },
    ['Stun Gun'] = { category = 'weapon', icon = 'taser' },
    ['Nightstick'] = { category = 'weapon', icon = 'nightstick' },
    ['Carbine Rifle'] = { category = 'weapon', icon = 'carbine_rifle' },
    ['Pump Shotgun'] = { category = 'weapon', icon = 'pump_shotgun' },
    ['Flashlight'] = { category = 'weapon', icon = 'flashlight' },
    ['Tactical Light'] = { category = 'tool', icon = 'tactical_light' },
    ['Slim Jim'] = { category = 'tool', icon = 'slim_jim' },
    ['Pry Bar'] = { category = 'tool', icon = 'pry_bar' },
    ['Halligan Bar'] = { category = 'tool', icon = 'halligan_bar' },
    ['Fingerprint Kit'] = { category = 'tool', icon = 'fingerprint_kit' },
    ['Evidence Bags'] = { category = 'tool', icon = 'evidence_bags' },
    ['Traffic Cones'] = { category = 'tool', icon = 'traffic_cones' },
    ['Road Flares'] = { category = 'tool', icon = 'road_flares' },
    ['Spike Strip'] = { category = 'tool', icon = nil }, -- no bundled PNG; SVG fallback
    ['Binoculars'] = { category = 'tool', icon = 'binoculars' },
    ['Radio'] = { category = 'phone', icon = 'police_radio' },
    ['Camera'] = { category = 'tool', icon = 'camera' },
    ['Speed Radar Gun'] = { category = 'tool', icon = 'speed_radar' },
    ['Body Camera'] = { category = 'tool', icon = 'body_camera' },
    ['Rugged Tablet'] = { category = 'phone', icon = 'rugged_tablet' },
    ['Handcuffs'] = { category = 'tool', icon = 'handcuffs' },
    ['Zip Ties'] = { category = 'tool', icon = 'zip_ties' },
    ['Medkit'] = { category = 'medical', icon = 'first_aid_kit' },
    ['Tourniquet'] = { category = 'medical', icon = 'tourniquet' },
    ['Naloxone'] = { category = 'medical', icon = 'naloxone' },
    ['Body Armor'] = { category = 'tool', icon = 'body_armor' },
    ['Pistol Ammo Box'] = { category = 'ammo', icon = 'pistol_ammo_box' },
    ['Rifle Ammo Box'] = { category = 'ammo', icon = 'rifle_ammo_box' },
    ['Shotgun Shells'] = { category = 'ammo', icon = 'shotgun_shells' },
    ['Casing'] = { category = 'evidence', icon = 'loaded_magazine' },
    ['Spent Casing'] = { category = 'evidence', icon = 'loaded_magazine' },
    ["Wallet with Driver's License"] = { category = 'id', icon = 'wallet_drivers_license' },
    ['Smartphone'] = { category = 'phone', icon = 'smartphone_notification' },
    ['House Keys'] = { category = 'misc', icon = 'house_keys' },
    ['Loose Change'] = { category = 'money', icon = 'loose_change' },
    ['Cash Roll'] = { category = 'money', icon = 'cash_roll' },
    ['Cigarettes'] = { category = 'misc', icon = 'cigarettes' },
    ['Gum or Mints'] = { category = 'food', icon = 'gum_or_mints' },
    ['Folded Store Receipt'] = { category = 'misc', icon = 'folded_store_receipt' },
    ['Vacuum-Sealed Cannabis'] = { category = 'drug', icon = 'vacuum_sealed_cannabis' },
    ['Cocaine Baggie'] = { category = 'drug', icon = 'cocaine_baggie' },
    ['Folding Pocket Knife'] = { category = 'weapon', icon = 'pocket_knife' },
    ['Glass Pipe'] = { category = 'drug', icon = 'glass_pipe' },
    ['Unlabelled Pills'] = { category = 'drug', icon = 'unlabelled_pills' },
    ['Prepaid Cell Phones'] = { category = 'phone', icon = 'prepaid_cell_phones' },
    ['Lock Picks'] = { category = 'tool', icon = 'lock_picks' },
    ['Brass Knuckles'] = { category = 'weapon', icon = 'brass_knuckles' },
    ['Syringe'] = { category = 'drug', icon = 'syringe' },
    ['Forged Government ID'] = { category = 'id', icon = 'forged_government_id' },
    ['Concealed Handgun'] = { category = 'weapon', icon = 'concealed_handgun' },
}

Items.PngKeys = {
    balaclava = true, ballistic_vest_plate = true, ballpoint_pen = true, bandage_pack = true,
    basic_tool_kit = true, baton = true, binoculars = true, blotter_paper = true, body_armor = true,
    body_camera = true, bolt_cutters = true, brass_knuckles = true, burnt_spoon = true, camera = true,
    cannabis_vape_cartridge = true, carbine_rifle = true, cash_brick = true, cash_roll = true,
    child_car_seat = true, cigarettes = true, cloned_or_stolen_credit_card = true, cocaine_baggie = true,
    coin_pocket = true, commuter_transit_pass = true, concealed_handgun = true, cordless_drill = true,
    credit_card_skimmer = true, disposable_face_mask = true, duct_and_electrical_tape = true,
    duty_pistol = true, earbuds_in_case = true, event_ticket = true, evidence_bags = true,
    explosive_device_component = true, fast_food_bag = true, fentanyl_foil = true, filed_serial_firearm = true,
    fingerprint_kit = true, first_aid_kit = true, fixed_blade_knife = true, flashlight = true,
    folded_pay_stub = true, folded_store_receipt = true, forged_government_id = true, glass_pipe = true,
    glass_punch = true, grocery_tote = true, gum_or_mints = true, gym_bag = true, halligan_bar = true,
    hand_drawn_property_map = true, hand_sanitizer = true, handcuffs = true, heat_sealed_baggies = true,
    heroin_bundle = true, homemade_suppressor = true, hoodie = true, house_keys = true,
    hydrocodone_pills = true, insulin_pen = true, jumper_cables = true, liquor_bottle = true,
    loaded_magazine = true, lock_picks = true, long_gun = true, loose_change = true,
    low_capacity_powerbank = true, medkit = true, mismatched_license_plate = true, modified_powerbank = true,
    motor_oil = true, naloxone = true, nightstick = true, obd_device = true, open_beer_can = true,
    oxycodone_pills = true, paperback_book = true, pcp_vial = true, pepper_spray = true,
    phone_charging_cable = true, pistol_ammo_box = true, pocket_knife = true, pocket_notebook_and_pen = true,
    police_radio = true, portable_power_bank = true, prepaid_cell_phones = true, pry_bar = true,
    pump_shotgun = true, registration_and_insurance = true, reusable_water_bottle = true,
    rifle_ammo_box = true, road_flares = true, roadside_safety_triangle = true, rugged_tablet = true,
    school_backpack = true, scraped_vin_tag = true, shop_towels = true, shotgun_shells = true,
    slim_jim = true, slim_notebook = true, small_flashlight = true, smartphone_notification = true,
    speed_radar = true, sunglasses_hard_case = true, sunglasses_soft_case = true, syringe = true,
    tactical_light = true, tampered_serial_handgun = true, taser = true, tire_inflator = true,
    tourniquet = true, tow_strap = true, tracker_device = true, traffic_cones = true, transit_pass = true,
    trunk_blanket = true, umbrella = true, unlabelled_pills = true, vacuum_sealed_cannabis = true,
    vehicle_title_paperwork = true, walkie_talkie_set = true, wallet_drivers_license = true,
    wallet_photo_id = true, windshield_phone_mount = true, work_gloves = true, work_id_lanyard = true,
    zip_ties = true,
}

local EverydayRules = {
    { 'photo id', 'wallet_photo_id' }, { "driver's license", 'wallet_drivers_license' },
    { 'registration and insurance', 'registration_and_insurance' }, { 'lockscreen', 'smartphone_notification' },
    { 'house keys', 'house_keys' }, { 'cigarettes', 'cigarettes' }, { 'ballpoint pen', 'ballpoint_pen' },
    { 'pocket notebook', 'pocket_notebook_and_pen' }, { 'slim notebook', 'slim_notebook' },
    { 'coin pocket', 'coin_pocket' }, { 'loose change', 'loose_change' },
    { 'commuter transit pass', 'commuter_transit_pass' }, { 'transit pass', 'transit_pass' },
    { 'soft case', 'sunglasses_soft_case' }, { 'hard case', 'sunglasses_hard_case' },
    { 'paperback', 'paperback_book' }, { 'event ticket', 'event_ticket' }, { 'insulin', 'insulin_pen' },
    { 'hand sanitizer', 'hand_sanitizer' }, { 'work id', 'work_id_lanyard' },
    { 'folded receipt', 'folded_store_receipt' }, { 'pay stub', 'folded_pay_stub' },
    { 'gum or mints', 'gum_or_mints' }, { 'low-capacity powerbank', 'low_capacity_powerbank' },
    { 'portable power bank', 'portable_power_bank' }, { 'earbuds', 'earbuds_in_case' },
    { 'face mask', 'disposable_face_mask' }, { 'bandage', 'bandage_pack' },
    { 'first aid kit', 'first_aid_kit' }, { 'charging cable', 'phone_charging_cable' },
    { 'tool kit', 'basic_tool_kit' }, { 'jumper cables', 'jumper_cables' },
    { 'tire inflator', 'tire_inflator' }, { 'safety triangle', 'roadside_safety_triangle' },
    { 'tow strap', 'tow_strap' }, { 'motor oil', 'motor_oil' }, { 'shop towels', 'shop_towels' },
    { 'water bottle', 'reusable_water_bottle' }, { 'school supplies', 'school_backpack' },
    { 'hoodie', 'hoodie' }, { 'fast-food bag', 'fast_food_bag' }, { 'umbrella', 'umbrella' },
    { 'phone mount', 'windshield_phone_mount' }, { 'flashlight', 'small_flashlight' },
    { 'work gloves', 'work_gloves' }, { 'blanket', 'trunk_blanket' }, { 'car seat', 'child_car_seat' },
    { 'gym bag', 'gym_bag' }, { 'grocery tote', 'grocery_tote' },
}

local EvidenceRules = {
    { 'duct tape', 'duct_and_electrical_tape' }, { 'tampered serial', 'tampered_serial_handgun' },
    { 'filed', 'filed_serial_firearm' }, { 'untraceable', 'filed_serial_firearm' },
    { 'long gun', 'long_gun' }, { 'handgun', 'concealed_handgun' }, { 'magazine', 'loaded_magazine' },
    { 'suppressor', 'homemade_suppressor' }, { 'vest plate', 'ballistic_vest_plate' },
    { 'explosive', 'explosive_device_component' }, { 'fentanyl', 'fentanyl_foil' },
    { 'spoon', 'burnt_spoon' }, { 'heroin', 'heroin_bundle' }, { 'cocaine', 'cocaine_baggie' },
    { 'pcp', 'pcp_vial' }, { 'oxycodone', 'oxycodone_pills' }, { 'hydrocodone', 'hydrocodone_pills' },
    { 'vape', 'cannabis_vape_cartridge' }, { 'cannabis oil', 'cannabis_vape_cartridge' },
    { 'cannabis', 'vacuum_sealed_cannabis' }, { 'forged', 'forged_government_id' },
    { 'skimm', 'credit_card_skimmer' }, { 'credit card', 'cloned_or_stolen_credit_card' },
    { 'title paperwork', 'vehicle_title_paperwork' }, { 'sealed bundle', 'cash_brick' },
    { 'sealed brick', 'cash_brick' }, { 'roll of', 'cash_roll' },
    { 'folding pocket knife', 'pocket_knife' }, { 'fixed-blade', 'fixed_blade_knife' },
    { 'brass knuckles', 'brass_knuckles' }, { 'baton', 'baton' }, { 'pepper spray', 'pepper_spray' },
    { 'glass pipe', 'glass_pipe' }, { 'syringe', 'syringe' }, { 'blotter', 'blotter_paper' },
    { 'baggies', 'heat_sealed_baggies' }, { 'pills', 'unlabelled_pills' }, { 'tablets', 'unlabelled_pills' },
    { 'slim jim', 'slim_jim' }, { 'lock pick', 'lock_picks' }, { 'lockpick', 'lock_picks' },
    { 'bolt cutters', 'bolt_cutters' }, { 'pry bar', 'pry_bar' }, { 'glass-punch', 'glass_punch' },
    { 'cordless drill', 'cordless_drill' }, { 'obd', 'obd_device' },
    { 'license plate', 'mismatched_license_plate' }, { 'vin ', 'scraped_vin_tag' },
    { 'ski mask', 'balaclava' }, { 'balaclava', 'balaclava' }, { 'prepaid', 'prepaid_cell_phones' },
    { 'walkie', 'walkie_talkie_set' }, { 'modified wiring', 'modified_powerbank' },
    { 'tracker', 'tracker_device' }, { 'hand-drawn map', 'hand_drawn_property_map' },
    { 'beer', 'open_beer_can' }, { 'liquor', 'liquor_bottle' },
}

local function catalogIcon(name)
    if name == nil then
        return nil
    end
    local want = tostring(name):lower()
    for itemName, rec in pairs(Items.Catalog) do
        if itemName:lower() == want then
            return rec.icon
        end
    end
    return nil
end

function Items.EvidenceKey(name)
    if name == nil or tostring(name) == '' then
        return ''
    end
    local t = tostring(name):lower() .. ' '
    for i = 1, #EverydayRules do
        if t:find(EverydayRules[i][1], 1, true) then
            return EverydayRules[i][2]
        end
    end
    for i = 1, #EvidenceRules do
        if t:find(EvidenceRules[i][1], 1, true) then
            return EvidenceRules[i][2]
        end
    end
    return ''
end

function Items.IconFor(name, explicitIcon)
    local Icons = DelibInventory.Icons
    local candidates = Icons.Candidates(name, explicitIcon)
    local mapped = catalogIcon(name)
    if mapped and mapped ~= '' then
        table.insert(candidates, 1, mapped)
    end
    local evidence = Items.EvidenceKey(name)
    if evidence ~= '' then
        candidates[#candidates + 1] = evidence
    end
    for i = 1, #candidates do
        local key = candidates[i]
        if Items.PngKeys[key] then
            return key
        end
    end
    return nil
end

function Items.HasPng(key)
    return key ~= nil and Items.PngKeys[key] == true
end
