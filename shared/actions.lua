DelibInventory = DelibInventory or {}

local Actions = {}
DelibInventory.Actions = Actions

local Categories = DelibInventory.Categories
local Item = DelibInventory.Item

Actions.Use = 'use'
Actions.Inspect = 'inspect'
Actions.Drop = 'drop'
Actions.Split = 'split'
Actions.Transfer = 'transfer'
Actions.HotbarRow = 'hotbar'
Actions.CustomPrefix = 'custom:'

local function trimLower(s)
    return tostring(s or ''):gsub('^%s+', ''):gsub('%s+$', ''):lower()
end

--- Resolve the use type for an item dictionary or stack snapshot.
--- Catalog `use` wins; Radio falls back to `radio` so already-issued items stay usable.
function Actions.ResolveUse(dict)
    if type(dict) ~= 'table' then
        return ''
    end
    local use = trimLower(dict.use)
    if use == '' and type(dict.meta) == 'table' then
        use = trimLower(dict.meta.use)
    end
    if use ~= '' then
        return use
    end
    local name = dict.name or ''
    if DelibInventory.Tools and DelibInventory.Tools.IsHoldTool(name) then
        return 'holdtool'
    end
    if trimLower(name) == 'radio' then
        return 'radio'
    end
    return ''
end

function Actions.IsConsumable(stack)
    if not stack then
        return false
    end
    local v = stack.meta and stack.meta.consume
    if v ~= nil then
        return v == '1'
    end
    local c = Categories.Normalize(stack.category)
    return c == Categories.Medical or c == Categories.Food
end

function Actions.MenuFor(stack, panel, storageOpen, customLabels, allowHotbar, storageName)
    local list = {}
    if not stack then
        return list
    end
    storageName = storageName or 'trunk'
    list[#list + 1] = { id = Actions.Use, label = 'Use' }
    list[#list + 1] = { id = Actions.Inspect, label = 'Inspect' }
    if stack.count > 1 then
        list[#list + 1] = { id = Actions.Split, label = 'Split / Half' }
    end
    if storageOpen then
        local label = panel == 'player' and ('Transfer to ' .. storageName) or 'Transfer to inventory'
        list[#list + 1] = { id = Actions.Transfer, label = label }
    end
    if type(customLabels) == 'table' then
        for i = 1, #customLabels do
            list[#list + 1] = { id = Actions.CustomPrefix .. tostring(i), label = customLabels[i] }
        end
    end
    if allowHotbar then
        list[#list + 1] = { id = Actions.HotbarRow, label = 'Hotbar' }
    end
    list[#list + 1] = { id = Actions.Drop, label = 'Drop', danger = true }
    return list
end

function Actions.DescriptionOf(stack)
    if not stack then
        return ''
    end
    local d = stack.meta and stack.meta.description
    if d and tostring(d):gsub('%s+', '') ~= '' then
        return tostring(d):gsub('^%s+', ''):gsub('%s+$', '')
    end
    local c = Categories.Normalize(stack.category)
    if c == Categories.Evidence then
        return 'Collected evidence. Keep the chain of custody intact.'
    end
    if c == Categories.Weapon then
        return 'Duty weapon. Assign it to the hotbar to draw it quickly.'
    end
    if c == Categories.Ammo then
        return 'Ammunition. Use it with a matching weapon in hand.'
    end
    if c == Categories.Medical then
        return 'Medical supplies.'
    end
    if c == Categories.Tool then
        return 'Patrol equipment.'
    end
    return ''
end

function Actions.Describe(stack)
    if not stack then
        return ''
    end
    local parts = {
        stack.name .. ' x' .. tostring(stack.count),
        Categories.Label(stack.category),
        string.format('%.2f kg', Item.Weight(stack)):gsub('0 kg', ' kg'),
    }
    if stack.caseNumber and stack.caseNumber ~= '' then
        parts[#parts + 1] = 'case ' .. stack.caseNumber
    end
    if stack.evidenceId and stack.evidenceId ~= '' then
        parts[#parts + 1] = 'evidence ' .. stack.evidenceId
    end
    if stack.stage and stack.stage ~= '' then
        parts[#parts + 1] = stack.stage
    end
    for k, v in pairs(stack.meta or {}) do
        parts[#parts + 1] = k .. ': ' .. tostring(v)
    end
    return table.concat(parts, '  |  ')
end
