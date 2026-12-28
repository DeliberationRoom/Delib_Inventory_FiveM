DelibInventory = DelibInventory or {}

local Hotbar = {}
DelibInventory.Hotbar = Hotbar

Hotbar.SlotCount = 5

local Item = DelibInventory.Item
local Categories = DelibInventory.Categories

function Hotbar.KeyOf(stack)
    if not stack then
        return nil
    end
    if Item.IsUnique(stack) then
        return 'E:' .. tostring(stack.evidenceId):gsub('^%s+', ''):gsub('%s+$', ''):lower()
    end
    return 'N:' .. tostring(stack.name or ''):gsub('^%s+', ''):gsub('%s+$', ''):lower() .. '|' .. Categories.Normalize(stack.category)
end

local function matches(key, stack)
    return stack ~= nil and key ~= nil and Hotbar.KeyOf(stack) == key
end

function Hotbar.New()
    return setmetatable({ keys = {} }, { __index = Hotbar })
end

function Hotbar:KeyAt(slot)
    if slot == nil or slot < 1 or slot > Hotbar.SlotCount then
        return nil
    end
    return self.keys[slot]
end

function Hotbar:IsAssigned(slot)
    return self:KeyAt(slot) ~= nil
end

function Hotbar:Assign(slot, item)
    local key = Hotbar.KeyOf(item)
    if slot < 1 or slot > Hotbar.SlotCount or key == nil or (item.count or 0) <= 0 then
        return false
    end
    for i = 1, Hotbar.SlotCount do
        if self.keys[i] == key then
            self.keys[i] = nil
        end
    end
    self.keys[slot] = key
    return true
end

function Hotbar:AutoAssign(item)
    local key = Hotbar.KeyOf(item)
    if key == nil or (item.count or 0) <= 0 then
        return nil
    end
    for i = 1, Hotbar.SlotCount do
        if self.keys[i] == key then
            return i
        end
    end
    for i = 1, Hotbar.SlotCount do
        if self.keys[i] == nil then
            self.keys[i] = key
            return i
        end
    end
    return nil
end

function Hotbar:AnyAssigned()
    for i = 1, Hotbar.SlotCount do
        if self.keys[i] ~= nil then
            return true
        end
    end
    return false
end

function Hotbar:Clear(slot)
    if slot >= 1 and slot <= Hotbar.SlotCount then
        self.keys[slot] = nil
    end
end

function Hotbar:ClearAll()
    for i = 1, Hotbar.SlotCount do
        self.keys[i] = nil
    end
end

function Hotbar:Swap(a, b)
    if a < 1 or b < 1 or a > Hotbar.SlotCount or b > Hotbar.SlotCount or a == b then
        return false
    end
    self.keys[a], self.keys[b] = self.keys[b], self.keys[a]
    return true
end

function Hotbar:Resolve(slot, inv)
    local key = self:KeyAt(slot)
    if key == nil or not inv then
        return nil, nil
    end
    for i = 1, inv.slotCount do
        if matches(key, inv:Get(i)) then
            return inv:Get(i), i
        end
    end
    return nil, nil
end

function Hotbar:CountOf(slot, inv)
    local key = self:KeyAt(slot)
    if key == nil or not inv then
        return 0
    end
    local n = 0
    for i = 1, inv.slotCount do
        local s = inv:Get(i)
        if matches(key, s) then
            n = n + s.count
        end
    end
    return n
end

function Hotbar:Sync(inv)
    local cleared = 0
    for i = 1, Hotbar.SlotCount do
        if self.keys[i] ~= nil and self:CountOf(i, inv) <= 0 then
            self.keys[i] = nil
            cleared = cleared + 1
        end
    end
    return cleared
end

function Hotbar:Snapshot(inv)
    local slots = {}
    for i = 1, Hotbar.SlotCount do
        local stack = inv and self:Resolve(i, inv) or nil
        slots[tostring(i)] = {
            key = self.keys[i],
            assigned = self.keys[i] ~= nil,
            count = inv and self:CountOf(i, inv) or 0,
            item = stack and {
                name = stack.name,
                count = inv and self:CountOf(i, inv) or stack.count,
                category = stack.category,
                unitWeight = stack.unitWeight,
                evidenceId = stack.evidenceId,
                caseNumber = stack.caseNumber,
                stage = stack.stage,
                meta = stack.meta,
            } or nil,
        }
    end
    return slots
end

function Hotbar.NewUseState()
    return { activeSlot = 0, activeName = '', kind = '' }
end

local function itemKind(item)
    if not item then
        return ''
    end
    local meta = item.meta or item
    local use = tostring((meta and meta.use) or item.use or ''):lower()
    if use == 'weapon' or (item.category == 'weapon') or (meta and meta.weaponHash and meta.weaponHash ~= '') then
        return 'weapon'
    end
    if use == 'holdtool' or (DelibInventory.Tools and DelibInventory.Tools.IsHoldTool(item.name)) then
        return 'tool'
    end
    return 'item'
end

--- Decide what a hotbar key press should do. Re-pressing the active weapon/tool slot holsters or stows.
function Hotbar.Press(state, slot, item)
    state = state or Hotbar.NewUseState()
    slot = tonumber(slot) or 0
    if slot < 1 or slot > Hotbar.SlotCount or not item then
        return 'none', state
    end
    local kind = itemKind(item)
    if state.activeSlot == slot and (kind == 'weapon' or kind == 'tool') then
        state.activeSlot = 0
        state.activeName = ''
        state.kind = ''
        return (kind == 'weapon') and 'holster' or 'stow', state
    end
    state.activeSlot = slot
    state.activeName = item.name or ''
    state.kind = kind
    if kind == 'weapon' then
        return 'equip', state
    end
    if kind == 'tool' then
        return 'hold', state
    end
    return 'use', state
end

function Hotbar:Serialize()
    local out = {}
    for i = 1, Hotbar.SlotCount do
        out[i] = self.keys[i]
    end
    return out
end

function Hotbar.Deserialize(data)
    local h = Hotbar.New()
    if type(data) ~= 'table' then
        return h
    end
    for i = 1, Hotbar.SlotCount do
        local key = data[i] or data[tostring(i)]
        if type(key) == 'string' and key ~= '' then
            h.keys[i] = key
        end
    end
    return h
end
