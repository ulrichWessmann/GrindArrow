local _, ns = ...

local THICKNESS = { line = 4, shadow = 7 }
local PIN_SIZE = 20

local WALK_COLOR = { 0.25, 0.7, 1 }
local RIDE_COLOR = { 1, 0.75, 0.2 }

local lineLayer, pinLayer
local lines, pins = {}, {}
local lineCount = 0

local function getWorldCorner(map, x, y)
    local continent, position = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(x, y))
    if not position then
        return
    end

    return continent, position:GetXY()
end

-- Returns a function that turns world coordinates into a place on the open map, or nil if they are not on it
local function getProjection()
    local canvas = WorldMapFrame:GetCanvas()
    local canvasWidth, canvasHeight = canvas:GetWidth(), canvas:GetHeight()

    if OpenMapAPI and OpenMapAPI.IsStitched() then
        return function(place)
            local left, top = OpenMapAPI.CanvasFromWorldPos(place.continent, place.x, place.y)
            if left then
                return left * canvasWidth, top * canvasHeight
            end
        end
    end

    local map = WorldMapFrame:GetMapID()
    local info = C_Map.GetMapInfo(map)
    if not info or info.mapType < Enum.UIMapType.Continent then
        return
    end

    local continent, north, west = getWorldCorner(map, 0, 0)
    local _, south, east = getWorldCorner(map, 1, 1)
    if not south then
        return
    end

    return function(place)
        if place.continent == continent then
            return (west - place.y) / (west - east) * canvasWidth, (north - place.x) / (north - south) * canvasHeight
        end
    end
end

-- Shared with the minimap
function ns.createRouteLine(parent)
    local shadow = parent:CreateLine(nil, "BACKGROUND")
    shadow:SetColorTexture(0, 0, 0, 0.7)

    local line = parent:CreateLine(nil, "ARTWORK")
    line:SetColorTexture(WALK_COLOR[1], WALK_COLOR[2], WALK_COLOR[3])

    return { shadow = shadow, line = line }
end

function ns.createRoutePin(parent, number, size)
    local pin = CreateFrame("Frame", nil, parent)
    pin:SetSize(size, size)

    local icon = pin:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\AddOns\\GrindArrow\\Step.tga")
    icon:SetAllPoints()

    local label = pin:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    label:SetPoint("CENTER", 0, 0)
    label:SetText(number)

    return pin
end

local function drawLine(from, to, project, color, alpha)
    local startX, startY = project(from)
    local endX, endY = project(to)
    if not startX or not endX then
        return
    end

    lineCount = lineCount + 1
    if not lines[lineCount] then
        lines[lineCount] = ns.createRouteLine(lineLayer)
    end

    local canvas = WorldMapFrame:GetCanvas()
    for part, thickness in pairs(THICKNESS) do
        local line = lines[lineCount][part]
        line:SetStartPoint("TOPLEFT", canvas, startX, -startY)
        line:SetEndPoint("TOPLEFT", canvas, endX, -endY)
        line:SetThickness(thickness / WorldMapFrame:GetCanvasScale())
        line:SetAlpha(alpha)
        line:Show()
    end
    lines[lineCount].line:SetColorTexture(color[1], color[2], color[3])
end

-- Only the part that is still ahead of the player. A walk that is not measured yet is a faint straight line
local function drawLegs(route, project)
    lineCount = 0

    for index = route.current, #route.legs do
        local leg = route.legs[index]
        if leg.walk then
            local points, continent = leg.walk.points, leg.from.continent
            for pointIndex = 2, #points do
                local from, to = points[pointIndex - 1], points[pointIndex]
                if to.along > leg.walk.passed then
                    from = { continent = continent, x = from.x, y = from.y }
                    to = { continent = continent, x = to.x, y = to.y }
                    drawLine(from, to, project, WALK_COLOR, leg.isMeasured and 1 or 0.4)
                end
            end
        else
            for stopIndex = 2, #leg.stops do
                drawLine(leg.stops[stopIndex - 1], leg.stops[stopIndex], project, RIDE_COLOR, 1)
            end
        end
    end

    for index = lineCount + 1, #lines do
        lines[index].shadow:Hide()
        lines[index].line:Hide()
    end
end

local function drawPins(route, project)
    local canvas = WorldMapFrame:GetCanvas()
    local canvasScale = WorldMapFrame:GetCanvasScale()

    for index, step in ipairs(route.pins) do
        if not pins[index] then
            pins[index] = ns.createRoutePin(pinLayer, index, PIN_SIZE)
        end

        local pin = pins[index]
        local x, y = project(step)
        if x and route.nextPin and index >= route.nextPin then
            pin:SetScale(1 / canvasScale)
            pin:SetPoint("CENTER", canvas, "TOPLEFT", x * canvasScale, -y * canvasScale)
            pin:Show()
        else
            pin:Hide()
        end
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
    local project = route and getProjection()
    if not project then
        ns.hideRoute()
        return
    end

    drawLegs(route, project)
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
