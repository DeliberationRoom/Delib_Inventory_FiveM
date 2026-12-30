DelibInventory = DelibInventory or {}

local Gear = {}
DelibInventory.Gear = Gear

local Item = DelibInventory.Item
local Categories = DelibInventory.Categories

Gear.IssuedKey = 'issued'

function Gear.ResolveHash(weapon)
    if weapon == nil then
        return 0
    end
    local w = tostring(weapon):gsub('^%s+', ''):gsub('%s+$', '')
    if w == '' then
        return 0
    end
    if w:upper():sub(1, 7) == 'WEAPON_' then
        w = w:sub(8):gsub('_', '')
    end
    local hashes = DelibInventory.WeaponHashes
    for name, hash in pairs(hashes) do
        if name:lower() == w:lower() then
            return hash
        end
    end
    if w:lower():sub(1, 2) == '0x' then
        return tonumber(w:sub(3), 16) or 0
    end
    return tonumber(w) or 0
end

function Gear.DefaultLines()
    return {
        '# DELIB_Inventory armory gear. One item per line.',
        '# tab|name|category|weight kg|issue qty|standard issue (1/0)|weapon name or hash|ammo|use|extra k=v;k=v',
        'Weapons|Combat Pistol|weapon|1.0|1|1|CombatPistol|48|weapon|icon=duty_pistol',
        'Weapons|Stun Gun|weapon|0.4|1|1|StunGun|1|weapon|icon=taser',
        'Weapons|Nightstick|weapon|0.5|1|1|Nightstick|0|weapon|icon=nightstick',
        'Weapons|Carbine Rifle|weapon|3.0|1|0|CarbineRifle|90|weapon|icon=carbine_rifle',
        'Weapons|Pump Shotgun|weapon|3.0|1|0|PumpShotgun|24|weapon|icon=pump_shotgun',
        'Lights|Flashlight|weapon|0.3|1|1|Flashlight|0|weapon|icon=flashlight',
        'Lights|Tactical Light|tool|0.2|1|0||0|tactlight|icon=tactical_light',
        'Tools|Slim Jim|tool|0.3|1|1||||icon=slim_jim',
        'Tools|Pry Bar|tool|2.0|1|0||||icon=pry_bar',
        'Tools|Halligan Bar|tool|3.5|1|0||||icon=halligan_bar',
        'Tools|Fingerprint Kit|tool|1.0|1|1||||icon=fingerprint_kit',
        'Tools|Evidence Bags|tool|0.1|5|1||||icon=evidence_bags',
        'Tools|Traffic Cones|tool|1.0|3|0||||icon=traffic_cones',
        'Tools|Road Flares|tool|0.2|5|0||||icon=road_flares',
        'Tools|Spike Strip|tool|4.0|1|0||0|spikes|',
        'Tools|Binoculars|tool|0.6|1|0||||icon=binoculars',
        'Tools|Radio|phone|0.3|1|1|||radio|icon=police_radio',
        'Tools|Camera|tool|0.8|1|0||||icon=camera',
        'Tools|Speed Radar Gun|tool|1.2|1|0||||icon=speed_radar',
        'Tools|Body Camera|tool|0.3|1|0||||icon=body_camera',
        'Tools|Rugged Tablet|phone|0.6|1|0|||tablet|icon=rugged_tablet',
        'Tools|Handcuffs|tool|0.3|2|1||||icon=handcuffs',
        'Tools|Zip Ties|tool|0.1|10|0||||icon=zip_ties',
        'Medical|Medkit|medical|1.0|1|1||0|heal|consume=1;heal=100;icon=first_aid_kit',
        'Medical|Tourniquet|medical|0.2|1|0||0|heal|consume=1;heal=25;icon=tourniquet',
        'Medical|Naloxone|medical|0.1|2|0||0||consume=0;icon=naloxone',
        'Armor/Ammo|Body Armor|tool|3.0|1|1||0|armor|consume=1;icon=body_armor',
        'Armor/Ammo|Pistol Ammo Box|ammo|0.5|1|1||0|ammo|consume=1;ammoType=pistol;ammoQty=48;icon=pistol_ammo_box',
        'Armor/Ammo|Rifle Ammo Box|ammo|0.8|1|1||0|ammo|consume=1;ammoType=rifle;ammoQty=60;icon=rifle_ammo_box',
        'Armor/Ammo|Shotgun Shells|ammo|0.6|1|1||0|ammo|consume=1;ammoType=shotgun;ammoQty=16;icon=shotgun_shells',
    }
end

local function trim(s)
    return (tostring(s or ''):gsub('^%s+', ''):gsub('%s+$', ''))
end

function Gear.Parse(lines)
    local list = {}
    if type(lines) ~= 'table' then
        return list
    end
    for i = 1, #lines do
        local line = trim(lines[i])
        if line ~= '' and line:sub(1, 1) ~= '#' and line:sub(1, 1) ~= ';' then
            local f = {}
            for part in (line .. '|'):gmatch('(.-)|') do
                f[#f + 1] = part
            end
            if #f >= 5 then
                local g = {
                    tab = trim(f[1]),
                    name = trim(f[2]),
                    extra = {},
                }
                if g.tab ~= '' and g.name ~= '' then
                    local cat = trim(f[3])
                    g.category = cat == '' and Categories.OfName(g.name) or Categories.Normalize(cat)
                    local w = tonumber(trim(f[4]))
                    if w ~= nil and w >= 0 then
                        g.weight = w
                        local q = tonumber(trim(f[5]))
                        g.qty = (q and q > 0) and math.floor(q) or 1
                        g.standard = trim(f[6]) == '1'
                        g.weapon = trim(f[7])
                        local a = tonumber(trim(f[8]))
                        g.ammo = (a and a > 0) and math.floor(a) or 0
                        g.use = trim(f[9]):lower()
                        if g.weapon ~= '' then
                            g.qty = 1
                        end
                        if f[10] and f[10] ~= '' then
                            for pair in (f[10] .. ';'):gmatch('(.-);') do
                                local eq = pair:find('=', 1, true)
                                if eq and eq > 1 then
                                    g.extra[trim(pair:sub(1, eq - 1))] = trim(pair:sub(eq + 1))
                                end
                            end
                        end
                        list[#list + 1] = g
                    end
                end
            end
        end
    end
    return list
end

function Gear.Tabs(items)
    local tabs, seen = {}, {}
    for i = 1, #items do
        local t = items[i].tab
        local key = t:lower()
        if not seen[key] then
            seen[key] = true
            tabs[#tabs + 1] = t
        end
    end
    return tabs
end

function Gear.ToMeta(g)
    local m = {}
    for k, v in pairs(g.extra or {}) do
        m[k] = v
    end
    m.issued = 'armory'
    if g.weapon and g.weapon ~= '' then
        local h = Gear.ResolveHash(g.weapon)
        m.weaponHash = h ~= 0 and tostring(h) or g.weapon
        m.ammo = tostring(g.ammo or 0)
    end
    if g.use and g.use ~= '' then
        m.use = g.use
    end
    if (m.icon == nil or m.icon == '') and DelibInventory.Items then
        local icon = DelibInventory.Items.IconFor(g.name, nil)
        if icon then
            m.icon = icon
        end
    end
    return m
end

function Gear.ToStack(g, count)
    return Item.Create(g.name, count or g.qty or 1, g.category, g.weight, 'Armory', Gear.ToMeta(g))
end

function Gear.Issue(inv, g, count)
    if not inv or not g or (count or 0) <= 0 then
        return math.max(0, count or 0)
    end
    return inv:AddStack(Gear.ToStack(g, count))
end

function Gear.StandardIssue(inv, catalog, notIssued)
    local done = {}
    for i = 1, #catalog do
        local g = catalog[i]
        if g.standard and inv:CountOf(g.name) <= 0 then
            local left = Gear.Issue(inv, g, g.qty)
            if left == 0 then
                done[#done + 1] = g.name
            else
                if left < g.qty then
                    done[#done + 1] = g.name
                end
                if notIssued then
                    notIssued[#notIssued + 1] = g.name
                end
            end
        end
    end
    return done
end

function Gear.IsIssued(stack)
    return stack ~= nil and stack.meta ~= nil and stack.meta[Gear.IssuedKey] ~= nil
end

function Gear.ReturnAll(inv)
    local n = 0
    for i = 1, inv.slotCount do
        local s = inv:Get(i)
        if Gear.IsIssued(s) then
            n = n + s.count
            inv:Take(i, s.count)
        end
    end
    return n
end

function Gear.FillArmory(shelf, catalog, tab)
    shelf:Clear()
    local slot = 1
    for i = 1, #catalog do
        local g = catalog[i]
        if g.tab:lower() == tostring(tab or ''):lower() then
            if slot > shelf.slotCount then
                break
            end
            shelf:PlaceAt(slot, Gear.ToStack(g, g.qty), g.qty)
            slot = slot + 1
        end
    end
end

function Gear.Find(catalog, name)
    local want = tostring(name or ''):lower()
    for i = 1, #catalog do
        if catalog[i].name:lower() == want then
            return catalog[i]
        end
    end
    return nil
end

Gear.Catalog = Gear.Parse(Gear.DefaultLines())
