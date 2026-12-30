local _, ns = ...

local DEFAULT_ANGLE = 215

local button

local function place()
    local angle = math.rad(GrindArrowDB.minimapAngle or DEFAULT_ANGLE)
    local radius = Minimap:GetWidth() / 2 + 5

    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function followCursor()
    local centerX, centerY = Minimap:GetCenter()
    local cursorX, cursorY = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()

    GrindArrowDB.minimapAngle = math.deg(math.atan2(cursorY / scale - centerY, cursorX / scale - centerX))
    place()
end

local function isZoneMode(mode)
    return ns.getZoneMode() == mode
end

local function openMenu()
    MenuUtil.CreateContextMenu(button, function(_, menu)
        menu:CreateTitle("GrindArrow")
        menu:CreateCheckbox("Enabled", function()
            return not GrindArrowDB.hidden
        end, function()
            ns.setEnabled(GrindArrowDB.hidden)
        end)

        menu:CreateTitle("Zones on the map")
        menu:CreateRadio("All", isZoneMode, ns.setZoneMode, "all")
        menu:CreateRadio("Within " .. ns.getLevelRange() .. " levels", isZoneMode, ns.setZoneMode, "near")
        menu:CreateRadio("My level", isZoneMode, ns.setZoneMode, "level")
        menu:CreateRadio("Off", isZoneMode, ns.setZoneMode, "off")

        menu:CreateTitle("Tools")
        menu:CreateButton("Grind timer", ns.toggleTimerWindow)
        menu:CreateButton("Buffs", ns.toggleBuffWindow)
        menu:CreateButton("Gear upgrades", ns.toggleGearWindow)
        menu:CreateButton("Settings", ns.openSettings)
    end)
end

local function showTooltip()
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:SetText("GrindArrow")
    ns.addTimerSnapshot(GameTooltip)
    GameTooltip:AddLine("Left-click: grind timer", 1, 1, 1)
    GameTooltip:AddLine("Right-click: options", 1, 1, 1)
    GameTooltip:AddLine("Drag: move around the minimap", 0.6, 0.6, 0.6)
    GameTooltip:Show()
end

-- Keeps the timer in the tooltip counting while the mouse is over the icon
function ns.refreshMinimapTooltip()
    if button and GameTooltip:IsOwned(button) then
        showTooltip()
    end
end

function ns.updateMinimapButton()
    button.icon:SetDesaturated(GrindArrowDB.hidden == true)
    button.icon:SetAlpha(GrindArrowDB.hidden and 0.6 or 1)
end

function ns.initMinimapButton()
    button = CreateFrame("Button", "GrindArrowMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetSize(20, 20)
    background:SetPoint("TOPLEFT", 7, -5)

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetTexture("Interface\\AddOns\\GrindArrow\\Arrow.tga")
    button.icon:SetVertexColor(0.25, 1, 0.25)
    button.icon:SetSize(17, 17)
    button.icon:SetPoint("TOPLEFT", 7, -6)

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")

    button:SetScript("OnEnter", showTooltip)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    button:SetScript("OnClick", function(_, mouseButton)
        GameTooltip:Hide()
        if mouseButton == "RightButton" then
            openMenu()
        else
            ns.toggleTimerWindow()
        end
    end)
    button:SetScript("OnDragStart", function()
        GameTooltip:Hide()
        button:SetScript("OnUpdate", followCursor)
    end)
    button:SetScript("OnDragStop", function()
        button:SetScript("OnUpdate", nil)
    end)

    place()
    ns.updateMinimapButton()
end
