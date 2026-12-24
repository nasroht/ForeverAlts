-- ============================================================================
-- ForeverAlts: Route Map Prototype UI (Mail + Consumables) - Iteration 2
-- File: ui/tabs_routing_map.lua
-- Read-only, lazy-built, zero OnUpdate, zero events, zero SavedVariables writes.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

local FRAME_NAME = "ForeverAltsRouteMapFrame"
local FRAME_W = 880
local FRAME_H = 620
local MAX_ACT_ROWS = 12
local MAX_FLOW_WIRES = 12
local MAX_FLOW_NODES = 12
local MAX_WAITING_NODES = 6
local MAX_STREAM_ROWS = 10

local TRADE_STREAM_KEYS = { "cloth", "herbs", "ore", "leather", "ench", "trade_misc" }
local TRADE_STREAM_LANES = { 0.22, 0.33, 0.44, 0.55, 0.66, 0.77 }

local CAT_BUTTON_LABELS = {
    imbues = "Imbues",
}

local TIER_LABELS = {
    explicit = "Ticked",
    profession = "Profession",
    overflow = "Bank overflow",
    none = "No recipient",
}

local WARNING_SHORT_LABELS = {
    NO_CLAIMANT = "no claimant",
    BANK_MISSING = "no bank alt",
    CONFLICT_EXPLICIT = "conflict",
    EXPLICIT_OVER_PROFESSION = "explicit beats crafter",
    LEGACY_OVERCLAIM = "legacy over-claim",
    HIDDEN_AUTO = "hidden auto",
    CLASS_FALLBACK = "class fallback",
}

local PLANNER_PURPLE = { 0.62, 0.45, 0.93 }
local PORT_SIZE = 5
local DIM_ALPHA = 0.45

local LADDER_LEGEND = "Down: no match, keep checking. Right: matched, stop. Purple: has its own planner. Every match is then checked: never to self, never cross-faction."

-- Session-only state (never written to ForeverAltsDB)
local routeMapFrame = nil
local activeView = "mail"
local activeCategoryId = "potions"
local planAsKey = nil
local savedPos = nil
local showDetails = false
local highlightedGateId = nil
local highlightedStreamKey = nil
local lastTraceText = nil
local lastModelSenderKey = nil
local lastSourceResults = {}

-- ----------------------------------------------------------------------------
-- Local Helpers
-- ----------------------------------------------------------------------------
local function PrintError(ctx, err)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cffff3333[ForeverAlts]|r RouteMap %s error: %s", tostring(ctx), tostring(err)))
    end
end

local function ApplyFont(fs, size, flags)
    if not fs then return end
    if ForeverAlts.SetWidgetFont then
        ForeverAlts:SetWidgetFont(fs, size or 11, flags or "")
    elseif fs.SetFont then
        fs:SetFont("Fonts\\FRIZQT__.TTF", size or 11, flags or "")
    end
end

local function BlendRGB(base, tint, alpha)
    local a = alpha or 0.18
    return base[1] * (1 - a) + tint[1] * a,
           base[2] * (1 - a) + tint[2] * a,
           base[3] * (1 - a) + tint[3] * a
end

local function ApplyBackdropSafe(frame, bgR, bgG, bgB, bgA, brR, brG, brB, brA)
    if not frame then return end
    local edgeSz = (ForeverAlts.PixelSnap and ForeverAlts:PixelSnap(1, frame)) or 1
    if edgeSz < 1 then edgeSz = 1 end
    if frame.SetBackdrop and frame._rmEdge ~= edgeSz then
        frame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = edgeSz,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        frame._rmEdge = edgeSz
    end
    if frame.SetBackdropColor then
        frame:SetBackdropColor(bgR, bgG, bgB, bgA or 1)
    end
    if frame.SetBackdropBorderColor then
        frame:SetBackdropBorderColor(brR, brG, brB, brA or 1)
    end
end

local function Snap(val, frame)
    if ForeverAlts.PixelSnap then
        return ForeverAlts:PixelSnap(val, frame)
    end
    return val
end

local function ColorTex(tex, r, g, b, a)
    if tex.SetColorTexture then
        tex:SetColorTexture(r, g, b, a)
    else
        if tex.SetTexture then tex:SetTexture("Interface\\Buttons\\WHITE8X8") end
        if tex.SetVertexColor then tex:SetVertexColor(r, g, b, a) end
    end
end

local function PlaceRect(tex, parent, x, yTop, w, h, r, g, b, a)
    if w <= 0 or h <= 0 then
        tex:Hide()
        return
    end
    tex:ClearAllPoints()
    tex:SetPoint("TOPLEFT", parent, "TOPLEFT", Snap(x, parent), Snap(-yTop, parent))
    tex:SetSize(Snap(w, parent), Snap(h, parent))
    ColorTex(tex, r, g, b, a)
    tex:Show()
end

local function SetAlphaSafe(widget, a)
    if widget and widget.SetAlpha then
        widget:SetAlpha(a)
    end
end

local function ClassHex(classFile)
    if ForeverAlts.GetClassColor then
        local _, _, _, hex = ForeverAlts:GetClassColor(classFile)
        return hex or "ffffff"
    end
    return "ffffff"
end

local function ClassRGB(classFile)
    if ForeverAlts.GetClassColor then
        local r, g, b = ForeverAlts:GetClassColor(classFile)
        return r or 1, g or 1, b or 1
    end
    return 1, 1, 1
end

local function TierLabel(tier)
    return TIER_LABELS[tier] or tostring(tier or "-")
end

local function WarningShortLabel(code)
    return WARNING_SHORT_LABELS[code] or "warning"
end

local function FormatWarningSummary(stream, theme)
    local details = stream and stream.warningDetails
    if not details or #details == 0 then
        return string.format("|cff%sok|r", theme.readyHex or "34d399")
    end
    local parts = {}
    local seen = {}
    for _, wd in ipairs(details) do
        if not seen[wd.code] then
            seen[wd.code] = true
            local hex = theme.pendingHex or "f59e0b"
            local marker = "!"
            if wd.severity == "error" then
                hex = theme.blockedHex or "ef4444"
                marker = "X"
            elseif wd.severity == "info" then
                hex = theme.mutedHex or "8896ab"
                marker = "i"
            end
            table.insert(parts, string.format("|cff%s[%s] %s|r", hex, marker, WarningShortLabel(wd.code)))
        end
    end
    return table.concat(parts, "  ")
end

local function BuildStreamTooltipLines(sd)
    if not sd then return nil end
    local lines = {
        string.format("Route: %s  |  Detail: %s", TierLabel(sd.tier), tostring(sd.reason or "-")),
    }
    if sd.claimants and #sd.claimants > 0 then
        table.insert(lines, "Also claimed by:")
        for _, cl in ipairs(sd.claimants) do
            table.insert(lines, string.format("  - %s (%s): %s", cl.name, cl.source, cl.detail or ""))
        end
    end
    if sd.warningDetails and #sd.warningDetails > 0 then
        table.insert(lines, "Notes:")
        for _, wd in ipairs(sd.warningDetails) do
            local r, g, b = 0.96, 0.62, 0.04
            if wd.severity == "error" then
                r, g, b = 0.94, 0.27, 0.27
            elseif wd.severity == "info" then
                r, g, b = 0.65, 0.72, 0.82
            end
            table.insert(lines, { text = "  - " .. tostring(wd.text or ""), r = r, g = g, b = b })
        end
    end
    return lines
end

local function FormatStreamPinLine(sd)
    if not sd then return "" end
    local line = string.format("%s -> %s (%s)", sd.label or sd.key, tostring(sd.winnerName or "no recipient"), TierLabel(sd.tier))
    if sd.warningDetails and #sd.warningDetails > 0 then
        line = line .. " — " .. tostring(sd.warningDetails[1].text or "")
    end
    return line
end

local function AttachSimpleTooltip(widget, getTitle, getLines)
    if not widget or not widget.SetScript then return end
    widget:SetScript("OnEnter", function(selfRef)
        if not GameTooltip then return end
        if GameTooltip.SetOwner then
            GameTooltip:SetOwner(selfRef, "ANCHOR_RIGHT")
        end
        if GameTooltip.ClearLines then
            GameTooltip:ClearLines()
        end
        local title = type(getTitle) == "function" and getTitle(selfRef) or getTitle
        if title and title ~= "" and GameTooltip.AddLine then
            GameTooltip:AddLine(title, 1, 0.82, 0)
        end
        local lines = type(getLines) == "function" and getLines(selfRef) or getLines
        if type(lines) == "table" and GameTooltip.AddLine then
            for _, ln in ipairs(lines) do
                if type(ln) == "table" then
                    GameTooltip:AddLine(ln.text or "", ln.r or 0.9, ln.g or 0.9, ln.b or 0.9, true)
                else
                    GameTooltip:AddLine(tostring(ln), 0.9, 0.9, 0.9, true)
                end
            end
        end
        if GameTooltip.Show then
            GameTooltip:Show()
        end
    end)
    widget:SetScript("OnLeave", function()
        if GameTooltip and GameTooltip.Hide then
            GameTooltip:Hide()
        end
    end)
end

local function MakeButton(parent, label, w, h, onClick)
    local btn = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    btn:SetSize(w, h)
    local fs = btn:CreateFontString(nil, "OVERLAY")
    ApplyFont(fs, 11, "")
    fs:SetPoint("CENTER", btn, "CENTER", 0, 0)
    fs:SetText(label or "")
    btn.label = fs
    btn:SetScript("OnClick", function(bSelf)
        if onClick then onClick(bSelf) end
    end)
    return btn
end

local function StyleButton(btn, theme, isActive)
    if not btn then return end
    local bg = isActive and (theme.rowHover or { 0.15, 0.20, 0.29, 0.95 }) or (theme.panelBg or { 0.08, 0.10, 0.15, 0.92 })
    local br = isActive and (theme.primary or { 0.13, 0.83, 0.93 }) or (theme.border or { 0.15, 0.20, 0.29, 0.85 })
    local tx = isActive and (theme.primary or { 0.13, 0.83, 0.93 }) or (theme.text or { 0.89, 0.91, 0.94 })
    ApplyBackdropSafe(btn, bg[1], bg[2], bg[3], bg[4] or 0.95, br[1], br[2], br[3], br[4] or 1)
    if btn.label and btn.label.SetTextColor then
        btn.label:SetTextColor(tx[1], tx[2], tx[3])
    end
end

local function GetThemeSafe()
    if ForeverAlts.GetTheme then
        return ForeverAlts:GetTheme()
    end
    return {
        bg = { 0.04, 0.06, 0.09, 0.96 },
        panelBg = { 0.08, 0.10, 0.15, 0.92 },
        border = { 0.15, 0.20, 0.29, 0.85 },
        primary = { 0.13, 0.83, 0.93 },
        accent = { 0.13, 0.83, 0.93 },
        text = { 0.89, 0.91, 0.94 },
        muted = { 0.53, 0.59, 0.67 },
        dim = { 0.53, 0.59, 0.67 },
        ready = { 0.20, 0.83, 0.60 },
        pending = { 0.96, 0.62, 0.04 },
        blocked = { 0.94, 0.27, 0.27 },
        highlight = { 0.98, 0.75, 0.14 },
        rowOdd = { 0.08, 0.10, 0.15, 0.45 },
        rowEven = { 0.11, 0.14, 0.21, 0.65 },
        rowHover = { 0.15, 0.20, 0.29, 0.80 },
        accentHex = "22d3ee",
        mutedHex = "8896ab",
        readyHex = "34d399",
        pendingHex = "f59e0b",
        blockedHex = "ef4444",
        highlightHex = "fbbf24",
    }
end

-- ----------------------------------------------------------------------------
-- Pooled Texture-Based Orthogonal Wire Primitive (with 5x5 port markers)
-- ----------------------------------------------------------------------------
local RouteMap = ForeverAlts.RouteMap or {}
ForeverAlts.RouteMap = RouteMap

local poolsByParent = {}

local function GetPool(parent)
    local pool = poolsByParent[parent]
    if not pool then
        pool = { active = {}, free = {} }
        poolsByParent[parent] = pool
    end
    return pool
end

local function HideWire(wire)
    if wire.h1 then wire.h1:Hide() end
    if wire.v then wire.v:Hide() end
    if wire.h2 then wire.h2:Hide() end
    if wire.p1 then wire.p1:Hide() end
    if wire.p2 then wire.p2:Hide() end
end

local function IsValidCoord(n)
    return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

function RouteMap.AcquireWire(parent)
    local pool = GetPool(parent)
    local wire = table.remove(pool.free)
    if not wire then
        wire = {
            parent = parent,
            h1 = parent:CreateTexture(nil, "ARTWORK"),
            v = parent:CreateTexture(nil, "ARTWORK"),
            h2 = parent:CreateTexture(nil, "ARTWORK"),
            p1 = parent:CreateTexture(nil, "OVERLAY"),
            p2 = parent:CreateTexture(nil, "OVERLAY"),
        }
        HideWire(wire)
        function wire:Place(x1, y1, x2, y2, opts)
            if not (IsValidCoord(x1) and IsValidCoord(y1) and IsValidCoord(x2) and IsValidCoord(y2)) then
                HideWire(self)
                return false
            end
            local o = opts or {}
            local th = tonumber(o.thickness) or 2
            if th < 1 then th = 1 end
            local r = o.r or 0.55
            local g = o.g or 0.65
            local b = o.b or 0.78
            local a = o.a or 0.90
            local lane = o.lane
            if type(lane) ~= "number" or lane < 0.05 or lane > 0.95 then
                lane = 0.5
            end

            local sx1 = Snap(x1, self.parent)
            local sy1 = Snap(y1, self.parent)
            local sx2 = Snap(x2, self.parent)
            local sy2 = Snap(y2, self.parent)
            local sth = Snap(th, self.parent)
            if sth < 1 then sth = 1 end
            local half = sth * 0.5

            local showPorts = (o.ports ~= false)
            local showP1 = showPorts and (o.portStart ~= false)
            local showP2 = showPorts and (o.portEnd ~= false)
            local pHalf = PORT_SIZE * 0.5

            local placedMidX
            if math.abs(sy1 - sy2) < 0.5 then
                local left = math.min(sx1, sx2)
                local w = math.abs(sx2 - sx1)
                PlaceRect(self.h1, self.parent, left, sy1 - half, w, sth, r, g, b, a)
                self.v:Hide()
                self.h2:Hide()
                placedMidX = (sx1 + sx2) * 0.5
            elseif math.abs(sx1 - sx2) < 0.5 then
                local top = math.min(sy1, sy2)
                local h = math.abs(sy2 - sy1)
                self.h1:Hide()
                PlaceRect(self.v, self.parent, sx1 - half, top, sth, h, r, g, b, a)
                self.h2:Hide()
                placedMidX = sx1
            else
                local midX = Snap(sx1 + (sx2 - sx1) * lane, self.parent)
                local h1Left = math.min(sx1, midX) - half
                local h1W = math.abs(midX - sx1) + sth
                PlaceRect(self.h1, self.parent, h1Left, sy1 - half, h1W, sth, r, g, b, a)

                local vTop = math.min(sy1, sy2) - half
                local vH = math.abs(sy2 - sy1) + sth
                PlaceRect(self.v, self.parent, midX - half, vTop, sth, vH, r, g, b, a)

                local h2Left = math.min(midX, sx2) - half
                local h2W = math.abs(sx2 - midX) + sth
                PlaceRect(self.h2, self.parent, h2Left, sy2 - half, h2W, sth, r, g, b, a)
                placedMidX = midX
            end

            if showP1 then
                PlaceRect(self.p1, self.parent, sx1 - pHalf, sy1 - pHalf, PORT_SIZE, PORT_SIZE, r, g, b, math.min(1, a + 0.1))
            else
                self.p1:Hide()
            end
            if showP2 then
                PlaceRect(self.p2, self.parent, sx2 - pHalf, sy2 - pHalf, PORT_SIZE, PORT_SIZE, r, g, b, math.min(1, a + 0.1))
            else
                self.p2:Hide()
            end

            self.midX = placedMidX
            self.midY = (sy1 + sy2) * 0.5
            return true
        end
    end
    table.insert(pool.active, wire)
    return wire
end

function RouteMap.ReleaseAll(parent)
    local pool = poolsByParent[parent]
    if not pool then return end
    for i = #pool.active, 1, -1 do
        local wire = pool.active[i]
        HideWire(wire)
        table.insert(pool.free, wire)
        pool.active[i] = nil
    end
end

-- ----------------------------------------------------------------------------
-- Roster Cycling Helper for "Plan as"
-- ----------------------------------------------------------------------------
local function GetPlanAsCandidates()
    local list = { nil }
    if ForeverAltsDB and ForeverAltsDB.characters then
        local entries = {}
        for k, c in pairs(ForeverAltsDB.characters) do
            if type(c) == "table" and not c.ignored then
                table.insert(entries, { key = c.key or k, name = c.name or k, lvl = tonumber(c.level) or 0 })
            end
        end
        table.sort(entries, function(a, b)
            if a.lvl ~= b.lvl then return a.lvl > b.lvl end
            return tostring(a.name) < tostring(b.name)
        end)
        for _, e in ipairs(entries) do
            table.insert(list, e.key)
        end
    end
    return list
end

local function CyclePlanAsKey()
    local candidates = GetPlanAsCandidates()
    if #candidates <= 1 then
        planAsKey = nil
        return
    end
    local idx = 1
    for i = 1, #candidates do
        if candidates[i] == planAsKey then
            idx = i
            break
        end
    end
    planAsKey = candidates[(idx % #candidates) + 1]
end

local function GetPlanAsLabel(senderName)
    if not planAsKey then
        return "Plan as: You (" .. tostring(senderName or "?") .. ")"
    end
    return "Plan as: " .. tostring(senderName or planAsKey)
end

-- ----------------------------------------------------------------------------
-- Mail View Rendering
--
-- Expected stream node states for Acceptance Criterion #3 (visual matrix):
--   Fixture A (Clean Tailor / Alchemist / Miner / Skinner / Enchanter):
--     - cloth      : teal border/wire, tier label "Profession", marker none
--     - herbs      : teal border/wire, tier label "Profession", marker none
--     - ore        : teal border/wire, tier label "Profession", marker none
--     - leather    : teal border/wire, tier label "Profession", marker none
--     - ench       : teal border/wire, tier label "Profession", marker none
--     - trade_misc : red border/wire,  tier label "Bank overflow" or "No recipient", marker "X"
--   Fixture B (M1 hidden auto on Herbs + M3 conflict on Ore):
--     - herbs      : amber border/wire, tier label "Profession", marker "!" (hidden auto)
--     - ore        : amber border/wire, tier label "Ticked",     marker "!" (conflict)
--   Fixture C (M6 no crafters, no bank alt):
--     - all 6      : red border/wire,   tier label "No recipient", marker "X"
--     - banner     : red human-readable "No Bank overflow alt configured; unmatched items stay in bags."
-- ----------------------------------------------------------------------------
local function StreamHealthVisual(stream, theme)
    local accent = theme.accent or theme.primary or { 0.13, 0.83, 0.93 }
    local pending = theme.pending or { 0.96, 0.62, 0.04 }
    local blocked = theme.blocked or { 0.94, 0.27, 0.27 }

    local health = (stream and stream.health) or "ok"
    if health == "error" then
        return blocked, "X", theme.blockedHex or "ef4444"
    elseif health == "warn" then
        return pending, "!", theme.pendingHex or "f59e0b"
    elseif health == "info" then
        return accent, "i", theme.mutedHex or "8896ab"
    end
    return accent, nil, theme.readyHex or "34d399"
end

local function RenderMailView(f, theme)
    local model = ForeverAlts.GetRouteMapMail and ForeverAlts:GetRouteMapMail() or { gates = {}, streams = {}, warnings = {}, streamsByKey = {} }
    local bagFlow = ForeverAlts.GetRouteMapBagFlow and ForeverAlts:GetRouteMapBagFlow() or {}
    local mc = f.mailContent

    RouteMap.ReleaseAll(mc)

    local gates = model.gates or {}
    local streamsByKey = model.streamsByKey or {}

    local gateX = 8
    local gateW = 230
    local gateH = 30
    local gateGap = 6
    local streamX = 318
    local streamW = 160
    local streamH = 24
    local streamGap = 4
    local destX = 532
    local destW = 300

    local muted = theme.muted or { 0.53, 0.59, 0.67 }
    local textC = theme.text or { 0.89, 0.91, 0.94 }
    local accent = theme.accent or theme.primary or { 0.13, 0.83, 0.93 }
    local blocked = theme.blocked or { 0.94, 0.27, 0.27 }
    local panelBg = theme.panelBg or { 0.08, 0.10, 0.15, 0.92 }
    local border = theme.border or { 0.15, 0.20, 0.29, 0.85 }
    local highlight = theme.highlight or { 0.98, 0.75, 0.14 }

    local hasTrace = (highlightedGateId ~= nil)
    local matchIdx = nil
    if hasTrace then
        for i, g in ipairs(gates) do
            if g.id == highlightedGateId then
                matchIdx = i
                break
            end
        end
    end

    -- Total items across scanned bags for entry node
    local totalBagItems = 0
    for _, bf in pairs(bagFlow) do
        totalBagItems = totalBagItems + (tonumber(bf.count) or 0)
    end

    -- Entry node (top)
    local entryY = 4
    local entryH = 24
    f.entryNode:ClearAllPoints()
    f.entryNode:SetPoint("TOPLEFT", mc, "TOPLEFT", gateX, -entryY)
    f.entryNode:SetSize(gateW, entryH)
    local eBr = hasTrace and highlight or border
    ApplyBackdropSafe(f.entryNode, panelBg[1], panelBg[2], panelBg[3], 0.95, eBr[1], eBr[2], eBr[3], hasTrace and 1 or 0.9)
    f.entryNode.text:SetText(string.format("Item in your bags  |cff%s(%d items)|r", theme.accentHex or "22d3ee", totalBagItems))
    f.entryNode.text:SetTextColor(textC[1], textC[2], textC[3])
    f.entryNode.bagFlow = bagFlow
    f.entryNode.totalBagItems = totalBagItems
    f.entryNode.gatesRef = gates
    SetAlphaSafe(f.entryNode, 1.0)
    f.entryNode:Show()

    local gate1Y = entryY + entryH + 10
    local wEntry = RouteMap.AcquireWire(mc)
    wEntry:Place(gateX + 18, entryY + entryH, gateX + 18, gate1Y, {
        thickness = hasTrace and 3 or 2,
        r = hasTrace and highlight[1] or muted[1],
        g = hasTrace and highlight[2] or muted[2],
        b = hasTrace and highlight[3] or muted[3],
        a = 0.90,
        portStart = false,
        portEnd = true,
    })

    -- Compute Y positions for gates 1..9 (Gate 6 expands into 6 stream rows)
    local gateY = {}
    local curY = gate1Y
    for i = 1, 9 do
        gateY[i] = curY
        if i == 6 then
            local fanH = #TRADE_STREAM_KEYS * streamH + (#TRADE_STREAM_KEYS - 1) * streamGap
            curY = curY + fanH + 8
        else
            curY = curY + gateH + gateGap
        end
    end

    -- Teal & purple tinted destination fills (V4)
    local altBgR, altBgG, altBgB = BlendRGB(panelBg, accent, 0.18)
    local planBgR, planBgG, planBgB = BlendRGB(panelBg, PLANNER_PURPLE, 0.18)
    local dimBgR, dimBgG, dimBgB = panelBg[1] * 0.72, panelBg[2] * 0.72, panelBg[3] * 0.72

    for i = 1, 9 do
        local g = gates[i]
        local node = f.gateNodes[i]
        local dnode = f.destNodes[i]
        if g and node and dnode then
            local y = gateY[i]
            local isPathGate = (matchIdx ~= nil and i <= matchIdx)
            local isMatchGate = (matchIdx ~= nil and i == matchIdx)
            local nodeAlpha = (not hasTrace or isPathGate) and 1.0 or DIM_ALPHA

            node:ClearAllPoints()
            node:SetPoint("TOPLEFT", mc, "TOPLEFT", gateX, -y)
            node:SetSize(gateW, gateH)
            local gBr = isPathGate and highlight or border
            ApplyBackdropSafe(node, panelBg[1], panelBg[2], panelBg[3], 0.95, gBr[1], gBr[2], gBr[3], isPathGate and 1 or 0.85)
            local flowInfo = bagFlow[g.id]
            local countStr = (flowInfo and flowInfo.count and flowInfo.count > 0)
                and string.format(" |cff%s(%d)|r", theme.accentHex or "22d3ee", flowInfo.count)
                or ""
            node.title:SetText(string.format("%d. %s%s", i, g.label, countStr))
            node.title:SetTextColor(isPathGate and highlight[1] or textC[1], isPathGate and highlight[2] or textC[2], isPathGate and highlight[3] or textC[3])
            node.sub:SetText(g.desc or "")
            node.sub:SetTextColor(muted[1], muted[2], muted[3])
            node.gateData = g
            node.gateIndex = i
            node.prevGateLabel = (i > 1 and gates[i - 1]) and gates[i - 1].label or "Item in your bags"
            node.nextGateLabel = (i < 9 and gates[i + 1]) and gates[i + 1].label or "Done"
            SetAlphaSafe(node, nodeAlpha)
            node:Show()

            -- Vertical "no match" overflow connector to next gate
            if i < 9 then
                local isDownPath = (matchIdx ~= nil and i < matchIdx)
                local nextY = gateY[i + 1]
                local wDown = RouteMap.AcquireWire(mc)
                wDown:Place(gateX + 18, y + gateH, gateX + 18, nextY, {
                    thickness = isDownPath and 3 or 2,
                    r = isDownPath and highlight[1] or muted[1],
                    g = isDownPath and highlight[2] or muted[2],
                    b = isDownPath and highlight[3] or muted[3],
                    a = isDownPath and 0.95 or ((hasTrace and 0.35) or 0.75),
                    portStart = false,
                    portEnd = true,
                })
                if i == 1 then
                    f.noMatchLabel:ClearAllPoints()
                    f.noMatchLabel:SetPoint("TOPLEFT", mc, "TOPLEFT", gateX + 25, -(y + gateH - 2))
                    f.noMatchLabel:SetText("no match")
                    f.noMatchLabel:SetTextColor(muted[1], muted[2], muted[3])
                    SetAlphaSafe(f.noMatchLabel, hasTrace and 0.45 or 0.85)
                    f.noMatchLabel:Show()
                end
            end

            -- Gate 6 uses the 6-stream fan-out instead of a single destination node
            if i == 6 then
                dnode:Hide()
                local g6RightY = y + gateH * 0.5
                for si, sKey in ipairs(TRADE_STREAM_KEYS) do
                    local st = streamsByKey[sKey]
                    local snode = f.streamFanNodes[si]
                    local sdnode = f.streamDestNodes[si]
                    if snode and sdnode then
                        local sy = y + (si - 1) * (streamH + streamGap)
                        local sCenterY = sy + streamH * 0.5
                        local sColor, marker, markerHex = StreamHealthVisual(st, theme)
                        local isMatchStream = (isMatchGate and highlightedStreamKey == sKey)
                        local sAlpha = (not hasTrace or isMatchStream) and 1.0 or DIM_ALPHA

                        local elbowColor = isMatchStream and highlight or sColor
                        local wElbow = RouteMap.AcquireWire(mc)
                        wElbow:Place(gateX + gateW, g6RightY, streamX, sCenterY, {
                            thickness = isMatchStream and 3 or 2,
                            r = elbowColor[1],
                            g = elbowColor[2],
                            b = elbowColor[3],
                            a = isMatchStream and 1.0 or ((hasTrace and 0.35) or 0.85),
                            lane = TRADE_STREAM_LANES[si] or 0.5,
                        })

                        snode:ClearAllPoints()
                        snode:SetPoint("TOPLEFT", mc, "TOPLEFT", streamX, -sy)
                        snode:SetSize(streamW, streamH)
                        local snBr = isMatchStream and highlight or sColor
                        local snBgR, snBgG, snBgB = BlendRGB(panelBg, sColor, 0.12)
                        ApplyBackdropSafe(snode, snBgR, snBgG, snBgB, 0.94, snBr[1], snBr[2], snBr[3], isMatchStream and 1 or 0.9)
                        local labelStr = (st and st.label) or sKey
                        snode.text:SetText(labelStr)
                        snode.text:SetTextColor(textC[1], textC[2], textC[3])
                        if marker then
                            snode.marker:SetText(string.format("|cff%s%s|r", markerHex, marker))
                            snode.marker:Show()
                        else
                            snode.marker:SetText("")
                            snode.marker:Hide()
                        end
                        snode.streamData = st
                        SetAlphaSafe(snode, sAlpha)
                        snode:Show()

                        sdnode:ClearAllPoints()
                        sdnode:SetPoint("TOPLEFT", mc, "TOPLEFT", destX, -sy)
                        sdnode:SetSize(destW, streamH)
                        if st and st.winner and st.tier ~= "overflow" then
                            local hex = ClassHex(st.classFile)
                            sdnode.text:SetText(string.format("|cff%s%s|r  |cff%s(%s)|r",
                                hex, st.winnerName or "Unknown", theme.mutedHex or "8896ab", TierLabel(st.tier)))
                            local sdBr = isMatchStream and highlight or sColor
                            ApplyBackdropSafe(sdnode, altBgR, altBgG, altBgB, 0.94, sdBr[1], sdBr[2], sdBr[3], isMatchStream and 1 or 0.85)
                        elseif st and st.winner and st.tier == "overflow" then
                            sdnode.text:SetText(string.format("|cff%s%s|r  |cff%s(Bank overflow)|r",
                                theme.blockedHex or "ef4444", st.winnerName or "Unknown", theme.mutedHex or "8896ab"))
                            ApplyBackdropSafe(sdnode, panelBg[1], panelBg[2], panelBg[3], 0.92, blocked[1], blocked[2], blocked[3], 0.95)
                        else
                            sdnode.text:SetText(string.format("|cff%sNo recipient|r", theme.blockedHex or "ef4444"))
                            ApplyBackdropSafe(sdnode, panelBg[1], panelBg[2], panelBg[3], 0.92, blocked[1], blocked[2], blocked[3], 0.95)
                        end
                        sdnode.streamData = st
                        SetAlphaSafe(sdnode, sAlpha)
                        sdnode:Show()

                        local wDest = RouteMap.AcquireWire(mc)
                        wDest:Place(streamX + streamW, sCenterY, destX, sCenterY, {
                            thickness = isMatchStream and 3 or 2,
                            r = elbowColor[1],
                            g = elbowColor[2],
                            b = elbowColor[3],
                            a = isMatchStream and 1.0 or ((hasTrace and 0.35) or 0.90),
                        })
                    end
                end
            else
                local dAlpha = (not hasTrace or isMatchGate) and 1.0 or DIM_ALPHA
                dnode:ClearAllPoints()
                dnode:SetPoint("TOPLEFT", mc, "TOPLEFT", destX, -y)
                dnode:SetSize(destW, gateH)

                local wireR, wireG, wireB = muted[1], muted[2], muted[3]
                local dBr
                local dBgR, dBgG, dBgB = panelBg[1], panelBg[2], panelBg[3]

                if g.kind == "engine" then
                    dBgR, dBgG, dBgB = planBgR, planBgG, planBgB
                    dBr = PLANNER_PURPLE
                    wireR, wireG, wireB = PLANNER_PURPLE[1], PLANNER_PURPLE[2], PLANNER_PURPLE[3]
                    dnode.text:SetText(g.destLabel or "")
                    dnode.text:SetTextColor(0.84, 0.75, 1.0)
                elseif g.kind == "keep" then
                    dBgR, dBgG, dBgB = dimBgR, dimBgG, dimBgB
                    dBr = border
                    dnode.text:SetText(g.destLabel or "Stays in bags")
                    dnode.text:SetTextColor(muted[1], muted[2], muted[3])
                elseif g.kind == "dynamic" then
                    dBgR, dBgG, dBgB = altBgR, altBgG, altBgB
                    dBr = accent
                    wireR, wireG, wireB = accent[1], accent[2], accent[3]
                    dnode.text:SetText(g.destLabel or "")
                    dnode.text:SetTextColor(textC[1], textC[2], textC[3])
                elseif g.destChar then
                    dBgR, dBgG, dBgB = altBgR, altBgG, altBgB
                    dBr = accent
                    wireR, wireG, wireB = ClassRGB(g.destChar.classFile)
                    local hex = ClassHex(g.destChar.classFile)
                    local reasonSuffix = g.reason and ("  |cff" .. (theme.mutedHex or "8896ab") .. "(" .. g.reason .. ")|r") or ""
                    dnode.text:SetText(string.format("|cff%s%s|r%s", hex, g.destLabel or g.destChar.name or "Unknown", reasonSuffix))
                else
                    dBr = blocked
                    wireR, wireG, wireB = blocked[1], blocked[2], blocked[3]
                    local missingMsg = (g.kind == "overflow") and "no Bank overflow alt configured" or "no alt: falls to Bank overflow"
                    dnode.text:SetText(string.format("|cff%s%s|r", theme.blockedHex or "ef4444", missingMsg))
                end

                if isMatchGate then
                    dBr = highlight
                    wireR, wireG, wireB = highlight[1], highlight[2], highlight[3]
                end
                dnode.gateData = g
                dnode.flowInfo = flowInfo
                dnode.streamData = (i == 7 and streamsByKey["boe"]) or (i == 8 and streamsByKey["lockbox"]) or nil
                dnode.bankMissingMsg = (i == 9 and not g.destChar) and "No Bank overflow alt configured; unmatched items stay in bags." or nil
                ApplyBackdropSafe(dnode, dBgR, dBgG, dBgB, 0.94, dBr[1], dBr[2], dBr[3], isMatchGate and 1 or 0.9)
                SetAlphaSafe(dnode, dAlpha)
                dnode:Show()

                local wRight = RouteMap.AcquireWire(mc)
                wRight:Place(gateX + gateW, y + gateH * 0.5, destX, y + gateH * 0.5, {
                    thickness = isMatchGate and 3 or 2,
                    r = wireR,
                    g = wireG,
                    b = wireB,
                    a = isMatchGate and 1.0 or ((hasTrace and 0.35) or 0.90),
                })
            end
        elseif node and dnode then
            node:Hide()
            dnode:Hide()
        end
    end

    local legendY = gateY[9] + gateH + 8
    f.mailLegend:ClearAllPoints()
    f.mailLegend:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -legendY)
    f.mailLegend:SetText(LADDER_LEGEND)
    f.mailLegend:SetTextColor(muted[1], muted[2], muted[3])
    f.mailLegend:Show()

    local bottomY = legendY + 26
    local bankMissingText = nil
    for _, w in ipairs(model.warnings or {}) do
        if w.code == "BANK_MISSING" then
            bankMissingText = w.text
            break
        end
    end
    if bankMissingText then
        f.bankMissingLabel:ClearAllPoints()
        f.bankMissingLabel:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -(bottomY + 2))
        f.bankMissingLabel:SetText(string.format("|cff%s[X] %s|r", theme.blockedHex or "ef4444", bankMissingText))
        f.bankMissingLabel:Show()
        bottomY = bottomY + 18
    else
        f.bankMissingLabel:Hide()
    end

    -- Optional Details table (default off so Mail fits without scrolling)
    if showDetails then
        local tblHdrY = bottomY + 10
        f.streamTitle:ClearAllPoints()
        f.streamTitle:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -tblHdrY)
        f.streamTitle:SetText("BY STREAM DETAILS")
        f.streamTitle:SetTextColor(accent[1], accent[2], accent[3])
        f.streamTitle:Show()

        local colHdrY = tblHdrY + 18
        f.streamColHdr:ClearAllPoints()
        f.streamColHdr:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -colHdrY)
        f.streamColHdr:SetTextColor(muted[1], muted[2], muted[3])
        f.streamColHdr:Show()

        local rowY = colHdrY + 18
        local rowH = 22
        local streams = model.streams or {}
        for i = 1, MAX_STREAM_ROWS do
            local s = streams[i]
            local rFrame = f.streamRows[i]
            if s and rFrame then
                rFrame:ClearAllPoints()
                rFrame:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -rowY)
                rFrame:SetSize(824, rowH)
                local bg = (i % 2 == 1) and (theme.rowOdd or panelBg) or (theme.rowEven or panelBg)
                ApplyBackdropSafe(rFrame, bg[1], bg[2], bg[3], bg[4] or 0.5, border[1], border[2], border[3], 0.35)

                rFrame.colStream:SetText(s.label or s.key)
                rFrame.colStream:SetTextColor(textC[1], textC[2], textC[3])

                if s.winner then
                    local hex = ClassHex(s.classFile)
                    rFrame.colDest:SetText(string.format("|cff%s%s|r", hex, s.winnerName or "Unknown"))
                else
                    rFrame.colDest:SetText(string.format("|cff%sNone|r", theme.blockedHex or "ef4444"))
                end

                rFrame.colWhy:SetText(TierLabel(s.tier))
                rFrame.colWhy:SetTextColor(muted[1], muted[2], muted[3])

                local otherNames = {}
                for _, cl in ipairs(s.claimants or {}) do
                    table.insert(otherNames, cl.name)
                end
                rFrame.colOthers:SetText(#otherNames > 0 and table.concat(otherNames, ", ") or "-")
                rFrame.colOthers:SetTextColor(muted[1], muted[2], muted[3])

                rFrame.colWarn:SetText(FormatWarningSummary(s, theme))
                rFrame.streamData = s
                rFrame:Show()
                rowY = rowY + rowH + 2
            elseif rFrame then
                rFrame.streamData = nil
                rFrame:Hide()
            end
        end
        bottomY = rowY + 12
    else
        f.streamTitle:Hide()
        f.streamColHdr:Hide()
        for i = 1, MAX_STREAM_ROWS do
            if f.streamRows[i] then
                f.streamRows[i].streamData = nil
                f.streamRows[i]:Hide()
            end
        end
        if f.mailScroll and f.mailScroll.SetVerticalScroll then
            f.mailScroll:SetVerticalScroll(0)
        end
    end

    mc:SetHeight(math.max(544, bottomY))
    if f.mailScroll and f.mailScroll.UpdateScrollChildRect then
        f.mailScroll:UpdateScrollChildRect()
    end

    if lastTraceText then
        f.traceResult:SetText(lastTraceText)
    else
        f.traceResult:SetText("Enter an item ID or link to highlight its path. Click a stream node to pin notes.")
    end
end

-- ----------------------------------------------------------------------------
-- Consumables View Rendering (V6 & V7)
-- ----------------------------------------------------------------------------
local function FormatShortfallsColored(shortfalls, theme)
    if not shortfalls or #shortfalls == 0 then
        return string.format("|cff%sstocked|r", theme.readyHex or "34d399")
    end
    local parts = {}
    for i = 1, math.min(3, #shortfalls) do
        local sf = shortfalls[i]
        local have = tonumber(sf.have) or 0
        local target = tonumber(sf.target) or 1
        local hex = theme.mutedHex or "8896ab"
        if have <= 0 then
            hex = theme.blockedHex or "ef4444"
        elseif (have / target) < 0.5 then
            hex = theme.pendingHex or "f59e0b"
        end
        table.insert(parts, string.format("|cff%s%s %d/%d|r", hex, sf.short, have, target))
    end
    if #shortfalls > 3 then
        table.insert(parts, string.format("+%d", #shortfalls - 3))
    end
    return table.concat(parts, ", ")
end

local function FormatIncoming(incoming)
    if not incoming or #incoming == 0 then return nil end
    local parts = {}
    for _, inc in ipairs(incoming) do
        table.insert(parts, string.format("%d %s", inc.qty, inc.short))
    end
    return "Incoming: " .. table.concat(parts, ", ")
end

local function FormatSourceResult(res, theme)
    if res == false then
        return string.format("|cff%sSources: none found|r", theme.mutedHex or "8896ab")
    end
    local best = res.best or res
    local text = string.format("|cff%sBest: %s (%d)|r",
        theme.accentHex or "22d3ee",
        tostring(best.senderName or "?"),
        tonumber(best.totalQty) or 0)
    if res.others and #res.others > 0 then
        local otherParts = {}
        for _, o in ipairs(res.others) do
            table.insert(otherParts, string.format("%s (%d)", tostring(o.senderName or "?"), tonumber(o.totalQty) or 0))
        end
        text = text .. string.format(" |cff%s· Also: %s|r", theme.mutedHex or "8896ab", table.concat(otherParts, ", "))
    end
    return text
end

local function RenderConsumablesView(f, theme)
    local model = ForeverAlts.GetConsumablesActModel and ForeverAlts:GetConsumablesActModel({
        planAsKey = planAsKey,
        categoryId = activeCategoryId,
    }) or { rows = {}, waitingAlts = {}, flows = {}, bankFlows = {}, bankSale = { totalQty = 0 }, totals = { toAlts = 0, toBank = 0, waiting = 0 } }

    lastModelSenderKey = model.senderKey

    local cats = ForeverAlts.CONSUMABLE_CATEGORIES or {}
    for i, btn in ipairs(f.catButtons) do
        local c = cats[i]
        if c then
            btn.label:SetText(CAT_BUTTON_LABELS[c.id] or c.label)
            btn.catId = c.id
            StyleButton(btn, theme, c.id == activeCategoryId)
            btn:Show()
        else
            btn:Hide()
        end
    end

    f.planAsBtn.label:SetText(GetPlanAsLabel(model.senderName))
    StyleButton(f.planAsBtn, theme, planAsKey ~= nil)

    local sr = model.senderRow
    local youStr = "You: " .. tostring(model.senderName or "?")
    if sr then
        youStr = string.format("You (%s Lv%d): %s", sr.name, sr.level, FormatShortfallsColored(sr.shortfalls, theme))
    end
    local totals = model.totals or {}
    -- Consistent bucket colours: stocked = green, incoming = cyan, waiting = amber, n/a = grey
    f.consSummary:SetText(string.format(
        "%s   |   |cff%sIncoming: %d|r   |cff%sBank sale: %d|r   |cff%sWaiting: %d|r%s",
        youStr,
        theme.accentHex or "22d3ee", totals.toAlts or 0,
        theme.mutedHex or "8896ab", totals.toBank or 0,
        theme.pendingHex or "f59e0b", totals.waiting or 0,
        (model.enabled == false) and ("   |cff" .. (theme.blockedHex or "ef4444") .. "[PAUSED]|r") or ""
    ))

    local muted = theme.muted or { 0.53, 0.59, 0.67 }
    local border = theme.border or { 0.15, 0.20, 0.29, 0.85 }
    local panelBg = theme.panelBg or { 0.08, 0.10, 0.15, 0.92 }
    local ready = theme.ready or { 0.20, 0.83, 0.60 }

    local rows = model.rows or {}
    local shownRows = math.min(MAX_ACT_ROWS, #rows)
    for i = 1, MAX_ACT_ROWS do
        local row = rows[i]
        local rf = f.actRows[i]
        if row and rf then
            local bg = (i % 2 == 1) and (theme.rowOdd or panelBg) or (theme.rowEven or panelBg)
            ApplyBackdropSafe(rf, bg[1], bg[2], bg[3], bg[4] or 0.5, border[1], border[2], border[3], 0.35)
            local hex = ClassHex(row.classFile)
            rf.line1:SetText(string.format("#%d  |cff%s%s|r  Lv%d  |  %s",
                row.priority or i, hex, row.name, row.level or 1, FormatShortfallsColored(row.shortfalls, theme)))

            local foundSrc = lastSourceResults[row.altKey .. ":" .. tostring(activeCategoryId) .. ":" .. tostring(lastModelSenderKey or "")]
            local detailParts = {}
            local incText = FormatIncoming(row.incoming)
            if incText then
                table.insert(detailParts, string.format("|cff%s%s|r", theme.accentHex or "22d3ee", incText))
            end
            if foundSrc ~= nil then
                table.insert(detailParts, FormatSourceResult(foundSrc, theme))
            elseif row.waiting and #row.waiting > 0 then
                table.insert(detailParts, string.format("|cff%sWaiting: %s|r", theme.pendingHex or "f59e0b", row.waiting[1].cause or ""))
            end
            rf.line2:SetText(table.concat(detailParts, "  "))

            rf.rowData = row
            if row.waiting and #row.waiting > 0 then
                rf.findBtn.altKey = row.altKey
                StyleButton(rf.findBtn, theme, false)
                rf.findBtn:Show()
            else
                rf.findBtn.altKey = nil
                rf.findBtn:Hide()
            end
            rf:Show()
        elseif rf then
            rf.rowData = nil
            rf.findBtn.altKey = nil
            rf:Hide()
        end
    end

    if #rows == 0 then
        f.actEmptyLabel:SetText("All eligible alts are stocked (no incoming or waiting rows).")
        f.actEmptyLabel:SetTextColor(ready[1], ready[2], ready[3])
        f.actEmptyLabel:Show()
    else
        f.actEmptyLabel:Hide()
    end

    if #rows > shownRows then
        f.actMoreLabel:SetText(string.format("+%d more", #rows - shownRows))
        f.actMoreLabel:SetTextColor(muted[1], muted[2], muted[3])
        f.actMoreLabel:Show()
    else
        f.actMoreLabel:Hide()
    end

    -- Flow diagram (larger 448px right canvas, 150x24 nodes)
    local canvas = f.flowCanvas
    RouteMap.ReleaseAll(canvas)

    local flows = model.flows or {}
    local bankFlows = model.bankFlows or {}
    local bankSaleQty = (model.bankSale and model.bankSale.totalQty) or 0
    local hasBankSale = (bankSaleQty > 0 and #bankFlows > 0)

    local combinedWires = {}
    for _, fl in ipairs(flows) do
        if #combinedWires >= MAX_FLOW_WIRES then break end
        table.insert(combinedWires, { isBank = false, flow = fl })
    end
    if hasBankSale then
        for _, bf in ipairs(bankFlows) do
            if #combinedWires >= MAX_FLOW_WIRES then break end
            table.insert(combinedWires, { isBank = true, flow = bf })
        end
    end

    local famNodes = {}
    local famIndex = {}
    local famTotals = {}
    local altNodes = {}
    local altIndex = {}
    local maxQty = 1

    for _, cw in ipairs(combinedWires) do
        local fl = cw.flow
        if (fl.qty or 0) > maxQty then maxQty = fl.qty end
        if not famIndex[fl.famId] and #famNodes < MAX_FLOW_NODES then
            famIndex[fl.famId] = #famNodes + 1
            table.insert(famNodes, { id = fl.famId, label = fl.famShort, r = fl.r, g = fl.g, b = fl.b })
        end
        famTotals[fl.famId] = (famTotals[fl.famId] or 0) + (fl.qty or 0)
        if not cw.isBank and not altIndex[fl.destKey] and #altNodes < (MAX_FLOW_NODES - (hasBankSale and 1 or 0)) then
            altIndex[fl.destKey] = #altNodes + 1
            table.insert(altNodes, { key = fl.destKey, name = fl.destName, classFile = fl.classFile, priority = fl.priority or 99 })
        end
    end

    table.sort(altNodes, function(a, b)
        if a.priority ~= b.priority then return a.priority < b.priority end
        return tostring(a.name) < tostring(b.name)
    end)
    for idx, an in ipairs(altNodes) do
        altIndex[an.key] = idx
    end

    local leftX = 8
    local nodeW = 150
    local nodeH = 24
    local nodeGap = 5
    local rightX = 290
    local startY = 26

    for i = 1, MAX_FLOW_NODES do
        local fn = famNodes[i]
        local widget = f.flowFamNodes[i]
        if fn and widget then
            local y = startY + (i - 1) * (nodeH + nodeGap)
            widget:ClearAllPoints()
            widget:SetPoint("TOPLEFT", canvas, "TOPLEFT", leftX, -y)
            widget:SetSize(nodeW, nodeH)
            ApplyBackdropSafe(widget, panelBg[1], panelBg[2], panelBg[3], 0.92, fn.r or 0.4, fn.g or 0.8, fn.b or 0.9, 0.9)
            widget.text:SetText(string.format("%s (%d)", fn.label, famTotals[fn.id] or 0))
            widget.text:SetTextColor(1, 1, 1)
            local destParts = {}
            for _, cw in ipairs(combinedWires) do
                if cw.flow.famId == fn.id then
                    local dn = cw.isBank and "Bank sale" or (cw.flow.destName or "?")
                    table.insert(destParts, string.format("  - %s: %d", dn, cw.flow.qty or 0))
                end
            end
            widget.tipTitle = string.format("%s (%d total)", fn.label, famTotals[fn.id] or 0)
            widget.tipLines = (#destParts > 0) and destParts or { "No outbound items." }
            widget:Show()
        elseif widget then
            widget:Hide()
        end
    end

    for i = 1, MAX_FLOW_NODES do
        local an = altNodes[i]
        local widget = f.flowAltNodes[i]
        if an and widget then
            local y = startY + (i - 1) * (nodeH + nodeGap)
            widget:ClearAllPoints()
            widget:SetPoint("TOPLEFT", canvas, "TOPLEFT", rightX, -y)
            widget:SetSize(nodeW, nodeH)
            local cr, cg, cb = ClassRGB(an.classFile)
            ApplyBackdropSafe(widget, panelBg[1], panelBg[2], panelBg[3], 0.92, cr, cg, cb, 0.9)
            widget.text:SetText(string.format("#%d %s", an.priority, an.name))
            widget.text:SetTextColor(cr, cg, cb)
            local incLines = {}
            for _, fl in ipairs(flows) do
                if fl.destKey == an.key then
                    table.insert(incLines, string.format("  - %dx %s", fl.qty or 0, fl.famShort or "?"))
                end
            end
            table.insert(incLines, { text = "Priority: tier, then next to play, then level.", r = 0.65, g = 0.72, b = 0.82 })
            widget.tipTitle = string.format("#%d %s", an.priority, an.name)
            widget.tipLines = incLines
            widget:Show()
        elseif widget then
            widget:Hide()
        end
    end

    local bankNodeY = nil
    if hasBankSale then
        bankNodeY = startY + #altNodes * (nodeH + nodeGap)
        f.flowBankNode:ClearAllPoints()
        f.flowBankNode:SetPoint("TOPLEFT", canvas, "TOPLEFT", rightX, -bankNodeY)
        f.flowBankNode:SetSize(nodeW, nodeH)
        ApplyBackdropSafe(f.flowBankNode, panelBg[1] * 0.8, panelBg[2] * 0.8, panelBg[3] * 0.8, 0.92, muted[1], muted[2], muted[3], 0.85)
        f.flowBankNode.text:SetText(string.format("Bank sale: %d", bankSaleQty))
        f.flowBankNode.text:SetTextColor(muted[1], muted[2], muted[3])
        local bLines = {}
        for _, bf in ipairs(bankFlows) do
            for _, rk in ipairs(bf.ranks or {}) do
                table.insert(bLines, string.format("  - %dx %s", rk.qty or 0, rk.name or rk.short or "?"))
            end
        end
        f.flowBankNode.tipTitle = "Bank Sale -> " .. tostring((model.bankSale and model.bankSale.destName) or "Bank Alt")
        f.flowBankNode.tipLines = (#bLines > 0) and bLines or { "Outgrown surplus queued for vendor/AH sale." }
        f.flowBankNode:Show()
    else
        f.flowBankNode:Hide()
    end

    local activeWireCount = 0
    for i = 1, MAX_FLOW_WIRES do
        local lblFrame = f.flowWireLabels[i]
        local cw = combinedWires[i]
        if cw and lblFrame then
            local fl = cw.flow
            local fi = famIndex[fl.famId]
            local y2 = nil
            if cw.isBank and bankNodeY then
                y2 = bankNodeY + nodeH * 0.5
            elseif not cw.isBank and altIndex[fl.destKey] then
                y2 = startY + (altIndex[fl.destKey] - 1) * (nodeH + nodeGap) + nodeH * 0.5
            end
            if fi and y2 then
                local y1 = startY + (fi - 1) * (nodeH + nodeGap) + nodeH * 0.5
                local thickness = 1 + math.floor(((fl.qty or 0) / maxQty) * 5 + 0.5)
                if thickness > 6 then thickness = 6 end
                local lane = 0.18 + (((i - 1) % 7) * 0.105)
                local wire = RouteMap.AcquireWire(canvas)
                wire:Place(leftX + nodeW, y1, rightX, y2, {
                    thickness = thickness,
                    r = cw.isBank and muted[1] or (fl.r or 0.3),
                    g = cw.isBank and muted[2] or (fl.g or 0.8),
                    b = cw.isBank and muted[3] or (fl.b or 0.9),
                    a = 0.88,
                    lane = lane,
                })
                activeWireCount = activeWireCount + 1

                local lx = (wire.midX or ((leftX + nodeW + rightX) * 0.5)) - 13
                local ly = (wire.midY or ((y1 + y2) * 0.5)) - 7
                lblFrame:ClearAllPoints()
                lblFrame:SetPoint("TOPLEFT", canvas, "TOPLEFT", lx, -ly)
                lblFrame:SetSize(26, 14)
                ApplyBackdropSafe(lblFrame, panelBg[1], panelBg[2], panelBg[3], 0.95,
                    cw.isBank and muted[1] or (fl.r or 0.5),
                    cw.isBank and muted[2] or (fl.g or 0.8),
                    cw.isBank and muted[3] or (fl.b or 0.9), 0.9)
                lblFrame.text:SetText(tostring(fl.qty or 0))
                lblFrame.text:SetTextColor(1, 1, 1)
                lblFrame.flowData = fl
                lblFrame.flowDest = cw.isBank and ("Bank sale" .. (model.bankSale.destName and (" (" .. model.bankSale.destName .. ")") or "")) or (fl.destName or "?")
                lblFrame:Show()
            else
                lblFrame.flowData = nil
                lblFrame:Hide()
            end
        elseif lblFrame then
            lblFrame.flowData = nil
            lblFrame:Hide()
        end
    end

    if activeWireCount == 0 then
        f.flowEmptyLabel:SetText("No outbound packages from this sender.")
        f.flowEmptyLabel:SetTextColor(muted[1], muted[2], muted[3])
        f.flowEmptyLabel:Show()
    else
        f.flowEmptyLabel:Hide()
    end

    -- Overflow notice if > 12 wires
    local totalWires = #flows + (hasBankSale and #bankFlows or 0)
    if totalWires > MAX_FLOW_WIRES then
        f.flowMoreLabel:SetText(string.format("+%d more flows in Act list", totalWires - MAX_FLOW_WIRES))
        f.flowMoreLabel:SetTextColor(muted[1], muted[2], muted[3])
        f.flowMoreLabel:Show()
    else
        f.flowMoreLabel:Hide()
    end

    -- Divider + Waiting alts section (V6)
    local divY = 368
    PlaceRect(f.flowDivider, canvas, 8, divY, 432, 1, border[1], border[2], border[3], 0.9)
    f.flowWaitHdr:ClearAllPoints()
    f.flowWaitHdr:SetPoint("TOPLEFT", canvas, "TOPLEFT", 8, -(divY + 6))
    f.flowWaitHdr:SetText("WAITING (NO INCOMING)")
    f.flowWaitHdr:SetTextColor((theme.pending or { 0.96, 0.62, 0.04 })[1], (theme.pending or { 0.96, 0.62, 0.04 })[2], (theme.pending or { 0.96, 0.62, 0.04 })[3])

    local waitingAlts = model.waitingAlts or {}
    local shownWait = math.min(MAX_WAITING_NODES, #waitingAlts)
    for i = 1, MAX_WAITING_NODES do
        local wr = waitingAlts[i]
        local wn = f.flowWaitNodes[i]
        if wr and wn then
            local col = (i - 1) % 2
            local rIdx = math.floor((i - 1) / 2)
            local wx = 8 + col * 218
            local wy = divY + 24 + rIdx * 28
            wn:ClearAllPoints()
            wn:SetPoint("TOPLEFT", canvas, "TOPLEFT", wx, -wy)
            wn:SetSize(212, 24)
            ApplyBackdropSafe(wn, panelBg[1] * 0.78, panelBg[2] * 0.78, panelBg[3] * 0.78, 0.9, border[1], border[2], border[3], 0.75)
            local hex = ClassHex(wr.classFile)
            wn.text:SetText(string.format("|cff%s!|r  |cff%s#%d %s|r", theme.blockedHex or "ef4444", hex, wr.priority or i, wr.name))
            wn.waitData = wr
            wn:Show()
        elseif wn then
            wn.waitData = nil
            wn:Hide()
        end
    end

    if #waitingAlts == 0 then
        f.flowWaitEmpty:ClearAllPoints()
        f.flowWaitEmpty:SetPoint("TOPLEFT", canvas, "TOPLEFT", 10, -(divY + 26))
        f.flowWaitEmpty:SetText("None — every shortfall is incoming or stocked.")
        f.flowWaitEmpty:SetTextColor(muted[1], muted[2], muted[3])
        f.flowWaitEmpty:Show()
    else
        f.flowWaitEmpty:Hide()
    end

    if #waitingAlts > shownWait then
        f.flowWaitMore:ClearAllPoints()
        f.flowWaitMore:SetPoint("BOTTOMLEFT", canvas, "BOTTOMLEFT", 8, 4)
        f.flowWaitMore:SetText(string.format("+%d more waiting alts", #waitingAlts - shownWait))
        f.flowWaitMore:SetTextColor(muted[1], muted[2], muted[3])
        f.flowWaitMore:Show()
    else
        f.flowWaitMore:Hide()
    end

    if model.hint and model.hint.sender then
        f.consFooter:SetText(string.format(
            "Next: log into %s -> %d pkg, %d items",
            model.hint.sender.name or model.hint.senderKey or "?",
            model.hint.packages or 0,
            model.hint.totalQty or 0
        ))
        f.consFooter:SetTextColor(ready[1], ready[2], ready[3])
    else
        f.consFooter:SetText("Next: no other alt has outbound packages for this category.")
        f.consFooter:SetTextColor(muted[1], muted[2], muted[3])
    end
end

-- ----------------------------------------------------------------------------
-- Lazy Frame Construction
-- ----------------------------------------------------------------------------
local function EnsureRouteMapFrame()
    if routeMapFrame then return routeMapFrame end

    local f = CreateFrame("Frame", FRAME_NAME, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(FRAME_W, FRAME_H)
    if savedPos and savedPos.x and savedPos.y then
        pcall(f.SetPoint, f, "CENTER", UIParent, "CENTER", savedPos.x, savedPos.y)
    else
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:SetFrameStrata("DIALOG")
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(selfRef)
        if selfRef.StartMoving then selfRef:StartMoving() end
    end)
    f:SetScript("OnDragStop", function(selfRef)
        if selfRef.StopMovingOrSizing then selfRef:StopMovingOrSizing() end
        if selfRef.GetPoint then
            local _, _, _, x, y = selfRef:GetPoint()
            if type(x) == "number" and type(y) == "number" and x == x and y == y and math.abs(x) < 5000 and math.abs(y) < 5000 then
                savedPos = { x = x, y = y }
            end
        end
    end)

    if type(UISpecialFrames) == "table" then
        local exists = false
        for _, n in ipairs(UISpecialFrames) do
            if n == FRAME_NAME then exists = true; break end
        end
        if not exists then
            table.insert(UISpecialFrames, FRAME_NAME)
        end
    end

    -- Header bar
    local title = f:CreateFontString(nil, "OVERLAY")
    ApplyFont(title, 13, "OUTLINE")
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -10)
    title:SetText("ROUTE MAP (PROTOTYPE, READ ONLY)")
    f.title = title

    f.btnClose = MakeButton(f, "Close", 58, 22, function()
        highlightedGateId = nil
        highlightedStreamKey = nil
        lastTraceText = nil
        f:Hide()
    end)
    f.btnClose:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -8)

    f.btnRefresh = MakeButton(f, "Refresh", 66, 22, function()
        highlightedGateId = nil
        highlightedStreamKey = nil
        lastTraceText = nil
        ForeverAlts:RefreshRouteMap()
    end)
    f.btnRefresh:SetPoint("RIGHT", f.btnClose, "LEFT", -6, 0)

    f.btnDetails = MakeButton(f, "Details", 66, 22, function()
        showDetails = not showDetails
        ForeverAlts:RefreshRouteMap(true)
    end)
    f.btnDetails:SetPoint("RIGHT", f.btnRefresh, "LEFT", -6, 0)

    f.btnCons = MakeButton(f, "Consumables", 94, 22, function()
        activeView = "cons"
        ForeverAlts:RefreshRouteMap(true)
    end)
    f.btnCons:SetPoint("RIGHT", f.btnDetails, "LEFT", -6, 0)

    f.btnMail = MakeButton(f, "Mail", 54, 22, function()
        activeView = "mail"
        ForeverAlts:RefreshRouteMap(true)
    end)
    f.btnMail:SetPoint("RIGHT", f.btnCons, "LEFT", -6, 0)

    -- Mail container (transparent, no backdrop)
    local mailC = CreateFrame("Frame", nil, f)
    mailC:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -36)
    mailC:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 8)
    f.mailContainer = mailC

    local traceLbl = mailC:CreateFontString(nil, "OVERLAY")
    ApplyFont(traceLbl, 11, "")
    traceLbl:SetPoint("TOPLEFT", mailC, "TOPLEFT", 4, -5)
    traceLbl:SetText("Trace:")
    f.traceLabel = traceLbl

    local traceBox = CreateFrame("EditBox", nil, mailC, BackdropTemplateMixin and "BackdropTemplate" or nil)
    traceBox:SetSize(180, 22)
    traceBox:SetPoint("TOPLEFT", mailC, "TOPLEFT", 48, -1)
    traceBox:SetAutoFocus(false)
    if traceBox.SetFont then traceBox:SetFont("Fonts\\FRIZQT__.TTF", 11, "") end
    if traceBox.SetTextInsets then traceBox:SetTextInsets(4, 4, 0, 0) end
    f.traceBox = traceBox

    local function RunTrace()
        local raw = traceBox:GetText() or ""
        local res = ForeverAlts:TraceMailItem(raw)
        highlightedGateId = res.gateId
        highlightedStreamKey = res.streamKey
        lastTraceText = res.note
        f.traceResult:SetText(lastTraceText or "")
        if activeView == "mail" then
            RenderMailView(f, GetThemeSafe())
        end
    end

    traceBox:SetScript("OnEnterPressed", function(selfRef)
        if selfRef.ClearFocus then selfRef:ClearFocus() end
        local ok, err = pcall(RunTrace)
        if not ok then PrintError("trace", err) end
    end)
    traceBox:SetScript("OnEscapePressed", function(selfRef)
        if selfRef.ClearFocus then selfRef:ClearFocus() end
    end)

    f.traceBtn = MakeButton(mailC, "Trace", 54, 22, function()
        local ok, err = pcall(RunTrace)
        if not ok then PrintError("trace", err) end
    end)
    f.traceBtn:SetPoint("LEFT", traceBox, "RIGHT", 6, 0)

    f.btnClearTrace = MakeButton(mailC, "Clear", 48, 22, function()
        traceBox:SetText("")
        highlightedGateId = nil
        highlightedStreamKey = nil
        lastTraceText = nil
        if activeView == "mail" then
            RenderMailView(f, GetThemeSafe())
        end
    end)
    f.btnClearTrace:SetPoint("LEFT", f.traceBtn, "RIGHT", 4, 0)

    local traceRes = mailC:CreateFontString(nil, "OVERLAY")
    ApplyFont(traceRes, 11, "")
    traceRes:SetPoint("LEFT", f.btnClearTrace, "RIGHT", 8, 0)
    traceRes:SetSize(490, 20)
    if traceRes.SetJustifyH then traceRes:SetJustifyH("LEFT") end
    f.traceResult = traceRes

    -- Allow Shift-clicking an item in bags/chat while Trace box has focus
    if hooksecurefunc and ChatEdit_InsertLink then
        hooksecurefunc("ChatEdit_InsertLink", function(link)
            if link and routeMapFrame and routeMapFrame:IsShown() and activeView == "mail"
                and traceBox.HasFocus and traceBox:HasFocus() then
                traceBox:SetText(link)
                if traceBox.ClearFocus then traceBox:ClearFocus() end
                local ok, err = pcall(RunTrace)
                if not ok then PrintError("traceLink", err) end
            end
        end)
    end

    local scrollWrap, scroll, content = ForeverAlts:CreateScrollArea(mailC, nil, 844)
    scrollWrap:SetPoint("TOPLEFT", mailC, "TOPLEFT", 0, -28)
    scrollWrap:SetPoint("BOTTOMRIGHT", mailC, "BOTTOMRIGHT", 0, 0)
    f.mailScroll = scroll
    f.mailContent = content

    -- Entry node
    local entryNode = CreateFrame("Frame", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
    entryNode:EnableMouse(true)
    local entryText = entryNode:CreateFontString(nil, "OVERLAY")
    ApplyFont(entryText, 10, "OUTLINE")
    entryText:SetPoint("CENTER", entryNode, "CENTER", 0, 0)
    entryNode.text = entryText
    AttachSimpleTooltip(entryNode,
        function(sRef)
            return string.format("Bag Scan Summary (%d items)", tonumber(sRef.totalBagItems) or 0)
        end,
        function(sRef)
            local lines = { "Items enter at Gate 1 and stop at the first matching gate." }
            local bf = sRef.bagFlow or {}
            local any = false
            for _, g in ipairs(sRef.gatesRef or {}) do
                local info = bf[g.id]
                if info and (info.count or 0) > 0 then
                    any = true
                    table.insert(lines, string.format("  - %s: %d items (%d stacks)", g.label, info.count or 0, info.stacks or 0))
                end
            end
            if not any then
                table.insert(lines, "No routeable items currently scanned in bags 0-4.")
            end
            return lines
        end
    )
    f.entryNode = entryNode

    -- Tiny "no match" label beside first down-connector
    local noMatchLbl = content:CreateFontString(nil, "OVERLAY")
    ApplyFont(noMatchLbl, 8, "")
    noMatchLbl:Hide()
    f.noMatchLabel = noMatchLbl

    f.gateNodes = {}
    f.destNodes = {}
    for i = 1, 9 do
        local gn = CreateFrame("Frame", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
        gn:EnableMouse(true)
        local gt = gn:CreateFontString(nil, "OVERLAY")
        ApplyFont(gt, 10, "")
        gt:SetPoint("TOPLEFT", gn, "TOPLEFT", 7, -3)
        gt:SetSize(216, 13)
        if gt.SetJustifyH then gt:SetJustifyH("LEFT") end
        local gs = gn:CreateFontString(nil, "OVERLAY")
        ApplyFont(gs, 8, "")
        gs:SetPoint("TOPLEFT", gn, "TOPLEFT", 7, -17)
        gs:SetSize(216, 11)
        if gs.SetJustifyH then gs:SetJustifyH("LEFT") end
        gn.title = gt
        gn.sub = gs
        AttachSimpleTooltip(gn,
            function(sRef)
                local gd = sRef.gateData
                return gd and string.format("%d. %s", sRef.gateIndex or 0, gd.label or "") or nil
            end,
            function(sRef)
                local gd = sRef.gateData
                if not gd then return nil end
                return {
                    gd.desc or "",
                    { text = string.format("Step %d of 9", sRef.gateIndex or 0), r = 0.65, g = 0.72, b = 0.82 },
                    { text = string.format("Checked after: %s  |  Before: %s", tostring(sRef.prevGateLabel), tostring(sRef.nextGateLabel)), r = 0.65, g = 0.72, b = 0.82 },
                }
            end
        )
        f.gateNodes[i] = gn

        local dn = CreateFrame("Button", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
        dn:EnableMouse(true)
        local dt = dn:CreateFontString(nil, "OVERLAY")
        ApplyFont(dt, 10, "")
        dt:SetPoint("LEFT", dn, "LEFT", 8, 0)
        dt:SetSize(284, 20)
        if dt.SetJustifyH then dt:SetJustifyH("LEFT") end
        dn.text = dt
        AttachSimpleTooltip(dn,
            function(sRef)
                if sRef.streamData then
                    return sRef.streamData.label .. " -> " .. tostring(sRef.streamData.winnerName or "No recipient")
                end
                local gd = sRef.gateData
                return gd and gd.label or nil
            end,
            function(sRef)
                if sRef.streamData then
                    return BuildStreamTooltipLines(sRef.streamData)
                end
                local gd = sRef.gateData
                if not gd then return nil end
                local lines = { gd.desc or "" }
                if sRef.bankMissingMsg then
                    table.insert(lines, { text = sRef.bankMissingMsg, r = 0.94, g = 0.27, b = 0.27 })
                end
                local info = sRef.flowInfo
                if info and (info.count or 0) > 0 then
                    table.insert(lines, string.format("In bags: %d items (%d stacks)", info.count or 0, info.stacks or 0))
                    for dName, dQty in pairs(info.dests or {}) do
                        table.insert(lines, string.format("  - %s: %d", dName, dQty))
                    end
                end
                return lines
            end
        )
        dn:SetScript("OnClick", function(sRef)
            if sRef.streamData then
                lastTraceText = FormatStreamPinLine(sRef.streamData)
                f.traceResult:SetText(lastTraceText)
            end
        end)
        f.destNodes[i] = dn
    end

    -- 6 Trade-goods stream fan-out nodes + 6 destination nodes
    f.streamFanNodes = {}
    f.streamDestNodes = {}
    for i = 1, #TRADE_STREAM_KEYS do
        local sn = CreateFrame("Button", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
        sn:EnableMouse(true)
        local st = sn:CreateFontString(nil, "OVERLAY")
        ApplyFont(st, 10, "")
        st:SetPoint("LEFT", sn, "LEFT", 8, 0)
        st:SetSize(126, 18)
        if st.SetJustifyH then st:SetJustifyH("LEFT") end
        local sm = sn:CreateFontString(nil, "OVERLAY")
        ApplyFont(sm, 10, "OUTLINE")
        sm:SetPoint("RIGHT", sn, "RIGHT", -6, 0)
        sn.text = st
        sn.marker = sm
        AttachSimpleTooltip(sn,
            function(sRef)
                local sd = sRef.streamData
                return sd and (sd.label .. " -> " .. tostring(sd.winnerName or "No recipient")) or nil
            end,
            function(sRef)
                return BuildStreamTooltipLines(sRef.streamData)
            end
        )
        sn:SetScript("OnClick", function(sRef)
            if sRef.streamData then
                lastTraceText = FormatStreamPinLine(sRef.streamData)
                f.traceResult:SetText(lastTraceText)
            end
        end)
        f.streamFanNodes[i] = sn

        local sd = CreateFrame("Frame", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
        sd:EnableMouse(true)
        local sdt = sd:CreateFontString(nil, "OVERLAY")
        ApplyFont(sdt, 10, "")
        sdt:SetPoint("LEFT", sd, "LEFT", 8, 0)
        sdt:SetSize(284, 18)
        if sdt.SetJustifyH then sdt:SetJustifyH("LEFT") end
        sd.text = sdt
        AttachSimpleTooltip(sd,
            function(sRef)
                local s = sRef.streamData
                return s and (s.label .. " -> " .. tostring(s.winnerName or "No recipient")) or nil
            end,
            function(sRef)
                return BuildStreamTooltipLines(sRef.streamData)
            end
        )
        f.streamDestNodes[i] = sd
    end

    local legend = content:CreateFontString(nil, "OVERLAY")
    ApplyFont(legend, 9, "")
    legend:SetSize(824, 24)
    if legend.SetJustifyH then legend:SetJustifyH("LEFT") end
    if legend.SetWordWrap then legend:SetWordWrap(true) end
    f.mailLegend = legend

    local bankMissing = content:CreateFontString(nil, "OVERLAY")
    ApplyFont(bankMissing, 10, "")
    bankMissing:SetSize(824, 16)
    if bankMissing.SetJustifyH then bankMissing:SetJustifyH("LEFT") end
    f.bankMissingLabel = bankMissing

    local streamTitle = content:CreateFontString(nil, "OVERLAY")
    ApplyFont(streamTitle, 11, "OUTLINE")
    streamTitle:Hide()
    f.streamTitle = streamTitle

    local colHdr = content:CreateFontString(nil, "OVERLAY")
    ApplyFont(colHdr, 10, "")
    colHdr:SetText("Stream          Goes to              Why               Also claimed by           Warnings")
    colHdr:Hide()
    f.streamColHdr = colHdr

    f.streamRows = {}
    for i = 1, MAX_STREAM_ROWS do
        local rf = CreateFrame("Frame", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
        rf:EnableMouse(true)

        local c1 = rf:CreateFontString(nil, "OVERLAY")
        ApplyFont(c1, 10, "")
        c1:SetPoint("LEFT", rf, "LEFT", 6, 0)
        c1:SetSize(76, 18)
        if c1.SetJustifyH then c1:SetJustifyH("LEFT") end

        local c2 = rf:CreateFontString(nil, "OVERLAY")
        ApplyFont(c2, 10, "")
        c2:SetPoint("LEFT", rf, "LEFT", 86, 0)
        c2:SetSize(110, 18)
        if c2.SetJustifyH then c2:SetJustifyH("LEFT") end

        local c3 = rf:CreateFontString(nil, "OVERLAY")
        ApplyFont(c3, 10, "")
        c3:SetPoint("LEFT", rf, "LEFT", 200, 0)
        c3:SetSize(96, 18)
        if c3.SetJustifyH then c3:SetJustifyH("LEFT") end

        local c4 = rf:CreateFontString(nil, "OVERLAY")
        ApplyFont(c4, 10, "")
        c4:SetPoint("LEFT", rf, "LEFT", 300, 0)
        c4:SetSize(160, 18)
        if c4.SetJustifyH then c4:SetJustifyH("LEFT") end

        local c5 = rf:CreateFontString(nil, "OVERLAY")
        ApplyFont(c5, 10, "")
        c5:SetPoint("LEFT", rf, "LEFT", 464, 0)
        c5:SetSize(350, 18)
        if c5.SetJustifyH then c5:SetJustifyH("LEFT") end

        rf.colStream = c1
        rf.colDest = c2
        rf.colWhy = c3
        rf.colOthers = c4
        rf.colWarn = c5

        AttachSimpleTooltip(rf,
            function(sRef)
                local sd = sRef.streamData
                return sd and (sd.label .. " -> " .. tostring(sd.winnerName or "No recipient")) or nil
            end,
            function(sRef)
                return BuildStreamTooltipLines(sRef.streamData)
            end
        )
        rf:Hide()
        f.streamRows[i] = rf
    end

    -- Consumables container (transparent, no backdrop)
    local consC = CreateFrame("Frame", nil, f)
    consC:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -36)
    consC:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 8)
    consC:Hide()
    f.consContainer = consC

    f.catButtons = {}
    local catX = 0
    for i = 1, 6 do
        local btn = MakeButton(consC, "", 92, 22, function(bSelf)
            if bSelf.catId then
                activeCategoryId = bSelf.catId
                ForeverAlts:RefreshRouteMap(true)
            end
        end)
        btn:SetPoint("TOPLEFT", consC, "TOPLEFT", catX, 0)
        f.catButtons[i] = btn
        catX = catX + 96
    end

    f.planAsBtn = MakeButton(consC, "Plan as: You", 268, 22, function()
        CyclePlanAsKey()
        ForeverAlts:RefreshRouteMap(true)
    end)
    f.planAsBtn:SetPoint("TOPRIGHT", consC, "TOPRIGHT", 0, 0)
    AttachSimpleTooltip(f.planAsBtn, "Plan as (Simulate Sender)", function()
        local modeLine = (planAsKey == nil)
            and "Mode: Current character (You)"
            or ("Mode: Simulating " .. tostring(planAsKey))
        return {
            "Click to cycle through your alts and preview what that character would mail if you logged into them.",
            { text = modeLine, r = 0.2, g = 0.85, b = 0.95 },
            { text = "Read-only and session-only: does not change Tab 11 or saved settings.", r = 0.65, g = 0.72, b = 0.82 },
        }
    end)

    local consSum = consC:CreateFontString(nil, "OVERLAY")
    ApplyFont(consSum, 11, "")
    consSum:SetPoint("TOPLEFT", consC, "TOPLEFT", 2, -28)
    consSum:SetSize(856, 18)
    if consSum.SetJustifyH then consSum:SetJustifyH("LEFT") end
    f.consSummary = consSum

    local actPanel = CreateFrame("Frame", nil, consC, BackdropTemplateMixin and "BackdropTemplate" or nil)
    actPanel:SetPoint("TOPLEFT", consC, "TOPLEFT", 0, -50)
    actPanel:SetSize(404, 498)
    f.actPanel = actPanel

    f.actRows = {}
    for i = 1, MAX_ACT_ROWS do
        local rf = CreateFrame("Frame", nil, actPanel, BackdropTemplateMixin and "BackdropTemplate" or nil)
        rf:SetPoint("TOPLEFT", actPanel, "TOPLEFT", 4, -(4 + (i - 1) * 39))
        rf:SetSize(396, 37)
        rf:EnableMouse(true)

        local l1 = rf:CreateFontString(nil, "OVERLAY")
        ApplyFont(l1, 10, "")
        l1:SetPoint("TOPLEFT", rf, "TOPLEFT", 6, -4)
        l1:SetSize(304, 14)
        if l1.SetJustifyH then l1:SetJustifyH("LEFT") end

        local l2 = rf:CreateFontString(nil, "OVERLAY")
        ApplyFont(l2, 9, "")
        l2:SetPoint("TOPLEFT", rf, "TOPLEFT", 6, -20)
        l2:SetSize(304, 13)
        if l2.SetJustifyH then l2:SetJustifyH("LEFT") end

        local findBtn = MakeButton(rf, "Find sources", 78, 18, function(bSelf)
            if not bSelf.altKey or not ForeverAlts.FindConsumableSourcesFor then return end
            local ok, res = pcall(ForeverAlts.FindConsumableSourcesFor, ForeverAlts, bSelf.altKey, activeCategoryId, lastModelSenderKey)
            if ok then
                local cacheKey = bSelf.altKey .. ":" .. tostring(activeCategoryId) .. ":" .. tostring(lastModelSenderKey or "")
                lastSourceResults[cacheKey] = res or false
                RenderConsumablesView(f, GetThemeSafe())
            else
                PrintError("FindSources", res)
            end
        end)
        findBtn:SetPoint("RIGHT", rf, "RIGHT", -4, 0)
        findBtn:Hide()

        rf.line1 = l1
        rf.line2 = l2
        rf.findBtn = findBtn

        AttachSimpleTooltip(rf,
            function(sRef)
                local rd = sRef.rowData
                return rd and string.format("#%d %s (Lv %d)", rd.priority or 0, rd.name, rd.level or 1) or nil
            end,
            function(sRef)
                local rd = sRef.rowData
                if not rd then return nil end
                local lines = {}
                if rd.incoming then
                    for _, inc in ipairs(rd.incoming) do
                        table.insert(lines, { text = string.format("Incoming: %d %s", inc.qty, inc.short), r = 0.2, g = 0.85, b = 0.95 })
                    end
                end
                if rd.waiting then
                    for _, w in ipairs(rd.waiting) do
                        table.insert(lines, { text = string.format("Waiting (%s): %s", w.short, w.cause or ""), r = 0.96, g = 0.62, b = 0.04 })
                    end
                end
                return lines
            end
        )

        f.actRows[i] = rf
    end

    local actEmpty = actPanel:CreateFontString(nil, "OVERLAY")
    ApplyFont(actEmpty, 11, "")
    actEmpty:SetPoint("CENTER", actPanel, "CENTER", 0, 0)
    actEmpty:SetSize(380, 24)
    f.actEmptyLabel = actEmpty

    local actMore = actPanel:CreateFontString(nil, "OVERLAY")
    ApplyFont(actMore, 10, "")
    actMore:SetPoint("BOTTOMLEFT", actPanel, "BOTTOMLEFT", 8, 4)
    actMore:SetSize(200, 14)
    f.actMoreLabel = actMore

    -- Larger Flow diagram canvas (448 x 498, 150x24 nodes)
    local flowCanvas = CreateFrame("Frame", nil, consC, BackdropTemplateMixin and "BackdropTemplate" or nil)
    flowCanvas:SetPoint("TOPLEFT", actPanel, "TOPRIGHT", 8, 0)
    flowCanvas:SetSize(448, 498)
    f.flowCanvas = flowCanvas

    local flowHdr = flowCanvas:CreateFontString(nil, "OVERLAY")
    ApplyFont(flowHdr, 10, "OUTLINE")
    flowHdr:SetPoint("TOPLEFT", flowCanvas, "TOPLEFT", 8, -6)
    flowHdr:SetText("FLOW (family -> alt, width = qty, hover count for ranks)")
    f.flowHeader = flowHdr

    f.flowFamNodes = {}
    f.flowAltNodes = {}
    for i = 1, MAX_FLOW_NODES do
        local fn = CreateFrame("Frame", nil, flowCanvas, BackdropTemplateMixin and "BackdropTemplate" or nil)
        fn:EnableMouse(true)
        local ft = fn:CreateFontString(nil, "OVERLAY")
        ApplyFont(ft, 9, "")
        ft:SetPoint("CENTER", fn, "CENTER", 0, 0)
        fn.text = ft
        AttachSimpleTooltip(fn,
            function(sRef) return sRef.tipTitle end,
            function(sRef) return sRef.tipLines end
        )
        f.flowFamNodes[i] = fn

        local an = CreateFrame("Frame", nil, flowCanvas, BackdropTemplateMixin and "BackdropTemplate" or nil)
        an:EnableMouse(true)
        local at = an:CreateFontString(nil, "OVERLAY")
        ApplyFont(at, 9, "")
        at:SetPoint("CENTER", an, "CENTER", 0, 0)
        an.text = at
        AttachSimpleTooltip(an,
            function(sRef) return sRef.tipTitle end,
            function(sRef) return sRef.tipLines end
        )
        f.flowAltNodes[i] = an
    end

    local bankNode = CreateFrame("Frame", nil, flowCanvas, BackdropTemplateMixin and "BackdropTemplate" or nil)
    bankNode:EnableMouse(true)
    local bankTxt = bankNode:CreateFontString(nil, "OVERLAY")
    ApplyFont(bankTxt, 9, "")
    bankTxt:SetPoint("CENTER", bankNode, "CENTER", 0, 0)
    bankNode.text = bankTxt
    AttachSimpleTooltip(bankNode,
        function(sRef) return sRef.tipTitle end,
        function(sRef) return sRef.tipLines end
    )
    bankNode:Hide()
    f.flowBankNode = bankNode

    f.flowWireLabels = {}
    for i = 1, MAX_FLOW_WIRES do
        local wf = CreateFrame("Frame", nil, flowCanvas, BackdropTemplateMixin and "BackdropTemplate" or nil)
        wf:EnableMouse(true)
        if wf.SetFrameLevel and flowCanvas.GetFrameLevel then
            wf:SetFrameLevel((flowCanvas:GetFrameLevel() or 10) + 4)
        end
        local wt = wf:CreateFontString(nil, "OVERLAY")
        ApplyFont(wt, 9, "OUTLINE")
        wt:SetPoint("CENTER", wf, "CENTER", 0, 0)
        wf.text = wt
        AttachSimpleTooltip(wf,
            function(sRef)
                local fl = sRef.flowData
                return fl and string.format("%s -> %s (%d)", fl.famShort or "?", tostring(sRef.flowDest or "?"), fl.qty or 0) or nil
            end,
            function(sRef)
                local fl = sRef.flowData
                if not fl or not fl.ranks then return nil end
                local lines = {}
                for _, rk in ipairs(fl.ranks) do
                    table.insert(lines, string.format("%dx %s", rk.qty or 0, rk.name or rk.short or "?"))
                end
                return lines
            end
        )
        wf:Hide()
        f.flowWireLabels[i] = wf
    end

    local flowEmpty = flowCanvas:CreateFontString(nil, "OVERLAY")
    ApplyFont(flowEmpty, 10, "")
    flowEmpty:SetPoint("TOP", flowCanvas, "TOP", 0, -180)
    flowEmpty:SetSize(380, 20)
    f.flowEmptyLabel = flowEmpty

    local flowMore = flowCanvas:CreateFontString(nil, "OVERLAY")
    ApplyFont(flowMore, 9, "")
    flowMore:SetPoint("TOPLEFT", flowCanvas, "TOPLEFT", 8, -350)
    flowMore:SetSize(300, 14)
    flowMore:Hide()
    f.flowMoreLabel = flowMore

    -- Pooled divider & Waiting alts section
    f.flowDivider = flowCanvas:CreateTexture(nil, "ARTWORK")
    local waitHdr = flowCanvas:CreateFontString(nil, "OVERLAY")
    ApplyFont(waitHdr, 9, "OUTLINE")
    f.flowWaitHdr = waitHdr

    f.flowWaitNodes = {}
    for i = 1, MAX_WAITING_NODES do
        local wn = CreateFrame("Frame", nil, flowCanvas, BackdropTemplateMixin and "BackdropTemplate" or nil)
        wn:EnableMouse(true)
        local wt = wn:CreateFontString(nil, "OVERLAY")
        ApplyFont(wt, 9, "")
        wt:SetPoint("LEFT", wn, "LEFT", 6, 0)
        wt:SetSize(200, 16)
        if wt.SetJustifyH then wt:SetJustifyH("LEFT") end
        wn.text = wt
        AttachSimpleTooltip(wn,
            function(sRef)
                local wd = sRef.waitData
                return wd and string.format("Waiting: %s (Lv %d)", wd.name or "?", wd.level or 1) or nil
            end,
            function(sRef)
                local wd = sRef.waitData
                if not wd or not wd.waiting then return nil end
                local lines = {}
                for _, item in ipairs(wd.waiting) do
                    table.insert(lines, { text = string.format("%s: %s", item.short or "?", item.cause or ""), r = 0.96, g = 0.62, b = 0.04 })
                end
                return lines
            end
        )
        wn:Hide()
        f.flowWaitNodes[i] = wn
    end

    local waitEmpty = flowCanvas:CreateFontString(nil, "OVERLAY")
    ApplyFont(waitEmpty, 9, "")
    waitEmpty:SetSize(360, 16)
    if waitEmpty.SetJustifyH then waitEmpty:SetJustifyH("LEFT") end
    waitEmpty:Hide()
    f.flowWaitEmpty = waitEmpty

    local waitMore = flowCanvas:CreateFontString(nil, "OVERLAY")
    ApplyFont(waitMore, 9, "")
    waitMore:SetSize(260, 14)
    if waitMore.SetJustifyH then waitMore:SetJustifyH("LEFT") end
    waitMore:Hide()
    f.flowWaitMore = waitMore

    local consFooter = consC:CreateFontString(nil, "OVERLAY")
    ApplyFont(consFooter, 11, "")
    consFooter:SetPoint("BOTTOMLEFT", consC, "BOTTOMLEFT", 2, 2)
    consFooter:SetSize(856, 18)
    if consFooter.SetJustifyH then consFooter:SetJustifyH("LEFT") end
    f.consFooter = consFooter

    routeMapFrame = f
    return f
end

-- ----------------------------------------------------------------------------
-- Public Entry Points (all pcall-guarded)
-- ----------------------------------------------------------------------------
function ForeverAlts:GetRouteMapFrame()
    return routeMapFrame
end

function ForeverAlts:RefreshRouteMap(keepCaches)
    local ok, err = pcall(function()
        if not routeMapFrame then return end
        if not keepCaches then
            if self.ClearRouteMapCaches then
                self:ClearRouteMapCaches()
            end
            wipe(lastSourceResults)
        end

        local theme = GetThemeSafe()
        local bg = theme.bg or { 0.04, 0.06, 0.09, 0.96 }
        local br = theme.border or { 0.15, 0.20, 0.29, 0.85 }
        local pr = theme.primary or { 0.13, 0.83, 0.93 }
        local tx = theme.text or { 0.89, 0.91, 0.94 }
        local panelBg = theme.panelBg or { 0.08, 0.10, 0.15, 0.92 }

        ApplyBackdropSafe(routeMapFrame, bg[1], bg[2], bg[3], bg[4] or 0.96, br[1], br[2], br[3], br[4] or 0.9)
        routeMapFrame.title:SetTextColor(pr[1], pr[2], pr[3])
        StyleButton(routeMapFrame.btnMail, theme, activeView == "mail")
        StyleButton(routeMapFrame.btnCons, theme, activeView == "cons")
        StyleButton(routeMapFrame.btnDetails, theme, showDetails)
        StyleButton(routeMapFrame.btnRefresh, theme, false)
        StyleButton(routeMapFrame.btnClose, theme, false)

        if activeView == "cons" then
            routeMapFrame.btnDetails:Hide()
            routeMapFrame.mailContainer:Hide()
            routeMapFrame.consContainer:Show()
            ApplyBackdropSafe(routeMapFrame.actPanel, panelBg[1], panelBg[2], panelBg[3], 0.72, br[1], br[2], br[3], 0.65)
            ApplyBackdropSafe(routeMapFrame.flowCanvas, panelBg[1], panelBg[2], panelBg[3], 0.72, br[1], br[2], br[3], 0.65)
            routeMapFrame.flowHeader:SetTextColor(pr[1], pr[2], pr[3])
            RenderConsumablesView(routeMapFrame, theme)
        else
            routeMapFrame.btnDetails:Show()
            routeMapFrame.consContainer:Hide()
            routeMapFrame.mailContainer:Show()
            routeMapFrame.traceLabel:SetTextColor(tx[1], tx[2], tx[3])
            ApplyBackdropSafe(routeMapFrame.traceBox, bg[1], bg[2], bg[3], 0.95, br[1], br[2], br[3], 0.85)
            StyleButton(routeMapFrame.traceBtn, theme, false)
            StyleButton(routeMapFrame.btnClearTrace, theme, false)
            routeMapFrame.traceResult:SetTextColor(tx[1], tx[2], tx[3])
            RenderMailView(routeMapFrame, theme)
        end
    end)
    if not ok then
        PrintError("Refresh", err)
    end
end

function ForeverAlts:OpenRouteMap(view)
    if InCombatLockdown and InCombatLockdown() then
        if self.Print then
            self:Print("|cffffb547Cannot open Route Map while in combat.|r")
        end
        return false
    end
    local ok, err = pcall(function()
        if view == "mail" or view == "cons" then
            activeView = view
        end
        local f = EnsureRouteMapFrame()
        f:Show()
        self:RefreshRouteMap(true)
    end)
    if not ok then
        PrintError("Open", err)
        return false
    end
    return true
end

function ForeverAlts:ToggleRouteMap(show)
    if InCombatLockdown and InCombatLockdown() then
        if self.Print then
            self:Print("|cffffb547Cannot toggle Route Map while in combat.|r")
        end
        return false
    end
    local ok, err = pcall(function()
        if show == false then
            highlightedGateId = nil
            highlightedStreamKey = nil
            lastTraceText = nil
            if routeMapFrame then routeMapFrame:Hide() end
            return
        end
        if show == true then
            self:OpenRouteMap(activeView)
            return
        end
        if routeMapFrame and routeMapFrame:IsShown() then
            highlightedGateId = nil
            highlightedStreamKey = nil
            lastTraceText = nil
            routeMapFrame:Hide()
        else
            self:OpenRouteMap(activeView)
        end
    end)
    if not ok then
        PrintError("Toggle", err)
        return false
    end
    return true
end

function ForeverAlts:HandleRouteMapSlash(arg)
    local ok, err = pcall(function()
        local raw = (arg or ""):match("^%s*(.-)%s*$") or ""
        local sub, rest = raw:match("^(%S+)%s*(.*)$")
        sub = (sub or ""):lower()
        rest = (rest or ""):match("^%s*(.-)%s*$") or ""

        if sub == "trace" then
            if rest == "" then
                self:Print("Usage: |cff00ff66/falts routemap trace <itemID or link>|r")
                return
            end
            local res = self:TraceMailItem(rest)
            highlightedGateId = res.gateId
            highlightedStreamKey = res.streamKey
            lastTraceText = res.note
            self:Print(string.format("[RouteMap Trace] %s", tostring(res.note or "")))
            if routeMapFrame and routeMapFrame:IsShown() and activeView == "mail" then
                RenderMailView(routeMapFrame, GetThemeSafe())
            end
            return
        end

        if InCombatLockdown and InCombatLockdown() then
            self:Print("|cffffb547Cannot open Route Map while in combat.|r")
            return
        end

        if sub == "" then
            self:ToggleRouteMap()
        elseif sub == "mail" then
            self:OpenRouteMap("mail")
        elseif sub == "cons" or sub == "consumables" then
            self:OpenRouteMap("cons")
        elseif sub == "off" or sub == "close" or sub == "hide" then
            self:ToggleRouteMap(false)
        else
            self:Print("Usage: |cff00ff66/falts routemap [mail | cons | trace <itemID or link> | off]|r")
        end
    end)
    if not ok then
        PrintError("Slash", err)
    end
end
