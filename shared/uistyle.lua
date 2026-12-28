DelibInventory = DelibInventory or {}

local UiStyle = {}
DelibInventory.UiStyle = UiStyle

UiStyle.DefaultAccent = '#38bdf8'
UiStyle.WeightOk = 0
UiStyle.WeightWarn = 1
UiStyle.WeightFull = 2

function UiStyle.TryParseColor(text)
    local r, g, b = 56, 189, 248
    if text == nil or tostring(text):gsub('%s+', '') == '' then
        return false, r, g, b
    end
    local t = tostring(text):gsub('^%s+', ''):gsub('%s+$', '')
    if t:find(',', 1, true) then
        local p = {}
        for part in (t .. ','):gmatch('(.-),') do
            p[#p + 1] = part:gsub('^%s+', ''):gsub('%s+$', '')
        end
        local rr, gg, bb = tonumber(p[1]), tonumber(p[2]), tonumber(p[3])
        if #p ~= 3 or not rr or not gg or not bb then
            return false, r, g, b
        end
        if rr < 0 or rr > 255 or gg < 0 or gg > 255 or bb < 0 or bb > 255 then
            return false, r, g, b
        end
        return true, math.floor(rr), math.floor(gg), math.floor(bb)
    end
    if t:sub(1, 1) == '#' then
        t = t:sub(2)
    elseif t:lower():sub(1, 2) == '0x' then
        t = t:sub(3)
    end
    if #t ~= 6 or not t:match('^%x+$') then
        return false, r, g, b
    end
    local v = tonumber(t, 16)
    return true, (v >> 16) & 255, (v >> 8) & 255, v & 255
end

function UiStyle.Fade(elapsedMs, durationMs, opening)
    if durationMs == nil or durationMs <= 0 then
        return opening and 1 or 0
    end
    local t = math.max(0, math.min(1, elapsedMs / durationMs))
    local e = t * t * (3 - 2 * t)
    return opening and e or (1 - e)
end

function UiStyle.WeightStateOf(used, max)
    if max == nil or max <= 0 then
        return UiStyle.WeightOk
    end
    local f = used / max
    if f >= 0.95 then
        return UiStyle.WeightFull
    end
    if f >= 0.70 then
        return UiStyle.WeightWarn
    end
    return UiStyle.WeightOk
end

function UiStyle.WeightFraction(used, max)
    if max == nil or max <= 0 then
        return 0
    end
    return math.max(0, math.min(1, used / max))
end
