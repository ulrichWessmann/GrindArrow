local _, ns = ...

local UPDATE_INTERVAL = 1
local COLUMNS = 5
local CELL_WIDTH, CELL_HEIGHT = 60, 62
local ICON_SIZE = 36
local MAX_ICONS = 12
local PRICE_INTERVAL = 60

-- Budget takes the cheapest that still gives this part of what the best one gives
local BUDGET_SHARE = 0.5

local MAIN_HAND, OFF_HAND = 16, 17
local WEAPON_CLASS = 2

-- Any Well Fed buff has this spell's name
local WELL_FED_SPELL = 19705

-- Axes, polearms, swords and daggers take sharpening stones, maces take weightstones
local STONES = { [0] = "sharp", [1] = "sharp", [4] = "blunt", [5] = "blunt", [6] = "sharp", [7] = "sharp", [8] = "sharp", [15] = "sharp" }

-- What each role wants, most useful first
local ROLE_SLOTS = {
    melee = { "mainFood", "attackFood", "poison", "stone", "agility", "strength", "attackPower", "health", "stamina", "armor" },
    ranged = { "mainFood", "attackFood", "stone", "agility", "intellect", "health", "stamina", "armor" },
    caster = { "mainFood", "spellFood", "oil", "spellPower", "intellect", "spirit", "manaRegen", "health", "stamina", "armor" },
}
local ROLES = { "melee", "ranged", "caster" }
local ROLE_NAMES = { melee = "Melee", ranged = "Ranged", caster = "Caster" }
local CLASS_ROLES = { HUNTER = "ranged", MAGE = "caster", PRIEST = "caster", WARLOCK = "caster" }
local STRENGTH_CLASSES = { WARRIOR = true, PALADIN = true, SHAMAN = true }

local LABELS = {
    strengthFood = "Str food", agilityFood = "Agi food", intellectFood = "Int food", attackFood = "AP food",
    spellFood = "SP food", agility = "Agility", strength = "Strength", attackPower = "Attack",
    spellPower = "Spell", intellect = "Intellect", spirit = "Spirit", manaRegen = "Mana", health = "Health",
    stamina = "Stamina", armor = "Armor",
}

local icons = {}
local prices, pricesAt = {}, 0

local window = CreateFrame("Frame", "GrindArrowBuffFrame", UIParent, "BackdropTemplate")
window:SetSize(COLUMNS * CELL_WIDTH + 20, 200)
window:SetPoint("CENTER", UIParent, "CENTER", 0, -120)
window:SetFrameStrata("DIALOG")
window:SetMovable(true)
window:SetClampedToScreen(true)
window:EnableMouse(true)
window:RegisterForDrag("LeftButton")
window:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
window:Hide()

local title = window:CreateFontString(nil, "ARTWORK", "GameFontNormal")
title:SetPoint("TOPLEFT", 12, -11)
title:SetText("Buffs")

local roleButton = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
roleButton:SetSize(80, 20)
roleButton:SetPoint("TOP", -42, -7)

local budgetButton = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
budgetButton:SetSize(80, 20)
budgetButton:SetPoint("TOP", 42, -7)

local closeButton = CreateFrame("Button", nil, window, "UIPanelCloseButton")
closeButton:SetPoint("TOPRIGHT", 0, 0)

local function getRole()
    local _, class = UnitClass("player")

    return GrindArrowDB.buffRole or CLASS_ROLES[class] or "melee"
end

local function getMainStatFood()
    local _, class = UnitClass("player")

    if getRole() == "caster" then
        return "intellectFood"
    end
    if getRole() == "melee" and STRENGTH_CLASSES[class] then
        return "strengthFood"
    end

    return "agilityFood"
end

local function getRequiredLevel(entry)
    local level = select(5, C_Item.GetItemInfo(entry.id))

    return level and level > 0 and level or entry.level
end

-- Every buff on the player: when it ends by spell ID, and by name for food
local function readAuras()
    local auras = {}

    for index = 1, 255 do
        local aura = C_UnitAuras.GetAuraDataByIndex("player", index, "HELPFUL")
        if not aura then
            break
        end

        if not issecretvalue(aura.spellId) then
            auras[aura.spellId] = aura.expirationTime
            auras[aura.name] = aura.expirationTime
        end
    end

    return auras
end

local function isBudget()
    return GrindArrowDB.buffBudget and ns.hasPrices()
end

-- Price for an hour of the buff, looked up once a minute
local function getHourPrice(entry)
    if GetTime() - pricesAt >= PRICE_INTERVAL then
        prices, pricesAt = {}, GetTime()
    end
    if prices[entry.id] == nil then
        prices[entry.id] = ns.getLivePrice(entry.id) or false
    end

    return prices[entry.id] and prices[entry.id] * 60 / (entry.minutes or 60)
end

local function canUse(entry, critTaken)
    return ns.getLevel() >= getRequiredLevel(entry) and not (entry.crit and critTaken)
end

local function findBudgetEntry(list, best, critTaken)
    local cheapest, cheapestPrice

    for _, entry in ipairs(list) do
        local price = canUse(entry, critTaken) and entry.value >= best.value * BUDGET_SHARE and getHourPrice(entry)
        if price and (not cheapest or price < cheapestPrice or price == cheapestPrice and entry.value > cheapest.value) then
            cheapest, cheapestPrice = entry, price
        end
    end

    return cheapest
end

-- The first stronger one that needs a higher level
local function findUpgrade(list, best, critTaken)
    local upgrade, upgradeLevel

    for _, entry in ipairs(list) do
        local level = getRequiredLevel(entry)
        if level > ns.getLevel() and entry.value > best.value and not (entry.crit and critTaken) then
            if not upgrade or level < upgradeLevel or level == upgradeLevel and entry.value > upgrade.value then
                upgrade, upgradeLevel = entry, level
            end
        end
    end

    return upgrade
end

-- best = strongest for the level, pick = the one to get (cheaper in budget mode), owned = the one to use from the
-- bags, active = the one that is already on, upgrade = the next one to level for
local function findEntries(list, auras, critTaken)
    local best, owned, active, activeEnds

    for _, entry in ipairs(list) do
        local _, spellID = C_Item.GetItemSpell(entry.id)
        local ends = spellID and auras[spellID]
        if ends and (not active or entry.value > active.value) then
            active, activeEnds = entry, ends
        end

        if canUse(entry, critTaken) then
            if not best or entry.value > best.value then
                best = entry
            end
            if C_Item.GetItemCount(entry.id) > 0 and (not owned or entry.value > owned.value) then
                owned = entry
            end
        end
    end

    local pick = best and isBudget() and findBudgetEntry(list, best, critTaken) or best
    if pick and C_Item.GetItemCount(pick.id) > 0 then
        owned = pick
    end

    local upgrade = best and findUpgrade(list, best, critTaken)

    return { best = best, pick = pick, owned = owned, active = active, activeEnds = activeEnds, upgrade = upgrade }
end

-- Poisons count as an imbue, stones and oils as a temporary enchantment. Both fit on one weapon
local function getWeaponEnchantEnd(hand, enchantType)
    local weaponSlot = hand == MAIN_HAND and Enum.WeaponSlot.MainHand or Enum.WeaponSlot.OffHand

    for _, enchant in ipairs(C_Item.GetWeaponEnchantInfo(weaponSlot) or {}) do
        if enchant.hasEnchant and enchant.enchantType == enchantType then
            return GetTime() + enchant.timeLeft / 1000
        end
    end
end

local function getWeaponType(hand)
    local itemID = GetInventoryItemID("player", hand)
    if not itemID then
        return
    end

    local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)

    return classID == WEAPON_CLASS and subclassID
end

local function addWeaponBuff(buffs, listName, label, hand, enchantType)
    local found = findEntries(ns.consumables[listName], {})
    if not found.pick then
        return
    end

    local ends = getWeaponEnchantEnd(hand, enchantType)
    table.insert(buffs, {
        entry = found.owned or found.pick,
        pick = found.pick,
        best = found.best,
        upgrade = found.upgrade,
        label = (hand == MAIN_HAND and "MH " or "OH ") .. label,
        ready = found.owned and not ends,
        ends = ends,
        hand = hand,
    })
end

local function addWeaponBuffs(buffs, slot)
    local _, class = UnitClass("player")

    for _, hand in ipairs({ MAIN_HAND, OFF_HAND }) do
        local weaponType = getWeaponType(hand)
        if weaponType then
            if slot == "stone" and STONES[weaponType] then
                addWeaponBuff(buffs, STONES[weaponType], "stone", hand, Enum.ItemEnchantType.Temporary)
            elseif slot == "poison" and class == "ROGUE" then
                addWeaponBuff(buffs, "poison", "poison", hand, Enum.ItemEnchantType.Imbue)
            elseif slot == "oil" and hand == MAIN_HAND then
                addWeaponBuff(buffs, "oil", "oil", hand, Enum.ItemEnchantType.Temporary)
            end
        end
    end
end

-- Only one food buff can be active, so all food counts as active while Well Fed
local function addFood(buffs, listName, auras)
    local found = findEntries(ns.consumables[listName], {})
    if not found.pick then
        return
    end

    local ends = auras[C_Spell.GetSpellName(WELL_FED_SPELL) or "Well Fed"]
    table.insert(buffs, {
        entry = found.owned or found.pick,
        pick = found.pick,
        best = found.best,
        upgrade = found.upgrade,
        label = LABELS[listName],
        ready = found.owned and not ends,
        ends = ends,
        isFood = true,
    })
end

local function isCovered(buffs, slot, value)
    for _, buff in ipairs(buffs) do
        if buff.ready or buff.ends then
            for _, entry in ipairs(ns.consumables[slot]) do
                if entry.id == buff.entry.id and entry.value >= value then
                    return true
                end
            end
        end
    end

    return false
end

local function hasCrit(buffs)
    for _, buff in ipairs(buffs) do
        if buff.entry.crit and (buff.ready or buff.ends) then
            return true
        end
    end

    return false
end

local function addStat(buffs, slot, auras)
    local found = findEntries(ns.consumables[slot], auras, hasCrit(buffs))
    local owned, active = found.owned, found.active
    local entry = owned or found.pick
    local ends

    -- Something good enough is already active
    if active and (not owned or active.value >= math.min(owned.value, found.pick.value)) then
        entry, ends = active, found.activeEnds
    end

    -- One elixir can raise two stats
    if not entry or isCovered(buffs, slot, entry.value) then
        return
    end

    table.insert(buffs, {
        entry = entry,
        pick = found.pick or entry,
        best = found.best or entry,
        upgrade = found.upgrade,
        label = LABELS[slot],
        ready = owned and not ends,
        ends = ends,
    })
end

-- A mage's own Arcane Intellect takes the place of an Intellect elixir or scroll
local function hasOwnBuff(slot)
    local _, class = UnitClass("player")

    return slot == "intellect" and class == "MAGE"
end

local function collectBuffs()
    local buffs = {}
    local auras = readAuras()

    for _, slot in ipairs(ROLE_SLOTS[getRole()]) do
        if slot == "stone" or slot == "poison" or slot == "oil" then
            addWeaponBuffs(buffs, slot)
        elseif slot == "mainFood" then
            addFood(buffs, getMainStatFood(), auras)
        elseif slot == "attackFood" or slot == "spellFood" then
            addFood(buffs, slot, auras)
        elseif not hasOwnBuff(slot) then
            addStat(buffs, slot, auras)
        end
    end

    return buffs
end

local function formatTime(seconds)
    if seconds >= 60 then
        return math.floor(seconds / 60 + 0.5) .. "m"
    end

    return math.max(0, math.floor(seconds)) .. "s"
end

local function getItemName(entry)
    return C_Item.GetItemNameByID(entry.id) or "loading"
end

-- What to buy: the icon's own item, unless something else is recommended
local function getItemToBuy(buff)
    return buff.pick.value ~= buff.entry.value and buff.pick or buff.entry
end

local function addItemNote(label, entry)
    GameTooltip:AddLine(label .. ": " .. getItemName(entry), 0.6, 0.6, 0.6)
    ns.addPriceLine(GameTooltip, entry.id)
end

local function showTooltip(icon)
    local buff = icon.buff
    GameTooltip:SetOwner(icon, "ANCHOR_RIGHT")
    GameTooltip:SetItemByID(buff.entry.id)
    GameTooltip:AddLine(" ")

    if buff.ends and buff.isFood then
        GameTooltip:AddLine("Already Well Fed, only one food counts", 0.25, 1, 0.25)
    elseif buff.ends then
        GameTooltip:AddLine("Active", 0.25, 1, 0.25)
    elseif buff.ready then
        GameTooltip:AddLine("Click to use", 1, 0.82, 0)
    else
        GameTooltip:AddLine("Not in your bags", 1, 0.25, 0.25)
    end

    if isBudget() and buff.pick.value ~= buff.entry.value then
        addItemNote("Budget pick", buff.pick)
    end
    if buff.best.value > buff.entry.value then
        addItemNote("Best for your level", buff.best)
    end
    if buff.upgrade then
        local level = getRequiredLevel(buff.upgrade)
        GameTooltip:AddLine("Next upgrade: level " .. level .. ", " .. getItemName(buff.upgrade), 0.6, 0.6, 0.6)
    end
    if ns.isAuctionHouseOpen() then
        GameTooltip:AddLine("Right-click to search for " .. getItemName(getItemToBuy(buff)), 0.4, 0.8, 1)
    end
    GameTooltip:Show()
end

local function updateIcon(icon, buff)
    icon.buff = buff
    icon.texture:SetTexture(C_Item.GetItemIconByID(buff.entry.id))
    icon.texture:SetDesaturated(not buff.ready and not buff.ends)
    icon.texture:SetAlpha((buff.ready or buff.ends) and 1 or 0.45)
    icon.label:SetText(buff.label)

    local count = C_Item.GetItemCount(buff.entry.id)
    icon.count:SetText(count > 0 and count or "")
    icon.time:SetText(buff.ends and buff.ends > 0 and formatTime(buff.ends - GetTime()) or "")

    if buff.ends then
        icon.border:SetColorTexture(0.25, 1, 0.25, 1)
    elseif buff.ready then
        icon.border:SetColorTexture(1, 0.8, 0.1, 1)
    else
        icon.border:SetColorTexture(0.3, 0.3, 0.3, 1)
    end

    -- Nothing happens on a click while the buff is active, so none is wasted
    icon:SetAttribute("type1", buff.ready and "item" or nil)
    icon:SetAttribute("item", "item:" .. buff.entry.id)
    icon:SetAttribute("target-slot", buff.hand)
    icon:Show()
end

-- The icons use items, and the game does not let those change in combat
local function update()
    if InCombatLockdown() or not window:IsShown() then
        return
    end

    local buffs = collectBuffs()
    for index, icon in ipairs(icons) do
        if buffs[index] then
            updateIcon(icon, buffs[index])
        else
            icon:Hide()
        end
    end

    roleButton:SetText(ROLE_NAMES[getRole()])
    budgetButton:SetText(isBudget() and "Budget" or "Best")
    budgetButton:SetShown(ns.hasPrices())
    window:SetHeight(math.ceil(math.min(#buffs, MAX_ICONS) / COLUMNS) * CELL_HEIGHT + 46)
end

local function createIcon(index)
    local column = (index - 1) % COLUMNS
    local row = math.floor((index - 1) / COLUMNS)

    local icon = CreateFrame("Button", "GrindArrowBuffIcon" .. index, window, "SecureActionButtonTemplate")
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    icon:SetPoint("TOPLEFT", 10 + column * CELL_WIDTH + (CELL_WIDTH - ICON_SIZE) / 2, -38 - row * CELL_HEIGHT)
    icon:RegisterForClicks("AnyUp", "AnyDown")

    icon.border = icon:CreateTexture(nil, "BACKGROUND")
    icon.border:SetPoint("TOPLEFT", -2, 2)
    icon.border:SetPoint("BOTTOMRIGHT", 2, -2)

    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints()

    icon.count = icon:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    icon.count:SetPoint("BOTTOMRIGHT", -1, 1)

    icon.time = icon:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    icon.time:SetPoint("TOP", 0, -1)

    icon.label = icon:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    icon.label:SetPoint("TOP", icon, "BOTTOM", 0, -4)

    icon:SetScript("PostClick", function(_, button, down)
        if button == "RightButton" and not down and ns.isAuctionHouseOpen() then
            ns.searchAuctions(getItemToBuy(icon.buff).id)
        end
    end)
    icon:SetScript("OnEnter", showTooltip)
    icon:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    icon:Hide()

    return icon
end

function ns.updateBuffOpacity()
    window:SetBackdropColor(0.05, 0.05, 0.05, ns.getModalOpacity())
    window:SetBackdropBorderColor(1, 0.8, 0.1, ns.getModalOpacity())
end

function ns.toggleBuffWindow()
    if InCombatLockdown() then
        print("|cff40ff40GrindArrow:|r the buffs window can not open or close in combat.")
        return
    end

    window:SetShown(not window:IsShown())
    update()
end

function ns.initBuffs()
    for index = 1, MAX_ICONS do
        table.insert(icons, createIcon(index))
    end

    -- Names, icons and required levels come from the server
    for _, list in pairs(ns.consumables) do
        for _, entry in ipairs(list) do
            C_Item.RequestLoadItemDataByID(entry.id)
        end
    end

    local saved = GrindArrowDB.buffPosition
    if saved then
        window:ClearAllPoints()
        window:SetPoint(saved.point, UIParent, saved.relativePoint, saved.x, saved.y)
    end

    ns.updateBuffOpacity()
    C_Timer.NewTicker(UPDATE_INTERVAL, update)
end

roleButton:SetScript("OnClick", function()
    for index, role in ipairs(ROLES) do
        if role == getRole() then
            GrindArrowDB.buffRole = ROLES[index % #ROLES + 1]
            break
        end
    end
    update()
end)

budgetButton:SetScript("OnClick", function()
    GrindArrowDB.buffBudget = not GrindArrowDB.buffBudget
    update()
end)

budgetButton:SetScript("OnEnter", function()
    GameTooltip:SetOwner(budgetButton, "ANCHOR_RIGHT")
    GameTooltip:SetText("Best or budget")
    GameTooltip:AddLine("Budget shows the cheapest one on the auction house that gives at least half of what the best one gives.", 1, 1, 1, true)
    GameTooltip:Show()
end)

budgetButton:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

closeButton:SetScript("OnClick", ns.toggleBuffWindow)

window:SetScript("OnDragStart", function()
    if not InCombatLockdown() then
        window:StartMoving()
    end
end)

window:SetScript("OnDragStop", function()
    if InCombatLockdown() then
        return
    end

    window:StopMovingOrSizing()
    local point, _, relativePoint, x, y = window:GetPoint()
    GrindArrowDB.buffPosition = { point = point, relativePoint = relativePoint, x = x, y = y }
end)

-- Combat locks the window, so let go of it before that happens
window:RegisterEvent("PLAYER_REGEN_DISABLED")
window:SetScript("OnEvent", function()
    window:StopMovingOrSizing()
end)
