DelibInventory = DelibInventory or {}

local Store = {}
DelibInventory.Store = Store

local Inventory = DelibInventory.Inventory
local Codec = DelibInventory.Codec
local Json = DelibInventory.Json
local Vehicle = DelibInventory.Vehicle
local Gear = DelibInventory.Gear
local PedSearch = DelibInventory.PedSearch
local Access = DelibInventory.Access

local data = Codec.EmptyStore()
local dirty = false
local saveAt = 0
local sessions = {}
local pedPockets = {}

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

local function encodePlayerRecord(rec)
    if type(rec) ~= 'table' then
        return rec
    end
    if rec._live then
        rec.hotbar:Sync(rec.inventory)
        return Codec.EncodePlayer(rec.inventory, rec.hotbar)
    end
    return rec
end

local function encodeVehicleRecord(rec)
    if type(rec) ~= 'table' then
        return rec
    end
    if rec._live and rec.inventory then
        if rec.inventory:UsedSlots() == 0 then
            return nil
        end
        return Codec.EncodeInventory(rec.inventory)
    end
    return rec
end

--- Disk snapshot of live inventories. Never replaces the in-memory objects that
--- open sessions still point at (that swap made every armory take after the first fail).
function Store.Serialize()
    local out = Codec.EmptyStore()
    out.version = data.version or 1
    for key, rec in pairs(data.players) do
        out.players[key] = encodePlayerRecord(rec)
    end
    for key, rec in pairs(data.trunks) do
        local encoded = encodeVehicleRecord(rec)
        if encoded ~= nil then
            out.trunks[key] = encoded
        end
    end
    for key, rec in pairs(data.gloveboxes) do
        local encoded = encodeVehicleRecord(rec)
        if encoded ~= nil then
            out.gloveboxes[key] = encoded
        end
    end
    return out
end

function Store.SaveNow()
    if not Config.SaveToDisk then
        dirty = false
        return true
    end
    local encoded = Json.encodeNative(Store.Serialize())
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
    local rec = ensurePlayer(src)
    rec.hotbar:Sync(rec.inventory)
    -- Keep the live inventory/hotbar objects. Encoding into a new table used to
    -- replace them, leaving session.core.playerInv pointing at a stale copy.
    Store.MarkDirty()
    return rec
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

function Store.PedKey(netId)
    return Access.PedContainerId(netId)
end

function Store.GetPedPockets(netId, label)
    local key = Store.PedKey(netId)
    if not key then
        return nil, nil
    end
    local rec = pedPockets[key]
    if type(rec) ~= 'table' or rec._live ~= true or not rec.inventory then
        rec = {
            _live = true,
            inventory = PedSearch.CreateContainer(netId),
            label = label,
            netId = Access.NormalizeNetId(netId),
        }
        pedPockets[key] = rec
    elseif label and label ~= '' then
        rec.label = label
    end
    return rec.inventory, key, rec
end

function Store.PersistPed(key, inv)
    if not key or not inv then
        return
    end
    local rec = pedPockets[key]
    if type(rec) ~= 'table' then
        rec = { _live = true, inventory = inv }
        pedPockets[key] = rec
        return
    end
    rec._live = true
    rec.inventory = inv
end

function Store.ClearPedCache()
    pedPockets = {}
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
        bucket[key] = { _live = true, inventory = inv }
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
    Store.SaveNow()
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
        playerEyebrow = 'Officer',
        tabs = {},
        tab = nil,
        accent = Config.AccentColor,
        uiScale = Config.UiScale,
    }
    if session then
        snap.mode = session.mode or 'player'
        snap.storageName = session.storageName or 'trunk'
        snap.netId = session.netId
        snap.plate = session.plate
        if session.mode == 'ped' then
            snap.title = 'OFFICER INVENTORY'
            snap.playerEyebrow = 'Officer'
        end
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
