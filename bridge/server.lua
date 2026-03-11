BridgeServer = {}
BridgeServer.Inventory = {}

local ox_inv = exports.ox_inventory

function BridgeServer.Inventory.AddItem(src, item, amount)
    return ox_inv:AddItem(src, item, amount)
end

function BridgeServer.Inventory.RemoveItem(src, item, amount)
    return ox_inv:RemoveItem(src, item, amount)
end

function BridgeServer.Inventory.CanCarryItem(src, item, amount)
    return ox_inv:CanCarryItem(src, item, amount)
end

function BridgeServer.Inventory.GetItemCount(src, item)
    local data = ox_inv:GetItem(src, item, false)
    return data and data.count or 0
end

function BridgeServer.GetPlayerIdentifier(src)
    if FrameworkName == 'qbcore' or FrameworkName == 'qbox' then
        local Player = Framework.Functions.GetPlayer(src)
        return Player and Player.PlayerData.citizenid or nil
    elseif FrameworkName == 'esx' then
        local xPlayer = Framework.GetPlayerFromId(src)
        return xPlayer and xPlayer.identifier or nil
    end
    return nil
end
