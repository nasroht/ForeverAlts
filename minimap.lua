-- ============================================================================
-- ForeverAlts: Retro Alt Tracker
-- File: minimap.lua
-- Moveable minimap button with retro ASCII quick-status tooltip.
-- Anchors dynamically to the outside of the minimap circle with smooth dragging.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["foreveralts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts
_G["clialts"] = ForeverAlts
local CLIAlts = ForeverAlts

local MINIMAP_ICON_TEXTURE = "Interface\\AddOns\\" .. (addonName or "ForeverAlts") .. "\\media\\minimap_icon.tga"
local MINIMAP_XMAS_HAT_TEXTURE = "Interface\\AddOns\\" .. (addonName or "ForeverAlts") .. "\\media\\xmas_hat.tga"
local MINIMAP_EASTER_EARS_TEXTURE = "Interface\\AddOns\\" .. (addonName or "ForeverAlts") .. "\\media\\easter_ears.tga"
ForeverAlts.MINIMAP_ICON_TEXTURE = MINIMAP_ICON_TEXTURE
ForeverAlts.MINIMAP_XMAS_HAT_TEXTURE = MINIMAP_XMAS_HAT_TEXTURE
ForeverAlts.MINIMAP_EASTER_EARS_TEXTURE = MINIMAP_EASTER_EARS_TEXTURE

local minimapBtn = nil

local function GetDateTable(now)
    if type(now) == "table" then return now end
    if type(date) == "function" then
        local ok, res = pcall(date, "*t")
        if ok and type(res) == "table" then
            return res
        end
    end
    return nil
end

local function ToJulianDay(y, m, d)
    local a = math.floor((14 - m) / 12)
    local yr = y + 4800 - a
    local mo = m + 12 * a - 3
    return d + math.floor((153 * mo + 2) / 5) + 365 * yr
        + math.floor(yr / 4) - math.floor(yr / 100) + math.floor(yr / 400) - 32045
end

-- Returns month, day of Gregorian Easter Sunday for a given year (Meeus/Jones/Butcher algorithm).
function ForeverAlts:GetEasterSunday(year)
    local y = math.floor(tonumber(year) or 0)
    if y < 1583 then return nil, nil end
    local a = y % 19
    local b = math.floor(y / 100)
    local c = y % 100
    local d = math.floor(b / 4)
    local e = b % 4
    local f = math.floor((b + 8) / 25)
    local g = math.floor((b - f + 1) / 3)
    local h = (19 * a + b - d - g + 15) % 30
    local i = math.floor(c / 4)
    local k = c % 4
    local l = (32 + 2 * e + 2 * i - h - k) % 7
    local m = math.floor((a + 11 * h + 22 * l) / 451)
    local month = math.floor((h + l - 7 * m + 114) / 31)
    local day = ((h + l - 7 * m + 114) % 31) + 1
    return month, day
end

-- Seasonal Santa hat is active from December 20 (inclusive) through January 3 (inclusive).
function ForeverAlts:IsXmasHatActive(now)
    local t = GetDateTable(now)
    if not t then return false end
    local m = tonumber(t.month)
    local d = tonumber(t.day)
    if not m or not d then return false end
    return (m == 12 and d >= 20) or (m == 1 and d <= 3)
end

-- Seasonal Easter bunny ears are active from 4 days before Easter Sunday
-- through 2 days after Easter Sunday (inclusive, 7 days total).
function ForeverAlts:IsEasterEarsActive(now)
    local t = GetDateTable(now)
    if not t then return false end
    local y = tonumber(t.year)
    local m = tonumber(t.month)
    local d = tonumber(t.day)
    if not y or not m or not d then return false end
    local em, ed = self:GetEasterSunday(y)
    if not em or not ed then return false end
    local diff = ToJulianDay(y, m, d) - ToJulianDay(y, em, ed)
    return diff >= -4 and diff <= 2
end

function ForeverAlts:UpdateMinimapSeasonalOverlay(now)
    if not minimapBtn then return false end
    local xmasActive = self:IsXmasHatActive(now)
    local easterActive = self:IsEasterEarsActive(now)
    if minimapBtn.xmasHat then
        if xmasActive then
            minimapBtn.xmasHat:Show()
        else
            minimapBtn.xmasHat:Hide()
        end
    end
    if minimapBtn.easterEars then
        if easterActive and not xmasActive then
            minimapBtn.easterEars:Show()
        else
            minimapBtn.easterEars:Hide()
        end
    end
    return xmasActive or easterActive
end

function ForeverAlts:CreateMinimapButton()
    if self.InitLDB then
        self:InitLDB()
    end
    if minimapBtn then return minimapBtn end

    minimapBtn = CreateFrame("Button", "ForeverAltsMinimapButton", Minimap)
    _G["CLIAltsMinimapButton"] = minimapBtn
    minimapBtn:SetFrameStrata("HIGH")
    minimapBtn:SetSize(32, 32)
    minimapBtn:SetFrameLevel(25)
    minimapBtn:EnableMouse(true)
    minimapBtn:SetMovable(true)
    minimapBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    minimapBtn:RegisterForDrag("LeftButton")
    minimapBtn:SetClampedToScreen(true)

    -- Seasonal Easter bunny ears overlay (peeks behind the tracking ring around Easter)
    local easterEars = minimapBtn:CreateTexture(nil, "BACKGROUND", nil, 0)
    easterEars:SetSize(24, 24)
    easterEars:SetPoint("CENTER", minimapBtn, "CENTER", 0, 18)
    easterEars:SetTexture(MINIMAP_EASTER_EARS_TEXTURE)
    easterEars:SetTexCoord(0, 1, 0, 1)
    easterEars:Hide()
    minimapBtn.easterEars = easterEars

    -- Background disc (FileDataID 136467 = UI-Minimap-Background)
    local bg = minimapBtn:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(24, 24)
    bg:SetPoint("CENTER", 0, 0)
    bg:SetTexture(136467)
    minimapBtn.bg = bg
    minimapBtn.background = bg

    -- Custom obsidian & gold "FA" emblem (media\minimap_icon.tga)
    -- Exposing .icon on ARTWORK ensures both default WoW Forever and minimap skinners
    -- (ElvUI, HidingBar, SexyMap, MBB, Masque) render the custom badge instead of a black disc
    -- or Blizzard's generic Dungeon Journal book icon.
    local icon = minimapBtn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER", 0, 0)
    icon:SetTexture(MINIMAP_ICON_TEXTURE)
    icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    icon:SetVertexColor(1, 1, 1, 1)
    minimapBtn.icon = icon

    -- Circular tracking border (FileDataID 136430 = MiniMap-TrackingBorder)
    local border = minimapBtn:CreateTexture(nil, "OVERLAY")
    border:SetSize(52, 52)
    border:SetPoint("TOPLEFT", 0, 0)
    border:SetTexture(136430)
    minimapBtn.border = border

    -- Seasonal Santa hat overlay (visible Dec 20 through Jan 3 inclusive)
    local xmasHat = minimapBtn:CreateTexture(nil, "OVERLAY", nil, 7)
    xmasHat:SetSize(22, 22)
    xmasHat:SetPoint("CENTER", minimapBtn, "CENTER", 2, 13)
    xmasHat:SetTexture(MINIMAP_XMAS_HAT_TEXTURE)
    xmasHat:SetTexCoord(0, 1, 0, 1)
    xmasHat:Hide()
    minimapBtn.xmasHat = xmasHat

    -- Mouse highlight (FileDataID 136477 = UI-Minimap-ZoomButton-Highlight)
    minimapBtn:SetHighlightTexture(136477, "ADD")

    -- Dragging handling: uses cursor delta threshold to distinguish actual drags from clicks
    minimapBtn:SetScript("OnDragStart", function(self)
        if GetCursorPosition then
            local cx, cy = GetCursorPosition()
            self.dragStartX = cx
            self.dragStartY = cy
        end
        self.isMoving = false
        self:LockHighlight()
        self:SetScript("OnUpdate", function(f)
            local curX, curY
            if GetCursorPosition then
                curX, curY = GetCursorPosition()
            end
            if not f.isMoving and f.dragStartX and f.dragStartY and curX and curY then
                local dx = curX - f.dragStartX
                local dy = curY - f.dragStartY
                if (dx * dx + dy * dy) > 25 then
                    f.isMoving = true
                end
            end
            if f.isMoving and curX and curY then
                local mx, my = Minimap:GetCenter()
                if not mx or not my then return end

                local scale = Minimap:GetEffectiveScale() or 1
                curX, curY = curX / scale, curY / scale

                local dx = curX - mx
                local dy = curY - my
                local angle = math.deg(math.atan2(dy, dx))
                if angle < 0 then angle = angle + 360 end

                local dist = math.sqrt(dx * dx + dy * dy)
                local mWidth = (Minimap and Minimap.GetWidth and Minimap:GetWidth()) or 140
                local mHeight = (Minimap and Minimap.GetHeight and Minimap:GetHeight()) or 140
                local minRadius = (math.max(mWidth, mHeight) / 2) + 6
                local maxRadius = minRadius + 70

                -- Keep outside the minimap circle
                if dist < minRadius then dist = minRadius end
                if dist > maxRadius then dist = maxRadius end

                if ForeverAltsDB and ForeverAltsDB.settings then
                    ForeverAltsDB.settings.minimapPos = angle
                    ForeverAltsDB.settings.minimapDist = dist
                end
                ForeverAlts:UpdateMinimapPosition()
            end
        end)
    end)

    minimapBtn:SetScript("OnDragStop", function(self)
        self:UnlockHighlight()
        self:SetScript("OnUpdate", nil)
        self.wasDragged = self.isMoving or false
        self.isMoving = false
        self.dragStartX = nil
        self.dragStartY = nil
    end)

    -- Click handlers
    minimapBtn:SetScript("OnClick", function(self, button)
        if self.wasDragged or self.isMoving then
            self.wasDragged = false
            self.isMoving = false
            return
        end

        local ok, err = pcall(function()
            if button == "RightButton" then
                ForeverAlts:Refresh()
                local summary = ForeverAlts:GetAccountSummary()
                DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff66[ForeverAlts]|r Data refreshed. Tracked alts: %d.", summary.totalAlts))
            else
                ForeverAlts:CollectCurrentCharacter()
                ForeverAlts:Toggle()
            end
        end)
        if not ok then
            DEFAULT_CHAT_FRAME:AddMessage(string.format("|cffff3333[ForeverAlts]|r Click error: %s", tostring(err)))
        end
    end)

    -- Tooltip with Retro ASCII look
    minimapBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:ClearLines()

        local summary = ForeverAlts:GetAccountSummary()
        local moneyStr = ForeverAlts:FormatMoney(summary.totalGold, true)

        local themeData = (CLIAlts.GetTheme and ForeverAlts:GetTheme())
        local br = themeData and themeData.border[1] or 0
        local bgCol = themeData and themeData.border[2] or 1
        local bb = themeData and themeData.border[3] or 0.4
        local hr = themeData and themeData.highlight[1] or 0.2
        local hg = themeData and themeData.highlight[2] or 1
        local hb = themeData and themeData.highlight[3] or 0.6

        GameTooltip:AddLine("+-----------------------------------------------+", br, bgCol, bb)
        GameTooltip:AddLine("|  .:: [ FOREVERALTS ] - ALT MONITOR ::.        |", hr, hg, hb)
        GameTooltip:AddLine("+-----------------------------------------------+", br, bgCol, bb)
        GameTooltip:AddDoubleLine("| Total Tracked Alts:", string.format("%d alts |", summary.totalAlts), 0.7, 0.7, 0.7, 1, 1, 1)
        GameTooltip:AddDoubleLine("| Total Account Wealth:", string.format("%s |", moneyStr), 0.7, 0.7, 0.7, 1, 1, 1)

        local maxCap = (CLIAlts.IsRetail and not ForeverAlts:IsRetail()) and (150 + ((ForeverAltsDB and ForeverAltsDB.settings and tonumber(ForeverAltsDB.settings.wellRestedRank) or 0) * 6)) or 150
        local fullyStr = summary.fullyRested > 0 and string.format("%d of %d [*] |", summary.fullyRested, summary.totalAlts) or string.format("%d of %d |", summary.fullyRested, summary.totalAlts)
        local frR, frG, frB = summary.fullyRested > 0 and 1.0 or 0.7, summary.fullyRested > 0 and 0.85 or 0.7, summary.fullyRested > 0 and 0.2 or 0.7
        GameTooltip:AddDoubleLine(string.format("| Fully Rested (%d%%):", maxCap), fullyStr, 0.7, 0.7, 0.7, frR, frG, frB)

        if summary.nextFullAlt then
            local coloredName = ForeverAlts:ColorizePlayerName(summary.nextFullAlt.name, summary.nextFullAlt.classFile)
            GameTooltip:AddDoubleLine("| Next Full Alt:", string.format("%s (%s) |", coloredName, summary.nextFullAlt.timeLeftStr), 0.7, 0.7, 0.7, 1, 0.85, 0.2)
        end

        GameTooltip:AddLine("+-----------------------------------------------+", br, bgCol, bb)
        GameTooltip:AddDoubleLine("| <Left-Click>", "Toggle Alt Monitor |", 0.6, 0.8, 0.7, 0.9, 0.9, 0.9)
        GameTooltip:AddDoubleLine("| <Right-Click>", "Refresh Timers |", 0.6, 0.8, 0.7, 0.9, 0.9, 0.9)
        GameTooltip:AddDoubleLine("| <Drag Left/Right>", "Move Around Minimap |", 0.6, 0.8, 0.7, 0.9, 0.9, 0.9)
        GameTooltip:AddLine("+-----------------------------------------------+", br, bgCol, bb)

        GameTooltip:Show()
    end)

    minimapBtn:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
    end)

    minimapBtn:SetScript("OnShow", function()
        ForeverAlts:UpdateMinimapSeasonalOverlay()
    end)

    ForeverAlts:UpdateMinimapPosition()
    ForeverAlts:UpdateMinimapSeasonalOverlay()
    if CLIAlts.ApplyTheme then
        ForeverAlts:ApplyTheme()
    end

    if ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.minimapShow == false then
        minimapBtn:Hide()
    else
        minimapBtn:Show()
    end

    return minimapBtn
end

function ForeverAlts:UpdateMinimapPosition()
    if not minimapBtn then return end

    local angle = 45
    if ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.minimapPos then
        angle = ForeverAltsDB.settings.minimapPos
    end

    local mWidth = (Minimap and Minimap.GetWidth and Minimap:GetWidth()) or 140
    local mHeight = (Minimap and Minimap.GetHeight and Minimap:GetHeight()) or 140
    local defaultRadius = (math.max(mWidth, mHeight) / 2) + 12

    local radius = defaultRadius
    if ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.minimapDist then
        radius = ForeverAltsDB.settings.minimapDist
    end

    -- Safeguard: Ensure button is never placed inside the minimap
    local minRadius = (math.max(mWidth, mHeight) / 2) + 6
    if radius < minRadius then
        radius = minRadius
    end

    local rad = math.rad(angle)
    local x = math.cos(rad) * radius
    local y = math.sin(rad) * radius

    minimapBtn:ClearAllPoints()
    minimapBtn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

function ForeverAlts:UpdateMinimapTheme()
    if not minimapBtn then return end
    if minimapBtn.icon and minimapBtn.icon.SetVertexColor then
        minimapBtn.icon:SetVertexColor(1, 1, 1, 1)
    end
    if minimapBtn.bg and minimapBtn.bg.SetVertexColor then
        minimapBtn.bg:SetVertexColor(1, 1, 1, 1)
    end
    self:UpdateMinimapSeasonalOverlay()
end

function ForeverAlts:ToggleMinimap(show)
    if not minimapBtn then
        self:CreateMinimapButton()
    end
    if show == nil then
        if minimapBtn:IsShown() then
            minimapBtn:Hide()
            ForeverAltsDB.settings.minimapShow = false
        else
            minimapBtn:Show()
            ForeverAltsDB.settings.minimapShow = true
        end
    elseif show then
        minimapBtn:Show()
        ForeverAltsDB.settings.minimapShow = true
    else
        minimapBtn:Hide()
        ForeverAltsDB.settings.minimapShow = false
    end
end

-- ============================================================================
-- LibDataBroker-1.1 Integration (Feature 10)
-- Optional data broker plugin for display bars (Titan Panel, Bazooka, ChocolateBar).
-- Guarded with LibStub("LibDataBroker-1.1", true) so zero cost if absent.
-- ============================================================================
function ForeverAlts:InitLDB()
    if self.ldbObject then return self.ldbObject end
    local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
    if not LDB then return nil end

    self.ldbObject = LDB:NewDataObject("ForeverAlts", {
        type = "data source",
        text = self.GetLDBText and self:GetLDBText() or "ForeverAlts",
        icon = MINIMAP_ICON_TEXTURE,
        label = "ForeverAlts",
        OnClick = function(clickedframe, button)
            if button == "LeftButton" then
                if CLIAlts.Toggle then ForeverAlts:Toggle() end
            elseif button == "RightButton" then
                if CLIAlts.CycleTheme then ForeverAlts:CycleTheme() end
            end
        end,
        OnTooltipShow = function(tooltip)
            if not tooltip or not tooltip.AddLine then return end
            local t = (CLIAlts.GetTheme and ForeverAlts:GetTheme())
            local hr, hg, hb = t and t.highlight[1] or 0.2, t and t.highlight[2] or 1, t and t.highlight[3] or 0.6
            tooltip:AddLine("ForeverAlts", hr, hg, hb)
            local cappedCount, totalWastedXP
            if CLIAlts.GetLDBText then
                local _
                _, cappedCount, totalWastedXP = ForeverAlts:GetLDBText()
            end
            local summary = CLIAlts.GetAccountSummary and ForeverAlts:GetAccountSummary()
            if summary then
                tooltip:AddDoubleLine("Total Alts:", tostring(summary.totalAlts), 0.7, 0.7, 0.7, 1, 1, 1)
                tooltip:AddDoubleLine("Total Gold:", ForeverAlts:FormatMoney(summary.totalGold, true), 0.7, 0.7, 0.7, 1, 1, 1)
            end
            if cappedCount then
                local cappedStr = cappedCount > 0 and string.format("%d [!]", cappedCount) or string.format("%d", cappedCount)
                local cr, cg, cb = cappedCount > 0 and 1.0 or 0.7, cappedCount > 0 and 0.85 or 0.7, cappedCount > 0 and 0.2 or 0.7
                tooltip:AddDoubleLine("Capped Alts:", cappedStr, 0.7, 0.7, 0.7, cr, cg, cb)
            end
            if totalWastedXP and totalWastedXP > 0 then
                tooltip:AddDoubleLine("XP Wasted:", string.format("!%s XP", ForeverAlts:FormatNumber(totalWastedXP)), 0.7, 0.7, 0.7, 1.0, 0.65, 0.0)
            end
            tooltip:AddLine(" ")
            tooltip:AddLine("|cff888888Left-Click:|r Toggle window", 0.8, 0.8, 0.8)
            tooltip:AddLine("|cff888888Right-Click:|r Cycle theme", 0.8, 0.8, 0.8)
        end,
    })

    -- Periodic LDB refresh ticker (every 30s): starts ONLY when ldbObject exists
    if not self.ldbTickerStarted then
        self.ldbTickerStarted = true
        if C_Timer and C_Timer.NewTicker then
            C_Timer.NewTicker(30, function()
                if CLIAlts.ldbObject and CLIAlts.UpdateLDB then
                    ForeverAlts:UpdateLDB()
                end
            end)
        else
            local ldbTicker = CreateFrame("Frame")
            local ldbElapsed = 0
            ldbTicker:SetScript("OnUpdate", function(_, elapsed)
                ldbElapsed = ldbElapsed + (elapsed or 0)
                if ldbElapsed >= 30 then
                    ldbElapsed = 0
                    if CLIAlts.ldbObject and CLIAlts.UpdateLDB then
                        ForeverAlts:UpdateLDB()
                    end
                end
            end)
        end
    end

    return self.ldbObject
end

function ForeverAlts:UpdateLDB()
    if not self.ldbObject then
        self:InitLDB()
    end
    if not self.ldbObject then return end
    if self.GetLDBText then
        self.ldbObject.text = self:GetLDBText()
    end
end

