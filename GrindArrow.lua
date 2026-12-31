local _, ns = ...

local UPDATE_INTERVAL = 0.03

-- The arrow is an image for every direction, anticlockwise from up, in rows
local IMAGE_COLUMNS, IMAGE_ROWS = 16, 8
local ARROW_SIZE = 92
local AURA_SIZE = ARROW_SIZE * 2

-- levelBracket fits the player's level, bracket is the one in use (a map icon can pick another)
local level, levelBracket, bracket, campIndex
local atCamp = false

-- The camps that clicking the arrow goes through
local zoneCamps = {}

local frame = CreateFrame("Button", "GrindArrowFrame", UIParent)
frame:SetSize(ARROW_SIZE, ARROW_SIZE)
frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")
frame:RegisterForDrag("LeftButton")
frame:Hide()

-- Amber or green light behind the arrow
local aura = frame:CreateTexture(nil, "BORDER")
aura:SetTexture("Interface\\AddOns\\GrindArrow\\SkullAura.blp")
aura:SetSize(AURA_SIZE, AURA_SIZE)
aura:SetPoint("CENTER")

local arrow = frame:CreateTexture(nil, "ARTWORK")
arrow:SetTexture("Interface\\AddOns\\GrindArrow\\Skull.blp")
arrow:SetAllPoints()

local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
text:SetPoint("TOP", frame, "BOTTOM", 0, 8)

-- Clicks on the text count too, so the camp can still be switched once the arrow is hidden
frame:SetHitRectInsets(-34, -34, 8, -26)

-- World coordinates: x increases to the north, y increases to the west
function ns.getCampPosition(camp)
    local continent, position = C_Map.GetWorldPosFromMapPos(camp.map, CreateVector2D(camp.x / 100, camp.y / 100))
    if not position then
        return
    end

    return continent, position:GetXY()
end

function ns.getPlayerPosition()
    local map = C_Map.GetBestMapForUnit("player")
    local mapPosition = map and C_Map.GetPlayerMapPosition(map, "player")
    if not mapPosition then
        return
    end

    local continent, position = C_Map.GetWorldPosFromMapPos(map, mapPosition)
    if not position then
        return
    end

    return continent, position:GetXY()
end

function ns.getZoneName(map)
    local info = C_Map.GetMapInfo(map)

    return info and info.name or "Unknown zone"
end

local function getContinentName(map)
    local info = C_Map.GetMapInfo(map)

    return info and ns.getZoneName(info.parentMapID) or "another continent"
end

function ns.getLevel()
    return level
end

function ns.isAvailable(camp)
    return not camp.only or camp.only == UnitFactionGroup("player")
end

local function findBracket()
    for _, candidate in ipairs(ns.brackets) do
        if level >= candidate.min and level <= candidate.max then
            return candidate
        end
    end
end

-- The closest camp on this continent, or the first in the list if there is none
local function findNearestCamp(playerContinent, playerX, playerY)
    local nearest, nearestDistance

    for index, camp in ipairs(bracket.camps) do
        local continent, x, y = ns.getCampPosition(camp)
        if continent == playerContinent and ns.isAvailable(camp) then
            local distance = math.sqrt((x - playerX) ^ 2 + (y - playerY) ^ 2)
            if not nearest or distance < nearestDistance then
                nearest, nearestDistance = index, distance
            end
        end
    end

    return nearest or 1
end

-- Same zone as the current camp, around the player's level. A spot listed for two level ranges counts once
function ns.updateZoneCamps()
    zoneCamps = {}
    if not bracket or not campIndex then
        return
    end

    local current = bracket.camps[campIndex]
    local seen = { [current.mobs .. current.place] = true }

    for _, candidate in ipairs(ns.brackets) do
        for index, camp in ipairs(candidate.camps) do
            local key = camp.mobs .. camp.place
            local wanted = camp.map == current.map and not seen[key] and (candidate == bracket or ns.isNearby(camp))
            if camp == current or (wanted and ns.isAvailable(camp)) then
                seen[key] = true
                table.insert(zoneCamps, { bracket = candidate, index = index, camp = camp })
            end
        end
    end
end

local function getZonePosition()
    for position, entry in ipairs(zoneCamps) do
        if entry.camp == bracket.camps[campIndex] then
            return position
        end
    end
end

-- Without an index the nearest camp is picked as soon as the player's position is known
local function useBracket(newBracket, newIndex)
    bracket = newBracket
    campIndex = newIndex
    atCamp = false

    -- Remembered for the next login
    GrindArrowDB.target = campIndex and { min = bracket.min, index = campIndex }

    ns.updateZoneCamps()
    ns.refreshPins()
end

-- The camp the arrow was pointing to before logging out or reloading
local function restoreTarget()
    local target = GrindArrowDB.target
    if target then
        for _, candidate in ipairs(ns.brackets) do
            local camp = candidate.camps[target.index]
            if candidate.min == target.min and camp and ns.isAvailable(camp) then
                useBracket(candidate, target.index)
                return
            end
        end
    end

    useBracket(levelBracket)
end

local function cycleCamp(step)
    if #zoneCamps < 2 then
        return
    end

    local entry = zoneCamps[(getZonePosition() - 1 + step) % #zoneCamps + 1]
    useBracket(entry.bracket, entry.index)
end

function ns.isTarget(camp)
    return bracket ~= nil and bracket.camps[campIndex] == camp
end

function ns.isLevelBracket(candidate)
    return candidate == levelBracket
end

-- Picking the current target again returns to the camps for the player's level
function ns.toggleTarget(newBracket, newIndex)
    if ns.isTarget(newBracket.camps[newIndex]) and newBracket ~= levelBracket then
        useBracket(levelBracket)
        return
    end

    useBracket(newBracket, newIndex)
end

-- True inside the dashed outline shown on the map
local function isInsideOutline(camp)
    local position = C_Map.GetPlayerMapPosition(camp.map, "player")
    if not position then
        return false
    end

    local x, y = position.x * 100, position.y * 100
    local points = ns.outlines[bracket.min][campIndex]
    local inside = false
    local previousX, previousY = points[#points - 1], points[#points]

    for index = 1, #points, 2 do
        local pointX, pointY = points[index], points[index + 1]
        if (pointY > y) ~= (previousY > y) and x < (previousX - pointX) * (y - pointY) / (previousY - pointY) + pointX then
            inside = not inside
        end
        previousX, previousY = pointX, pointY
    end

    return inside
end

local function hideArrow()
    arrow:Hide()
    aura:Hide()
end

local function showArrow(rotation)
    local count = IMAGE_COLUMNS * IMAGE_ROWS
    local image = math.floor(rotation / (2 * math.pi) * count + 0.5) % count
    local column = image % IMAGE_COLUMNS
    local row = math.floor(image / IMAGE_COLUMNS)
    local left, right = column / IMAGE_COLUMNS, (column + 1) / IMAGE_COLUMNS
    local top, bottom = row / IMAGE_ROWS, (row + 1) / IMAGE_ROWS

    arrow:SetTexCoord(left, right, top, bottom)
    aura:SetTexCoord(left, right, top, bottom)

    if math.cos(rotation) > 0.9 then
        aura:SetVertexColor(0.25, 1, 0.25)
    else
        aura:SetVertexColor(1, 0.69, 0.13)
    end

    arrow:Show()
    aura:Show()
end

-- Flying over a camp is not arriving
local function isAtCamp(camp, continent, x, y)
    local campContinent, campX, campY = ns.getCampPosition(camp)
    if campContinent ~= continent or UnitOnTaxi("player") then
        return false
    end

    -- Arriving means crossing the outline, leaving takes a bit more so the arrow does not flicker at the edge
    local distance = math.sqrt((campX - x) ^ 2 + (campY - y) ^ 2)

    return isInsideOutline(camp) or (atCamp and distance <= camp.radius * 1.25)
end

-- The last walk of a trip has no name of its own, it goes to the camp
local function getLegName(route, leg)
    if leg.label and leg.label ~= "" then
        return leg.label
    end

    return ns.getZoneName(route.camp.map)
end

local function getRouteText(route)
    local leg = route.legs[route.current]
    local walk = leg.walk
    local routeText = "|cffffffff" .. getLegName(route, leg)
    if walk then
        routeText = routeText .. ", " .. math.floor(walk.offset + walk.length - walk.passed) .. " yd"
    end

    local pin = route.pins[route.nextPin]
    if not pin then
        return routeText .. "|r"
    end

    routeText = routeText .. "|r\n|cff40b3ffPin " .. route.nextPin .. " of " .. #route.pins
    if walk then
        routeText = routeText .. ", " .. math.floor(pin.along - walk.passed) .. " yd"
    end

    return routeText .. "|r"
end

-- Where to walk to and what to say about it, along the route if there is one and otherwise straight to the camp
local function getDirections(camp, continent, x, y)
    local route = ns.updateRoute(camp, continent, x, y)
    if route then
        return getRouteText(route), route.aimX, route.aimY
    end

    local campContinent, campX, campY = ns.getCampPosition(camp)
    if campContinent ~= continent then
        return "|cffffffffTravel to " .. ns.getZoneName(camp.map) .. ", " .. getContinentName(camp.map) .. "|r"
    end

    local distance = math.sqrt((campX - x) ^ 2 + (campY - y) ^ 2)

    return "|cffffffff" .. ns.getZoneName(camp.map) .. ", " .. math.floor(distance) .. " yd|r", campX, campY
end

local function update()
    if not bracket or GrindArrowDB.hidden then
        ns.clearRoute()
        frame:Hide()
        return
    end

    local continent, playerX, playerY = ns.getPlayerPosition()
    if not continent then
        frame:Hide()
        return
    end

    if not campIndex then
        useBracket(bracket, findNearestCamp(continent, playerX, playerY))
    end

    local camp = bracket.camps[campIndex]
    local title = camp.mobs
    if #zoneCamps > 1 then
        title = title .. " (" .. getZonePosition() .. "/" .. #zoneCamps .. ")"
    end

    local quests = ns.getCampQuestCount(camp)
    local questLine = quests > 0 and "\n|cffffd100! " .. quests .. (quests == 1 and " quest" or " quests") .. " for these mobs|r" or ""

    frame:Show()

    atCamp = isAtCamp(camp, continent, playerX, playerY)
    if atCamp then
        ns.clearRoute()
        hideArrow()
        text:SetText(title .. "\n|cff40ff40At camp|r" .. questLine)
        return
    end

    local directions, aimX, aimY = getDirections(camp, continent, playerX, playerY)
    text:SetText(title .. "\n" .. directions .. questLine)

    local facing = GetPlayerFacing()
    if not facing or not aimX then
        hideArrow()
        return
    end

    -- Facing runs anticlockwise from north, like the images of the arrow
    local rotation = math.atan2(aimY - playerY, aimX - playerX) - facing
    showArrow(rotation)
end

-- What is left of a trip with flights or boats
local function addTrip(route)
    if not route or #route.legs == 1 then
        return
    end

    local seconds = 0
    for index = route.current, #route.legs do
        seconds = seconds + route.legs[index].seconds
    end

    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("The way there, about " .. math.ceil(seconds / 60) .. " min")
    for index = route.current, #route.legs do
        local leg = route.legs[index]
        local isLastWalk = leg.walk and index == #route.legs
        GameTooltip:AddLine(isLastWalk and "Walk to the camp" or leg.label, 1, 1, 1)
    end
end

local function showTooltip()
    if not bracket or not campIndex then
        return
    end

    GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
    ns.addCampInfo(GameTooltip, bracket.camps[campIndex])
    addTrip(ns.getRoute())
    GameTooltip:AddLine(" ")
    if #zoneCamps > 1 then
        GameTooltip:AddLine("Left-click: next camp in this zone", 0.6, 0.6, 0.6)
        GameTooltip:AddLine("Right-click: previous camp in this zone", 0.6, 0.6, 0.6)
    else
        GameTooltip:AddLine("No other camps near your level in this zone", 0.6, 0.6, 0.6)
    end
    GameTooltip:AddLine("Other zones: click an icon on the map", 0.6, 0.6, 0.6)
    GameTooltip:AddLine("Drag: move arrow", 0.6, 0.6, 0.6)
    GameTooltip:Show()
end

local function restorePosition()
    local saved = GrindArrowDB.position
    if saved then
        frame:ClearAllPoints()
        frame:SetPoint(saved.point, UIParent, saved.relativePoint, saved.x, saved.y)
    end
end

frame:SetScript("OnClick", function(_, button)
    cycleCamp(button == "RightButton" and -1 or 1)
    update()
    showTooltip()
end)

frame:SetScript("OnEnter", showTooltip)
frame:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

frame:SetScript("OnDragStart", function()
    GameTooltip:Hide()
    frame:StartMoving()
end)

frame:SetScript("OnDragStop", function()
    frame:StopMovingOrSizing()

    local point, _, relativePoint, x, y = frame:GetPoint()
    GrindArrowDB.position = { point = point, relativePoint = relativePoint, x = x, y = y }
end)

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:SetScript("OnEvent", function(_, event, newLevel)
    if event == "PLAYER_LEVEL_UP" then
        local previous = levelBracket
        level = newLevel
        levelBracket = findBracket()
        if levelBracket ~= previous then
            useBracket(levelBracket)
            if levelBracket then
                print("|cff40ff40GrindArrow:|r new camps for level " .. levelBracket.min .. "-" .. levelBracket.max .. ".")
            end
        end
        ns.updateZoneCamps()
        ns.refreshPins()
        ns.updateGearWindow()
        return
    end

    GrindArrowDB = GrindArrowDB or {}

    level = UnitLevel("player")
    ns.initSettings()
    ns.initTimer()
    ns.initBuffs()
    ns.initGearWindow()
    ns.initMinimapButton()
    restorePosition()
    levelBracket = findBracket()
    restoreTarget()
    ns.createMinimapRoute()
    C_Timer.NewTicker(UPDATE_INTERVAL, function()
        update()
        ns.drawMinimapRoute()
    end)
end)

SLASH_GRINDARROW1 = "/grindarrow"
SLASH_GRINDARROW2 = "/garrow"
SlashCmdList.GRINDARROW = function(message)
    if message == "next" then
        cycleCamp(1)
    elseif message == "timer" then
        ns.toggleTimerWindow()
    elseif message == "buffs" then
        ns.toggleBuffWindow()
    elseif message == "gear" then
        ns.toggleGearWindow()
    elseif message == "settings" then
        ns.openSettings()
    elseif message == "reset" then
        GrindArrowDB.position = nil
        frame:ClearAllPoints()
        frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
    else
        ns.setEnabled(GrindArrowDB.hidden)
        print("|cff40ff40GrindArrow:|r " .. (GrindArrowDB.hidden and "off" or "on") .. ".")
    end
end
