DelibInventory = DelibInventory or {}

local Weapons = {}
DelibInventory.Weapons = Weapons

local managed = {}
local lastSync = 0
local animLock = DelibInventory.Holster.NewLock()

local function hashOf(meta)
    if type(meta) ~= 'table' then
        return 0
    end
    local v = meta.weaponHash
    if not v or v == '' then
        return 0
    end
    local h = DelibInventory.Gear.ResolveHash(v)
    if h == 0 then
        h = GetHashKey('WEAPON_' .. tostring(v):upper())
    end
    return h or 0
end

Weapons.HashOf = hashOf

local function unsignedHash(h)
    h = tonumber(h) or 0
    if h < 0 then
        h = h + 4294967296
    end
    return h
end

function Weapons.SameHash(a, b)
    return unsignedHash(a) ~= 0 and unsignedHash(a) == unsignedHash(b)
end

function Weapons.IsBusy()
    return DelibInventory.Holster.IsBusy(animLock)
end

local function unarmedHash()
    return GetHashKey('WEAPON_UNARMED')
end

local function inVehicle(ped)
    return IsPedInAnyVehicle(ped, false)
end

local function loadAnimDict(dict)
    if HasAnimDictLoaded(dict) then
        return true
    end
    RequestAnimDict(dict)
    local deadline = GetGameTimer() + (DelibInventory.Holster.LoadTimeoutMs or 1500)
    while not HasAnimDictLoaded(dict) do
        if GetGameTimer() > deadline then
            return false
        end
        Wait(0)
    end
    return true
end

local function clearHolsterAnim(ped, dict, clip)
    if ped and dict and clip and IsEntityPlayingAnim(ped, dict, clip, 3) then
        StopAnimTask(ped, dict, clip, 1.0)
    end
end

local function waitForAnim(ped, dict, clip, startedAt)
    local timeout = DelibInventory.Holster.AnimTimeoutMs or 1400
    while GetGameTimer() - startedAt < timeout do
        if inVehicle(ped) then
            break
        end
        if not IsEntityPlayingAnim(ped, dict, clip, 3) then
            break
        end
        Wait(0)
    end
end

-- Play an upper-body cop draw/holster clip, swap the weapon mid-reach, then clear.
-- Returns false when the lock is held so spam presses cannot stack animations.
local function withHolsterAnim(action, swap)
    local ped = PlayerPedId()
    local vehicle = inVehicle(ped)
    if not DelibInventory.Holster.ShouldAnimate(vehicle) then
        swap(ped, true)
        return true
    end

    local token = DelibInventory.Holster.TryBegin(animLock)
    if not token then
        return false
    end

    local dict = DelibInventory.Holster.Dict
    local clip = DelibInventory.Holster.ClipFor(action)
    local played = false

    local function finish()
        if played then
            clearHolsterAnim(PlayerPedId(), dict, clip)
        end
        DelibInventory.Holster.Finish(animLock, token)
    end

    ped = PlayerPedId()
    if inVehicle(ped) or not loadAnimDict(dict) then
        swap(PlayerPedId(), true)
        finish()
        return true
    end

    ped = PlayerPedId()
    TaskPlayAnim(ped, dict, clip, 8.0, -8.0, -1, DelibInventory.Holster.AnimFlag or 48, 0.0, false, false, false)
    played = true
    local startedAt = GetGameTimer()
    Wait(DelibInventory.Holster.SwapDelayMs or 300)
    ped = PlayerPedId()
    swap(ped, true)
    waitForAnim(ped, dict, clip, startedAt)
    finish()
    return true
end

function Weapons.Holster()
    if Weapons.IsBusy() then
        return nil, false
    end
    local ped = PlayerPedId()
    if Weapons.SameHash(GetSelectedPedWeapon(ped), unarmedHash()) then
        SetCurrentPedWeapon(ped, unarmedHash(), true)
        return 'Holstered', false
    end
    local started = withHolsterAnim('holster', function(target)
        SetCurrentPedWeapon(target, unarmedHash(), true)
    end)
    if not started then
        return nil, false
    end
    return 'Holstered', false
end

function Weapons.IsHolding(dict)
    local h = hashOf(dict and (dict.meta or dict) or dict)
    if h == 0 and dict then
        h = hashOf(dict)
    end
    if h == 0 then
        return false
    end
    return Weapons.SameHash(GetSelectedPedWeapon(PlayerPedId()), h)
end

function Weapons.Toggle(dict)
    local ped = PlayerPedId()
    local h = hashOf(dict)
    if h == 0 and dict and dict.meta then
        h = hashOf(dict.meta)
    end
    local name = dict.name or 'weapon'
    if h == 0 then
        return name .. ' is not a usable weapon', true
    end
    if Weapons.IsBusy() then
        return nil, false
    end
    DelibInventory.ToolsClient.Clear(true)

    if Weapons.SameHash(GetSelectedPedWeapon(ped), h) then
        local started = withHolsterAnim('holster', function(target)
            SetCurrentPedWeapon(target, unarmedHash(), true)
        end)
        if not started then
            return nil, false
        end
        return 'Holstered ' .. name, false
    end

    local ammo = tonumber(dict.ammo or (dict.meta and dict.meta.ammo)) or 0
    if not HasPedGotWeapon(ped, h, false) then
        GiveWeaponToPed(ped, h, ammo, false, false)
    end

    local started = withHolsterAnim('draw', function(target)
        if not HasPedGotWeapon(target, h, false) then
            GiveWeaponToPed(target, h, ammo, false, false)
        end
        SetCurrentPedWeapon(target, h, true)
        managed[h] = true
    end)
    if not started then
        return nil, false
    end
    return 'Equipped ' .. name, false
end

-- 157-165 are GTA weapon-select keys. Hotbar 1-5 share those keys, so they must
-- be blocked or a second press holsters and the game immediately re-draws the gun.
local wheelControls = { 12, 13, 14, 15, 16, 17, 37, 99, 100, 157, 158, 159, 160, 161, 162, 163, 164, 165, 261, 262 }

function Weapons.DisableWheelThisFrame()
    if not Config.ReplaceWeaponWheel then
        return
    end
    if IsPedInAnyVehicle(PlayerPedId(), false) then
        return
    end
    for i = 1, #wheelControls do
        local c = wheelControls[i]
        if c ~= 99 and c ~= 100 then
            DisableControlAction(0, c, true)
            DisableControlAction(1, c, true)
            DisableControlAction(2, c, true)
        end
    end
    HideHudComponentThisFrame(19)
    HideHudComponentThisFrame(20)
end

function Weapons.SyncFromSnapshot(snapshot)
    local ped = PlayerPedId()
    local present = {}
    local slots = snapshot and snapshot.player and snapshot.player.slots or {}
    for _, stack in pairs(slots) do
        local h = hashOf(stack.meta or stack)
        if h ~= 0 then
            present[h] = true
            managed[h] = true
            local ammo = tonumber((stack.meta and stack.meta.ammo) or stack.ammo) or 0
            if not HasPedGotWeapon(ped, h, false) then
                GiveWeaponToPed(ped, h, ammo, false, true)
            else
                local current = GetAmmoInPedWeapon(ped, h)
                if current ~= ammo and snapshot then
                    -- ammo is written back by the periodic sync
                end
            end
        end
    end
    for h in pairs(managed) do
        if not present[h] then
            managed[h] = nil
            if HasPedGotWeapon(ped, h, false) then
                RemoveWeaponFromPed(ped, h)
            end
        end
    end
end

function Weapons.SyncAmmo(snapshot)
    local now = GetGameTimer()
    if now - lastSync < 1000 then
        return
    end
    lastSync = now
    if not snapshot or not snapshot.player then
        return
    end
    local ped = PlayerPedId()
    for slot, stack in pairs(snapshot.player.slots or {}) do
        local h = hashOf(stack.meta or {})
        if h ~= 0 and HasPedGotWeapon(ped, h, false) then
            local ammo = GetAmmoInPedWeapon(ped, h)
            local stored = tonumber(stack.meta and stack.meta.ammo) or 0
            if ammo ~= stored then
                TriggerServerEvent('delib_inventory:server:setMeta', 'player', tonumber(slot), 'ammo', tostring(ammo))
            end
        end
    end
    Weapons.SyncFromSnapshot(snapshot)
end

RegisterNetEvent('delib_inventory:client:weaponsChanged', function()
    local snap = DelibInventory.Nui.Snapshot()
    if snap then
        Weapons.SyncFromSnapshot(snap)
    else
        TriggerServerEvent('delib_inventory:server:requestSync')
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then
        return
    end
    local dict = DelibInventory.Holster.Dict
    clearHolsterAnim(PlayerPedId(), dict, DelibInventory.Holster.DrawClip)
    clearHolsterAnim(PlayerPedId(), dict, DelibInventory.Holster.HolsterClip)
    animLock.busy = false
end)
