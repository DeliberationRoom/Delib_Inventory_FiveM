DelibInventory = DelibInventory or {}

local Access = {}
DelibInventory.Access = Access

local function floorInt(value)
    local n = tonumber(value)
    if n == nil then
        return nil
    end
    if n ~= math.floor(n) then
        return nil
    end
    return n
end

function Access.ParseDutyResult(result)
    if result == true then
        return true
    end
    if result == false or result == nil then
        return false
    end
    if type(result) == 'table' then
        if result.ok == false then
            return false
        end
        return result.data == true
    end
    return false
end

--- Duty gate used by armory, trunk, and ped search.
--- When Core is started, fail closed: export errors and false results deny access.
--- When Core is not running, standalone dev mode stays open.
function Access.DutyAllows(coreStarted, exportOk, result)
    if not coreStarted then
        return true, 'standalone'
    end
    if not exportOk then
        return false, 'core_unavailable'
    end
    if Access.ParseDutyResult(result) then
        return true, 'on_duty'
    end
    return false, 'off_duty'
end

function Access.ArmoryAnywhereAllowed(configFlag)
    return configFlag == true
end

function Access.NormalizeNetId(value)
    local n = floorInt(value)
    if n == nil or n < 1 then
        return nil
    end
    return n
end

function Access.NormalizePlate(plate)
    local p = tostring(plate or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if p == '' or #p > 12 then
        return nil
    end
    if not p:match('[%w]') then
        return nil
    end
    return p
end

function Access.ValidSlot(slot, slotCount)
    local n = floorInt(slot)
    if n == nil or n < 1 then
        return nil
    end
    local maxSlots = tonumber(slotCount) or 0
    if maxSlots > 0 and n > maxSlots then
        return nil
    end
    return n
end

function Access.PedContainerId(netId)
    local id = Access.NormalizeNetId(netId)
    if not id then
        return nil
    end
    return 'ped_' .. tostring(id)
end

function Access.ValidPedContainerId(containerId, netId)
    local expected = Access.PedContainerId(netId)
    if not expected then
        return false
    end
    return tostring(containerId or '') == expected
end

local function coordComponent(coords, axis)
    if coords == nil then
        return nil
    end
    local ok, value = pcall(function()
        return coords[axis]
    end)
    if not ok then
        return nil
    end
    return tonumber(value)
end

--- Accepts Lua tables and FiveM vector3 values from GetEntityCoords.
function Access.Distance(a, b)
    local ax, ay, az = coordComponent(a, 'x'), coordComponent(a, 'y'), coordComponent(a, 'z')
    local bx, by, bz = coordComponent(b, 'x'), coordComponent(b, 'y'), coordComponent(b, 'z')
    if not ax or not ay or not az or not bx or not by or not bz then
        return nil
    end
    local dx, dy, dz = ax - bx, ay - by, az - bz
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

function Access.WithinRange(a, b, radius)
    local dist = Access.Distance(a, b)
    if dist == nil then
        return false
    end
    return dist <= (tonumber(radius) or 0)
end

--- Range is enforced only when both positions are known.
--- Missing/unverifiable coordinates do not block the session.
function Access.RangeAllows(playerCoords, targetCoords, radius)
    if playerCoords == nil or targetCoords == nil then
        return true, 'unverified'
    end
    if Access.WithinRange(playerCoords, targetCoords, radius) then
        return true, 'in_range'
    end
    return false, 'out_of_range'
end
