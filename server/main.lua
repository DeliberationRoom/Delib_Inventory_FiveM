DelibInventory = DelibInventory or {}

local Store = DelibInventory.Store
local Session = DelibInventory.Session
local Gear = DelibInventory.Gear
local Item = DelibInventory.Item
local Actions = DelibInventory.Actions
local Tools = DelibInventory.Tools

local transferHandlers = {}
local useHandlers = {}

local function dist(a, b)
    local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function playerCoords(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        return nil
    end
    return GetEntityCoords(ped)
end

local function resourceStarted(names)
    for i = 1, #names do
        if GetResourceState(names[i]) == 'started' then
            return names[i]
        end
    end
    return nil
end

local function coreName()
    return resourceStarted({
        Config.CoreResourceName,
        'DELIB_Core',
        'Delib_Core',
        'delib_core',
    })
end

local function isOnDuty(src)
    if not Config.RequireDutyForArmory then
        return true
    end
    local name = coreName()
    if not name then
        return true
    end
    local ok, result = pcall(function()
        return exports[name]:IsOfficerOnDuty(src)
    end)
    if not ok then
        return true
    end
    if type(result) == 'table' then
        return result.data == true or result.ok == true and result.data ~= false
    end
    return result == true
end

local function nearArmory(src)
    local coords = playerCoords(src)
    if not coords then
        return false
    end
    return dist(coords, { x = Config.ArmoryX, y = Config.ArmoryY, z = Config.ArmoryZ }) <= (Config.ArmoryRadius + 1.5)
end

local function notify(src, title, message, kind)
    TriggerClientEvent('delib_inventory:client:notify', src, title, message, kind or 'info')
end

local function push(src)
    local session = Store.GetSession(src)
    TriggerClientEvent('delib_inventory:client:sync', src, Store.SnapshotFor(src, session))
end

local function persistSession(src)
    local rec = Store.PersistPlayer(src)
    local session = Store.GetSession(src)
    if session and session.core and rec then
        session.core.playerInv = rec.inventory
    end
    if session and session.otherKey and session.mode == 'trunk' then
        Store.PersistVehicle('trunk', session.otherKey, session.otherInv)
    elseif session and session.otherKey and session.mode == 'glovebox' then
        Store.PersistVehicle('glovebox', session.otherKey, session.otherInv)
    end
end

local function raiseTransfers(src, events)
    if type(events) ~= 'table' then
        return
    end
    for i = 1, #events do
        local ev = events[i]
        local dict = Item.ToDictionary(ev.item)
        TriggerEvent('delib_inventory:transfer', src, dict, ev.from, ev.to)
        TriggerClientEvent('delib_inventory:client:transfer', src, dict, ev.from, ev.to)
        for j = 1, #transferHandlers do
            pcall(transferHandlers[j], dict, ev.from, ev.to, src)
        end
    end
end

function DelibInventory.RegisterTransferHandler(fn)
    transferHandlers[#transferHandlers + 1] = fn
end

local function otherPanelName(session)
    if not session then
        return Session.Trunk
    end
    return session.otherPanel or Session.Trunk
end

local function makeSession(src, payload)
    local rec = Store.GetPlayer(src)
    payload = payload or {}
    local mode = payload.mode or 'player'
    local session = {
        mode = mode,
        otherInv = nil,
        otherKey = nil,
        otherPanel = Session.Trunk,
        storageName = 'trunk',
        otherTitle = nil,
        tabs = {},
        tab = nil,
        armoryAnywhere = payload.armoryAnywhere == true,
        model = payload.model,
        plate = payload.plate,
    }

    if mode == 'armory' then
        if not Config.ArmoryEnabled then
            return nil, 'Armory is disabled'
        end
        if not isOnDuty(src) then
            return nil, 'You must be on duty to use the armory'
        end
        if not session.armoryAnywhere and not nearArmory(src) then
            return nil, 'You are not at the armory'
        end
        local tabs = Gear.Tabs(Gear.Catalog)
        local tab = payload.tab or tabs[1]
        local shelf = Store.NewArmoryShelf(tab)
        session.otherInv = shelf
        session.otherPanel = 'armory'
        session.storageName = 'armory'
        session.otherTitle = 'ARMORY'
        session.tabs = tabs
        session.tab = tab
        session.mode = 'armory'
    elseif mode == 'glovebox' then
        local inv, key = Store.GetGlovebox(payload.model or '', payload.plate or '')
        session.otherInv = inv
        session.otherKey = key
        session.otherPanel = Session.Trunk
        session.storageName = 'glovebox'
        session.otherTitle = 'GLOVEBOX  -  ' .. tostring(payload.plate or ''):gsub('^%s+', ''):gsub('%s+$', '')
        session.mode = 'glovebox'
    elseif mode == 'trunk' then
        local inv, key = Store.GetTrunk(payload.model or '', payload.plate or '')
        session.otherInv = inv
        session.otherKey = key
        session.otherPanel = Session.Trunk
        session.storageName = 'trunk'
        session.otherTitle = 'TRUNK  -  ' .. tostring(payload.model or ''):upper() .. '  ' .. tostring(payload.plate or ''):gsub('^%s+', ''):gsub('%s+$', '')
        session.mode = 'trunk'
    end

    session.core = Session.New(rec.inventory, session.otherInv, session.otherPanel)
    return session
end

local function restockArmory(session)
    if session and session.mode == 'armory' and session.tab then
        Gear.FillArmory(session.otherInv, Gear.Catalog, session.tab)
        session.core.otherInv = session.otherInv
    end
end

local function panelOf(session, panel)
    if panel == 'player' then
        return 'player'
    end
    return session and session.otherPanel or Session.Trunk
end

RegisterNetEvent('delib_inventory:server:open', function(payload)
    local src = source
    local session, err = makeSession(src, payload)
    if not session then
        notify(src, 'Inventory', err or 'Cannot open', 'error')
        TriggerClientEvent('delib_inventory:client:openFailed', src, err)
        return
    end
    Store.SetSession(src, session)
    TriggerClientEvent('delib_inventory:client:opened', src, Store.SnapshotFor(src, session))
end)

RegisterNetEvent('delib_inventory:server:close', function()
    local src = source
    persistSession(src)
    Store.ClearSession(src)
end)

RegisterNetEvent('delib_inventory:server:move', function(fromPanel, fromSlot, toPanel, toSlot, count)
    local src = source
    local session = Store.GetSession(src)
    if not session then
        return
    end
    fromPanel = panelOf(session, fromPanel)
    toPanel = panelOf(session, toPanel)
    if session.mode == 'armory' then
        if fromPanel ~= 'player' and toPanel ~= 'player' then
            return
        end
        if toPanel ~= 'player' then
            local stack = session.core.playerInv:Get(fromSlot)
            if fromPanel == 'player' and not Gear.IsIssued(stack) then
                notify(src, 'Armory', 'Only gear issued here can be handed in', 'warning')
                push(src)
                return
            end
        end
    end
    local result = Session.Move(session.core, fromPanel, tonumber(fromSlot), toPanel, tonumber(toSlot), tonumber(count) or 0)
    restockArmory(session)
    raiseTransfers(src, result.events)
    persistSession(src)
    if result.message then
        notify(src, 'Inventory', result.message, result.moved == 0 and 'warning' or 'info')
    end
    push(src)
end)

RegisterNetEvent('delib_inventory:server:quickMove', function(panel, slot)
    local src = source
    local session = Store.GetSession(src)
    if not session or not session.otherInv then
        return
    end
    panel = panelOf(session, panel)
    if session.mode == 'armory' and panel == 'player' then
        local stack = session.core.playerInv:Get(tonumber(slot))
        if not Gear.IsIssued(stack) then
            notify(src, 'Armory', 'Only gear issued here can be handed in', 'warning')
            push(src)
            return
        end
    end
    local result = Session.QuickMove(session.core, panel, tonumber(slot))
    restockArmory(session)
    raiseTransfers(src, result.events)
    persistSession(src)
    if result.message then
        notify(src, 'Inventory', result.message, result.moved == 0 and 'warning' or 'info')
    end
    push(src)
end)

RegisterNetEvent('delib_inventory:server:split', function(panel, slot)
    local src = source
    local session = Store.GetSession(src)
    if not session then
        return
    end
    panel = panelOf(session, panel)
    if session.mode == 'armory' and panel ~= 'player' then
        notify(src, 'Armory', 'Take it first (drag or Shift+click)', 'warning')
        return
    end
    if not Session.SplitHalf(session.core, panel, tonumber(slot)) then
        notify(src, 'Inventory', 'No free slot to split into', 'warning')
    end
    persistSession(src)
    push(src)
end)

RegisterNetEvent('delib_inventory:server:drop', function(panel, slot, count)
    local src = source
    local session = Store.GetSession(src)
    if not session then
        return
    end
    panel = panelOf(session, panel)
    if session.mode == 'armory' and panel ~= 'player' then
        notify(src, 'Armory', 'Take it first (drag or Shift+click)', 'warning')
        return
    end
    local result = Session.Drop(session.core, panel, tonumber(slot), tonumber(count) or 0)
    raiseTransfers(src, result.events)
    persistSession(src)
    push(src)
end)

RegisterNetEvent('delib_inventory:server:assignHotbar', function(slot, panel, itemSlot)
    local src = source
    local rec = Store.GetPlayer(src)
    slot = tonumber(slot)
    itemSlot = tonumber(itemSlot)
    if panel and panel ~= 'player' then
        notify(src, 'Inventory', 'Move it to your inventory first to put it on the hotbar', 'warning')
        return
    end
    local stack = rec.inventory:Get(itemSlot)
    if stack and rec.hotbar:Assign(slot, stack) then
        persistSession(src)
        notify(src, 'Hotbar', stack.name .. ' assigned to hotbar ' .. tostring(slot), 'success')
    end
    push(src)
end)

RegisterNetEvent('delib_inventory:server:clearHotbar', function(slot)
    local src = source
    local rec = Store.GetPlayer(src)
    rec.hotbar:Clear(tonumber(slot))
    persistSession(src)
    push(src)
end)

RegisterNetEvent('delib_inventory:server:swapHotbar', function(a, b)
    local src = source
    local rec = Store.GetPlayer(src)
    rec.hotbar:Swap(tonumber(a), tonumber(b))
    persistSession(src)
    push(src)
end)

RegisterNetEvent('delib_inventory:server:armoryTab', function(tab)
    local src = source
    local session = Store.GetSession(src)
    if not session or session.mode ~= 'armory' then
        return
    end
    session.tab = tab
    restockArmory(session)
    push(src)
end)

RegisterNetEvent('delib_inventory:server:standardIssue', function()
    local src = source
    local session = Store.GetSession(src)
    if not session or session.mode ~= 'armory' then
        return
    end
    local rec = Store.GetPlayer(src)
    local missed = {}
    local done = Gear.StandardIssue(rec.inventory, Gear.Catalog, missed)
    rec.hotbar:Sync(rec.inventory)
    persistSession(src)
    if #done == 0 and #missed == 0 then
        notify(src, 'Armory', 'You already carry all standard issue', 'info')
    else
        local msg = ''
        if #done > 0 then
            msg = 'Issued: ' .. table.concat(done, ', ')
        end
        if #missed > 0 then
            msg = msg .. (#msg > 0 and '   ' or '') .. 'No room for: ' .. table.concat(missed, ', ')
        end
        notify(src, 'Armory', msg, #missed > 0 and 'warning' or 'success')
    end
    -- auto-assign issued weapons
    for i = 1, rec.inventory.slotCount do
        local s = rec.inventory:Get(i)
        if s and s.meta and s.meta.weaponHash then
            rec.hotbar:AutoAssign(s)
        end
    end
    persistSession(src)
    push(src)
    TriggerClientEvent('delib_inventory:client:weaponsChanged', src)
end)

RegisterNetEvent('delib_inventory:server:returnGear', function()
    local src = source
    local session = Store.GetSession(src)
    if not session or session.mode ~= 'armory' then
        return
    end
    local rec = Store.GetPlayer(src)
    local n = Gear.ReturnAll(rec.inventory)
    rec.hotbar:Sync(rec.inventory)
    persistSession(src)
    if n > 0 then
        notify(src, 'Armory', 'Handed in ' .. n .. ' item' .. (n == 1 and '' or 's'), 'success')
    else
        notify(src, 'Armory', 'Nothing to hand in', 'warning')
    end
    push(src)
    TriggerClientEvent('delib_inventory:client:weaponsChanged', src)
end)

RegisterNetEvent('delib_inventory:server:use', function(panel, slot)
    local src = source
    local session = Store.GetSession(src)
    local rec = Store.GetPlayer(src)
    panel = panel or 'player'
    local inv = rec.inventory
    if session and panel ~= 'player' then
        if session.mode == 'armory' then
            notify(src, 'Armory', 'Take it first (drag or Shift+click)', 'warning')
            return
        end
        inv = session.otherInv
    end
    slot = tonumber(slot)
    local stack = inv and inv:Get(slot)
    if not stack then
        -- hotbar use sends slot as hotbar index with panel 'hotbar'
        return
    end
    local dict = Item.ToDictionary(stack)
    TriggerClientEvent('delib_inventory:client:useItem', src, dict, panel, slot)
end)

RegisterNetEvent('delib_inventory:server:useHotbar', function(slot)
    local src = source
    local rec = Store.GetPlayer(src)
    slot = tonumber(slot)
    local stack, itemSlot = rec.hotbar:Resolve(slot, rec.inventory)
    if not stack then
        return
    end
    TriggerClientEvent('delib_inventory:client:useItem', src, Item.ToDictionary(stack), 'player', itemSlot)
end)

RegisterNetEvent('delib_inventory:server:consume', function(panel, slot, amount)
    local src = source
    local rec = Store.GetPlayer(src)
    local session = Store.GetSession(src)
    local inv = rec.inventory
    if session and panel and panel ~= 'player' and panel ~= 'hotbar' then
        inv = session.otherInv or inv
    end
    slot = tonumber(slot)
    amount = tonumber(amount) or 1
    if inv then
        inv:Take(slot, amount)
    end
    rec.hotbar:Sync(rec.inventory)
    persistSession(src)
    push(src)
    TriggerClientEvent('delib_inventory:client:weaponsChanged', src)
end)

RegisterNetEvent('delib_inventory:server:setMeta', function(panel, slot, key, value)
    local src = source
    local rec = Store.GetPlayer(src)
    local session = Store.GetSession(src)
    local inv = rec.inventory
    if session and panel and panel ~= 'player' then
        inv = session.otherInv or inv
    end
    local stack = inv and inv:Get(tonumber(slot))
    if stack and key then
        stack.meta[tostring(key)] = tostring(value or '')
        persistSession(src)
        push(src)
    end
end)

RegisterNetEvent('delib_inventory:server:requestSync', function()
    local src = source
    push(src)
end)

RegisterNetEvent('delib_inventory:server:clientAdd', function(name, count, category, weight, itemSource, meta)
    local src = source
    exports[GetCurrentResourceName()]:AddItem(src, name, count, category, weight, itemSource, meta)
end)

RegisterNetEvent('delib_inventory:server:clientRemove', function(name, count)
    local src = source
    exports[GetCurrentResourceName()]:RemoveItem(src, name, count)
end)

RegisterNetEvent('delib_inventory:server:clientRemoveEvidence', function(evidenceId)
    local src = source
    exports[GetCurrentResourceName()]:RemoveEvidence(src, evidenceId)
end)

RegisterNetEvent('delib_inventory:server:clientAddTrunk', function(plate, name, count, category, weight, itemSource, meta)
    exports[GetCurrentResourceName()]:AddToVehicleTrunk(plate, name, count, category, weight, itemSource, meta)
end)

RegisterNetEvent('delib_inventory:server:clientAddGlove', function(plate, name, count, category, weight, itemSource, meta)
    exports[GetCurrentResourceName()]:AddToVehicleGlovebox(plate, name, count, category, weight, itemSource, meta)
end)

AddEventHandler('playerDropped', function()
    local src = source
    persistSession(src)
    Store.ClearSession(src)
    Store.SaveNow()
end)

AddEventHandler('onResourceStart', function(res)
    if res ~= GetCurrentResourceName() then
        return
    end
    if type(ApplyDelibInventoryConvars) == 'function' then
        ApplyDelibInventoryConvars()
    end
    DelibInventory.Keys.SanitizeConfig()
    Store.Load()
    print(('[DELIB_Inventory] v%s loaded. API version %d.'):format(DelibInventory.ResourceVersion, DelibInventory.ApiVersion))
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then
        return
    end
    Store.FlushAll()
end)

CreateThread(function()
    while true do
        Wait(500)
        Store.TickSave()
    end
end)
