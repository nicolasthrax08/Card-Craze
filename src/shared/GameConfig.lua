-- GameConfig.lua
-- Fictional cards configuration, categories, rarities, upgrade options, titles, quests, decorations, daily rewards.

local GameConfig = {}

-- 7 Rarities
GameConfig.Rarities = {
    Common = { Name = "Common", Color = Color3.fromRGB(180, 180, 180), RewardMultiplier = 1.0 },
    Uncommon = { Name = "Uncommon", Color = Color3.fromRGB(50, 220, 50), RewardMultiplier = 1.5 },
    Rare = { Name = "Rare", Color = Color3.fromRGB(50, 150, 255), RewardMultiplier = 2.2 },
    Epic = { Name = "Epic", Color = Color3.fromRGB(180, 50, 255), RewardMultiplier = 3.5 },
    Legendary = { Name = "Legendary", Color = Color3.fromRGB(255, 180, 0), RewardMultiplier = 6.0 },
    Mythic = { Name = "Mythic", Color = Color3.fromRGB(255, 50, 100), RewardMultiplier = 12.0 },
    Secret = { Name = "Secret", Color = Color3.fromRGB(255, 215, 0), RewardMultiplier = 30.0 }
}

-- 8 Categories
GameConfig.Categories = {
    Food = "Food",
    Animals = "Animals",
    Space = "Space",
    Monsters = "Monsters",
    MemeCards = "Meme Cards",
    HolidayCards = "Holiday Cards",
    RoyalCards = "Royal Cards",
    GlitchCards = "Glitch Cards"
}

-- 5 Upgrade Levels
GameConfig.Upgrades = {
    Basic = { Level = 1, Name = "Basic", Multiplier = 1.0, RequiredForNext = 2, NextLevel = "Shiny" },
    Shiny = { Level = 2, Name = "Shiny", Multiplier = 2.0, RequiredForNext = 3, NextLevel = "Golden" },
    Golden = { Level = 3, Name = "Golden", Multiplier = 4.0, RequiredForNext = 4, NextLevel = "Rainbow" },
    Rainbow = { Level = 4, Name = "Rainbow", Multiplier = 8.0, RequiredForNext = nil, NextLevel = nil }
}

-- 40 Fictional Cards
GameConfig.Cards = {
    -- FOOD CATEGORY
    { ID = 1, Name = "Banana Bank Card", Category = "Food", Rarity = "Common", BasePower = 10, Perk = "Extra Banana slip immunity (cosmetic)" },
    { ID = 2, Name = "Pizza Rewards Card", Category = "Food", Rarity = "Common", BasePower = 12, Perk = "Smells like pepperoni" },
    { ID = 3, Name = "Taco Tuesday Pass", Category = "Food", Rarity = "Uncommon", BasePower = 20, Perk = "Spicy double click sound" },
    { ID = 4, Name = "Waffle Wallet", Category = "Food", Rarity = "Rare", BasePower = 45, Perk = "Syrup slowing effect immunity" },
    { ID = 5, Name = "Mega Burger Card", Category = "Food", Rarity = "Epic", BasePower = 110, Perk = "Gives a tiny burger emoji" },

    -- ANIMALS CATEGORY
    { ID = 6, Name = "Rainbow Unicorn Card", Category = "Animals", Rarity = "Legendary", BasePower = 400, Perk = "Unicorn trail" },
    { ID = 7, Name = "Howling Wolf Card", Category = "Animals", Rarity = "Uncommon", BasePower = 22, Perk = "Awooo sound on swipe" },
    { ID = 8, Name = "Laser Kitten Card", Category = "Animals", Rarity = "Rare", BasePower = 50, Perk = "Meow sparkles" },
    { ID = 9, Name = "Chubby Pug Card", Category = "Animals", Rarity = "Common", BasePower = 14, Perk = "Heavy panting" },
    { ID = 10, Name = "Golden Eagle Platinum", Category = "Animals", Rarity = "Epic", BasePower = 120, Perk = "Feather fall effect" },

    -- SPACE CATEGORY
    { ID = 11, Name = "Moon Card", Category = "Space", Rarity = "Rare", BasePower = 55, Perk = "Low gravity jump spark" },
    { ID = 12, Name = "Asteroid Gold Card", Category = "Space", Rarity = "Uncommon", BasePower = 24, Perk = "Fiery orange glow" },
    { ID = 13, Name = "Alien Abduction Visa", Category = "Space", Rarity = "Epic", BasePower = 130, Perk = "Abduction beam particle" },
    { ID = 14, Name = "Supernova Express", Category = "Space", Rarity = "Legendary", BasePower = 450, Perk = "Explosive swipe look" },
    { ID = 15, Name = "Black Hole Unlimited", Category = "Space", Rarity = "Mythic", BasePower = 1500, Perk = "Sucks in nearby visual particles" },

    -- MONSTERS CATEGORY
    { ID = 16, Name = "Goblin Card", Category = "Monsters", Rarity = "Common", BasePower = 15, Perk = "Cackling sound effect" },
    { ID = 17, Name = "Zombie Credit Card", Category = "Monsters", Rarity = "Uncommon", BasePower = 26, Perk = "Brains particles" },
    { ID = 18, Name = "Vampire Debit Card", Category = "Monsters", Rarity = "Rare", BasePower = 60, Perk = "Bat trails" },
    { ID = 19, Name = "Kraken Mastercharge", Category = "Monsters", Rarity = "Epic", BasePower = 140, Perk = "Water splash on swipe" },
    { ID = 20, Name = "Ancient Dragon Card", Category = "Monsters", Rarity = "Legendary", BasePower = 500, Perk = "Fire breathing" },

    -- MEME CARDS CATEGORY
    { ID = 21, Name = "Golden Toilet Card", Category = "MemeCards", Rarity = "Secret", BasePower = 10000, Perk = "Flushing sound and gold splash" },
    { ID = 22, Name = "Declined Card", Category = "MemeCards", Rarity = "Common", BasePower = 5, Perk = "More likely to trigger chaos (cosmetic)" },
    { ID = 23, Name = "Stonks Up Card", Category = "MemeCards", Rarity = "Uncommon", BasePower = 30, Perk = "Green arrow sparks" },
    { ID = 24, Name = "Doge Platinum", Category = "MemeCards", Rarity = "Rare", BasePower = 70, Perk = "Much wow particles" },
    { ID = 25, Name = "Gigachad Express", Category = "MemeCards", Rarity = "Epic", BasePower = 180, Perk = "Chad music theme" },

    -- HOLIDAY CARDS CATEGORY
    { ID = 26, Name = "Spooky Pumpkin Card", Category = "HolidayCards", Rarity = "Common", BasePower = 16, Perk = "Pumpkin head (temporary)" },
    { ID = 27, Name = "Santa Reward Card", Category = "HolidayCards", Rarity = "Rare", BasePower = 75, Perk = "Jingle bells sound" },
    { ID = 28, Name = "Leprechaun Gold Card", Category = "HolidayCards", Rarity = "Legendary", BasePower = 520, Perk = "Rainbow sparks" },
    { ID = 29, Name = "Egg Hunt Card", Category = "HolidayCards", Rarity = "Uncommon", BasePower = 28, Perk = "Egg fragments" },
    { ID = 30, Name = "Turkey Feast Card", Category = "HolidayCards", Rarity = "Epic", BasePower = 150, Perk = "Gobble cackle" },

    -- ROYAL CARDS CATEGORY
    { ID = 31, Name = "Crown Jewel Card", Category = "RoyalCards", Rarity = "Epic", BasePower = 160, Perk = "Sparkling jewel glow" },
    { ID = 32, Name = "King's Treasury Card", Category = "RoyalCards", Rarity = "Legendary", BasePower = 550, Perk = "Golden crown above head" },
    { ID = 33, Name = "Royal Guard Card", Category = "RoyalCards", Rarity = "Uncommon", BasePower = 32, Perk = "Salute emoji" },
    { ID = 34, Name = "Knight's Shield Card", Category = "RoyalCards", Rarity = "Rare", BasePower = 80, Perk = "Shield reflection" },
    { ID = 35, Name = "Emperor's Decree", Category = "RoyalCards", Rarity = "Mythic", BasePower = 1600, Perk = "Confetti splash" },

    -- GLITCH CARDS CATEGORY
    { ID = 36, Name = "Invisible Card", Category = "GlitchCards", Rarity = "Secret", BasePower = 8000, Perk = "Turns player slightly translucent" },
    { ID = 37, Name = "Lava Card", Category = "GlitchCards", Rarity = "Epic", BasePower = 170, Perk = "Burning footsteps" },
    { ID = 38, Name = "Matrix Code Card", Category = "GlitchCards", Rarity = "Mythic", BasePower = 1800, Perk = "Green binary rain" },
    { ID = 39, Name = "404 Card Not Found", Category = "GlitchCards", Rarity = "Legendary", BasePower = 600, Perk = "Glitch trail" },
    { ID = 40, Name = "Error 500 Visa", Category = "GlitchCards", Rarity = "Uncommon", BasePower = 35, Perk = "Screen shake (mild)" }
}

-- 20 Quests
GameConfig.Quests = {
    { ID = 1, Description = "Swipe 5 times at any terminal", Target = 5, ActionType = "Swipe", RewardPoints = 50, RewardStickers = 2 },
    { ID = 2, Description = "Find 3 hidden cards in Card Street", Target = 3, ActionType = "FindCard", RewardPoints = 100, RewardStickers = 5 },
    { ID = 3, Description = "Upgrade 1 card to Shiny level", Target = 1, ActionType = "Upgrade", RewardPoints = 150, RewardStickers = 10 },
    { ID = 4, Description = "Trade 1 card safely with a player", Target = 1, ActionType = "Trade", RewardPoints = 100, RewardStickers = 4 },
    { ID = 5, Description = "Visit another player's Credit Mansion", Target = 1, ActionType = "VisitMansion", RewardPoints = 80, RewardStickers = 3 },
    { ID = 6, Description = "Complete the Food category (all 5)", Target = 5, ActionType = "CompleteCategoryFood", RewardPoints = 500, RewardStickers = 25 },
    { ID = 7, Description = "Complete the Meme category (all 5)", Target = 5, ActionType = "CompleteCategoryMemeCards", RewardPoints = 600, RewardStickers = 30 },
    { ID = 8, Description = "Earn 1000 Reward Points", Target = 1000, ActionType = "EarnPoints", RewardPoints = 100, RewardStickers = 5 },
    { ID = 9, Description = "Earn 5000 Reward Points", Target = 5000, ActionType = "EarnPoints", RewardPoints = 300, RewardStickers = 15 },
    { ID = 10, Description = "Open 5 Card Packs", Target = 5, ActionType = "OpenPack", RewardPoints = 200, RewardStickers = 8 },
    { ID = 11, Description = "Swipe 25 times at any terminal", Target = 25, ActionType = "Swipe", RewardPoints = 400, RewardStickers = 12 },
    { ID = 12, Description = "Find 10 hidden cards in Card Street", Target = 10, ActionType = "FindCard", RewardPoints = 300, RewardStickers = 15 },
    { ID = 13, Description = "Upgrade 3 cards", Target = 3, ActionType = "Upgrade", RewardPoints = 350, RewardStickers = 18 },
    { ID = 14, Description = "Collect 1 Legendary card", Target = 1, ActionType = "CollectRarityLegendary", RewardPoints = 400, RewardStickers = 20 },
    { ID = 15, Description = "Collect 1 Mythic or Secret card", Target = 1, ActionType = "CollectRarityHigh", RewardPoints = 1000, RewardStickers = 50 },
    { ID = 16, Description = "Join a Card Goblin Raid", Target = 1, ActionType = "JoinGoblin", RewardPoints = 250, RewardStickers = 10 },
    { ID = 17, Description = "Defeat the Card Goblin (hit 5 times)", Target = 5, ActionType = "HitGoblin", RewardPoints = 300, RewardStickers = 15 },
    { ID = 18, Description = "Buy a Mansion Decoration", Target = 1, ActionType = "BuyDecoration", RewardPoints = 120, RewardStickers = 6 },
    { ID = 19, Description = "Decorate your mansion with 3 items", Target = 3, ActionType = "PlaceDecoration", RewardPoints = 200, RewardStickers = 10 },
    { ID = 20, Description = "Complete any 3 collection categories", Target = 3, ActionType = "CompleteCategories", RewardPoints = 1500, RewardStickers = 80 }
}

-- 10 Titles
GameConfig.Titles = {
    { ID = 1, Name = "Card Rookie", Requirement = "Default / Starter" },
    { ID = 2, Name = "Shiny Hunter", Requirement = "Have at least 1 Shiny card" },
    { ID = 3, Name = "Set Collector", Requirement = "Complete 1 collection category" },
    { ID = 4, Name = "Legendary Collector", Requirement = "Own a Legendary card" },
    { ID = 5, Name = "Mythic Wallet", Requirement = "Own a Mythic card" },
    { ID = 6, Name = "Card Wizard", Requirement = "Complete 3 collection categories" },
    { ID = 7, Name = "Chaos Survivor", Requirement = "Get card declined 5 times" },
    { ID = 8, Name = "Goblin Chaser", Requirement = "Complete Goblin Raid quest" },
    { ID = 9, Name = "Tycoon Mogul", Requirement = "Earn 50,000 total points" },
    { ID = 10, Name = "Rainbow Overlord", Requirement = "Own a Rainbow-tier card" }
}

-- 15 Mansion Decorations
GameConfig.Decorations = {
    { ID = 1, Name = "Golden Card Stand", CostPoints = 500, CostStickers = 0, Type = "Pedestal" },
    { ID = 2, Name = "Neon Card Wall Display", CostPoints = 1200, CostStickers = 5, Type = "Wall" },
    { ID = 3, Name = "Silver Trophy", CostPoints = 800, CostStickers = 0, Type = "Shelf" },
    { ID = 4, Name = "Plushie Goblin", CostPoints = 1500, CostStickers = 10, Type = "Toy" },
    { ID = 5, Name = "Giant Card Model", CostPoints = 3000, CostStickers = 20, Type = "Statue" },
    { ID = 6, Name = "Holographic Wallet", CostPoints = 2500, CostStickers = 15, Type = "Pedestal" },
    { ID = 7, Name = "Safe Deposit Vault Door", CostPoints = 5000, CostStickers = 30, Type = "Wall" },
    { ID = 8, Name = "Gold Bar Stack", CostPoints = 1000, CostStickers = 0, Type = "Floor" },
    { ID = 9, Name = "Card Dealer Table", CostPoints = 4000, CostStickers = 25, Type = "Furniture" },
    { ID = 10, Name = "Epic Neon Chandelier", CostPoints = 3500, CostStickers = 18, Type = "Ceiling" },
    { ID = 11, Name = "Declined Stamp Poster", CostPoints = 300, CostStickers = 0, Type = "Wall" },
    { ID = 12, Name = "Unicorn Glitter Rug", CostPoints = 1500, CostStickers = 5, Type = "Floor" },
    { ID = 13, Name = "Banana Pillow", CostPoints = 400, CostStickers = 0, Type = "Furniture" },
    { ID = 14, Name = "Infinite Vault Mini Replica", CostPoints = 6000, CostStickers = 40, Type = "Statue" },
    { ID = 15, Name = "Pixel Art Card Frame", CostPoints = 900, CostStickers = 2, Type = "Wall" }
}

-- Daily Reward Config
GameConfig.DailyRewards = {
    { Day = 1, RewardPoints = 100, RewardStickers = 2, CardID = nil },
    { Day = 2, RewardPoints = 200, RewardStickers = 5, CardID = nil },
    { Day = 3, RewardPoints = 300, RewardStickers = 8, CardID = 1 }, -- Banana Bank Card
    { Day = 4, RewardPoints = 500, RewardStickers = 12, CardID = nil },
    { Day = 5, RewardPoints = 800, RewardStickers = 20, CardID = nil },
    { Day = 6, RewardPoints = 1200, RewardStickers = 30, CardID = nil },
    { Day = 7, RewardPoints = 3000, RewardStickers = 50, CardID = 21 } -- Golden Toilet Card!
}

-- Card Packs configurations
GameConfig.Packs = {
    {
        Name = "Basic Card Pack",
        CostPoints = 150,
        CostStickers = 0,
        RarityChances = {
            Common = 65,
            Uncommon = 25,
            Rare = 9,
            Epic = 1,
            Legendary = 0,
            Mythic = 0,
            Secret = 0
        }
    },
    {
        Name = "Mega Rewards Pack",
        CostPoints = 500,
        CostStickers = 2,
        RarityChances = {
            Common = 20,
            Uncommon = 40,
            Rare = 25,
            Epic = 12,
            Legendary = 3,
            Mythic = 0,
            Secret = 0
        }
    },
    {
        Name = "Legendary Glitter Pack",
        CostPoints = 2500,
        CostStickers = 15,
        RarityChances = {
            Common = 0,
            Uncommon = 10,
            Rare = 30,
            Epic = 40,
            Legendary = 17,
            Mythic = 2,
            Secret = 1
        }
    }
}

return GameConfig
