local _, ns = ...

local UPDATE_INTERVAL = 0.5
local MAX_LEVEL = 60

-- XP per hour is worked out once a minute, so the number stays readable
local RATE_INTERVAL = 60

-- Seconds of tracking before the comparison means anything
local MIN_SAMPLE = 120

-- XP per hour over all played time, from the median hours that tracked players needed per ten levels
local AVERAGE_XP = {
    { max = 19, xp = 9800 },
    { max = 29, xp = 13300 },
    { max = 39, xp = 17700 },
    { max = 49, xp = 25600 },
    { max = 59, xp = 33600 },
}

-- XP per hour for a player who follows a good questing route, from published benchmarks
local QUESTING_XP = {
    { max = 11, low = 11000, high = 16500 },
    { max = 24, low = 18000, high = 26000 },
    { max = 34, low = 27000, high = 36000 },
    { max = 44, low = 38000, high = 49000 },
    { max = 54, low = 48000, high = 60000 },
    { max = 59, low = 56000, high = 70000 },
}

local timer
local lastXP, lastMaxXP, lastTick

local window = CreateFrame("Frame", "GrindArrowTimerFrame", UIParent, "BackdropTemplate")
window:SetSize(250, 258)
window:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
window:SetFrameStrata("DIALOG")
window:SetMovable(true)
window:SetClampedToScreen(true)
window:EnableMouse(true)
window:RegisterForDrag("LeftButton")
window:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
window:Hide()

local function createRow(y, label)
    local left = window:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    left:SetPoint("TOPLEFT", 14, y)
    left:SetText(label)

    local right = window:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    right:SetPoint("TOPRIGHT", -14, y)

    return right
end

local title = window:CreateFontString(nil, "ARTWORK", "GameFontNormal")
title:SetPoint("TOP", 0, -10)
title:SetText("Grind timer")

local clock = window:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
clock:SetPoint("TOP", 0, -30)

local rateText = createRow(-64, "Your XP per hour")
local gainedText = createRow(-82, "XP gained")
local levelText = createRow(-100, "Time to level")

local questingTitle = window:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
questingTitle:SetPoint("TOPLEFT", 14, -126)

local averageText = createRow(-142, "Average player")
local questingText = createRow(-160, "Efficient questing")

local verdict = window:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
verdict:SetPoint("TOP", 0, -186)
verdict:SetWidth(226)

local toggleButton = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
toggleButton:SetSize(106, 22)
toggleButton:SetPoint("BOTTOMLEFT", 14, 10)

local resetButton = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
resetButton:SetSize(106, 22)
resetButton:SetPoint("BOTTOMRIGHT", -14, 10)
resetButton:SetText("Reset")

local closeButton = CreateFrame("Button", nil, window, "UIPanelCloseButton")
closeButton:SetPoint("TOPRIGHT", 0, 0)

local function formatClock(seconds)
    seconds = math.floor(seconds)

    return string.format("%d:%02d:%02d", math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60)
end

local function formatXP(xp)
    if xp >= 1000 then
        return string.format("%.1fk", xp / 1000)
    end

    return tostring(math.floor(xp + 0.5))
end

local function findReference(list, level)
    for _, reference in ipairs(list) do
        if level <= reference.max then
            return reference
        end
    end
end

local function updateRate()
    if timer.elapsed - (timer.rateAt or 0) >= RATE_INTERVAL then
        timer.rate = timer.xp / timer.elapsed * 3600
        timer.rateAt = timer.elapsed
    end
end

local function getRateText()
    return timer.rate and formatXP(timer.rate) .. "/h" or "after 1 minute"
end

-- Rested kills give double XP, which quests do not, so point it out
local function getGainedText()
    local rested = (GetXPExhaustion() or 0) > 0

    return formatXP(timer.xp) .. (rested and " (rested)" or "")
end

-- How long the rest of the level takes at the current XP per hour
local function getLevelText()
    if ns.getLevel() >= MAX_LEVEL then
        return "-"
    end
    if not timer.rate then
        return "after 1 minute"
    end
    if timer.rate <= 0 then
        return "no XP yet"
    end

    local minutes = math.ceil((UnitXPMax("player") - UnitXP("player")) / timer.rate * 60)
    if minutes >= 60 then
        return string.format("%dh %dm", math.floor(minutes / 60), minutes % 60)
    end

    return minutes .. "m"
end

local function getVerdict()
    local level = ns.getLevel()
    if level >= MAX_LEVEL then
        return "Level " .. MAX_LEVEL .. ": no more XP to compare", 0.6, 0.6, 0.6
    end

    local rate = timer.rate
    local average = findReference(AVERAGE_XP, level)
    local questing = findReference(QUESTING_XP, level)

    if not rate or timer.rateAt < MIN_SAMPLE then
        return "Too early to compare", 0.6, 0.6, 0.6
    end

    if rate > questing.high then
        return "Win: " .. formatXP(rate - questing.high) .. "/h faster than efficient questing", 0.25, 1, 0.25
    end

    if rate >= questing.low then
        return "About the same as efficient questing", 1, 0.82, 0
    end

    if rate >= average.xp then
        return formatXP(questing.low - rate) .. "/h slower than efficient questing, but above average", 1, 0.5, 0.25
    end

    return "Loss: " .. formatXP(average.xp - rate) .. "/h slower than the average player", 1, 0.25, 0.25
end

local function updateWindow()
    local level = ns.getLevel()

    clock:SetText(formatClock(timer.elapsed))
    toggleButton:SetText(timer.running and "Pause" or "Start")
    rateText:SetText(getRateText())
    gainedText:SetText(getGainedText())
    levelText:SetText(getLevelText())

    local message, r, g, b = getVerdict()
    verdict:SetText(message)
    verdict:SetTextColor(r, g, b)

    if level >= MAX_LEVEL then
        questingTitle:SetText("Questing")
        averageText:SetText("-")
        questingText:SetText("-")
        return
    end

    local average = findReference(AVERAGE_XP, level)
    local questing = findReference(QUESTING_XP, level)

    questingTitle:SetText("Expected at level " .. level .. " (guide figures)")
    averageText:SetText("~" .. formatXP(average.xp) .. "/h")
    questingText:SetText(questing.low / 1000 .. "-" .. questing.high / 1000 .. "k/h")
end

-- Short version of the window for the minimap tooltip, once the timer has been started
function ns.addTimerSnapshot(tooltip)
    if not timer.running and timer.elapsed == 0 then
        return
    end

    tooltip:AddLine(" ")
    tooltip:AddDoubleLine(timer.running and "Grind timer" or "Grind timer (paused)", formatClock(timer.elapsed), 1, 0.82, 0, 1, 1, 1)
    if ns.getLevel() < MAX_LEVEL then
        tooltip:AddDoubleLine("XP per hour", getRateText(), 1, 0.82, 0, 1, 1, 1)
        tooltip:AddDoubleLine("XP gained", getGainedText(), 1, 0.82, 0, 1, 1, 1)
        tooltip:AddDoubleLine("Time to level", getLevelText(), 1, 0.82, 0, 1, 1, 1)
    end

    local message, r, g, b = getVerdict()
    tooltip:AddLine(message, r, g, b)
    tooltip:AddLine(" ")
end

local function tick()
    local now = GetTime()
    if timer.running then
        timer.elapsed = timer.elapsed + now - lastTick
        updateRate()
    end
    lastTick = now

    if window:IsShown() then
        updateWindow()
    end
    ns.refreshMinimapTooltip()
end

local function trackXP()
    local xp, maxXP = UnitXP("player"), UnitXPMax("player")
    local gained = xp - lastXP

    -- A new level starts the bar again. The new maximum can arrive on its own, without any XP
    if gained < 0 or (maxXP ~= lastMaxXP and gained ~= 0) then
        gained = lastMaxXP - lastXP + xp
    end

    if timer.running then
        timer.xp = timer.xp + gained
    end

    lastXP, lastMaxXP = xp, maxXP
end

function ns.updateTimerOpacity()
    window:SetBackdropColor(0.05, 0.05, 0.05, ns.getModalOpacity())
    window:SetBackdropBorderColor(1, 0.8, 0.1, ns.getModalOpacity())
end

function ns.toggleTimerWindow()
    timer.shown = not timer.shown
    window:SetShown(timer.shown)
    updateWindow()
end

function ns.initTimer()
    GrindArrowDB.timer = GrindArrowDB.timer or { elapsed = 0, xp = 0, running = false, shown = false }
    timer = GrindArrowDB.timer

    lastTick = GetTime()
    lastXP, lastMaxXP = UnitXP("player"), UnitXPMax("player")

    if timer.position then
        window:ClearAllPoints()
        window:SetPoint(timer.position.point, UIParent, timer.position.relativePoint, timer.position.x, timer.position.y)
    end

    ns.updateTimerOpacity()
    updateWindow()
    window:SetShown(timer.shown)
    C_Timer.NewTicker(UPDATE_INTERVAL, tick)
end

toggleButton:SetScript("OnClick", function()
    tick()
    timer.running = not timer.running
    updateWindow()
end)

resetButton:SetScript("OnClick", function()
    timer.elapsed = 0
    timer.xp = 0
    timer.rate = nil
    timer.rateAt = nil
    updateWindow()
end)

closeButton:SetScript("OnClick", ns.toggleTimerWindow)

window:SetScript("OnDragStart", function()
    window:StartMoving()
end)

window:SetScript("OnDragStop", function()
    window:StopMovingOrSizing()

    local point, _, relativePoint, x, y = window:GetPoint()
    timer.position = { point = point, relativePoint = relativePoint, x = x, y = y }
end)

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_XP_UPDATE")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(_, event, isInitialLogin)
    if not timer then
        return
    end

    if event == "PLAYER_XP_UPDATE" then
        trackXP()
        return
    end

    -- Keep going after a /reload, but not after logging out
    if isInitialLogin then
        timer.running = false
        updateWindow()
    end
end)
