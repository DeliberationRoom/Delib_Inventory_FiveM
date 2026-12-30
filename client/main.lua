DelibInventory = DelibInventory or {}

local snapshot = nil
local opening = false
local armoryBlip = nil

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

local function detectContext(opts)
    opts = opts or {}
    if opts.mode == 'armory' then
        return { mode = 'armory' }
    end
    if opts.mode == 'ped' or opts.mode == 'search' then
        return {
            mode = 'ped',
            pedNetId = opts.pedNetId or opts.netId,
            netId = opts.pedNetId or opts.netId,
            pedLabel = opts.pedLabel,
        }
    end
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then
        local veh = GetVehiclePedIsIn(ped, false)
        local id = vehicleIdentity(veh)
        if id then
            return { mode = 'glovebox', plate = id.plate, model = id.model, netId = id.netId }
        end
    end
    local trunkVeh = opts.preferVehicle
    if trunkVeh and DoesEntityExist(trunkVeh) then
        local id = vehicleIdentity(trunkVeh)
        if id then
            return { mode = 'trunk', plate = id.plate, model = id.model, netId = id.netId }
        end
    end
    trunkVeh = findTrunkVehicle()
    if trunkVeh then
        local id = vehicleIdentity(trunkVeh)
        if id then
            SetVehicleDoorOpen(trunkVeh, 5, false, false)
            return { mode = 'trunk', plate = id.plate, model = id.model, netId = id.netId, entity = trunkVeh }
        end
    end
    if nearArmory() then
        return { mode = 'armory' }
    end
    return { mode = 'player' }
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
    opening = true
    TriggerServerEvent('delib_inventory:server:open', detectContext(opts))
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
    DelibInventory.Nui.Open(data)
    DelibInventory.Weapons.SyncFromSnapshot(data)
end)

RegisterNetEvent('delib_inventory:client:openFailed', function()
    opening = false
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
    TriggerServerEvent('delib_inventory:server:requestSync')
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
    DelibInventory.Integrations.Unregister()
    if armoryBlip then
        RemoveBlip(armoryBlip)
        armoryBlip = nil
    end
end)
