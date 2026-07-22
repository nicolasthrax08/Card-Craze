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

-- Helper to physically spawn decorations in player's claimed mansion plot
local function spawnMansionDecorations(player, plotName)
    local plot = mapFolder:FindFirstChild("MansionPlots") and mapFolder.MansionPlots:FindFirstChild(plotName)
    if not plot then return end

    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return end

    local anchors = plot:FindFirstChild("DecorationAnchors")
    if not anchors then return end

    -- Clean up any existing spawned decorations on this plot first
    for _, anchor in ipairs(anchors:GetChildren()) do
        local oldDec = anchor:FindFirstChild("SpawnedDecoration")
        if oldDec then oldDec:Destroy() end
    end

    -- Spawn placed decorations
    for anchorName, decId in pairs(profile.MansionPlacements) do
        local anchor = anchors:FindFirstChild(anchorName)
        if anchor then
            -- Find decoration config
            local decConf = nil
            for _, d in ipairs(GameConfig.Decorations) do
                if d.ID == decId then
                    decConf = d
                    break
                end
            end

            if decConf then
                local model = Instance.new("Part")
                model.Name = "SpawnedDecoration"
                model.Size = Vector3.new(3, 3, 3)
                model.Position = anchor.Position + Vector3.new(0, 2, 0)
                model.Color = Color3.fromRGB(255, 215, 0) -- Gold/Yellow for placing visual
                model.Material = Enum.Material.Neon
                model.Anchored = true
                model.CanCollide = true
                model.Parent = anchor

                -- Billboard details
                local bb = Instance.new("BillboardGui")
                bb.Size = UDim2.new(0, 150, 0, 30)
                bb.AlwaysOnTop = true
                bb.StudsOffset = Vector3.new(0, 2, 0)
                bb.Parent = model

                local label = Instance.new("TextLabel")
                label.Size = UDim2.new(1, 0, 1, 0)
                label.BackgroundTransparency = 1
                label.Text = decConf.Name
                label.TextColor3 = Color3.fromRGB(255, 255, 255)
                label.Font = Enum.Font.SourceSansBold
                label.TextSize = 12
                label.Parent = bb
            end
        end
    end
end

-- Helper to spawn physical hidden card pickups at predefined spot parts
local function spawnHiddenCardPickup(spotPart)
    if not spotPart or not spotPart.Parent then return end

    -- Destroy old card pickup if somehow exists
    local oldCard = spotPart:FindFirstChild("CardPickup")
    if oldCard then oldCard:Destroy() end

    local card = Instance.new("Part")
    card.Name = "CardPickup"
    card.Size = Vector3.new(2, 3, 0.1)
    card.Position = spotPart.Position + Vector3.new(0, 2.5, 0)
    card.Color = Color3.fromRGB(255, 200, 50)
    card.Material = Enum.Material.Neon
    card.Anchored = true
    card.CanCollide = false
    card.Parent = spotPart

    local prompt = Instance.new("ProximityPrompt")
    prompt.ObjectText = "Hidden Collectible Card"
    prompt.ActionText = "Collect Card!"
    prompt.HoldDuration = 0.0
    prompt.MaxActivationDistance = 12
    prompt.Parent = card

    prompt.Triggered:Connect(function(player)
        local profile = PlayerDataManager:GetProfile(player)
        if not profile then return end

        -- Server-authoritative distance check
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root or (root.Position - card.Position).Magnitude > 15 then
            return
        end

        -- Roll a random valid card ID (1 to 40)
        local randomCardId = math.random(1, 40)
        local cardConf = nil
        for _, c in ipairs(GameConfig.Cards) do
            if c.ID == randomCardId then
                cardConf = c
                break
            end
        end

        if cardConf then
            -- Award card to player
            PlayerDataManager:AddCard(player, randomCardId, "Basic")
            PlayerDataManager:IncrementQuestProgress(player, "FindCard", 1)

            -- Sync and notify
            syncClientUI(player)
            syncDataEvent:FireClient(player, "Notification", "🎒 Found hidden card: " .. cardConf.Name .. " (" .. cardConf.Rarity .. ")!")

            -- Advance Tutorial Step on client
            syncDataEvent:FireClient(player, "AdvanceTutorialStep", 2)
        end

        -- Clean up this pickup
        card:Destroy()

        -- Respawn 20 seconds later
        task.delay(20, function()
            spawnHiddenCardPickup(spotPart)
        end)
    end)
end

local function initializeCardPickups()
    local hiddenCards = mapFolder:FindFirstChild("HiddenCards")
    if hiddenCards then
        for _, spot in ipairs(hiddenCards:GetChildren()) do
            spawnHiddenCardPickup(spot)
        end
    end
end

initializeCardPickups()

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

                -- Clean up physical spawned decorations on disconnect
                local anchors = plot:FindFirstChild("DecorationAnchors")
                if anchors then
                    for _, anchor in ipairs(anchors:GetChildren()) do
                        local oldDec = anchor:FindFirstChild("SpawnedDecoration")
                        if oldDec then oldDec:Destroy() end
                    end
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

                    spawnMansionDecorations(player, plot.Name)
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

-- Tracking simultaneous upgrade requests to prevent duplication exploits
local UpgradingPlayers = {}

-- C. Upgrades / Combine Duplicate Cards
upgradeEvent.OnServerEvent:Connect(function(player, sourceCardID, targetLevel)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return end

    -- Check if player is currently in an active trade
    local _, session = TradingService:GetSession(player)
    if session then
        upgradeEvent:FireClient(player, "Failed", "You cannot upgrade cards while in an active trade!")
        return
    end

    -- Check for simultaneous upgrade request race conditions
    if UpgradingPlayers[player] then
        upgradeEvent:FireClient(player, "Failed", "An upgrade is already in progress!")
        return
    end
    UpgradingPlayers[player] = true

    local success, errMsg = pcall(function()
        local currentLvl = nil
        local nextLvl = nil
        for lvlName, conf in pairs(GameConfig.Upgrades) do
            if conf.NextLevel == targetLevel then
                currentLvl = lvlName
                nextLvl = targetLevel
                break
            end
        end

        if not currentLvl or not nextLvl then
            upgradeEvent:FireClient(player, "Failed", "Invalid upgrade level request.")
            return
        end

        local cardConf = nil
        for _, c in ipairs(GameConfig.Cards) do
            if c.ID == sourceCardID then
                cardConf = c
                break
            end
        end
        if not cardConf then
            upgradeEvent:FireClient(player, "Failed", "Invalid card ID request.")
            return
        end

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

    UpgradingPlayers[player] = nil

    if not success then
        warn("🛑 [Card Craze Upgrade] Upgrade failed for " .. player.Name .. ": " .. tostring(errMsg))
        upgradeEvent:FireClient(player, "Failed", "Server error processing upgrade.")
    end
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

            -- Physically spawn/refresh the decorations on their claimed plot
            for plotName, claimedPlayer in pairs(PlotClaims) do
                if claimedPlayer == player then
                    spawnMansionDecorations(player, plotName)
                    break
                end
            end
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
