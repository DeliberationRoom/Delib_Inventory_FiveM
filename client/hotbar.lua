DelibInventory = DelibInventory or {}

local HotbarHud = {}
DelibInventory.HotbarHud = HotbarHud

function HotbarHud.Push(snapshot, visible)
    SendNUIMessage({
        action = 'hotbar',
        data = {
            visible = visible and Config.ShowHotbar and not DelibInventory.Nui.IsOpen(),
            slots = snapshot and snapshot.hotbar or {},
            keys = Config.HotbarKeys,
            active = DelibInventory.ToolsClient.Active(),
            accent = Config.AccentColor,
        },
    })
end
