local _, ns = ...

-- A walk is the path to one place: its points, the bends that get a pin, and how far along the player is

-- In yards
local LOOK_AHEAD = 20
local TRACK_AHEAD = 150
local SAME_PLACE = 2

-- How far the path may bend away from the drawn line, and from the straight line between two pins (yards)
local LINE_DETAIL = 4
local PIN_DETAIL = 30
local PIN_DETAIL_SHARE = 0.01 -- of the walk's length, so long walks do not get dozens of pins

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

function ns.createWalk(path)
    local points = {}
    for _, point in ipairs(path) do
        table.insert(points, { x = point.x, y = point.y })
    end

    points = simplify(points, LINE_DETAIL)
    local length = measure(points)

    -- The start and the end do not count as bends
    local bends = simplify(points, math.max(PIN_DETAIL, length * PIN_DETAIL_SHARE))
    table.remove(bends, 1)
    table.remove(bends)

    return { points = points, bends = bends, length = length, passed = 0, offset = 0 }
end

local function getPointAt(walk, along)
    for index = 2, #walk.points do
        local from, to = walk.points[index - 1], walk.points[index]
        if along < to.along then
            local share = (along - from.along) / (to.along - from.along)
            return from.x + (to.x - from.x) * share, from.y + (to.y - from.y) * share
        end
    end

    local last = walk.points[#walk.points]

    return last.x, last.y
end

-- Finds the player on the part of the walk that is still ahead, and not too far ahead, as a winding road can come
-- back next to itself. Where the way in and out of a dead end overlap, the way out counts
function ns.followWalk(walk, x, y)
    local currentX, currentY = getPointAt(walk, walk.passed)
    local current = { x = currentX, y = currentY, along = walk.passed }
    local closest, passed

    for index = 2, #walk.points do
        local from, to = walk.points[index - 1], walk.points[index]
        if to.along >= walk.passed and from.along <= walk.passed + TRACK_AHEAD then
            if from.along < walk.passed then
                from = current
            end

            local distance, share = getDistanceToLine(x, y, from, to)
            if not closest or distance <= closest + SAME_PLACE then
                passed = from.along + (to.along - from.along) * share
                closest = math.min(closest or distance, distance)
            end
        end
    end

    walk.offset = closest
    walk.passed = passed
    walk.aimX, walk.aimY = getPointAt(walk, passed + LOOK_AHEAD)
end
