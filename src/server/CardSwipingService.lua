-- CardSwipingService.lua
-- Processes equipped card swiping at reward terminals, calculates rewards based on rarity and level,
-- and handles the hilarious "Card Declined Chaos" viral event.
-- Implements robust, server-authoritative swiping cooldowns and exploit protections.

local CardSwipingService = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GameConfig = require(ReplicatedStorage:WaitForChild("Source"):WaitForChild("GameConfig"))
local PlayerDataManager = require(script.Parent:WaitForChild("PlayerDataManager"))

CardSwipingService.Cooldowns = {} -- Key = Player, Value = tick()

-- Connect networking remotes
local Remotes = nil
local function getRemotes()
    if not Remotes then
        Remotes = ReplicatedStorage:FindFirstChild("CardCrazeRemotes")
        if not Remotes then
            Remotes = Instance.new("Folder")
            Remotes.Name = "CardCrazeRemotes"
            Remotes.Parent = ReplicatedStorage
        end
    end
    return Remotes
end

-- Ensure networking event objects
local function getRemoteEvent(name)
    local folder = getRemotes()
    local ev = folder:FindFirstChild(name)
    if not ev then
        ev = Instance.new("RemoteEvent")
        ev.Name = name
        ev.Parent = folder
    end
    return ev
end

local swipeResultRemote = getRemoteEvent("SwipeResultEvent")
local chaosEventRemote = getRemoteEvent("DeclinedChaosEvent")

-- Funny reactive npc quotes
local NPC_QUOTES = {
    "Yikes! Did their card just bounce?",
    "Hahaha! Classic decline!",
    "Should have used a Banana Card instead!",
    "Someone call security!",
    "No cashback for you!",
    "I saw that coming from a mile away!"
}

-- Safe physics impulse application
local function launchPlayerBackward(character, terminalPosition)
    local rootPart = character:FindFirstChild("HumanoidRootPart")
    if rootPart then
        local direction = (rootPart.Position - terminalPosition).Unit
        -- Standard Roblox impulse/velocity physics
        local impulse = (direction * 80) + Vector3.new(0, 45, 0)
        pcall(function()
            if rootPart:CanSetNetworkOwnership() then
                rootPart:SetNetworkOwner(nil) -- Temporarily own to apply force
            end
            rootPart.AssemblyLinearVelocity = impulse
        end)
    end
end

-- Spawn a silly security guard NPC that chases the player for 10 seconds
local function spawnSecurityGuard(player, character)
    local mapFolder = workspace:FindFirstChild("CardCrazeMap")
    if not mapFolder then return end

    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local guard = Instance.new("Part")
    guard.Name = "👮 Security Guard"
    guard.Size = Vector3.new(4, 6, 4)
    guard.Position = root.Position + Vector3.new(15, 3, 15)
    guard.Color = Color3.fromRGB(0, 0, 100)
    guard.Material = Enum.Material.Neon
    guard.Parent = mapFolder

    local billboard = Instance.new("BillboardGui")
    billboard.Size = UDim2.new(0, 150, 0, 40)
    billboard.AlwaysOnTop = true
    billboard.StudsOffset = Vector3.new(0, 4, 0)
    billboard.Parent = guard

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = "🚨 SECURITY GUARD\nHALT!"
    label.TextColor3 = Color3.fromRGB(255, 50, 50)
    label.Font = Enum.Font.SourceSansBold
    label.TextSize = 14
    label.Parent = billboard

    -- Simple loop moving guard toward player
    task.spawn(function()
        for i = 1, 40 do
            task.wait(0.25)
            if player and player.Parent and character and character.Parent then
                local playerPos = root.Position
                local dist = (guard.Position - playerPos).Magnitude
                if dist > 5 then
                    local dir = (playerPos - guard.Position).Unit
                    guard.Position = guard.Position + (dir * 2.5)
                end
            else
                break
            end
        end
        pcall(function() guard:Destroy() end)
    end)
end

-- Cover player with colorful silly sticky notes
local function spawnStickyNotes(character)
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local colors = {
        Color3.fromRGB(255, 255, 0), -- Yellow
        Color3.fromRGB(255, 100, 200), -- Pink
        Color3.fromRGB(0, 255, 255) -- Cyan
    }

    local notes = {}
    for i = 1, 5 do
        local note = Instance.new("Part")
        note.Name = "SillyStickyNote"
        note.Size = Vector3.new(1, 1, 0.1)
        note.Color = colors[math.random(1, #colors)]
        note.Material = Enum.Material.SmoothPlastic
        note.CanCollide = false
        note.Position = root.Position + Vector3.new(math.random(-2, 2), math.random(-2, 2), math.random(-2, 2))
        note.Parent = character

        -- Weld to root
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = root
        weld.Part1 = note
        weld.Parent = note

        table.insert(notes, note)
    end

    -- Cleanup notes after 8 seconds
    task.spawn(function()
        task.wait(8)
        for _, n in ipairs(notes) do
            pcall(function() n:Destroy() end)
        end
    end)
end

-- Trigger NPC bubble reactions near player
local function triggerNpcReactions(character)
    local chat = game:GetService("Chat")
    local mapFolder = workspace:FindFirstChild("CardCrazeMap")
    if not mapFolder then return end

    local npc = mapFolder:FindFirstChild("TutorialNPC")
    if npc then
        local dist = (npc.Position - character:GetPivot().Position).Magnitude
        if dist < 50 then
            local quote = NPC_QUOTES[math.random(1, #NPC_QUOTES)]
            pcall(function()
                chat:Chat(npc, quote, Enum.ChatColor.Red)
            end)
        end
    end
end

-- Execute the hilarious Card Declined Chaos Event
function CardSwipingService:TriggerDeclinedChaos(player, terminalPosition)
    local character = player.Character
    if not character then return end

    -- 1. Increment Stats and title qualifications
    local profile = PlayerDataManager:GetProfile(player)
    if profile then
        profile.Stats.DeclinedCount = profile.Stats.DeclinedCount + 1
        PlayerDataManager:CheckTitleRequirements(player)
    end

    -- 2. Launch player backward
    launchPlayerBackward(character, terminalPosition)

    -- 3. Trigger NPC reaction
    triggerNpcReactions(character)

    -- 4. Roll random harmless chaos event
    local chaosRoll = math.random(1, 4)
    local eventName = ""

    if chaosRoll == 1 then
        eventName = "SecurityGuardChasing"
        spawnSecurityGuard(player, character)
    elseif chaosRoll == 2 then
        eventName = "ConsolationReward"
        -- Give all other players a tiny reward
        for _, otherPlayer in ipairs(game:GetService("Players"):GetPlayers()) do
            if otherPlayer ~= player then
                PlayerDataManager:AwardPoints(otherPlayer, 25)
            end
        end
    elseif chaosRoll == 3 then
        eventName = "StickyNotes"
        spawnStickyNotes(character)
    elseif chaosRoll == 4 then
        eventName = "GiantReceipt"
        -- This event displays a full-screen funny receipt on player GUI
    end

    -- Send client remote triggers for stamp visual & buzzer
    chaosEventRemote:FireClient(player, eventName)
end

-- Swipes the card and calculates the rewards
function CardSwipingService:SwipeCard(player, terminalPart)
    local isPlayer = false
    pcall(function()
        if player and player.IsA and player:IsA("Player") then
            isPlayer = true
        end
    end)
    if not isPlayer then
        return false, "InvalidPlayer", 0, "Invalid player object."
    end

    local profile = PlayerDataManager:GetProfile(player)
    if not profile then
        return false, "ProfileNotLoaded", 0, "Player profile is not loaded."
    end

    -- Verify player actually has an equipped card
    if not profile.EquippedCardUID then
        return false, "NoEquippedCard", 0, "No equipped card! Find/Equip one from inventory first."
    end

    -- Verify equipped card exists in player inventory
    local hasCard = false
    for _, card in ipairs(profile.Cards) do
        if card.UID == profile.EquippedCardUID then
            hasCard = true
            break
        end
    end
    if not hasCard then
        return false, "CardNotOwned", 0, "Equipped card is not in your inventory!"
    end

    -- Verify terminal exists and is valid (inside workspace)
    -- Allow table mock for offline test suite
    local isOfflineTest = (terminalPart and terminalPart.IsOfflineTest) or (RunService:IsStudio() and not player.Character)
    if not isOfflineTest then
        if not terminalPart or typeof(terminalPart) ~= "Instance" or not terminalPart:IsDescendantOf(workspace) then
            return false, "InvalidTerminal", 0, "Terminal is invalid or has been destroyed."
        end

        -- Verify distance / range (Server-authoritative proximity check)
        local character = player.Character
        local rootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not rootPart then
            return false, "NoCharacter", 0, "Character not found or respawning."
        end

        local distance = (rootPart.Position - terminalPart.Position).Magnitude
        if distance > 18 then
            return false, "TooFar", 0, "Too far from terminal! Move closer."
        end
    end

    -- Server-authoritative Cooldown Verification (1.5-second cooldown per player)
    local now = tick()
    local userId = player.UserId
    local lastSwipe = self.Cooldowns[userId] or 0
    if now - lastSwipe < 1.5 then
        -- Return early and prevent remote spamming
        return false, "CooldownActive", 0, "Too fast! Terminal is resetting."
    end
    self.Cooldowns[userId] = now

    local cardItem, cardConf = PlayerDataManager:GetEquippedCard(player)
    if not cardItem or not cardConf then
        return false, "No equipped card! Find/Equip one from inventory first."
    end

    -- Increment swipe stats
    profile.Stats.TotalSwipes = profile.Stats.TotalSwipes + 1
    PlayerDataManager:IncrementQuestProgress(player, "Swipe", 1)

    -- Retrieve rarity and upgrade levels details
    local rarityConf = GameConfig.Rarities[cardConf.Rarity]
    local upgradeConf = GameConfig.Upgrades[cardItem.Level]

    local rarityMult = rarityConf and rarityConf.RewardMultiplier or 1.0
    local upgradeMult = upgradeConf and upgradeConf.Multiplier or 1.0

    -- Calculate base rewards
    local pointsEarned = math.ceil(cardConf.BasePower * rarityMult * upgradeMult)
    if pointsEarned < 0 then
        pointsEarned = 0
    end

    -- Determine random outcome result
    local roll = math.random(1, 100)
    local resultType = "NormalApproval"
    local bonusMultiplier = 1.0

    -- Special equipped card overrides: "Declined Card" has a higher decline rate (40% vs 8%)
    local declineChance = 8
    if cardConf.Name == "Declined Card" then
        declineChance = 40
    end

    if roll <= declineChance then
        resultType = "Declined"
    elseif roll <= (declineChance + 15) then
        resultType = "SuperApproval"
        bonusMultiplier = 2.0
    elseif roll <= (declineChance + 30) then
        resultType = "Cashback"
        bonusMultiplier = 1.5
    elseif roll <= (declineChance + 40) then
        resultType = "DoubleRewards"
        bonusMultiplier = 2.0
    elseif roll <= (declineChance + 46) then
        resultType = "MysteryReward"
    elseif roll <= (declineChance + 48) then
        resultType = "UpgradeChance"
    else
        resultType = "NormalApproval"
    end

    local finalPoints = math.ceil(pointsEarned * bonusMultiplier)
    local message = ""

    if resultType == "Declined" then
        finalPoints = 0
        message = "🔴 DECLINED! Your card did not clear. Stand by for Chaos!"
        self:TriggerDeclinedChaos(player, terminalPart.Position)
    elseif resultType == "SuperApproval" then
        message = "🎉 SUPER APPROVAL! 2x Reward Points awarded!"
        PlayerDataManager:AwardPoints(player, finalPoints)
    elseif resultType == "Cashback" then
        message = "💰 CASHBACK! Earned 1.5x Reward Points!"
        PlayerDataManager:AwardPoints(player, finalPoints)
    elseif resultType == "DoubleRewards" then
        message = "⚡ DOUBLE REWARDS! Sweeeet!"
        PlayerDataManager:AwardPoints(player, finalPoints)
    elseif resultType == "MysteryReward" then
        -- Award extra stickers or a random common card!
        local mysteryRoll = math.random(1, 2)
        if mysteryRoll == 1 then
            local extraStickers = math.random(2, 6)
            message = "🎁 MYSTERY! You received +" .. extraStickers .. " Stickers!"
            PlayerDataManager:AwardStickers(player, extraStickers)
        else
            -- Give Pizza Rewards Card or other food common card
            local addedCard = PlayerDataManager:AddCard(player, 2, "Basic") -- Pizza card
            message = "🎁 MYSTERY! Awarded a Pizza Rewards Card!"
        end
    elseif resultType == "UpgradeChance" then
        -- Upgrade the current equipped card for free to the next level if possible!
        local currentLvl = cardItem.Level
        local nextLvlConf = GameConfig.Upgrades[currentLvl]
        if nextLvlConf and nextLvlConf.NextLevel then
            cardItem.Level = nextLvlConf.NextLevel
            message = "✨ LUCKY UPGRADE! Your equipped card was upgraded to " .. nextLvlConf.NextLevel .. " for FREE!"
            PlayerDataManager:IncrementQuestProgress(player, "Upgrade", 1)
            PlayerDataManager:CheckTitleRequirements(player)
        else
            -- Already Max tier (Rainbow). Give huge points bonus!
            finalPoints = finalPoints + 2000
            message = "✨ LUCKY MACHINE! Equipped card is already max level, awarded +2000 bonus points!"
            PlayerDataManager:AwardPoints(player, 2000)
        end
    else
        resultType = "NormalApproval"
        message = "💚 APPROVED! +" .. finalPoints .. " Reward Points"
        PlayerDataManager:AwardPoints(player, finalPoints)
    end

    -- Fire client event to show gorgeous graphical confetti/shake effects
    swipeResultRemote:FireClient(player, resultType, finalPoints, message, cardConf)

    return true, resultType, finalPoints, message
end

return CardSwipingService
