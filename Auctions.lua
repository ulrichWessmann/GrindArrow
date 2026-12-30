local _, ns = ...

local WEAPON_CLASS, ARMOR_CLASS = 2, 4

-- Four names are in Auctionator's list of random stats twice. The numbers it has first only exist on one item each,
-- these are the ones that all other gear uses: of Intellect, of Spirit, of Stamina and of the Owl
local COMMON_SUFFIXES = { 12729, 12730, 12731, 12720 }

-- Items added with right-click while the auction house is open
local searchNames = {}

local function hasAuctionator()
    return Auctionator and Auctionator.API and Auctionator.API.v1
end

local function hasAuctioneer()
    return AucAdvanced and AucAdvanced.API and AucAdvanced.API.GetMarketValue
end

function ns.hasPrices()
    return (hasAuctionator() or hasAuctioneer()) and true or false
end

-- Auction house price of one item in gold, from Auctionator or else Auctioneer
function ns.getLivePrice(itemID)
    local copper
    if hasAuctionator() then
        copper = Auctionator.API.v1.GetAuctionPriceByItemID("GrindArrow", itemID)
    end
    if not copper and hasAuctioneer() then
        copper = AucAdvanced.API.GetMarketValue(itemID)
    end

    return copper and copper / 10000
end

local function isGear(itemID)
    local class = select(6, C_Item.GetItemInfoInstant(itemID))

    return class == WEAPON_CLASS or class == ARMOR_CLASS
end

-- The bonus that gives an item its random stats, by Auctionator's number for the name ("of the Monkey" is 51)
local function getSuffixBonuses()
    local bonuses = {}
    for bonus, suffix in pairs(Auctionator.Utilities.SuffixBonusIDs or {}) do
        bonuses[suffix] = COMMON_SUFFIXES[suffix] or bonus
    end

    return bonuses
end

-- Auctionator stores prices by item ID, or by gr:itemID:suffix for items with random stats
local function readPriceKey(key, bonuses)
    local itemID, suffix = key:match("^gr:(%d+):(%d+)$")
    if suffix then
        local bonus = bonuses[tonumber(suffix)]

        return tonumber(itemID), bonus and "item:" .. itemID .. string.rep(":", 12) .. "1:" .. bonus, true
    end

    return tonumber(key), "item:" .. key, false
end

function ns.canReadScans()
    return hasAuctionator() and Auctionator.Database and Auctionator.Database.db and true or false
end

-- All weapons and armor Auctionator has seen in the last days, with the lowest price in gold
function ns.getScannedGear(maxDays)
    local found, hasRandomStats, gear = {}, {}, {}
    if not ns.canReadScans() then
        return gear
    end

    local database = Auctionator.Database
    local bonuses = getSuffixBonuses()

    for key in pairs(database.db) do
        local itemID, link, randomStats = readPriceKey(key, bonuses)
        local days = itemID and link and isGear(itemID) and database:GetPriceAge(key)
        if days and days <= maxDays then
            hasRandomStats[itemID] = hasRandomStats[itemID] or randomStats
            table.insert(found, { id = itemID, link = link, price = database:GetPrice(key) / 10000, days = days, randomStats = randomStats })
        end
    end

    -- Items with random stats also have a price without them, but nobody can sell those
    for _, item in ipairs(found) do
        if item.randomStats or not hasRandomStats[item.id] then
            table.insert(gear, item)
        end
    end

    return gear
end

-- Runs the function every time Auctionator has new prices
function ns.onNewPrices(callback)
    if hasAuctionator() and Auctionator.API.v1.RegisterForDBUpdate then
        Auctionator.API.v1.RegisterForDBUpdate("GrindArrow", callback)
    end
end

function ns.isAuctionHouseOpen()
    return AuctionHouseFrame and AuctionHouseFrame:IsShown() or false
end

local function addSearchName(name)
    for _, searchName in ipairs(searchNames) do
        if searchName == name then
            return
        end
    end

    table.insert(searchNames, name)
end

-- Takes an item ID or link. Auctionator searches everything added so far, the normal auction house only takes one name
function ns.searchAuctions(item)
    local name = C_Item.GetItemNameByID(item)
    if not name or not ns.isAuctionHouseOpen() then
        return
    end

    if hasAuctionator() then
        addSearchName(name)
        Auctionator.API.v1.MultiSearchExact("GrindArrow", searchNames)
        return
    end

    AuctionHouseFrame.SearchBar:SetSearchText(name)
    AuctionHouseFrame.SearchBar:StartSearch()
end

local events = CreateFrame("Frame")
events:RegisterEvent("AUCTION_HOUSE_CLOSED")
events:SetScript("OnEvent", function()
    searchNames = {}
end)
