local _, ns = ...

local LINE_THICKNESS = 4
local SHADOW_THICKNESS = 7
local PIN_SIZE = 20

local lineLayer, pinLayer
local lines, pins = {}, {}

local function getWorldCorner(map, x, y)
    local continent, position = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(x, y))
    if not position then
        return
    end

    return continent, position:GetXY()
end

-- Returns a function that turns world coordinates into a place on the open map, or nil if the route is not on it
local function getProjection(route)
    local map = WorldMapFrame:GetMapID()
    if OpenMapAPI and OpenMapAPI.IsStitched() then
        map = route.camp.map
    else
        local info = C_Map.GetMapInfo(map)
        if not info or info.mapType < Enum.UIMapType.Continent then
            return
        end
    end

    local left, top, width, height = ns.getZoneRect(map)
    local continent, north, west = getWorldCorner(map, 0, 0)
    local _, south, east = getWorldCorner(map, 1, 1)
    if not left or not south or continent ~= route.continent then
        return
    end

    local canvas = WorldMapFrame:GetCanvas()
    local canvasWidth, canvasHeight = canvas:GetWidth(), canvas:GetHeight()

    return function(x, y)
        return (left + (west - y) / (west - east) * width) * canvasWidth,
            (top + (north - x) / (north - south) * height) * canvasHeight
    end
end

local function getLine(index)
    if not lines[index] then
        local shadow = lineLayer:CreateLine(nil, "BACKGROUND")
        shadow:SetColorTexture(0, 0, 0, 0.7)

        local line = lineLayer:CreateLine(nil, "ARTWORK")
        line:SetColorTexture(0.25, 0.7, 1, 1)

        lines[index] = { shadow = shadow, line = line }
    end

    return lines[index]
end

local function drawLine(line, thickness, startX, startY, endX, endY)
    local canvas = WorldMapFrame:GetCanvas()

    line:SetStartPoint("TOPLEFT", canvas, startX, -startY)
    line:SetEndPoint("TOPLEFT", canvas, endX, -endY)
    line:SetThickness(thickness / WorldMapFrame:GetCanvasScale())
    line:Show()
end

-- Only the part that is still ahead of the player
local function drawLines(route, project)
    local count = 0

    for index = 2, #route.points do
        local from, to = route.points[index - 1], route.points[index]
        if to.along > route.passed then
            local startX, startY = project(from.x, from.y)
            local endX, endY = project(to.x, to.y)
            count = count + 1
            drawLine(getLine(count).shadow, SHADOW_THICKNESS, startX, startY, endX, endY)
            drawLine(getLine(count).line, LINE_THICKNESS, startX, startY, endX, endY)
        end
    end

    for index = count + 1, #lines do
        lines[index].shadow:Hide()
        lines[index].line:Hide()
    end
end

local function getPin(index)
    if not pins[index] then
        local pin = CreateFrame("Frame", nil, pinLayer)
        pin:SetSize(PIN_SIZE, PIN_SIZE)

        local icon = pin:CreateTexture(nil, "ARTWORK")
        icon:SetTexture("Interface\\AddOns\\GrindArrow\\Step.tga")
        icon:SetAllPoints()

        local number = pin:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        number:SetPoint("CENTER", 0, 0)
        number:SetText(index)

        pins[index] = pin
    end

    return pins[index]
end

local function drawPins(route, project)
    local canvas = WorldMapFrame:GetCanvas()
    local canvasScale = WorldMapFrame:GetCanvasScale()

    for index, step in ipairs(route.pins) do
        local pin = getPin(index)
        local x, y = project(step.x, step.y)
        pin:SetScale(1 / canvasScale)
        pin:SetPoint("CENTER", canvas, "TOPLEFT", x * canvasScale, -y * canvasScale)
        pin:SetShown(step.along > route.passed)
    end

    for index = #route.pins + 1, #pins do
        pins[index]:Hide()
    end
end

function ns.hideRoute()
    lineLayer:Hide()
    pinLayer:Hide()
end

function ns.refreshRoute()
    if not lineLayer or not WorldMapFrame:IsShown() then
        return
    end

    local route = ns.getRoute()
    local project = route and getProjection(route)
    if not project then
        ns.hideRoute()
        return
    end

    drawLines(route, project)
    drawPins(route, project)
    lineLayer:Show()
    pinLayer:Show()
end

function ns.setRouteLevels(lineLevel, pinLevel)
    lineLayer:SetFrameLevel(lineLevel)
    pinLayer:SetFrameLevel(pinLevel)
end

function ns.createRouteLayers()
    lineLayer = CreateFrame("Frame", nil, WorldMapFrame:GetCanvas())
    lineLayer:SetAllPoints()

    pinLayer = CreateFrame("Frame", nil, WorldMapFrame:GetCanvas())
    pinLayer:SetAllPoints()
end
