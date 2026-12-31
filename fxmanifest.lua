fx_version 'cerulean'
game 'gta5'
name 'rsg-character'
version '2.8.0'
repository 'https://github.com/Rexshack-FiveM/rsg-character'
description 'RSG character selection, creation, appearance, clothing shops, barbers, tattoos, outfits and work clothes'
shared_scripts { '@rsg-core/shared/locale.lua', '@rsg-core/shared/callback.lua', 'shared/config.lua', 'shared/tattoos.lua', 'shared/appearance.lua' }
client_scripts { 'client/appearance.lua', 'client/work.lua', 'client/main.lua', 'client/shops.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', '@rsg-core/shared/economy.lua', 'server/appearance.lua', 'server/work.lua', 'server/main.lua' }
ui_page 'html/index.html'
files { 'html/*', 'locales/*.json' }
dependencies { 'rsg-core', 'oxmysql' }
