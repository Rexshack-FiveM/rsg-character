fx_version 'cerulean'
game 'gta5'
name 'rsg-character'
version '2.1.0'
repository 'https://github.com/Rexshack-FiveM/rsg-character'
description 'RSG character selection and creation'
shared_scripts { '@rsg-core/shared/locale.lua', '@rsg-core/shared/callback.lua', 'shared/config.lua' }
client_script 'client/main.lua'
server_script 'server/main.lua'
ui_page 'html/index.html'
files { 'html/*', 'locales/*.json' }
dependency 'rsg-core'
