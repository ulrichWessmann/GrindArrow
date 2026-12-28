local _, ns = ...

-- Quests come from Questie if it is installed. Without it nothing here does anything.

local CACHE_TIME = 10

-- Reading a quest for the first time takes a moment, so only a few are read at once
local READS_PER_PASS = 20
local PASS_DELAY = 0.2

-- A quest giver is on the way if visiting adds at most this many yards
local MAX_DETOUR = 300
local MAX_LINES = 3

local questInfo = {}
local results = {}
local failed = false

for _, bracket in ipairs(ns.brackets) do
    for index, camp in ipairs(bracket.camps) do
        camp.npcs = {}
        for _, npcID in ipairs(ns.campMobs[bracket.min][index]) do
            camp.npcs[npcID] = true
        end
    end
end

local function isQuestieReady()
    return Questie and Questie.API and Questie.API.isReady and QuestieLoader
end

-- First spawn point that is on a map
local function findSpawn(spawns)
    local zones = QuestieLoader:ImportModule("ZoneDB")

    for areaID, points in pairs(spawns or {}) do
        local map = zones:GetUiMapIdByAreaId(areaID)
        local point = points[1]
        if map and map > 0 and point and point[1] > 0 then
            return map, point[1], point[2]
        end
    end
end

-- Quest givers are NPCs or objects such as wanted posters
local function readGiver(info, startedBy)
    local db = QuestieLoader:ImportModule("QuestieDB")
    local queries = { db.QueryNPCSingle, db.QueryObjectSingle }

    for kind, query in ipairs(queries) do
        for _, id in ipairs(startedBy and startedBy[kind] or {}) do
            local map, x, y = findSpawn(query(id, "spawns"))
            if map then
                info.giver, info.map, info.x, info.y = query(id, "name"), map, x, y
                info.continent, info.north, info.west = ns.getCampPosition(info)
                return
            end
        end
    end
end

-- Every mob the quest wants killed, or that drops something it wants
local function readTargets(info, objectives)
    local db = QuestieLoader:ImportModule("QuestieDB")
    info.targets = {}

    for _, objective in pairs(objectives and objectives[1] or {}) do
        info.targets[objective[1]] = true
    end

    for _, objective in pairs(objectives and objectives[3] or {}) do
        for _, npcID in pairs(db.QueryItemSingle(objective[1], "npcDrops") or {}) do
            info.targets[npcID] = true
        end
    end

    for _, objective in pairs(objectives and objectives[5] or {}) do
        for _, npcID in pairs(objective[1]) do
            info.targets[npcID] = true
        end
    end
end

local function readQuest(questID)
    local query = QuestieLoader:ImportModule("QuestieDB").QueryQuestSingle
    local info = { name = query(questID, "name"), level = query(questID, "questLevel") or 0 }

    readGiver(info, query(questID, "startedBy"))
    readTargets(info, query(questID, "objectives"))

    return info
end

local function isForCamp(info, camp)
    for npcID in pairs(info.targets) do
        if camp.npcs[npcID] then
            return true
        end
    end

    return false
end

local function getDistance(north, west, otherNorth, otherWest)
    return math.sqrt((north - otherNorth) ^ 2 + (west - otherWest) ^ 2)
end

-- Extra yards for visiting the quest giver before the camp, or nil if that is another continent
local function getDetour(info, camp)
    local continent, north, west = ns.getPlayerPosition()
    local campContinent, campNorth, campWest = ns.getCampPosition(camp)
    if not continent or continent ~= info.continent or continent ~= campContinent then
        return
    end

    return getDistance(north, west, info.north, info.west) + getDistance(info.north, info.west, campNorth, campWest)
        - getDistance(north, west, campNorth, campWest)
end

local function addGiver(givers, info, detour)
    for _, giver in ipairs(givers) do
        if giver.name == info.giver then
            giver.count = giver.count + 1
            return
        end
    end

    table.insert(givers, { name = info.giver, count = 1, detour = detour })
end

-- Some quests exist in several versions with the same name and giver
local function addCampQuest(quests, info)
    for _, quest in ipairs(quests) do
        if quest.name == info.name and quest.giver == info.giver then
            return
        end
    end

    table.insert(quests, info)
end

local function collect(camp)
    local result = { forCamp = {}, givers = {}, inZone = 0, complete = true }
    local reads = 0

    for questID in pairs(QuestieLoader:ImportModule("AvailableQuests").__availableQuests) do
        if not questInfo[questID] and reads < READS_PER_PASS then
            reads = reads + 1
            questInfo[questID] = readQuest(questID)
        end

        local info = questInfo[questID]
        if not info then
            result.complete = false
        elseif info.giver then
            if info.map == camp.map then
                result.inZone = result.inZone + 1
            end

            local detour = getDetour(info, camp)
            if isForCamp(info, camp) then
                addCampQuest(result.forCamp, info)
            elseif detour and detour <= MAX_DETOUR then
                addGiver(result.givers, info, detour)
            end
        end
    end

    table.sort(result.forCamp, function(a, b)
        if a.level == b.level then
            return a.name < b.name
        end
        return a.level < b.level
    end)
    table.sort(result.givers, function(a, b)
        return a.detour < b.detour
    end)

    return result
end

local function getQuests(camp)
    if failed or not isQuestieReady() or not ns.showsQuests() then
        return
    end

    local cached = results[camp]
    if cached and GetTime() < cached.expires then
        return cached
    end

    -- Questie can change how it keeps its quests at any time, which must not break the arrow
    local ok, result = pcall(collect, camp)
    if not ok then
        failed = true
        print("|cff40ff40GrindArrow:|r could not read the quests from Questie, so they are left out.")
        return
    end

    result.expires = GetTime() + (result.complete and CACHE_TIME or PASS_DELAY)
    results[camp] = result

    return result
end

-- How many quests that can be picked up want the mobs of this camp
function ns.getCampQuestCount(camp)
    local quests = getQuests(camp)

    return quests and #quests.forCamp or 0
end

function ns.addQuestInfo(tooltip, camp)
    local quests = getQuests(camp)
    if not quests then
        return
    end

    if #quests.forCamp > 0 then
        tooltip:AddLine(" ")
        tooltip:AddLine("Quests to pick up for these mobs")
        for index, info in ipairs(quests.forCamp) do
            if index > MAX_LINES then
                tooltip:AddLine("and " .. #quests.forCamp - MAX_LINES .. " more", 0.6, 0.6, 0.6)
                break
            end

            local place = info.giver .. " (" .. math.floor(info.x + 0.5) .. ", " .. math.floor(info.y + 0.5) .. ")"
            if info.map ~= camp.map then
                place = place .. ", " .. ns.getZoneName(info.map)
            end
            tooltip:AddDoubleLine("[" .. info.level .. "] " .. info.name, place, 1, 1, 1, 0.6, 0.6, 0.6)
        end
    end

    if #quests.givers > 0 then
        tooltip:AddLine(" ")
        tooltip:AddLine("Quest givers on the way")
        for index, giver in ipairs(quests.givers) do
            if index > MAX_LINES then
                tooltip:AddLine("and " .. #quests.givers - MAX_LINES .. " more", 0.6, 0.6, 0.6)
                break
            end

            local quantity = giver.count == 1 and "1 quest" or giver.count .. " quests"
            tooltip:AddDoubleLine(giver.name .. ", " .. quantity, "+" .. math.floor(giver.detour) .. " yd", 1, 1, 1, 0.6, 0.6, 0.6)
        end
    end

    if quests.inZone > 0 then
        tooltip:AddLine(" ")
        tooltip:AddDoubleLine("Quests in " .. ns.getZoneName(camp.map), quests.inZone, 1, 0.82, 0, 1, 1, 1)
    end
end
