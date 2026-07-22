-- TutorialAndBillboardManager.lua
-- Coordinates the quick, interactive 2-minute introductory tutorial using guided arrows
-- and NPC dialogue, and implements the floating over-head displays representing active player titles
-- and equipped cards.

local TutorialAndBillboardManager = {}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local localPlayer = Players.LocalPlayer

-- Create over-head display billboard above any character
function TutorialAndBillboardManager:CreateOverHeadDisplay(character, playerName, title, equippedCardName, cardRarity)
    local head = character:WaitForChild("Head", 5)
    if not head then return end

    local existing = head:FindFirstChild("OverHeadDisplay")
    if existing then existing:Destroy() end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "OverHeadDisplay"
    billboard.Size = UDim2.new(0, 220, 0, 75)
    billboard.AlwaysOnTop = true
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.Parent = head

    -- List layout to stack elements neatly
    local list = Instance.new("UIListLayout")
    list.HorizontalAlignment = Enum.HorizontalAlignment.Center
    list.VerticalAlignment = Enum.VerticalAlignment.Center
    list.Padding = UDim.new(0.04, 0)
    list.Parent = billboard

    -- 1. Active Title
    local titleLabel = Instance.new("TextLabel")
    titleLabel.Size = UDim2.new(1, 0, 0.25, 0)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = "[" .. (title or "Card Rookie") .. "]"
    titleLabel.TextColor3 = Color3.fromRGB(255, 200, 50) -- Yellow Accent
    titleLabel.Font = Enum.Font.SourceSansBold
    titleLabel.TextSize = 12
    titleLabel.Parent = billboard

    -- 2. Player Name
    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, 0, 0.35, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = playerName
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextSize = 14
    nameLabel.Parent = billboard

    -- 3. Floating Wallet Icon & Equipped Card name
    local cardLabel = Instance.new("TextLabel")
    cardLabel.Size = UDim2.new(1, 0, 0.3, 0)
    cardLabel.BackgroundTransparency = 1
    cardLabel.Text = "👛 [⚡ " .. (equippedCardName or "No Card Equipped") .. "]"

    -- Highlight color by rarity
    local rarityColors = {
        Common = Color3.fromRGB(180, 180, 180),
        Uncommon = Color3.fromRGB(50, 220, 50),
        Rare = Color3.fromRGB(50, 150, 255),
        Epic = Color3.fromRGB(180, 50, 255),
        Legendary = Color3.fromRGB(255, 180, 0),
        Mythic = Color3.fromRGB(255, 50, 100),
        Secret = Color3.fromRGB(255, 215, 0)
    }
    cardLabel.TextColor3 = rarityColors[cardRarity] or Color3.fromRGB(0, 255, 200)
    cardLabel.Font = Enum.Font.SourceSansItalic
    cardLabel.TextSize = 11
    cardLabel.Parent = billboard
end

-- Guided introductory Tutorial state
TutorialAndBillboardManager.TutorialStep = 0
TutorialAndBillboardManager.TutorialArrow = nil

-- Shows a large glowing guide arrow pointing to a physical target position
function TutorialAndBillboardManager:ShowGuideArrow(targetPosition)
    self:ClearGuideArrow()

    local arrow = Instance.new("Part")
    arrow.Name = "TutorialGuideArrow"
    arrow.Size = Vector3.new(2, 4, 2)
    arrow.Color = Color3.fromRGB(255, 215, 0)
    arrow.Material = Enum.Material.Neon
    arrow.Anchored = true
    arrow.CanCollide = false
    arrow.Position = targetPosition + Vector3.new(0, 6, 0)
    arrow.Parent = workspace

    local mesh = Instance.new("SpecialMesh")
    mesh.MeshType = Enum.MeshType.Pyramid
    mesh.Scale = Vector3.new(1, 1, 1)
    mesh.Parent = arrow

    -- Spin and bounce animation
    task.spawn(function()
        local t = 0
        while arrow and arrow.Parent do
            task.wait(0.03)
            t = t + 0.1
            arrow.Orientation = Vector3.new(0, t * 20, 180) -- Facing downward, spinning
            arrow.Position = targetPosition + Vector3.new(0, 6 + math.sin(t) * 1.5, 0)
        end
    end)

    self.TutorialArrow = arrow
end

function TutorialAndBillboardManager:ClearGuideArrow()
    if self.TutorialArrow then
        pcall(function() self.TutorialArrow:Destroy() end)
        self.TutorialArrow = nil
    end
end

-- Advances tutorial state sequence
function TutorialAndBillboardManager:AdvanceTutorial(player, stepNumber)
    self.TutorialStep = stepNumber

    local mapFolder = workspace:FindFirstChild("CardCrazeMap")
    local screenGui = player:WaitForChild("PlayerGui"):FindFirstChild("CardCrazeUI")
    local hud = screenGui and screenGui:FindFirstChild("MainHUD")

    -- Dialogue pop-up notification
    local function showNotification(text)
        if screenGui then
            local bubble = screenGui:FindFirstChild("TutorialDialogueBubble")
            if bubble then bubble:Destroy() end

            bubble = Instance.new("Frame")
            bubble.Name = "TutorialDialogueBubble"
            bubble.Size = UDim2.new(0.5, 0, 0.15, 0)
            bubble.Position = UDim2.new(0.25, 0, 0.05, 0)
            bubble.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
            bubble.Parent = screenGui

            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(0, 10)
            corner.Parent = bubble

            local grad = Instance.new("UIGradient")
            grad.Color = ColorSequence.new(Color3.fromRGB(50, 150, 250), Color3.fromRGB(30, 30, 45))
            grad.Parent = bubble

            local tLabel = Instance.new("TextLabel")
            tLabel.Size = UDim2.new(0.9, 0, 0.8, 0)
            tLabel.Position = UDim2.new(0.05, 0, 0.1, 0)
            tLabel.BackgroundTransparency = 1
            tLabel.Text = "🌟 " .. text
            tLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            tLabel.Font = Enum.Font.SourceSansBold
            tLabel.TextSize = 14
            tLabel.TextWrapped = true
            tLabel.Parent = bubble
        end
    end

    if stepNumber == 1 then
        showNotification("Welcome to Card Craze! Carter just gave you a Banana Bank Card! Let's find your first hidden card in Card Street. Follow the Arrow!")
        -- Arrow points to Alley Spot 1
        local spot = mapFolder and mapFolder:FindFirstChild("HiddenCards") and mapFolder.HiddenCards:FindFirstChild("CardSpot_1")
        if spot then
            self:ShowGuideArrow(spot.Position)
        end

    elseif stepNumber == 2 then
        showNotification("Awesome find! You picked up a hidden card! Now let's head to the Swipe Station to earn Reward Points!")
        -- Arrow points to Swipe Terminal 1
        local term = mapFolder and mapFolder:FindFirstChild("SwipeTerminals") and mapFolder.SwipeTerminals:FindFirstChild("Terminal_1")
        local reader = term and term:FindFirstChild("SwipeReader")
        if reader then
            self:ShowGuideArrow(reader.Position)
        end

    elseif stepNumber == 3 then
        showNotification("You swiped your card! Points earned! Press '🎒 MY COLLECTION' to view your inventory.")
        self:ClearGuideArrow()

    elseif stepNumber == 4 then
        showNotification("This is your card wallet! Click on a card and press 'EQUIP' to prepare it for your next swipe!")

    elseif stepNumber == 5 then
        showNotification("Excellent! You've learned the basics. Try visiting the Upgrade Garage to merge duplicates, or the Trading Plaza to trade safely! Have fun!")
        task.spawn(function()
            task.wait(6)
            if screenGui then
                local bubble = screenGui:FindFirstChild("TutorialDialogueBubble")
                if bubble then bubble:Destroy() end
            end
        end)
    end
end

return TutorialAndBillboardManager
