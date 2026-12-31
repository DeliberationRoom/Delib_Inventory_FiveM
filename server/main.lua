DelibInventory = DelibInventory or {}

local Store = DelibInventory.Store
local Session = DelibInventory.Session
local Gear = DelibInventory.Gear
local Item = DelibInventory.Item
local Access = DelibInventory.Access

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

local function coreName()
    return DelibInventory.Resources.Core()
end

local function isOnDuty(src)
    local name = coreName()
    if not name then
        local allowed = Access.DutyAllows(false, true, true)
        return allowed
    end
    local ok, result = pcall(function()
        return exports[name]:IsOfficerOnDuty(src)
    end)
    local allowed = Access.DutyAllows(true, ok, result)
    return allowed
end

local function dutyRequired()
    -- Core present: always enforce duty and fail closed.
    -- Standalone: honour RequireDutyForArmory only as a documented flag; without Core it cannot be checked.
    return coreName() ~= nil or Config.RequireDutyForArmory == true
end

local function denyIfOffDuty(src, actionLabel)
    if not dutyRequired() then
        return false
    end
    if isOnDuty(src) then
        return false
    end
    return true, 'You must be on duty to ' .. (actionLabel or 'do that')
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
    elseif session and session.otherKey and session.mode == 'ped' then
        Store.PersistPed(session.otherKey, session.otherInv)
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

local function entityCoordsFromNetId(netId)
    local id = Access.NormalizeNetId(netId)
    if not id then
        return nil
    end
    if type(NetworkGetEntityFromNetworkId) ~= 'function' then
        return nil
    end
    local ok, entity = pcall(NetworkGetEntityFromNetworkId, id)
    if not ok or not entity or entity == 0 then
        return nil
    end
    if type(DoesEntityExist) == 'function' then
        local existsOk, exists = pcall(DoesEntityExist, entity)
        if existsOk and not exists then
            return nil
        end
    end
    if type(GetEntityCoords) ~= 'function' then
        return nil
    end
    -- Live coords of the networked entity. Ped search re-resolves this to the
    -- occupant ped so a seated driver is not measured from the vehicle origin.
    local coordsOk, coords = pcall(GetEntityCoords, entity)
    if not coordsOk or not coords then
        return nil
    end
    return coords
end

local function pedCoordsFromNetId(netId)
    local coords = DelibInventory.PedSearch.CoordsFromNetId(netId)
    if coords then
        return coords
    end
    -- Fallback keeps the same live lookup if the shared resolver has no world.
    local id = Access.NormalizeNetId(netId)
    if not id or type(NetworkGetEntityFromNetworkId) ~= 'function' or type(GetEntityCoords) ~= 'function' then
        return entityCoordsFromNetId(netId)
    end
    local ok, entity = pcall(NetworkGetEntityFromNetworkId, id)
    if not ok or not entity or entity == 0 then
        return nil
    end
    local ped = DelibInventory.PedSearch.PedFromEntity(entity)
    if ped and ped ~= 0 then
        local coordsOk, live = pcall(GetEntityCoords, ped)
        if coordsOk and live then
            return live
        end
    end
    local entityOk, liveEntity = pcall(NetworkGetEntityFromNetworkId, id)
    if not entityOk or not liveEntity or liveEntity == 0 then
        return nil
    end
    local coordsOk, live = pcall(GetEntityCoords, liveEntity)
    if coordsOk then
        return live
    end
    return nil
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
        -- Never trust client armoryAnywhere. Server config is the authority.
        armoryAnywhere = Access.ArmoryAnywhereAllowed(Config.AllowArmoryAnywhere),
        model = payload.model,
        plate = payload.plate,
        netId = payload.netId or payload.pedNetId,
    }

    if mode == 'armory' then
        if not Config.ArmoryEnabled then
            return nil, 'Armory is disabled'
        end
        local blocked, dutyErr = denyIfOffDuty(src, 'use the armory')
        if blocked then
            return nil, dutyErr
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
        local plate = Access.NormalizePlate(payload.plate)
        if not plate then
            return nil, 'Invalid vehicle'
        end
        local inv, key = Store.GetGlovebox(payload.model or '', plate)
        session.otherInv = inv
        session.otherKey = key
        session.otherPanel = Session.Trunk
        session.storageName = 'glovebox'
        session.plate = plate
        session.otherTitle = 'GLOVEBOX  -  ' .. plate
        session.mode = 'glovebox'
    elseif mode == 'trunk' then
        local blocked, dutyErr = denyIfOffDuty(src, 'open a trunk')
        if blocked then
            return nil, dutyErr
        end
        local plate = Access.NormalizePlate(payload.plate)
        if not plate then
            return nil, 'Invalid vehicle'
        end
        local target = entityCoordsFromNetId(payload.netId)
        local inRange = Access.RangeAllows(playerCoords(src), target, (Config.TrunkRadius or 8.0) + 1.5)
        if not inRange then
            return nil, 'You are too far from the vehicle'
        end
        local inv, key = Store.GetTrunk(payload.model or '', plate)
        session.otherInv = inv
        session.otherKey = key
        session.otherPanel = Session.Trunk
        session.storageName = 'trunk'
        session.plate = plate
        session.otherTitle = 'TRUNK  -  ' .. tostring(payload.model or ''):upper() .. '  ' .. plate
        session.mode = 'trunk'
    elseif mode == 'ped' or mode == 'search' then
        local blocked, dutyErr = denyIfOffDuty(src, 'search a suspect')
        if blocked then
            return nil, dutyErr
        end
        local netId = Access.NormalizeNetId(payload.pedNetId or payload.netId)
        if not netId then
            return nil, 'Invalid suspect'
        end
        local containerId = Access.PedContainerId(netId)
        if not Access.ValidPedContainerId(containerId, netId) then
            return nil, 'Invalid search container'
        end
        local target = pedCoordsFromNetId(netId)
        local inRange = DelibInventory.PedSearch.ServerRangeAllows(playerCoords(src), target)
        if not inRange then
            return nil, 'You are too far from the suspect'
        end
        local label = tostring(payload.pedLabel or ''):gsub('^%s+', ''):gsub('%s+$', '')
        local inv, key = Store.GetPedPockets(netId, label)
        if not inv or not key then
            return nil, 'Could not open pockets'
        end
        session.otherInv = inv
        session.otherKey = key
        session.otherPanel = 'ped'
        session.storageName = 'pockets'
        session.netId = netId
        session.otherTitle = label ~= '' and ('SUSPECT SEARCH / POCKETS  -  ' .. label) or 'SUSPECT SEARCH / POCKETS'
        session.mode = 'ped'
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

local function inventoryForPanel(session, rec, panel)
    if panel == 'player' then
        return rec and rec.inventory or (session and session.core and session.core.playerInv)
    end
    return session and session.otherInv or nil
end

local function validSessionSlot(session, rec, panel, slot)
    local inv = inventoryForPanel(session, rec, panel)
    if not inv then
        return nil
    end
    return Access.ValidSlot(slot, inv.slotCount)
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
    local rec = Store.GetPlayer(src)
    fromSlot = validSessionSlot(session, rec, fromPanel, fromSlot)
    toSlot = validSessionSlot(session, rec, toPanel, toSlot)
    if not fromSlot or not toSlot then
        return
    end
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
    local result = Session.Move(session.core, fromPanel, fromSlot, toPanel, toSlot, tonumber(count) or 0)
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
    local rec = Store.GetPlayer(src)
    slot = validSessionSlot(session, rec, panel, slot)
    if not slot then
        return
    end
    if session.mode == 'armory' and panel == 'player' then
        local stack = session.core.playerInv:Get(slot)
        if not Gear.IsIssued(stack) then
            notify(src, 'Armory', 'Only gear issued here can be handed in', 'warning')
            push(src)
            return
        end
    end
    local result = Session.QuickMove(session.core, panel, slot)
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
    local rec = Store.GetPlayer(src)
    slot = validSessionSlot(session, rec, panel, slot)
    if not slot then
        return
    end
    if session.mode == 'armory' and panel ~= 'player' then
        notify(src, 'Armory', 'Take it first (drag or Shift+click)', 'warning')
        return
    end
    if not Session.SplitHalf(session.core, panel, slot) then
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
    local rec = Store.GetPlayer(src)
    slot = validSessionSlot(session, rec, panel, slot)
    if not slot then
        return
    end
    if session.mode == 'armory' and panel ~= 'player' then
        notify(src, 'Armory', 'Take it first (drag or Shift+click)', 'warning')
        return
    end
    local result = Session.Drop(session.core, panel, slot, tonumber(count) or 0)
    raiseTransfers(src, result.events)
    persistSession(src)
    push(src)
end)

RegisterNetEvent('delib_inventory:server:assignHotbar', function(slot, panel, itemSlot)
    local src = source
    local rec = Store.GetPlayer(src)
    slot = Access.ValidSlot(slot, 5)
    itemSlot = Access.ValidSlot(itemSlot, rec.inventory.slotCount)
    if not slot or not itemSlot then
        return
    end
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
    slot = Access.ValidSlot(slot, 5)
    if not slot then
        return
    end
    rec.hotbar:Clear(slot)
    persistSession(src)
    push(src)
end)

RegisterNetEvent('delib_inventory:server:swapHotbar', function(a, b)
    local src = source
    local rec = Store.GetPlayer(src)
    a = Access.ValidSlot(a, 5)
    b = Access.ValidSlot(b, 5)
    if not a or not b then
        return
    end
    rec.hotbar:Swap(a, b)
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
    slot = inv and Access.ValidSlot(slot, inv.slotCount) or nil
    local stack = inv and slot and inv:Get(slot)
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
    slot = Access.ValidSlot(slot, 5)
    if not slot then
        return
    end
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
    slot = inv and Access.ValidSlot(slot, inv.slotCount) or nil
    amount = tonumber(amount) or 1
    if inv and slot then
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
    local slotIndex = inv and Access.ValidSlot(slot, inv.slotCount) or nil
    local stack = inv and slotIndex and inv:Get(slotIndex)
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
