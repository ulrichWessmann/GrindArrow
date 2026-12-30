local _, ns = ...

local WIDTH = 440
local STAT_COLUMNS = 5
local STAT_WIDTH, STAT_HEIGHT = 84, 20
local STATS_TOP = -78
local ROW_HEIGHT = 32

local statButtons, rows = {}, {}

-- Which of the upgrades each slot shows, after clicking through them
local picked = {}

local window = CreateFrame("Frame", "GrindArrowGearFrame", UIParent, "BackdropTemplate")
window:SetSize(WIDTH, 200)
window:SetPoint("CENTER")
window:SetFrameStrata("DIALOG")
window:SetMovable(true)
window:SetClampedToScreen(true)
window:EnableMouse(true)
window:RegisterForDrag("LeftButton")
window:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
window:Hide()

local function createText(parent, font, point, x, y)
    local text = parent:CreateFontString(nil, "ARTWORK", font)
    text:SetPoint(point, x, y)

    return text
end

local title = createText(window, "GameFontNormal", "TOPLEFT", 12, -11)
title:SetText("Gear upgrades")

local priceLabel = createText(window, "GameFontHighlightSmall", "TOPLEFT", 12, -38)
priceLabel:SetText("Highest price per item, in gold")

local priceBox = CreateFrame("EditBox", nil, window, "InputBoxTemplate")
priceBox:SetSize(56, 20)
priceBox:SetPoint("TOPLEFT", 190, -33)
priceBox:SetAutoFocus(false)
priceBox:SetMaxLetters(7)

local statLabel = createText(window, "GameFontHighlightSmall", "TOPLEFT", 12, -61)
statLabel:SetText("Stats, most important first. Click to add or remove.")

local resetButton = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
resetButton:SetSize(60, 20)
resetButton:SetPoint("TOPRIGHT", -10, -54)
resetButton:SetText("Reset")

local closeButton = CreateFrame("Button", nil, window, "UIPanelCloseButton")
closeButton:SetPoint("TOPRIGHT", 0, 0)

local statRows = math.ceil(#ns.gearStats / STAT_COLUMNS)
local statusTop = STATS_TOP - statRows * STAT_HEIGHT - 8
local rowsTop = statusTop - 20

local status = createText(window, "GameFontNormalSmall", "TOPLEFT", 12, statusTop)
status:SetWidth(WIDTH - 24)
status:SetJustifyH("LEFT")

local function getPlace(key)
    for place, chosen in ipairs(ns.getGearPriority()) do
        if chosen == key then
            return place
        end
    end
end

local function updateStatButtons()
    for _, button in ipairs(statButtons) do
        local place = getPlace(button.stat.key)
        if place then
            button.text:SetText("|cffffd100" .. place .. "|r " .. button.stat.name)
            button.background:SetColorTexture(0.45, 0.33, 0.05, 0.9)
        else
            button.text:SetText("|cff999999" .. button.stat.name .. "|r")
            button.background:SetColorTexture(0.2, 0.2, 0.2, 0.6)
        end
    end
end

local function getPick(choices)
    local slot = choices[1].slot

    return choices[((picked[slot] or 1) - 1) % #choices + 1]
end

local function updateRow(row, choices)
    local upgrade = getPick(choices)
    local item = upgrade.item
    local name, _, quality = C_Item.GetItemInfo(item.link)
    local red, green, blue = C_Item.GetItemQualityColor(quality)

    row.choices = choices
    row.icon:SetTexture(C_Item.GetItemIconByID(item.id))
    row.name:SetText(name)
    row.name:SetTextColor(red, green, blue)
    row.change:SetText(ns.gearSlotNames[upgrade.slot] .. "  " .. upgrade.change)
    row.price:SetText(ns.formatGold(item.price))
    row.count:SetText(#choices > 1 and ((picked[upgrade.slot] or 1) - 1) % #choices + 1 .. " of " .. #choices or "")
    row:Show()
end

local function getStatus(upgrades)
    if not ns.canReadScans() then
        return "This needs Auctionator, for its auction house scans."
    end
    if ns.getUnreadGear() > 0 then
        return "Reading the scan, " .. ns.getUnreadGear() .. " items left"
    end
    if not ns.hasGear() then
        return "No gear seen in the last " .. ns.GEAR_PRICE_DAYS .. " days. Scan the auction house with Auctionator."
    end
    if #ns.getGearPriority() == 0 then
        return "Pick at least one stat."
    end
    if #upgrades == 0 then
        return "No upgrades up to " .. ns.getGearMaxPrice() .. "g. Try a higher price or other stats."
    end

    local total = 0
    for _, choices in ipairs(upgrades) do
        total = total + getPick(choices).item.price
    end

    return #upgrades .. (#upgrades == 1 and " slot" or " slots") .. " to upgrade, " .. ns.formatGold(total) .. " for everything below"
end

function ns.updateGearWindow()
    if not window:IsShown() then
        return
    end

    local upgrades = ns.getUnreadGear() == 0 and ns.findGearUpgrades() or {}
    for index, row in ipairs(rows) do
        if upgrades[index] then
            updateRow(row, upgrades[index])
        else
            row:Hide()
        end
    end

    updateStatButtons()
    status:SetText(getStatus(upgrades))
    window:SetHeight(-rowsTop + #upgrades * ROW_HEIGHT + 8)
end

-- Starts again at the best upgrade of every slot
local function searchAgain()
    picked = {}
    ns.updateGearWindow()
end

local function showTooltip(row)
    local choices = row.choices
    local item = getPick(choices).item

    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink(item.link)
    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine("Auction house", ns.formatGold(item.price), 0.6, 0.6, 0.6, 1, 1, 1)
    GameTooltip:AddDoubleLine("Last seen", item.days == 0 and "today" or item.days == 1 and "yesterday" or item.days .. " days ago", 0.6, 0.6, 0.6, 1, 1, 1)
    if #choices > 1 then
        GameTooltip:AddLine("Left-click for the next best one", 0.4, 0.8, 1)
    end
    if ns.isAuctionHouseOpen() then
        GameTooltip:AddLine("Right-click to search for it", 0.4, 0.8, 1)
    end
    GameTooltip:Show()
    GameTooltip_ShowCompareItem(GameTooltip)
end

local function createRow(index)
    local row = CreateFrame("Button", nil, window)
    row:SetSize(WIDTH - 16, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 8, rowsTop - (index - 1) * ROW_HEIGHT)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(26, 26)
    row.icon:SetPoint("LEFT", 4, 0)

    row.name = createText(row, "GameFontNormal", "TOPLEFT", 38, -3)
    row.name:SetWidth(290)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    row.change = createText(row, "GameFontHighlightSmall", "BOTTOMLEFT", 38, 4)
    row.change:SetWidth(320)
    row.change:SetJustifyH("LEFT")
    row.change:SetWordWrap(false)

    row.price = createText(row, "GameFontHighlight", "TOPRIGHT", -6, -3)
    row.count = createText(row, "GameFontDisableSmall", "BOTTOMRIGHT", -6, 4)

    row:SetScript("OnClick", function(_, button)
        local pick = getPick(row.choices)
        if button == "RightButton" then
            ns.searchAuctions(pick.item.link)
            return
        end

        picked[pick.slot] = (picked[pick.slot] or 1) % #row.choices + 1
        ns.updateGearWindow()
        showTooltip(row)
    end)
    row:SetScript("OnEnter", showTooltip)
    row:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    row:Hide()

    return row
end

local function createStatButton(index, stat)
    local column = (index - 1) % STAT_COLUMNS
    local row = math.floor((index - 1) / STAT_COLUMNS)

    local button = CreateFrame("Button", nil, window)
    button.stat = stat
    button:SetSize(STAT_WIDTH - 2, STAT_HEIGHT - 2)
    button:SetPoint("TOPLEFT", 10 + column * STAT_WIDTH, STATS_TOP - row * STAT_HEIGHT)

    button.background = button:CreateTexture(nil, "BACKGROUND")
    button.background:SetAllPoints()
    button.text = createText(button, "GameFontHighlightSmall", "CENTER", 0, 0)

    button:SetScript("OnClick", function()
        ns.toggleGearStat(stat.key)
        searchAgain()
    end)

    return button
end

local function showMaxPrice()
    priceBox:SetText(tostring(ns.getGearMaxPrice()))
    priceBox:SetCursorPosition(0)
end

local function saveMaxPrice()
    local text = priceBox:GetText():gsub(",", ".")
    local gold = tonumber(text)

    if gold and gold > 0 and gold ~= ns.getGearMaxPrice() then
        ns.setGearMaxPrice(gold)
        searchAgain()
    end
    showMaxPrice()
end

function ns.updateGearOpacity()
    window:SetBackdropColor(0.05, 0.05, 0.05, ns.getModalOpacity())
    window:SetBackdropBorderColor(1, 0.8, 0.1, ns.getModalOpacity())
end

function ns.toggleGearWindow()
    window:SetShown(not window:IsShown())
    if window:IsShown() then
        ns.readGear()
        searchAgain()
    end
end

function ns.initGearWindow()
    for index, stat in ipairs(ns.gearStats) do
        table.insert(statButtons, createStatButton(index, stat))
    end

    local rowCount = 0
    for _ in pairs(ns.gearSlotNames) do
        rowCount = rowCount + 1
        table.insert(rows, createRow(rowCount))
    end

    local saved = GrindArrowDB.gearPosition
    if saved then
        window:ClearAllPoints()
        window:SetPoint(saved.point, UIParent, saved.relativePoint, saved.x, saved.y)
    end

    showMaxPrice()
    ns.updateGearOpacity()
    ns.onNewPrices(function()
        if window:IsShown() then
            ns.readGear()
            ns.updateGearWindow()
        end
    end)
end

resetButton:SetScript("OnClick", function()
    ns.resetGearStats()
    searchAgain()
end)

closeButton:SetScript("OnClick", ns.toggleGearWindow)

priceBox:SetScript("OnEnterPressed", function()
    priceBox:ClearFocus()
end)
priceBox:SetScript("OnEscapePressed", function()
    showMaxPrice()
    priceBox:ClearFocus()
end)
priceBox:SetScript("OnEditFocusLost", saveMaxPrice)

window:SetScript("OnDragStart", function()
    window:StartMoving()
end)
window:SetScript("OnDragStop", function()
    window:StopMovingOrSizing()

    local point, _, relativePoint, x, y = window:GetPoint()
    GrindArrowDB.gearPosition = { point = point, relativePoint = relativePoint, x = x, y = y }
end)

window:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
window:SetScript("OnEvent", ns.updateGearWindow)
