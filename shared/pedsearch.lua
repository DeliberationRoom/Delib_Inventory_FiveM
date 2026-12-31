DelibInventory = DelibInventory or {}

local PedSearch = {}
DelibInventory.PedSearch = PedSearch

local Inventory = DelibInventory.Inventory
local Access = DelibInventory.Access
local Item = DelibInventory.Item

PedSearch.Everyday = {
    { name = "Wallet with Driver's License", category = 'id', weight = 0.08, chance = 92, count = 1, icon = 'wallet_drivers_license' },
    { name = 'Smartphone', category = 'phone', weight = 0.18, chance = 86, count = 1, icon = 'smartphone_notification' },
    { name = 'House Keys', category = 'misc', weight = 0.06, chance = 80, count = 1, icon = 'house_keys' },
    { name = 'Loose Change', category = 'money', weight = 0.02, chance = 74, countMin = 1, countMax = 8, icon = 'loose_change' },
    { name = 'Cash Roll', category = 'money', weight = 0.04, chance = 42, countMin = 1, countMax = 3, icon = 'cash_roll' },
    { name = 'Cigarettes', category = 'misc', weight = 0.03, chance = 34, count = 1, icon = 'cigarettes' },
    { name = 'Gum or Mints', category = 'food', weight = 0.02, chance = 28, count = 1, icon = 'gum_or_mints' },
    { name = 'Folded Store Receipt', category = 'misc', weight = 0.01, chance = 24, count = 1, icon = 'folded_store_receipt' },
}

PedSearch.Contraband = {
    { name = 'Vacuum-Sealed Cannabis', category = 'drug', weight = 0.08, chance = 12, count = 1, icon = 'vacuum_sealed_cannabis' },
    { name = 'Cocaine Baggie', category = 'drug', weight = 0.04, chance = 8, count = 1, icon = 'cocaine_baggie' },
    { name = 'Folding Pocket Knife', category = 'weapon', weight = 0.12, chance = 10, count = 1, icon = 'pocket_knife' },
    { name = 'Spent Casing', category = 'evidence', weight = 0.02, chance = 7, count = 1, icon = 'loaded_magazine', evidence = true },
    { name = 'Glass Pipe', category = 'drug', weight = 0.05, chance = 6, count = 1, icon = 'glass_pipe' },
    { name = 'Unlabelled Pills', category = 'drug', weight = 0.03, chance = 6, countMin = 1, countMax = 4, icon = 'unlabelled_pills' },
    { name = 'Prepaid Cell Phones', category = 'phone', weight = 0.16, chance = 6, count = 1, icon = 'prepaid_cell_phones' },
    { name = 'Lock Picks', category = 'tool', weight = 0.08, chance = 5, count = 1, icon = 'lock_picks' },
    { name = 'Brass Knuckles', category = 'weapon', weight = 0.22, chance = 5, count = 1, icon = 'brass_knuckles' },
    { name = 'Syringe', category = 'drug', weight = 0.02, chance = 4, count = 1, icon = 'syringe' },
    { name = 'Forged Government ID', category = 'id', weight = 0.02, chance = 4, count = 1, icon = 'forged_government_id' },
    { name = 'Concealed Handgun', category = 'weapon', weight = 0.85, chance = 4, count = 1, icon = 'concealed_handgun' },
}

local function rng(seed)
    local state = math.floor(tonumber(seed) or 1) % 2147483647
    if state <= 0 then
        state = state + 2147483646
    end
    return function()
        state = (state * 48271) % 2147483647
        return state / 2147483647
    end
end

local function roll(nextRand, chance)
    return (nextRand() * 100) < (tonumber(chance) or 0)
end

local function countFor(spec, nextRand)
    if spec.countMin and spec.countMax then
        local span = spec.countMax - spec.countMin
        return spec.countMin + math.floor(nextRand() * (span + 1))
    end
    return spec.count or 1
end

function PedSearch.SeedFor(netId)
    local id = Access.NormalizeNetId(netId) or 1
    return (id * 1103515245 + 12345) % 2147483647
end

function PedSearch.ContainerId(netId)
    return Access.PedContainerId(netId)
end

function PedSearch.NewInventory()
    local columns = (Config and Config.PedSearchColumns) or 4
    local rows = (Config and Config.PedSearchRows) or 3
    local maxWeight = (Config and Config.PedSearchMaxWeight) or 8.0
    local maxStack = (Config and Config.MaxStack) or 99
    return Inventory.New(columns, rows, maxWeight, maxStack)
end

function PedSearch.GenerateItems(netId)
    local id = Access.NormalizeNetId(netId)
    if not id then
        return {}
    end
    local nextRand = rng(PedSearch.SeedFor(id))
    local items = {}
    local index = 0
    for i = 1, #PedSearch.Everyday do
        local spec = PedSearch.Everyday[i]
        if roll(nextRand, spec.chance) then
            index = index + 1
            items[#items + 1] = {
                name = spec.name,
                count = countFor(spec, nextRand),
                category = spec.category,
                weight = spec.weight,
                icon = spec.icon,
                evidence = spec.evidence == true,
                index = index,
            }
        end
    end
    for i = 1, #PedSearch.Contraband do
        local spec = PedSearch.Contraband[i]
        if roll(nextRand, spec.chance) then
            index = index + 1
            items[#items + 1] = {
                name = spec.name,
                count = countFor(spec, nextRand),
                category = spec.category,
                weight = spec.weight,
                icon = spec.icon,
                evidence = spec.evidence == true,
                index = index,
            }
        end
    end
    if #items == 0 then
        items[1] = {
            name = 'Loose Change',
            count = 1,
            category = 'money',
            weight = 0.02,
            icon = 'loose_change',
            evidence = false,
            index = 1,
        }
    end
    return items
end

function PedSearch.Fill(inv, netId)
    local id = Access.NormalizeNetId(netId)
    if not inv or not id then
        return inv
    end
    inv:Clear()
    local items = PedSearch.GenerateItems(id)
    for i = 1, #items do
        local spec = items[i]
        local meta = { icon = spec.icon, description = 'Found during a pocket search.' }
        if spec.evidence then
            meta.evidenceId = ('PED-%d-%02d'):format(id, spec.index)
            meta.stage = 'found'
            meta.caseNumber = ('PS-%d'):format(id)
        end
        inv:Add(spec.name, spec.count, spec.category, spec.weight, 'ped_search', meta)
    end
    return inv
end

function PedSearch.CreateContainer(netId)
    local inv = PedSearch.NewInventory()
    PedSearch.Fill(inv, netId)
    return inv
end

function PedSearch.Signature(inv)
    if not inv then
        return ''
    end
    local parts = {}
    for i = 1, inv.slotCount do
        local stack = inv:Get(i)
        if stack then
            parts[#parts + 1] = table.concat({
                tostring(i),
                stack.name,
                tostring(stack.count),
                tostring(stack.evidenceId or ''),
            }, ':')
        end
    end
    return table.concat(parts, '|')
end

function PedSearch.ItemFromStack(stack)
    return stack and Item.ToDictionary(stack) or nil
end

function PedSearch.Radius()
    return tonumber(Config and Config.PedSearchRadius) or 3.0
end

function PedSearch.ServerTolerance()
    return tonumber(Config and Config.PedSearchServerTolerance) or 1.0
end

function PedSearch.ServerRadius()
    return PedSearch.Radius() + PedSearch.ServerTolerance()
end

local function nativeCall(fn, ...)
    if type(fn) ~= 'function' then
        return nil
    end
    local ok, a, b, c = pcall(fn, ...)
    if not ok then
        return nil
    end
    return a, b, c
end

local function truthy(value)
    return value == true or value == 1
end

function PedSearch.NativeWorld()
    return {
        networkIdExists = function(id)
            if type(NetworkDoesNetworkIdExist) ~= 'function' then
                return nil
            end
            local exists = nativeCall(NetworkDoesNetworkIdExist, id)
            if exists == nil then
                return nil
            end
            return truthy(exists)
        end,
        netToPed = function(id)
            return nativeCall(NetToPed, id)
        end,
        netToVeh = function(id)
            return nativeCall(NetToVeh, id)
        end,
        entityFromNetId = function(id)
            return nativeCall(NetworkGetEntityFromNetworkId, id)
        end,
        entityExists = function(entity)
            if type(DoesEntityExist) ~= 'function' then
                return entity ~= nil and entity ~= 0
            end
            return truthy(nativeCall(DoesEntityExist, entity))
        end,
        isPed = function(entity)
            if type(IsEntityAPed) ~= 'function' then
                return nil
            end
            return truthy(nativeCall(IsEntityAPed, entity))
        end,
        isVehicle = function(entity)
            if type(IsEntityAVehicle) ~= 'function' then
                return nil
            end
            return truthy(nativeCall(IsEntityAVehicle, entity))
        end,
        pedInSeat = function(vehicle, seat)
            return nativeCall(GetPedInVehicleSeat, vehicle, seat)
        end,
        maxPassengers = function(vehicle)
            return nativeCall(GetVehicleMaxNumberOfPassengers, vehicle)
        end,
        netIdFromEntity = function(entity)
            return nativeCall(NetworkGetNetworkIdFromEntity, entity)
        end,
        registerNetworked = function(entity)
            nativeCall(NetworkRegisterEntityAsNetworked, entity)
        end,
        getCoords = function(entity)
            -- Live entity coords. Callers pass a ped so seated suspects are
            -- measured at the occupant, not the vehicle origin.
            return nativeCall(GetEntityCoords, entity)
        end,
    }
end

local function worldOf(world)
    return world or PedSearch.NativeWorld()
end

local function validEntity(world, entity)
    entity = tonumber(entity)
    if not entity or entity == 0 then
        return false
    end
    if world.entityExists and world.entityExists(entity) == false then
        return false
    end
    return true
end

function PedSearch.UnwrapSearchArg(value, label)
    if type(value) == 'table' then
        label = label or value.pedLabel or value.label
        value = value.pedNetId or value.netId or value.ped or value.entity or value[1]
    end
    return value, label
end

function PedSearch.OccupantPed(vehicle, world)
    world = worldOf(world)
    if not validEntity(world, vehicle) or type(world.pedInSeat) ~= 'function' then
        return nil
    end
    local driver = world.pedInSeat(vehicle, -1)
    if validEntity(world, driver) then
        return driver
    end
    local maxPass = 8
    if type(world.maxPassengers) == 'function' then
        maxPass = tonumber(world.maxPassengers(vehicle)) or 8
    end
    if maxPass < 1 then
        maxPass = 1
    end
    for seat = 0, maxPass - 1 do
        local occupant = world.pedInSeat(vehicle, seat)
        if validEntity(world, occupant) then
            return occupant
        end
    end
    return nil
end

function PedSearch.PedFromEntity(entity, world)
    world = worldOf(world)
    if not validEntity(world, entity) then
        return nil
    end
    local vehicle = world.isVehicle and world.isVehicle(entity)
    if vehicle == true then
        return PedSearch.OccupantPed(entity, world)
    end
    local ped = world.isPed and world.isPed(entity)
    if ped == false then
        return PedSearch.OccupantPed(entity, world)
    end
    return entity
end

function PedSearch.EnsureNetId(ped, world)
    world = worldOf(world)
    if not validEntity(world, ped) then
        return nil
    end
    local netId = Access.NormalizeNetId(world.netIdFromEntity and world.netIdFromEntity(ped))
    if netId then
        return netId
    end
    if world.registerNetworked then
        world.registerNetworked(ped)
        netId = Access.NormalizeNetId(world.netIdFromEntity and world.netIdFromEntity(ped))
    end
    return netId
end

local function entityFromNetworkId(id, world)
    local entity = world.netToPed and world.netToPed(id)
    if validEntity(world, entity) then
        return entity
    end
    entity = world.entityFromNetId and world.entityFromNetId(id)
    if validEntity(world, entity) then
        return entity
    end
    entity = world.netToVeh and world.netToVeh(id)
    if validEntity(world, entity) then
        return entity
    end
    return nil
end

function PedSearch.ResolveFromNetId(id, world)
    world = worldOf(world)
    local netId = Access.NormalizeNetId(id)
    if not netId then
        return nil, nil
    end
    local entity = entityFromNetworkId(netId, world)
    local ped = PedSearch.PedFromEntity(entity, world)
    if ped then
        local pedNet = PedSearch.EnsureNetId(ped, world)
        if pedNet then
            netId = pedNet
        end
    end
    return netId, ped
end

--- Resolve a SearchPed argument. Network ids win over local handles so a net id
--- is never mistaken for an unrelated entity that happens to share the number.
function PedSearch.ResolveSearchTarget(value, label, world)
    value, label = PedSearch.UnwrapSearchArg(value, label)
    local n = tonumber(value)
    if not n then
        return nil, nil, label
    end
    n = math.floor(n)
    world = worldOf(world)

    local netKnown = world.networkIdExists and world.networkIdExists(n)
    if netKnown == true then
        local netId, ped = PedSearch.ResolveFromNetId(n, world)
        return netId, ped, label
    end

    if netKnown == nil then
        local probed = entityFromNetworkId(n, world)
        if validEntity(world, probed) then
            local netId, ped = PedSearch.ResolveFromNetId(n, world)
            return netId, ped, label
        end
    end

    if world.entityExists and world.entityExists(n) then
        local ped = PedSearch.PedFromEntity(n, world)
        if ped then
            return PedSearch.EnsureNetId(ped, world), ped, label
        end
    end

    local netId, ped = PedSearch.ResolveFromNetId(n, world)
    return netId or Access.NormalizeNetId(n), ped, label
end

function PedSearch.LivePedCoords(entity, world)
    world = worldOf(world)
    local ped = PedSearch.PedFromEntity(entity, world)
    if not ped or type(world.getCoords) ~= 'function' then
        return nil, ped
    end
    return world.getCoords(ped), ped
end

--- Live ped coords for a network id. Vehicles resolve to the driver/occupant.
function PedSearch.CoordsFromNetId(netId, world)
    world = worldOf(world)
    local id = Access.NormalizeNetId(netId)
    if not id then
        return nil
    end
    local entity = world.entityFromNetId and world.entityFromNetId(id)
    if not validEntity(world, entity) then
        entity = entityFromNetworkId(id, world)
    end
    local coords = PedSearch.LivePedCoords(entity, world)
    return coords
end

function PedSearch.AsCoords(coords)
    if coords == nil then
        return nil
    end
    local dist = Access.Distance(coords, coords)
    if dist == nil then
        return nil
    end
    local ok, x, y, z = pcall(function()
        return coords.x, coords.y, coords.z
    end)
    if not ok then
        return nil
    end
    return { x = tonumber(x), y = tonumber(y), z = tonumber(z) }
end

function PedSearch.ClientInRange(officerCoords, pedCoords)
    return Access.WithinRange(PedSearch.AsCoords(officerCoords) or officerCoords, PedSearch.AsCoords(pedCoords) or pedCoords, PedSearch.Radius())
end

function PedSearch.ServerRangeAllows(officerCoords, pedCoords)
    local officer = PedSearch.AsCoords(officerCoords) or officerCoords
    local ped = PedSearch.AsCoords(pedCoords) or pedCoords
    return Access.RangeAllows(officer, ped, PedSearch.ServerRadius())
end
