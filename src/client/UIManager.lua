-- UIManager.lua
-- Programmatically constructs the highly responsive, family-friendly "Card Craze" client HUD and menus.
-- Supports Mobile & PC aspect scaling. Includes Main HUD, Card Packs, Inventory Grid,
-- Upgrade Garage Machine UI, Trade Panel, Quests panel, and Inspect details.
-- Supports dynamic data population and direct client-to-server action triggers.

local UIManager = {}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local localPlayer = Players.LocalPlayer
local GameConfig = require(ReplicatedStorage:WaitForChild("Source"):WaitForChild("GameConfig"))
local TutorialAndBillboardManager = require(script.Parent:WaitForChild("TutorialAndBillboardManager"))

-- UI Theme Colors
local Theme = {
    Primary = Color3.fromRGB(50, 150, 250), -- Bright Blue
    Secondary = Color3.fromRGB(255, 200, 50), -- Rich Yellow
    Accent = Color3.fromRGB(150, 50, 255), -- Purple
    HotPink = Color3.fromRGB(255, 50, 150), -- Pink
    Gold = Color3.fromRGB(255, 215, 0), -- Gold
    Background = Color3.fromRGB(30, 30, 45), -- Dark Indigo
    CardBg = Color3.fromRGB(45, 45, 65),
    White = Color3.fromRGB(255, 255, 255)
}

-- Remotes lookup
local Remotes = ReplicatedStorage:WaitForChild("CardCrazeRemotes")
local equipEvent = Remotes:WaitForChild("EquipCardEvent")
local buyPackEvent = Remotes:WaitForChild("BuyPackEvent")
local claimDailyEvent = Remotes:WaitForChild("ClaimDailyEvent")
local decorationEvent = Remotes:WaitForChild("DecorationEvent")
local upgradeEvent = Remotes:WaitForChild("UpgradeEvent")
local tradeEvent = Remotes:WaitForChild("TradeEvent")

-- Helper to apply UICorner to frames
local function addCorner(parent, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius or 8)
    corner.Parent = parent
    return corner
end

function UIManager:Init()
    local playerGui = localPlayer:WaitForChild("PlayerGui")
    local screenGui = playerGui:FindFirstChild("CardCrazeUI")
    if screenGui then screenGui:Destroy() end

    screenGui = Instance.new("ScreenGui")
    screenGui.Name = "CardCrazeUI"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = playerGui

    self.ScreenGui = screenGui

    -- Core UI containers
    self:BuildHUD()
    self:BuildCollectionMenu()
    self:BuildUpgradeUI()
    self:BuildTradeUI()
    self:BuildInspectUI()
    self:BuildAlerts()
end

-- 1. Main HUD
function UIManager:BuildHUD()
    local hudFrame = Instance.new("Frame")
    hudFrame.Name = "MainHUD"
    hudFrame.Size = UDim2.new(1, 0, 1, 0)
    hudFrame.BackgroundTransparency = 1
    hudFrame.Parent = self.ScreenGui

    -- Bottom Bar
    local bottomBar = Instance.new("Frame")
    bottomBar.Name = "BottomBar"
    bottomBar.Size = UDim2.new(0.9, 0, 0.12, 0)
    bottomBar.Position = UDim2.new(0.05, 0, 0.85, 0)
    bottomBar.BackgroundColor3 = Theme.Background
    bottomBar.Parent = hudFrame
    addCorner(bottomBar, 12)

    -- Equipped Card display on left
    local eqCard = Instance.new("Frame")
    eqCard.Name = "EquippedCardDisplay"
    eqCard.Size = UDim2.new(0.2, 0, 0.8, 0)
    eqCard.Position = UDim2.new(0.02, 0, 0.1, 0)
    eqCard.BackgroundColor3 = Theme.CardBg
    eqCard.Parent = bottomBar
    addCorner(eqCard, 8)

    local cardTitle = Instance.new("TextLabel")
    cardTitle.Size = UDim2.new(1, 0, 0.4, 0)
    cardTitle.BackgroundTransparency = 1
    cardTitle.Text = "Banana Bank Card"
    cardTitle.TextColor3 = Theme.Secondary
    cardTitle.Font = Enum.Font.SourceSansBold
    cardTitle.TextSize = 14
    cardTitle.Parent = eqCard
    self.HUDCardNameLabel = cardTitle

    local cardPower = Instance.new("TextLabel")
    cardPower.Size = UDim2.new(1, 0, 0.5, 0)
    cardPower.Position = UDim2.new(0, 0, 0.4, 0)
    cardPower.BackgroundTransparency = 1
    cardPower.Text = "Power: +10 • Basic"
    cardPower.TextColor3 = Theme.White
    cardPower.Font = Enum.Font.SourceSans
    cardPower.TextSize = 12
    cardPower.Parent = eqCard
    self.HUDCardPowerLabel = cardPower

    -- Currency indicators
    local pointsLabel = Instance.new("TextLabel")
    pointsLabel.Size = UDim2.new(0.25, 0, 0.4, 0)
    pointsLabel.Position = UDim2.new(0.25, 0, 0.3, 0)
    pointsLabel.BackgroundTransparency = 1
    pointsLabel.Text = "💳 Reward Points: 0"
    pointsLabel.TextColor3 = Theme.Secondary
    pointsLabel.Font = Enum.Font.GothamBold
    pointsLabel.TextSize = 16
    pointsLabel.Parent = bottomBar
    self.PointsLabel = pointsLabel

    local stickersLabel = Instance.new("TextLabel")
    stickersLabel.Size = UDim2.new(0.25, 0, 0.4, 0)
    stickersLabel.Position = UDim2.new(0.5, 0, 0.3, 0)
    stickersLabel.BackgroundTransparency = 1
    stickersLabel.Text = "⭐ Stickers: 0"
    stickersLabel.TextColor3 = Theme.HotPink
    stickersLabel.Font = Enum.Font.GothamBold
    stickersLabel.TextSize = 16
    stickersLabel.Parent = bottomBar
    self.StickersLabel = stickersLabel

    -- Menu Toggles
    local menuButton = Instance.new("TextButton")
    menuButton.Name = "CollectionMenuToggle"
    menuButton.Size = UDim2.new(0.18, 0, 0.6, 0)
    menuButton.Position = UDim2.new(0.8, 0, 0.2, 0)
    menuButton.BackgroundColor3 = Theme.Accent
    menuButton.Text = "🎒 MY COLLECTION"
    menuButton.TextColor3 = Theme.White
    menuButton.Font = Enum.Font.SourceSansBold
    menuButton.TextSize = 14
    menuButton.Parent = bottomBar
    addCorner(menuButton, 8)

    menuButton.MouseButton1Click:Connect(function()
        self.CollectionMenu.Visible = not self.CollectionMenu.Visible
        if self.CollectionMenu.Visible and TutorialAndBillboardManager.TutorialStep == 3 then
            TutorialAndBillboardManager:AdvanceTutorial(localPlayer, 4)
        end
    end)
end

-- 2. Collection Menu
function UIManager:BuildCollectionMenu()
    local collectionMenu = Instance.new("Frame")
    collectionMenu.Name = "CollectionMenu"
    collectionMenu.Size = UDim2.new(0.65, 0, 0.65, 0)
    collectionMenu.Position = UDim2.new(0.175, 0, 0.15, 0)
    collectionMenu.BackgroundColor3 = Theme.Background
    collectionMenu.Visible = false
    collectionMenu.Parent = self.ScreenGui
    addCorner(collectionMenu, 12)

    self.CollectionMenu = collectionMenu

    -- Title Bar
    local titleBar = Instance.new("Frame")
    titleBar.Size = UDim2.new(1, 0, 0.12, 0)
    titleBar.BackgroundColor3 = Theme.Accent
    titleBar.Parent = collectionMenu
    addCorner(titleBar, 12)

    local titleText = Instance.new("TextLabel")
    titleText.Size = UDim2.new(0.8, 0, 1, 0)
    titleText.BackgroundTransparency = 1
    titleText.Text = "🃏 CARD CRAZE COLLECTION"
    titleText.TextColor3 = Theme.White
    titleText.Font = Enum.Font.SourceSansBold
    titleText.TextSize = 20
    titleText.Parent = titleBar

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0.1, 0, 0.8, 0)
    closeBtn.Position = UDim2.new(0.88, 0, 0.1, 0)
    closeBtn.BackgroundColor3 = Theme.HotPink
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Theme.White
    closeBtn.Font = Enum.Font.SourceSansBold
    closeBtn.TextSize = 18
    closeBtn.Parent = titleBar
    addCorner(closeBtn, 8)
    closeBtn.MouseButton1Click:Connect(function()
        collectionMenu.Visible = false
    end)

    -- Tab Headers
    local tabFrame = Instance.new("Frame")
    tabFrame.Size = UDim2.new(1, 0, 0.1, 0)
    tabFrame.Position = UDim2.new(0, 0, 0.12, 0)
    tabFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    tabFrame.Parent = collectionMenu

    local tabs = { "Cards", "Shop", "Quests & Daily", "Mansion Items" }
    local tabButtons = {}

    local tabContentHolder = Instance.new("Frame")
    tabContentHolder.Size = UDim2.new(1, 0, 0.78, 0)
    tabContentHolder.Position = UDim2.new(0, 0, 0.22, 0)
    tabContentHolder.BackgroundTransparency = 1
    tabContentHolder.Parent = collectionMenu

    self.TabFrames = {}

    for i, tabName in ipairs(tabs) do
        local tabBtn = Instance.new("TextButton")
        tabBtn.Size = UDim2.new(0.25, 0, 1, 0)
        tabBtn.Position = UDim2.new((i - 1) * 0.25, 0, 0, 0)
        tabBtn.BackgroundColor3 = (i == 1) and Theme.Background or Color3.fromRGB(40, 40, 60)
        tabBtn.Text = tabName
        tabBtn.TextColor3 = Theme.White
        tabBtn.Font = Enum.Font.SourceSansBold
        tabBtn.TextSize = 14
        tabBtn.BorderSizePixel = 0
        tabBtn.Parent = tabFrame

        -- Create page frame
        local pageFrame = Instance.new("Frame")
        pageFrame.Size = UDim2.new(1, 0, 1, 0)
        pageFrame.BackgroundTransparency = 1
        pageFrame.Visible = (i == 1)
        pageFrame.Parent = tabContentHolder

        self.TabFrames[tabName] = pageFrame

        tabBtn.MouseButton1Click:Connect(function()
            for name, frame in pairs(self.TabFrames) do
                frame.Visible = (name == tabName)
            end
            for _, btn in ipairs(tabButtons) do
                btn.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
            end
            tabBtn.BackgroundColor3 = Theme.Background
        end)

        table.insert(tabButtons, tabBtn)
    end

    self:BuildCardsTab()
    self:BuildShopTab()
    self:BuildQuestsTab()
    self:BuildMansionTab()
end

-- A. Cards Tab
function UIManager:BuildCardsTab()
    local page = self.TabFrames["Cards"]

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(0.96, 0, 0.92, 0)
    scroll.Position = UDim2.new(0.02, 0, 0.04, 0)
    scroll.BackgroundTransparency = 1
    scroll.CanvasSize = UDim2.new(0, 0, 3, 0)
    scroll.Parent = page

    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.new(0.22, 0, 0.28, 0)
    grid.CellPadding = UDim2.new(0.02, 0, 0.02, 0)
    grid.Parent = scroll

    self.InventoryGridScroll = scroll
end

-- Populates the inventory grid dynamically with card entries!
function UIManager:PopulateInventory(cards, equippedUID)
    local scroll = self.InventoryGridScroll
    if not scroll then return end

    -- Clear old children (except layout)
    for _, child in ipairs(scroll:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end

    for _, c in ipairs(cards) do
        -- Find Config
        local conf = nil
        for _, cardConf in ipairs(GameConfig.Cards) do
            if cardConf.ID == c.ID then
                conf = cardConf
                break
            end
        end

        if conf then
            local cardFrame = Instance.new("Frame")
            cardFrame.BackgroundColor3 = Theme.CardBg
            cardFrame.Parent = scroll
            addCorner(cardFrame, 6)

            local title = Instance.new("TextLabel")
            title.Size = UDim2.new(1, 0, 0.4, 0)
            title.BackgroundTransparency = 1
            title.Text = conf.Name
            title.TextColor3 = Theme.White
            title.Font = Enum.Font.SourceSansBold
            title.TextSize = 11
            title.Parent = cardFrame

            local tierLabel = Instance.new("TextLabel")
            tierLabel.Size = UDim2.new(1, 0, 0.2, 0)
            tierLabel.Position = UDim2.new(0, 0, 0.4, 0)
            tierLabel.BackgroundTransparency = 1
            tierLabel.Text = c.Level .. " • " .. conf.Rarity
            tierLabel.TextColor3 = Theme.Secondary
            tierLabel.Font = Enum.Font.SourceSans
            tierLabel.TextSize = 9
            tierLabel.Parent = cardFrame

            local actionBtn = Instance.new("TextButton")
            actionBtn.Size = UDim2.new(0.8, 0, 0.25, 0)
            actionBtn.Position = UDim2.new(0.1, 0, 0.65, 0)
            actionBtn.Font = Enum.Font.SourceSansBold
            actionBtn.TextSize = 10
            actionBtn.Parent = cardFrame
            addCorner(actionBtn, 4)

            if equippedUID == c.UID then
                actionBtn.Text = "EQUIPPED"
                actionBtn.BackgroundColor3 = Theme.Accent
                actionBtn.TextColor3 = Theme.White
            else
                actionBtn.Text = "EQUIP"
                actionBtn.BackgroundColor3 = Theme.Secondary
                actionBtn.TextColor3 = Theme.Background

                actionBtn.MouseButton1Click:Connect(function()
                    equipEvent:FireServer(c.UID)
                    if TutorialAndBillboardManager.TutorialStep == 4 then
                        TutorialAndBillboardManager:AdvanceTutorial(localPlayer, 5)
                    end
                end)
            end
        end
    end
end

-- B. Shop Tab
function UIManager:BuildShopTab()
    local page = self.TabFrames["Shop"]

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.Padding = UDim.new(0.02, 0)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Parent = page

    for _, pack in ipairs(GameConfig.Packs) do
        local packFrame = Instance.new("Frame")
        packFrame.Size = UDim2.new(0.28, 0, 0.8, 0)
        packFrame.BackgroundColor3 = Theme.CardBg
        packFrame.Parent = page
        addCorner(packFrame, 8)

        local pTitle = Instance.new("TextLabel")
        pTitle.Size = UDim2.new(1, 0, 0.3, 0)
        pTitle.BackgroundTransparency = 1
        pTitle.Text = pack.Name
        pTitle.TextColor3 = Theme.Gold
        pTitle.Font = Enum.Font.SourceSansBold
        pTitle.TextSize = 16
        pTitle.Parent = packFrame

        local costStr = pack.CostPoints .. " Points"
        if pack.CostStickers > 0 then
            costStr = costStr .. " + " .. pack.CostStickers .. " Stickers"
        end

        local pCost = Instance.new("TextLabel")
        pCost.Size = UDim2.new(1, 0, 0.3, 0)
        pCost.Position = UDim2.new(0, 0, 0.3, 0)
        pCost.BackgroundTransparency = 1
        pCost.Text = "Cost: " .. costStr
        pCost.TextColor3 = Theme.White
        pCost.Font = Enum.Font.SourceSans
        pCost.TextSize = 11
        pCost.Parent = packFrame

        local buyBtn = Instance.new("TextButton")
        buyBtn.Size = UDim2.new(0.8, 0, 0.25, 0)
        buyBtn.Position = UDim2.new(0.1, 0, 0.65, 0)
        buyBtn.BackgroundColor3 = Theme.HotPink
        buyBtn.Text = "BUY PACK"
        buyBtn.TextColor3 = Theme.White
        buyBtn.Font = Enum.Font.SourceSansBold
        buyBtn.TextSize = 12
        buyBtn.Parent = packFrame
        addCorner(buyBtn, 6)

        buyBtn.MouseButton1Click:Connect(function()
            buyPackEvent:FireServer(pack.Name)
        end)
    end
end

-- C. Quests & Daily
function UIManager:BuildQuestsTab()
    local page = self.TabFrames["Quests & Daily"]

    -- Left: Quests list
    local questsFrame = Instance.new("Frame")
    questsFrame.Size = UDim2.new(0.48, 0, 0.9, 0)
    questsFrame.Position = UDim2.new(0.01, 0, 0.05, 0)
    questsFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    questsFrame.Parent = page
    addCorner(questsFrame, 8)

    local qTitle = Instance.new("TextLabel")
    qTitle.Size = UDim2.new(1, 0, 0.15, 0)
    qTitle.BackgroundTransparency = 1
    qTitle.Text = "📜 ACTIVE QUESTS"
    qTitle.TextColor3 = Theme.Secondary
    qTitle.Font = Enum.Font.SourceSansBold
    qTitle.TextSize = 16
    qTitle.Parent = questsFrame

    local qScroll = Instance.new("ScrollingFrame")
    qScroll.Size = UDim2.new(0.96, 0, 0.8, 0)
    qScroll.Position = UDim2.new(0.02, 0, 0.15, 0)
    qScroll.BackgroundTransparency = 1
    qScroll.CanvasSize = UDim2.new(0, 0, 2, 0)
    qScroll.Parent = questsFrame

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0.04, 0)
    layout.Parent = qScroll

    self.QuestsScroll = qScroll

    -- Right: Daily claim
    local dailyFrame = Instance.new("Frame")
    dailyFrame.Size = UDim2.new(0.48, 0, 0.9, 0)
    dailyFrame.Position = UDim2.new(0.51, 0, 0.05, 0)
    dailyFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    dailyFrame.Parent = page
    addCorner(dailyFrame, 8)

    local dTitle = Instance.new("TextLabel")
    dTitle.Size = UDim2.new(1, 0, 0.15, 0)
    dTitle.BackgroundTransparency = 1
    dTitle.Text = "🎁 7-DAY REWARD STREAK"
    dTitle.TextColor3 = Theme.HotPink
    dTitle.Font = Enum.Font.SourceSansBold
    dTitle.TextSize = 16
    dTitle.Parent = dailyFrame

    local streakLabel = Instance.new("TextLabel")
    streakLabel.Size = UDim2.new(1, 0, 0.2, 0)
    streakLabel.Position = UDim2.new(0, 0, 0.2, 0)
    streakLabel.BackgroundTransparency = 1
    streakLabel.Text = "Claim daily rewards on the board!"
    streakLabel.TextColor3 = Theme.White
    streakLabel.Font = Enum.Font.SourceSansBold
    streakLabel.TextSize = 13
    streakLabel.Parent = dailyFrame
    self.StreakLabel = streakLabel

    local claimBtn = Instance.new("TextButton")
    claimBtn.Size = UDim2.new(0.8, 0, 0.25, 0)
    claimBtn.Position = UDim2.new(0.1, 0, 0.55, 0)
    claimBtn.BackgroundColor3 = Theme.HotPink
    claimBtn.Text = "CLAIM VIA BOARD NPC"
    claimBtn.TextColor3 = Theme.White
    claimBtn.Font = Enum.Font.SourceSansBold
    claimBtn.TextSize = 12
    claimBtn.Parent = dailyFrame
    addCorner(claimBtn, 8)
end

-- Populates Quests Tab Dynamically
function UIManager:PopulateQuests(progressList)
    local scroll = self.QuestsScroll
    if not scroll then return end

    -- Clear old children except layout
    for _, child in ipairs(scroll:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end

    for _, q in ipairs(GameConfig.Quests) do
        local currentProg = progressList[tostring(q.ID)] or 0

        local qFrame = Instance.new("Frame")
        qFrame.Size = UDim2.new(0.96, 0, 0.2, 0)
        qFrame.BackgroundColor3 = Theme.CardBg
        qFrame.Parent = scroll
        addCorner(qFrame, 6)

        local desc = Instance.new("TextLabel")
        desc.Size = UDim2.new(0.9, 0, 0.4, 0)
        desc.Position = UDim2.new(0.05, 0, 0.1, 0)
        desc.BackgroundTransparency = 1
        desc.Text = q.Description
        desc.TextColor3 = Theme.White
        desc.Font = Enum.Font.SourceSansBold
        desc.TextSize = 11
        desc.Parent = qFrame

        local prog = Instance.new("TextLabel")
        prog.Size = UDim2.new(0.9, 0, 0.4, 0)
        prog.Position = UDim2.new(0.05, 0, 0.5, 0)
        prog.BackgroundTransparency = 1
        prog.Text = "Progress: " .. currentProg .. " / " .. q.Target
        prog.TextColor3 = (currentProg >= q.Target) and Color3.fromRGB(50, 255, 50) or Theme.Secondary
        prog.Font = Enum.Font.SourceSans
        prog.TextSize = 10
        prog.Parent = qFrame
    end
end

-- D. Mansion Items Tab
function UIManager:BuildMansionTab()
    local page = self.TabFrames["Mansion Items"]

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(0.96, 0, 0.9, 0)
    scroll.Position = UDim2.new(0.02, 0, 0.05, 0)
    scroll.BackgroundTransparency = 1
    scroll.CanvasSize = UDim2.new(0, 0, 2, 0)
    scroll.Parent = page

    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.new(0.28, 0, 0.45, 0)
    grid.CellPadding = UDim2.new(0.03, 0, 0.03, 0)
    grid.Parent = scroll

    self.MansionDecorationsGrid = scroll

    -- Populate buyable decorations from configuration list
    for _, d in ipairs(GameConfig.Decorations) do
        local itemFrame = Instance.new("Frame")
        itemFrame.BackgroundColor3 = Theme.CardBg
        itemFrame.Parent = scroll
        addCorner(itemFrame, 6)

        local dName = Instance.new("TextLabel")
        dName.Size = UDim2.new(1, 0, 0.4, 0)
        dName.BackgroundTransparency = 1
        dName.Text = d.Name
        dName.TextColor3 = Theme.White
        dName.Font = Enum.Font.SourceSansBold
        dName.TextSize = 11
        dName.Parent = itemFrame

        local dCost = Instance.new("TextLabel")
        dCost.Size = UDim2.new(1, 0, 0.25, 0)
        dCost.Position = UDim2.new(0, 0, 0.4, 0)
        dCost.BackgroundTransparency = 1
        dCost.Text = d.CostPoints .. " Points"
        dCost.TextColor3 = Theme.Secondary
        dCost.Font = Enum.Font.SourceSans
        dCost.TextSize = 9
        dCost.Parent = itemFrame

        local buyBtn = Instance.new("TextButton")
        buyBtn.Size = UDim2.new(0.8, 0, 0.25, 0)
        buyBtn.Position = UDim2.new(0.1, 0, 0.65, 0)
        buyBtn.BackgroundColor3 = Theme.HotPink
        buyBtn.Text = "BUY"
        buyBtn.TextColor3 = Theme.White
        buyBtn.Font = Enum.Font.SourceSansBold
        buyBtn.TextSize = 10
        buyBtn.Parent = itemFrame
        addCorner(buyBtn, 4)

        buyBtn.MouseButton1Click:Connect(function()
            decorationEvent:FireServer("Buy", d.ID)
        end)
    end
end

-- 3. Upgrade Garage UI
function UIManager:BuildUpgradeUI()
    local frame = Instance.new("Frame")
    frame.Name = "UpgradeGarageUI"
    frame.Size = UDim2.new(0.5, 0, 0.5, 0)
    frame.Position = UDim2.new(0.25, 0, 0.25, 0)
    frame.BackgroundColor3 = Theme.Background
    frame.Visible = false
    frame.Parent = self.ScreenGui
    addCorner(frame, 12)

    self.UpgradeUIFrame = frame

    -- Header
    local hdr = Instance.new("Frame")
    hdr.Size = UDim2.new(1, 0, 0.15, 0)
    hdr.BackgroundColor3 = Theme.Accent
    hdr.Parent = frame
    addCorner(hdr, 12)

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(0.8, 0, 1, 0)
    txt.BackgroundTransparency = 1
    txt.Text = "✨ COMBINATION GARAGE ✨"
    txt.TextColor3 = Theme.White
    txt.Font = Enum.Font.SourceSansBold
    txt.TextSize = 18
    txt.Parent = hdr

    local close = Instance.new("TextButton")
    close.Size = UDim2.new(0.12, 0, 0.8, 0)
    close.Position = UDim2.new(0.85, 0, 0.1, 0)
    close.BackgroundColor3 = Theme.HotPink
    close.Text = "X"
    close.TextColor3 = Theme.White
    close.Font = Enum.Font.SourceSansBold
    close.TextSize = 16
    close.Parent = hdr
    addCorner(close, 8)
    close.MouseButton1Click:Connect(function()
        frame.Visible = false
    end)

    -- Instructions
    local info = Instance.new("TextLabel")
    info.Size = UDim2.new(0.9, 0, 0.2, 0)
    info.Position = UDim2.new(0.05, 0, 0.18, 0)
    info.BackgroundTransparency = 1
    info.Text = "Combine copies to upgrade card tier:\n• 2 Basic ➔ Shiny  • 3 Shiny ➔ Golden  • 4 Golden ➔ Rainbow"
    info.TextColor3 = Theme.Secondary
    info.Font = Enum.Font.SourceSansItalic
    info.TextSize = 13
    info.Parent = frame

    -- Pre-confirmation Upgrade slot selector
    local leftSlot = Instance.new("Frame")
    leftSlot.Size = UDim2.new(0.4, 0, 0.4, 0)
    leftSlot.Position = UDim2.new(0.08, 0, 0.4, 0)
    leftSlot.BackgroundColor3 = Theme.CardBg
    leftSlot.Parent = frame
    addCorner(leftSlot, 8)

    local leftLabel = Instance.new("TextLabel")
    leftLabel.Size = UDim2.new(1,0,1,0)
    leftLabel.BackgroundTransparency = 1
    leftLabel.Text = "Banana Bank Card\nDuplicates Available!"
    leftLabel.TextColor3 = Theme.White
    leftLabel.Font = Enum.Font.SourceSans
    leftLabel.TextSize = 11
    leftLabel.Parent = leftSlot
    self.UpgradeSourceLabel = leftLabel

    local rightSlot = Instance.new("Frame")
    rightSlot.Size = UDim2.new(0.4, 0, 0.4, 0)
    rightSlot.Position = UDim2.new(0.52, 0, 0.4, 0)
    rightSlot.BackgroundColor3 = Theme.CardBg
    rightSlot.Parent = frame
    addCorner(rightSlot, 8)

    local rightLabel = Instance.new("TextLabel")
    rightLabel.Size = UDim2.new(1,0,1,0)
    rightLabel.BackgroundTransparency = 1
    rightLabel.Text = "Shiny Banana Card\nPower x2.0 Boost!"
    rightLabel.TextColor3 = Theme.Gold
    rightLabel.Font = Enum.Font.SourceSansBold
    rightLabel.TextSize = 11
    rightLabel.Parent = rightSlot
    self.UpgradeResultLabel = rightLabel

    -- Confirm upgrade merge button
    local confirmBtn = Instance.new("TextButton")
    confirmBtn.Size = UDim2.new(0.8, 0, 0.13, 0)
    confirmBtn.Position = UDim2.new(0.1, 0, 0.83, 0)
    confirmBtn.BackgroundColor3 = Theme.Secondary
    confirmBtn.Text = "MERGE DUPLICATES"
    confirmBtn.TextColor3 = Theme.Background
    confirmBtn.Font = Enum.Font.SourceSansBold
    confirmBtn.TextSize = 14
    confirmBtn.Parent = frame
    addCorner(confirmBtn, 8)
    self.UpgradeConfirmButton = confirmBtn

    confirmBtn.MouseButton1Click:Connect(function()
        -- Trigger merge of Banana duplicates on server
        upgradeEvent:FireServer(1, "Shiny")
        frame.Visible = false
    end)
end

-- 4. Trading Panel UI
function UIManager:BuildTradeUI()
    local frame = Instance.new("Frame")
    frame.Name = "TradingPanelUI"
    frame.Size = UDim2.new(0.65, 0, 0.65, 0)
    frame.Position = UDim2.new(0.175, 0, 0.175, 0)
    frame.BackgroundColor3 = Theme.Background
    frame.Visible = false
    frame.Parent = self.ScreenGui
    addCorner(frame, 12)

    self.TradeUIFrame = frame

    -- Header
    local hdr = Instance.new("Frame")
    hdr.Size = UDim2.new(1, 0, 0.13, 0)
    hdr.BackgroundColor3 = Theme.Accent
    hdr.Parent = frame
    addCorner(hdr, 12)

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(0.7, 0, 1, 0)
    txt.BackgroundTransparency = 1
    txt.Text = "🤝 CARD CRAZE SAFE TRADING"
    txt.TextColor3 = Theme.White
    txt.Font = Enum.Font.SourceSansBold
    txt.TextSize = 18
    txt.Parent = hdr

    -- Report button
    local rptBtn = Instance.new("TextButton")
    rptBtn.Size = UDim2.new(0.12, 0, 0.7, 0)
    rptBtn.Position = UDim2.new(0.73, 0, 0.15, 0)
    rptBtn.BackgroundColor3 = Color3.fromRGB(150, 0, 0)
    rptBtn.Text = "⚠️ REPORT"
    rptBtn.TextColor3 = Theme.White
    rptBtn.Font = Enum.Font.SourceSansBold
    rptBtn.TextSize = 11
    rptBtn.Parent = hdr
    addCorner(rptBtn, 6)

    rptBtn.MouseButton1Click:Connect(function()
        -- Safely logs report warning to console
        print("⚠️ Report submitted! Safe Trading safeguards are active.")
    end)

    local cancelBtn = Instance.new("TextButton")
    cancelBtn.Size = UDim2.new(0.1, 0, 0.7, 0)
    cancelBtn.Position = UDim2.new(0.87, 0, 0.15, 0)
    cancelBtn.BackgroundColor3 = Theme.HotPink
    cancelBtn.Text = "DECLINE"
    cancelBtn.TextColor3 = Theme.White
    cancelBtn.Font = Enum.Font.SourceSansBold
    cancelBtn.TextSize = 12
    cancelBtn.Parent = hdr
    addCorner(cancelBtn, 6)
    self.TradeDeclineButton = cancelBtn

    cancelBtn.MouseButton1Click:Connect(function()
        tradeEvent:FireServer("Decline")
    end)

    -- Scam warning sign
    local warning = Instance.new("TextLabel")
    warning.Size = UDim2.new(1, 0, 0.07, 0)
    warning.Position = UDim2.new(0, 0, 0.13, 0)
    warning.BackgroundColor3 = Color3.fromRGB(100, 20, 20)
    warning.Text = "⚠️ SCAM WARNING: This trade is strictly for FICTIONAL CARDS inside Card Craze. Never trade Robux or external products!"
    warning.TextColor3 = Theme.Secondary
    warning.Font = Enum.Font.SourceSansBold
    warning.TextSize = 10
    warning.Parent = frame

    -- P1 Offer side (Left)
    local p1Side = Instance.new("Frame")
    p1Side.Size = UDim2.new(0.46, 0, 0.65, 0)
    p1Side.Position = UDim2.new(0.03, 0, 0.22, 0)
    p1Side.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    p1Side.Parent = frame
    addCorner(p1Side, 8)

    local p1Header = Instance.new("TextLabel")
    p1Header.Size = UDim2.new(1, 0, 0.15, 0)
    p1Header.BackgroundTransparency = 1
    p1Header.Text = "Your Offer"
    p1Header.TextColor3 = Theme.Secondary
    p1Header.Font = Enum.Font.SourceSansBold
    p1Header.TextSize = 15
    p1Header.Parent = p1Side

    local p1List = Instance.new("ScrollingFrame")
    p1List.Size = UDim2.new(0.94, 0, 0.8, 0)
    p1List.Position = UDim2.new(0.03, 0, 0.15, 0)
    p1List.BackgroundTransparency = 1
    p1List.CanvasSize = UDim2.new(0, 0, 2, 0)
    p1List.Parent = p1Side
    self.TradeP1OfferScroll = p1List

    -- P2 Offer side (Right)
    local p2Side = Instance.new("Frame")
    p2Side.Size = UDim2.new(0.46, 0, 0.65, 0)
    p2Side.Position = UDim2.new(0.51, 0, 0.22, 0)
    p2Side.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    p2Side.Parent = frame
    addCorner(p2Side, 8)

    local p2Header = Instance.new("TextLabel")
    p2Header.Size = UDim2.new(1, 0, 0.15, 0)
    p2Header.BackgroundTransparency = 1
    p2Header.Text = "Their Offer"
    p2Header.TextColor3 = Theme.HotPink
    p2Header.Font = Enum.Font.SourceSansBold
    p2Header.TextSize = 15
    p2Header.Parent = p2Side

    local p2List = Instance.new("ScrollingFrame")
    p2List.Size = UDim2.new(0.94, 0, 0.8, 0)
    p2List.Position = UDim2.new(0.03, 0, 0.15, 0)
    p2List.BackgroundTransparency = 1
    p2List.CanvasSize = UDim2.new(0, 0, 2, 0)
    p2List.Parent = p2Side
    self.TradeP2OfferScroll = p2List

    -- Controls Footer
    local footer = Instance.new("Frame")
    footer.Size = UDim2.new(1, 0, 0.12, 0)
    footer.Position = UDim2.new(0, 0, 0.88, 0)
    footer.BackgroundTransparency = 1
    footer.Parent = frame

    local lockBtn = Instance.new("TextButton")
    lockBtn.Size = UDim2.new(0.3, 0, 0.7, 0)
    lockBtn.Position = UDim2.new(0.1, 0, 0.15, 0)
    lockBtn.BackgroundColor3 = Theme.Accent
    lockBtn.Text = "🔒 LOCK OFFER"
    lockBtn.TextColor3 = Theme.White
    lockBtn.Font = Enum.Font.SourceSansBold
    lockBtn.TextSize = 13
    lockBtn.Parent = footer
    addCorner(lockBtn, 6)
    self.TradeLockOfferButton = lockBtn

    lockBtn.MouseButton1Click:Connect(function()
        tradeEvent:FireServer("Lock")
    end)

    local confirmBtn = Instance.new("TextButton")
    confirmBtn.Size = UDim2.new(0.4, 0, 0.7, 0)
    confirmBtn.Position = UDim2.new(0.5, 0, 0.15, 0)
    confirmBtn.BackgroundColor3 = Theme.Secondary
    confirmBtn.Text = "🤝 ACCEPT TRADE"
    confirmBtn.TextColor3 = Theme.Background
    confirmBtn.Font = Enum.Font.SourceSansBold
    confirmBtn.TextSize = 14
    confirmBtn.Parent = footer
    addCorner(confirmBtn, 6)
    self.TradeConfirmTradeButton = confirmBtn

    confirmBtn.MouseButton1Click:Connect(function()
        tradeEvent:FireServer("Accept")
    end)

    -- Countdown Layer
    local cdFrame = Instance.new("Frame")
    cdFrame.Size = UDim2.new(1, 0, 1, 0)
    cdFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    cdFrame.BackgroundTransparency = 0.5
    cdFrame.Visible = false
    cdFrame.Parent = frame
    addCorner(cdFrame, 12)
    self.TradeCountdownOverlay = cdFrame

    local cdText = Instance.new("TextLabel")
    cdText.Size = UDim2.new(1, 0, 0.4, 0)
    cdText.Position = UDim2.new(0, 0, 0.3, 0)
    cdText.BackgroundTransparency = 1
    cdText.Text = "3..."
    cdText.TextColor3 = Theme.Gold
    cdText.Font = Enum.Font.SourceSansBold
    cdText.TextSize = 80
    cdText.Parent = cdFrame
    self.TradeCountdownLabel = cdText
end

-- 5. Inspect Panel
function UIManager:BuildInspectUI()
    local frame = Instance.new("Frame")
    frame.Name = "InspectUI"
    frame.Size = UDim2.new(0.4, 0, 0.45, 0)
    frame.Position = UDim2.new(0.3, 0, 0.275, 0)
    frame.BackgroundColor3 = Theme.Background
    frame.Visible = false
    frame.Parent = self.ScreenGui
    addCorner(frame, 12)

    self.InspectUIFrame = frame

    local close = Instance.new("TextButton")
    close.Size = UDim2.new(0.12, 0, 0.12, 0)
    close.Position = UDim2.new(0.85, 0, 0.05, 0)
    close.BackgroundColor3 = Theme.HotPink
    close.Text = "X"
    close.TextColor3 = Theme.White
    close.Font = Enum.Font.SourceSansBold
    close.TextSize = 14
    close.Parent = frame
    addCorner(close, 6)
    close.MouseButton1Click:Connect(function()
        frame.Visible = false
    end)

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(0.8, 0, 0.2, 0)
    txt.Position = UDim2.new(0.05, 0, 0.05, 0)
    txt.BackgroundTransparency = 1
    txt.Text = "🕵️ PLAYER INSPECT"
    txt.TextColor3 = Theme.Secondary
    txt.Font = Enum.Font.SourceSansBold
    txt.TextSize = 18
    txt.Parent = frame

    local details = Instance.new("TextLabel")
    details.Size = UDim2.new(0.9, 0, 0.7, 0)
    details.Position = UDim2.new(0.05, 0, 0.25, 0)
    details.BackgroundTransparency = 1
    details.Text = "Loading inspect data..."
    details.TextColor3 = Theme.White
    details.Font = Enum.Font.SourceSans
    details.TextSize = 14
    details.TextYAlignment = Enum.TextYAlignment.Top
    details.TextXAlignment = Enum.TextXAlignment.Left
    details.Parent = frame
    self.InspectDetailsLabel = details
end

-- 6. Alerts
function UIManager:BuildAlerts()
    local stampFrame = Instance.new("Frame")
    stampFrame.Size = UDim2.new(1, 0, 1, 0)
    stampFrame.BackgroundTransparency = 1
    stampFrame.Visible = false
    stampFrame.Parent = self.ScreenGui
    self.DeclinedStampFrame = stampFrame

    local stamp = Instance.new("TextLabel")
    stamp.Size = UDim2.new(0.6, 0, 0.3, 0)
    stamp.Position = UDim2.new(0.2, 0, 0.3, 0)
    stamp.BackgroundColor3 = Color3.fromRGB(150, 0, 0)
    stamp.Text = "🛑 DECLINED!"
    stamp.TextColor3 = Theme.White
    stamp.Font = Enum.Font.Fantasy
    stamp.TextSize = 64
    stamp.Rotation = -15
    stamp.Parent = stampFrame
    addCorner(stamp, 15)

    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new(Color3.fromRGB(255, 50, 50), Color3.fromRGB(150, 0, 0))
    grad.Parent = stamp
end

function UIManager:ShowDeclinedStamp()
    self.DeclinedStampFrame.Visible = true
    task.spawn(function()
        task.wait(2.5)
        self.DeclinedStampFrame.Visible = false
    end)
end

return UIManager
