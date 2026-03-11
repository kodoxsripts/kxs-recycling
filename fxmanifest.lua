fx_version 'cerulean'
game 'gta5'

author 'KodoXScripts'
version '1.0.0'
description 'Shell-based recycling job with stash scrapping and vendor trading'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'bridge/shared.lua',
}

client_scripts {
    'bridge/client.lua',
    'client.lua',
}

server_scripts {
    'bridge/server.lua',
    'server.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/index.css',
    'html/index.js',
}

dependencies {
    'ox_lib',
    'ox_target',
    'ox_inventory',
    'K4MB1-StarterShells',
}

lua54 'yes'
