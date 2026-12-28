DelibInventory = DelibInventory or {}

local Codec = {}
DelibInventory.Codec = Codec

local Item = DelibInventory.Item
local Inventory = DelibInventory.Inventory
local Hotbar = DelibInventory.Hotbar

function Codec.EncodeStack(stack)
    if not stack then
        return nil
    end
    return {
        name = stack.name,
        count = stack.count,
        category = stack.category,
        unitWeight = stack.unitWeight,
        source = stack.source,
        caseNumber = stack.caseNumber,
        evidenceId = stack.evidenceId,
        stage = stack.stage,
        meta = stack.meta or {},
    }
end

function Codec.DecodeStack(data)
    if type(data) ~= 'table' or data.name == nil or data.name == '' then
        return nil
    end
    local count = tonumber(data.count) or 0
    if count <= 0 then
        return nil
    end
    local stack = Item.Create(data.name, count, data.category, tonumber(data.unitWeight) or 0, data.source, data.meta or {})
    stack.caseNumber = data.caseNumber
    stack.evidenceId = data.evidenceId
    stack.stage = data.stage
    if data.meta then
        for k, v in pairs(data.meta) do
            local lower = tostring(k):lower()
            if lower ~= 'casenumber' and lower ~= 'evidenceid' and lower ~= 'stage' then
                stack.meta[k] = tostring(v)
            end
        end
    end
    return stack
end

function Codec.EncodeInventory(inv)
    local slots = {}
    for i = 1, inv.slotCount do
        local s = inv:Get(i)
        if s then
            slots[tostring(i)] = Codec.EncodeStack(s)
        end
    end
    return {
        columns = inv.columns,
        rows = inv.rows,
        maxWeight = inv.maxWeight,
        maxStack = inv.maxStack,
        slots = slots,
    }
end

function Codec.DecodeInventory(data, columns, rows, maxWeight, maxStack)
    local inv = Inventory.New(
        (data and data.columns) or columns,
        (data and data.rows) or rows,
        (data and data.maxWeight) or maxWeight,
        (data and data.maxStack) or maxStack
    )
    inv.columns = columns or inv.columns
    inv.rows = rows or inv.rows
    inv.slotCount = inv.columns * inv.rows
    inv.maxWeight = maxWeight or inv.maxWeight
    inv.maxStack = maxStack or inv.maxStack
    if type(data) == 'table' and type(data.slots) == 'table' then
        for k, v in pairs(data.slots) do
            local slot = tonumber(k)
            local stack = Codec.DecodeStack(v)
            if slot and stack and slot >= 1 and slot <= inv.slotCount then
                stack.count = math.min(stack.count, inv:MaxStackOf(stack))
                inv:ForceSet(slot, stack)
            end
        end
    end
    return inv
end

function Codec.EmptyStore()
    return {
        version = 1,
        players = {},
        trunks = {},
        gloveboxes = {},
    }
end

function Codec.EncodePlayer(inv, hotbar)
    return {
        inventory = Codec.EncodeInventory(inv),
        hotbar = hotbar and hotbar:Serialize() or {},
    }
end

function Codec.DecodePlayer(data, columns, rows, maxWeight, maxStack)
    data = data or {}
    local inv = Codec.DecodeInventory(data.inventory, columns, rows, maxWeight, maxStack)
    local hotbar = Hotbar.Deserialize(data.hotbar)
    hotbar:Sync(inv)
    return inv, hotbar
end
