# DELIB Inventory (FiveM)

Standalone OX-style police inventory for FiveM, ported from Hanson's LSPDFR `DELIB_Inventory` mod.

Player grid, vehicle trunk, glovebox, ped pocket search, 5-slot hotbar, Mission Row armory, hold tools, and a public `InventoryApi`. Zero framework dependencies: no ESX, QBCore, `ox_lib`, `ox_target`, or `oxmysql`.

The full export, event, and config contract lives in [`docs/API_CONTRACT.md`](docs/API_CONTRACT.md).

## Installation

1. Place this folder in the FiveM server `resources/` directory. The resource name can be `DELIB_Inventory` or `delib_inventory`.
2. Add it to `server.cfg`:

```cfg
ensure DELIB_Inventory
```

3. Optional: start `DELIB_Core`, `DELIB_Interactions` / `Delib_Interact_FiveM`, and `DELIB_Notifications` / `Delib_Notifications_FiveM` if you want duty checks, world points, and toast notifications. The resource works 100% standalone when those are absent.

## Using it

- **Open / close:** `I` (`RegisterKeyMapping`) always opens your **personal inventory**, on foot or in a vehicle, even when a car is nearby. Press `I` again while the inventory is open to close it. Esc, Backspace, the Close button, or right-clicking outside the panels also close it and release NUI focus.
- Open a **trunk** (`60 kg`, keyed by plate+model) with the Interactions **Open Trunk** action, `/delib_trunk`, or the `OpenTrunk` export while standing behind the vehicle. The trunk lid opens with the inventory and shuts when you close it or walk away.
- Open a **glovebox** (`8 kg`, 3x2) with the Interactions **Open Glovebox** action, `/delib_glovebox`, or the `OpenGlovebox` export while seated in the vehicle.
- Stand at the Mission Row PD armory (`453.1, -980.1, 30.69`) and press `I`, use **Collect Gear**, or `/delib_armory` to open the **Armory**.
- **Search / Frisk** on a ped (from `DELIB_Interactions`, the `SearchPed` export, or `delib_inventory:client:searchPed`) opens **Officer Inventory** beside **Suspect Search / Pockets**. The target may be a network id or a local ped handle; a vehicle resolves to its driver or occupant. Distance is measured from the live ped, so a driver still seated during a traffic stop can be searched from beside the door. Drag or Shift+click to seize items. Re-searching the same ped shows whatever is still in those pockets.
- **Drag** to move, stack, or swap. **Shift+click** quick-moves. **Ctrl+drag** takes half a stack. **Right-click** for Use / Inspect / Split / Transfer / Hotbar 1-5 / Drop.
- Hotbar keys **1-5** use the assigned item on foot and in a vehicle.

## Hotbar and weapons

Five slots sit along the bottom of the screen on foot and while driving. The compact HUD hides during the pause menu and while the full inventory is open (the inventory view shows the same slots). Drag an item onto a slot, or assign it from the right-click menu. Right-click a slot or drag it off to clear it. Slots reference the item, so moving or consuming it updates or empties the slot.

Weapons are inventory items (`category = weapon`, meta `weaponHash`, `ammo`). A hotbar press or Use equips the weapon; pressing again holsters it. On foot, draw and holster play the GTA V cop belt animations (`reaction@intimidation@cop@unarmed` intro/outro) with an upper-body flag so the officer can still walk. The weapon swaps mid-reach, then the clip is cleared. Rapid `1`–`5` presses are ignored while an animation is running so the ped never sticks in a holster task. In a vehicle the swap is instant so driving is uninterrupted. Ammo is tracked on the item. Removing a weapon item removes it from the ped. With `ReplaceWeaponWheel = true` the GTA weapon wheel and next/prev weapon controls are disabled on foot. Driving controls are never touched. Issued weapons fill the first free hotbar slot.

Hold tools (Fingerprint Kit, Evidence Bags, Slim Jim, Pry Bar, Halligan Bar, Traffic Cones, Road Flares, Binoculars, Camera, Speed Radar Gun, Body Camera, Zip Ties, Handcuffs) go in hand with Use or the hotbar. The slot glows and shows **IN HAND**. Using the tool again, drawing a weapon, or losing the item puts it away and fires `OnActiveChanged`.

The armory **Radio** (`police_radio` icon) has use type `radio`. Using it from inventory or hotbar 1–5 fires `delib_inventory:client:useItem` with no "can't be used" warning. `DELIB_Radio` can listen for that event and call `exports['DELIB_Inventory']:HasItem('Radio')` to confirm the officer still carries a handheld radio.

Items with an `evidenceId` never stack. `caseNumber`, `evidenceId`, `stage`, `source`, and custom `meta` are preserved.

## Persistence

The server owns every player inventory, hotbar, trunk, glovebox, and ped pocket container. Moves, splits, drops, and armory take/return are validated server-side and saved to `data/inventory_store.json` with a short debounce. Ped pockets stay in server memory for the life of the resource so a second search shows remaining items.

## Configuration

Edit `config.lua` or override with replicated ConVars (`setr`):

| Config | Default |
| --- | --- |
| `OpenKey` | `I` |
| `AccentColor` | `#3AB0E0` |
| `MaxWeight` | `30.0` |
| `TrunkMaxWeight` | `60.0` |
| `GloveboxMaxWeight` | `8.0` |
| `PlayerRows` | `5` |
| `ReplaceWeaponWheel` | `true` |
| `ArmoryRadius` | `2.5` |
| `RequireDutyForArmory` | `false` |
| `AllowArmoryAnywhere` | `true` |
| `DevCommands` | `true` |

When `DELIB_Core` is started, armory, trunk, and ped search fail closed unless `IsOfficerOnDuty` returns true. Client `armoryAnywhere` flags are ignored; `AllowArmoryAnywhere` is the server switch. Set it to `false` to require station proximity.

Keybinds use letter or number keys only.

## Developer commands

When `Config.DevCommands = true`:

```
/delib_inventory
/delib_armory
/delib_inv_give Handcuffs 2
```

## Tests

From the resource root:

```bash
luac5.4 -p config.lua fxmanifest.lua shared/*.lua client/*.lua server/*.lua tests/*.lua
lua5.4 tests/run_tests.lua
node --check html/app.js
node --check html/icons.js
node --check html/nui_guard.js
node tests/nui_drag.test.js
```

Item icons are the LSPDFR `DELIB_Inventory` 128x128 PNGs in `html/assets/icons/`.

Open `html/index.html?mode=trunk` (or `armory`, `glovebox`, `player`, `ped`) in a browser to preview the NUI.
