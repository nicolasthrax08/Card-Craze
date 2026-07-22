-- PlayerDataManager.lua
-- Manages in-memory player profiles, card inventory, currencies, quests, and daily rewards.
-- Uses a secure offline/online DataStore simulation.

local PlayerDataManager = {}
local GameConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Source"):WaitForChild("GameConfig"))

PlayerDataManager.Profiles = {}

local DEFAULT_PROFILE = {
    Points = 0,
    Stickers = 0,
    Cards = {}, -- Array of { UID = string, ID = number, Level = "Basic"|"Shiny"|"Golden"|"Rainbow" }
    EquippedCardUID = nil,
    ActiveTitle = "Card Rookie",
    UnlockedTitles = { ["Card Rookie"] = true },
    Decorations = {}, -- Array of decoration IDs owned
    MansionPlacements = {}, -- Key = anchor name, Value = DecorationID
    MansionTitle = "Welcome to My Vault",
    DailyStreak = 0,
    LastDailyClaim = 0, -- OS time
    Quests = {}, -- Key = QuestID, Value = current progress
    CompletedSets = {}, -- Key = CategoryName, Value = boolean
    Stats = {
        TotalSwipes = 0,
        TotalUpgrades = 0,
        TotalCardsFound = 0,
        TotalTrades = 0,
        TotalPointsEarned = 0,
        DeclinedCount = 0
    }
}

-- Deep copy table helper
local function deepCopy(original)
    local copy = {}
    for k, v in pairs(original) do
        if type(v) == "table" then
            copy[k] = deepCopy(v)
        else
            copy[k] = v
        end
    end
    return copy
end

-- Generate short unique ID
local function generateUID()
    local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    local uid = ""
    for i = 1, 8 do
        local rand = math.random(1, #chars)
        uid = uid .. string.sub(chars, rand, rand)
    end
    return uid
end

-- Load player profile
function PlayerDataManager:LoadProfile(player)
    local userId = tostring(player.UserId)
    local profile = deepCopy(DEFAULT_PROFILE)

    -- Simulating secure DataStore read
    local success, dataStore = pcall(function()
        return game:GetService("DataStoreService"):GetDataStore("CardCraze_SaveData_v1")
    end)

    if success and dataStore then
        local savedData = nil
        pcall(function()
            savedData = dataStore:GetAsync(userId)
        end)
        if savedData and type(savedData) == "table" then
            -- Reconcile structure with defaults
            for k, v in pairs(savedData) do
                profile[k] = v
            end
        end
    end

    -- If no cards owned, award starter card
    if #profile.Cards == 0 then
        local starterCard = {
            UID = generateUID(),
            ID = 1, -- Banana Bank Card
            Level = "Basic"
        }
        table.insert(profile.Cards, starterCard)
        profile.EquippedCardUID = starterCard.UID
    end

    -- Setup/reconcile active quests from config if empty
    for _, q in ipairs(GameConfig.Quests) do
        if not profile.Quests[tostring(q.ID)] then
            profile.Quests[tostring(q.ID)] = 0
        end
    end

    PlayerDataManager.Profiles[player] = profile
    return profile
end

-- Save player profile
function PlayerDataManager:SaveProfile(player)
    local profile = PlayerDataManager.Profiles[player]
    if not profile then return end

    local userId = tostring(player.UserId)
    local success, dataStore = pcall(function()
        return game:GetService("DataStoreService"):GetDataStore("CardCraze_SaveData_v1")
    end)

    if success and dataStore then
        pcall(function()
            dataStore:SetAsync(userId, profile)
        end)
    end
end

-- Unload profile
function PlayerDataManager:UnloadProfile(player)
    PlayerDataManager:SaveProfile(player)
    PlayerDataManager.Profiles[player] = nil
end

-- Get profile safely
function PlayerDataManager:GetProfile(player)
    local profile = PlayerDataManager.Profiles[player]
    if not profile then
        profile = PlayerDataManager:LoadProfile(player)
    end
    return profile
end

-- Award points and track stats/quests
function PlayerDataManager:AwardPoints(player, amount)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile or amount <= 0 then return end

    profile.Points = profile.Points + amount
    profile.Stats.TotalPointsEarned = profile.Stats.TotalPointsEarned + amount

    self:IncrementQuestProgress(player, "EarnPoints", amount)
    self:CheckTitleRequirements(player)
end

-- Deduct points
function PlayerDataManager:DeductPoints(player, amount)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile or amount <= 0 then return false end

    if profile.Points >= amount then
        profile.Points = profile.Points - amount
        return true
    end
    return false
end

-- Award stickers
function PlayerDataManager:AwardStickers(player, amount)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile or amount <= 0 then return end

    profile.Stickers = profile.Stickers + amount
    self:CheckTitleRequirements(player)
end

-- Deduct stickers
function PlayerDataManager:DeductStickers(player, amount)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile or amount <= 0 then return false end

    if profile.Stickers >= amount then
        profile.Stickers = profile.Stickers - amount
        return true
    end
    return false
end

-- Add card to inventory
function PlayerDataManager:AddCard(player, cardId, level)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return nil end

    level = level or "Basic"
    local newCard = {
        UID = generateUID(),
        ID = cardId,
        Level = level
    }
    table.insert(profile.Cards, newCard)

    profile.Stats.TotalCardsFound = profile.Stats.TotalCardsFound + 1

    -- Trigger generic card collect quests
    local cardConf = nil
    for _, c in ipairs(GameConfig.Cards) do
        if c.ID == cardId then
            cardConf = c
            break
        end
    end

    if cardConf then
        if cardConf.Rarity == "Legendary" then
            self:IncrementQuestProgress(player, "CollectRarityLegendary", 1)
        elseif cardConf.Rarity == "Mythic" or cardConf.Rarity == "Secret" then
            self:IncrementQuestProgress(player, "CollectRarityHigh", 1)
        end
    end

    self:CheckCollectionCompletion(player)
    self:CheckTitleRequirements(player)
    return newCard
end

-- Remove card from inventory
function PlayerDataManager:RemoveCardByUID(player, uid)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return false end

    for i, card in ipairs(profile.Cards) do
        if card.UID == uid then
            table.remove(profile.Cards, i)
            if profile.EquippedCardUID == uid then
                -- Automatically equip first available card or nil
                if #profile.Cards > 0 then
                    profile.EquippedCardUID = profile.Cards[1].UID
                else
                    profile.EquippedCardUID = nil
                end
            end
            self:CheckCollectionCompletion(player)
            return true
        end
    end
    return false
end

-- Equips a card
function PlayerDataManager:EquipCard(player, uid)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return false end

    local hasCard = false
    for _, card in ipairs(profile.Cards) do
        if card.UID == uid then
            hasCard = true
            break
        end
    end

    if hasCard then
        profile.EquippedCardUID = uid
        -- Trigger Client over-head updates
        return true
    end
    return false
end

-- Get currently equipped card config and details
function PlayerDataManager:GetEquippedCard(player)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile or not profile.EquippedCardUID then return nil end

    for _, card in ipairs(profile.Cards) do
        if card.UID == profile.EquippedCardUID then
            for _, conf in ipairs(GameConfig.Cards) do
                if conf.ID == card.ID then
                    return card, conf
                end
            end
        end
    end
    return nil
end

-- Check collection completions (by categories)
function PlayerDataManager:CheckCollectionCompletion(player)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return end

    -- Gather set counts
    local ownedIDs = {}
    for _, card in ipairs(profile.Cards) do
        ownedIDs[card.ID] = true
    end

    local categoryCards = {}
    for _, cardConf in ipairs(GameConfig.Cards) do
        if not categoryCards[cardConf.Category] then
            categoryCards[cardConf.Category] = {}
        end
        table.insert(categoryCards[cardConf.Category], cardConf.ID)
    end

    local completedCount = 0
    for catName, ids in pairs(categoryCards) do
        local completed = true
        for _, id in ipairs(ids) do
            if not ownedIDs[id] then
                completed = false
                break
            end
        end

        if completed then
            completedCount = completedCount + 1
            if not profile.CompletedSets[catName] then
                profile.CompletedSets[catName] = true
                -- Award bonus points/stickers
                self:AwardPoints(player, 1000)
                self:AwardStickers(player, 20)
                -- Trigger Quest progression
                self:IncrementQuestProgress(player, "CompleteCategory" .. catName, 5)
            end
        else
            profile.CompletedSets[catName] = nil
        end
    end

    self:IncrementQuestProgress(player, "CompleteCategories", completedCount)
end

-- Complete/claim Daily Reward
function PlayerDataManager:ClaimDailyReward(player)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return false, "No Profile Loaded" end

    local now = os.time()
    local secondsInDay = 86400
    local diff = now - profile.LastDailyClaim

    -- Must wait at least 20 hours (let's do 20 to be user-friendly, standard in games)
    local claimCooldown = 72000
    if diff < claimCooldown then
        local hoursLeft = math.ceil((claimCooldown - diff) / 3600)
        return false, "Daily reward on cooldown! Try again in " .. hoursLeft .. " hours."
    end

    -- If claimed within 48 hours, increment streak. Otherwise reset to 1.
    if diff < (secondsInDay * 2) then
        profile.DailyStreak = profile.DailyStreak + 1
        if profile.DailyStreak > 7 then
            profile.DailyStreak = 1
        end
    else
        profile.DailyStreak = 1
    end

    profile.LastDailyClaim = now
    local rewardConf = GameConfig.DailyRewards[profile.DailyStreak]

    if rewardConf then
        self:AwardPoints(player, rewardConf.RewardPoints)
        self:AwardStickers(player, rewardConf.RewardStickers)
        if rewardConf.CardID then
            self:AddCard(player, rewardConf.CardID, "Basic")
        end
        return true, rewardConf
    end

    return false, "Failed to resolve reward tier"
end

-- Check and award titles
function PlayerDataManager:CheckTitleRequirements(player)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return end

    -- "Card Rookie" is always unlocked
    profile.UnlockedTitles["Card Rookie"] = true

    -- "Shiny Hunter"
    for _, card in ipairs(profile.Cards) do
        if card.Level == "Shiny" or card.Level == "Golden" or card.Level == "Rainbow" then
            profile.UnlockedTitles["Shiny Hunter"] = true
            break
        end
    end

    -- "Rainbow Overlord"
    for _, card in ipairs(profile.Cards) do
        if card.Level == "Rainbow" then
            profile.UnlockedTitles["Rainbow Overlord"] = true
            break
        end
    end

    -- "Set Collector"
    local catCount = 0
    for _ in pairs(profile.CompletedSets) do
        catCount = catCount + 1
    end
    if catCount >= 1 then
        profile.UnlockedTitles["Set Collector"] = true
    end

    -- "Card Wizard"
    if catCount >= 3 then
        profile.UnlockedTitles["Card Wizard"] = true
    end

    -- "Legendary Collector"
    for _, card in ipairs(profile.Cards) do
        local cardConf = nil
        for _, c in ipairs(GameConfig.Cards) do
            if c.ID == card.ID then
                cardConf = c
                break
            end
        end
        if cardConf and cardConf.Rarity == "Legendary" then
            profile.UnlockedTitles["Legendary Collector"] = true
            break
        end
    end

    -- "Mythic Wallet"
    for _, card in ipairs(profile.Cards) do
        local cardConf = nil
        for _, c in ipairs(GameConfig.Cards) do
            if c.ID == card.ID then
                cardConf = c
                break
            end
        end
        if cardConf and cardConf.Rarity == "Mythic" then
            profile.UnlockedTitles["Mythic Wallet"] = true
            break
        end
    end

    -- "Chaos Survivor"
    if profile.Stats.DeclinedCount >= 5 then
        profile.UnlockedTitles["Chaos Survivor"] = true
    end

    -- "Goblin Chaser"
    if profile.Quests["16"] and profile.Quests["16"] >= 1 then
        profile.UnlockedTitles["Goblin Chaser"] = true
    end

    -- "Tycoon Mogul"
    if profile.Stats.TotalPointsEarned >= 50000 then
        profile.UnlockedTitles["Tycoon Mogul"] = true
    end
end

-- Equips a title
function PlayerDataManager:EquipTitle(player, titleName)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return false end

    if profile.UnlockedTitles[titleName] then
        profile.ActiveTitle = titleName
        return true
    end
    return false
end

-- Increment quest progress
function PlayerDataManager:IncrementQuestProgress(player, actionType, amount)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return end

    for _, q in ipairs(GameConfig.Quests) do
        if q.ActionType == actionType then
            local qIdStr = tostring(q.ID)
            local current = profile.Quests[qIdStr] or 0
            if current < q.Target then
                local newProg = math.min(q.Target, current + amount)
                profile.Quests[qIdStr] = newProg

                -- If completed now, award prizes!
                if newProg >= q.Target and current < q.Target then
                    self:AwardPoints(player, q.RewardPoints)
                    self:AwardStickers(player, q.RewardStickers)
                end
            end
        end
    end
end

-- Buy a card pack
function PlayerDataManager:BuyCardPack(player, packName)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return false, "No profile" end

    local pack = nil
    for _, p in ipairs(GameConfig.Packs) do
        if p.Name == packName then
            pack = p
            break
        end
    end

    if not pack then return false, "Pack not found" end

    -- Check cost
    if profile.Points < pack.CostPoints then
        return false, "Insufficient Reward Points"
    end
    if profile.Stickers < pack.CostStickers then
        return false, "Insufficient Stickers"
    end

    -- Deduct
    self:DeductPoints(player, pack.CostPoints)
    self:DeductStickers(player, pack.CostStickers)

    -- Roll rarity
    local rand = math.random(1, 100)
    local cumChances = 0
    local rolledRarity = "Common"

    -- Roll order
    local order = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret" }
    for _, rarity in ipairs(order) do
        local chance = pack.RarityChances[rarity] or 0
        cumChances = cumChances + chance
        if rand <= cumChances then
            rolledRarity = rarity
            break
        end
    end

    -- Filter all cards of this rarity
    local pool = {}
    for _, card in ipairs(GameConfig.Cards) do
        if card.Rarity == rolledRarity then
            table.insert(pool, card)
        end
    end

    -- Fallback to Common if rolled pool is empty for some reason
    if #pool == 0 then
        for _, card in ipairs(GameConfig.Cards) do
            if card.Rarity == "Common" then
                table.insert(pool, card)
            end
        end
    end

    local chosenCard = pool[math.random(1, #pool)]
    local addedCard = self:AddCard(player, chosenCard.ID, "Basic")

    self:IncrementQuestProgress(player, "OpenPack", 1)

    return true, addedCard, chosenCard
end

-- Buy mansion decoration
function PlayerDataManager:BuyDecoration(player, decId)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return false, "No profile" end

    local dec = nil
    for _, d in ipairs(GameConfig.Decorations) do
        if d.ID == decId then
            dec = d
            break
        end
    end

    if not dec then return false, "Decoration not found" end

    -- Check if already owned (we can allow duplicates, so that's fine!)
    if profile.Points < dec.CostPoints then
        return false, "Insufficient Reward Points"
    end
    if profile.Stickers < dec.CostStickers then
        return false, "Insufficient Stickers"
    end

    -- Deduct
    self:DeductPoints(player, dec.CostPoints)
    self:DeductStickers(player, dec.CostStickers)

    table.insert(profile.Decorations, dec.ID)
    self:IncrementQuestProgress(player, "BuyDecoration", 1)

    return true, dec
end

-- Place decoration inside player Credit Mansion
function PlayerDataManager:PlaceDecoration(player, anchorName, decId)
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return false, "No profile" end

    -- Check ownership
    local ownedCount = 0
    for _, dId in ipairs(profile.Decorations) do
        if dId == decId then
            ownedCount = ownedCount + 1
        end
    end

    -- Check how many of this decoration are already placed
    local placedCount = 0
    for _, pId in pairs(profile.MansionPlacements) do
        if pId == decId then
            placedCount = placedCount + 1
        end
    end

    if placedCount >= ownedCount then
        return false, "You do not own an unplaced copy of this decoration!"
    end

    profile.MansionPlacements[anchorName] = decId
    self:IncrementQuestProgress(player, "PlaceDecoration", 1)
    return true
end

return PlayerDataManager
