local _, ns = ...

-- Walking routes, calculated by Polestar's pathfinder when that addon is installed.
-- Without it, or when it finds no way, the arrow points straight at the camp.

local TRACK_INTERVAL = 0.2

-- Seconds until the next search, longer after one that found nothing
local SEARCH_DELAY = 3
local RETRY_DELAY = 30

-- In yards
local OFF_ROUTE = 40
local LOOK_AHEAD = 20
local TRACK_AHEAD = 150
local SAME_PLACE = 2

-- How far the walk may bend away from the drawn line, and from the straight line between two pins (yards)
local LINE_DETAIL = 4
local PIN_DETAIL = 30
local PIN_DETAIL_SHARE = 0.01 -- of the route's length, so long routes do not get dozens of pins

local route, wantedCamp, searching
local searchId = 0
local searchX, searchY
local nextSearch, nextTrack = 0, 0

function ns.getRoute()
    return route
end

-- Distance from a position to the line between two points, and how far along that line it is (0 to 1)
local function getDistanceToLine(x, y, from, to)
    local lineX, lineY = to.x - from.x, to.y - from.y
    local lengthSquared = lineX * lineX + lineY * lineY
    local share = 0
    if lengthSquared > 0 then
        share = math.max(0, math.min(1, ((x - from.x) * lineX + (y - from.y) * lineY) / lengthSquared))
    end

    return math.sqrt((x - from.x - share * lineX) ^ 2 + (y - from.y - share * lineY) ^ 2), share
end

-- Marks the points where the walk bends more than the given number of yards
local function markBends(points, first, last, detail, marked)
    local farthest, farthestDistance = nil, detail

    for index = first + 1, last - 1 do
        local distance = getDistanceToLine(points[index].x, points[index].y, points[first], points[last])
        if distance > farthestDistance then
            farthest, farthestDistance = index, distance
        end
    end

    if farthest then
        marked[farthest] = true
        markBends(points, first, farthest, detail, marked)
        markBends(points, farthest, last, detail, marked)
    end
end

-- The first and last point plus the bends in between
local function simplify(points, detail)
    local marked = { [1] = true, [#points] = true }
    markBends(points, 1, #points, detail, marked)

    local kept = {}
    for index, point in ipairs(points) do
        if marked[index] then
            table.insert(kept, point)
        end
    end

    return kept
end

-- Every point gets its distance from the start, measured along the walk
local function measure(points)
    local along = 0

    for index, point in ipairs(points) do
        local previous = points[index - 1]
        if previous then
            along = along + math.sqrt((point.x - previous.x) ^ 2 + (point.y - previous.y) ^ 2)
        end
        point.along = along
    end

    return along
end

local function createRoute(camp, continent, walk)
    local points = {}
    for _, point in ipairs(walk) do
        table.insert(points, { x = point.x, y = point.y })
    end

    points = simplify(points, LINE_DETAIL)
    local length = measure(points)

    -- The start and the camp itself do not need a pin
    local pins = simplify(points, math.max(PIN_DETAIL, length * PIN_DETAIL_SHARE))
    table.remove(pins, 1)
    table.remove(pins)

    return { camp = camp, continent = continent, points = points, pins = pins, length = length, passed = 0, offset = 0 }
end

local function getPointAt(along)
    for index = 2, #route.points do
        local from, to = route.points[index - 1], route.points[index]
        if along < to.along then
            local share = (along - from.along) / (to.along - from.along)
            return from.x + (to.x - from.x) * share, from.y + (to.y - from.y) * share
        end
    end

    local last = route.points[#route.points]

    return last.x, last.y
end

-- The first pin that has not been passed yet
local function findNextPin()
    for index, pin in ipairs(route.pins) do
        if pin.along > route.passed then
            return index
        end
    end
end

-- Finds the player on the part of the route that is still ahead, and not too far ahead, as a winding road can come
-- back next to itself. Where the way in and out of a dead end overlap, the way out counts
local function followRoute(x, y)
    local currentX, currentY = getPointAt(route.passed)
    local current = { x = currentX, y = currentY, along = route.passed }
    local closest, passed

    for index = 2, #route.points do
        local from, to = route.points[index - 1], route.points[index]
        if to.along >= route.passed and from.along <= route.passed + TRACK_AHEAD then
            if from.along < route.passed then
                from = current
            end

            local distance, share = getDistanceToLine(x, y, from, to)
            if not closest or distance <= closest + SAME_PLACE then
                passed = from.along + (to.along - from.along) * share
                closest = math.min(closest or distance, distance)
            end
        end
    end

    route.offset = closest
    route.passed = passed
    route.aimX, route.aimY = getPointAt(passed + LOOK_AHEAD)

    local nextPin = findNextPin()
    if nextPin ~= route.nextPin then
        route.nextPin = nextPin
        ns.refreshRoute()
    end
end

function ns.clearRoute()
    if not wantedCamp then
        return
    end

    -- An answer that is still on its way is ignored
    searchId = searchId + 1
    searching = false
    wantedCamp = nil
    route = nil
    ns.refreshRoute()
end

local function search(camp, continent, x, y)
    nextSearch = GetTime() + SEARCH_DELAY

    -- Polestar loads its maps a moment after login, and never in combat
    local finder = Polestar_NavEngine
    if not finder or InCombatLockdown() or UnitOnTaxi("player") then
        return
    end

    local _, campX, campY = ns.getCampPosition(camp)
    searchId = searchId + 1
    searchX, searchY = x, y
    local id = searchId

    local function onFound(walk)
        if id ~= searchId then
            return
        end

        searching = false
        if type(walk) ~= "table" or #walk < 2 then
            nextSearch = GetTime() + RETRY_DELAY
            return
        end

        route = createRoute(camp, continent, walk)
        nextTrack = 0
        ns.refreshRoute()
    end

    -- Not part of Polestar's public API, so an update of theirs could break this
    local options = { profile = UnitFactionGroup("player"), style = "balanced" }
    searching = pcall(finder.Find, continent, { x = x, y = y }, { x = campX, y = campY }, onFound, options)
end

-- Only once the player has moved as well, otherwise standing next to a route that starts far away would search forever
local function hasLeftRoute(x, y)
    return route.offset > OFF_ROUTE and (x - searchX) ^ 2 + (y - searchY) ^ 2 > OFF_ROUTE ^ 2
end

-- Called all the time while the player is on the way to a camp. Returns the route once there is one
function ns.updateRoute(camp, continent, x, y)
    if not ns.usesRoutes() then
        ns.clearRoute()
        return
    end

    if camp ~= wantedCamp then
        ns.clearRoute()
        wantedCamp = camp
        nextSearch = 0
    end

    local now = GetTime()
    if route and now >= nextTrack then
        nextTrack = now + TRACK_INTERVAL
        followRoute(x, y)
    end

    if not searching and now >= nextSearch and (not route or hasLeftRoute(x, y)) then
        search(camp, continent, x, y)
    end

    return route
end
