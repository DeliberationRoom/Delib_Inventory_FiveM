DelibInventory = DelibInventory or {}

local Nui = {}
DelibInventory.Nui = Nui

local open = false
local snapshot = nil
local closeHook = nil

function Nui.SetCloseHook(fn)
    closeHook = fn
end

local function runCloseHook()
    if type(closeHook) == 'function' then
        pcall(closeHook)
    end
end

function Nui.IsOpen()
    return open
end

function Nui.Snapshot()
    return snapshot
end

function Nui.SetSnapshot(data)
    snapshot = data
end

local function send(action, payload)
    SendNUIMessage({
        action = action,
        data = payload,
    })
end

local function decorate(data)
    if DelibInventory.HotbarHud and DelibInventory.HotbarHud.Decorate then
        data = DelibInventory.HotbarHud.Decorate(data)
    end
    if type(data) == 'table' then
        data.openKey = Config.OpenKey or 'I'
    end
    return data
end

function Nui.Open(data)
    snapshot = decorate(data)
    open = true
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(false)
    send('open', snapshot)
end

function Nui.Update(data)
    snapshot = decorate(data)
    if open then
        send('update', snapshot)
    else
        send('hotbar', snapshot)
    end
end

function Nui.Close()
    if not open then
        SetNuiFocus(false, false)
        send('close', {})
        runCloseHook()
        return
    end
    open = false
    SetNuiFocus(false, false)
    send('close', {})
    TriggerServerEvent('delib_inventory:server:close')
    runCloseHook()
end

function Nui.ForceRelease()
    open = false
    SetNuiFocus(false, false)
    send('close', {})
    runCloseHook()
end

function Nui.Hotbar(data)
    send('hotbar', data)
end

RegisterNUICallback('close', function(_, cb)
    Nui.Close()
    cb({ ok = true })
end)

RegisterNUICallback('move', function(data, cb)
    TriggerServerEvent('delib_inventory:server:move', data.fromPanel, data.fromSlot, data.toPanel, data.toSlot, data.count)
    cb({ ok = true })
end)

RegisterNUICallback('quickMove', function(data, cb)
    TriggerServerEvent('delib_inventory:server:quickMove', data.panel, data.slot)
    cb({ ok = true })
end)

RegisterNUICallback('split', function(data, cb)
    TriggerServerEvent('delib_inventory:server:split', data.panel, data.slot)
    cb({ ok = true })
end)

RegisterNUICallback('drop', function(data, cb)
    TriggerServerEvent('delib_inventory:server:drop', data.panel, data.slot, data.count)
    cb({ ok = true })
end)

RegisterNUICallback('use', function(data, cb)
    TriggerServerEvent('delib_inventory:server:use', data.panel, data.slot)
    cb({ ok = true })
end)

RegisterNUICallback('assignHotbar', function(data, cb)
    TriggerServerEvent('delib_inventory:server:assignHotbar', data.hotbarSlot, data.panel, data.slot)
    cb({ ok = true })
end)

RegisterNUICallback('clearHotbar', function(data, cb)
    TriggerServerEvent('delib_inventory:server:clearHotbar', data.slot)
    cb({ ok = true })
end)

RegisterNUICallback('swapHotbar', function(data, cb)
    TriggerServerEvent('delib_inventory:server:swapHotbar', data.from, data.to)
    cb({ ok = true })
end)

RegisterNUICallback('armoryTab', function(data, cb)
    TriggerServerEvent('delib_inventory:server:armoryTab', data.tab)
    cb({ ok = true })
end)

RegisterNUICallback('standardIssue', function(_, cb)
    TriggerServerEvent('delib_inventory:server:standardIssue')
    cb({ ok = true })
end)

RegisterNUICallback('returnGear', function(_, cb)
    TriggerServerEvent('delib_inventory:server:returnGear')
    cb({ ok = true })
end)

RegisterNUICallback('inspect', function(data, cb)
    DelibInventory.Notify.Send('Inspect', data and data.text or '', 'info', 4500)
    cb({ ok = true })
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then
        Nui.ForceRelease()
    end
end)
