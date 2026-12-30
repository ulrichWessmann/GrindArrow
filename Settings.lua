local _, ns = ...

-- How hard a camp is for the player, from easiest to hardest. The defaults are the usual quest colours.
ns.difficulties = {
    trivial = { name = "Trivial", color = "ff9d9d9d" },
    easy = { name = "Easy", color = "ff40bf40" },
    level = { name = "On level", color = "ffffd100" },
    hard = { name = "Hard", color = "ffff8040" },
    veryHard = { name = "Very hard", color = "ffff2020" },
}

local DIFFICULTY_ORDER = { "trivial", "easy", "level", "hard", "veryHard" }
local DEFAULT_OPACITY = 85
local DEFAULT_LEVEL_RANGE = 5

local category
local colors = {}

local function readColors()
    for key, difficulty in pairs(ns.difficulties) do
        local color = CreateColorFromHexString(GrindArrowSettings[key] or difficulty.color)
        colors[key] = { color.r, color.g, color.b }
    end
end

-- Lowest and highest mob level
function ns.getCampLevels(camp)
    local low, high = camp.levels:match("(%d+)-(%d+)")

    return tonumber(low), tonumber(high)
end

function ns.getDifficulty(camp)
    local low, high = ns.getCampLevels(camp)
    local difference = math.floor((low + high) / 2 + 0.5) - ns.getLevel()

    if difference >= 5 then
        return "veryHard"
    end

    if difference >= 3 then
        return "hard"
    end

    if difference >= -2 then
        return "level"
    end

    if -difference <= UnitQuestTrivialLevelRange("player") then
        return "easy"
    end

    return "trivial"
end

function ns.getDifficultyColor(camp)
    return colors[ns.getDifficulty(camp)]
end

function ns.getModalOpacity()
    return (GrindArrowSettings.modalOpacity or DEFAULT_OPACITY) / 100
end

function ns.getLevelRange()
    return GrindArrowSettings.levelRange or DEFAULT_LEVEL_RANGE
end

function ns.isNearby(camp)
    local low, high = ns.getCampLevels(camp)
    local range = ns.getLevelRange()

    return low <= ns.getLevel() + range and high >= ns.getLevel() - range
end

function ns.showsQuests()
    return GrindArrowSettings.quests ~= false
end

function ns.usesRoutes()
    return GrindArrowSettings.routes ~= false
end

function ns.showsMinimapRoute()
    return GrindArrowSettings.minimapRoute ~= false
end

function ns.openSettings()
    Settings.OpenToCategory(category:GetID())
end

local function createSliderOptions(low, high, step, unit)
    local options = Settings.CreateSliderOptions(low, high, step)
    options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return math.floor(value + 0.5) .. unit
    end)

    return options
end

function ns.initSettings()
    GrindArrowSettings = GrindArrowSettings or {}

    category = Settings.RegisterVerticalLayoutCategory("GrindArrow")

    local opacity = Settings.RegisterAddOnSetting(category, "GrindArrow_ModalOpacity", "modalOpacity", GrindArrowSettings, Settings.VarType.Number, "Window opacity", DEFAULT_OPACITY)
    Settings.CreateSlider(category, opacity, createSliderOptions(0, 100, 5, "%"), "How solid the background of the grind timer, buffs and gear windows is. The text always stays readable.")
    opacity:SetValueChangedCallback(function()
        ns.updateTimerOpacity()
        ns.updateBuffOpacity()
        ns.updateGearOpacity()
    end)

    local levelRange = Settings.RegisterAddOnSetting(category, "GrindArrow_LevelRange", "levelRange", GrindArrowSettings, Settings.VarType.Number, "Nearby zones: level range", DEFAULT_LEVEL_RANGE)
    Settings.CreateSlider(category, levelRange, createSliderOptions(1, 20, 1, " levels"), "How many levels above or below yours a zone can be when the map shows nearby zones, or when you click the arrow.")
    levelRange:SetValueChangedCallback(function()
        ns.updateZoneCamps()
        ns.refreshPins()
    end)

    local quests = Settings.RegisterAddOnSetting(category, "GrindArrow_Quests", "quests", GrindArrowSettings, Settings.VarType.Boolean, "Show quests from Questie", true)
    Settings.CreateCheckbox(category, quests, "Lists quests you can pick up for a camp and on the way there. Only works with Questie installed.")

    local routes = Settings.RegisterAddOnSetting(category, "GrindArrow_Routes", "routes", GrindArrowSettings, Settings.VarType.Boolean, "Routes from Polestar", true)
    Settings.CreateCheckbox(category, routes, "The arrow follows the fastest way with walks, flights and boats, and the map shows it with numbered pins. Only works with Polestar installed. Walks are straight lines when its real walking paths are turned off.")

    local minimapRoute = Settings.RegisterAddOnSetting(category, "GrindArrow_MinimapRoute", "minimapRoute", GrindArrowSettings, Settings.VarType.Boolean, "Route on the minimap", true)
    Settings.CreateCheckbox(category, minimapRoute, "Shows the walk you are on and its pins on the minimap as well.")

    for _, key in ipairs(DIFFICULTY_ORDER) do
        local difficulty = ns.difficulties[key]
        local setting = Settings.RegisterAddOnSetting(category, "GrindArrow_Color_" .. key, key, GrindArrowSettings, Settings.VarType.String, "Zone colour: " .. difficulty.name, difficulty.color)
        Settings.CreateColorSwatch(category, setting, "Colour of the map icon and outline for zones that are " .. difficulty.name:lower() .. " for you.")
        setting:SetValueChangedCallback(function()
            readColors()
            ns.refreshPins()
        end)
    end

    Settings.RegisterAddOnCategory(category)
    readColors()
end
