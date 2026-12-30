DelibInventory = DelibInventory or {}

local Context = {}
DelibInventory.Context = Context

local function vehicleFields(identity)
    if type(identity) ~= 'table' then
        return nil
    end
    if not identity.plate or identity.plate == '' then
        return nil
    end
    return {
        plate = identity.plate,
        model = identity.model,
        netId = identity.netId,
        entity = identity.entity,
    }
end

--- Default `I` / Open path. Personal inventory always wins over nearby cars
--- and seated glovebox. The armory still opens when the officer is actually
--- standing in the station zone.
function Context.DefaultOpen(world)
    world = world or {}
    if world.atArmory then
        return { mode = 'armory' }
    end
    return { mode = 'player' }
end

--- Resolve an open request.
--- `opts` is the client payload (`mode`, `preferVehicle`, ped fields).
--- `world` is a snapshot of nearby state so tests do not need FiveM natives:
---   inVehicle, atArmory, vehicle, preferVehicle, nearbyTrunk
function Context.Resolve(opts, world)
    opts = opts or {}
    world = world or {}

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

    if opts.mode == 'glovebox' then
        if not world.inVehicle then
            return nil, 'not_in_vehicle'
        end
        local id = vehicleFields(world.vehicle)
        if not id then
            return nil, 'invalid_vehicle'
        end
        return {
            mode = 'glovebox',
            plate = id.plate,
            model = id.model,
            netId = id.netId,
            entity = id.entity,
        }
    end

    if opts.mode == 'trunk' or opts.preferVehicle ~= nil then
        if world.inVehicle then
            return nil, 'in_vehicle'
        end
        local id = vehicleFields(world.preferVehicle) or vehicleFields(world.nearbyTrunk)
        if not id then
            return nil, 'no_trunk'
        end
        return {
            mode = 'trunk',
            plate = id.plate,
            model = id.model,
            netId = id.netId,
            entity = id.entity,
        }
    end

    -- `I`, `/delib_inventory`, and the Open export land here. Nearby trunks,
    -- gloveboxes, and duty status must not rewrite this into a vehicle container.
    return Context.DefaultOpen(world)
end

function Context.VehicleWheelAction(inVehicle)
    if inVehicle then
        return { id = 'DELIB_Inventory.glovebox', label = 'Open Glovebox', mode = 'glovebox' }
    end
    return { id = 'DELIB_Inventory.trunk', label = 'Open Trunk', mode = 'trunk' }
end
