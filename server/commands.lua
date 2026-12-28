local function allowed()
    return Config.DevCommands == true
end

RegisterCommand('delib_inventory', function(src)
    if not allowed() then
        return
    end
    if src == 0 then
        print('[DELIB_Inventory] Use this command in-game.')
        return
    end
    TriggerClientEvent('delib_inventory:client:requestOpen', src, {})
end, false)

RegisterCommand('delib_armory', function(src)
    if not allowed() then
        return
    end
    if src == 0 then
        print('[DELIB_Inventory] Use this command in-game.')
        return
    end
    TriggerClientEvent('delib_inventory:client:requestOpen', src, { mode = 'armory', armoryAnywhere = true })
end, false)

RegisterCommand('delib_inv_give', function(src, args)
    if not allowed() then
        return
    end
    if src == 0 then
        print('[DELIB_Inventory] Use this command in-game.')
        return
    end
    local name = args[1]
    local count = tonumber(args[2]) or 1
    if not name or name == '' then
        TriggerClientEvent('delib_inventory:client:notify', src, 'Inventory', 'Usage: /delib_inv_give <item> [count]', 'warning')
        return
    end
    name = name:gsub('_', ' ')
    local gear = DelibInventory.Gear.Find(DelibInventory.Gear.Catalog, name)
    local left
    if gear then
        local rec = DelibInventory.Store.GetPlayer(src)
        left = DelibInventory.Gear.Issue(rec.inventory, gear, count)
        rec.hotbar:Sync(rec.inventory)
        DelibInventory.Store.PersistPlayer(src)
        TriggerClientEvent('delib_inventory:client:sync', src, DelibInventory.Store.SnapshotFor(src, DelibInventory.Store.GetSession(src)))
        TriggerClientEvent('delib_inventory:client:weaponsChanged', src)
    else
        left = exports[GetCurrentResourceName()]:AddItem(src, name, count, nil, -1, 'dev', nil)
    end
    TriggerClientEvent('delib_inventory:client:notify', src, 'Inventory', left == 0 and ('Gave ' .. count .. ' ' .. name) or ('Could not fit all of ' .. name), left == 0 and 'success' or 'warning')
end, false)
