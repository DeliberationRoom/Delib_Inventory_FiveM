DelibInventory = DelibInventory or {}

local Item = {}
DelibInventory.Item = Item

Item.KeyName = 'name'
Item.KeyCount = 'count'
Item.KeyCategory = 'category'
Item.KeyWeight = 'weight'
Item.KeySource = 'source'
Item.KeyCase = 'caseNumber'
Item.KeyEvidence = 'evidenceId'
Item.KeyStage = 'stage'

local function trim(s)
    return tostring(s or ''):gsub('^%s+', ''):gsub('%s+$', '')
end

local function same(a, b)
    return trim(a):lower() == trim(b):lower()
end

function Item.Create(name, count, category, weight, source, meta)
    local stack = {
        name = trim(name),
        count = tonumber(count) or 0,
        category = (category == nil or trim(category) == '') and DelibInventory.Categories.OfName(name) or DelibInventory.Categories.Normalize(category),
        unitWeight = 0,
        source = source,
        caseNumber = nil,
        evidenceId = nil,
        stage = nil,
        meta = {},
    }
    local w = tonumber(weight)
    if w == nil or w < 0 then
        stack.unitWeight = DelibInventory.Categories.DefaultWeight(stack.category)
    else
        stack.unitWeight = w
    end
    if type(meta) == 'table' then
        for k, v in pairs(meta) do
            if k ~= nil and tostring(k) ~= '' then
                local key = tostring(k)
                local lower = key:lower()
                if lower == 'casenumber' then
                    stack.caseNumber = v ~= nil and tostring(v) or nil
                elseif lower == 'evidenceid' then
                    stack.evidenceId = v ~= nil and tostring(v) or nil
                elseif lower == 'stage' then
                    stack.stage = v ~= nil and tostring(v) or nil
                else
                    stack.meta[key] = v ~= nil and tostring(v) or ''
                end
            end
        end
    end
    return stack
end

function Item.IsUnique(stack)
    return stack ~= nil and stack.evidenceId ~= nil and stack.evidenceId ~= ''
end

function Item.Weight(stack)
    if not stack then
        return 0
    end
    return (stack.unitWeight or 0) * (stack.count or 0)
end

function Item.Clone(stack)
    return Item.CloneWithCount(stack, stack and stack.count or 0)
end

function Item.CloneWithCount(stack, count)
    if not stack then
        return nil
    end
    local copy = {
        name = stack.name,
        count = count,
        category = stack.category,
        unitWeight = stack.unitWeight,
        source = stack.source,
        caseNumber = stack.caseNumber,
        evidenceId = stack.evidenceId,
        stage = stack.stage,
        meta = {},
    }
    for k, v in pairs(stack.meta or {}) do
        copy.meta[k] = v
    end
    return copy
end

function Item.CanStackWith(a, b)
    if not a or not b then
        return false
    end
    if Item.IsUnique(a) or Item.IsUnique(b) then
        return false
    end
    if not same(a.name, b.name) or not same(a.category, b.category) then
        return false
    end
    if math.abs((a.unitWeight or 0) - (b.unitWeight or 0)) > 0.0001 then
        return false
    end
    if not same(a.caseNumber, b.caseNumber) or not same(a.stage, b.stage) then
        return false
    end
    local am, bm = a.meta or {}, b.meta or {}
    local ac, bc = 0, 0
    for k, v in pairs(am) do
        ac = ac + 1
        if bm[k] ~= v then
            return false
        end
    end
    for _ in pairs(bm) do
        bc = bc + 1
    end
    return ac == bc
end

function Item.ToDictionary(stack)
    local d = {}
    if not stack then
        return d
    end
    for k, v in pairs(stack.meta or {}) do
        d[k] = v
    end
    d[Item.KeyName] = stack.name or ''
    d[Item.KeyCount] = tostring(stack.count or 0)
    d[Item.KeyCategory] = stack.category or ''
    d[Item.KeyWeight] = string.format('%.3f', stack.unitWeight or 0):gsub('0+$', ''):gsub('%.$', '')
    d[Item.KeySource] = stack.source or ''
    d[Item.KeyCase] = stack.caseNumber or ''
    d[Item.KeyEvidence] = stack.evidenceId or ''
    d[Item.KeyStage] = stack.stage or ''
    return d
end

function Item.FromDictionary(dict)
    if type(dict) ~= 'table' then
        return nil
    end
    local meta = {}
    for k, v in pairs(dict) do
        meta[k] = v
    end
    return Item.Create(
        dict.name or dict.Name,
        tonumber(dict.count or dict.Count) or 1,
        dict.category or dict.Category,
        tonumber(dict.weight or dict.Weight) or -1,
        dict.source or dict.Source,
        meta
    )
end

function Item.NameIs(stack, name)
    return stack ~= nil and trim(stack.name):lower() == trim(name):lower()
end
