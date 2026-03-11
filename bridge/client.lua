Bridge = {}
Bridge.Target = {}
Bridge.Notify = {}

local usingOxTarget = GetResourceState('ox_target') == 'started'
local usingQbTarget = GetResourceState('qb-target') == 'started'
local usingOxLib = GetResourceState('ox_lib') == 'started'

local function BuildOxOptions(options, extraFields)
    local ox = {}
    for _, opt in ipairs(options) do
        local entry = {
            label = opt.label,
            icon = opt.icon,
            iconColor = opt.iconColor,
            onSelect = opt.onSelect,
            canInteract = opt.canInteract,
        }
        if extraFields then
            for k, v in pairs(extraFields) do entry[k] = v end
        end
        ox[#ox + 1] = entry
    end
    return ox
end

local function BuildQbOptions(options)
    local qb = {}
    for _, opt in ipairs(options) do
        qb[#qb + 1] = {
            type = "client",
            label = opt.label,
            icon = opt.icon,
            action = opt.onSelect,
            canInteract = opt.canInteract,
        }
    end
    return qb
end

function Bridge.Target.AddLocalEntity(entity, options)
    if usingOxTarget then
        exports.ox_target:addLocalEntity(entity, BuildOxOptions(options))
    elseif usingQbTarget then
        exports['qb-target']:AddTargetEntity(entity, {options = BuildQbOptions(options), distance = 2.5})
    end
end

function Bridge.Target.RemoveLocalEntity(entity)
    if usingOxTarget then
        exports.ox_target:removeLocalEntity(entity)
    elseif usingQbTarget then
        exports['qb-target']:RemoveTargetEntity(entity)
    end
end

function Bridge.Target.AddBoxZone(name, coords, width, height, data, options)
    if usingOxTarget then
        exports.ox_target:addBoxZone({
            name = name,
            coords = coords,
            size = vec3(width, height, data.maxZ - data.minZ),
            rotation = data.heading,
            debug = data.debugPoly,
            options = BuildOxOptions(options),
            distance = data.distance or 1.5,
        })
    elseif usingQbTarget then
        exports['qb-target']:AddBoxZone(name, coords, width, height, {
            name = name,
            heading = data.heading,
            debugPoly = data.debugPoly,
            minZ = data.minZ,
            maxZ = data.maxZ,
        }, {options = BuildQbOptions(options), distance = 2.5})
    end
end

function Bridge.Target.AddSphereZone(name, coords, radius, options)
    if usingOxTarget then
        exports.ox_target:addSphereZone({
            name = name,
            coords = coords,
            radius = radius,
            options = BuildOxOptions(options, {distance = 1.5}),
        })
    elseif usingQbTarget then
        exports['qb-target']:AddBoxZone(name, coords, radius, radius, {
            name = name,
            heading = 0,
            debugPoly = false,
            minZ = coords.z - 1.0,
            maxZ = coords.z + 2.0,
        }, {options = BuildQbOptions(options), distance = 1.5})
    end
end

function Bridge.Target.RemoveZone(name)
    if usingOxTarget then
        exports.ox_target:removeZone(name)
    elseif usingQbTarget then
        exports['qb-target']:RemoveZone(name)
    end
end

Bridge.Menu = {}

function Bridge.Menu.Open(menuData)
    if FrameworkName == 'qbox' or usingOxLib then
        local contextData = {
            id = menuData.id,
            title = menuData.title,
            menu = menuData.menu,
            options = menuData.options,
        }
        lib.registerContext(contextData)
        lib.showContext(menuData.id)
    elseif FrameworkName == 'qbcore' then
        local qbMenu = {{header = menuData.title, isMenuHeader = true}}
        for _, opt in ipairs(menuData.options) do
            qbMenu[#qbMenu + 1] = {
                header = opt.title or opt.label or "",
                txt = opt.description or "",
                icon = opt.icon,
                params = { event = opt.event, args = opt.args },
            }
        end
        exports['qb-menu']:openMenu(qbMenu)
    end
end

function Bridge.Menu.Close()
    if FrameworkName == 'qbox' or usingOxLib then
        lib.hideContext()
    elseif FrameworkName == 'qbcore' then
        exports['qb-menu']:closeMenu()
    end
end

function Bridge.Notify(title, message, nType, duration)
    if usingOxLib then
        lib.notify({title = title, description = message, type = nType, duration = duration})
    elseif FrameworkName == 'qbcore' or FrameworkName == 'qbox' then
        TriggerEvent('QBCore:Notify', message, nType, duration)
    elseif FrameworkName == 'esx' then
        TriggerEvent('esx:showNotification', message)
    end
end
