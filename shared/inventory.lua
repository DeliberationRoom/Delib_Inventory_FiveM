DelibInventory = DelibInventory or {}

local Inventory = {}
DelibInventory.Inventory = Inventory

local Item = DelibInventory.Item

function Inventory.New(columns, rows, maxWeight, maxStack)
    local inv = {
        columns = math.max(1, tonumber(columns) or 5),
        rows = math.max(1, tonumber(rows) or 5),
        maxWeight = tonumber(maxWeight) or 0,
        maxStack = math.max(1, tonumber(maxStack) or 99),
        slots = {},
    }
    inv.slotCount = inv.columns * inv.rows
    return setmetatable(inv, { __index = Inventory })
end

function Inventory:Get(slot)
    if slot == nil or slot < 1 or slot > self.slotCount then
        return nil
    end
    return self.slots[slot]
end

function Inventory:UsedSlots()
    local n = 0
    for i = 1, self.slotCount do
        if self.slots[i] ~= nil then
            n = n + 1
        end
    end
    return n
end

function Inventory:TotalWeight()
    local w = 0
    for i = 1, self.slotCount do
        if self.slots[i] ~= nil then
            w = w + Item.Weight(self.slots[i])
        end
    end
    return w
end

function Inventory:MaxStackOf(stack)
    if not stack then
        return self.maxStack
    end
    if Item.IsUnique(stack) or (stack.meta and stack.meta.weaponHash and stack.meta.weaponHash ~= '') then
        return 1
    end
    return self.maxStack
end

function Inventory:WeightRoom(item, wanted)
    wanted = tonumber(wanted) or 0
    if wanted <= 0 then
        return 0
    end
    if self.maxWeight <= 0 or (item.unitWeight or 0) <= 0 then
        return wanted
    end
    local free = self.maxWeight - self:TotalWeight()
    local n = math.floor((free + 0.0001) / item.unitWeight)
    if n < 0 then
        n = 0
    end
    if n > wanted then
        n = wanted
    end
    return n
end

function Inventory:ForceSet(slot, stack)
    if slot >= 1 and slot <= self.slotCount then
        self.slots[slot] = stack
    end
end

function Inventory:AddStack(item)
    if not item or item.name == nil or item.name == '' or (item.count or 0) <= 0 then
        return item and math.max(0, item.count or 0) or 0
    end
    local wanted = item.count
    local allowed = self:WeightRoom(item, wanted)
    local left = allowed
    local cap = self:MaxStackOf(item)
    for i = 1, self.slotCount do
        if left <= 0 then
            break
        end
        local s = self.slots[i]
        if s and s.count < cap and Item.CanStackWith(s, item) then
            local put = math.min(cap - s.count, left)
            s.count = s.count + put
            left = left - put
        end
    end
    for i = 1, self.slotCount do
        if left <= 0 then
            break
        end
        if self.slots[i] == nil then
            local put = math.min(cap, left)
            self.slots[i] = Item.CloneWithCount(item, put)
            left = left - put
        end
    end
    return wanted - (allowed - left)
end

function Inventory:Add(name, count, category, weight, source, meta)
    return self:AddStack(Item.Create(name, count, category, weight, source, meta))
end

function Inventory:PlaceAt(slot, item, count)
    if slot < 1 or slot > self.slotCount or not item or (count or 0) <= 0 then
        return 0
    end
    local t = self.slots[slot]
    local cap = self:MaxStackOf(item)
    local room
    if t == nil then
        room = cap
    elseif Item.CanStackWith(t, item) then
        room = cap - t.count
    else
        return 0
    end
    local put = math.min(math.min(room, count), self:WeightRoom(item, count))
    if put <= 0 then
        return 0
    end
    if t == nil then
        self.slots[slot] = Item.CloneWithCount(item, put)
    else
        t.count = t.count + put
    end
    return put
end

function Inventory:Take(slot, count)
    local s = self:Get(slot)
    if not s or (count or 0) <= 0 then
        return nil
    end
    local take = math.min(count, s.count)
    local taken = Item.CloneWithCount(s, take)
    s.count = s.count - take
    if s.count <= 0 then
        self.slots[slot] = nil
    end
    return taken
end

function Inventory:RemoveByName(name, count)
    count = tonumber(count) or 0
    local removed = 0
    for i = self.slotCount, 1, -1 do
        if removed >= count then
            break
        end
        local s = self.slots[i]
        if s and Item.NameIs(s, name) then
            local t = self:Take(i, count - removed)
            if t then
                removed = removed + t.count
            end
        end
    end
    return removed
end

function Inventory:CountOf(name)
    local n = 0
    for i = 1, self.slotCount do
        local s = self.slots[i]
        if s and Item.NameIs(s, name) then
            n = n + s.count
        end
    end
    return n
end

function Inventory:Has(name)
    return self:CountOf(name) > 0
end

function Inventory:FindEvidence(evidenceId)
    if evidenceId == nil or evidenceId == '' then
        return nil
    end
    local want = tostring(evidenceId):lower()
    for i = 1, self.slotCount do
        local s = self.slots[i]
        if s and s.evidenceId and s.evidenceId:lower() == want then
            return i
        end
    end
    return nil
end

function Inventory:Items()
    local list = {}
    for i = 1, self.slotCount do
        if self.slots[i] ~= nil then
            list[#list + 1] = self.slots[i]
        end
    end
    return list
end

function Inventory:FirstEmpty()
    for i = 1, self.slotCount do
        if self.slots[i] == nil then
            return i
        end
    end
    return nil
end

function Inventory:MoveWithin(from, to)
    if from == to or self:Get(from) == nil or to < 1 or to > self.slotCount then
        return false
    end
    local a, b = self.slots[from], self.slots[to]
    if b == nil then
        self.slots[to] = a
        self.slots[from] = nil
        return true
    end
    if Item.CanStackWith(b, a) then
        local room = self:MaxStackOf(b) - b.count
        if room <= 0 then
            return false
        end
        local put = math.min(room, a.count)
        b.count = b.count + put
        a.count = a.count - put
        if a.count <= 0 then
            self.slots[from] = nil
        end
        return true
    end
    self.slots[to] = a
    self.slots[from] = b
    return true
end

function Inventory:Split(slot, count)
    local s = self:Get(slot)
    if not s or (count or 0) <= 0 or count >= s.count then
        return nil
    end
    local target = self:FirstEmpty()
    if not target then
        return nil
    end
    self.slots[target] = Item.CloneWithCount(s, count)
    s.count = s.count - count
    return target
end

function Inventory:Clear()
    for i = 1, self.slotCount do
        self.slots[i] = nil
    end
end

local function namedCount(entry, want)
    if type(entry) ~= 'table' or want == '' then
        return 0
    end
    local item = entry.item or entry
    if type(item) ~= 'table' then
        return 0
    end
    local got = tostring(item.name or ''):gsub('^%s+', ''):gsub('%s+$', ''):lower()
    if got ~= want then
        return 0
    end
    local n = tonumber(item.count)
    if n == nil then
        n = tonumber(entry.count)
    end
    if n == nil then
        return 1
    end
    return n > 0 and n or 0
end

--- Case-insensitive presence check against a client snapshot's personal inventory and hotbar.
function Inventory.HasNamedInSnapshot(snapshot, name)
    if type(snapshot) ~= 'table' then
        return false
    end
    local want = tostring(name or ''):gsub('^%s+', ''):gsub('%s+$', ''):lower()
    if want == '' then
        return false
    end
    local slots = snapshot.player and snapshot.player.slots
    if type(slots) == 'table' then
        for _, stack in pairs(slots) do
            if namedCount(stack, want) > 0 then
                return true
            end
        end
    end
    local hotbar = snapshot.hotbar
    if type(hotbar) == 'table' then
        for i = 1, 5 do
            local entry = hotbar[i] or hotbar[tostring(i)]
            if namedCount(entry, want) > 0 then
                return true
            end
        end
    end
    return false
end

function Inventory.SlotAt(slots, index)
    if type(slots) ~= 'table' or index == nil then
        return nil
    end
    local i = tonumber(index)
    if not i then
        return nil
    end
    if slots[i] ~= nil then
        return slots[i]
    end
    return slots[tostring(i)]
end

function Inventory:Snapshot()
    -- String keys keep NUI JSON as an object. Numeric 1..n tables become JS arrays
    -- and shift every slot by one, which mutates the neighbouring item on move.
    local slots = {}
    for i = 1, self.slotCount do
        local s = self.slots[i]
        if s then
            slots[tostring(i)] = {
                name = s.name,
                count = s.count,
                category = s.category,
                unitWeight = s.unitWeight,
                source = s.source,
                caseNumber = s.caseNumber,
                evidenceId = s.evidenceId,
                stage = s.stage,
                meta = Item.Clone(s).meta,
                weight = Item.Weight(s),
                unique = Item.IsUnique(s),
            }
        end
    end
    return {
        columns = self.columns,
        rows = self.rows,
        slotCount = self.slotCount,
        maxWeight = self.maxWeight,
        usedSlots = self:UsedSlots(),
        totalWeight = self:TotalWeight(),
        slots = slots,
    }
end
