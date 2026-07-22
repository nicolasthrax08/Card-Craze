-- WorldGenerator.lua
-- Programmatically builds the compact, polished Roblox map "Card Craze" using colorful parts,
-- Neon materials, interactive ProximityPrompts, and distinct themed areas.

local WorldGenerator = {}

local GameConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Source"):WaitForChild("GameConfig"))

-- Create a helper function to create styled parts
local function createPart(parent, name, size, position, color, material, anchored, canCollide)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Position = position
    part.Color = color or Color3.fromRGB(163, 162, 165)
    part.Material = material or Enum.Material.Plastic
    part.Anchored = (anchored == nil) and true or anchored
    part.CanCollide = (canCollide == nil) and true or canCollide
    part.Parent = parent
    return part
end

function WorldGenerator:BuildWorld()
    local mapFolder = workspace:FindFirstChild("CardCrazeMap")
    if mapFolder then mapFolder:Destroy() end

    mapFolder = Instance.new("Folder")
    mapFolder.Name = "CardCrazeMap"
    mapFolder.Parent = workspace

    -- 1. Baseplate & Sky
    local base = createPart(mapFolder, "Baseplate", Vector3.new(400, 4, 400), Vector3.new(0, -2, 0), Color3.fromRGB(34, 139, 34), Enum.Material.Grass)

    -- Bright Cartoon Sky Colors
    local lighting = game:GetService("Lighting")
    lighting.Ambient = Color3.fromRGB(240, 240, 255)
    lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 200)
    lighting.Brightness = 2.5
    lighting.ClockTime = 14

    -- Outer border colorful cartoon mountains/walls
    local borderWallColor = Color3.fromRGB(230, 210, 250)
    createPart(mapFolder, "WallN", Vector3.new(400, 40, 10), Vector3.new(0, 18, 200), borderWallColor, Enum.Material.SmoothPlastic)
    createPart(mapFolder, "WallS", Vector3.new(400, 40, 10), Vector3.new(0, 18, -200), borderWallColor, Enum.Material.SmoothPlastic)
    createPart(mapFolder, "WallE", Vector3.new(10, 40, 400), Vector3.new(200, 18, 0), borderWallColor, Enum.Material.SmoothPlastic)
    createPart(mapFolder, "WallW", Vector3.new(10, 40, 400), Vector3.new(-200, 18, 0), borderWallColor, Enum.Material.SmoothPlastic)

    -- 2. SPAWN PLAZA (Center Area)
    -- Bright yellow/blue tiles
    local spawnPlazaCenter = Vector3.new(0, 0.1, 0)
    local spawnPlazaFloor = createPart(mapFolder, "SpawnPlazaFloor", Vector3.new(80, 1, 80), spawnPlazaCenter, Color3.fromRGB(50, 150, 250), Enum.Material.SmoothPlastic)

    -- Tutorial Starter NPC
    local tutorialNPC = createPart(mapFolder, "TutorialNPC", Vector3.new(4, 6, 4), Vector3.new(10, 3, 10), Color3.fromRGB(255, 215, 0), Enum.Material.Neon)
    local npcBillboard = Instance.new("BillboardGui")
    npcBillboard.Size = UDim2.new(0, 200, 0, 50)
    npcBillboard.AlwaysOnTop = true
    npcBillboard.StudsOffset = Vector3.new(0, 4, 0)
    npcBillboard.Parent = tutorialNPC

    local npcText = Instance.new("TextLabel")
    npcText.Size = UDim2.new(1, 0, 1, 0)
    npcText.BackgroundTransparency = 1
    npcText.Text = "🌟 CARTER [Tutorial NPC]\nClick or Swipe here!"
    npcText.TextColor3 = Color3.fromRGB(255, 255, 255)
    npcText.Font = Enum.Font.Goblin
    npcText.TextSize = 14
    npcText.Parent = npcBillboard

    local npcPrompt = Instance.new("ProximityPrompt")
    npcPrompt.ObjectText = "Talk to Carter"
    npcPrompt.ActionText = "Start Tutorial"
    npcPrompt.HoldDuration = 0.5
    npcPrompt.Parent = tutorialNPC

    -- Collection Board & Daily Reward Stand
    local dailyBoard = createPart(mapFolder, "DailyRewardStand", Vector3.new(12, 12, 2), Vector3.new(-20, 6, 15), Color3.fromRGB(255, 100, 200), Enum.Material.SmoothPlastic)
    local dailyBillboard = Instance.new("BillboardGui")
    dailyBillboard.Size = UDim2.new(0, 300, 0, 100)
    dailyBillboard.AlwaysOnTop = true
    dailyBillboard.StudsOffset = Vector3.new(0, 8, 0)
    dailyBillboard.Parent = dailyBoard

    local dailyText = Instance.new("TextLabel")
    dailyText.Size = UDim2.new(1, 0, 1, 0)
    dailyText.BackgroundTransparency = 1
    dailyText.Text = "🎁 DAILY REWARD BOARD 🎁\nClick to claim your streak!"
    dailyText.TextColor3 = Color3.fromRGB(255, 255, 50)
    dailyText.Font = Enum.Font.SpecialElite
    dailyText.TextSize = 18
    dailyText.Parent = dailyBillboard

    local dailyPrompt = Instance.new("ProximityPrompt")
    dailyPrompt.ObjectText = "Daily Rewards"
    dailyPrompt.ActionText = "Claim Day Rewards"
    dailyPrompt.HoldDuration = 1.0
    dailyPrompt.Parent = dailyBoard


    -- 3. CARD STREET (Shops and Hidden Card Alleys)
    -- Dark purple road leading from Spawn
    local cardStreetFloor = createPart(mapFolder, "CardStreetFloor", Vector3.new(40, 0.8, 120), Vector3.new(0, 0, -100), Color3.fromRGB(100, 50, 150), Enum.Material.Concrete)

    -- Colorful shop buildings on sides of Card Street
    local shop1 = createPart(mapFolder, "CardPackShop", Vector3.new(30, 25, 30), Vector3.new(-40, 12, -80), Color3.fromRGB(255, 200, 50), Enum.Material.SmoothPlastic)
    local shop1Sign = createPart(mapFolder, "CardPackShopSign", Vector3.new(20, 5, 2), Vector3.new(-40, 26, -65), Color3.fromRGB(255, 255, 255), Enum.Material.Neon)
    local shop1Label = Instance.new("BillboardGui")
    shop1Label.Size = UDim2.new(0, 200, 0, 50)
    shop1Label.AlwaysOnTop = true
    shop1Label.StudsOffset = Vector3.new(0, 1, 0)
    shop1Label.Parent = shop1Sign
    local sText = Instance.new("TextLabel")
    sText.Size = UDim2.new(1,0,1,0)
    sText.BackgroundTransparency = 1
    sText.Text = "💳 CARD PACKS 💳"
    sText.TextColor3 = Color3.fromRGB(0,0,0)
    sText.Font = Enum.Font.SourceSansBold
    sText.TextSize = 24
    sText.Parent = shop1Label

    local shop2 = createPart(mapFolder, "MemeAlleyShop", Vector3.new(30, 25, 30), Vector3.new(40, 12, -80), Color3.fromRGB(255, 50, 100), Enum.Material.SmoothPlastic)

    -- Alleys with Hidden Card Locations
    local hiddenCardFolder = Instance.new("Folder")
    hiddenCardFolder.Name = "HiddenCards"
    hiddenCardFolder.Parent = mapFolder

    -- Programmatically spawn 5 initial hidden card spots (we will respawn cards here)
    local spots = {
        Vector3.new(-45, 1, -110),
        Vector3.new(45, 1, -110),
        Vector3.new(-45, 1, -50),
        Vector3.new(45, 1, -50),
        Vector3.new(0, 1, -150)
    }
    for i, spot in ipairs(spots) do
        local spotPart = createPart(hiddenCardFolder, "CardSpot_" .. i, Vector3.new(4, 0.2, 4), spot, Color3.fromRGB(255, 255, 255), Enum.Material.Glass)
        spotPart.CanCollide = false
        -- We will place the actual collectible cards above these spots in our pickup service
    end


    -- 4. SWIPE STATION (Interactive terminals)
    -- Pink platform east of Spawn
    local swipeStationFloor = createPart(mapFolder, "SwipeStationFloor", Vector3.new(70, 0.8, 50), Vector3.new(80, 0, 0), Color3.fromRGB(255, 50, 150), Enum.Material.SmoothPlastic)

    local terminalFolder = Instance.new("Folder")
    terminalFolder.Name = "SwipeTerminals"
    terminalFolder.Parent = mapFolder

    -- 3 Swipe Terminals
    local terminalPositions = {
        Vector3.new(65, 3, 15),
        Vector3.new(80, 3, 0),
        Vector3.new(95, 3, -15)
    }
    for i, pos in ipairs(terminalPositions) do
        local termModel = Instance.new("Model")
        termModel.Name = "Terminal_" .. i
        termModel.Parent = terminalFolder

        -- Physical terminal post
        local post = createPart(termModel, "Post", Vector3.new(3, 5, 3), pos, Color3.fromRGB(50, 50, 50), Enum.Material.Metal)
        -- Swipe reader top (neon green when ready, flashing when processing)
        local top = createPart(termModel, "SwipeReader", Vector3.new(4, 1.5, 4), pos + Vector3.new(0, 3, 0), Color3.fromRGB(0, 255, 0), Enum.Material.Neon)
        top.Name = "SwipeReader"

        local prompt = Instance.new("ProximityPrompt")
        prompt.ObjectText = "Reward Terminal " .. i
        prompt.ActionText = "Swipe Equipped Card"
        prompt.HoldDuration = 0.3
        prompt.Parent = top

        -- Terminal visual display
        local display = Instance.new("BillboardGui")
        display.Size = UDim2.new(0, 150, 0, 40)
        display.AlwaysOnTop = true
        display.StudsOffset = Vector3.new(0, 2, 0)
        display.Parent = top

        local dText = Instance.new("TextLabel")
        dText.Size = UDim2.new(1,0,1,0)
        dText.BackgroundTransparency = 1
        dText.Text = "READY TO SWIPE"
        dText.TextColor3 = Color3.fromRGB(0, 255, 0)
        dText.Font = Enum.Font.Arcade
        dText.TextSize = 12
        dText.Parent = display
        dText.Name = "DisplayText"
    end


    -- 5. UPGRADE GARAGE (Combining duplicates)
    -- Neon purple platform west of spawn
    local upgradeGarageFloor = createPart(mapFolder, "UpgradeGarageFloor", Vector3.new(60, 0.8, 60), Vector3.new(-80, 0, 0), Color3.fromRGB(150, 50, 255), Enum.Material.SmoothPlastic)

    local garageBuilding = createPart(mapFolder, "UpgradeBuilding", Vector3.new(40, 25, 40), Vector3.new(-90, 12, 0), Color3.fromRGB(50, 50, 70), Enum.Material.CorrugatedMetal)

    -- Interaction Upgrade machine
    local upgradeMachine = createPart(mapFolder, "UpgradeMachine", Vector3.new(6, 8, 6), Vector3.new(-75, 4, 0), Color3.fromRGB(0, 200, 255), Enum.Material.Neon)
    local machineLabel = Instance.new("BillboardGui")
    machineLabel.Size = UDim2.new(0, 200, 0, 50)
    machineLabel.AlwaysOnTop = true
    machineLabel.StudsOffset = Vector3.new(0, 5, 0)
    machineLabel.Parent = upgradeMachine

    local mText = Instance.new("TextLabel")
    mText.Size = UDim2.new(1,0,1,0)
    mText.BackgroundTransparency = 1
    mText.Text = "✨ UPGRADE MACHINE ✨\nCombine Duplicate Cards"
    mText.TextColor3 = Color3.fromRGB(0, 255, 255)
    mText.Font = Enum.Font.Fantasy
    mText.TextSize = 14
    mText.Parent = machineLabel

    local machinePrompt = Instance.new("ProximityPrompt")
    machinePrompt.ObjectText = "Upgrade Machine"
    machinePrompt.ActionText = "Open Upgrade Menu"
    machinePrompt.HoldDuration = 0.2
    machinePrompt.Parent = upgradeMachine


    -- 6. TRADING PLAZA (Safe player to player trading)
    -- Light blue square south of spawn
    local tradingPlazaFloor = createPart(mapFolder, "TradingPlazaFloor", Vector3.new(70, 0.8, 70), Vector3.new(0, 0, 80), Color3.fromRGB(0, 200, 200), Enum.Material.SmoothPlastic)

    local tradingPadsFolder = Instance.new("Folder")
    tradingPadsFolder.Name = "TradingPads"
    tradingPadsFolder.Parent = mapFolder

    -- Create 4 circular neon trade request pads
    local padPositions = {
        Vector3.new(-15, 0.2, 80),
        Vector3.new(15, 0.2, 80),
        Vector3.new(0, 0.2, 65),
        Vector3.new(0, 0.2, 95)
    }
    for i, pos in ipairs(padPositions) do
        local pad = createPart(tradingPadsFolder, "TradePad_" .. i, Vector3.new(8, 0.4, 8), pos, Color3.fromRGB(0, 255, 255), Enum.Material.Neon)
        pad.Name = "TradePad"

        -- Make circular
        local mesh = Instance.new("CylinderMesh")
        mesh.Parent = pad

        local prompt = Instance.new("ProximityPrompt")
        prompt.ObjectText = "Trading Pad " .. i
        prompt.ActionText = "Stand on pad to request Trade"
        prompt.HoldDuration = 0.5
        prompt.Parent = pad
    end


    -- 7. CREDIT MANSIONS (Personal showcase plots)
    -- Let's define 4 mansion plot quadrants on the map corners
    local plotsFolder = Instance.new("Folder")
    plotsFolder.Name = "MansionPlots"
    plotsFolder.Parent = mapFolder

    local plotCoordinates = {
        { Name = "Plot_1", Center = Vector3.new(-140, 0, -140), Color = Color3.fromRGB(240, 240, 240) },
        { Name = "Plot_2", Center = Vector3.new(140, 0, -140), Color = Color3.fromRGB(240, 240, 240) },
        { Name = "Plot_3", Center = Vector3.new(-140, 0, 140), Color = Color3.fromRGB(240, 240, 240) },
        { Name = "Plot_4", Center = Vector3.new(140, 0, 140), Color = Color3.fromRGB(240, 240, 240) }
    }

    for _, p in ipairs(plotCoordinates) do
        local plotModel = Instance.new("Model")
        plotModel.Name = p.Name
        plotModel.Parent = plotsFolder

        -- Plot floor boundary
        local floor = createPart(plotModel, "Floor", Vector3.new(80, 0.8, 80), p.Center, p.Color, Enum.Material.WoodPlanks)
        floor.Name = "PlotFloor"

        -- Simple initial Mansion structure outline (pillars & roof skeleton)
        local baseCenter = p.Center
        createPart(plotModel, "Pillar1", Vector3.new(4, 25, 4), baseCenter + Vector3.new(-38, 12, -38), Color3.fromRGB(150, 150, 150), Enum.Material.Marble)
        createPart(plotModel, "Pillar2", Vector3.new(4, 25, 4), baseCenter + Vector3.new(38, 12, -38), Color3.fromRGB(150, 150, 150), Enum.Material.Marble)
        createPart(plotModel, "Pillar3", Vector3.new(4, 25, 4), baseCenter + Vector3.new(-38, 12, 38), Color3.fromRGB(150, 150, 150), Enum.Material.Marble)
        createPart(plotModel, "Pillar4", Vector3.new(4, 25, 4), baseCenter + Vector3.new(38, 12, 38), Color3.fromRGB(150, 150, 150), Enum.Material.Marble)

        -- Roof
        local roof = createPart(plotModel, "Roof", Vector3.new(82, 3, 82), baseCenter + Vector3.new(0, 24, 0), Color3.fromRGB(50, 50, 100), Enum.Material.SmoothPlastic)

        -- Plot Claim Sign
        local sign = createPart(plotModel, "ClaimSign", Vector3.new(8, 6, 1), baseCenter + Vector3.new(0, 3, -36), Color3.fromRGB(200, 100, 50), Enum.Material.Wood)
        local signLabel = Instance.new("BillboardGui")
        signLabel.Size = UDim2.new(0, 150, 0, 40)
        signLabel.AlwaysOnTop = true
        signLabel.StudsOffset = Vector3.new(0, 4, 0)
        signLabel.Parent = sign

        local sTxt = Instance.new("TextLabel")
        sTxt.Size = UDim2.new(1,0,1,0)
        sTxt.BackgroundTransparency = 1
        sTxt.Text = "🏠 UNCLAIMED MANSION 🏠"
        sTxt.TextColor3 = Color3.fromRGB(255, 255, 255)
        sTxt.Font = Enum.Font.SourceSansBold
        sTxt.TextSize = 12
        sTxt.Parent = signLabel
        sTxt.Name = "StatusText"

        local claimPrompt = Instance.new("ProximityPrompt")
        claimPrompt.ObjectText = "Mansion Plot"
        claimPrompt.ActionText = "Claim Credit Mansion"
        claimPrompt.HoldDuration = 0.5
        claimPrompt.Parent = sign

        -- Showcase Display Anchors inside the plot for showing off cards
        local anchorFolder = Instance.new("Folder")
        anchorFolder.Name = "DecorationAnchors"
        anchorFolder.Parent = plotModel

        -- Create 3 predefined decorative display pedestal spots
        local localSpots = {
            { Name = "Pedestal_Left", Rel = Vector3.new(-20, 0.5, -10) },
            { Name = "Pedestal_Center", Rel = Vector3.new(0, 0.5, 10) },
            { Name = "Pedestal_Right", Rel = Vector3.new(20, 0.5, -10) }
        }
        for _, ls in ipairs(localSpots) do
            local spotPart = createPart(anchorFolder, ls.Name, Vector3.new(4, 1, 4), baseCenter + ls.Rel, Color3.fromRGB(100, 100, 100), Enum.Material.Concrete)
            spotPart.CanCollide = false
            spotPart.Name = ls.Name
        end
    end


    -- 8. THE INFINITE VAULT (Locked Future Area)
    -- High north platform with futuristic door
    local vaultFloor = createPart(mapFolder, "InfiniteVaultFloor", Vector3.new(100, 0.8, 60), Vector3.new(0, 0, -170), Color3.fromRGB(40, 40, 50), Enum.Material.SmoothPlastic)

    local massiveDoor = createPart(mapFolder, "VaultDoor", Vector3.new(30, 35, 6), Vector3.new(0, 17, -195), Color3.fromRGB(80, 80, 90), Enum.Material.DiamondPlate)

    -- Glowing red/purple neon bars block the door
    local laser1 = createPart(mapFolder, "LaserBeam1", Vector3.new(1, 35, 1), Vector3.new(-10, 17, -192), Color3.fromRGB(255, 0, 100), Enum.Material.Neon)
    laser1.CanCollide = false
    local laser2 = createPart(mapFolder, "LaserBeam2", Vector3.new(1, 35, 1), Vector3.new(10, 17, -192), Color3.fromRGB(255, 0, 100), Enum.Material.Neon)
    laser2.CanCollide = false

    local lockDevice = createPart(mapFolder, "LockConsole", Vector3.new(4, 5, 2), Vector3.new(0, 2.5, -188), Color3.fromRGB(150, 0, 0), Enum.Material.Neon)
    local lockLabel = Instance.new("BillboardGui")
    lockLabel.Size = UDim2.new(0, 200, 0, 50)
    lockLabel.AlwaysOnTop = true
    lockLabel.StudsOffset = Vector3.new(0, 3, 0)
    lockLabel.Parent = lockDevice

    local lText = Instance.new("TextLabel")
    lText.Size = UDim2.new(1,0,1,0)
    lText.BackgroundTransparency = 1
    lText.Text = "🔒 THE INFINITE VAULT 🔒\n[LOCKED FUTURE AREA]"
    lText.TextColor3 = Color3.fromRGB(255, 50, 50)
    lText.Font = Enum.Font.Arcade
    lText.TextSize = 14
    lText.Parent = lockLabel

    local lockPrompt = Instance.new("ProximityPrompt")
    lockPrompt.ObjectText = "Infinite Vault Console"
    lockPrompt.ActionText = "Inspect Vault Lock"
    lockPrompt.HoldDuration = 0.5
    lockPrompt.Parent = lockDevice

    return mapFolder
end

return WorldGenerator
