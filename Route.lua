local _, ns = ...

-- The way to a camp in legs: walks, flights, boats, the tram and portals. Polestar plans it when that addon is
-- installed. Without it, or when it finds no way, the arrow points straight at the camp.

local TRACK_INTERVAL = 0.2

-- Seconds until the next plan, and until a walk that was not found is tried again
local PLAN_DELAY = 3
local RETRY_DELAY = 30

-- A plan starts with estimates. Each walk to the camp that gets measured can lead to a better one
local MAX_PLANS = 4

-- In yards
local OFF_ROUTE = 40
local REACHED = 12
local LANDED = 200
local DOCKED = 150
local LEFT_BEHIND = 100
local NO_WAY = 100000

-- A boat moves the player without them walking. After walking this many seconds away from the dock they are not on it
local WALKED_AWAY = 10

local ALLIANCE, HORDE = 1, 2

local route, wantedCamp, search
local searchId = 0
local nextPlan, nextTrack = 0, 0

function ns.getRoute()
    return route
end

local function isNear(place, continent, x, y, distance)
    return place.continent == continent and (x - place.x) ^ 2 + (y - place.y) ^ 2 <= distance ^ 2
end

-- Asks Polestar for the fastest way. Prices are the measured walks to the camp in yards, by where they start
local function askPlanner(camp, continent, x, y, prices)
    local nav = Polestar.Nav
    local campContinent, campX, campY = ns.getCampPosition(camp)

    return nav.PlanRoute({
        c = continent,
        wx = x,
        wy = y,
        map = C_Map.GetBestMapForUnit("player"),
        target = { c = campContinent, wx = campX, wy = campY, map = camp.map },
        faction = UnitFactionGroup("player") == "Alliance" and ALLIANCE or HORDE,
        level = UnitLevel("player"),
        speed = nav.travel.GroundSpeed(),
        known = nav.GetKnownTaxiNodes(),
        seen = nav.GetTaxiSeen(),
        maybe = function(node)
            return nav.TaxiMaybe(node.id)
        end,
        walkCost = function(_, startX, startY, isPlayer)
            return prices[isPlayer and "player" or startX .. ":" .. startY]
        end,
    })
end

local function toPlace(point)
    return { continent = point.c, x = point.wx, y = point.wy, z = point.z }
end

-- How close to the end a boat, tram or portal has arrived. Some portals only go to another floor
local function getDockRange(leg)
    if leg.from.continent ~= leg.to.continent then
        return DOCKED
    end

    return math.min(DOCKED, math.sqrt((leg.from.x - leg.to.x) ^ 2 + (leg.from.y - leg.to.y) ^ 2) / 2)
end

-- Walks that follow each other become one leg, as the pathfinder knows the zone borders and lifts in between
local function createLegs(steps)
    local legs = {}

    for _, step in ipairs(steps) do
        local isWalk = step.kind == "walk" or step.kind == "lift"
        local previous = legs[#legs]

        if isWalk and previous and previous.walk then
            previous.to = toPlace(step.to)
            previous.label = step.label
            previous.seconds = previous.seconds + step.seconds
            previous.walk = ns.createWalk({ previous.from, previous.to })
        else
            local leg = { label = step.label, seconds = step.seconds, from = toPlace(step.from), to = toPlace(step.to) }
            if isWalk then
                -- A straight line until the pathfinder has found the way
                leg.walk = ns.createWalk({ leg.from, leg.to })
                leg.nextSearch = 0
            else
                leg.isFlight = step.kind == "fly"
                leg.dockRange = getDockRange(leg)
                leg.walkedAway = 0
                leg.stops = {}
                for _, stop in ipairs(step.stops or { step.from, step.to }) do
                    table.insert(leg.stops, toPlace(stop))
                end
            end
            table.insert(legs, leg)
        end
    end

    return legs
end

-- None of this is in Polestar's public API, so an update of theirs could break it. Then it is a walk all the way
local function planLegs(camp, continent, x, y, prices)
    local planned, steps = pcall(askPlanner, camp, continent, x, y, prices)
    if planned and steps and #steps > 0 then
        return createLegs(steps)
    end

    local campContinent, campX, campY = ns.getCampPosition(camp)
    if campContinent == continent and Polestar_NavEngine then
        local from = { c = continent, wx = x, wy = y }
        local to = { c = continent, wx = campX, wy = campY }

        return createLegs({ { kind = "walk", seconds = 0, from = from, to = to } })
    end
end

-- Two plans with the same rides are the same plan
local function describeRides(legs, first)
    local rides = {}
    for index = first, #legs do
        if not legs[index].walk then
            table.insert(rides, legs[index].label)
        end
    end

    return table.concat(rides, " > ")
end

-- Numbered over the whole way: the bends of the walks, and where a ride starts and ends
local function updatePins()
    route.pins = {}

    for index, leg in ipairs(route.legs) do
        if leg.walk then
            for _, bend in ipairs(leg.walk.bends) do
                table.insert(route.pins, { continent = leg.from.continent, x = bend.x, y = bend.y, leg = index, along = bend.along })
            end
        end

        if index < #route.legs then
            local along = leg.walk and leg.walk.length or 0
            table.insert(route.pins, { continent = leg.to.continent, x = leg.to.x, y = leg.to.y, leg = index, along = along })
        end
    end
end

local function isPassed(pin)
    if pin.leg ~= route.current then
        return pin.leg < route.current
    end

    local walk = route.legs[pin.leg].walk

    return walk ~= nil and pin.along <= walk.passed
end

local function updateNextPin()
    local nextPin
    for index, pin in ipairs(route.pins) do
        if not isPassed(pin) then
            nextPin = index
            break
        end
    end

    if nextPin ~= route.nextPin then
        route.nextPin = nextPin
        ns.refreshRoute()
    end
end

-- An answer that is still on its way is ignored
local function stopSearch()
    searchId = searchId + 1
    if search then
        pcall(Polestar_NavEngine.Cancel, search)
        search = nil
    end
end

local function useLegs(camp, legs, prices, plans)
    stopSearch()
    route = { camp = camp, legs = legs, current = 1, prices = prices, plans = plans }
    nextTrack = 0
    updatePins()
    ns.refreshRoute()
end

-- Without a route a new plan follows after a few seconds
local function dropRoute()
    stopSearch()
    route = nil
    ns.refreshRoute()
end

function ns.clearRoute()
    if wantedCamp then
        wantedCamp = nil
        dropRoute()
    end
end

-- With the real length of the last walk another way can turn out to be faster
local function improvePlan(continent, x, y, length)
    local last = route.legs[#route.legs]
    local start = #route.legs == 1 and "player" or last.from.x .. ":" .. last.from.y
    route.prices[start] = length

    local legs = planLegs(route.camp, continent, x, y, route.prices)
    if legs and describeRides(legs, 1) ~= describeRides(route.legs, 1) then
        useLegs(route.camp, legs, route.prices, route.plans + 1)
    end
end

local function searchWalk(leg, continent, x, y)
    local isCurrent = leg == route.legs[route.current]
    local from = isCurrent and { x = x, y = y } or leg.from

    searchId = searchId + 1
    local id = searchId

    local function onFound(path, reason)
        if id ~= searchId then
            return
        end

        search = nil
        local length = reason == "unreachable" and NO_WAY
        if type(path) == "table" and #path > 1 then
            leg.nextSearch = math.huge
            leg.isMeasured = true
            leg.walk = ns.createWalk(path)
            length = leg.walk.length
            nextTrack = 0
            updatePins()
            ns.refreshRoute()
        end

        if length and leg == route.legs[#route.legs] and route.current == 1 and route.plans < MAX_PLANS then
            improvePlan(continent, x, y, length)
        end
    end

    leg.searchX, leg.searchY = from.x, from.y
    leg.nextSearch = GetTime() + RETRY_DELAY
    local options = { profile = UnitFactionGroup("player"), style = "balanced" }
    local started, job = pcall(Polestar_NavEngine.Find, continent, from, leg.to, onFound, options)
    search = started and job
end

-- One walk at a time: the current one first, then the last, which can still change the plan, then the others.
-- Polestar only has the maps of the continent the player is on
local function searchNextWalk(continent, x, y)
    if search or not Polestar_NavEngine or InCombatLockdown() or UnitOnTaxi("player") then
        return
    end

    local function isOpen(leg)
        return leg.walk and leg.from.continent == continent and GetTime() >= leg.nextSearch
    end

    local legs = route.legs
    for _, leg in ipairs({ legs[route.current], legs[#legs] }) do
        if isOpen(leg) then
            searchWalk(leg, continent, x, y)
            return
        end
    end

    for index = route.current + 1, #legs do
        if isOpen(legs[index]) then
            searchWalk(legs[index], continent, x, y)
            return
        end
    end
end

local function startNextLeg()
    nextTrack = 0
    route.current = route.current + 1

    local leg = route.legs[route.current]
    if not leg then
        dropRoute()
        return
    end

    if leg.walk and not leg.isMeasured then
        leg.nextSearch = 0
    end
end

-- The player left the route. The same rides from here only need a new walk, otherwise it is a new plan
local function replan(continent, x, y)
    nextPlan = GetTime() + PLAN_DELAY

    route.prices.player = nil
    local legs = planLegs(route.camp, continent, x, y, route.prices)
    local leg = route.legs[route.current]
    if legs and describeRides(legs, 1) == describeRides(route.legs, route.current) then
        leg.nextSearch = 0
        return
    end

    if legs then
        useLegs(route.camp, legs, route.prices, 1)
    end
end

local function followWalkLeg(leg, continent, x, y)
    if leg.from.continent ~= continent then
        dropRoute()
        return
    end

    if not leg.isMeasured then
        leg.walk = ns.createWalk({ { x = x, y = y }, leg.to })
        updatePins()
    end

    ns.followWalk(leg.walk, x, y)
    route.aimX, route.aimY = leg.walk.aimX, leg.walk.aimY

    if route.current < #route.legs and isNear(leg.to, continent, x, y, REACHED) then
        startNextLeg()
        return
    end

    if leg.walk.offset <= OFF_ROUTE or search or InCombatLockdown() or GetTime() < nextPlan then
        return
    end

    -- Only once the player has moved as well, otherwise standing next to a walk that starts far away would never end
    if (x - leg.searchX) ^ 2 + (y - leg.searchY) ^ 2 > OFF_ROUTE ^ 2 then
        replan(continent, x, y)
    end
end

-- Waiting for a flight, boat or tram, or travelling on one
local function followRide(leg, continent, x, y)
    if not leg.isFlight and isNear(leg.to, continent, x, y, leg.dockRange) then
        startNextLeg()
        return
    end

    if isNear(leg.from, continent, x, y, LEFT_BEHIND) then
        leg.walkedAway = 0
        if not isNear(leg.from, continent, x, y, REACHED) then
            route.aimX, route.aimY = leg.from.x, leg.from.y
        end
        return
    end

    if GetUnitSpeed("player") > 0 then
        leg.walkedAway = leg.walkedAway + TRACK_INTERVAL
    end

    if leg.isFlight or leg.walkedAway > WALKED_AWAY then
        dropRoute()
    end
end

local function followRoute(continent, x, y)
    local leg = route.legs[route.current]
    route.aimX, route.aimY = nil, nil

    if UnitOnTaxi("player") then
        route.isFlying = true
        return
    end

    if route.isFlying then
        route.isFlying = false
        if leg.isFlight and isNear(leg.to, continent, x, y, LANDED) then
            startNextLeg()
        else
            dropRoute()
        end
    elseif leg.walk then
        followWalkLeg(leg, continent, x, y)
    else
        followRide(leg, continent, x, y)
    end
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
        nextPlan = 0
    end

    local now = GetTime()
    if not route and now >= nextPlan and not UnitOnTaxi("player") and not InCombatLockdown() then
        nextPlan = now + PLAN_DELAY
        local legs = planLegs(camp, continent, x, y, {})
        if legs then
            useLegs(camp, legs, {}, 1)
        end
    end

    if route and now >= nextTrack then
        nextTrack = now + TRACK_INTERVAL
        followRoute(continent, x, y)
    end

    if route then
        updateNextPin()
        searchNextWalk(continent, x, y)
    end

    return route
end
