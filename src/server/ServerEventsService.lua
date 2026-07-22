-- ServerEventsService.lua
-- Manages server-wide events, primarily the "Card Goblin Raid", spawning an interactive Goblin,
-- generating temporary collectible cards, and handling rewards and quest integrations.

local ServerEventsService = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local GameConfig = require(ReplicatedStorage:WaitForChild("Source"):WaitForChild("GameConfig"))
local PlayerDataManager = require(script.Parent:WaitForChild("PlayerDataManager"))

local Remotes = ReplicatedStorage:WaitForChild("CardCrazeRemotes")
local function getRemoteEvent(name)
    local ev = Remotes:FindFirstChild(name)
    if not ev then
        ev = Instance.new("RemoteEvent")
        ev.Name = name
        ev.Parent = Remotes
    end
    return ev
end

local goblinEventRemote = getRemoteEvent("GoblinRaidEvent")

ServerEventsService.GoblinActive = false
ServerEventsService.GoblinInstance = nil
ServerEventsService.GoblinHealth = 100

-- Create standard parts helper
local function createPart(parent, name, size, position, color)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Position = position
    part.Color = color
    part.Material = Enum.Material.Neon
    part.Anchored = true
    part.CanCollide = false
    part.Parent = parent
    return part
end

-- Start the Card Goblin Raid server event
function ServerEventsService:StartGoblinRaid()
    if self.GoblinActive then return end
    self.GoblinActive = true
    self.GoblinHealth = 100

    -- Notify all clients
    goblinEventRemote:FireAllClients("RaidStarted", "👺 A Card Goblin has raided Card Street! Chase him down and collect dropped cards!")

    -- Spawn physical Goblin model in Card Street
    local mapFolder = workspace:FindFirstChild("CardCrazeMap")
    if not mapFolder then return end

    local goblin = createPart(mapFolder, "CardGoblin", Vector3.new(5, 5, 5), Vector3.new(0, 3.5, -60), Color3.fromRGB(50, 200, 50))
    goblin.Material = Enum.Material.Glass
    self.GoblinInstance = goblin

    local billboard = Instance.new("BillboardGui")
    billboard.Size = UDim2.new(0, 200, 0, 50)
    billboard.AlwaysOnTop = true
    billboard.StudsOffset = Vector3.new(0, 4, 0)
    billboard.Parent = goblin

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = "👺 CARD GOBLIN 👺\nHP: 100/100"
    label.TextColor3 = Color3.fromRGB(255, 50, 50)
    label.Font = Enum.Font.Goblin
    label.TextSize = 16
    label.Parent = billboard

    local prompt = Instance.new("ProximityPrompt")
    prompt.ObjectText = "Card Goblin"
    prompt.ActionText = "Attack Goblin!"
    prompt.HoldDuration = 0.1
    prompt.MaxActivationDistance = 15
    prompt.Parent = goblin

    -- Track players joining the raid
    local participants = {}

    prompt.Triggered:Connect(function(player)
        if not self.GoblinActive then return end
        participants[player] = true

        -- Damage goblin
        self.GoblinHealth = math.max(0, self.GoblinHealth - 10)
        label.Text = "👺 CARD GOBLIN 👺\nHP: " .. self.GoblinHealth .. "/100"

        -- Award tiny immediate sticker/points
        PlayerDataManager:AwardPoints(player, 50)
        PlayerDataManager:AwardStickers(player, 1)

        -- Trigger Quests
        PlayerDataManager:IncrementQuestProgress(player, "JoinGoblin", 1)
        PlayerDataManager:IncrementQuestProgress(player, "HitGoblin", 1)

        -- Goblin visual knockback
        goblin.Position = goblin.Position + Vector3.new(math.random(-15, 15), 0, math.random(-15, 15))

        if self.GoblinHealth <= 0 then
            self:EndGoblinRaid(participants)
        end
    end)

    -- Drop temporary cards and walk around periodically
    task.spawn(function()
        local count = 0
        while self.GoblinActive and count < 60 do
            task.wait(1.5)
            count = count + 1

            if self.GoblinInstance and self.GoblinInstance.Parent then
                -- Drop card at current position
                self:DropTemporaryEventCard(self.GoblinInstance.Position)

                -- Teleport/walk to next Card Street position
                local nextZ = -50 - (math.random(0, 10) * 10)
                local nextX = math.random(-30, 30)
                self.GoblinInstance.Position = Vector3.new(nextX, 3.5, nextZ)
            else
                break
            end
        end

        if self.GoblinActive then
            self:EndGoblinRaid(participants)
        end
    end)
end

-- Drops a colorful collectible event card on the ground
function ServerEventsService:DropTemporaryEventCard(position)
    local mapFolder = workspace:FindFirstChild("CardCrazeMap")
    if not mapFolder then return end

    local cardDrop = createPart(mapFolder, "GoblinDroppedCard", Vector3.new(3, 4, 0.2), position + Vector3.new(0, -1, 0), Color3.fromRGB(0, 255, 200))
    cardDrop.Material = Enum.Material.SmoothPlastic
    cardDrop.CanCollide = false

    -- Drop spinning animation using tween or task
    local prompt = Instance.new("ProximityPrompt")
    prompt.ObjectText = "Dropped Card"
    prompt.ActionText = "Grab Event Card!"
    prompt.HoldDuration = 0.0
    prompt.Parent = cardDrop

    prompt.Triggered:Connect(function(player)
        -- Give card to player
        local roll = math.random(1, 100)
        local rewardCardID = 16 -- Default Goblin Card

        if roll > 90 then
            rewardCardID = 39 -- 404 Card Not Found (Legendary)
        elseif roll > 70 then
            rewardCardID = 18 -- Vampire Debit Card (Rare)
        elseif roll > 40 then
            rewardCardID = 17 -- Zombie Credit Card (Uncommon)
        end

        local cardConf = nil
        for _, c in ipairs(GameConfig.Cards) do
            if c.ID == rewardCardID then
                cardConf = c
                break
            end
        end

        if cardConf then
            PlayerDataManager:AddCard(player, rewardCardID, "Basic")
            PlayerDataManager:IncrementQuestProgress(player, "FindCard", 1)
            -- Notify client
            goblinEventRemote:FireClient(player, "CardCollected", "🎒 Picked up: " .. cardConf.Name .. " (" .. cardConf.Rarity .. ")!")
        end

        pcall(function() cardDrop:Destroy() end)
    end)

    -- Auto despawn after 20 seconds
    task.spawn(function()
        task.wait(20)
        pcall(function() cardDrop:Destroy() end)
    end)
end

-- Ends the raid and distributes loot
function ServerEventsService:EndGoblinRaid(participants)
    if not self.GoblinActive then return end
    self.GoblinActive = false

    -- Destroy goblin
    if self.GoblinInstance then
        pcall(function() self.GoblinInstance:Destroy() end)
        self.GoblinInstance = nil
    end

    -- Distribute bonus stickers/points to everyone who hit the Goblin
    for player, _ in pairs(participants) do
        if player and player.Parent then
            PlayerDataManager:AwardPoints(player, 500)
            PlayerDataManager:AwardStickers(player, 10)
            goblinEventRemote:FireClient(player, "RaidEnded", "🏆 Goblin Defeated! You received +500 Reward Points and +10 Stickers!")
        end
    end

    -- Notify remaining players
    goblinEventRemote:FireAllClients("RaidEnded", "✨ The Card Goblin Raid has concluded!")
end

return ServerEventsService
