local _, ns = ...

local WORLD_DROP_LINES = 4
local WORLD_DROP_LEVEL_RANGE = 2

-- Zones that belong to a faction. On PvP realms the other one can be attacked there at any time
local TERRITORIES = {
    [1411] = "Horde", -- Durotar
    [1412] = "Horde", -- Mulgore
    [1413] = "Horde", -- The Barrens
    [1420] = "Horde", -- Tirisfal Glades
    [1421] = "Horde", -- Silverpine Forest
    [1426] = "Alliance", -- Dun Morogh
    [1429] = "Alliance", -- Elwynn Forest
    [1432] = "Alliance", -- Loch Modan
    [1436] = "Alliance", -- Westfall
    [1438] = "Alliance", -- Teldrassil
    [1439] = "Alliance", -- Darkshore
}

-- The faction that owns the zone of a camp, or nil if it is the player's own or nobody's
function ns.getEnemyTerritory(camp)
    local owner = TERRITORIES[camp.map]
    if owner ~= UnitFactionGroup("player") then
        return owner
    end
end

function ns.formatGold(gold)
    if gold >= 10 then
        return math.floor(gold + 0.5) .. "g"
    end

    local silver = math.floor(gold * 100 + 0.5)
    if silver < 1 then
        return "under 1s"
    end

    if silver < 100 then
        return silver .. "s"
    end

    if silver % 100 == 0 then
        return silver / 100 .. "g"
    end

    return math.floor(silver / 100) .. "g " .. silver % 100 .. "s"
end

-- Adds the auction house price of an item, if it is known
function ns.addPriceLine(tooltip, itemID)
    local live = ns.getLivePrice(itemID)
    if live then
        tooltip:AddDoubleLine("Auction house", ns.formatGold(live), 0.6, 0.6, 0.6, 1, 1, 1)
    end
end

-- Returns true if the guide price had to be used
local function addItemLine(tooltip, item, itemID, r, g, b)
    local live = ns.getLivePrice(itemID)
    if live then
        tooltip:AddDoubleLine(item.name, ns.formatGold(live), r, g, b, 1, 1, 1)
        return false
    end

    if item.price then
        tooltip:AddDoubleLine(item.name, "~" .. ns.formatGold(item.price), r, g, b, 0.6, 0.6, 0.6)
        return true
    end

    tooltip:AddLine(item.name, r, g, b)
    return false
end

local function getWorldDrops(camp)
    local low, high = ns.getCampLevels(camp)
    low = low - WORLD_DROP_LEVEL_RANGE
    high = high + WORLD_DROP_LEVEL_RANGE

    local found = {}
    for _, item in ipairs(ns.worldDrops) do
        if item.level >= low and item.level <= high then
            table.insert(found, { item = item, value = ns.getLivePrice(item.id) or item.price or 0 })
        end
    end

    table.sort(found, function(a, b)
        if a.value == b.value then
            return a.item.id < b.item.id
        end
        return a.value > b.value
    end)

    return found
end

local function addTips(tooltip, tips)
    if not tips.bring and #tips == 0 then
        return
    end

    tooltip:AddLine(" ")
    tooltip:AddLine("Tips")

    if tips.bring then
        local price = ns.getLivePrice(tips.bring.id)
        local details = "level " .. tips.bring.level .. (price and ", " .. ns.formatGold(price) or "")
        tooltip:AddLine("Bring " .. tips.bring.name .. " (" .. details .. "): " .. tips.why .. ".", 0.4, 0.8, 1, true)
    end

    for _, tip in ipairs(tips) do
        tooltip:AddLine(tip, 1, 1, 1, true)
    end
end

function ns.addCampInfo(tooltip, camp)
    local usedGuidePrice = false

    tooltip:SetText(camp.mobs)
    tooltip:AddLine(camp.place .. ", " .. ns.getZoneName(camp.map), 1, 1, 1)

    local territory = ns.getEnemyTerritory(camp)
    if territory then
        tooltip:AddLine(territory .. " territory", 1, 0.3, 0.3)
    end

    tooltip:AddDoubleLine("Mob level", camp.levels, 1, 0.82, 0, 1, 1, 1)

    local color = ns.getDifficultyColor(camp)
    tooltip:AddDoubleLine("Difficulty", ns.difficulties[ns.getDifficulty(camp)].name, 1, 0.82, 0, color[1], color[2], color[3])

    tooltip:AddDoubleLine("Coordinates", camp.x .. ", " .. camp.y, 1, 0.82, 0, 1, 1, 1)
    tooltip:AddDoubleLine("Gold per hour", camp.gold and "~" .. camp.gold or "no data", 1, 0.82, 0, 1, 1, 1)

    if camp.star then
        tooltip:AddLine(" ")
        tooltip:AddLine("Top spot: " .. camp.star, 1, 0.82, 0, true)
        tooltip:AddLine("Measured by Corealis, a Retribution Paladin with buffs.", 0.6, 0.6, 0.6, true)
    end

    addTips(tooltip, camp.tips)

    if camp.drops then
        tooltip:AddLine(" ")
        tooltip:AddLine("Drops here")
        for _, itemID in ipairs(camp.drops) do
            if addItemLine(tooltip, ns.items[itemID], itemID, 1, 1, 1) then
                usedGuidePrice = true
            end
        end
    end

    local worldDrops = getWorldDrops(camp)
    if #worldDrops > 0 then
        tooltip:AddLine(" ")
        tooltip:AddLine("Very rare world drops at this level")
        for index, drop in ipairs(worldDrops) do
            if index > WORLD_DROP_LINES then
                break
            end

            local r, g, b = 0.64, 0.21, 0.93
            if drop.item.quality == 3 then
                r, g, b = 0, 0.44, 0.87
            end

            if addItemLine(tooltip, drop.item, drop.item.id, r, g, b) then
                usedGuidePrice = true
            end
        end
    end

    ns.addQuestInfo(tooltip, camp)

    if camp.note then
        tooltip:AddLine(" ")
        tooltip:AddLine(camp.note, 1, 0.82, 0, true)
    end

    if usedGuidePrice then
        tooltip:AddLine(" ")
        tooltip:AddLine("~ Guide price. Scan with Auctionator for your own.", 0.6, 0.6, 0.6, true)
    end
end
