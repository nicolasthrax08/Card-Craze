-- init.client.lua
-- Client entry point and visual controller for Card Craze.
-- Handles state binding, screen effects, and reactive presenter logic for swiping results,
-- Declined Chaos stamps, interactive tutorials, and trading countdowns.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local localPlayer = Players.LocalPlayer

-- Require Managers
local GameConfig = require(ReplicatedStorage:WaitForChild("Source"):WaitForChild("GameConfig"))
local UIManager = require(script:WaitForChild("UIManager"))
local TutorialAndBillboardManager = require(script:WaitForChild("TutorialAndBillboardManager"))

-- Initialize interfaces
UIManager:Init()

local Remotes = ReplicatedStorage:WaitForChild("CardCrazeRemotes")

-- Remote Listeners setup
local swipeResultEvent = Remotes:WaitForChild("SwipeResultEvent")
local chaosEvent = Remotes:WaitForChild("DeclinedChaosEvent")
local goblinEvent = Remotes:WaitForChild("GoblinRaidEvent")
local tradeEvent = Remotes:WaitForChild("TradeEvent")
local claimDailyEvent = Remotes:WaitForChild("ClaimDailyEvent")
local syncDataEvent = Remotes:WaitForChild("SyncDataEvent")
local equipEvent = Remotes:WaitForChild("EquipCardEvent")

-- Sound playing helper
local function playSound(soundId, volume)
    local s = Instance.new("Sound")
    s.SoundId = "rbxassetid://" .. soundId
    s.Volume = volume or 1.0
    s.Parent = workspace
    s:Play()
    s.Ended:Connect(function() s:Destroy() end)
end

-- Displays on-screen modal alerts
local function showOnScreenMessage(message, color)
    local screenGui = UIManager.ScreenGui
    local alertFrame = Instance.new("Frame")
    alertFrame.Size = UDim2.new(0.4, 0, 0.08, 0)
    alertFrame.Position = UDim2.new(0.3, 0, 0.1, 0)
    alertFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
    alertFrame.Parent = screenGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = alertFrame

    local text = Instance.new("TextLabel")
    text.Size = UDim2.new(1, 0, 1, 0)
    text.BackgroundTransparency = 1
    text.Text = message
    text.TextColor3 = color or Color3.fromRGB(255, 255, 255)
    text.Font = Enum.Font.SourceSansBold
    text.TextSize = 13
    text.Parent = alertFrame

    task.spawn(function()
        task.wait(4)
        alertFrame:Destroy()
    end)
end

-- 1. Swipe Result Presenter
swipeResultEvent.OnClientEvent:Connect(function(resultType, pointsEarned, message, cardConf)
    if resultType == "Declined" then
        playSound("9114227184", 1.2) -- Comedic buzzer
        UIManager:ShowDeclinedStamp()
    else
        playSound("9114222874", 0.8) -- Success chimes
        showOnScreenMessage(message, Color3.fromRGB(50, 255, 50))
        if TutorialAndBillboardManager.TutorialStep == 2 then
            TutorialAndBillboardManager:AdvanceTutorial(localPlayer, 3)
        end
    end
end)

-- 2. Declined Chaos Client Event Presenter
chaosEvent.OnClientEvent:Connect(function(eventName)
    if eventName == "GiantReceipt" then
        local screenGui = UIManager.ScreenGui
        local receipt = Instance.new("Frame")
        receipt.Name = "ComedicReceipt"
        receipt.Size = UDim2.new(0.3, 0, 0.7, 0)
        receipt.Position = UDim2.new(0.35, 0, 0.15, 0)
        receipt.BackgroundColor3 = Color3.fromRGB(245, 245, 240)
        receipt.Parent = screenGui

        local title = Instance.new("TextLabel")
        title.Size = UDim2.new(1, 0, 0.1, 0)
        title.BackgroundTransparency = 1
        title.Text = "🧾 OFFICIAL REJECT RECEIPT"
        title.TextColor3 = Color3.fromRGB(0,0,0)
        title.Font = Enum.Font.SourceSansBold
        title.TextSize = 14
        title.Parent = receipt

        local body = Instance.new("TextLabel")
        body.Size = UDim2.new(0.9, 0, 0.7, 0)
        body.Position = UDim2.new(0.05, 0, 0.15, 0)
        body.BackgroundTransparency = 1
        body.Text = "-------------------------\nITEM: Banana Slip   $1.99\nITEM: Emotional Damage   $0.00\nITEM: Crying in Public  $99.99\n-------------------------\nTOTAL CHARGES: OVERDUE\n\n[CLICK ANYWHERE TO DISMISS]"
        body.TextColor3 = Color3.fromRGB(50,50,50)
        body.Font = Enum.Font.SourceSans
        body.TextSize = 12
        body.Parent = receipt

        local dismissBtn = Instance.new("TextButton")
        dismissBtn.Size = UDim2.new(1,0,1,0)
        dismissBtn.BackgroundTransparency = 1
        dismissBtn.Text = ""
        dismissBtn.Parent = receipt
        dismissBtn.MouseButton1Click:Connect(function()
            receipt:Destroy()
        end)
    elseif eventName == "SecurityGuardChasing" then
        showOnScreenMessage("🚨 SECURITY IS CHASING YOU! RUN!", Color3.fromRGB(255, 50, 50))
    elseif eventName == "ConsolationReward" then
        showOnScreenMessage("🎁 A player was declined! Everyone nearby receives a tiny consolation reward!", Color3.fromRGB(50, 255, 50))
    elseif eventName == "StickyNotes" then
        showOnScreenMessage("📝 You got covered in silly sticky notes!", Color3.fromRGB(255, 200, 50))
    end
end)

-- 3. Goblin Raid Events Client notifications
goblinEvent.OnClientEvent:Connect(function(statusType, infoMsg)
    showOnScreenMessage(infoMsg, Color3.fromRGB(0, 255, 200))
end)

-- 4. Trade Actions Client Presentation Binding
tradeEvent.OnClientEvent:Connect(function(stateType, arg1, arg2)
    local panel = UIManager.TradeUIFrame

    if stateType == "TradeStarted" then
        panel.Visible = true
        UIManager.TradeCountdownOverlay.Visible = false
    elseif stateType == "CountdownTick" then
        UIManager.TradeCountdownOverlay.Visible = true
        UIManager.TradeCountdownLabel.Text = tostring(arg1)
    elseif stateType == "CountdownCancelled" then
        UIManager.TradeCountdownOverlay.Visible = false
    elseif stateType == "TradeCompleted" then
        panel.Visible = false
        UIManager.TradeCountdownOverlay.Visible = false
        playSound("9114222874", 1.0)
    elseif stateType == "TradeCancelled" then
        panel.Visible = false
        UIManager.TradeCountdownOverlay.Visible = false
    end
end)

-- 5. Daily Reward Presentation
claimDailyEvent.OnClientEvent:Connect(function(statusType, reward)
    if statusType == "ClaimSuccess" then
        showOnScreenMessage("🎁 Daily Reward Claimed! Received " .. reward.RewardPoints .. " Points!", Color3.fromRGB(50, 255, 50))
    elseif statusType == "ClaimFailed" then
        showOnScreenMessage("❌ Cooldown: " .. tostring(reward), Color3.fromRGB(255, 50, 50))
    end
end)

-- 6. General Data Syncing (Currencies, Quests, Tutorials, etc.)
syncDataEvent.OnClientEvent:Connect(function(actionName, arg1, arg2)
    if actionName == "StartTutorial" then
        TutorialAndBillboardManager:AdvanceTutorial(localPlayer, 1)
    elseif actionName == "AdvanceTutorialStep" then
        TutorialAndBillboardManager:AdvanceTutorial(localPlayer, arg1)
    elseif actionName == "SyncCurrencies" then
        -- arg1 = Points, arg2 = Stickers
        UIManager.PointsLabel.Text = "💳 Reward Points: " .. tostring(arg1)
        UIManager.StickersLabel.Text = "⭐ Stickers: " .. tostring(arg2)
    elseif actionName == "SyncInventory" then
        -- arg1 = Cards, arg2 = EquippedCardUID
        UIManager:PopulateInventory(arg1, arg2)

        -- Update HUD equipped card details
        local equippedCard = nil
        for _, card in ipairs(arg1) do
            if card.UID == arg2 then
                equippedCard = card
                break
            end
        end

        if equippedCard then
            local cardConf = nil
            for _, c in ipairs(GameConfig.Cards) do
                if c.ID == equippedCard.ID then
                    cardConf = c
                    break
                end
            end
            if cardConf then
                UIManager.HUDCardNameLabel.Text = cardConf.Name
                UIManager.HUDCardPowerLabel.Text = "Power: +" .. tostring(cardConf.BasePower) .. " • " .. equippedCard.Level
            end
        end
    elseif actionName == "SyncQuests" then
        -- arg1 = Quests progress list
        UIManager:PopulateQuests(arg1)
    elseif actionName == "Notification" then
        showOnScreenMessage(arg1, Color3.fromRGB(255, 200, 50))
    end
end)

equipEvent.OnClientEvent:Connect(function(actionName, pName, title, cardName, cardRarity)
    if actionName == "UpdateOverHead" then
        local char = localPlayer.Character
        if char then
            TutorialAndBillboardManager:CreateOverHeadDisplay(char, pName, title, cardName, cardRarity)
        end
    end
end)
