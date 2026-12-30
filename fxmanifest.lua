fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'DELIB_Inventory'
author 'DeliberationRoom'
description 'DELIB Inventory — Standalone OX-style police inventory, trunk, glovebox, hotbar and armory for FiveM'
version '1.0.3'

ui_page 'html/index.html'

shared_scripts {
    'config.lua',
    'shared/resources.lua',
    'shared/constants.lua',
    'shared/json.lua',
    'shared/categories.lua',
    'shared/item.lua',
    'shared/items.lua',
    'shared/inventory.lua',
    'shared/session.lua',
    'shared/hotbar.lua',
    'shared/gear.lua',
    'shared/actions.lua',
    'shared/tools.lua',
    'shared/icons.lua',
    'shared/keys.lua',
    'shared/holster.lua',
    'shared/vehicle.lua',
    'shared/context.lua',
    'shared/uistyle.lua',
    'shared/codec.lua',
    'shared/access.lua',
    'shared/pedsearch.lua',
}

client_scripts {
    'client/notify.lua',
    'client/integrations.lua',
    'client/nui.lua',
    'client/weapons.lua',
    'client/tools.lua',
    'client/hotbar.lua',
    'client/exports.lua',
    'client/main.lua',
}

server_scripts {
    'server/store.lua',
    'server/main.lua',
    'server/exports.lua',
    'server/commands.lua',
}

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
    'html/nui_guard.js',
    'html/icons.js',
    'html/assets/icons/*.png',
}
