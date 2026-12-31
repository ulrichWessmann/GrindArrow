local _, ns = ...

local TARGET_PIN_SIZE = 30
local LEVEL_PIN_SIZE = 24
local OTHER_PIN_SIZE = 16
local STAR_SHARE = 0.85 -- of the pin it sits on
local EMBLEM_SHARE = 0.7

local LINE_THICKNESS = 4
local TARGET_LINE_THICKNESS = 7

-- Outlines and level labels are left out while a camp is smaller than this on screen (pixels)
local MIN_OUTLINE_SIZE = 36

-- Outlines are drawn once the map has been still for this long (seconds)
local DRAW_DELAY = 0.15

local BUTTON_SIZE = 32
local BUTTON_X, BUTTON_Y = 14, 60

local ZONE_MODES = { "all", "near", "level", "off" }

local pins = {}
local outlineLayer, zoneButton
local baseLevel
local drawAt, drawWaiting

local function getZoneMode()
    return GrindArrowDB.zones or "all"
end

local function getZoneLabel()
    local mode = getZoneMode()
    if mode == "near" then
        return "+/-" .. ns.getLevelRange()
    end

    if mode == "level" then
        return "Lvl"
    end

    return mode == "off" and "Off" or "All"
end

local function getZoneDescription()
    local mode = getZoneMode()
    if mode == "near" then
        return "Showing zones within " .. ns.getLevelRange() .. " levels of yours."
    end

    if mode == "level" then
        return "Showing zones for your level."
    end

    return mode == "off" and "Zones are hidden." or "Showing all zones."
end

-- Where a zone sits on the open map: left, top, width and height (0 to 1), or nil if it is not on it
local function getZoneRect(map)
    local shownMap = WorldMapFrame:GetMapID()
    if map == shownMap then
        return 0, 0, 1, 1
    end

    if OpenMapAPI and OpenMapAPI.IsStitched() then
        local left, top = OpenMapAPI.WorldFromMap(map, 0, 0)
        local right, bottom = OpenMapAPI.WorldFromMap(map, 1, 1)
        if not left or not right then
            return
        end

        left, top = OpenMapAPI.MapFromWorld(shownMap, left, top)
        right, bottom = OpenMapAPI.MapFromWorld(shownMap, right, bottom)
        if not left or not right then
            return
        end

        return left, top, right - left, bottom - top
    end

    -- Blizzard's own continent and world maps
    local info = C_Map.GetMapInfo(shownMap)
    if info and info.mapType <= Enum.UIMapType.Continent then
        local left, right, top, bottom = C_Map.GetMapRectOnMap(map, shownMap)
        if left and right > left then
            return left, top, right - left, bottom - top
        end
    end
end

local function isWanted(pin)
    local mode = getZoneMode()
    if GrindArrowDB.hidden or mode == "off" or not ns.isAvailable(pin.camp) then
        return false
    end

    if mode == "all" or ns.isTarget(pin.camp) then
        return true
    end

    if mode == "near" then
        return ns.isNearby(pin.camp)
    end

    return ns.isLevelBracket(pin.bracket)
end

local function showTooltip(pin)
    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    ns.addCampInfo(GameTooltip, pin.camp)
    GameTooltip:AddLine(" ")
    if not ns.isTarget(pin.camp) then
        GameTooltip:AddLine("Click: point the arrow here", 0.6, 0.6, 0.6)
    elseif not ns.isLevelBracket(pin.bracket) then
        GameTooltip:AddLine("Click: back to camps for your level", 0.6, 0.6, 0.6)
    end
    GameTooltip:Show()
end

-- Width of the camp as a share of its zone map
local function getOutlineWidth(points)
    local lowest, highest = points[1], points[1]
    for index = 1, #points, 2 do
        lowest = math.min(lowest, points[index])
        highest = math.max(highest, points[index])
    end

    return (highest - lowest) / 100
end

local function createPin(bracket, index)
    local pin = CreateFrame("Button", nil, WorldMapFrame:GetCanvas())
    pin.bracket = bracket
    pin.camp = bracket.camps[index]
    pin.points = ns.outlines[bracket.min][index]
    pin.outlineWidth = getOutlineWidth(pin.points)

    pin.icon = pin:CreateTexture(nil, "OVERLAY")
    pin.icon:SetTexture("Interface\\AddOns\\GrindArrow\\Pin.tga")
    pin.icon:SetAllPoints()

    if pin.camp.star then
        pin.star = pin:CreateTexture(nil, "OVERLAY", nil, 1)
        pin.star:SetTexture("Interface\\AddOns\\GrindArrow\\Star.tga")
        pin.star:SetPoint("CENTER", pin, "TOP", 0, 3)
    end

    -- The emblem of the other faction on camps in its territory
    pin.emblem = pin:CreateTexture(nil, "OVERLAY", nil, 1)
    pin.emblem:SetTexCoord(0, 0.66, 0, 0.66)
    pin.emblem:SetPoint("CENTER", pin, "BOTTOMRIGHT", 0, 3)

    pin.label = pin:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    pin.label:SetPoint("TOP", pin, "BOTTOM", 0, 0)
    pin.label:SetText(pin.camp.levels)

    pin.outline = CreateFrame("Frame", nil, outlineLayer)
    pin.outline:SetAllPoints(outlineLayer)
    pin.outline:Hide()

    pin:Hide()
    pin:RegisterForClicks("LeftButtonUp")
    pin:SetScript("OnEnter", showTooltip)
    pin:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    pin:SetScript("OnClick", function()
        ns.toggleTarget(bracket, index)
        showTooltip(pin)
    end)

    return pin
end

-- Every second step between two outline points is a dash, the ones in between are the gaps
local function createDashes(pin)
    pin.dashes = {}

    for first = 1, #pin.points, 4 do
        local line = pin.outline:CreateLine(nil, "ARTWORK")
        line:SetTexture("Interface\\AddOns\\GrindArrow\\Dash.tga")
        table.insert(pin.dashes, { first = first, line = line })
    end
end

local function drawOutline(pin)
    if not pin.dashes then
        createDashes(pin)
    end

    local canvas = WorldMapFrame:GetCanvas()
    local thickness = ns.isTarget(pin.camp) and TARGET_LINE_THICKNESS or LINE_THICKNESS
    local color = ns.getDifficultyColor(pin.camp)
    local points = pin.points

    for _, dash in ipairs(pin.dashes) do
        local startX = pin.left + points[dash.first] / 100 * pin.width
        local startY = pin.top + points[dash.first + 1] / 100 * pin.height
        local endX = pin.left + points[dash.first + 2] / 100 * pin.width
        local endY = pin.top + points[dash.first + 3] / 100 * pin.height

        dash.line:SetStartPoint("TOPLEFT", canvas, startX, -startY)
        dash.line:SetEndPoint("TOPLEFT", canvas, endX, -endY)
        dash.line:SetThickness(thickness / WorldMapFrame:GetCanvasScale())
        dash.line:SetVertexColor(color[1], color[2], color[3])
    end
end

-- The part of the canvas that is on screen: left, right, top and bottom in canvas units
local function getView()
    local canvas = WorldMapFrame:GetCanvas()
    local container = WorldMapFrame:GetCanvasContainer()
    local canvasLeft, canvasTop = canvas:GetLeft(), canvas:GetTop()
    if not canvasLeft or not container:GetLeft() then
        return
    end

    local ratio = container:GetEffectiveScale() / canvas:GetEffectiveScale()

    return container:GetLeft() * ratio - canvasLeft, container:GetRight() * ratio - canvasLeft,
        canvasTop - container:GetTop() * ratio, canvasTop - container:GetBottom() * ratio
end

-- Only the camps on screen get an outline, the rest would slow the map down for nothing
local function drawOutlines()
    local left, right, top, bottom = getView()

    for _, pin in ipairs(pins) do
        local visible = false

        if pin:IsShown() then
            local size = pin.outlineWidth * pin.width
            visible = size * WorldMapFrame:GetCanvasScale() >= MIN_OUTLINE_SIZE
            pin.label:SetShown(visible)

            if visible and left then
                visible = pin.x + size > left and pin.x - size < right and pin.y + size > top and pin.y - size < bottom
            end
        end

        if visible then
            drawOutline(pin)
        end
        pin.outline:SetShown(visible)
    end

    outlineLayer:Show()
    ns.refreshRoute()
end

local function drawWhenStill()
    local wait = drawAt - GetTime()
    if wait > 0 then
        C_Timer.After(wait, drawWhenStill)
        return
    end

    drawWaiting = false
    if WorldMapFrame:IsShown() then
        drawOutlines()
    end
end

local function scheduleOutlines()
    drawAt = GetTime() + DRAW_DELAY
    if not drawWaiting then
        drawWaiting = true
        C_Timer.After(DRAW_DELAY, drawWhenStill)
    end
end

-- Keeps a pin the same size on screen at any zoom
local function scalePin(pin, canvas, canvasScale)
    pin:SetScale(1 / canvasScale)
    pin:SetPoint("BOTTOM", canvas, "TOPLEFT", pin.x * canvasScale, -pin.y * canvasScale)
end

local function updateFrameLevels()
    -- Frame levels on the map can not be changed in combat
    if InCombatLockdown() then
        return
    end

    local level = WorldMapFrame:GetPinFrameLevelsManager():GetValidFrameLevel("PIN_FRAME_LEVEL_AREA_POI")
    if OpenMapAPI and OpenMapAPI.IsStitched() and OpenMapAPI.ArtTopLevel() then
        level = math.max(level, OpenMapAPI.ArtTopLevel() + 1)
    end

    if level == baseLevel then
        return
    end

    baseLevel = level
    outlineLayer:SetFrameLevel(level)
    ns.setRouteLevels(level + 1, level + 8)
    for _, pin in ipairs(pins) do
        pin.outline:SetFrameLevel(level + 1)
        pin.levelOffset = nil
    end
end

-- Bigger pins go over smaller ones, stars over pins without one
local function setPinLevel(pin, offset)
    if pin.levelOffset ~= offset and baseLevel and not InCombatLockdown() then
        pin.levelOffset = offset
        pin:SetFrameLevel(baseLevel + offset)
    end
end

local function placePin(pin, canvas, canvasScale)
    local left, top, width, height
    if isWanted(pin) then
        left, top, width, height = getZoneRect(pin.camp.map)
    end

    if not left then
        pin:Hide()
        return
    end

    pin.left, pin.width = left * canvas:GetWidth(), width * canvas:GetWidth()
    pin.top, pin.height = top * canvas:GetHeight(), height * canvas:GetHeight()
    pin.x = pin.left + pin.camp.x / 100 * pin.width
    pin.y = pin.top + pin.camp.y / 100 * pin.height

    local size, levelOffset = OTHER_PIN_SIZE, 2
    if ns.isTarget(pin.camp) then
        size, levelOffset = TARGET_PIN_SIZE, 4
    elseif ns.isLevelBracket(pin.bracket) then
        size, levelOffset = LEVEL_PIN_SIZE, 3
    end

    local territory = ns.getEnemyTerritory(pin.camp)
    pin.emblem:SetShown(territory ~= nil)
    if territory then
        pin.emblem:SetTexture("Interface\\TargetingFrame\\UI-PVP-" .. territory)
        pin.emblem:SetSize(size * EMBLEM_SHARE, size * EMBLEM_SHARE)
    end

    -- Stars go over the other pins and can be hovered and clicked as well
    if pin.star then
        levelOffset = levelOffset + 3
        pin.star:SetSize(size * STAR_SHARE, size * STAR_SHARE)
        pin:SetHitRectInsets(0, 0, -size / 2, 0)
    end

    local color = ns.getDifficultyColor(pin.camp)
    pin.icon:SetVertexColor(color[1], color[2], color[3])
    pin:SetSize(size, size)
    setPinLevel(pin, levelOffset)
    scalePin(pin, canvas, canvasScale)
    pin:Show()
end

local function updateZoneButton()
    zoneButton.text:SetText(getZoneLabel())
    zoneButton:SetShown(not GrindArrowDB.hidden)
end

-- Everything again: another map, target, level, colour or zone mode
function ns.refreshPins()
    if not GrindArrowDB or not zoneButton or not WorldMapFrame:IsShown() then
        return
    end

    local canvas = WorldMapFrame:GetCanvas()
    local canvasScale = WorldMapFrame:GetCanvasScale()

    updateZoneButton()
    updateFrameLevels()
    for _, pin in ipairs(pins) do
        placePin(pin, canvas, canvasScale)
    end

    -- Again a moment later, as the view can still move after a map change
    drawOutlines()
    scheduleOutlines()
end

-- Runs on every frame of a zoom, so it does as little as possible
local function onZoom()
    if not GrindArrowDB or not WorldMapFrame:IsShown() then
        return
    end

    local canvas = WorldMapFrame:GetCanvas()
    local canvasScale = WorldMapFrame:GetCanvasScale()

    outlineLayer:Hide()
    ns.hideRoute()
    for _, pin in ipairs(pins) do
        if pin:IsShown() then
            scalePin(pin, canvas, canvasScale)
        end
    end
    scheduleOutlines()
end

local function onPan()
    if GrindArrowDB and WorldMapFrame:IsShown() then
        scheduleOutlines()
    end
end

function ns.getZoneMode()
    return getZoneMode()
end

function ns.setZoneMode(mode)
    GrindArrowDB.zones = mode
    ns.refreshPins()
end

-- One switch for the arrow and the zones on the map
function ns.setEnabled(enabled)
    GrindArrowDB.hidden = not enabled
    ns.updateMinimapButton()
    ns.refreshPins()
end

local function showZoneTooltip()
    GameTooltip:SetOwner(zoneButton, "ANCHOR_RIGHT")
    GameTooltip:SetText("Grinding zones")
    GameTooltip:AddLine(getZoneDescription(), 1, 1, 1)
    GameTooltip:AddLine("Stars are the top spots.", 1, 0.82, 0)
    GameTooltip:AddLine("Click: all, nearby levels, your level, off", 0.6, 0.6, 0.6)
    GameTooltip:AddLine("Drag: move this button", 0.6, 0.6, 0.6)
    GameTooltip:Show()
end

-- Kept inside the map, which can be smaller than when the button was dragged
local function placeZoneButton()
    local container = WorldMapFrame:GetCanvasContainer()
    local saved = GrindArrowDB.zoneButton or { x = BUTTON_X, y = BUTTON_Y }
    local x = math.max(0, math.min(saved.x, container:GetWidth() - BUTTON_SIZE))
    local y = math.max(0, math.min(saved.y, container:GetHeight() - BUTTON_SIZE))

    zoneButton:ClearAllPoints()
    zoneButton:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", x, y)
end

local function createZoneButton()
    local container = WorldMapFrame:GetCanvasContainer()

    zoneButton = CreateFrame("Button", "GrindArrowZoneButton", WorldMapFrame)
    zoneButton:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    zoneButton:SetFrameLevel(math.min(container:GetFrameLevel() + 9000, 9950))
    zoneButton:SetMovable(true)
    zoneButton:RegisterForDrag("LeftButton")

    local border = zoneButton:CreateTexture(nil, "BACKGROUND")
    border:SetColorTexture(1, 0.8, 0.1, 1)
    border:SetAllPoints()

    local background = zoneButton:CreateTexture(nil, "BORDER")
    background:SetColorTexture(0.1, 0.1, 0.1, 1)
    background:SetPoint("TOPLEFT", 2, -2)
    background:SetPoint("BOTTOMRIGHT", -2, 2)

    zoneButton.text = zoneButton:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    zoneButton.text:SetPoint("CENTER")

    zoneButton:SetScript("OnEnter", showZoneTooltip)
    zoneButton:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    zoneButton:SetScript("OnClick", function()
        for index, mode in ipairs(ZONE_MODES) do
            if mode == getZoneMode() then
                ns.setZoneMode(ZONE_MODES[index % #ZONE_MODES + 1])
                break
            end
        end
        showZoneTooltip()
    end)
    zoneButton:SetScript("OnDragStart", function()
        GameTooltip:Hide()
        zoneButton:StartMoving()
    end)
    zoneButton:SetScript("OnDragStop", function()
        zoneButton:StopMovingOrSizing()
        GrindArrowDB.zoneButton = {
            x = zoneButton:GetLeft() - container:GetLeft(),
            y = zoneButton:GetBottom() - container:GetBottom(),
        }
        placeZoneButton()
    end)
end

EventUtil.ContinueOnAddOnLoaded("Blizzard_WorldMap", function()
    createZoneButton()

    outlineLayer = CreateFrame("Frame", nil, WorldMapFrame:GetCanvas())
    outlineLayer:SetAllPoints()
    ns.createRouteLayers()

    for _, bracket in ipairs(ns.brackets) do
        for index in ipairs(bracket.camps) do
            table.insert(pins, createPin(bracket, index))
        end
    end

    WorldMapFrame:HookScript("OnShow", function()
        placeZoneButton()
        ns.refreshPins()
    end)
    hooksecurefunc(WorldMapFrame, "OnMapChanged", ns.refreshPins)
    hooksecurefunc(WorldMapFrame, "OnCanvasScaleChanged", onZoom)
    hooksecurefunc(WorldMapFrame, "OnCanvasPanChanged", onPan)
end)

if OpenMapAPI then
    OpenMapAPI.RegisterCallback(ns, "OpenMap_StitchedChanged", ns.refreshPins)
    OpenMapAPI.RegisterCallback(ns, "OpenMap_ViewChanged", onPan)
    OpenMapAPI.RegisterMenuToggle("GrindArrow", {
        id = "camps",
        label = "GrindArrow",
        icon = "Interface\\AddOns\\GrindArrow\\Pin.tga",
        get = function()
            return GrindArrowDB ~= nil and not GrindArrowDB.hidden
        end,
        set = ns.setEnabled,
    })
end
