local _, ns = ...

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

-- Auctionator searches everything added so far, the normal auction house only takes one name
function ns.searchAuctions(itemID)
    local name = C_Item.GetItemNameByID(itemID)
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
