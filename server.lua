-- ── Math locals ───────────────────────────────────────────────────────────────
local _floor  = math.floor
local _max    = math.max
local _min    = math.min
local _random = math.random

-- ── State ─────────────────────────────────────────────────────────────────────
local Recyclers       = {}
local ShellPlayers    = {}
local ShellNetId      = nil
local ShellCreatorSrc = nil
local _shellCount     = 0   -- maintained in-place, avoids pairs() scan

local TradeLocks     = {}
local ScrapCooldowns = {}

local ox_inv = exports.ox_inventory

-- ── Output-slot O(1) lookup ───────────────────────────────────────────────────
local _outputSlotSet = {}
do
    local OUTPUT_SLOTS = {6, 7, 8, 9, 10}
    for _, s in ipairs(OUTPUT_SLOTS) do _outputSlotSet[s] = true end
end

local function IsOutputSlot(slot)
    return _outputSlotSet[slot] == true
end

-- ── Config locals (populated in Init thread) ──────────────────────────────────
local _knownStash       = nil
local _efficiency       = 1.0
local _rwdItem          = nil
local _rwdLabel         = nil
local _rwdMin           = 1
local _rwdMax           = 1
local _progressCooldown = 4500   -- default; overwritten from Config.ProgressTime
local _tradeRewards     = nil    -- direct ref to Config.TradeRewards
local _recyclables      = nil    -- direct ref to Config.Recyclables
local scrappableSet     = {}

-- ── Shell events ──────────────────────────────────────────────────────────────

RegisterNetEvent('kxs-recycling:server:EnterShell', function()
    local src = source
    if not src then return end
    if not ShellPlayers[src] then
        ShellPlayers[src] = true
        _shellCount = _shellCount + 1
    end
    TriggerClientEvent('kxs-recycling:client:EnterShellResponse', src, ShellNetId == nil, ShellNetId)
end)

RegisterNetEvent('kxs-recycling:server:ShellCreated', function(netId)
    local src = source
    if not src then return end
    if ShellNetId ~= nil then return end
    if type(netId) ~= "number" or netId < 1 then return end
    if not ShellPlayers[src] then return end
    ShellNetId      = netId
    ShellCreatorSrc = src
end)

RegisterNetEvent('kxs-recycling:server:ExitShell', function()
    local src = source
    if not src then return end
    if ShellPlayers[src] then
        ShellPlayers[src] = nil
        _shellCount = _shellCount - 1
    end
    if _shellCount == 0 then
        TriggerClientEvent('kxs-recycling:client:DeleteShell', src)
        ShellNetId      = nil
        ShellCreatorSrc = nil
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    if ShellPlayers[src] then
        ShellPlayers[src] = nil
        _shellCount = _shellCount - 1
    end
    TradeLocks[src]     = nil
    ScrapCooldowns[src] = nil
    if src == ShellCreatorSrc then
        ShellCreatorSrc = nil
        ShellNetId      = nil
    end
    if _shellCount == 0 then ShellNetId = nil end
end)

-- ── Scrapping helpers ─────────────────────────────────────────────────────────

local function IsItemScrappable(itemName)
    return scrappableSet[itemName] == true
end

local function PlaceInOutputSlot(stashName, itemName, amount)
    local items = ox_inv:GetInventoryItems(stashName, false)
    for slot = 6, 10 do
        local slotOccupied = false
        if items then
            for _, existing in pairs(items) do
                if existing.slot == slot then
                    if existing.name == itemName then
                        ox_inv:AddItem(stashName, itemName, amount, nil, slot)
                        return
                    end
                    slotOccupied = true
                    break
                end
            end
        end
        if not slotOccupied then
            ox_inv:AddItem(stashName, itemName, amount, nil, slot)
            return
        end
    end
    ox_inv:AddItem(stashName, itemName, amount)
end

local function ScrappingItem(stashName, item, slot)
    local recyclable = _recyclables[item.name]
    if not recyclable then return end

    ox_inv:RemoveItem(stashName, item.name, _min(recyclable.recycleAmount, item.count), nil, slot)

    local eff = _efficiency
    for _, reward in ipairs(recyclable.rewards) do
        PlaceInOutputSlot(stashName, reward.item, _max(1, _floor(_random(reward.minAmount, reward.maxAmount) * eff)))
    end

    local bonus = recyclable.bonusRewards
    if bonus and #bonus > 0 and _random(100) <= 25 then
        local b = bonus[_random(#bonus)]
        PlaceInOutputSlot(stashName, b.item, _random(b.minAmount, b.maxAmount))
    end
end

local function Scrapping(stashName)
    CreateThread(function()
        while Recyclers[stashName] do
            local items = ox_inv:GetInventoryItems(stashName, false)
            local foundItem = false

            if items then
                for _, item in pairs(items) do
                    if item.slot <= 5 and IsItemScrappable(item.name) then
                        local recyclable = _recyclables[item.name]
                        if recyclable then
                            foundItem = true
                            Wait(recyclable.recycleTime * 1000)
                            if not Recyclers[stashName] then break end
                            ScrappingItem(stashName, item, item.slot)
                            break
                        end
                    end
                end
            end

            if not foundItem then
                Recyclers[stashName] = false
                TriggerClientEvent('kxs-recycling:client:StopRecycling', -1, stashName)
                break
            end

            Wait(500)
        end
    end)
end

-- ── ScrapItem — rate-limited ──────────────────────────────────────────────────

RegisterNetEvent('kxs-recycling:server:ScrapItem', function()
    local src = source
    if not src then return end

    local now = GetGameTimer()
    if ScrapCooldowns[src] and (now - ScrapCooldowns[src]) < _progressCooldown then return end
    ScrapCooldowns[src] = now

    local amount = _random(_rwdMin, _rwdMax)

    if BridgeServer.Inventory.CanCarryItem(src, _rwdItem, amount) then
        BridgeServer.Inventory.AddItem(src, _rwdItem, amount)
        TriggerClientEvent('kxs-recycling:client:NotifyReward', src, _rwdLabel, amount)
    else
        TriggerClientEvent('kxs-recycling:client:InventoryFull', src)
    end
end)

-- ── TradeSingle — hardened + optimized ───────────────────────────────────────

RegisterNetEvent('kxs-recycling:server:TradeSingle', function(itemName, tradeAmount)
    local src = source
    if not src then return end

    if TradeLocks[src] then return end
    TradeLocks[src] = true

    if type(itemName) ~= "string" or #itemName < 1 or #itemName > 64 then
        TradeLocks[src] = nil
        return
    end

    if type(tradeAmount) ~= "number" then
        TradeLocks[src] = nil
        return
    end
    tradeAmount = _floor(tradeAmount)
    if tradeAmount ~= -1 and (tradeAmount < 1 or tradeAmount > 10000) then
        TradeLocks[src] = nil
        return
    end

    local boxCount = BridgeServer.Inventory.GetItemCount(src, "recycle_box")

    if tradeAmount == -1 then tradeAmount = boxCount end

    if tradeAmount < 1 or boxCount < tradeAmount then
        TriggerClientEvent('kxs-recycling:client:Notify', src, {
            title   = "Recycling Plant",
            message = ("You need %s recycle boxes but only have %s!"):format(tradeAmount, boxCount),
            type    = "error"
        })
        TradeLocks[src] = nil
        return
    end

    local reward
    for _, r in ipairs(_tradeRewards) do
        if r.item == itemName then reward = r; break end
    end
    if not reward then
        TradeLocks[src] = nil
        return
    end

    BridgeServer.Inventory.RemoveItem(src, "recycle_box", tradeAmount)

    local rMin, rMax = reward.min, reward.max
    local totalAmount = 0
    for _ = 1, tradeAmount do
        totalAmount = totalAmount + _random(rMin, rMax)
    end

    local rItem = reward.item
    if BridgeServer.Inventory.CanCarryItem(src, rItem, totalAmount) then
        BridgeServer.Inventory.AddItem(src, rItem, totalAmount)
        TriggerClientEvent('kxs-recycling:client:NotifyReward', src, reward.label, totalAmount)
    else
        BridgeServer.Inventory.AddItem(src, "recycle_box", tradeAmount)
        TriggerClientEvent('kxs-recycling:client:InventoryFull', src)
    end

    TradeLocks[src] = nil
end)

-- ── Stash / recycling — locked to the configured stash only ──────────────────

RegisterNetEvent('kxs-recycling:server:OpenStash', function(stashName)
    local src = source
    if not src then return end
    if stashName ~= _knownStash then return end
    ox_inv:forceOpenInventory(src, 'stash', stashName)
end)

RegisterNetEvent('kxs-recycling:server:StartRecycling', function(stashName)
    if not source then return end
    if stashName ~= _knownStash then return end
    if Recyclers[stashName] then return end
    Recyclers[stashName] = true
    Scrapping(stashName)
end)

RegisterNetEvent('kxs-recycling:server:StopRecycling', function(stashName)
    if not source then return end
    if stashName ~= _knownStash then return end
    TriggerClientEvent('kxs-recycling:client:StopRecycling', -1, stashName)
    Recyclers[stashName] = false
end)

-- ── Init ──────────────────────────────────────────────────────────────────────

CreateThread(function()
    local scrap = Config.ScrapBin
    for _, item in ipairs(scrap.canRecycle) do
        scrappableSet[item] = true
    end

    _knownStash       = scrap.stashName
    _efficiency       = scrap.efficiency or 1.0
    _tradeRewards     = Config.TradeRewards
    _recyclables      = Config.Recyclables
    _progressCooldown = (Config.ProgressTime or 5000) - 500

    local rwd   = Config.Reward
    _rwdItem    = rwd.item
    _rwdLabel   = rwd.label
    _rwdMin     = rwd.min
    _rwdMax     = rwd.max

    ox_inv:RegisterStash(scrap.stashName, scrap.label, scrap.slots, scrap.maxWeight)
    Recyclers[scrap.stashName] = false
end)

CreateThread(function()
    ox_inv:registerHook('swapItems', function(payload)
        local stashName = _knownStash

        if payload.fromInventory == payload.source and payload.toInventory == stashName then
            if payload.action == "move" then
                if IsOutputSlot(payload.toSlot) then return false end
                return IsItemScrappable(payload.fromSlot.name)
            elseif payload.action == "swap" then
                return IsItemScrappable(payload.fromSlot.name) and IsItemScrappable(payload.toSlot.name)
            end
        elseif payload.fromInventory == stashName and payload.toInventory == payload.source then
            if Recyclers[stashName] then return false end
            if payload.action == "swap" then return false end
        end
    end, {})
end)
