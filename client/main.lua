DelibInventory = DelibInventory or {}

local snapshot = nil
local opening = false
local armoryBlip = nil
local pendingTrunk = nil
local trunkLid = DelibInventory.Vehicle.NewTrunkLid()

local function applyConfig()
    if type(ApplyDelibInventoryConvars) == 'function' then
        ApplyDelibInventoryConvars()
    end
    DelibInventory.Keys.SanitizeConfig()
end

local function vehicleIdentity(veh)
    if not veh or veh == 0 or not DoesEntityExist(veh) then
        return nil
    end
    local plate = (GetVehicleNumberPlateText(veh) or ''):gsub('^%s+', ''):gsub('%s+$', '')
    local model = GetEntityArchetypeName and GetEntityArchetypeName(veh) or tostring(GetEntityModel(veh))
    if not model or model == '' then
        model = tostring(GetEntityModel(veh))
    end
    return {
        entity = veh,
        plate = plate,
        model = model,
        netId = NetworkGetNetworkIdFromEntity(veh),
    }
end

local function findTrunkVehicle()
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then
        return nil
    end
    local coords = GetEntityCoords(ped)
    local handle, veh = FindFirstVehicle()
    local success = true
    local best, bestDist = nil, 8.0
    while success do
        if veh and veh ~= 0 and DoesEntityExist(veh) then
            local dist = #(coords - GetEntityCoords(veh))
            if dist < bestDist then
                local minDim, maxDim = GetModelDimensions(GetEntityModel(veh))
                local dimX = (maxDim.x - minDim.x)
                local dimY = (maxDim.y - minDim.y)
                local localPos = GetOffsetFromEntityGivenWorldCoords(veh, coords.x, coords.y, coords.z)
                if DelibInventory.Vehicle.IsBehind(localPos.x, localPos.y, dimX, dimY) then
                    best = veh
                    bestDist = dist
                end
            end
        end
        success, veh = FindNextVehicle(handle)
    end
    EndFindVehicle(handle)
    return best
end

local function nearArmory()
    if not Config.ArmoryEnabled then
        return false
    end
    local coords = GetEntityCoords(PlayerPedId())
    local dx = coords.x - Config.ArmoryX
    local dy = coords.y - Config.ArmoryY
    local dz = coords.z - Config.ArmoryZ
    return math.sqrt(dx * dx + dy * dy + dz * dz) <= Config.ArmoryRadius
end

local function resolveVehicleEntity(entity, netId)
    if entity and entity ~= 0 and DoesEntityExist(entity) then
        return entity
    end
    local id = DelibInventory.Access.NormalizeNetId(netId)
    if id and type(NetworkGetEntityFromNetworkId) == 'function' then
        local resolved = NetworkGetEntityFromNetworkId(id)
        if resolved and resolved ~= 0 and DoesEntityExist(resolved) then
            return resolved
        end
    end
    return nil
end

local function shutTrunkLid()
    local veh = resolveVehicleEntity(trunkLid.entity, trunkLid.netId)
    if veh then
        SetVehicleDoorShut(veh, DelibInventory.Vehicle.TrunkDoor, false)
    end
    DelibInventory.Vehicle.ClearTrunkLid(trunkLid)
    pendingTrunk = nil
end

local function openTrunkLid(entity, netId)
    local veh = resolveVehicleEntity(entity, netId)
    if not veh then
        return
    end
    SetVehicleDoorOpen(veh, DelibInventory.Vehicle.TrunkDoor, false, false)
    DelibInventory.Vehicle.RememberTrunkLid(trunkLid, veh, netId or NetworkGetNetworkIdFromEntity(veh))
end

local function detectContext(opts)
    opts = opts or {}
    local ped = PlayerPedId()
    local inVehicle = IsPedInAnyVehicle(ped, false)
    local world = {
        inVehicle = inVehicle,
        atArmory = nearArmory(),
    }
    if inVehicle then
        world.vehicle = vehicleIdentity(GetVehiclePedIsIn(ped, false))
    end
    if opts.preferVehicle and DoesEntityExist(opts.preferVehicle) then
        world.preferVehicle = vehicleIdentity(opts.preferVehicle)
    end
    if opts.mode == 'trunk' or opts.preferVehicle ~= nil then
        if not world.preferVehicle then
            world.nearbyTrunk = vehicleIdentity(findTrunkVehicle())
        end
    end
    return DelibInventory.Context.Resolve(opts, world)
end

local function requestOpen(opts)
    opts = opts or {}
    if DelibInventory.Nui.IsOpen() and opts.mode ~= 'ped' then
        DelibInventory.Nui.Close()
        return
    end
    if opening then
        return
    end
    local ctx, err = detectContext(opts)
    if not ctx then
        if err == 'not_in_vehicle' then
            DelibInventory.Notify.Send('Inventory', 'Sit in a vehicle to open the glovebox.', 'warning')
        elseif err == 'in_vehicle' then
            DelibInventory.Notify.Send('Inventory', 'Exit the vehicle to open the trunk.', 'warning')
        elseif err == 'no_trunk' then
            DelibInventory.Notify.Send('Inventory', 'Stand behind a vehicle to open the trunk.', 'warning')
        end
        return
    end
    opening = true
    pendingTrunk = ctx.mode == 'trunk' and { entity = ctx.entity, netId = ctx.netId } or nil
    TriggerServerEvent('delib_inventory:server:open', ctx)
end

function DelibInventory.OpenTrunk(entity)
    requestOpen({ mode = 'trunk', preferVehicle = entity })
end

function DelibInventory.OpenGlovebox()
    requestOpen({ mode = 'glovebox' })
end

local function resolveSearchTarget(pedNetId, pedLabel)
    local entity, netId
    if type(pedNetId) == 'table' then
        local payload = pedNetId
        pedLabel = pedLabel or payload.pedLabel or payload.label
        pedNetId = payload.pedNetId or payload.netId or payload.ped or payload.entity or payload[1]
    end
    local n = tonumber(pedNetId)
    if not n then
        return nil, nil, pedLabel
    end
    if DoesEntityExist and DoesEntityExist(n) and (type(IsEntityAPed) ~= 'function' or IsEntityAPed(n)) then
        entity = n
        if type(NetworkGetNetworkIdFromEntity) == 'function' then
            netId = NetworkGetNetworkIdFromEntity(n)
        end
        if (not netId or netId == 0) and type(NetworkRegisterEntityAsNetworked) == 'function' then
            pcall(NetworkRegisterEntityAsNetworked, n)
            if type(NetworkGetNetworkIdFromEntity) == 'function' then
                netId = NetworkGetNetworkIdFromEntity(n)
            end
        end
    else
        netId = n
        if type(NetworkGetEntityFromNetworkId) == 'function' then
            local resolved = NetworkGetEntityFromNetworkId(n)
            if resolved and resolved ~= 0 and DoesEntityExist and DoesEntityExist(resolved) then
                entity = resolved
            end
        end
    end
    netId = DelibInventory.Access.NormalizeNetId(netId)
    return netId, entity, pedLabel
end

function DelibInventory.SearchPed(pedNetId, pedLabel)
    local netId, entity, label = resolveSearchTarget(pedNetId, pedLabel)
    if not netId then
        DelibInventory.Notify.Send('Search', 'No suspect to search.', 'warning')
        return false
    end
    if entity and entity ~= 0 then
        local officer = PlayerPedId()
        local dist = #(GetEntityCoords(officer) - GetEntityCoords(entity))
        if dist > ((Config.PedSearchRadius or 3.5) + 1.5) then
            DelibInventory.Notify.Send('Search', 'You are too far from the suspect.', 'warning')
            return false
        end
    end
    if opening then
        return false
    end
    opening = true
    TriggerServerEvent('delib_inventory:server:open', {
        mode = 'ped',
        pedNetId = netId,
        netId = netId,
        pedLabel = label,
    })
    return true
end

RegisterNetEvent('delib_inventory:client:searchPed', function(pedNetId, pedLabel)
    DelibInventory.SearchPed(pedNetId, pedLabel)
end)

RegisterNetEvent('delib_inventory:client:requestOpen', function(opts)
    requestOpen(opts or {})
end)

RegisterNetEvent('delib_inventory:client:requestClose', function()
    DelibInventory.Nui.Close()
end)

RegisterNetEvent('delib_inventory:client:opened', function(data)
    opening = false
    snapshot = data
    if data and data.mode == 'trunk' then
        local pending = pendingTrunk or {}
        openTrunkLid(pending.entity, pending.netId or data.netId)
    else
        pendingTrunk = nil
        if trunkLid.open then
            shutTrunkLid()
        end
    end
    DelibInventory.Nui.Open(data)
    DelibInventory.Weapons.SyncFromSnapshot(data)
end)

RegisterNetEvent('delib_inventory:client:openFailed', function()
    opening = false
    pendingTrunk = nil
end)

RegisterNetEvent('delib_inventory:client:sync', function(data)
    snapshot = data
    DelibInventory.Nui.SetSnapshot(data)
    if DelibInventory.Nui.IsOpen() then
        DelibInventory.Nui.Update(data)
    end
    DelibInventory.Weapons.SyncFromSnapshot(data)
    DelibInventory.ToolsClient.Update(data)
end)

local function createBlip()
    if not Config.ArmoryBlip or armoryBlip then
        return
    end
    armoryBlip = AddBlipForCoord(Config.ArmoryX, Config.ArmoryY, Config.ArmoryZ)
    SetBlipSprite(armoryBlip, 110)
    SetBlipDisplay(armoryBlip, 4)
    SetBlipScale(armoryBlip, 0.8)
    SetBlipColour(armoryBlip, 3)
    SetBlipAsShortRange(armoryBlip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName('Police Armory')
    EndTextCommandSetBlipName(armoryBlip)
end

local function registerKeys()
    RegisterCommand('+delib_inventory', function()
        requestOpen({})
    end, false)
    RegisterCommand('-delib_inventory', function() end, false)
    RegisterKeyMapping('+delib_inventory', 'Open DELIB Inventory', 'keyboard', Config.OpenKey)

    RegisterCommand('delib_trunk', function()
        DelibInventory.OpenTrunk()
    end, false)
    RegisterCommand('delib_glovebox', function()
        DelibInventory.OpenGlovebox()
    end, false)

    for i = 1, 5 do
        local slot = i
        RegisterCommand('+delib_hotbar_' .. slot, function()
            if DelibInventory.Nui.IsOpen() then
                return
            end
            DelibInventory.HotbarHud.Press(slot)
        end, false)
        RegisterCommand('-delib_hotbar_' .. slot, function() end, false)
        RegisterKeyMapping('+delib_hotbar_' .. slot, 'DELIB Hotbar Slot ' .. slot, 'keyboard', Config.HotbarKeys[slot])
    end
end

CreateThread(function()
    applyConfig()
    createBlip()
    registerKeys()
    DelibInventory.Nui.SetCloseHook(shutTrunkLid)
    TriggerServerEvent('delib_inventory:server:requestSync')
end)

CreateThread(function()
    while true do
        if trunkLid.open and DelibInventory.Nui.IsOpen() then
            Wait(200)
            local ped = PlayerPedId()
            local veh = resolveVehicleEntity(trunkLid.entity, trunkLid.netId)
            local abort = DelibInventory.Vehicle.ShouldAbortTrunk(trunkLid, {
                inVehicle = IsPedInAnyVehicle(ped, false),
                vehicleExists = veh ~= nil,
                playerCoords = GetEntityCoords(ped),
                vehicleCoords = veh and GetEntityCoords(veh) or nil,
                radius = (Config.TrunkRadius or 8.0) + 1.5,
            })
            if abort then
                DelibInventory.Nui.Close()
            end
        else
            Wait(400)
        end
    end
end)

CreateThread(function()
    while true do
        local wait = 400
        local ped = PlayerPedId()
        local onFoot = not IsPedInAnyVehicle(ped, false)
        if Config.ReplaceWeaponWheel and onFoot then
            wait = 0
            DelibInventory.Weapons.DisableWheelThisFrame()
        end
        if snapshot then
            DelibInventory.Weapons.SyncAmmo(snapshot)
            DelibInventory.ToolsClient.Update(snapshot)
        end
        local paused = IsPauseMenuActive()
        if Config.ShowHotbar and not paused then
            wait = 0
            DelibInventory.HotbarHud.Push(snapshot, true)
        else
            DelibInventory.HotbarHud.Push(snapshot, false)
        end
        Wait(wait)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then
        return
    end
    DelibInventory.Nui.ForceRelease()
    shutTrunkLid()
    DelibInventory.Integrations.Unregister()
    if armoryBlip then
        RemoveBlip(armoryBlip)
        armoryBlip = nil
    end
end)
