DelibInventory = DelibInventory or {}

local Icons = {}
DelibInventory.Icons = Icons

function Icons.Normalize(s)
    if s == nil then
        return ''
    end
    local t = tostring(s):gsub('^%s+', ''):gsub('%s+$', ''):lower()
    local out = {}
    for i = 1, #t do
        local c = t:sub(i, i)
        if c == ' ' or c == '_' then
            out[#out + 1] = '_'
        elseif c:match('[%w%-]') then
            out[#out + 1] = c
        end
    end
    return table.concat(out):gsub('^_+', ''):gsub('_+$', '')
end

local function add(list, key)
    if key ~= nil and key ~= '' then
        for i = 1, #list do
            if list[i] == key then
                return
            end
        end
        list[#list + 1] = key
    end
end

function Icons.Candidates(name, explicitIcon)
    local list = {}
    add(list, Icons.Normalize(explicitIcon))
    local n = Icons.Normalize(name)
    add(list, n)
    local aliases = DelibInventory.IconAliases
    if list[1] and aliases[list[1]] then
        add(list, aliases[list[1]])
    end
    if n ~= '' and aliases[n] then
        add(list, aliases[n])
    end
    if DelibInventory.Items and DelibInventory.Items.EvidenceKey then
        add(list, DelibInventory.Items.EvidenceKey(name))
    end
    return list
end

function Icons.Pick(name, explicitIcon, exists)
    if DelibInventory.Items and DelibInventory.Items.IconFor and not exists then
        local png = DelibInventory.Items.IconFor(name, explicitIcon)
        if png then
            return png
        end
    end
    local candidates = Icons.Candidates(name, explicitIcon)
    for i = 1, #candidates do
        local k = candidates[i]
        if exists then
            if exists(k) then
                return k
            end
        elseif (DelibInventory.Items and DelibInventory.Items.PngKeys and DelibInventory.Items.PngKeys[k])
            or DelibInventory.DefaultIcons[k] then
            return k
        end
    end
    return nil
end
