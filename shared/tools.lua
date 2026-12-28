DelibInventory = DelibInventory or {}

local Tools = {}
DelibInventory.Tools = Tools

function Tools.IsHoldTool(name)
    if name == nil or name == '' then
        return false
    end
    local want = tostring(name):lower()
    local list = DelibInventory.HoldTools
    for i = 1, #list do
        if list[i]:lower() == want then
            return true
        end
    end
    return false
end

function Tools.NewState()
    return setmetatable({ active = '' }, { __index = Tools })
end

function Tools:ActiveName()
    return self.active or ''
end

function Tools:IsActive(name)
    if name == nil or name == '' then
        return false
    end
    return self.active ~= '' and self.active:lower() == tostring(name):lower()
end

function Tools:Toggle(name)
    if name == nil or name == '' then
        return false, false
    end
    if self.active ~= '' and self.active:lower() == tostring(name):lower() then
        self.active = ''
        return true, false
    end
    self.active = name
    return true, true
end

function Tools:Clear()
    if self.active == '' then
        return false
    end
    self.active = ''
    return true
end
