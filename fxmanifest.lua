fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'OffSey'
description 'Lightweight SQL wrapper and schema checker for FiveM'
version '1.0.0'

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'config.lua',
    'server/debug.lua',
    'server/sql.lua',
    'server/version.lua',
}

dependencies {
    'oxmysql',
}
