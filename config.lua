Config = Config or {}

-- Preferred sibling resource names. Runtime detection also tries common casing variants.
Config.CoreResourceName = 'DELIB_Core'
Config.InteractionsResourceName = 'DELIB_Interactions'
Config.NotificationsResourceName = 'DELIB_Notifications'

-- Letter/number key used with RegisterKeyMapping. Never use OEM or symbol keys.
Config.OpenKey = 'I'

Config.UiScale = 1.0
Config.AccentColor = '#3AB0E0'

Config.MaxWeight = 30.0
Config.TrunkMaxWeight = 60.0
Config.GloveboxMaxWeight = 8.0
Config.PlayerColumns = 5
Config.PlayerRows = 5
Config.TrunkColumns = 5
Config.TrunkRows = 4
Config.GloveboxColumns = 3
Config.GloveboxRows = 2
Config.MaxStack = 99

Config.SaveToDisk = true
Config.SaveDebounceMs = 1500
Config.StoreFile = 'data/inventory_store.json'

Config.ShowHotbar = true
Config.HotbarKeys = { '1', '2', '3', '4', '5' }
Config.ReplaceWeaponWheel = true

Config.ArmoryEnabled = true
Config.ArmoryX = 453.1
Config.ArmoryY = -980.1
Config.ArmoryZ = 30.69
Config.ArmoryRadius = 2.5
Config.ArmoryBlip = true
Config.RequireDutyForArmory = false
-- Server-side only. Client armoryAnywhere payloads are ignored.
-- true keeps /delib_armory and OpenArmory usable for private testing.
Config.AllowArmoryAnywhere = true

Config.TrunkRadius = 8.0
Config.PedSearchRadius = 3.0
-- Extra metres allowed on the server because replicated ped coords lag the client.
Config.PedSearchServerTolerance = 1.0
Config.PedSearchColumns = 4
Config.PedSearchRows = 3
Config.PedSearchMaxWeight = 8.0

Config.RegisterOnInteractionsWheel = true
Config.DevCommands = true

local function convarPresent(name)
    if type(GetConvar) ~= 'function' then
        return false
    end
    local value = GetConvar(name, '')
    return type(value) == 'string' and value ~= ''
end

local function readBoolConvar(name, current)
    if not convarPresent(name) then
        return current
    end
    local value = GetConvar(name, ''):lower()
    if value == '1' or value == 'true' or value == 'yes' or value == 'on' then
        return true
    end
    if value == '0' or value == 'false' or value == 'no' or value == 'off' then
        return false
    end
    return current
end

local function readStringConvar(name, current)
    if not convarPresent(name) then
        return current
    end
    return GetConvar(name, current)
end

local function readNumberConvar(name, current)
    if not convarPresent(name) then
        return current
    end
    local value = tonumber(GetConvar(name, ''))
    if value == nil then
        return current
    end
    return value
end

function ApplyDelibInventoryConvars()
    Config.OpenKey = readStringConvar('delib_inventory_open_key', Config.OpenKey)
    Config.AccentColor = readStringConvar('delib_inventory_accent', Config.AccentColor)
    Config.MaxWeight = readNumberConvar('delib_inventory_max_weight', Config.MaxWeight)
    Config.TrunkMaxWeight = readNumberConvar('delib_inventory_trunk_weight', Config.TrunkMaxWeight)
    Config.GloveboxMaxWeight = readNumberConvar('delib_inventory_glovebox_weight', Config.GloveboxMaxWeight)
    Config.ReplaceWeaponWheel = readBoolConvar('delib_inventory_replace_weapon_wheel', Config.ReplaceWeaponWheel)
    Config.RequireDutyForArmory = readBoolConvar('delib_inventory_require_duty', Config.RequireDutyForArmory)
    Config.AllowArmoryAnywhere = readBoolConvar('delib_inventory_armory_anywhere', Config.AllowArmoryAnywhere)
    Config.DevCommands = readBoolConvar('delib_inventory_dev_commands', Config.DevCommands)
    Config.ShowHotbar = readBoolConvar('delib_inventory_show_hotbar', Config.ShowHotbar)
end
