DelibInventory = DelibInventory or {}

local Session = {}
DelibInventory.Session = Session

local Item = DelibInventory.Item

Session.Player = 'player'
Session.Trunk = 'trunk'
Session.World = 'world'

local function weightOk(inv, removed, added)
    return inv.maxWeight <= 0 or (inv:TotalWeight() - removed + added) <= inv.maxWeight + 0.0001
end

function Session.New(playerInv, otherInv, otherPanel)
    return {
        playerInv = playerInv,
        otherInv = otherInv,
        otherPanel = otherPanel or Session.Trunk,
    }
end

function Session.Get(session, panel)
    if panel == Session.Player then
        return session.playerInv
    end
    if panel == session.otherPanel or panel == Session.Trunk or panel == 'glovebox' or panel == 'armory' or panel == 'ped' then
        return session.otherInv
    end
    return nil
end

function Session.Other(session, panel)
    if panel == Session.Player then
        return session.otherPanel
    end
    return Session.Player
end

function Session.Move(session, fromPanel, fromSlot, toPanel, toSlot, count)
    local result = { events = {}, message = nil, moved = 0 }
    local src = Session.Get(session, fromPanel)
    local dst = Session.Get(session, toPanel)
    if not src or not dst then
        result.message = 'That container is not open.'
        return result
    end
    local s = src:Get(fromSlot)
    if not s then
        return result
    end
    if toSlot < 1 or toSlot > dst.slotCount then
        return result
    end
    local n = count
    if n == nil or n <= 0 or n > s.count then
        n = s.count
    end

    if src == dst then
        if fromSlot == toSlot then
            return result
        end
        if n == s.count then
            if not src:MoveWithin(fromSlot, toSlot) then
                result.message = 'That stack is full.'
            else
                result.moved = n
            end
            return result
        end
        local probe = Item.CloneWithCount(s, n)
        local placed = src:PlaceAt(toSlot, probe, n)
        if placed > 0 then
            src:Take(fromSlot, placed)
            result.moved = placed
        else
            result.message = 'That slot is taken.'
        end
        return result
    end

    local t = dst:Get(toSlot)
    if t == nil or Item.CanStackWith(t, s) then
        local probe = Item.CloneWithCount(s, n)
        local placed = dst:PlaceAt(toSlot, probe, n)
        if placed <= 0 then
            result.message = (t ~= nil and dst:MaxStackOf(s) <= t.count) and 'That stack is full.' or 'Too heavy or no room.'
            return result
        end
        src:Take(fromSlot, placed)
        result.events[#result.events + 1] = { item = Item.CloneWithCount(s, placed), from = fromPanel, to = toPanel }
        result.moved = placed
        if placed < n then
            result.message = ('Only %d of %d fit.'):format(placed, n)
        end
        return result
    end

    if n ~= s.count then
        result.message = 'That slot is taken.'
        return result
    end
    if not weightOk(dst, Item.Weight(t), Item.Weight(s)) or not weightOk(src, Item.Weight(s), Item.Weight(t)) then
        result.message = 'Too heavy to swap.'
        return result
    end
    local a, b = Item.Clone(s), Item.Clone(t)
    src:ForceSet(fromSlot, b)
    dst:ForceSet(toSlot, a)
    result.events[#result.events + 1] = { item = Item.Clone(a), from = fromPanel, to = toPanel }
    result.events[#result.events + 1] = { item = Item.Clone(b), from = toPanel, to = fromPanel }
    result.moved = a.count
    return result
end

function Session.QuickMove(session, panel, slot)
    local result = { events = {}, message = nil, moved = 0 }
    local src = Session.Get(session, panel)
    local other = Session.Other(session, panel)
    local dst = Session.Get(session, other)
    if not src then
        return result
    end
    if not dst then
        result.message = 'No storage is open.'
        return result
    end
    local s = src:Get(slot)
    if not s then
        return result
    end
    local n = s.count
    local leftover = dst:AddStack(Item.CloneWithCount(s, n))
    local moved = n - leftover
    if moved <= 0 then
        result.message = 'No room (or too heavy).'
        return result
    end
    src:Take(slot, moved)
    result.events[#result.events + 1] = { item = Item.CloneWithCount(s, moved), from = panel, to = other }
    result.moved = moved
    if leftover > 0 then
        result.message = ('Only %d of %d fit.'):format(moved, n)
    end
    return result
end

function Session.SplitHalf(session, panel, slot)
    local inv = Session.Get(session, panel)
    local s = inv and inv:Get(slot)
    if not s or s.count < 2 then
        return false
    end
    return inv:Split(slot, math.floor(s.count / 2)) ~= nil
end

function Session.Drop(session, panel, slot, count)
    local result = { events = {}, message = nil, moved = 0 }
    local inv = Session.Get(session, panel)
    if not inv or not inv:Get(slot) then
        return result
    end
    local taken = inv:Take(slot, (count == nil or count <= 0) and 1000000 or count)
    if taken then
        result.events[#result.events + 1] = { item = taken, from = panel, to = Session.World }
        result.moved = taken.count
    end
    return result
end
