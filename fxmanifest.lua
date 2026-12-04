fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'rsg-character'
author 'RexShack'
description 'Character selection and creator for RSG Framework'
version '0.1.0'

shared_scripts { '@rsg-core/shared/locale.lua', 'locales/*.lua', 'config.lua' }
client_scripts { 'client/main.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/main.lua' }
ui_page 'html/index.html'
files { 'html/index.html', 'html/style.css', 'html/app.js' }
dependencies { 'rsg-core', 'oxmysql' }
