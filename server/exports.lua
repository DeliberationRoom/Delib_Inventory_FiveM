DelibInventory = DelibInventory or {}

local Store = DelibInventory.Store
local Item = DelibInventory.Item

local function srcOrSelf(source)
    return tonumber(source)
end

exports('GetApiVersion', function()
    return DelibInventory.ApiVersion
end)

exports('IsLoaded', function()
    return true
end)

exports('AddItem', function(source, name, count, category, weight, itemSource, meta)
    source = srcOrSelf(source)
    count = tonumber(count) or 0
    if not source or not name or count <= 0 then
        return math.max(0, count)
    end
    local rec = Store.GetPlayer(source)
    local left = rec.inventory:Add(name, count, category, weight, itemSource, meta)
    rec.hotbar:Sync(rec.inventory)
    if rec.inventory:Has(name) then
        for i = 1, rec.inventory.slotCount do
            local s = rec.inventory:Get(i)
            if s and s.meta and s.meta.weaponHash then
                rec.hotbar:AutoAssign(s)
            end
        end
    end
    Store.PersistPlayer(source)
    TriggerClientEvent('delib_inventory:client:sync', source, Store.SnapshotFor(source, Store.GetSession(source)))
    TriggerClientEvent('delib_inventory:client:weaponsChanged', source)
    return left
end)

exports('RemoveItem', function(source, name, count)
    source = srcOrSelf(source)
    if not source then
        return 0
    end
    local rec = Store.GetPlayer(source)
    local n = rec.inventory:RemoveByName(name, tonumber(count) or 0)
    rec.hotbar:Sync(rec.inventory)
    if n > 0 then
        Store.PersistPlayer(source)
        TriggerClientEvent('delib_inventory:client:sync', source, Store.SnapshotFor(source, Store.GetSession(source)))
        TriggerClientEvent('delib_inventory:client:weaponsChanged', source)
    end
    return n
end)

exports('RemoveEvidence', function(source, evidenceId)
    source = srcOrSelf(source)
    if not source then
        return false
    end
    local rec = Store.GetPlayer(source)
    local slot = rec.inventory:FindEvidence(evidenceId)
    local ok = false
    if slot then
        ok = rec.inventory:Take(slot, 1) ~= nil
        rec.hotbar:Sync(rec.inventory)
    end
    if ok then
        Store.PersistPlayer(source)
        TriggerClientEvent('delib_inventory:client:sync', source, Store.SnapshotFor(source, Store.GetSession(source)))
    end
    return ok
end)

exports('CountItem', function(source, name)
    source = srcOrSelf(source)
    if not source then
        return 0
    end
    return Store.GetPlayer(source).inventory:CountOf(name)
end)

exports('HasItem', function(source, name)
    return exports[GetCurrentResourceName()]:CountItem(source, name) > 0
end)

exports('ListPlayerItems', function(source)
    source = srcOrSelf(source)
    local list = {}
    if not source then
        return list
    end
    local rec = Store.GetPlayer(source)
    for _, stack in ipairs(rec.inventory:Items()) do
        list[#list + 1] = Item.ToDictionary(stack)
    end
    return list
end)

exports('AddToVehicleTrunk', function(plate, name, count, category, weight, itemSource, meta)
    count = tonumber(count) or 0
    if not plate or plate == '' or not name or count <= 0 then
        return math.max(0, count)
    end
    local inv, key = Store.FindTrunkByPlate(plate, true)
    local left = inv:Add(name, count, category, weight, itemSource, meta)
    Store.PersistVehicle('trunk', key, inv)
    return left
end)

exports('ListTrunkItems', function(plate)
    local list = {}
    local inv = Store.FindTrunkByPlate(plate, false)
    if not inv then
        return list
    end
    for _, stack in ipairs(inv:Items()) do
        list[#list + 1] = Item.ToDictionary(stack)
    end
    return list
end)

exports('AddToVehicleGlovebox', function(plate, name, count, category, weight, itemSource, meta)
    count = tonumber(count) or 0
    if not plate or plate == '' or not name or count <= 0 then
        return math.max(0, count)
    end
    local inv, key = Store.FindGloveByPlate(plate, true)
    local left = inv:Add(name, count, category, weight, itemSource, meta)
    Store.PersistVehicle('glovebox', key, inv)
    return left
end)

exports('ListGloveboxItems', function(plate)
    local list = {}
    local inv = Store.FindGloveByPlate(plate, false)
    if not inv then
        return list
    end
    for _, stack in ipairs(inv:Items()) do
        list[#list + 1] = Item.ToDictionary(stack)
    end
    return list
end)

exports('Open', function(source)
    source = srcOrSelf(source)
    if source then
        TriggerClientEvent('delib_inventory:client:requestOpen', source, {})
    end
end)

exports('OpenArmory', function(source)
    source = srcOrSelf(source)
    if source then
        TriggerClientEvent('delib_inventory:client:requestOpen', source, { mode = 'armory', armoryAnywhere = true })
    end
end)

exports('Close', function(source)
    source = srcOrSelf(source)
    if source then
        TriggerClientEvent('delib_inventory:client:requestClose', source)
    end
end)

exports('IsOpen', function(source)
    source = srcOrSelf(source)
    return Store.GetSession(source) ~= nil
end)

exports('IsItemActive', function()
    return false
end)

exports('GetActiveItem', function()
    return ''
end)

exports('RegisterItemAction', function()
    return nil
end)

exports('RegisterItemUse', function()
    return nil
end)

exports('RegisterOnTransfer', function(handler)
    if type(handler) == 'function' then
        DelibInventory.RegisterTransferHandler(handler)
        return true
    end
    return false
end)

exports('RegisterOnActiveChanged', function()
    return nil
end)

exports('Unregister', function()
    return true
end)
