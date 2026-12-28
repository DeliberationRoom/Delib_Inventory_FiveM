DelibInventory = DelibInventory or {}

local Keys = {}
DelibInventory.Keys = Keys

function Keys.IsLetterOrNumber(key)
    if type(key) ~= 'string' then
        return false
    end
    local k = key:gsub('^%s+', ''):gsub('%s+$', '')
    if #k ~= 1 then
        return false
    end
    return k:match('^[A-Za-z0-9]$') ~= nil
end

function Keys.Normalize(key, fallback)
    if Keys.IsLetterOrNumber(key) then
        return tostring(key):upper()
    end
    return fallback
end

function Keys.SanitizeConfig()
    Config.OpenKey = Keys.Normalize(Config.OpenKey, 'I')
    local defaults = { '1', '2', '3', '4', '5' }
    Config.HotbarKeys = Config.HotbarKeys or defaults
    for i = 1, 5 do
        Config.HotbarKeys[i] = Keys.Normalize(Config.HotbarKeys[i], defaults[i])
    end
end
