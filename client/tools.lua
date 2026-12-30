DelibInventory = DelibInventory or {}

local ToolsClient = {}
DelibInventory.ToolsClient = ToolsClient

local state = DelibInventory.Tools.NewState()
local handlers = {}
local activatedAt = 0

function ToolsClient.State()
    return state
end

function ToolsClient.IsActive(name)
    return state:IsActive(name)
end

function ToolsClient.Active()
    return state:ActiveName()
end

function ToolsClient.OnChanged(fn)
    handlers[#handlers + 1] = fn
    return #handlers
end

local function raise(name)
    TriggerEvent('delib_inventory:activeChanged', name or '')
    for i = 1, #handlers do
        pcall(handlers[i], name or '')
    end
end

function ToolsClient.Clear(silent)
    if state:Clear() then
        raise('')
    elseif not silent then
        raise('')
    end
end

function ToolsClient.Stow()
    local name = state:ActiveName()
    if name == '' then
        return false
    end
    state:Clear()
    raise('')
    return true
end

function ToolsClient.Toggle(name)
    local _, now = state:Toggle(name)
    activatedAt = GetGameTimer()
    if now and not IsPedInAnyVehicle(PlayerPedId(), false) then
        SetCurrentPedWeapon(PlayerPedId(), DelibInventory.UnarmedHash, false)
    end
    raise(now and name or '')
    return now and (name .. ' in hand') or (name .. ' put away')
end

function ToolsClient.Update(snapshot)
    local active = state:ActiveName()
    if active == '' then
        return
    end
    local gone = true
    if snapshot and snapshot.player then
        for _, stack in pairs(snapshot.player.slots or {}) do
            if stack.name and stack.name:lower() == active:lower() then
                gone = false
                break
            end
        end
    end
    if not gone and GetGameTimer() - activatedAt > 1500 then
        local cur = GetSelectedPedWeapon(PlayerPedId())
        if cur ~= 0 and cur ~= DelibInventory.UnarmedHash then
            gone = true
        end
    end
    if gone then
        ToolsClient.Clear()
    end
end

local function applyHeal(amount)
    local ped = PlayerPedId()
    local health = GetEntityHealth(ped)
    local maxHealth = GetEntityMaxHealth(ped)
    if health >= maxHealth then
        return 'Already at full health', true
    end
    SetEntityHealth(ped, math.min(maxHealth, health + (amount or 100)))
    return nil, false
end

local function useAmmo(ammoType, qty)
    local ped = PlayerPedId()
    local cur = GetSelectedPedWeapon(ped)
    if cur == 0 or cur == DelibInventory.UnarmedHash then
        return 'Equip a matching weapon first', true
    end
    local groups = {
        pistol = 416676503,
        shotgun = 860033945,
        rifle = 970310034,
        smg = 3337201093,
    }
    local want = groups[tostring(ammoType or ''):lower()]
    if not want or GetWeapontypeGroup(cur) ~= want then
        return 'Equip a matching weapon first', true
    end
    AddAmmoToPed(ped, cur, qty or 30)
    return 'Reloaded +' .. tostring(qty or 30), false
end

local function toggleLight()
    local ped = PlayerPedId()
    local cur = GetSelectedPedWeapon(ped)
    if cur == 0 or cur == DelibInventory.UnarmedHash then
        return 'Equip a weapon first', true
    end
    local comps = { 'COMPONENT_AT_PI_FLSH', 'COMPONENT_AT_AR_FLSH', 'COMPONENT_AT_SR_FLSH' }
    for i = 1, #comps do
        local comp = GetHashKey(comps[i])
        if DoesWeaponTakeWeaponComponent(cur, comp) then
            if HasPedGotWeaponComponent(ped, cur, comp) then
                RemoveWeaponComponentFromPed(ped, cur, comp)
                return 'Weapon light removed', false
            end
            GiveWeaponComponentToPed(ped, cur, comp)
            return 'Weapon light attached', false
        end
    end
    return 'This weapon has no light mount', true
end

function ToolsClient.Use(dict, panel, slot)
    dict = dict or {}
    local use = DelibInventory.Actions.ResolveUse(dict)
    local name = dict.name or ''
    if use == '' then
        DelibInventory.Notify.Send('Inventory', name .. " can't be used", 'warning')
        return
    end

    local message, declined = nil, false
    if use == 'holdtool' then
        message = ToolsClient.Toggle(name)
    elseif use == 'weapon' then
        message, declined = DelibInventory.Weapons.Toggle(dict)
    elseif use == 'armor' then
        if GetPedArmour(PlayerPedId()) >= 100 then
            message, declined = 'Armor already full', true
        else
            SetPedArmour(PlayerPedId(), 100)
            message = 'Body armor on'
        end
    elseif use == 'heal' then
        local fail
        fail, declined = applyHeal(tonumber(dict.heal) or 100)
        message = fail or ('Used ' .. name)
    elseif use == 'ammo' then
        message, declined = useAmmo(dict.ammoType, tonumber(dict.ammoQty) or 30)
    elseif use == 'tactlight' then
        message, declined = toggleLight()
    elseif use == 'tablet' then
        DelibInventory.Nui.Close()
        message = 'Tablet opening'
    elseif use == 'radio' then
        -- Handheld radio: DELIB_Radio listens to delib_inventory:client:useItem.
        -- Succeed with no toast so inventory/hotbar use never warns "can't be used".
        message = nil
    else
        message, declined = name .. ' is carried gear', true
    end

    if declined then
        DelibInventory.Notify.Send('Inventory', message, 'warning')
        return
    end

    local consume = dict.consume == '1' or ((dict.category == 'medical' or dict.category == 'food') and dict.consume ~= '0')
    if consume then
        TriggerServerEvent('delib_inventory:server:consume', panel, slot, 1)
        DelibInventory.Notify.Send('Inventory', message or ('Used 1 ' .. name), 'success')
    elseif message then
        DelibInventory.Notify.Send('Inventory', message, 'info')
    end
end

RegisterNetEvent('delib_inventory:client:useItem', function(dict, panel, slot)
    ToolsClient.Use(dict, panel, slot)
    if DelibInventory.HotbarHud and DelibInventory.HotbarHud.ReleaseAction then
        DelibInventory.HotbarHud.ReleaseAction()
    end
    if DelibInventory.HotbarHud and DelibInventory.HotbarHud.NoteUsed then
        -- Hotbar presses resolve to a player slot; mark the matching assigned hotbar slot active.
        local snap = DelibInventory.Nui.Snapshot()
        if snap and snap.hotbar and dict and dict.name then
            for i = 1, 5 do
                local entry = snap.hotbar[i] or snap.hotbar[tostring(i)]
                if entry and entry.item and tostring(entry.item.name):lower() == tostring(dict.name):lower() then
                    local holdingWeapon = dict.use == 'weapon' or (dict.weaponHash and dict.weaponHash ~= '')
                    local holdingTool = DelibInventory.Tools.IsHoldTool(dict.name)
                    if holdingWeapon and DelibInventory.Weapons.IsHolding(dict) then
                        DelibInventory.HotbarHud.NoteUsed(dict, i)
                    elseif holdingWeapon then
                        DelibInventory.HotbarHud.ClearActive()
                    elseif holdingTool and DelibInventory.ToolsClient.IsActive(dict.name) then
                        DelibInventory.HotbarHud.NoteUsed(dict, i)
                    elseif holdingTool then
                        DelibInventory.HotbarHud.ClearActive()
                    end
                    break
                end
            end
        end
    end
    local snap = DelibInventory.Nui.Snapshot()
    if snap then
        if DelibInventory.Nui.IsOpen() then
            DelibInventory.Nui.Update(snap)
        else
            DelibInventory.HotbarHud.Push(snap, true)
        end
    end
end)
