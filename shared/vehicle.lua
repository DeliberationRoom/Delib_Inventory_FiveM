DelibInventory = DelibInventory or {}

local Vehicle = {}
DelibInventory.Vehicle = Vehicle

function Vehicle.IsBehind(localX, localY, dimX, dimY)
    local half = (dimY or 0) / 2
    return localY < -half + 1.3 and localY > -half - 2.2 and math.abs(localX) < (dimX or 0) / 2 + 0.7
end

function Vehicle.TrunkKey(model, plate)
    local id = (tostring(model or ''):gsub('^%s+', ''):gsub('%s+$', '') .. '_' .. tostring(plate or ''):gsub('^%s+', ''):gsub('%s+$', '')):upper()
    local k = id:gsub('[^%w]', '_'):gsub('^_+', ''):gsub('_+$', '')
    if k == '' then
        return 'UNKNOWN'
    end
    return k
end

function Vehicle.PlateKey(plate)
    return Vehicle.TrunkKey('', plate)
end

function Vehicle.KeyMatchesPlate(key, plate)
    local pk = Vehicle.PlateKey(plate)
    if key == nil or key == '' or pk == '' then
        return false
    end
    local k = tostring(key):upper()
    return k == pk or k:sub(-(#pk + 1)) == ('_' .. pk)
end

Vehicle.TrunkDoor = 5

function Vehicle.NewTrunkLid()
    return { entity = nil, netId = nil, open = false }
end

function Vehicle.RememberTrunkLid(lid, entity, netId)
    if type(lid) ~= 'table' then
        return lid
    end
    lid.entity = entity
    lid.netId = netId
    lid.open = entity ~= nil or netId ~= nil
    return lid
end

function Vehicle.ClearTrunkLid(lid)
    if type(lid) ~= 'table' then
        return lid
    end
    lid.entity = nil
    lid.netId = nil
    lid.open = false
    return lid
end

--- Close the trunk inventory (and shut the lid) when the officer sits down,
--- the vehicle disappears, or they walk out of trunk range.
function Vehicle.ShouldAbortTrunk(lid, opts)
    opts = opts or {}
    if type(lid) ~= 'table' or not lid.open then
        return false
    end
    if opts.inVehicle then
        return true, 'in_vehicle'
    end
    if opts.vehicleExists == false then
        return true, 'missing_vehicle'
    end
    local radius = tonumber(opts.radius) or 8.0
    if opts.playerCoords and opts.vehicleCoords then
        local Access = DelibInventory.Access
        if Access and Access.WithinRange then
            if not Access.WithinRange(opts.playerCoords, opts.vehicleCoords, radius) then
                return true, 'out_of_range'
            end
        else
            local dx = (opts.playerCoords.x or 0) - (opts.vehicleCoords.x or 0)
            local dy = (opts.playerCoords.y or 0) - (opts.vehicleCoords.y or 0)
            local dz = (opts.playerCoords.z or 0) - (opts.vehicleCoords.z or 0)
            if math.sqrt(dx * dx + dy * dy + dz * dz) > radius then
                return true, 'out_of_range'
            end
        end
    end
    return false
end
