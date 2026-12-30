DelibInventory = DelibInventory or {}

local Holster = {}
DelibInventory.Holster = Holster

-- Classic GTA V cop belt draw / holster. Upper-body flag 48 keeps locomotion free.
Holster.Dict = 'reaction@intimidation@cop@unarmed'
Holster.DrawClip = 'intro'
Holster.HolsterClip = 'outro'
Holster.AnimFlag = 48
Holster.SwapDelayMs = 300
Holster.AnimTimeoutMs = 1400
Holster.LoadTimeoutMs = 1500

function Holster.ShouldAnimate(inVehicle)
    return inVehicle ~= true
end

function Holster.ClipFor(action)
    if action == 'holster' then
        return Holster.HolsterClip
    end
    return Holster.DrawClip
end

function Holster.NewLock()
    return { busy = false, token = 0 }
end

function Holster.TryBegin(lock)
    if type(lock) ~= 'table' or lock.busy then
        return nil
    end
    lock.busy = true
    lock.token = (tonumber(lock.token) or 0) + 1
    return lock.token
end

function Holster.Finish(lock, token)
    if type(lock) == 'table' and token ~= nil and lock.token == token then
        lock.busy = false
    end
end

function Holster.IsBusy(lock)
    return type(lock) == 'table' and lock.busy == true
end

function Holster.HudVisible(opts)
    opts = opts or {}
    if opts.showHotbar == false then
        return false
    end
    if opts.nuiOpen then
        return false
    end
    if opts.pauseMenu then
        return false
    end
    return true
end

function Holster.CloseKeyMatches(pressed, openKey)
    local a = tostring(pressed or ''):gsub('^%s+', ''):gsub('%s+$', ''):lower()
    local b = tostring(openKey or 'I'):gsub('^%s+', ''):gsub('%s+$', ''):lower()
    if a == '' or b == '' then
        return false
    end
    return a == b
end

function Holster.IsTypingTarget(tagName, editable)
    if editable then
        return true
    end
    local tag = tostring(tagName or ''):upper()
    return tag == 'INPUT' or tag == 'TEXTAREA' or tag == 'SELECT'
end
