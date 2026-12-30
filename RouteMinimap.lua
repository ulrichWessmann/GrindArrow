local _, ns = ...

local THICKNESS = { line = 3, shadow = 5 }
local PIN_SIZE = 16
local EDGE = 4

-- Above the minimap itself, under the buttons around it
local LEVEL = 3

local layer
local lines, pins = {}, {}

function ns.createMinimapRoute()
    layer = CreateFrame("Frame", nil, Minimap)
    layer:SetAllPoints()
    layer:SetFrameLevel(Minimap:GetFrameLevel() + LEVEL)
    layer:Hide()
end

local function isRotating()
    return GetCVar("rotateMinimap") == "1" and not C_Minimap.IsRotateMinimapIgnored()
end

-- Returns a function that turns world coordinates into pixels right of and above the middle of the minimap
local function getProjection(playerX, playerY)
    local scale = Minimap:GetWidth() / 2 / C_Minimap.GetViewRadius()
    local facing = isRotating() and GetPlayerFacing() or 0
    local cos, sin = math.cos(facing), math.sin(facing)

    return function(x, y)
        local right, up = (playerY - y) * scale, (x - playerX) * scale

        return right * cos + up * sin, up * cos - right * sin
    end
end

-- The part of a line that is inside a circle around the middle, or nil
local function clip(startX, startY, endX, endY, radius)
    local lengthX, lengthY = endX - startX, endY - startY
    local a = lengthX ^ 2 + lengthY ^ 2
    local b = startX * lengthX + startY * lengthY
    local root = b ^ 2 - a * (startX ^ 2 + startY ^ 2 - radius ^ 2)
    if a == 0 or root <= 0 then
        return
    end

    root = math.sqrt(root)
    local from, to = math.max(0, (-b - root) / a), math.min(1, (-b + root) / a)
    if from >= to then
        return
    end

    return startX + lengthX * from, startY + lengthY * from, startX + lengthX * to, startY + lengthY * to
end

local function drawLine(index, startX, startY, endX, endY)
    if not lines[index] then
        lines[index] = ns.createRouteLine(layer)
    end

    for part, thickness in pairs(THICKNESS) do
        local line = lines[index][part]
        line:SetStartPoint("CENTER", layer, startX, startY)
        line:SetEndPoint("CENTER", layer, endX, endY)
        line:SetThickness(thickness)
        line:Show()
    end
end

local function drawLines(walk, project, radius)
    local count = 0

    for index = 2, #walk.points do
        local from, to = walk.points[index - 1], walk.points[index]
        if to.along > walk.passed then
            local startX, startY = project(from.x, from.y)
            local endX, endY = project(to.x, to.y)
            startX, startY, endX, endY = clip(startX, startY, endX, endY, radius)
            if startX then
                count = count + 1
                drawLine(count, startX, startY, endX, endY)
            end
        end
    end

    for index = count + 1, #lines do
        lines[index].shadow:Hide()
        lines[index].line:Hide()
    end
end

local function drawPins(route, project, radius)
    local walk = route.legs[route.current].walk

    for index, step in ipairs(route.pins) do
        if not pins[index] then
            pins[index] = ns.createRoutePin(layer, index, PIN_SIZE)
        end

        local x, y = project(step.x, step.y)
        local isAhead = step.leg == route.current and step.along > walk.passed
        pins[index]:SetPoint("CENTER", layer, "CENTER", x, y)
        pins[index]:SetShown(isAhead and x ^ 2 + y ^ 2 < radius ^ 2)
    end

    for index = #route.pins + 1, #pins do
        pins[index]:Hide()
    end
end

function ns.drawMinimapRoute()
    local route = ns.showsMinimapRoute() and ns.getRoute()
    local leg = route and route.legs[route.current]
    local continent, playerX, playerY = ns.getPlayerPosition()
    if not leg or not leg.walk or leg.from.continent ~= continent then
        layer:Hide()
        return
    end

    local project = getProjection(playerX, playerY)
    local radius = Minimap:GetWidth() / 2 - EDGE
    drawLines(leg.walk, project, radius)
    drawPins(route, project, radius)
    layer:Show()
end
