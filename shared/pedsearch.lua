DelibInventory = DelibInventory or {}

local PedSearch = {}
DelibInventory.PedSearch = PedSearch

local Inventory = DelibInventory.Inventory
local Access = DelibInventory.Access
local Item = DelibInventory.Item

PedSearch.Everyday = {
    { name = "Wallet with Driver's License", category = 'id', weight = 0.08, chance = 92, count = 1, icon = 'wallet_drivers_license' },
    { name = 'Smartphone', category = 'phone', weight = 0.18, chance = 86, count = 1, icon = 'smartphone_notification' },
    { name = 'House Keys', category = 'misc', weight = 0.06, chance = 80, count = 1, icon = 'house_keys' },
    { name = 'Loose Change', category = 'money', weight = 0.02, chance = 74, countMin = 1, countMax = 8, icon = 'loose_change' },
    { name = 'Cash Roll', category = 'money', weight = 0.04, chance = 42, countMin = 1, countMax = 3, icon = 'cash_roll' },
    { name = 'Cigarettes', category = 'misc', weight = 0.03, chance = 34, count = 1, icon = 'cigarettes' },
    { name = 'Gum or Mints', category = 'food', weight = 0.02, chance = 28, count = 1, icon = 'gum_or_mints' },
    { name = 'Folded Store Receipt', category = 'misc', weight = 0.01, chance = 24, count = 1, icon = 'folded_store_receipt' },
}

PedSearch.Contraband = {
    { name = 'Vacuum-Sealed Cannabis', category = 'drug', weight = 0.08, chance = 12, count = 1, icon = 'vacuum_sealed_cannabis' },
    { name = 'Cocaine Baggie', category = 'drug', weight = 0.04, chance = 8, count = 1, icon = 'cocaine_baggie' },
    { name = 'Folding Pocket Knife', category = 'weapon', weight = 0.12, chance = 10, count = 1, icon = 'pocket_knife' },
    { name = 'Spent Casing', category = 'evidence', weight = 0.02, chance = 7, count = 1, icon = 'loaded_magazine', evidence = true },
    { name = 'Glass Pipe', category = 'drug', weight = 0.05, chance = 6, count = 1, icon = 'glass_pipe' },
    { name = 'Unlabelled Pills', category = 'drug', weight = 0.03, chance = 6, countMin = 1, countMax = 4, icon = 'unlabelled_pills' },
    { name = 'Prepaid Cell Phones', category = 'phone', weight = 0.16, chance = 6, count = 1, icon = 'prepaid_cell_phones' },
    { name = 'Lock Picks', category = 'tool', weight = 0.08, chance = 5, count = 1, icon = 'lock_picks' },
    { name = 'Brass Knuckles', category = 'weapon', weight = 0.22, chance = 5, count = 1, icon = 'brass_knuckles' },
    { name = 'Syringe', category = 'drug', weight = 0.02, chance = 4, count = 1, icon = 'syringe' },
    { name = 'Forged Government ID', category = 'id', weight = 0.02, chance = 4, count = 1, icon = 'forged_government_id' },
    { name = 'Concealed Handgun', category = 'weapon', weight = 0.85, chance = 4, count = 1, icon = 'concealed_handgun' },
}

local function rng(seed)
    local state = math.floor(tonumber(seed) or 1) % 2147483647
    if state <= 0 then
        state = state + 2147483646
    end
    return function()
        state = (state * 48271) % 2147483647
        return state / 2147483647
    end
end

local function roll(nextRand, chance)
    return (nextRand() * 100) < (tonumber(chance) or 0)
end

local function countFor(spec, nextRand)
    if spec.countMin and spec.countMax then
        local span = spec.countMax - spec.countMin
        return spec.countMin + math.floor(nextRand() * (span + 1))
    end
    return spec.count or 1
end

function PedSearch.SeedFor(netId)
    local id = Access.NormalizeNetId(netId) or 1
    return (id * 1103515245 + 12345) % 2147483647
end

function PedSearch.ContainerId(netId)
    return Access.PedContainerId(netId)
end

function PedSearch.NewInventory()
    local columns = (Config and Config.PedSearchColumns) or 4
    local rows = (Config and Config.PedSearchRows) or 3
    local maxWeight = (Config and Config.PedSearchMaxWeight) or 8.0
    local maxStack = (Config and Config.MaxStack) or 99
    return Inventory.New(columns, rows, maxWeight, maxStack)
end

function PedSearch.GenerateItems(netId)
    local id = Access.NormalizeNetId(netId)
    if not id then
        return {}
    end
    local nextRand = rng(PedSearch.SeedFor(id))
    local items = {}
    local index = 0
    for i = 1, #PedSearch.Everyday do
        local spec = PedSearch.Everyday[i]
        if roll(nextRand, spec.chance) then
            index = index + 1
            items[#items + 1] = {
                name = spec.name,
                count = countFor(spec, nextRand),
                category = spec.category,
                weight = spec.weight,
                icon = spec.icon,
                evidence = spec.evidence == true,
                index = index,
            }
        end
    end
    for i = 1, #PedSearch.Contraband do
        local spec = PedSearch.Contraband[i]
        if roll(nextRand, spec.chance) then
            index = index + 1
            items[#items + 1] = {
                name = spec.name,
                count = countFor(spec, nextRand),
                category = spec.category,
                weight = spec.weight,
                icon = spec.icon,
                evidence = spec.evidence == true,
                index = index,
            }
        end
    end
    if #items == 0 then
        items[1] = {
            name = 'Loose Change',
            count = 1,
            category = 'money',
            weight = 0.02,
            icon = 'loose_change',
            evidence = false,
            index = 1,
        }
    end
    return items
end

function PedSearch.Fill(inv, netId)
    local id = Access.NormalizeNetId(netId)
    if not inv or not id then
        return inv
    end
    inv:Clear()
    local items = PedSearch.GenerateItems(id)
    for i = 1, #items do
        local spec = items[i]
        local meta = { icon = spec.icon, description = 'Found during a pocket search.' }
        if spec.evidence then
            meta.evidenceId = ('PED-%d-%02d'):format(id, spec.index)
            meta.stage = 'found'
            meta.caseNumber = ('PS-%d'):format(id)
        end
        inv:Add(spec.name, spec.count, spec.category, spec.weight, 'ped_search', meta)
    end
    return inv
end

function PedSearch.CreateContainer(netId)
    local inv = PedSearch.NewInventory()
    PedSearch.Fill(inv, netId)
    return inv
end

function PedSearch.Signature(inv)
    if not inv then
        return ''
    end
    local parts = {}
    for i = 1, inv.slotCount do
        local stack = inv:Get(i)
        if stack then
            parts[#parts + 1] = table.concat({
                tostring(i),
                stack.name,
                tostring(stack.count),
                tostring(stack.evidenceId or ''),
            }, ':')
        end
    end
    return table.concat(parts, '|')
end

function PedSearch.ItemFromStack(stack)
    return stack and Item.ToDictionary(stack) or nil
end
