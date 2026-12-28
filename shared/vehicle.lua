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
