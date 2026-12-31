local QBCore = exports['qb-core']:GetCoreObject({ 'Functions' })
local sharedItems = exports['qb-core']:GetShared('Items')
local currentDivingArea = math.random(1, #Config.CoralLocations)
local AvailableCorals = {}

-- Functions

local function getItemPrice(amount, price)
    for k, v in pairs(Config.BonusTiers) do
        local modifier = #Config.BonusTiers == k and amount >= v.minAmount or amount >= v.minAmount and amount <= v.maxAmount
        if modifier then
            local percent = math.random(v.minBonus, v.maxBonus) / 100
            local bonus = price * percent
            price = price + bonus
            price = math.ceil(price)
        end
    end
    return price
end

local function hasCoral(src)
    local Player = exports['qb-core']:GetPlayer(src)
    AvailableCorals = {}
    for _, v in pairs(Config.CoralTypes) do
        local item = Player.GetItemByName(v.item)
        if item then AvailableCorals[#AvailableCorals + 1] = v end
    end
    return next(AvailableCorals)
end

-- Events

RegisterNetEvent('qb-diving:server:CallCops', function(coords)
    for _, Player in pairs(QBCore.Functions.GetQBPlayers()) do
        if Player then
            if Player.PlayerData.job.type == 'leo' and Player.PlayerData.job.onduty then
                local msg = Lang:t('info.cop_msg')
                TriggerClientEvent('qb-diving:client:CallCops', Player.PlayerData.source, coords, msg)
                local alertData = {
                    title = Lang:t('info.cop_title'),
                    coords = coords,
                    description = msg
                }
                TriggerClientEvent('qb-phone:client:addPoliceAlert', -1, alertData)
            end
        end
    end
end)

RegisterNetEvent('qb-diving:server:SellCorals', function()
    local src = source
    local Player = exports['qb-core']:GetPlayer(src)
    if not Player then return end
    if hasCoral(src) then
        for _, v in pairs(AvailableCorals) do
            local item = Player.GetItemByName(v.item)
            local price = item.amount * v.price
            local reward = getItemPrice(item.amount, price)
            if exports['qb-inventory']:RemoveItem(src, item.name, item.amount, false, 'qb-diving:server:SellCorals') then
                Player.AddMoney('cash', reward, 'qb-diving:server:SellCorals')
                TriggerClientEvent('qb-inventory:client:ItemBox', src, sharedItems[item.name], 'remove')
            end
        end
    else
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.no_coral'), 'error')
    end
end)

RegisterNetEvent('qb-diving:server:TakeCoral', function(area, coral)
    local src = source
    local Player = exports['qb-core']:GetPlayer(src)
    if not Player or area ~= currentDivingArea then return end
    local location = Config.CoralLocations[area]
    local coralData = location.coords.Coral[coral]
    if not coralData or coralData.PickedUp or #(GetEntityCoords(GetPlayerPed(src)) - coralData.coords) > 10.0 then return end
    coralData.PickedUp = true
    location.TotalCoral = location.TotalCoral - 1
    TriggerClientEvent('qb-diving:client:UpdateCoral', -1, area, coral, true)

    if location.TotalCoral == 0 then
        for _, v in pairs(location.coords.Coral) do
            v.PickedUp = false
        end

        location.TotalCoral = location.DefaultCoral
        local newLocation = math.random(1, #Config.CoralLocations)
        while #Config.CoralLocations > 1 and newLocation == currentDivingArea do
            newLocation = math.random(1, #Config.CoralLocations)
        end
        currentDivingArea = newLocation
        TriggerClientEvent('qb-diving:client:NewLocations', -1)
    end

    local coralType = math.random(1, #Config.CoralTypes)
    local amount = math.random(1, Config.CoralTypes[coralType].maxAmount)
    local ItemData = sharedItems[Config.CoralTypes[coralType].item]

    if amount > 1 then
        for _ = 1, amount, 1 do
            exports['qb-inventory']:AddItem(src, ItemData['name'], 1, false, false, 'qb-diving:server:TakeCoral')
            TriggerClientEvent('qb-inventory:client:ItemBox', src, ItemData, 'add')
            Wait(250)
        end
    else
        exports['qb-inventory']:AddItem(src, ItemData['name'], amount, false, false, 'qb-diving:server:TakeCoral')
        TriggerClientEvent('qb-inventory:client:ItemBox', src, ItemData, 'add')
    end
end)

RegisterNetEvent('qb-diving:server:removeItemAfterFill', function()
    local src = source
    exports['qb-inventory']:RemoveItem(src, 'diving_fill', 1, false, 'qb-diving:server:removeItemAfterFill')
    TriggerClientEvent('qb-inventory:client:ItemBox', src, sharedItems['diving_fill'], 'remove')
end)

-- Callbacks

QBCore.Functions.CreateCallback('qb-diving:server:GetDivingConfig', function(_, cb)
    cb(Config.CoralLocations, currentDivingArea)
end)

-- Items

QBCore.Functions.CreateUseableItem('diving_gear', function(source)
    TriggerClientEvent('qb-diving:client:UseGear', source)
end)

QBCore.Functions.CreateUseableItem('diving_fill', function(source)
    TriggerClientEvent('qb-diving:client:SetOxygenLevel', source)
end)
