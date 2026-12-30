DelibInventory = DelibInventory or {}

local cache = {
    items = {},
    snapshot = nil,
    loaded = false,
}

local actionSeq = 0
local actions = {}
local uses = {}
local transfers = {}
local activeHandlers = {}

local function refreshCache(data)
    cache.items = {}
    cache.snapshot = data
    cache.loaded = true
    if data and data.player and data.player.slots then
        for _, stack in pairs(data.player.slots) do
            cache.items[#cache.items + 1] = DelibInventory.Item.ToDictionary({
                name = stack.name,
                count = stack.count,
                category = stack.category,
                unitWeight = stack.unitWeight,
                source = stack.source,
                caseNumber = stack.caseNumber,
                evidenceId = stack.evidenceId,
                stage = stack.stage,
                meta = stack.meta or {},
            })
        end
    end
end

RegisterNetEvent('delib_inventory:client:sync', function(data)
    refreshCache(data)
end)

RegisterNetEvent('delib_inventory:client:opened', function(data)
    refreshCache(data)
end)

local function countLocal(name)
    local n = 0
    local want = tostring(name or ''):lower()
    for i = 1, #cache.items do
        if tostring(cache.items[i].name or ''):lower() == want then
            n = n + (tonumber(cache.items[i].count) or 0)
        end
    end
    return n
end

exports('GetApiVersion', function()
    return DelibInventory.ApiVersion
end)

exports('IsLoaded', function()
    return cache.loaded
end)

exports('AddItem', function(name, count, category, weight, source, meta)
    TriggerServerEvent('delib_inventory:server:clientAdd', name, count, category, weight, source, meta)
    return 0
end)

exports('RemoveItem', function(name, count)
    TriggerServerEvent('delib_inventory:server:clientRemove', name, count)
    return tonumber(count) or 0
end)

exports('RemoveEvidence', function(evidenceId)
    TriggerServerEvent('delib_inventory:server:clientRemoveEvidence', evidenceId)
    return true
end)

exports('CountItem', function(name)
    return countLocal(name)
end)

local function liveSnapshot()
    if cache.snapshot then
        return cache.snapshot
    end
    if DelibInventory.Nui and DelibInventory.Nui.Snapshot then
        return DelibInventory.Nui.Snapshot()
    end
    return nil
end

exports('HasItem', function(name)
    if countLocal(name) > 0 then
        return true
    end
    return DelibInventory.Inventory.HasNamedInSnapshot(liveSnapshot(), name)
end)

exports('ListPlayerItems', function()
    return cache.items
end)

exports('AddToVehicleTrunk', function(plate, name, count, category, weight, source, meta)
    TriggerServerEvent('delib_inventory:server:clientAddTrunk', plate, name, count, category, weight, source, meta)
    return 0
end)

exports('ListTrunkItems', function()
    return {}
end)

exports('AddToVehicleGlovebox', function(plate, name, count, category, weight, source, meta)
    TriggerServerEvent('delib_inventory:server:clientAddGlove', plate, name, count, category, weight, source, meta)
    return 0
end)

exports('ListGloveboxItems', function()
    return {}
end)

exports('Open', function()
    TriggerEvent('delib_inventory:client:requestOpen', {})
end)

exports('OpenTrunk', function(entity)
    TriggerEvent('delib_inventory:client:requestOpen', { mode = 'trunk', preferVehicle = entity })
end)

exports('OpenGlovebox', function()
    TriggerEvent('delib_inventory:client:requestOpen', { mode = 'glovebox' })
end)

exports('OpenArmory', function()
    TriggerEvent('delib_inventory:client:requestOpen', { mode = 'armory' })
end)

exports('SearchPed', function(pedNetId, pedLabel)
    return DelibInventory.SearchPed(pedNetId, pedLabel)
end)

exports('Close', function()
    DelibInventory.Nui.Close()
end)

exports('IsOpen', function()
    return DelibInventory.Nui.IsOpen()
end)

exports('IsItemActive', function(name)
    return DelibInventory.ToolsClient.IsActive(name) and countLocal(name) > 0
end)

exports('GetActiveItem', function()
    local a = DelibInventory.ToolsClient.Active()
    if a ~= '' and countLocal(a) > 0 then
        return a
    end
    return ''
end)

exports('RegisterItemAction', function(category, label, handler)
    actionSeq = actionSeq + 1
    actions[actionSeq] = { category = category, label = label, handler = handler }
    return actionSeq
end)

exports('RegisterItemUse', function(category, handler)
    actionSeq = actionSeq + 1
    uses[actionSeq] = { category = category, handler = handler }
    return actionSeq
end)

exports('RegisterOnTransfer', function(handler)
    actionSeq = actionSeq + 1
    transfers[actionSeq] = handler
    return actionSeq
end)

exports('RegisterOnActiveChanged', function(handler)
    actionSeq = actionSeq + 1
    activeHandlers[actionSeq] = handler
    DelibInventory.ToolsClient.OnChanged(handler)
    return actionSeq
end)

exports('Unregister', function(id)
    actions[id] = nil
    uses[id] = nil
    transfers[id] = nil
    activeHandlers[id] = nil
    return true
end)

RegisterNetEvent('delib_inventory:client:transfer', function(item, from, to)
    for _, handler in pairs(transfers) do
        pcall(handler, item, from, to)
    end
end)

-- Bridge client mutation exports to the server without trusting the client as authority.
RegisterNetEvent('delib_inventory:client:customUse', function() end)
