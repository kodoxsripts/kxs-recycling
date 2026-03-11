local clockedIn = false
local insideShell = false
local shellEntity = nil
local shellOwner = false
local deskProp = nil
local clockInProp = nil
local recyclePed = nil
local scrapBinProp = nil
local spawnedProps = {}
local carryBox = nil
local activeBoxIndex = nil
local previousHighlight = nil
local scrapCooldowns = {}
local recyclerActive = false

local function LoadModel(model)
    local hash = GetHashKey(model)
    if not IsModelValid(hash) then return nil end
    RequestModel(hash)
    local timeout = 0
    while not HasModelLoaded(hash) and timeout < 500 do
        Wait(10)
        timeout = timeout + 1
    end
    if not HasModelLoaded(hash) then return nil end
    return hash
end

local function LoadAnimDict(dict)
    if HasAnimDictLoaded(dict) then return end
    RequestAnimDict(dict)
    local timeout = 0
    while not HasAnimDictLoaded(dict) and timeout < 500 do
        Wait(10)
        timeout = timeout + 1
    end
end

local function Notify(data)
    Bridge.Notify(data.title, data.message, data.type, 5000)
end

local function SpawnStaticProp(model, coords, heading)
    local hash = LoadModel(model)
    if not hash then return nil end
    local obj = CreateObjectNoOffset(hash, coords.x, coords.y, coords.z, false, false, false)
    if heading then SetEntityHeading(obj, heading) end
    FreezeEntityPosition(obj, true)
    SetEntityInvincible(obj, true)
    SetModelAsNoLongerNeeded(hash)
    return obj
end

local function SafeDeleteEntity(entity)
    if entity and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

local function RemoveTargetAndDelete(entity)
    if entity and DoesEntityExist(entity) then
        Bridge.Target.RemoveLocalEntity(entity)
        DeleteEntity(entity)
    end
end

local function FindPropIndex(prop)
    for idx, sp in ipairs(spawnedProps) do
        if sp.entity == prop then return idx end
    end
    return nil
end

local function WaitForCollision(entity, coords, maxTicks)
    local timeout = 0
    while not HasCollisionLoadedAroundEntity(entity) and timeout < (maxTicks or 100) do
        RequestCollisionAtCoord(coords.x, coords.y, coords.z)
        Wait(100)
        timeout = timeout + 1
    end
end

local function HighlightBox(index)
    if previousHighlight and spawnedProps[previousHighlight] then
        local oldProp = spawnedProps[previousHighlight].entity
        if DoesEntityExist(oldProp) then
            SetEntityDrawOutline(oldProp, false)
        end
    end
    previousHighlight = nil
    activeBoxIndex = index

    if activeBoxIndex and spawnedProps[activeBoxIndex] then
        local prop = spawnedProps[activeBoxIndex].entity
        if DoesEntityExist(prop) then
            SetEntityDrawOutlineColor(0, 100, 255, 255)
            SetEntityDrawOutlineShader(1)
            SetEntityDrawOutline(prop, true)
            previousHighlight = activeBoxIndex
        end
    end
end

local function SelectRandomBox()
    if #spawnedProps == 0 then return end
    HighlightBox(math.random(1, #spawnedProps))
end

local function SpawnRecycleBoxes()
    for _, boxData in ipairs(Config.RecycleBoxes) do
        local prop = SpawnStaticProp(boxData.model, boxData.coords, boxData.coords.w)
        if prop then
            spawnedProps[#spawnedProps + 1] = {entity = prop, data = boxData}

            Bridge.Target.AddLocalEntity(prop, {
                {
                    label = "Scrap " .. boxData.label,
                    icon = "fa-solid fa-recycle",
                    iconColor = "blue",
                    onSelect = function()
                        if not clockedIn then
                            Notify(Config.Notifications.notClockedIn)
                            return
                        end
                        if FindPropIndex(prop) ~= activeBoxIndex then
                            Notify({title = "Recycling Plant", message = "This is not your assigned box!", type = "error"})
                            return
                        end
                        ScrapBox(prop, boxData)
                    end,
                    canInteract = function()
                        return clockedIn and insideShell and FindPropIndex(prop) == activeBoxIndex
                    end
                },
            })
        end
    end
end

function ScrapBox(prop, boxData)
    if scrapCooldowns[prop] then return end

    local anim = Config.ProgressAnimation
    LoadAnimDict(anim.dict)

    local ped = PlayerPedId()
    TaskTurnPedToFaceEntity(ped, prop, 1000)
    Wait(1000)

    local success = lib.progressBar({
        duration = Config.ProgressTime,
        label = "Scrapping " .. boxData.label .. "...",
        useWhileDead = false,
        canCancel = true,
        disable = { car = true, move = true, combat = true },
        anim = { dict = anim.dict, clip = anim.clip },
    })

    ClearPedTasks(ped)

    if not success then
        Notify(Config.Notifications.scrappingFailed)
        return
    end

    HighlightBox(nil)

    local carryDict = "anim@heists@box_carry@"
    LoadAnimDict(carryDict)

    local carryHash = LoadModel("prop_cs_cardbox_01")
    if carryHash then
        SafeDeleteEntity(carryBox)
        carryBox = CreateObject(carryHash, 0.0, 0.0, 0.0, true, true, false)
        AttachEntityToEntity(carryBox, ped, GetPedBoneIndex(ped, 57005),
            0.15, 0.08, -0.25, -50.0, 0.0, 0.0, true, true, false, true, 1, true)
        SetModelAsNoLongerNeeded(carryHash)
    end

    TaskPlayAnim(ped, carryDict, "idle", 8.0, -8.0, -1, 49, 0, false, false, false)
    scrapCooldowns[prop] = true
    SetTimeout(Config.ProgressTime, function() scrapCooldowns[prop] = nil end)
end

function OpenTradeMenu()
    SendNUIMessage({
        type = 'openMenu',
        rewards = Config.TradeRewards
    })
    SetNuiFocus(true, true)
end

RegisterNUICallback('trade', function(data, cb)
    if data.item and data.amount then
        TriggerServerEvent('kxs-recycling:server:TradeSingle', data.item, data.amount)
    end
    cb('ok')
end)

RegisterNUICallback('closemenu', function(data, cb)
    SetNuiFocus(false, false)
    cb('ok')

    CreateThread(function()
        for i = 1, 15 do
            if not IsNuiFocused() then break end
            SetNuiFocus(false, false)
            Wait(100)
        end
    end)
end)

local function SpawnScrapBin()
    local cfg = Config.ScrapBin
    scrapBinProp = SpawnStaticProp(cfg.model, cfg.coords, cfg.coords.w)
    if not scrapBinProp then return end

    Bridge.Target.AddLocalEntity(scrapBinProp, {
        {
            label = "Open Recycler",
            icon = "fa-solid fa-recycle",
            iconColor = "brown",
            onSelect = function()
                TriggerServerEvent('kxs-recycling:server:OpenStash', cfg.stashName)
            end,
            canInteract = function() return insideShell end
        },
        {
            label = "Start Recycling",
            icon = "fa-solid fa-recycle",
            iconColor = "blue",
            onSelect = function()
                recyclerActive = true
                TriggerServerEvent('kxs-recycling:server:StartRecycling', cfg.stashName)
            end,
            canInteract = function() return insideShell and not recyclerActive end
        },
        {
            label = "Stop Recycling",
            icon = "fa-solid fa-recycle",
            iconColor = "red",
            onSelect = function()
                recyclerActive = false
                TriggerServerEvent('kxs-recycling:server:StopRecycling', cfg.stashName)
            end,
            canInteract = function() return insideShell and recyclerActive end
        },
    })
end

RegisterNetEvent('kxs-recycling:client:StopRecycling', function(stashName)
    if stashName == Config.ScrapBin.stashName then recyclerActive = false end
end)

local function SpawnRecyclePed()
    local cfg = Config.RecyclePed
    local pedHash = LoadModel(cfg.model)
    if not pedHash then return end

    recyclePed = CreatePed(4, pedHash, cfg.coords.x, cfg.coords.y, cfg.coords.z - 1.0, cfg.coords.w, false, true)
    SetEntityHeading(recyclePed, cfg.coords.w)
    FreezeEntityPosition(recyclePed, true)
    SetEntityInvincible(recyclePed, true)
    SetBlockingOfNonTemporaryEvents(recyclePed, true)
    SetPedFleeAttributes(recyclePed, 0, false)
    SetPedCombatAttributes(recyclePed, 46, true)
    SetModelAsNoLongerNeeded(pedHash)

    Bridge.Target.AddLocalEntity(recyclePed, {
        {
            label = "Talk to Vendor",
            icon = "fa-solid fa-comments",
            iconColor = "blue",
            onSelect = function() OpenTradeMenu() end,
            canInteract = function() return insideShell end
        },
    })
end

local function SetupDropOffZone()
    local cfg = Config.DropOff
    Bridge.Target.AddBoxZone("recycling_dropoff", cfg.coords, cfg.size.x, cfg.size.y, {
        heading = cfg.coords.w,
        debugPoly = false,
        minZ = cfg.coords.z - 1.0,
        maxZ = cfg.coords.z + 2.0,
    }, {
        {
            label = "Drop Off Box",
            icon = "fa-solid fa-box-open",
            iconColor = "blue",
            onSelect = function()
                if not carryBox or not DoesEntityExist(carryBox) then
                    Notify({title = "Recycling Plant", message = "You don't have a box to drop off!", type = "error"})
                    return
                end
                SafeDeleteEntity(carryBox)
                carryBox = nil
                ClearPedTasks(PlayerPedId())
                TriggerServerEvent('kxs-recycling:server:ScrapItem', "Recycled Materials")
                SelectRandomBox()
            end,
            canInteract = function()
                return insideShell and clockedIn and carryBox and DoesEntityExist(carryBox)
            end
        },
    })
end

local function CleanupProps()
    for i = #spawnedProps, 1, -1 do
        RemoveTargetAndDelete(spawnedProps[i].entity)
    end
    spawnedProps = {}
    scrapCooldowns = {}
end

local function SetupInsideProps()
    SpawnRecycleBoxes()
    SpawnRecyclePed()
    SpawnScrapBin()
    SetupDropOffZone()

    deskProp = SpawnStaticProp(Config.Shell.deskProp.model, Config.Shell.deskProp.coords, Config.Shell.deskProp.coords.w)
    clockInProp = SpawnStaticProp(Config.Shell.clockInProp.model, Config.Shell.clockInProp.coords, Config.Shell.clockInProp.coords.w)

    if clockInProp then
        Bridge.Target.AddLocalEntity(clockInProp, {
            {
                label = "Clock In",
                icon = "fa-solid fa-clock",
                iconColor = "blue",
                onSelect = function()
                    if clockedIn then
                        Notify(Config.Notifications.alreadyClockedIn)
                        return
                    end
                    clockedIn = true
                    Notify(Config.Notifications.clockedIn)
                    SelectRandomBox()
                end,
                canInteract = function() return insideShell and not clockedIn end
            },
            {
                label = "Clock Out",
                icon = "fa-solid fa-clock",
                iconColor = "red",
                onSelect = function()
                    if not clockedIn then return end
                    clockedIn = false
                    scrapCooldowns = {}
                    HighlightBox(nil)
                    SafeDeleteEntity(carryBox)
                    carryBox = nil
                    ClearPedTasks(PlayerPedId())
                    Notify(Config.Notifications.clockedOut)
                end,
                canInteract = function() return insideShell and clockedIn end
            },
        })
    end
end

local function CleanupInsideProps()
    CleanupProps()
    Bridge.Target.RemoveZone("recycling_dropoff")
    RemoveTargetAndDelete(recyclePed)
    recyclePed = nil
    RemoveTargetAndDelete(scrapBinProp)
    scrapBinProp = nil
    recyclerActive = false
    RemoveTargetAndDelete(clockInProp)
    clockInProp = nil
    SafeDeleteEntity(deskProp)
    deskProp = nil
end

local function EnterShell()
    DoScreenFadeOut(500)
    Wait(600)
    TriggerServerEvent('kxs-recycling:server:EnterShell')
end

RegisterNetEvent('kxs-recycling:client:EnterShellResponse', function(needsShell, existingNetId)
    local shellCoords = Config.Shell.spawnCoords
    local ped = PlayerPedId()

    SetEntityCoords(ped, shellCoords.x, shellCoords.y, shellCoords.z + 5.0, false, false, false, false)
    FreezeEntityPosition(ped, true)
    Wait(500)
    RequestCollisionAtCoord(shellCoords.x, shellCoords.y, shellCoords.z)

    if needsShell then
        local hash = LoadModel(Config.Shell.model)
        if not hash then
            FreezeEntityPosition(ped, false)
            DoScreenFadeIn(500)
            return
        end

        shellEntity = CreateObjectNoOffset(hash, shellCoords.x, shellCoords.y, shellCoords.z, true, false, false)
        SetEntityHeading(shellEntity, Config.Shell.spawnHeading)
        FreezeEntityPosition(shellEntity, true)
        SetEntityInvincible(shellEntity, true)
        SetEntityAsMissionEntity(shellEntity, true, true)
        WaitForCollision(shellEntity, shellCoords)
        SetModelAsNoLongerNeeded(hash)

        TriggerServerEvent('kxs-recycling:server:ShellCreated', NetworkGetNetworkIdFromEntity(shellEntity))
        shellOwner = true
    else
        local timeout = 0
        while (not existingNetId or not NetworkDoesNetworkIdExist(existingNetId)) and timeout < 100 do
            Wait(100)
            timeout = timeout + 1
        end

        if existingNetId and NetworkDoesNetworkIdExist(existingNetId) then
            shellEntity = NetworkGetEntityFromNetworkId(existingNetId)
        end

        local timeout2 = 0
        while (not shellEntity or not DoesEntityExist(shellEntity)) and timeout2 < 50 do
            Wait(100)
            timeout2 = timeout2 + 1
        end

        if shellEntity and DoesEntityExist(shellEntity) then
            WaitForCollision(shellEntity, shellCoords)
        end

        shellOwner = false
    end

    local spawn = Config.Shell.playerSpawn
    SetEntityCoords(ped, spawn.x, spawn.y, spawn.z, false, false, false, false)
    SetEntityHeading(ped, spawn.w)
    Wait(500)
    WaitForCollision(ped, spawn)
    FreezeEntityPosition(ped, false)
    insideShell = true

    SetupInsideProps()

    Wait(500)
    DoScreenFadeIn(500)
end)

RegisterNetEvent('kxs-recycling:client:DeleteShell', function()
    SafeDeleteEntity(shellEntity)
    shellEntity = nil
    shellOwner = false
end)

local function ExitShell()
    DoScreenFadeOut(500)
    Wait(600)

    clockedIn = false
    SafeDeleteEntity(carryBox)
    carryBox = nil
    ClearPedTasks(PlayerPedId())

    CleanupInsideProps()
    TriggerServerEvent('kxs-recycling:server:ExitShell')

    if not shellOwner then shellEntity = nil end

    local exit = Config.Shell.outsideReturn
    SetEntityCoords(PlayerPedId(), exit.x, exit.y, exit.z, false, false, false, false)
    SetEntityHeading(PlayerPedId(), exit.w)

    insideShell = false
    shellOwner = false

    Wait(1000)
    DoScreenFadeIn(500)
end

local function SetupEnterZone()
    Bridge.Target.AddSphereZone("recycling_enter", Config.EnterLocation.coords, 1.5, {
        {
            label = "Enter Recycling Plant",
            icon = "fa-solid fa-door-open",
            iconColor = "blue",
            onSelect = function()
                if not insideShell then EnterShell() end
            end,
            canInteract = function() return not insideShell end
        },
    })
end

local function SetupExitZone()
    local door = Config.Shell.exitDoor
    Bridge.Target.AddSphereZone("recycling_exit", vec3(door.x, door.y, door.z), 1.5, {
        {
            label = "Leave Recycling Plant",
            icon = "fa-solid fa-door-open",
            iconColor = "red",
            onSelect = function()
                if insideShell then ExitShell() end
            end,
            canInteract = function() return insideShell end
        },
    })
end

local function CreateBlip()
    local blipCfg = Config.EnterLocation.blip
    if not blipCfg.enabled then return end
    local coords = Config.EnterLocation.coords
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, blipCfg.sprite)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, blipCfg.scale)
    SetBlipColour(blip, blipCfg.color)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentSubstringPlayerName(blipCfg.label)
    EndTextCommandSetBlipName(blip)
end

local zonesInitialized = false

local function InitZones()
    if zonesInitialized then return end
    zonesInitialized = true
    SetupEnterZone()
    SetupExitZone()
    CreateBlip()
end

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', InitZones)
RegisterNetEvent('esx:playerLoaded', InitZones)
CreateThread(InitZones)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    CleanupInsideProps()
    SafeDeleteEntity(carryBox)
    if shellOwner then SafeDeleteEntity(shellEntity) end
    shellEntity = nil
    shellOwner = false
    Bridge.Target.RemoveZone("recycling_enter")
    Bridge.Target.RemoveZone("recycling_exit")
    zonesInitialized = false
end)

RegisterNetEvent('kxs-recycling:client:NotifyReward', function(itemLabel, amount)
    local n = Config.Notifications.receivedItem
    Bridge.Notify(n.title, string.format(n.message, amount, itemLabel), n.type, 5000)
end)

RegisterNetEvent('kxs-recycling:client:Notify', function(data) Notify(data) end)
RegisterNetEvent('kxs-recycling:client:InventoryFull', function() Notify(Config.Notifications.inventoryFull) end)
