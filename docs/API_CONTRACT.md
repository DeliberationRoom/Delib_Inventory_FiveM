# DELIB Inventory Resource Communication Contract

This document is the `v1.0.0` contract for resources that talk to `DELIB_Inventory`. The resource is standalone Lua 5.4 with vanilla HTML/CSS/JS NUI. It has zero ESX, QBCore, `ox_lib`, `ox_target`, or `oxmysql` dependencies.

`DELIB_Inventory` owns player inventories, hotbars, vehicle trunks, gloveboxes, ped pocket containers, and the MRPD armory. `DELIB_Core`, `DELIB_Interactions`, and `DELIB_Notifications` remain optional.

## Integration guide

1. `ensure DELIB_Inventory` (or `delib_inventory`).
2. Prefer server exports for authoritative add/remove/count operations.
3. Client exports mirror the same names for local UI and cached reads.
4. Optional: start `DELIB_Interactions` to get the **Collect Gear** world point plus **Open Trunk** and **Open Glovebox** vehicle actions.
5. Optional: start `DELIB_Notifications` for toast messages.
6. Optional: start `DELIB_Core` and set `Config.RequireDutyForArmory = true` to gate the armory on duty.

## Config

| Key | Default | Notes |
| --- | --- | --- |
| `OpenKey` | `I` | Letter/number only. Bound with `RegisterKeyMapping`. |
| `HotbarKeys` | `1`–`5` | Letter/number only. |
| `AccentColor` | `#3AB0E0` | UI accent. |
| `MaxWeight` | `30.0` | Player carry limit in kg. `0` = unlimited. |
| `TrunkMaxWeight` | `60.0` | Trunk limit in kg. |
| `GloveboxMaxWeight` | `8.0` | Glovebox limit in kg. Grid is 3x2. |
| `PlayerColumns` / `PlayerRows` | `5` / `5` | Player grid. |
| `TrunkColumns` / `TrunkRows` | `5` / `4` | Trunk grid. |
| `ReplaceWeaponWheel` | `true` | Disable the GTA weapon wheel on foot. |
| `ArmoryX/Y/Z` | `453.1, -980.1, 30.69` | MRPD armory. |
| `ArmoryRadius` | `2.5` | Armory use radius. |
| `RequireDutyForArmory` | `false` | Documented duty flag. When `DELIB_Core` is started, armory/trunk/search fail closed on off-duty or a failed Core export. |
| `AllowArmoryAnywhere` | `true` | Server-side armory location switch. Client `armoryAnywhere` is ignored. `false` requires station proximity. |
| `TrunkRadius` | `8.0` | Trunk open range when vehicle coordinates can be resolved. |
| `PedSearchRadius` | `3.0` | Ped search range from the live ped coords. Seated drivers are searchable from beside the door. |
| `PedSearchServerTolerance` | `1.0` | Extra metres allowed on the server because replicated coords lag the client. |
| `DevCommands` | `true` | Enables `/delib_inventory`, `/delib_armory`, `/delib_inv_give`. |
| `SaveToDisk` | `true` | Persist `data/inventory_store.json`. |

## Item dictionaries

Public item records use:

`name, count, category, weight, source, caseNumber, evidenceId, stage` plus custom `meta`.

Items with an `evidenceId` never stack. Weapons use `meta.weaponHash` and `meta.ammo`. Armory issues set `meta.issued = armory`. Use types: `weapon`, `armor`, `heal`, `ammo`, `tactlight`, `tool`, `tablet`, `radio`. Using `Radio` fires `delib_inventory:client:useItem` with no "can't be used" warning so `DELIB_Radio` can open the handheld radio.

## Server exports

Player-scoped calls take a FiveM `source` as the first argument.

| Export | Arguments | Result |
| --- | --- | --- |
| `GetApiVersion` | | `1` |
| `IsLoaded` | | `true` |
| `AddItem` | `source, name, count, category, weight, sourceTag, meta` | leftover count |
| `RemoveItem` | `source, name, count` | removed count |
| `RemoveEvidence` | `source, evidenceId` | boolean |
| `CountItem` | `source, name` | number |
| `HasItem` | `source, name` | boolean |
| `ListPlayerItems` | `source` | item dictionary array |
| `AddToVehicleTrunk` | `plate, name, count, category, weight, sourceTag, meta` | leftover count |
| `ListTrunkItems` | `plate` | item dictionary array |
| `AddToVehicleGlovebox` | `plate, name, count, category, weight, sourceTag, meta` | leftover count |
| `ListGloveboxItems` | `plate` | item dictionary array |
| `Open` | `source` | opens the contextual inventory |
| `OpenArmory` | `source` | opens the armory anywhere |
| `Close` | `source` | |
| `IsOpen` | `source` | boolean |
| `IsItemActive` | | `false` on server; use the client export |
| `GetActiveItem` | | `''` on server; use the client export |
| `RegisterOnTransfer` | `handler(item, from, to, source)` | boolean |

## Client exports

| Export | Arguments | Result |
| --- | --- | --- |
| `GetApiVersion` | | `1` |
| `IsLoaded` | | boolean |
| `AddItem` | `name, count, category, weight, source, meta` | requests a server add |
| `RemoveItem` | `name, count` | requests a server remove |
| `RemoveEvidence` | `evidenceId` | requests a server remove |
| `CountItem` | `name` | cached count |
| `HasItem` | `name` | boolean. Case-insensitive match against personal inventory and hotbar. |
| `ListPlayerItems` | | cached item dictionaries |
| `AddToVehicleTrunk` | `plate, ...` | requests a server add |
| `ListTrunkItems` | `plate` | use the server export for authoritative lists |
| `AddToVehicleGlovebox` | `plate, ...` | requests a server add |
| `ListGloveboxItems` | `plate` | use the server export for authoritative lists |
| `Open` | | opens personal inventory (`I`). Nearby cars do not redirect this. |
| `OpenTrunk` | `entity` optional | opens the trunk of `entity` or the vehicle behind the player |
| `OpenGlovebox` | | opens the glovebox of the vehicle the player is sitting in |
| `OpenArmory` | | |
| `SearchPed` | `pedNetId, pedLabel` | opens Officer Inventory + Suspect Search / Pockets. Accepts a network id or a local ped handle. A vehicle id resolves to the driver/occupant. |
| `Close` | | |
| `IsOpen` | | boolean |
| `IsItemActive` | `name` | boolean |
| `GetActiveItem` | | name or `''` |
| `RegisterItemAction` | `category, label, handler` | id |
| `RegisterItemUse` | `category, handler` | id |
| `RegisterOnTransfer` | `handler(item, from, to)` | id |
| `RegisterOnActiveChanged` | `handler(name)` | id. Empty name means the tool was put away. |
| `Unregister` | `id` | boolean |

## Events

| Event | Side | Payload |
| --- | --- | --- |
| `delib_inventory:server:open` | client → server | context `{ mode, plate, model, netId, pedNetId, pedLabel }` |
| `delib_inventory:client:searchPed` | Interactions / client | ped entity or netId; optional label |
| `delib_inventory:client:opened` | server → client | inventory snapshot |
| `delib_inventory:client:useItem` | server → client | item dictionary, panel, slot. Fired for inventory Use and hotbar 1–5. |
| `delib_inventory:client:sync` | server → client | inventory snapshot |
| `delib_inventory:transfer` | server | `(source, item, from, to)` |
| `delib_inventory:client:transfer` | server → client | `(item, from, to)` |
| `delib_inventory:activeChanged` | client | `name` (`''` when put away) |

`from` / `to` values are `player`, `trunk`, `glovebox`, `armory`, `ped`, or `world`. Ped pocket containers use id `ped_<netId>` and are cached in server memory.

## Soft integrations

Runtime detection tries the configured name plus common casing variants:

- Interactions: `DELIB_Interactions`, `Delib_Interact_FiveM`
- Notifications: `DELIB_Notifications`, `Delib_Notifications_FiveM`
- Core: `DELIB_Core`, `Delib_Core`

When Interactions is running, the inventory registers world point `DELIB_Inventory.armory` (**Collect Gear**) and vehicle actions `DELIB_Inventory.trunk` (**Open Trunk**) and `DELIB_Inventory.glovebox` (**Open Glovebox**). The old `DELIB_Inventory.open` **Open Inventory** vehicle action is no longer registered. Interactions **Search / Frisk** fires `delib_inventory:client:searchPed`. When Notifications is running, toasts go through `Notify`. When Core is running, `IsOfficerOnDuty` gates the armory, trunk, and ped search and fails closed if the export errors or returns false. Pressing `I` still opens personal inventory while off duty.

## Controls and NUI

- `I` opens personal inventory or closes it when already open. Nearby vehicles and being seated do not redirect `I` to a trunk or glovebox. While the NUI is focused, the same key is handled in `html/app.js` so `I` still toggles closed.
- Trunk and glovebox open from explicit actions (`Open Trunk` / `Open Glovebox`, `/delib_trunk`, `/delib_glovebox`, or the matching exports). Closing a trunk inventory, or walking away from the vehicle, shuts the trunk lid.
- `1`–`5` use hotbar slots on foot and in a vehicle. The compact hotbar HUD stays visible while driving.
- Esc, Backspace, Close, or right-click outside closes the UI.
- NUI focus is released on close and on `onResourceStop`.
- On foot, weapon draw/holster uses cop belt animations; in a vehicle the weapon swap is instant.
