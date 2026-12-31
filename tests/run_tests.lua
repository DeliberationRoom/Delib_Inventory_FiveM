-- Standalone Lua 5.4 test runner for DELIB_Inventory v1.0.3

local function scriptDir()
    local src = debug.getinfo(1, 'S').source
    if src:sub(1, 1) == '@' then
        src = src:sub(2)
    end
    return src:match('^(.*)[/\\]') or '.'
end

local root = scriptDir() .. '/..'
local function loadRoot(rel)
    dofile(root .. '/' .. rel)
end

loadRoot('config.lua')
loadRoot('shared/constants.lua')
loadRoot('shared/json.lua')
loadRoot('shared/categories.lua')
loadRoot('shared/item.lua')
loadRoot('shared/items.lua')
loadRoot('shared/inventory.lua')
loadRoot('shared/session.lua')
loadRoot('shared/hotbar.lua')
loadRoot('shared/gear.lua')
loadRoot('shared/actions.lua')
loadRoot('shared/tools.lua')
loadRoot('shared/icons.lua')
loadRoot('shared/keys.lua')
loadRoot('shared/holster.lua')
loadRoot('shared/vehicle.lua')
loadRoot('shared/context.lua')
loadRoot('shared/uistyle.lua')
loadRoot('shared/codec.lua')
loadRoot('shared/access.lua')
loadRoot('shared/pedsearch.lua')

local passed, failed = 0, 0
local failures = {}

local function assertEqual(actual, expected, msg)
    if actual ~= expected then
        error(('%s (expected %s, got %s)'):format(msg or 'assertEqual failed', tostring(expected), tostring(actual)), 2)
    end
end

local function assertTrue(cond, msg)
    if not cond then
        error(msg or 'assertTrue failed', 2)
    end
end

local function assertNear(actual, expected, msg)
    if math.abs((actual or 0) - (expected or 0)) > 0.001 then
        error(('%s (expected %s, got %s)'):format(msg or 'assertNear failed', tostring(expected), tostring(actual)), 2)
    end
end

local function test(name, fn)
    local ok, err = xpcall(fn, debug.traceback)
    if ok then
        passed = passed + 1
        print('[PASS] ' .. name)
    else
        failed = failed + 1
        failures[#failures + 1] = name
        print('[FAIL] ' .. name .. '\n' .. tostring(err))
    end
end

local Inventory = DelibInventory.Inventory
local Item = DelibInventory.Item
local Session = DelibInventory.Session
local Hotbar = DelibInventory.Hotbar
local Gear = DelibInventory.Gear
local Tools = DelibInventory.Tools
local Codec = DelibInventory.Codec
local Json = DelibInventory.Json
local Access = DelibInventory.Access
local PedSearch = DelibInventory.PedSearch

test('grid placement fills empty slots and stacks matching items', function()
    local inv = Inventory.New(5, 5, 0, 10)
    assertEqual(inv:Add('Bandage', 4, 'medical', -1, 'test', nil), 0)
    assertEqual(inv:Add('Bandage', 5, 'medical', -1, 'test', nil), 0)
    assertEqual(inv:UsedSlots(), 1)
    assertEqual(inv:Get(1).count, 9)
    assertEqual(inv:Add('Bandage', 4, 'medical', -1, 'test', nil), 0)
    assertEqual(inv:UsedSlots(), 2)
    assertEqual(inv:CountOf('Bandage'), 13)
    local tiny = Inventory.New(2, 1, 0, 5)
    assertEqual(tiny:Add('Coin', 20, 'misc', 0, 't', nil), 10)
    assertEqual(tiny:CountOf('Coin'), 10)
end)

test('weight caps reject overflow', function()
    local inv = Inventory.New(5, 5, 2.0, 50)
    local left = inv:Add('Brick', 10, 'misc', 0.5, 't', nil)
    assertEqual(left, 6)
    assertEqual(inv:CountOf('Brick'), 4)
    assertNear(inv:TotalWeight(), 2.0)
    assertEqual(inv:Add('Brick', 1, 'misc', 0.5, 't', nil), 1)
    local unlimited = Inventory.New(5, 5, 0, 50)
    assertEqual(unlimited:Add('Brick', 40, 'misc', 5, 't', nil), 0)
end)

test('move merge swap and split', function()
    local inv = Inventory.New(5, 5, 0, 20)
    inv:Add('Water', 10, 'food', -1, 't', nil)
    local to = inv:Split(1, 4)
    assertTrue(to ~= nil and inv:Get(1).count == 6 and inv:Get(to).count == 4, 'split 10 into 6+4')
    assertTrue(inv:Split(1, 6) == nil, 'cannot split whole stack')
    assertTrue(inv:MoveWithin(to, 7) and inv:Get(7) ~= nil and inv:Get(to) == nil, 'move to empty')
    assertTrue(inv:MoveWithin(7, 1) and inv:Get(1).count == 10 and inv:Get(7) == nil, 'merge matching')
end)

test('half split uses floor half', function()
    local inv = Inventory.New(5, 5, 0, 20)
    inv:Add('Flares', 5, 'tool', 0.2, 't', nil)
    local session = Session.New(inv, nil)
    assertTrue(Session.SplitHalf(session, 'player', 1))
    assertEqual(inv:Get(1).count, 3)
    local found = false
    for i = 1, inv.slotCount do
        if inv:Get(i) and inv:Get(i).count == 2 then
            found = true
        end
    end
    assertTrue(found, 'half of 5 is 2')
end)

test('evidence items never stack and keep metadata', function()
    local inv = Inventory.New(5, 5, 0, 20)
    inv:Add('Casing', 1, 'evidence', -1, 'scene', { evidenceId = 'EV1', caseNumber = 'C-9', stage = 'bagged', custom = 'print' })
    inv:Add('Casing', 1, 'evidence', -1, 'scene', { evidenceId = 'EV2' })
    assertEqual(inv:UsedSlots(), 2)
    local slot = inv:FindEvidence('EV1')
    assertTrue(slot ~= nil)
    assertEqual(inv:Get(slot).caseNumber, 'C-9')
    assertEqual(inv:Get(slot).stage, 'bagged')
    assertEqual(inv:Get(slot).meta.custom, 'print')
    assertEqual(Item.ToDictionary(inv:Get(slot)).evidenceId, 'EV1')
    assertTrue(not Item.CanStackWith(inv:Get(1), inv:Get(2)))
end)

test('cross-container transfers, swaps, and weight blocks', function()
    local p = Inventory.New(5, 5, 0, 20)
    local t = Inventory.New(5, 4, 0, 20)
    local s = Session.New(p, t, 'trunk')
    p:Add('Cone', 6, 'tool', -1, 't', nil)
    local r = Session.Move(s, 'player', 1, 'trunk', 3, 6)
    assertEqual(r.moved, 6)
    assertEqual(p:UsedSlots(), 0)
    assertEqual(t:Get(3).count, 6)
    assertEqual(r.events[1].from, 'player')
    assertEqual(r.events[1].to, 'trunk')
    r = Session.Move(s, 'trunk', 3, 'player', 1, 2)
    assertEqual(r.moved, 2)
    assertEqual(t:Get(3).count, 4)
    assertEqual(p:Get(1).count, 2)

    p:Add('Flare', 1, 'tool', -1, 't', nil)
    t:Add('Rope', 1, 'tool', -1, 't', nil)
    local fs, rs
    for i = 1, p.slotCount do if p:Get(i) and p:Get(i).name == 'Flare' then fs = i end end
    for i = 1, t.slotCount do if t:Get(i) and t:Get(i).name == 'Rope' then rs = i end end
    r = Session.Move(s, 'player', fs, 'trunk', rs, 1)
    assertEqual(p:Get(fs).name, 'Rope')
    assertEqual(t:Get(rs).name, 'Flare')

    local q = Session.New(Inventory.New(5, 5, 0, 20), Inventory.New(5, 4, 0, 20), 'trunk')
    q.playerInv:Add('Water', 3, 'food', -1, 't', nil)
    r = Session.QuickMove(q, 'player', 1)
    assertEqual(r.moved, 3)
    assertEqual(q.otherInv:CountOf('Water'), 3)

    local heavy = Session.New(Inventory.New(5, 5, 0, 20), Inventory.New(5, 4, 1, 20), 'trunk')
    heavy.playerInv:Add('Anvil', 1, 'tool', 5, 't', nil)
    r = Session.Move(heavy, 'player', 1, 'trunk', 1, 1)
    assertEqual(r.moved, 0)
    assertEqual(heavy.playerInv:CountOf('Anvil'), 1)
end)

test('drop reports a world transfer', function()
    local d = Session.New(Inventory.New(5, 5, 0, 20), nil)
    d.playerInv:Add('Junk', 2, 'misc', -1, 't', nil)
    local r = Session.Drop(d, 'player', 1, 2)
    assertEqual(d.playerInv:UsedSlots(), 0)
    assertEqual(r.events[1].to, 'world')
end)

test('hotbar dynamic refs update and clear', function()
    local inv = Inventory.New(5, 5, 0, 20)
    inv:Add('Bandage', 5, 'medical', -1, 't', nil)
    inv:Add('Flare', 2, 'tool', -1, 't', nil)
    inv:Add('Casing', 1, 'evidence', -1, 't', { evidenceId = 'EV1' })
    local hb = Hotbar.New()
    assertTrue(hb:Assign(1, inv:Get(1)))
    assertTrue(hb:Assign(4, inv:Get(1)) and not hb:IsAssigned(1) and hb:IsAssigned(4))
    hb:Assign(2, inv:Get(2))
    hb:Assign(3, inv:Get(3))
    assertEqual(hb:Resolve(3, inv).evidenceId, 'EV1')
    assertEqual(hb:CountOf(4, inv), 5)
    inv:Add('Bandage', 20, 'medical', -1, 't', nil)
    assertEqual(hb:CountOf(4, inv), 25)
    inv:RemoveByName('Bandage', 25)
    assertEqual(hb:Sync(inv), 1)
    assertTrue(not hb:IsAssigned(4))
    inv:Take(inv:FindEvidence('EV1'), 1)
    hb:Sync(inv)
    assertTrue(not hb:IsAssigned(3))
    assertTrue(hb:Swap(2, 5) and hb:IsAssigned(5) and not hb:IsAssigned(2))
    hb:Clear(5)
    assertTrue(not hb:IsAssigned(5))
    local back = Hotbar.Deserialize(hb:Serialize())
    assertEqual(back:KeyAt(3), hb:KeyAt(3))
end)

test('issued weapons auto-fill first free hotbar slot', function()
    local inv = Inventory.New(5, 5, 0, 10)
    inv:Add('Pistol', 1, 'weapon', 1, 'test', { weaponHash = '1' })
    inv:Add('Medkit', 1, 'medical', 1, 'test', nil)
    local hb = Hotbar.New()
    assertEqual(hb:AutoAssign(inv:Get(1)), 1)
    assertEqual(hb:AutoAssign(inv:Get(2)), 2)
    assertEqual(hb:AutoAssign(inv:Get(1)), 1)
end)

test('active hold tools toggle and clear', function()
    assertTrue(not Tools.IsHoldTool('Pistol'))
    assertTrue(Tools.IsHoldTool('slim jim'))
    assertTrue(Tools.IsHoldTool('Handcuffs'))
    local st = Tools.NewState()
    assertEqual(st:ActiveName(), '')
    local changed, now = st:Toggle('Slim Jim')
    assertTrue(changed and now and st:IsActive('slim jim'))
    changed, now = st:Toggle('Pry Bar')
    assertTrue(now and st:IsActive('Pry Bar') and not st:IsActive('Slim Jim'))
    changed, now = st:Toggle('Pry Bar')
    assertTrue(changed and not now and st:ActiveName() == '')
    st:Toggle('Camera')
    assertTrue(st:Clear() and not st:Clear())
end)

test('armory standard issue and return gear', function()
    local cat = Gear.Parse(Gear.DefaultLines())
    local tabs = Gear.Tabs(cat)
    assertEqual(#tabs, 5)
    assertEqual(tabs[1], 'Weapons')
    assertEqual(tabs[5], 'Armor/Ammo')
    local inv = Inventory.New(5, 5, 0, 99)
    local pistol = Gear.Find(cat, 'Combat Pistol')
    Gear.Issue(inv, pistol, 1)
    Gear.Issue(inv, pistol, 1)
    assertEqual(inv:UsedSlots(), 2)
    inv:Clear()
    local missed = {}
    local done = Gear.StandardIssue(inv, cat, missed)
    local function has(list, name)
        for i = 1, #list do if list[i] == name then return true end end
        return false
    end
    assertTrue(has(done, 'Combat Pistol') and has(done, 'Body Armor') and has(done, 'Medkit'))
    assertTrue(not has(done, 'Carbine Rifle'))
    assertEqual(#missed, 0)
    assertEqual(inv:CountOf('Evidence Bags'), 5)
    assertEqual(inv:CountOf('Handcuffs'), 2)
    assertEqual(#Gear.StandardIssue(inv, cat, nil), 0)
    inv:RemoveByName('Medkit', 1)
    local again = Gear.StandardIssue(inv, cat, nil)
    assertEqual(#again, 1)
    assertEqual(again[1], 'Medkit')
    local tiny = Inventory.New(5, 5, 2.5, 99)
    local skipped = {}
    Gear.StandardIssue(tiny, cat, skipped)
    assertTrue(tiny:TotalWeight() <= 2.5 and #skipped > 0)
    local returned = Gear.ReturnAll(inv)
    assertTrue(returned > 0 and inv:UsedSlots() == 0)
    inv:Add('Own Phone', 1, 'phone', -1, 'me', nil)
    Gear.Issue(inv, pistol, 1)
    Gear.ReturnAll(inv)
    assertTrue(inv:Has('Own Phone') and not inv:Has('Combat Pistol'))
    local shelf = Inventory.New(5, 4, 0, 99)
    Gear.FillArmory(shelf, cat, 'Weapons')
    assertEqual(shelf:UsedSlots(), 5)
    assertEqual(shelf:Get(1).name, 'Combat Pistol')
end)

test('glovebox is 3x2 with 8 kg cap', function()
    local glove = Inventory.New(3, 2, 8, 99)
    assertEqual(glove.slotCount, 6)
    assertEqual(glove:Add('Brick', 20, 'misc', 1, 't', nil), 12)
    assertNear(glove:TotalWeight(), 8)
end)

test('json and codec round trip inventories', function()
    local inv = Inventory.New(5, 5, 30, 99)
    inv:Add('Odd | name', 1, 'evidence', 0.7, 'scene', { evidenceId = 'EV|1', caseNumber = 'C;9', note = 'a=b' })
    inv:Add('Water', 7, 'food', -1, 'shop', nil)
    local encoded = Codec.EncodeInventory(inv)
    local text = Json.encode({ inventory = encoded })
    local decoded = Json.decode(text)
    local back = Codec.DecodeInventory(decoded.inventory, 5, 5, 30, 99)
    assertEqual(back:UsedSlots(), 2)
    local slot = back:FindEvidence('EV|1')
    assertTrue(slot ~= nil)
    assertEqual(back:Get(slot).caseNumber, 'C;9')
    assertEqual(back:CountOf('Water'), 7)
end)

test('keys reject OEM symbols and vehicle helpers work', function()
    assertTrue(DelibInventory.Keys.IsLetterOrNumber('I'))
    assertTrue(DelibInventory.Keys.IsLetterOrNumber('1'))
    assertTrue(not DelibInventory.Keys.IsLetterOrNumber('-'))
    assertEqual(DelibInventory.Keys.Normalize('OEM_PLUS', 'I'), 'I')
    assertTrue(DelibInventory.Vehicle.IsBehind(0, -3.2, 2, 5))
    assertTrue(not DelibInventory.Vehicle.IsBehind(0, 3, 2, 5))
    assertTrue(DelibInventory.Vehicle.KeyMatchesPlate(DelibInventory.Vehicle.TrunkKey('police', '12ABC345'), '12abc345'))
end)

test('icon aliases and default police gear keys exist', function()
    assertEqual(DelibInventory.Icons.Normalize('  Slim Jim '), 'slim_jim')
    local c = DelibInventory.Icons.Candidates('Medkit', nil)
    assertEqual(c[2], 'first_aid_kit')
    assertTrue(DelibInventory.DefaultIcons.duty_pistol)
    assertTrue(DelibInventory.DefaultIcons.fingerprint_kit)
    assertTrue(DelibInventory.DefaultIcons.camera)
end)

test('weight bar states and accent parse', function()
    local ok, r, g, b = DelibInventory.UiStyle.TryParseColor('#38bdf8')
    assertTrue(ok and r == 0x38 and g == 0xbd and b == 0xf8)
    assertEqual(DelibInventory.UiStyle.WeightStateOf(10, 100), 0)
    assertEqual(DelibInventory.UiStyle.WeightStateOf(80, 100), 1)
    assertEqual(DelibInventory.UiStyle.WeightStateOf(99, 100), 2)
end)

test('moving a slot leaves populated neighbour slots untouched', function()
    local inv = Inventory.New(5, 5, 0, 20)
    inv:ForceSet(1, Item.Create('Handcuffs', 2, 'tool', 0.3, 't', nil))
    inv:ForceSet(2, Item.Create('Medkit', 1, 'medical', 1.0, 't', nil))
    inv:ForceSet(3, Item.Create('Radio', 1, 'phone', 0.3, 't', nil))
    inv:ForceSet(4, Item.Create('Slim Jim', 1, 'tool', 0.3, 't', nil))
    assertTrue(inv:MoveWithin(2, 8))
    assertEqual(inv:Get(1).name, 'Handcuffs')
    assertEqual(inv:Get(1).count, 2)
    assertEqual(inv:Get(3).name, 'Radio')
    assertEqual(inv:Get(4).name, 'Slim Jim')
    assertEqual(inv:Get(8).name, 'Medkit')
    assertTrue(inv:Get(2) == nil)

    local trunk = Inventory.New(5, 4, 0, 20)
    trunk:ForceSet(1, Item.Create('Pump Shotgun', 1, 'weapon', 3.0, 't', nil))
    trunk:ForceSet(2, Item.Create('Carbine Rifle', 1, 'weapon', 3.0, 't', nil))
    trunk:ForceSet(3, Item.Create('Body Armor', 1, 'tool', 3.0, 't', nil))
    local session = Session.New(inv, trunk, 'trunk')
    local r = Session.Move(session, 'trunk', 2, 'player', 6, 1)
    assertEqual(r.moved, 1)
    assertEqual(trunk:Get(1).name, 'Pump Shotgun')
    assertEqual(trunk:Get(3).name, 'Body Armor')
    assertTrue(trunk:Get(2) == nil)
    assertEqual(inv:Get(6).name, 'Carbine Rifle')
    assertEqual(inv:Get(1).name, 'Handcuffs')
    assertEqual(inv:Get(3).name, 'Radio')

    local snap = inv:Snapshot()
    assertEqual(snap.slots['1'].name, 'Handcuffs')
    assertEqual(snap.slots['3'].name, 'Radio')
    assertTrue(snap.slots['2'] == nil)
    assertEqual(Inventory.SlotAt(snap.slots, 1).name, 'Handcuffs')
    assertEqual(Inventory.SlotAt(snap.slots, 3).name, 'Radio')
end)

test('taking 5+ sequential items from armory to player inventory', function()
    local player = Inventory.New(5, 5, 30, 99)
    local shelf = Inventory.New(5, 4, 0, 99)
    Gear.FillArmory(shelf, Gear.Catalog, 'Weapons')
    local session = Session.New(player, shelf, 'armory')
    for i = 1, 5 do
        local r = Session.Move(session, 'armory', i, 'player', i, 1)
        assertEqual(r.moved, 1, 'armory drag ' .. i)
        Gear.FillArmory(shelf, Gear.Catalog, 'Weapons')
        session.otherInv = shelf
    end
    assertEqual(player:UsedSlots(), 5)
    assertEqual(player:Get(1).name, 'Combat Pistol')
    assertEqual(player:Get(2).name, 'Stun Gun')
    assertEqual(player:Get(3).name, 'Nightstick')
    assertEqual(player:Get(4).name, 'Carbine Rifle')
    assertEqual(player:Get(5).name, 'Pump Shotgun')

    -- Unlimited stock: take the same armory slot five more times after restock.
    for n = 1, 5 do
        local dest = 5 + n
        local r = Session.QuickMove(session, 'armory', 1)
        assertTrue(r.moved >= 1, 'quick-take ' .. n)
        Gear.FillArmory(shelf, Gear.Catalog, 'Weapons')
        session.otherInv = shelf
        assertTrue(player:Get(dest) ~= nil or player:CountOf('Combat Pistol') >= n + 1)
    end
    assertTrue(player:CountOf('Combat Pistol') >= 6)

    local issued = Inventory.New(5, 5, 30, 99)
    local missed = {}
    local done = Gear.StandardIssue(issued, Gear.Catalog, missed)
    assertTrue(#done >= 5)
    assertEqual(#missed, 0)
end)

test('hotbar equip then re-press same slot holsters', function()
    local pistol = { name = 'Combat Pistol', category = 'weapon', meta = { weaponHash = '1593441988', use = 'weapon' } }
    local cuffs = { name = 'Handcuffs', category = 'tool', meta = {} }
    local st = Hotbar.NewUseState()
    local action = Hotbar.Press(st, 1, pistol)
    assertEqual(action, 'equip')
    assertEqual(st.activeSlot, 1)
    assertEqual(st.activeName, 'Combat Pistol')
    action = Hotbar.Press(st, 1, pistol)
    assertEqual(action, 'holster')
    assertEqual(st.activeSlot, 0)
    assertEqual(st.activeName, '')

    action = Hotbar.Press(st, 2, cuffs)
    assertEqual(action, 'hold')
    assertEqual(st.activeSlot, 2)
    action = Hotbar.Press(st, 3, pistol)
    assertEqual(action, 'equip')
    assertEqual(st.activeSlot, 3)
    action = Hotbar.Press(st, 3, pistol)
    assertEqual(action, 'holster')
    action = Hotbar.Press(st, 2, cuffs)
    assertEqual(action, 'hold')
    action = Hotbar.Press(st, 2, cuffs)
    assertEqual(action, 'stow')
    assertEqual(st.activeSlot, 0)
end)

test('live player inventory survives persist so later armory takes stick', function()
    Config.SaveToDisk = false
    SaveResourceFile = SaveResourceFile or function() return true end
    LoadResourceFile = LoadResourceFile or function() return nil end
    GetCurrentResourceName = GetCurrentResourceName or function() return 'DELIB_Inventory' end
    loadRoot('server/store.lua')
    local Store = DelibInventory.Store
    Store.Load()
    local rec = Store.GetPlayer(7)
    local live = rec.inventory
    live:Add('Handcuffs', 1, 'tool', 0.3, 'armory', { issued = 'armory' })
    Store.PersistPlayer(7)
    local rec2 = Store.GetPlayer(7)
    assertTrue(rec2.inventory == live, 'persist must keep the live inventory object')
    rec2.inventory:Add('Medkit', 1, 'medical', 1.0, 'armory', { issued = 'armory' })
    Store.PersistPlayer(7)
    assertEqual(Store.GetPlayer(7).inventory:CountOf('Handcuffs'), 1)
    assertEqual(Store.GetPlayer(7).inventory:CountOf('Medkit'), 1)
    local encoded = Store.Serialize()
    assertTrue(encoded.players['src:7'] ~= nil or encoded.players[Store.PlayerKey(7)] ~= nil)
end)

test('every armory catalog item maps to a real PNG or a deliberate fallback', function()
    local missing = {}
    for i = 1, #Gear.Catalog do
        local g = Gear.Catalog[i]
        local icon = DelibInventory.Items.IconFor(g.name, g.extra and g.extra.icon)
        if g.name == 'Spike Strip' then
            assertTrue(icon == nil, 'Spike Strip has no bundled PNG')
        else
            assertTrue(icon ~= nil and DelibInventory.Items.HasPng(icon), g.name .. ' -> ' .. tostring(icon))
        end
        if g.name ~= 'Spike Strip' and not icon then
            missing[#missing + 1] = g.name
        end
    end
    assertEqual(#missing, 0)
    assertEqual(DelibInventory.Items.IconFor('Combat Pistol', nil), 'duty_pistol')
    assertEqual(DelibInventory.Items.IconFor('Pump Shotgun', nil), 'pump_shotgun')
    assertEqual(DelibInventory.Items.IconFor('Body Armor', nil), 'body_armor')
    assertEqual(DelibInventory.Icons.Pick('Medkit', nil), 'first_aid_kit')
end)

test('holster anim skips vehicles, locks spam, and picks cop clips', function()
    local Holster = DelibInventory.Holster
    assertTrue(Holster.ShouldAnimate(false))
    assertTrue(not Holster.ShouldAnimate(true))
    assertEqual(Holster.ClipFor('draw'), 'intro')
    assertEqual(Holster.ClipFor('holster'), 'outro')
    assertEqual(Holster.Dict, 'reaction@intimidation@cop@unarmed')
    assertEqual(Holster.AnimFlag, 48)
    assertTrue(Holster.SwapDelayMs >= 250 and Holster.SwapDelayMs <= 350)
    local lock = Holster.NewLock()
    local first = Holster.TryBegin(lock)
    assertTrue(first ~= nil and Holster.IsBusy(lock))
    assertTrue(Holster.TryBegin(lock) == nil, 'spam press must not start a second anim')
    Holster.Finish(lock, first)
    assertTrue(not Holster.IsBusy(lock))
    local second = Holster.TryBegin(lock)
    assertTrue(second ~= nil and second ~= first)
    Holster.Finish(lock, first)
    assertTrue(Holster.IsBusy(lock), 'stale token must not release a newer lock')
    Holster.Finish(lock, second)
    assertTrue(not Holster.IsBusy(lock))
end)

test('hotbar stays visible in vehicles and hides for inventory or pause', function()
    local Holster = DelibInventory.Holster
    assertTrue(Holster.HudVisible({ showHotbar = true, inVehicle = true }))
    assertTrue(Holster.HudVisible({ showHotbar = true, inVehicle = false }))
    assertTrue(not Holster.HudVisible({ showHotbar = false, inVehicle = true }))
    assertTrue(not Holster.HudVisible({ showHotbar = true, nuiOpen = true }))
    assertTrue(not Holster.HudVisible({ showHotbar = true, pauseMenu = true }))
end)

test('inventory toggle key closes unless an input is focused', function()
    local Holster = DelibInventory.Holster
    assertTrue(Holster.CloseKeyMatches('i', 'I'))
    assertTrue(Holster.CloseKeyMatches('I', 'i'))
    assertTrue(Holster.CloseKeyMatches('k', 'K'))
    assertTrue(not Holster.CloseKeyMatches('Escape', 'I'))
    assertTrue(Holster.IsTypingTarget('INPUT', false))
    assertTrue(Holster.IsTypingTarget('textarea', false))
    assertTrue(Holster.IsTypingTarget('DIV', true))
    assertTrue(not Holster.IsTypingTarget('DIV', false))
    assertTrue(not Holster.IsTypingTarget('BUTTON', false))
end)

test('ped search pockets are deterministic and seizures persist on re-search', function()
    local a = PedSearch.CreateContainer(42)
    local b = PedSearch.CreateContainer(42)
    local c = PedSearch.CreateContainer(99)
    assertTrue(a:UsedSlots() > 0, 'generated pockets should not be empty')
    assertEqual(PedSearch.Signature(a), PedSearch.Signature(b), 'same netId must generate the same pockets')
    assertEqual(PedSearch.ContainerId(42), 'ped_42')
    assertTrue(c:UsedSlots() > 0, 'a second ped still generates pockets')

    Config.SaveToDisk = false
    SaveResourceFile = SaveResourceFile or function() return true end
    LoadResourceFile = LoadResourceFile or function() return nil end
    GetCurrentResourceName = GetCurrentResourceName or function() return 'DELIB_Inventory' end
    loadRoot('server/store.lua')
    local Store = DelibInventory.Store
    Store.ClearPedCache()
    local pockets, key = Store.GetPedPockets(42, 'Suspect')
    assertEqual(key, 'ped_42')
    local firstSig = PedSearch.Signature(pockets)
    local again = Store.GetPedPockets(42, 'Suspect')
    assertTrue(again == pockets, 're-search must reuse the cached container')
    assertEqual(PedSearch.Signature(again), firstSig)

    local player = Inventory.New(5, 5, 30, 99)
    local session = Session.New(player, pockets, 'ped')
    local seizedName, seizedSlot
    for i = 1, pockets.slotCount do
        if pockets:Get(i) then
            seizedName = pockets:Get(i).name
            seizedSlot = i
            break
        end
    end
    assertTrue(seizedSlot ~= nil, 'need an item to seize')
    local moved = Session.Move(session, 'ped', seizedSlot, 'player', 1, pockets:Get(seizedSlot).count)
    assertTrue(moved.moved > 0, 'officer can seize a pocket item')
    assertEqual(player:Get(1).name, seizedName)
    Store.PersistPed(key, pockets)
    local remaining = Store.GetPedPockets(42)
    assertTrue(remaining == pockets)
    assertTrue(remaining:Get(seizedSlot) == nil, 'seized slot stays empty on re-search')
    assertEqual(remaining:CountOf(seizedName), 0)
    assertTrue(PedSearch.Signature(remaining) ~= firstSig, 'remaining pockets reflect the seizure')
end)

test('duty fails closed when Core is started and armoryAnywhere is server-owned', function()
    local allowed, reason = Access.DutyAllows(false, true, true)
    assertTrue(allowed and reason == 'standalone', 'standalone without Core stays open')

    allowed, reason = Access.DutyAllows(true, false, true)
    assertTrue(not allowed and reason == 'core_unavailable', 'Core export errors fail closed')

    allowed, reason = Access.DutyAllows(true, true, { ok = true, data = false })
    assertTrue(not allowed and reason == 'off_duty', 'off-duty officers are denied')

    allowed, reason = Access.DutyAllows(true, true, { ok = true, data = true })
    assertTrue(allowed and reason == 'on_duty')

    allowed = Access.DutyAllows(true, true, { ok = true, data = nil })
    assertTrue(not allowed, 'nil duty data is not treated as on duty')

    assertTrue(Access.ArmoryAnywhereAllowed(true))
    assertTrue(not Access.ArmoryAnywhereAllowed(false))
    assertTrue(not Access.ArmoryAnywhereAllowed(nil))
    -- Client payload is irrelevant; only the server flag matters.
    local clientClaim = true
    assertTrue(Access.ArmoryAnywhereAllowed(false) == false and clientClaim == true)
end)

test('trunk and search sessions reject bad container ids and slot indices', function()
    assertEqual(Access.NormalizePlate('  12ABC345  '), '12ABC345')
    assertTrue(Access.NormalizePlate('') == nil)
    assertTrue(Access.NormalizePlate('   ') == nil)
    assertTrue(Access.NormalizeNetId(0) == nil)
    assertTrue(Access.NormalizeNetId(-3) == nil)
    assertTrue(Access.NormalizeNetId(12.5) == nil)
    assertEqual(Access.NormalizeNetId(17), 17)
    assertEqual(Access.PedContainerId(17), 'ped_17')
    assertTrue(Access.ValidPedContainerId('ped_17', 17))
    assertTrue(not Access.ValidPedContainerId('trunk_17', 17))
    assertTrue(not Access.ValidPedContainerId('ped_18', 17))
    assertEqual(Access.ValidSlot(3, 12), 3)
    assertTrue(Access.ValidSlot(0, 12) == nil)
    assertTrue(Access.ValidSlot(13, 12) == nil)
    assertTrue(Access.ValidSlot(1.5, 12) == nil)
    assertTrue(Access.ValidSlot('nope', 12) == nil)

    local near, why = Access.RangeAllows({ x = 0, y = 0, z = 0 }, { x = 3, y = 0, z = 0 }, 8)
    assertTrue(near and why == 'in_range')
    near, why = Access.RangeAllows({ x = 0, y = 0, z = 0 }, { x = 40, y = 0, z = 0 }, 8)
    assertTrue(not near and why == 'out_of_range')
    near, why = Access.RangeAllows({ x = 0, y = 0, z = 0 }, nil, 8)
    assertTrue(near and why == 'unverified', 'missing vehicle coords stay unverified rather than blocking')

    -- FiveM GetEntityCoords returns vector3, which is not a Lua table.
    local function vector3(x, y, z)
        return setmetatable({}, {
            __index = { x = x, y = y, z = z },
            __tostring = function()
                return 'vector3'
            end,
        })
    end
    assertNear(Access.Distance(vector3(0, 0, 0), vector3(3, 0, 0)), 3.0)
    near, why = Access.RangeAllows(vector3(0, 0, 0), vector3(2, 0, 0), 3.0)
    assertTrue(near and why == 'in_range', 'live vector3 ped coords must be measurable')
end)

test('I-key default opens personal inventory beside cars and in vehicles', function()
    local Context = DelibInventory.Context
    local nearby = { plate = '12ABC345', model = 'police', netId = 44, entity = 90 }
    local seated = { plate = '99XYZ111', model = 'police2', netId = 12, entity = 21 }

    local onFootBehindCar = Context.Resolve({}, {
        inVehicle = false,
        nearbyTrunk = nearby,
        atArmory = false,
    })
    assertEqual(onFootBehindCar.mode, 'player', 'I behind a car must open personal inventory')

    local inCar = Context.Resolve({}, {
        inVehicle = true,
        vehicle = seated,
        atArmory = false,
    })
    assertEqual(inCar.mode, 'player', 'I in a vehicle must open personal inventory')

    local offDutyBehindCar = Context.Resolve({}, {
        inVehicle = false,
        nearbyTrunk = nearby,
        atArmory = false,
        onDuty = false,
    })
    assertEqual(offDutyBehindCar.mode, 'player', 'off-duty I still opens personal inventory')

    local atArmory = Context.Resolve({}, { atArmory = true, nearbyTrunk = nearby })
    assertEqual(atArmory.mode, 'armory', 'standing at the armory still opens Collect Gear')

    local trunk = Context.Resolve({ mode = 'trunk' }, { nearbyTrunk = nearby })
    assertEqual(trunk.mode, 'trunk')
    assertEqual(trunk.plate, '12ABC345')

    local glove = Context.Resolve({ mode = 'glovebox' }, { inVehicle = true, vehicle = seated })
    assertEqual(glove.mode, 'glovebox')
    assertEqual(glove.plate, '99XYZ111')

    local missingGlove, gloveErr = Context.Resolve({ mode = 'glovebox' }, { inVehicle = false })
    assertTrue(missingGlove == nil and gloveErr == 'not_in_vehicle')

    local wheelFoot = Context.VehicleWheelAction(false)
    local wheelCar = Context.VehicleWheelAction(true)
    assertEqual(wheelFoot.label, 'Open Trunk')
    assertEqual(wheelCar.label, 'Open Glovebox')
end)

test('closing trunk inventory shuts the lid and walk-away aborts the session', function()
    local Vehicle = DelibInventory.Vehicle
    local lid = Vehicle.NewTrunkLid()
    assertTrue(not lid.open)
    Vehicle.RememberTrunkLid(lid, 77, 501)
    assertTrue(lid.open)
    assertEqual(lid.entity, 77)
    assertEqual(lid.netId, 501)
    assertEqual(Vehicle.TrunkDoor, 5)

    local stay = Vehicle.ShouldAbortTrunk(lid, {
        inVehicle = false,
        vehicleExists = true,
        playerCoords = { x = 0, y = 0, z = 0 },
        vehicleCoords = { x = 2, y = 0, z = 0 },
        radius = 8,
    })
    assertTrue(not stay, 'standing at the trunk keeps the session open')

    local walked, why = Vehicle.ShouldAbortTrunk(lid, {
        inVehicle = false,
        vehicleExists = true,
        playerCoords = { x = 0, y = 0, z = 0 },
        vehicleCoords = { x = 40, y = 0, z = 0 },
        radius = 8,
    })
    assertTrue(walked and why == 'out_of_range')

    local seated, seatWhy = Vehicle.ShouldAbortTrunk(lid, { inVehicle = true, vehicleExists = true })
    assertTrue(seated and seatWhy == 'in_vehicle')

    local missing, missWhy = Vehicle.ShouldAbortTrunk(lid, { vehicleExists = false })
    assertTrue(missing and missWhy == 'missing_vehicle')

    Vehicle.ClearTrunkLid(lid)
    assertTrue(not lid.open and lid.entity == nil and lid.netId == nil)
    assertTrue(not Vehicle.ShouldAbortTrunk(lid, { inVehicle = true }))
end)

test('Radio armory item has a radio use action and is usable', function()
    local Actions = DelibInventory.Actions
    local radio = Gear.Find(Gear.Catalog, 'Radio')
    assertTrue(radio ~= nil, 'armory catalog includes Radio')
    assertEqual(radio.use, 'radio')
    assertEqual(radio.extra.icon, 'police_radio')
    local stack = Gear.ToStack(radio, 1)
    local dict = Item.ToDictionary(stack)
    assertEqual(dict.name, 'Radio')
    assertEqual(dict.use, 'radio')
    assertEqual(Actions.ResolveUse(dict), 'radio')
    assertTrue(Actions.ResolveUse(dict) ~= '', 'Radio must resolve a use action')

    -- Already-issued radios without meta.use still resolve, including mixed case.
    assertEqual(Actions.ResolveUse({ name = 'Radio', category = 'phone' }), 'radio')
    assertEqual(Actions.ResolveUse({ name = 'radio' }), 'radio')
    assertEqual(Actions.ResolveUse({ name = 'RADIO', meta = {} }), 'radio')
    assertEqual(Actions.ResolveUse({ name = 'House Keys' }), '', 'unusable items stay unused')
    assertEqual(Actions.ResolveUse({ name = 'Handcuffs' }), 'holdtool')
end)

test('HasItem matches Radio in personal inventory and hotbar case-insensitively', function()
    local inv = Inventory.New(5, 5, 30, 99)
    inv:Add('Radio', 1, 'phone', 0.3, 'armory', { use = 'radio', icon = 'police_radio' })
    local slot
    for i = 1, inv.slotCount do
        if inv:Get(i) and inv:Get(i).name == 'Radio' then
            slot = i
            break
        end
    end
    assertTrue(slot ~= nil)
    local hb = Hotbar.New()
    assertTrue(hb:Assign(2, inv:Get(slot)))

    local snap = { player = inv:Snapshot(), hotbar = hb:Snapshot(inv) }
    assertTrue(Inventory.HasNamedInSnapshot(snap, 'Radio'))
    assertTrue(Inventory.HasNamedInSnapshot(snap, 'radio'))
    assertTrue(Inventory.HasNamedInSnapshot(snap, 'RADIO'))
    assertTrue(not Inventory.HasNamedInSnapshot(snap, 'Handcuffs'))
    assertTrue(not Inventory.HasNamedInSnapshot(snap, ''))
    assertTrue(not Inventory.HasNamedInSnapshot(nil, 'Radio'))

    local hotbarOnly = {
        player = { slots = {} },
        hotbar = { ['3'] = { assigned = true, count = 1, item = { name = 'Radio', count = 1 } } },
    }
    assertTrue(Inventory.HasNamedInSnapshot(hotbarOnly, 'radio'), 'hotbar-only Radio still counts')

    inv:RemoveByName('Radio', 1)
    hb:Sync(inv)
    local empty = { player = inv:Snapshot(), hotbar = hb:Snapshot(inv) }
    assertTrue(not Inventory.HasNamedInSnapshot(empty, 'Radio'))
end)

local function mockSearchWorld(spec)
    spec = spec or {}
    local entities = spec.entities or {}
    local netIds = spec.netIds or {}
    local function entityInfo(handle)
        return entities[handle]
    end
    return {
        networkIdExists = function(id)
            return netIds[id] ~= nil
        end,
        netToPed = function(id)
            local handle = netIds[id]
            local info = handle and entityInfo(handle)
            if info and info.kind == 'ped' then
                return handle
            end
            return 0
        end,
        netToVeh = function(id)
            local handle = netIds[id]
            local info = handle and entityInfo(handle)
            if info and info.kind == 'vehicle' then
                return handle
            end
            return 0
        end,
        entityFromNetId = function(id)
            return netIds[id] or 0
        end,
        entityExists = function(handle)
            return entityInfo(handle) ~= nil
        end,
        isPed = function(handle)
            local info = entityInfo(handle)
            return info ~= nil and info.kind == 'ped'
        end,
        isVehicle = function(handle)
            local info = entityInfo(handle)
            return info ~= nil and info.kind == 'vehicle'
        end,
        pedInSeat = function(vehicle, seat)
            local info = entityInfo(vehicle)
            if not info or info.kind ~= 'vehicle' then
                return 0
            end
            return (info.seats and info.seats[seat]) or 0
        end,
        maxPassengers = function(vehicle)
            local info = entityInfo(vehicle)
            return (info and info.maxPassengers) or 3
        end,
        netIdFromEntity = function(handle)
            local info = entityInfo(handle)
            return info and info.netId or 0
        end,
        registerNetworked = function(handle)
            local info = entityInfo(handle)
            if info and (not info.netId or info.netId == 0) then
                info.netId = spec.nextNetId or 900
                netIds[info.netId] = handle
            end
        end,
        getCoords = function(handle)
            local info = entityInfo(handle)
            return info and info.coords or nil
        end,
    }
end

test('SearchPed treats a network id as a net id before a colliding local handle', function()
    local world = mockSearchWorld({
        netIds = { [42] = 700 },
        entities = {
            [42] = { kind = 'ped', netId = 11, coords = { x = 80, y = 0, z = 0 } },
            [700] = { kind = 'ped', netId = 42, coords = { x = 1.2, y = 0, z = 0 } },
        },
    })
    local netId, ped = PedSearch.ResolveSearchTarget(42, 'Suspect', world)
    assertEqual(netId, 42)
    assertEqual(ped, 700, 'net id 42 must resolve through NetToPed, not local handle 42')
    local officer = { x = 0, y = 0, z = 0 }
    local live = PedSearch.LivePedCoords(ped, world)
    assertTrue(PedSearch.ClientInRange(officer, live), 'officer next to the networked suspect is in range')
    local wrong = world.getCoords(42)
    assertTrue(not PedSearch.ClientInRange(officer, wrong), 'the colliding local handle is a different, distant ped')
end)

test('SearchPed still accepts a local ped handle that is not a network id', function()
    local world = mockSearchWorld({
        netIds = { [15] = 501 },
        entities = {
            [501] = { kind = 'ped', netId = 15, coords = { x = 2, y = 0, z = 0 } },
        },
    })
    local netId, ped = PedSearch.ResolveSearchTarget(501, 'Local', world)
    assertEqual(ped, 501)
    assertEqual(netId, 15)
    assertTrue(PedSearch.ClientInRange({ x = 0, y = 0, z = 0 }, PedSearch.LivePedCoords(ped, world)))
end)

test('vehicle search targets resolve to the seated driver and use live ped coords', function()
    local world = mockSearchWorld({
        netIds = { [88] = 300, [91] = 410 },
        entities = {
            [300] = {
                kind = 'vehicle',
                netId = 88,
                coords = { x = 0, y = 0, z = 0 },
                seats = { [-1] = 410 },
                maxPassengers = 3,
            },
            [410] = { kind = 'ped', netId = 91, coords = { x = -1.1, y = 1.8, z = 0.4 } },
        },
    })
    local netId, ped = PedSearch.ResolveSearchTarget(88, 'Driver', world)
    assertEqual(ped, 410, 'vehicle net id must resolve to the driver')
    assertEqual(netId, 91, 'search session keys off the occupant ped net id')

    local officer = { x = -2.7, y = 2.0, z = 0.0 }
    local pedCoords = PedSearch.CoordsFromNetId(88, world)
    local vehicleCoords = world.getCoords(300)
    assertNear(pedCoords.x, -1.1)
    assertTrue(Access.Distance(officer, vehicleCoords) > PedSearch.Radius(), 'vehicle origin is outside the 3 m radius')
    assertTrue(PedSearch.ClientInRange(officer, pedCoords), 'officer beside the driver door is in range of the seated ped')
    assertTrue(PedSearch.ServerRangeAllows(officer, pedCoords))

    local localNet, localPed = PedSearch.ResolveSearchTarget(300, 'Driver', world)
    assertEqual(localPed, 410)
    assertEqual(localNet, 91)
end)

test('ped search radius is 3 m on the client and allows 1 m of server lag', function()
    assertNear(PedSearch.Radius(), 3.0)
    assertNear(PedSearch.ServerTolerance(), 1.0)
    assertNear(PedSearch.ServerRadius(), 4.0)
    assertEqual(Config.PedSearchRadius, 3.0)
    assertEqual(Config.OpenKey, 'I')
    assertEqual(Config.HotbarKeys[1], '1')
    assertEqual(Config.HotbarKeys[5], '5')

    local officer = { x = 0, y = 0, z = 0 }
    assertTrue(PedSearch.ClientInRange(officer, { x = 3.0, y = 0, z = 0 }))
    assertTrue(not PedSearch.ClientInRange(officer, { x = 3.2, y = 0, z = 0 }))
    local allowed, why = PedSearch.ServerRangeAllows(officer, { x = 3.8, y = 0, z = 0 })
    assertTrue(allowed and why == 'in_range', 'server tolerates a small coord lag')
    allowed, why = PedSearch.ServerRangeAllows(officer, { x = 4.2, y = 0, z = 0 })
    assertTrue(not allowed and why == 'out_of_range')

    local function vector3(x, y, z)
        return setmetatable({}, { __index = { x = x, y = y, z = z } })
    end
    assertTrue(PedSearch.ClientInRange(vector3(0, 0, 0), vector3(1.5, 0, 0)), 'client accepts live vector3 coords')
    allowed = PedSearch.ServerRangeAllows(vector3(0, 0, 0), vector3(3.6, 0, 0))
    assertTrue(allowed, 'server accepts live vector3 coords within lag tolerance')
end)

test('client and server search paths resolve net ids and live ped coords', function()
    local function readAll(rel)
        local fh = assert(io.open(root .. '/' .. rel, 'r'))
        local text = fh:read('*a')
        fh:close()
        return text
    end
    local client = readAll('client/main.lua')
    local server = readAll('server/main.lua')
    local shared = readAll('shared/pedsearch.lua')
    assertTrue(shared:find('NetworkDoesNetworkIdExist', 1, true) ~= nil)
    assertTrue(shared:find('NetToPed', 1, true) ~= nil)
    assertTrue(client:find('PedSearch.ResolveSearchTarget', 1, true) ~= nil)
    assertTrue(client:find('PedSearch.LivePedCoords', 1, true) ~= nil)
    assertTrue(client:find('PedSearch.ClientInRange', 1, true) ~= nil)
    assertTrue(server:find('PedSearch.CoordsFromNetId', 1, true) ~= nil)
    assertTrue(server:find('PedSearch.ServerRangeAllows', 1, true) ~= nil)
    assertTrue(server:find('GetEntityCoords(NetworkGetEntityFromNetworkId', 1, true) ~= nil
        or server:find('GetEntityCoords, NetworkGetEntityFromNetworkId', 1, true) ~= nil
        or server:find('GetEntityCoords(ped', 1, true) ~= nil)
    assertTrue(server:find("You are too far from the suspect", 1, true) ~= nil)
end)

print(('=== DELIB_Inventory v1.0.3 Tests: %d passed, %d failed ==='):format(passed, failed))
if failed > 0 then
    os.exit(1)
end
