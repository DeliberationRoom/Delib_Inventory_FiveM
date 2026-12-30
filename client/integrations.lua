DelibInventory = DelibInventory or {}

local Integrations = {}
DelibInventory.Integrations = Integrations

local registered = false

function Integrations.InteractionsResource()
    return DelibInventory.Resources.Interactions()
end

function Integrations.CoreResource()
    return DelibInventory.Resources.Core()
end

function Integrations.TryRegister()
    if registered then
        return true
    end
    local res = Integrations.InteractionsResource()
    if not res then
        return false
    end
    local ok = pcall(function()
        if Config.ArmoryEnabled then
            exports[res]:RegisterWorldPoint({
                id = 'DELIB_Inventory.armory',
                label = 'Collect Gear',
                coords = { x = Config.ArmoryX, y = Config.ArmoryY, z = Config.ArmoryZ },
                radius = Config.ArmoryRadius,
                targetType = 'world',
                actions = {
                    {
                        id = 'DELIB_Inventory.armory.collect',
                        label = 'Collect Gear',
                        requiresOnDuty = Config.RequireDutyForArmory,
                        onSelect = function()
                            TriggerEvent('delib_inventory:client:requestOpen', { mode = 'armory' })
                        end,
                    },
                },
            })
        end
        if Config.RegisterOnInteractionsWheel then
            exports[res]:RegisterAction({
                id = 'DELIB_Inventory.trunk',
                label = 'Open Trunk',
                icon = 'dot',
                targetTypes = { 'vehicle' },
                requiresOnDuty = false,
                distance = 5.5,
                onSelect = function(ctx)
                    TriggerEvent('delib_inventory:client:requestOpen', {
                        mode = 'trunk',
                        preferVehicle = ctx and ctx.entity or nil,
                    })
                end,
            })
            exports[res]:RegisterAction({
                id = 'DELIB_Inventory.glovebox',
                label = 'Open Glovebox',
                icon = 'dot',
                targetTypes = { 'vehicle' },
                requiresOnDuty = false,
                distance = 5.5,
                onSelect = function()
                    TriggerEvent('delib_inventory:client:requestOpen', { mode = 'glovebox' })
                end,
            })
        end
    end)
    if ok then
        registered = true
        print('[DELIB_Inventory] Registered Collect Gear / Open Trunk / Open Glovebox with ' .. res)
    end
    return registered
end

function Integrations.Unregister()
    local res = Integrations.InteractionsResource()
    if not res or not registered then
        registered = false
        return
    end
    pcall(function()
        exports[res]:UnregisterWorldPoint('DELIB_Inventory.armory')
        exports[res]:UnregisterAction('DELIB_Inventory.open')
        exports[res]:UnregisterAction('DELIB_Inventory.trunk')
        exports[res]:UnregisterAction('DELIB_Inventory.glovebox')
    end)
    registered = false
end

CreateThread(function()
    for _ = 1, 20 do
        if Integrations.TryRegister() then
            break
        end
        Wait(3000)
    end
end)
