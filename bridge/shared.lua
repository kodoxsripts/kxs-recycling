Framework = nil
FrameworkName = nil

local detectors = {
    { resource = 'qbx_core',    name = 'qbox',   init = function() return exports['qbx_core'] end },
    { resource = 'qb-core',     name = 'qbcore', init = function() return exports['qb-core']:GetCoreObject() end },
    { resource = 'es_extended', name = 'esx',     init = function() return exports['es_extended']:getSharedObject() end },
}

CreateThread(function()
    for _, d in ipairs(detectors) do
        if GetResourceState(d.resource) == 'started' then
            FrameworkName = d.name
            Framework = d.init()
            return
        end
    end
end)
