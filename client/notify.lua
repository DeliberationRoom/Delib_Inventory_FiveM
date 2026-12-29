DelibInventory = DelibInventory or {}

local Notify = {}
DelibInventory.Notify = Notify

function Notify.Resource()
    return DelibInventory.Resources.Notifications()
end

function Notify.Send(title, message, kind, duration)
    local res = Notify.Resource()
    if res then
        local ok = pcall(function()
            exports[res]:Notify(title or 'Inventory', message or '', kind or 'info', duration or 3500)
        end)
        if ok then
            return
        end
    end
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(tostring(message or title or ''))
    EndTextCommandThefeedPostTicker(false, true)
end

RegisterNetEvent('delib_inventory:client:notify', function(title, message, kind)
    Notify.Send(title, message, kind)
end)
