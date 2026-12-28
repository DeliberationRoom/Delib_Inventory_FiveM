DelibInventory = DelibInventory or {}

local Categories = {}
DelibInventory.Categories = Categories

Categories.Misc = 'misc'
Categories.Evidence = 'evidence'
Categories.Weapon = 'weapon'
Categories.Drug = 'drug'
Categories.Ammo = 'ammo'
Categories.Money = 'money'
Categories.Id = 'id'
Categories.Phone = 'phone'
Categories.Medical = 'medical'
Categories.Alcohol = 'alcohol'
Categories.Tool = 'tool'
Categories.Food = 'food'

local function has(s, parts)
    for i = 1, #parts do
        if s:find(parts[i], 1, true) then
            return true
        end
    end
    return false
end

function Categories.Normalize(category)
    local c = tostring(category or ''):gsub('^%s+', ''):gsub('%s+$', ''):lower()
    if c == '' then
        return Categories.Misc
    end
    return c
end

function Categories.OfName(name)
    local n = tostring(name or ''):lower()
    if has(n, { 'evidence', 'fingerprint', 'latent print', 'swab', 'casing', 'bag' }) then
        return Categories.Evidence
    end
    if has(n, { 'pistol', 'gun', 'knife', 'rifle', 'shotgun', 'weapon', 'machete', 'revolver' }) then
        return Categories.Weapon
    end
    if has(n, { 'weed', 'cocaine', 'meth', 'heroin', 'drug', 'narcotic', 'pill', 'marijuana', 'cannabis', 'fentanyl', 'crack' }) then
        return Categories.Drug
    end
    if has(n, { 'ammo', 'round', 'bullet', 'cartridge', 'magazine' }) then
        return Categories.Ammo
    end
    if has(n, { 'cash', 'money', 'dollar', 'wallet' }) then
        return Categories.Money
    end
    if has(n, { 'license', 'licence', 'id card', 'passport', 'badge', 'permit' }) then
        return Categories.Id
    end
    if has(n, { 'phone', 'burner' }) then
        return Categories.Phone
    end
    if has(n, { 'bandage', 'medkit', 'insulin', 'inhaler', 'medication', 'medicine', 'first aid' }) then
        return Categories.Medical
    end
    if has(n, { 'beer', 'alcohol', 'wine', 'vodka', 'whiskey', 'liquor' }) then
        return Categories.Alcohol
    end
    if has(n, { 'flare', 'cone', 'flashlight', 'cuff', 'tool', 'crowbar', 'jack' }) then
        return Categories.Tool
    end
    if has(n, { 'water', 'sandwich', 'burger', 'coffee', 'donut', 'snack' }) then
        return Categories.Food
    end
    return Categories.Misc
end

function Categories.DefaultWeight(category)
    local c = Categories.Normalize(category)
    if c == Categories.Weapon then return 1.2 end
    if c == Categories.Ammo then return 0.3 end
    if c == Categories.Drug then return 0.1 end
    if c == Categories.Alcohol then return 0.5 end
    if c == Categories.Money then return 0.05 end
    if c == Categories.Evidence then return 0.2 end
    if c == Categories.Tool then return 0.6 end
    if c == Categories.Food then return 0.3 end
    if c == Categories.Phone then return 0.2 end
    if c == Categories.Medical then return 0.3 end
    return 0.2
end

function Categories.Label(category)
    local c = Categories.Normalize(category)
    if c == Categories.Evidence then return 'Evidence' end
    if c == Categories.Weapon then return 'Weapon' end
    if c == Categories.Drug then return 'Narcotic' end
    if c == Categories.Ammo then return 'Ammunition' end
    if c == Categories.Money then return 'Cash' end
    if c == Categories.Id then return 'Document' end
    if c == Categories.Phone then return 'Phone' end
    if c == Categories.Medical then return 'Medical' end
    if c == Categories.Alcohol then return 'Alcohol' end
    if c == Categories.Tool then return 'Equipment' end
    if c == Categories.Food then return 'Food' end
    return c:sub(1, 1):upper() .. c:sub(2)
end
