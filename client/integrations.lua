DelibInventory = DelibInventory or {}

local Integrations = {}
DelibInventory.Integrations = Integrations

local registered = false

local function started(names)
    for i = 1, #names do
        if GetResourceState(names[i]) == 'started' then
            return names[i]
        end
    end
    return nil
end

function Integrations.InteractionsResource()
    return started({
        Config.InteractionsResourceName,
        'DELIB_Interactions',
        'Delib_Interact_FiveM',
        'delib_interactions',
        'delib_interact_fivem',
    })
end

function Integrations.CoreResource()
    return started({
        Config.CoreResourceName,
        'DELIB_Core',
        'Delib_Core',
        'delib_core',
    })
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
                id = 'DELIB_Inventory.open',
                label = 'Open Inventory',
                icon = 'dot',
                targetTypes = { 'vehicle' },
                requiresOnDuty = false,
                distance = 5.5,
                onSelect = function(ctx)
                    TriggerEvent('delib_inventory:client:requestOpen', {
                        preferVehicle = ctx and ctx.entity or nil,
                    })
                end,
            })
        end
    end)
    if ok then
        registered = true
        print('[DELIB_Inventory] Registered Collect Gear / Open Inventory with ' .. res)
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
