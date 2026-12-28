DelibInventory = DelibInventory or {}

local Store = {}
DelibInventory.Store = Store

local Inventory = DelibInventory.Inventory
local Hotbar = DelibInventory.Hotbar
local Codec = DelibInventory.Codec
local Json = DelibInventory.Json
local Vehicle = DelibInventory.Vehicle
local Gear = DelibInventory.Gear

local data = Codec.EmptyStore()
local dirty = false
local saveAt = 0
local sessions = {}

local function nowMs()
    if type(GetGameTimer) == 'function' then
        return GetGameTimer()
    end
    return math.floor(os.clock() * 1000)
end

local function playerKey(src)
    if type(GetPlayerIdentifierByType) == 'function' then
        local license = GetPlayerIdentifierByType(src, 'license')
        if license and license ~= '' then
            return license
        end
    end
    if type(GetPlayerIdentifier) == 'function' then
        local id = GetPlayerIdentifier(src, 0)
        if id and id ~= '' then
            return id
        end
    end
    return 'src:' .. tostring(src)
end

function Store.PlayerKey(src)
    return playerKey(src)
end

local function newPlayerInv()
    return Inventory.New(Config.PlayerColumns, Config.PlayerRows, Config.MaxWeight, Config.MaxStack)
end

local function newTrunkInv()
    return Inventory.New(Config.TrunkColumns, Config.TrunkRows, Config.TrunkMaxWeight, Config.MaxStack)
end

local function newGloveInv()
    return Inventory.New(Config.GloveboxColumns, Config.GloveboxRows, Config.GloveboxMaxWeight, Config.MaxStack)
end

function Store.MarkDirty()
    dirty = true
    saveAt = nowMs() + (Config.SaveDebounceMs or 1500)
end

function Store.SaveNow()
    if not Config.SaveToDisk then
        dirty = false
        return true
    end
    local encoded = Json.encodeNative(data)
    local ok = SaveResourceFile(GetCurrentResourceName(), Config.StoreFile, encoded, -1)
    dirty = false
    return ok and true or false
end

function Store.TickSave()
    if dirty and nowMs() >= saveAt then
        Store.SaveNow()
    end
end

function Store.Load()
    data = Codec.EmptyStore()
    if not Config.SaveToDisk then
        return
    end
    local raw = LoadResourceFile(GetCurrentResourceName(), Config.StoreFile)
    if not raw or raw == '' then
        Store.SaveNow()
        return
    end
    local decoded = Json.decodeNative(raw)
    if type(decoded) ~= 'table' then
        return
    end
    data.version = decoded.version or 1
    data.players = decoded.players or {}
    data.trunks = decoded.trunks or {}
    data.gloveboxes = decoded.gloveboxes or {}
end

local function ensurePlayer(src)
    local key = playerKey(src)
    local rec = data.players[key]
    if type(rec) ~= 'table' or rec._live ~= true then
        local inv, hotbar = Codec.DecodePlayer(rec, Config.PlayerColumns, Config.PlayerRows, Config.MaxWeight, Config.MaxStack)
        rec = {
            _live = true,
            inventory = inv,
            hotbar = hotbar,
        }
        data.players[key] = rec
    end
    rec.inventory.maxWeight = Config.MaxWeight
    rec.inventory.columns = Config.PlayerColumns
    rec.inventory.rows = Config.PlayerRows
    rec.inventory.slotCount = Config.PlayerColumns * Config.PlayerRows
    return rec, key
end

function Store.GetPlayer(src)
    return ensurePlayer(src)
end

function Store.PersistPlayer(src)
    local rec, key = ensurePlayer(src)
    rec.hotbar:Sync(rec.inventory)
    data.players[key] = Codec.EncodePlayer(rec.inventory, rec.hotbar)
    data.players[key]._live = nil
    -- keep live objects after encode by reloading live cache
    local liveInv, liveHot = Codec.DecodePlayer(data.players[key], Config.PlayerColumns, Config.PlayerRows, Config.MaxWeight, Config.MaxStack)
    data.players[key] = { _live = true, inventory = liveInv, hotbar = liveHot }
    Store.MarkDirty()
end

local function findByPlate(bucket, plate)
    for key, _ in pairs(bucket) do
        if Vehicle.KeyMatchesPlate(key, plate) then
            return key
        end
    end
    return nil
end

local function ensureVehicleInv(bucket, model, plate, factory)
    local key = Vehicle.TrunkKey(model, plate)
    local rec = bucket[key]
    if type(rec) == 'table' and rec._live then
        return rec.inventory, key
    end
    if rec == nil then
        local plateKey = findByPlate(bucket, plate)
        if plateKey and plateKey ~= key then
            rec = bucket[plateKey]
            bucket[plateKey] = nil
        end
    end
    local inv
    if type(rec) == 'table' and rec._live then
        inv = rec.inventory
    elseif type(rec) == 'table' then
        inv = Codec.DecodeInventory(rec, factory().columns, factory().rows, factory().maxWeight, factory().maxStack)
        inv.maxWeight = factory().maxWeight
    else
        inv = factory()
    end
    bucket[key] = { _live = true, inventory = inv }
    return inv, key
end

function Store.GetTrunk(model, plate)
    return ensureVehicleInv(data.trunks, model, plate, newTrunkInv)
end

function Store.GetGlovebox(model, plate)
    return ensureVehicleInv(data.gloveboxes, model, plate, newGloveInv)
end

function Store.FindTrunkByPlate(plate, create)
    local key = findByPlate(data.trunks, plate)
    if key then
        local rec = data.trunks[key]
        if type(rec) == 'table' and rec._live then
            return rec.inventory, key
        end
        local inv = Codec.DecodeInventory(rec, Config.TrunkColumns, Config.TrunkRows, Config.TrunkMaxWeight, Config.MaxStack)
        data.trunks[key] = { _live = true, inventory = inv }
        return inv, key
    end
    if not create then
        return nil, nil
    end
    return Store.GetTrunk('', plate)
end

function Store.FindGloveByPlate(plate, create)
    local key = findByPlate(data.gloveboxes, plate)
    if key then
        local rec = data.gloveboxes[key]
        if type(rec) == 'table' and rec._live then
            return rec.inventory, key
        end
        local inv = Codec.DecodeInventory(rec, Config.GloveboxColumns, Config.GloveboxRows, Config.GloveboxMaxWeight, Config.MaxStack)
        data.gloveboxes[key] = { _live = true, inventory = inv }
        return inv, key
    end
    if not create then
        return nil, nil
    end
    return Store.GetGlovebox('', plate)
end

function Store.PersistVehicle(kind, key, inv)
    if not key or not inv then
        return
    end
    local bucket = kind == 'glovebox' and data.gloveboxes or data.trunks
    if inv:UsedSlots() == 0 then
        bucket[key] = nil
    else
        bucket[key] = Codec.EncodeInventory(inv)
        bucket[key] = { _live = true, inventory = inv }
        -- store encoded copy separately
        bucket[key]._encoded = Codec.EncodeInventory(inv)
    end
    Store.MarkDirty()
end

function Store.SetSession(src, session)
    sessions[src] = session
end

function Store.GetSession(src)
    return sessions[src]
end

function Store.ClearSession(src)
    sessions[src] = nil
end

function Store.FlushAll()
    for key, rec in pairs(data.players) do
        if type(rec) == 'table' and rec._live then
            rec.hotbar:Sync(rec.inventory)
            data.players[key] = Codec.EncodePlayer(rec.inventory, rec.hotbar)
        end
    end
    for key, rec in pairs(data.trunks) do
        if type(rec) == 'table' and rec._live then
            if rec.inventory:UsedSlots() == 0 then
                data.trunks[key] = nil
            else
                data.trunks[key] = Codec.EncodeInventory(rec.inventory)
            end
        end
    end
    for key, rec in pairs(data.gloveboxes) do
        if type(rec) == 'table' and rec._live then
            if rec.inventory:UsedSlots() == 0 then
                data.gloveboxes[key] = nil
            else
                data.gloveboxes[key] = Codec.EncodeInventory(rec.inventory)
            end
        end
    end
    Store.SaveNow()
    -- restore live caches for online use
    Store.LoadLiveAfterFlush()
end

function Store.LoadLiveAfterFlush()
    -- After flush, encoded tables replace live objects. Next GetPlayer/GetTrunk rehydrates.
end

function Store.SnapshotFor(src, session)
    local rec = ensurePlayer(src)
    rec.hotbar:Sync(rec.inventory)
    local snap = {
        player = rec.inventory:Snapshot(),
        hotbar = rec.hotbar:Snapshot(rec.inventory),
        other = nil,
        mode = 'player',
        title = 'INVENTORY',
        otherTitle = nil,
        storageName = 'trunk',
        armory = false,
        tabs = {},
        tab = nil,
        accent = Config.AccentColor,
        uiScale = Config.UiScale,
    }
    if session then
        snap.mode = session.mode or 'player'
        snap.storageName = session.storageName or 'trunk'
        if session.otherInv then
            snap.other = session.otherInv:Snapshot()
            snap.otherTitle = session.otherTitle
            snap.armory = session.mode == 'armory'
            snap.tabs = session.tabs or {}
            snap.tab = session.tab
        end
    end
    return snap
end

function Store.Catalog()
    return Gear.Catalog
end

function Store.NewArmoryShelf(tab)
    local tabs = Gear.Tabs(Gear.Catalog)
    local rows = math.max(4, Config.TrunkRows)
    -- tools tab has many items; grow rows so every catalog item in the tab is visible
    local count = 0
    for i = 1, #Gear.Catalog do
        if Gear.Catalog[i].tab:lower() == tostring(tab or tabs[1] or ''):lower() then
            count = count + 1
        end
    end
    rows = math.max(rows, math.ceil(math.max(count, 1) / 5))
    local shelf = Inventory.New(5, rows, 0, Config.MaxStack)
    Gear.FillArmory(shelf, Gear.Catalog, tab or tabs[1])
    return shelf, tabs
end
