-- init.server.lua
-- Main Server controller for Card Craze.
-- Handles player lifecycle, binds ProximityPrompts across the generated map,
-- routes network remotes, and triggers periodic Goblin Raids.
-- Supports safe BindToClose server shutdowns, clean trade cancellations on player disconnects.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local GameConfig = require(ReplicatedStorage:WaitForChild("Source"):WaitForChild("GameConfig"))
local PlayerDataManager = require(script:WaitForChild("PlayerDataManager"))
local WorldGenerator = require(script:WaitForChild("WorldGenerator"))
local CardSwipingService = require(script:WaitForChild("CardSwipingService"))
local ServerEventsService = require(script:WaitForChild("ServerEventsService"))
local TradingService = require(script:WaitForChild("TradingService"))

-- Initialize the beautiful 3D Map
local mapFolder = WorldGenerator:BuildWorld()

-- Setup Networking Remotes
local Remotes = ReplicatedStorage:FindFirstChild("CardCrazeRemotes")
if not Remotes then
    Remotes = Instance.new("Folder")
    Remotes.Name = "CardCrazeRemotes"
    Remotes.Parent = ReplicatedStorage
end

local function getRemoteEvent(name)
    local ev = Remotes:FindFirstChild(name)
    if not ev then
        ev = Instance.new("RemoteEvent")
        ev.Name = name
        ev.Parent = Remotes
    end
    return ev
end

-- Events List
local equipEvent = getRemoteEvent("EquipCardEvent")
local buyPackEvent = getRemoteEvent("BuyPackEvent")
local claimDailyEvent = getRemoteEvent("ClaimDailyEvent")
local decorationEvent = getRemoteEvent("DecorationEvent")
local upgradeEvent = getRemoteEvent("UpgradeEvent")
local tradeEvent = getRemoteEvent("TradeEvent")
local inspectEvent = getRemoteEvent("InspectEvent")
local syncDataEvent = getRemoteEvent("SyncDataEvent")
local goblinEvent = getRemoteEvent("GoblinRaidEvent")

-- Plot claim tracking
local PlotClaims = {} -- Key = PlotName, Value = Player

-- Helper to update overhead display for player
local function updatePlayerOverHead(player)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return end

    local character = player.Character
    if not character then return end

    local equippedCard, cardConf = PlayerDataManager:GetEquippedCard(player)
    local cardName = cardConf and cardConf.Name or "No Card Equipped"
    local cardRarity = cardConf and cardConf.Rarity or "Common"

    -- Send refresh instruction to client
    equipEvent:FireClient(player, "UpdateOverHead", player.Name, profile.ActiveTitle, cardName, cardRarity)
end

-- Force client HUD/Inventory UI sync
local function syncClientUI(player)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return end

    syncDataEvent:FireClient(player, "SyncCurrencies", profile.Points, profile.Stickers)
    syncDataEvent:FireClient(player, "SyncInventory", profile.Cards, profile.EquippedCardUID)
    syncDataEvent:FireClient(player, "SyncQuests", profile.Quests)
end

-- Bind Player Join Lifecycle
Players.PlayerAdded:Connect(function(player)
    local profile = PlayerDataManager:LoadProfile(player)

    player.CharacterAdded:Connect(function(character)
        task.wait(1)
        updatePlayerOverHead(player)
        -- Sync entire client UI state
        syncClientUI(player)
        -- Trigger Step 1 Tutorial on Client
        syncDataEvent:FireClient(player, "StartTutorial")
    end)

    -- Push initial sync
    task.wait(1.5)
    if player.Character then
        syncClientUI(player)
    end
end)

-- Bind Player Disconnect Lifecycle
Players.PlayerRemoving:Connect(function(player)
    -- Cleanly cancel active trades to prevent stuck sessions or data duplication exploits
    TradingService:CancelTrade(player)

    -- Save and unload
    PlayerDataManager:UnloadProfile(player)

    -- Release and Reset Plot claims
    for plotName, claimedPlayer in pairs(PlotClaims) do
        if claimedPlayer == player then
            PlotClaims[plotName] = nil
            local plot = mapFolder:FindFirstChild("MansionPlots") and mapFolder.MansionPlots:FindFirstChild(plotName)
            if plot then
                local sign = plot:FindFirstChild("ClaimSign")
                local prompt = sign and sign:FindFirstChildOfClass("ProximityPrompt")
                if prompt then
                    prompt.Enabled = true -- Re-enable claiming
                end

                local billboard = sign and sign:FindFirstChildOfClass("BillboardGui")
                local status = billboard and billboard:FindFirstChild("StatusText")
                if status then
                    status.Text = "🏠 UNCLAIMED MANSION 🏠"
                    status.TextColor3 = Color3.fromRGB(255, 255, 255)
                end
            end
            break
        end
    end
end)

-- Robust BindToClose to prevent loss of progress during server shutdowns or restarts
game:BindToClose(function()
    for _, player in ipairs(Players:GetPlayers()) do
        pcall(function()
            PlayerDataManager:SaveProfile(player)
        end)
    end
end)


-- Wire Interactive ProximityPrompts across map
local function setupInteractivePrompts()
    -- 1. Swipe Station Terminals
    local terminals = mapFolder:FindFirstChild("SwipeTerminals")
    if terminals then
        for _, term in ipairs(terminals:GetChildren()) do
            local reader = term:FindFirstChild("SwipeReader")
            local prompt = reader and reader:FindFirstChildOfClass("ProximityPrompt")
            if prompt then
                prompt.Triggered:Connect(function(player)
                    local ok, resType, earned, msg = CardSwipingService:SwipeCard(player, reader)
                    syncClientUI(player)
                end)
            end
        end
    end

    -- 2. Daily Reward Stand
    local dailyStand = mapFolder:FindFirstChild("DailyRewardStand")
    local dailyPrompt = dailyStand and dailyStand:FindFirstChildOfClass("ProximityPrompt")
    if dailyPrompt then
        dailyPrompt.Triggered:Connect(function(player)
            local ok, result = PlayerDataManager:ClaimDailyReward(player)
            if ok then
                claimDailyEvent:FireClient(player, "ClaimSuccess", result)
                syncClientUI(player)
            else
                claimDailyEvent:FireClient(player, "ClaimFailed", result)
            end
        end)
    end

    -- 3. Upgrade Garage Machine Prompt
    local upgradeMachine = mapFolder:FindFirstChild("UpgradeMachine")
    local upgradePrompt = upgradeMachine and upgradeMachine:FindFirstChildOfClass("ProximityPrompt")
    if upgradePrompt then
        upgradePrompt.Triggered:Connect(function(player)
            upgradeEvent:FireClient(player, "OpenUpgradeMenu")
        end)
    end

    -- 4. Trade Pad requests
    local tradingPads = mapFolder:FindFirstChild("TradingPads")
    if tradingPads then
        local standingPlayers = {} -- Key = Pad, Value = Player
        for _, pad in ipairs(tradingPads:GetChildren()) do
            local prompt = pad:FindFirstChildOfClass("ProximityPrompt")
            if prompt then
                prompt.Triggered:Connect(function(player)
                    standingPlayers[pad] = player

                    -- Check if any other player is standing on a different pad to match them!
                    for otherPad, otherPlayer in pairs(standingPlayers) do
                        if otherPad ~= pad and otherPlayer ~= player and otherPlayer.Parent then
                            -- Initiate trading!
                            local success, sessId = TradingService:StartTrade(player, otherPlayer)
                            if success then
                                standingPlayers[pad] = nil
                                standingPlayers[otherPad] = nil
                            end
                            break
                        end
                    end
                end)
            end
        end
    end

    -- 5. Mansion Claims
    local plots = mapFolder:FindFirstChild("MansionPlots")
    if plots then
        for _, plot in ipairs(plots:GetChildren()) do
            local sign = plot:FindFirstChild("ClaimSign")
            local prompt = sign and sign:FindFirstChildOfClass("ProximityPrompt")
            if prompt then
                prompt.Triggered:Connect(function(player)
                    -- Check if already claimed
                    if PlotClaims[plot.Name] then
                        syncDataEvent:FireClient(player, "Notification", "This plot is already claimed!")
                        return
                    end

                    -- Check if player already owns another plot
                    for pName, pUser in pairs(PlotClaims) do
                        if pUser == player then
                            syncDataEvent:FireClient(player, "Notification", "You already own a plot!")
                            return
                        end
                    end

                    -- Claim it!
                    PlotClaims[plot.Name] = player
                    prompt.Enabled = false

                    local billboard = sign:FindFirstChildOfClass("BillboardGui")
                    local label = billboard and billboard:FindFirstChild("StatusText")
                    if label then
                        label.Text = "🏠 " .. string.upper(player.Name) .. "'S VAULT MANSION"
                        label.TextColor3 = Color3.fromRGB(255, 200, 50)
                    end
                end)
            end
        end
    end
end

setupInteractivePrompts()


-- Network Event Handlers Routing
-- A. Card Equips
equipEvent.OnServerEvent:Connect(function(player, cardUID)
    local ok = PlayerDataManager:EquipCard(player, cardUID)
    if ok then
        updatePlayerOverHead(player)
        syncClientUI(player)
    end
end)

-- B. Buying Card Packs
buyPackEvent.OnServerEvent:Connect(function(player, packName)
    local ok, cardItem, cardConf = PlayerDataManager:BuyCardPack(player, packName)
    if ok then
        buyPackEvent:FireClient(player, "Success", cardConf)
        syncClientUI(player)
    else
        buyPackEvent:FireClient(player, "Failed", cardItem) -- returns errMsg
    end
end)

-- C. Upgrades / Combine Duplicate Cards
upgradeEvent.OnServerEvent:Connect(function(player, sourceCardID, targetLevel)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return end

    local currentLvl = nil
    local nextLvl = nil
    for lvlName, conf in pairs(GameConfig.Upgrades) do
        if conf.NextLevel == targetLevel then
            currentLvl = lvlName
            nextLvl = targetLevel
            break
        end
    end

    if not currentLvl or not nextLvl then return end
    local reqCount = GameConfig.Upgrades[currentLvl].RequiredForNext

    -- Collect owned copies
    local matchingUIDs = {}
    for _, card in ipairs(profile.Cards) do
        if card.ID == sourceCardID and card.Level == currentLvl then
            table.insert(matchingUIDs, card.UID)
        end
    end

    if #matchingUIDs < reqCount then
        upgradeEvent:FireClient(player, "Failed", "You do not have enough duplicate cards at level " .. currentLvl .. " to upgrade!")
        return
    end

    -- Remove duplicates
    for i = 1, reqCount do
        PlayerDataManager:RemoveCardByUID(player, matchingUIDs[i])
    end

    -- Add upgraded card
    local newCard = PlayerDataManager:AddCard(player, sourceCardID, nextLvl)
    PlayerDataManager:IncrementQuestProgress(player, "Upgrade", 1)

    upgradeEvent:FireClient(player, "Success", newCard)
    syncClientUI(player)
end)

-- D. Trading Actions Routing
tradeEvent.OnServerEvent:Connect(function(player, actionType, arg1)
    if actionType == "OfferCard" then
        TradingService:OfferCard(player, arg1)
    elseif actionType == "RemoveCard" then
        TradingService:RemoveCardOffer(player, arg1)
    elseif actionType == "Lock" then
        TradingService:LockOffer(player)
    elseif actionType == "Unlock" then
        TradingService:UnlockOffer(player)
    elseif actionType == "Accept" then
        TradingService:ConfirmTrade(player)
    elseif actionType == "Decline" or actionType == "Cancel" then
        TradingService:CancelTrade(player)
    end
end)

-- E. Decoration Purchases & Placement
decorationEvent.OnServerEvent:Connect(function(player, actionType, arg1, arg2)
    if actionType == "Buy" then
        local ok, dec = PlayerDataManager:BuyDecoration(player, arg1)
        if ok then
            decorationEvent:FireClient(player, "BuySuccess", dec)
            syncClientUI(player)
        else
            decorationEvent:FireClient(player, "BuyFailed", dec)
        end
    elseif actionType == "Place" then
        local ok = PlayerDataManager:PlaceDecoration(player, arg1, arg2)
        if ok then
            decorationEvent:FireClient(player, "PlaceSuccess")
            syncClientUI(player)
        end
    end
end)

-- Periodically Trigger Card Goblin Raid (e.g. every 10 minutes)
task.spawn(function()
    while true do
        task.wait(600) -- 10 minutes (per specification requirement)
        ServerEventsService:StartGoblinRaid()
    end
end)
