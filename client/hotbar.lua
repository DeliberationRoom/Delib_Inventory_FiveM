DelibInventory = DelibInventory or {}

local HotbarHud = {}
DelibInventory.HotbarHud = HotbarHud

local useState = DelibInventory.Hotbar.NewUseState()
local actionLockUntil = 0

local function hotbarActionBlocked()
    if GetGameTimer() < actionLockUntil then
        return true
    end
    return DelibInventory.Weapons.IsBusy and DelibInventory.Weapons.IsBusy()
end

function HotbarHud.ReleaseAction()
    actionLockUntil = 0
end

function HotbarHud.UseState()
    return useState
end

function HotbarHud.ActiveName()
    if useState.activeName and useState.activeName ~= '' then
        return useState.activeName
    end
    return DelibInventory.ToolsClient.Active()
end

function HotbarHud.ActiveSlot()
    return useState.activeSlot or 0
end

function HotbarHud.ClearActive()
    useState.activeSlot = 0
    useState.activeName = ''
    useState.kind = ''
end

local function nuiSlots(slots)
    local out = {}
    if type(slots) ~= 'table' then
        return out
    end
    for k, v in pairs(slots) do
        local i = tonumber(k)
        if i then
            out[tostring(i)] = v
        end
    end
    return out
end

function HotbarHud.Decorate(snapshot)
    if type(snapshot) ~= 'table' then
        return snapshot
    end
    snapshot.active = HotbarHud.ActiveName()
    snapshot.activeSlot = HotbarHud.ActiveSlot()
    if snapshot.hotbar then
        snapshot.hotbar = nuiSlots(snapshot.hotbar)
    end
    if snapshot.player and snapshot.player.slots then
        snapshot.player.slots = nuiSlots(snapshot.player.slots)
    end
    if snapshot.other and snapshot.other.slots then
        snapshot.other.slots = nuiSlots(snapshot.other.slots)
    end
    return snapshot
end

function HotbarHud.Push(snapshot, visible)
    snapshot = snapshot or {}
    SendNUIMessage({
        action = 'hotbar',
        data = {
            visible = DelibInventory.Holster.HudVisible({
                showHotbar = visible and Config.ShowHotbar,
                nuiOpen = DelibInventory.Nui.IsOpen(),
                pauseMenu = false,
            }),
            slots = nuiSlots(snapshot.hotbar or {}),
            keys = Config.HotbarKeys,
            active = HotbarHud.ActiveName(),
            activeSlot = HotbarHud.ActiveSlot(),
            accent = Config.AccentColor,
        },
    })
end

local function slotItem(snapshot, slot)
    if not snapshot or not snapshot.hotbar then
        return nil
    end
    local entry = snapshot.hotbar[slot] or snapshot.hotbar[tostring(slot)]
    return entry and entry.item or nil
end

function HotbarHud.Press(slot)
    slot = tonumber(slot)
    if hotbarActionBlocked() then
        return
    end
    actionLockUntil = GetGameTimer() + 1800
    local snap = DelibInventory.Nui.Snapshot()
    local item = slotItem(snap, slot)
    if not item then
        TriggerServerEvent('delib_inventory:server:useHotbar', slot)
        return
    end
    local action = DelibInventory.Hotbar.Press(useState, slot, item)
    if action == 'holster' then
        local message = DelibInventory.Weapons.Holster()
        HotbarHud.ReleaseAction()
        if not message then
            return
        end
        DelibInventory.ToolsClient.Clear(true)
        DelibInventory.Notify.Send('Hotbar', 'Holstered ' .. (item.name or 'weapon'), 'info')
        HotbarHud.Push(snap, true)
        return
    end
    if action == 'stow' then
        DelibInventory.ToolsClient.Stow()
        HotbarHud.ReleaseAction()
        DelibInventory.Notify.Send('Hotbar', (item.name or 'Tool') .. ' put away', 'info')
        HotbarHud.Push(snap, true)
        return
    end
    TriggerServerEvent('delib_inventory:server:useHotbar', slot)
end

function HotbarHud.NoteUsed(item, slot)
    if not item then
        return
    end
    useState.activeSlot = tonumber(slot) or useState.activeSlot or 0
    useState.activeName = item.name or ''
    local meta = item.meta or item
    if (item.category == 'weapon') or (meta and meta.weaponHash) or (item.use == 'weapon') then
        useState.kind = 'weapon'
    elseif DelibInventory.Tools.IsHoldTool(item.name) then
        useState.kind = 'tool'
    else
        useState.kind = 'item'
        useState.activeSlot = 0
        useState.activeName = ''
    end
end
