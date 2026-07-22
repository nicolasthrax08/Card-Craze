-- TradingService.lua
-- Implements the robust, scam-proof player-to-player trading system.
-- Requires mutual locks, resets locks on offer changes, triggers 3-second countdowns,
-- and strictly processes fictional card exchange only (no Robux, no scam loopholes).

local TradingService = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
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

local tradeRemote = getRemoteEvent("TradeEvent")

TradingService.ActiveSessions = {}
local sessionCounter = 0

-- Helper to find active session by player
function TradingService:GetSession(player)
    for id, session in pairs(self.ActiveSessions) do
        if session.Player1 == player or session.Player2 == player then
            return id, session
        end
    end
    return nil, nil
end

-- Initiates a trading session between two players
function TradingService:StartTrade(p1, p2)
    if not p1 or not p2 or p1 == p2 then return false, "Invalid players" end

    -- Check if either player is already in a trade
    local s1 = self:GetSession(p1)
    local s2 = self:GetSession(p2)
    if s1 or s2 then return false, "One of the players is already in a trade!" end

    sessionCounter = sessionCounter + 1
    local sessionId = "TradeSession_" .. sessionCounter

    local session = {
        ID = sessionId,
        Player1 = p1,
        Player2 = p2,
        Offers = {
            [p1] = {}, -- Set of card UIDs
            [p2] = {}  -- Set of card UIDs
        },
        Locked = {
            [p1] = false,
            [p2] = false
        },
        Confirmed = {
            [p1] = false,
            [p2] = false
        },
        CreatedAt = os.time(), -- Session creation timestamp
        CountdownActive = false,
        CountdownThread = nil
    }

    self.ActiveSessions[sessionId] = session

    -- Notify both players
    pcall(function()
        tradeRemote:FireClient(p1, "TradeStarted", sessionId, p2.Name)
    end)
    pcall(function()
        tradeRemote:FireClient(p2, "TradeStarted", sessionId, p1.Name)
    end)

    return true, sessionId
end

-- Resets lock and confirmation for both players (essential for scam prevention)
local function resetLocks(session)
    session.Locked[session.Player1] = false
    session.Locked[session.Player2] = false
    session.Confirmed[session.Player1] = false
    session.Confirmed[session.Player2] = false

    if session.CountdownActive then
        session.CountdownActive = false
        if session.CountdownThread then
            pcall(function() task.cancel(session.CountdownThread) end)
            session.CountdownThread = nil
        end
        pcall(function() tradeRemote:FireClient(session.Player1, "CountdownCancelled") end)
        pcall(function() tradeRemote:FireClient(session.Player2, "CountdownCancelled") end)
    end

    pcall(function() tradeRemote:FireClient(session.Player1, "TradeUpdated", session.Offers, session.Locked) end)
    pcall(function() tradeRemote:FireClient(session.Player2, "TradeUpdated", session.Offers, session.Locked) end)
end

-- Adds a card to the trade offer
function TradingService:OfferCard(player, cardUID)
    local id, session = self:GetSession(player)
    if not session then return false, "No active trade session" end

    if session.Locked[player] then
        return false, "You cannot modify your offer while locked! Unlock first."
    end

    -- Verify player actually owns this card and isn't already offering it
    local profile = PlayerDataManager:GetProfile(player)
    if not profile then return false, "No profile loaded" end

    local hasCard = false
    for _, c in ipairs(profile.Cards) do
        if c.UID == cardUID then
            hasCard = true
            break
        end
    end

    if not hasCard then return false, "You do not own this card!" end

    -- Check if already offered
    for _, uid in ipairs(session.Offers[player]) do
        if uid == cardUID then
            return false, "Card already added to trade!"
        end
    end

    -- Add to offers and reset locks
    table.insert(session.Offers[player], cardUID)
    resetLocks(session)

    return true
end

-- Removes a card from the trade offer
function TradingService:RemoveCardOffer(player, cardUID)
    local id, session = self:GetSession(player)
    if not session then return false, "No active trade session" end

    if session.Locked[player] then
        return false, "You cannot modify your offer while locked!"
    end

    local foundIndex = nil
    for i, uid in ipairs(session.Offers[player]) do
        if uid == cardUID then
            foundIndex = i
            break
        end
    end

    if foundIndex then
        table.remove(session.Offers[player], foundIndex)
        resetLocks(session)
        return true
    end

    return false, "Card not found in offers"
end

-- Lock trade offer (cannot change cards once locked, must wait for opponent to lock)
function TradingService:LockOffer(player)
    local id, session = self:GetSession(player)
    if not session then return false, "No active trade session" end

    session.Locked[player] = true

    pcall(function() tradeRemote:FireClient(session.Player1, "TradeUpdated", session.Offers, session.Locked) end)
    pcall(function() tradeRemote:FireClient(session.Player2, "TradeUpdated", session.Offers, session.Locked) end)

    return true
end

-- Unlock trade offer to add/remove cards
function TradingService:UnlockOffer(player)
    local id, session = self:GetSession(player)
    if not session then return false, "No active trade session" end

    session.Locked[player] = false
    resetLocks(session)

    return true
end

-- Confirms the trade. If both players confirm and are locked, starts countdown
function TradingService:ConfirmTrade(player)
    local id, session = self:GetSession(player)
    if not session then return false, "No active trade session" end

    if not session.Locked[session.Player1] or not session.Locked[session.Player2] then
        return false, "Both players must lock their offers before confirming!"
    end

    session.Confirmed[player] = true

    pcall(function() tradeRemote:FireClient(session.Player1, "TradeConfirmedState", session.Confirmed) end)
    pcall(function() tradeRemote:FireClient(session.Player2, "TradeConfirmedState", session.Confirmed) end)

    -- If both confirmed, run the 3-second secure countdown
    if session.Confirmed[session.Player1] and session.Confirmed[session.Player2] then
        self:StartCountdown(session)
    end

    return true
end

-- Countdown timer before finalizing trade
function TradingService:StartCountdown(session)
    if session.CountdownActive then return end
    session.CountdownActive = true

    session.CountdownThread = task.spawn(function()
        for count = 3, 1, -1 do
            pcall(function() tradeRemote:FireClient(session.Player1, "CountdownTick", count) end)
            pcall(function() tradeRemote:FireClient(session.Player2, "CountdownTick", count) end)
            task.wait(1)
        end

        -- Execute Trade!
        self:CommitTrade(session)
    end)
end

-- Safely exchange items and complete trade
function TradingService:CommitTrade(session)
    self.ActiveSessions[session.ID] = nil

    local p1 = session.Player1
    local p2 = session.Player2

    -- Verify that both players are still in-game and connected!
    if not p1 or not p1.Parent or not p2 or not p2.Parent then
        self:CancelTrade(p1)
        return
    end

    local p1Profile = PlayerDataManager:GetProfile(p1)
    local p2Profile = PlayerDataManager:GetProfile(p2)

    if not p1Profile or not p2Profile then
        pcall(function() tradeRemote:FireClient(p1, "TradeFailed", "Failed to load player profiles.") end)
        pcall(function() tradeRemote:FireClient(p2, "TradeFailed", "Failed to load player profiles.") end)
        return
    end

    -- Verify that all cards in the offers are still owned by the respective players
    local function verifyOwnership(player, offers, profile)
        for _, uid in ipairs(offers) do
            local found = false
            for _, c in ipairs(profile.Cards) do
                if c.UID == uid then
                    found = true
                    break
                end
            end
            if not found then return false end
        end
        return true
    end

    if not verifyOwnership(p1, session.Offers[p1], p1Profile) or not verifyOwnership(p2, session.Offers[p2], p2Profile) then
        pcall(function() tradeRemote:FireClient(p1, "TradeFailed", "One of the offered cards is no longer available in the inventory.") end)
        pcall(function() tradeRemote:FireClient(p2, "TradeFailed", "One of the offered cards is no longer available in the inventory.") end)
        return
    end

    -- Perform exchange
    local function transferCards(fromPlayer, toPlayer, offers, fromProfile, toProfile)
        for _, uid in ipairs(offers) do
            -- Find card index
            local cardIndex = nil
            local cardData = nil
            for i, c in ipairs(fromProfile.Cards) do
                if c.UID == uid then
                    cardIndex = i
                    cardData = c
                    break
                end
            end

            if cardIndex and cardData then
                -- Remove from owner
                table.remove(fromProfile.Cards, cardIndex)
                if fromProfile.EquippedCardUID == uid then
                    fromProfile.EquippedCardUID = (#fromProfile.Cards > 0) and fromProfile.Cards[1].UID or nil
                end

                -- Add to receiver
                table.insert(toProfile.Cards, cardData)
            end
        end
    end

    transferCards(p1, p2, session.Offers[p1], p1Profile, p2Profile)
    transferCards(p2, p1, session.Offers[p2], p2Profile, p1Profile)

    -- Trigger Quests
    p1Profile.Stats.TotalTrades = p1Profile.Stats.TotalTrades + 1
    p2Profile.Stats.TotalTrades = p2Profile.Stats.TotalTrades + 1

    PlayerDataManager:IncrementQuestProgress(p1, "Trade", 1)
    PlayerDataManager:IncrementQuestProgress(p2, "Trade", 1)

    PlayerDataManager:CheckCollectionCompletion(p1)
    PlayerDataManager:CheckCollectionCompletion(p2)

    PlayerDataManager:CheckTitleRequirements(p1)
    PlayerDataManager:CheckTitleRequirements(p2)

    -- Notify complete!
    pcall(function() tradeRemote:FireClient(p1, "TradeCompleted") end)
    pcall(function() tradeRemote:FireClient(p2, "TradeCompleted") end)
end

-- Cancel / Decline Trade
function TradingService:CancelTrade(player)
    local id, session = self:GetSession(player)
    if not session then return end

    self.ActiveSessions[id] = nil

    if session.CountdownThread then
        pcall(function() task.cancel(session.CountdownThread) end)
    end

    -- Notify both players
    if session.Player1 and session.Player1.Parent then
        pcall(function()
            tradeRemote:FireClient(session.Player1, "TradeCancelled", "Trade was cancelled.")
        end)
    end
    if session.Player2 and session.Player2.Parent then
        pcall(function()
            tradeRemote:FireClient(session.Player2, "TradeCancelled", "Trade was cancelled.")
        end)
    end
end

-- Start background task to clean up old stale trades (older than 5 minutes)
task.spawn(function()
    while true do
        task.wait(15)
        local now = os.time()
        for id, session in pairs(TradingService.ActiveSessions) do
            if now - (session.CreatedAt or 0) > 300 then
                TradingService:CancelTrade(session.Player1)
            end
        end
    end
end)

return TradingService
