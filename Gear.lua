local _, ns = ...

-- Older prices are left out, the item is probably gone
ns.GEAR_PRICE_DAYS = 2

local BATCH_SIZE, BATCH_INTERVAL = 100, 0.02
local LOAD_SECONDS = 15
local MAX_CHOICES = 10
local DEFAULT_MAX_PRICE = 5

local WEAPON_CLASS, SHIELD = 2, 6
local FINGER, OTHER_FINGER, TRINKET, OTHER_TRINKET = 11, 12, 13, 14
local MAIN_HAND, OFF_HAND, RANGED = 16, 17, 18

-- The stats to choose from. worth makes them comparable: what one point takes up on an item, with Strength as 1.
-- The game gives crit, hit and the like as a rating, percent is the rating for 1%
ns.gearStats = {
    { key = "strength", name = "Strength", short = "Str", worth = 1, fields = { "ITEM_MOD_STRENGTH_SHORT" } },
    { key = "agility", name = "Agility", short = "Agi", worth = 1, fields = { "ITEM_MOD_AGILITY_SHORT" } },
    { key = "stamina", name = "Stamina", short = "Sta", worth = 1, fields = { "ITEM_MOD_STAMINA_SHORT" } },
    { key = "intellect", name = "Intellect", short = "Int", worth = 1, fields = { "ITEM_MOD_INTELLECT_SHORT" } },
    { key = "spirit", name = "Spirit", short = "Spi", worth = 1, fields = { "ITEM_MOD_SPIRIT_SHORT" } },
    { key = "damage", name = "Weapon DPS", short = "DPS", worth = 7, fields = { "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" } },
    { key = "attackPower", name = "Attack power", short = "AP", worth = 0.5, fields = { "ITEM_MOD_ATTACK_POWER_SHORT", "ITEM_MOD_MELEE_ATTACK_POWER_SHORT", "ITEM_MOD_RANGED_ATTACK_POWER_SHORT" } },
    { key = "crit", name = "Crit", short = "crit", worth = 1, percent = 14, fields = { "ITEM_MOD_CRIT_RATING_SHORT", "ITEM_MOD_CRIT_MELEE_RATING_SHORT", "ITEM_MOD_CRIT_RANGED_RATING_SHORT" } },
    { key = "hit", name = "Hit", short = "hit", worth = 1, percent = 10, fields = { "ITEM_MOD_HIT_RATING_SHORT", "ITEM_MOD_HIT_MELEE_RATING_SHORT", "ITEM_MOD_HIT_RANGED_RATING_SHORT" } },
    { key = "haste", name = "Haste", short = "haste", worth = 1, percent = 10, fields = { "ITEM_MOD_HASTE_RATING_SHORT" } },
    { key = "spellPower", name = "Spell power", short = "SP", worth = 0.85, fields = { "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT" } },
    { key = "healing", name = "Healing", short = "healing", worth = 0.45, fields = { "ITEM_MOD_SPELL_HEALING_DONE_SHORT", "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT" } },
    { key = "spellCrit", name = "Spell crit", short = "spell crit", worth = 1, percent = 14, fields = { "ITEM_MOD_CRIT_RATING_SHORT", "ITEM_MOD_CRIT_SPELL_RATING_SHORT" } },
    { key = "spellHit", name = "Spell hit", short = "spell hit", worth = 1, percent = 10, fields = { "ITEM_MOD_HIT_RATING_SHORT", "ITEM_MOD_HIT_SPELL_RATING_SHORT" } },
    { key = "manaRegen", name = "Mana regen", short = "mp5", worth = 2.5, fields = { "ITEM_MOD_MANA_REGENERATION_SHORT", "ITEM_MOD_POWER_REGEN0_SHORT" } },
    { key = "armor", name = "Armor", short = "armor", worth = 0.1, fields = { "RESISTANCE0_NAME" } },
    { key = "defense", name = "Defense", short = "defense", worth = 1.5, fields = { "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT" } },
    { key = "dodge", name = "Dodge", short = "dodge", worth = 1, percent = 12, fields = { "ITEM_MOD_DODGE_RATING_SHORT" } },
    { key = "parry", name = "Parry", short = "parry", worth = 1, percent = 15, fields = { "ITEM_MOD_PARRY_RATING_SHORT" } },
    { key = "block", name = "Block", short = "block", worth = 1, percent = 5, fields = { "ITEM_MOD_BLOCK_RATING_SHORT" } },
}

-- Used until the player picks their own
local CLASS_STATS = {
    DRUID = { "agility", "strength", "attackPower", "stamina" },
    HUNTER = { "damage", "agility", "attackPower", "stamina" },
    MAGE = { "spellPower", "intellect", "stamina", "spirit" },
    PALADIN = { "damage", "strength", "stamina", "intellect" },
    PRIEST = { "spellPower", "spirit", "intellect", "stamina" },
    ROGUE = { "damage", "agility", "attackPower", "stamina" },
    SHAMAN = { "damage", "strength", "agility", "stamina" },
    WARLOCK = { "spellPower", "stamina", "intellect", "spirit" },
    WARRIOR = { "damage", "strength", "stamina", "agility" },
}

-- 1 cloth, 2 leather, 3 mail, 4 plate. Mail and plate are learned at level 40
local BEST_ARMOR = { MAGE = 1, PRIEST = 1, WARLOCK = 1, DRUID = 2, ROGUE = 2, HUNTER = 3, SHAMAN = 3, PALADIN = 4, WARRIOR = 4 }
local BEST_ARMOR_LEVEL = 40
local USES_SHIELD = { PALADIN = true, SHAMAN = true, WARRIOR = true }

-- 0 axe, 1 two-handed axe, 2 bow, 3 gun, 4 mace, 5 two-handed mace, 6 polearm, 7 sword, 8 two-handed sword, 10 staff,
-- 13 fist weapon, 15 dagger, 16 thrown, 18 crossbow, 19 wand
local WEAPONS = {
    DRUID = { 4, 5, 6, 10, 13, 15 },
    HUNTER = { 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 18 },
    MAGE = { 7, 10, 15, 19 },
    PALADIN = { 0, 1, 4, 5, 6, 7, 8 },
    PRIEST = { 4, 10, 15, 19 },
    ROGUE = { 0, 2, 3, 4, 7, 13, 15, 16, 18 },
    SHAMAN = { 0, 1, 4, 5, 10, 13, 15 },
    WARLOCK = { 7, 10, 15, 19 },
    WARRIOR = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 },
}

-- These attack with their ranged weapon, for everyone else only the DPS of melee weapons counts
local USES_RANGED = { HUNTER = true, MAGE = true, PRIEST = true, WARLOCK = true }

local ITEM_SLOTS = {
    INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_CHEST = 5, INVTYPE_ROBE = 5, INVTYPE_WAIST = 6,
    INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_WRIST = 9, INVTYPE_HAND = 10, INVTYPE_CLOAK = 15,
    INVTYPE_FINGER = FINGER, INVTYPE_TRINKET = TRINKET,
    INVTYPE_WEAPON = MAIN_HAND, INVTYPE_WEAPONMAINHAND = MAIN_HAND, INVTYPE_2HWEAPON = MAIN_HAND,
    INVTYPE_WEAPONOFFHAND = OFF_HAND, INVTYPE_SHIELD = OFF_HAND, INVTYPE_HOLDABLE = OFF_HAND,
    INVTYPE_RANGED = RANGED, INVTYPE_RANGEDRIGHT = RANGED, INVTYPE_THROWN = RANGED,
}

ns.gearSlotNames = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet", [9] = "Wrist",
    [10] = "Hands", [FINGER] = "Ring", [TRINKET] = "Trinket", [15] = "Back", [MAIN_HAND] = "Main hand",
    [OFF_HAND] = "Off hand", [RANGED] = "Ranged",
}

-- gear is ready to compare, unread still needs its level and stats, waiting has asked the server for them
local gear, unread, waiting, requested = {}, {}, {}, {}
local details = {}
local ticker, readUntil

local statsByKey = {}
for _, stat in ipairs(ns.gearStats) do
    statsByKey[stat.key] = stat
end

local function getClass()
    local _, class = UnitClass("player")

    return class
end

-- The chosen stats, most important first
function ns.getGearPriority()
    return GrindArrowDB.gearStats or CLASS_STATS[getClass()]
end

-- Adds a stat at the end, or takes it out
function ns.toggleGearStat(key)
    local priority = {}
    local removed = false

    for _, chosen in ipairs(ns.getGearPriority()) do
        if chosen == key then
            removed = true
        else
            table.insert(priority, chosen)
        end
    end

    if not removed then
        table.insert(priority, key)
    end

    GrindArrowDB.gearStats = priority
end

function ns.resetGearStats()
    GrindArrowDB.gearStats = nil
end

function ns.getGearMaxPrice()
    return GrindArrowDB.gearMaxPrice or DEFAULT_MAX_PRICE
end

function ns.setGearMaxPrice(gold)
    GrindArrowDB.gearMaxPrice = gold
end

local function canWear(itemID)
    local class = getClass()
    local _, _, _, equipLocation, _, itemClass, itemType = C_Item.GetItemInfoInstant(itemID)

    if not ITEM_SLOTS[equipLocation] then
        return false
    end

    if itemClass == WEAPON_CLASS then
        return tContains(WEAPONS[class], itemType)
    end

    if itemType == SHIELD then
        return USES_SHIELD[class]
    end

    local best = BEST_ARMOR[class]
    if best >= 3 and ns.getLevel() < BEST_ARMOR_LEVEL then
        best = best - 1
    end

    return itemType <= best
end

local function isRed(color)
    return color and color.r > 0.9 and color.g < 0.3 and color.b < 0.3
end

-- The tooltip shows what the player is missing in red, like a weapon skill or a profession
local function hasRedText(link)
    local tooltip = C_TooltipInfo.GetHyperlink(link)
    if not tooltip then
        return false
    end

    for _, line in ipairs(tooltip.lines) do
        if isRed(line.leftColor) or line.rightText and isRed(line.rightColor) then
            return true
        end
    end

    return false
end

-- Half the damage of an off hand weapon counts, because it hits for half
local function getDamageShare(slot)
    if USES_RANGED[getClass()] then
        return slot == RANGED and 1 or 0
    end
    if slot == OFF_HAND then
        return 0.5
    end

    return slot == MAIN_HAND and 1 or 0
end

local function getAmount(stats, stat, slot)
    local amount = 0
    for _, field in ipairs(stat.fields) do
        amount = math.max(amount, stats[field] or 0)
    end

    if stat.key == "damage" then
        amount = amount * getDamageShare(slot)
    end

    return amount
end

-- Every stat counts for half as much as the one before it
local function getScore(stats, slot)
    local score, share = 0, 1

    for _, key in ipairs(ns.getGearPriority()) do
        local stat = statsByKey[key]
        score = score + getAmount(stats, stat, slot) * stat.worth * share
        share = share / 2
    end

    return score
end

local function readWorn(slot)
    local link = GetInventoryItemLink("player", slot)
    local stats = link and C_Item.GetItemStats(link) or {}

    return { slot = slot, stats = stats, score = getScore(stats, slot) }
end

local function getWorseOne(slot, otherSlot)
    local first, second = readWorn(slot), readWorn(otherSlot)

    return second.score < first.score and second or first
end

local function hasTwoHander()
    local itemID = GetInventoryItemID("player", MAIN_HAND)

    return itemID ~= nil and select(4, C_Item.GetItemInfoInstant(itemID)) == "INVTYPE_2HWEAPON"
end

-- What the player wears in each slot. New rings and trinkets take the place of the worse one
local function readAllWorn()
    local worn = {}
    for slot in pairs(ns.gearSlotNames) do
        worn[slot] = readWorn(slot)
    end
    worn[FINGER] = getWorseOne(FINGER, OTHER_FINGER)
    worn[TRINKET] = getWorseOne(TRINKET, OTHER_TRINKET)

    return worn
end

-- The change in the chosen stats, like "+8 Agi  -3 Sta"
local function describeChange(item, slot, replaced)
    local parts = {}

    for _, key in ipairs(ns.getGearPriority()) do
        local stat = statsByKey[key]
        local change = getAmount(item.stats, stat, slot)
        for _, worn in ipairs(replaced) do
            change = change - getAmount(worn.stats, stat, worn.slot)
        end
        if stat.percent then
            change = change / stat.percent
        end

        change = math.floor(change * 10 + 0.5) / 10
        if change ~= 0 then
            local color = change > 0 and "|cff40ff40+" or "|cffff4040"
            table.insert(parts, color .. change .. (stat.percent and "% " or " ") .. stat.short .. "|r")
        end
    end

    return table.concat(parts, "  ")
end

local function addUpgrade(upgrades, item, slot, replaced)
    local gain = getScore(item.stats, slot)
    for _, worn in ipairs(replaced) do
        gain = gain - worn.score
    end

    -- Rounded, so the cheapest comes first when items are just as good
    gain = math.floor(gain * 100 + 0.5) / 100
    if gain > 0 then
        upgrades[slot] = upgrades[slot] or {}
        table.insert(upgrades[slot], { item = item, slot = slot, gain = gain, replaced = replaced })
    end
end

local function addUpgrades(upgrades, item, worn, dualWields, twoHander)
    local slot = ITEM_SLOTS[item.equipLocation]

    if item.equipLocation == "INVTYPE_2HWEAPON" then
        addUpgrade(upgrades, item, slot, { worn[MAIN_HAND], worn[OFF_HAND] })
        return
    end

    -- Nothing fits next to a two-handed weapon, and not everyone can use two weapons
    local canUseOffHand = not twoHander and (dualWields or item.equipLocation ~= "INVTYPE_WEAPONOFFHAND")
    if slot ~= OFF_HAND or canUseOffHand then
        addUpgrade(upgrades, item, slot, { worn[slot] })
    end
    if item.equipLocation == "INVTYPE_WEAPON" and dualWields and not twoHander then
        addUpgrade(upgrades, item, OFF_HAND, { worn[OFF_HAND] })
    end
end

local function isBetterUpgrade(a, b)
    if a.gain ~= b.gain then
        return a.gain > b.gain
    end
    if a.item.price ~= b.item.price then
        return a.item.price < b.item.price
    end

    return a.item.link < b.item.link
end

-- Reading a tooltip takes long, so only the ones that make the list are checked
local function takeUsable(upgrades)
    local choices = {}

    table.sort(upgrades, isBetterUpgrade)
    for _, upgrade in ipairs(upgrades) do
        if not hasRedText(upgrade.item.link) then
            upgrade.change = describeChange(upgrade.item, upgrade.slot, upgrade.replaced)
            table.insert(choices, upgrade)
        end
        if #choices == MAX_CHOICES then
            break
        end
    end

    return choices
end

-- A list per slot with the best upgrades for the level and price, the slot that gains the most first
function ns.findGearUpgrades()
    local upgrades, found = {}, {}
    local worn = readAllWorn()
    local dualWields, twoHander = CanDualWield(), hasTwoHander()
    local maxPrice = ns.getGearMaxPrice()

    for _, item in ipairs(gear) do
        if item.price <= maxPrice and item.level <= ns.getLevel() then
            addUpgrades(upgrades, item, worn, dualWields, twoHander)
        end
    end

    for _, slotUpgrades in pairs(upgrades) do
        local choices = takeUsable(slotUpgrades)
        if #choices > 0 then
            table.insert(found, choices)
        end
    end

    table.sort(found, function(a, b)
        if a[1].gain ~= b[1].gain then
            return a[1].gain > b[1].gain
        end
        return a[1].slot < b[1].slot
    end)

    return found
end

-- Items the game has not seen yet have to come from the server first
local function readDetails(item)
    local known = details[item.link]
    if not known then
        local level = select(5, C_Item.GetItemInfo(item.link))
        local stats = level and C_Item.GetItemStats(item.link)
        if not stats then
            return false
        end

        known = { level = level, stats = stats, equipLocation = select(4, C_Item.GetItemInfoInstant(item.id)) }
        details[item.link] = known
    end

    item.level, item.stats, item.equipLocation = known.level, known.stats, known.equipLocation

    return true
end

local function stopReading()
    ticker:Cancel()
    ticker = nil
    unread, waiting = {}, {}
end

-- Goes through the items a few at a time, so the game does not freeze
local function readBatch()
    for _ = 1, math.min(BATCH_SIZE, #unread) do
        local item = table.remove(unread)
        if readDetails(item) then
            table.insert(gear, item)
        else
            if not requested[item.id] then
                C_Item.RequestLoadItemDataByID(item.id)
                requested[item.id] = true
            end
            table.insert(waiting, item)
        end
    end

    if #unread == 0 then
        unread, waiting = waiting, {}
    end
    if #unread == 0 or GetTime() >= readUntil then
        stopReading()
    end
    ns.updateGearWindow()
end

function ns.getUnreadGear()
    return #unread + #waiting
end

function ns.hasGear()
    return #gear > 0
end

-- Takes the prices from Auctionator's scans and starts reading the items
function ns.readGear()
    if ticker then
        stopReading()
    end

    gear, requested = {}, {}
    for _, item in ipairs(ns.getScannedGear(ns.GEAR_PRICE_DAYS)) do
        if canWear(item.id) then
            if details[item.link] then
                readDetails(item)
                table.insert(gear, item)
            else
                table.insert(unread, item)
            end
        end
    end

    if #unread > 0 then
        readUntil = GetTime() + LOAD_SECONDS
        ticker = C_Timer.NewTicker(BATCH_INTERVAL, readBatch)
    end
end
