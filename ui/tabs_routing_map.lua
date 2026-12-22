-- ============================================================================
-- ForeverAlts: Route Map Prototype UI (Mail + Consumables)
-- File: ui/tabs_routing_map.lua
-- Read-only, lazy-built, zero OnUpdate, zero events, zero SavedVariables writes.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

local FRAME_NAME = "ForeverAltsRouteMapFrame"
local FRAME_W = 760
local FRAME_H = 560
local MAX_ACT_ROWS = 12
local MAX_FLOW_WIRES = 12
local MAX_FLOW_NODES = 12
local MAX_STREAM_ROWS = 10

local CAT_BUTTON_LABELS = {
    imbues = "Imbues",
}

local LADDER_LEGEND = "Down: no match, keep checking. Right: matched, stop. Accent: has its own planner. Every match is then checked: never to self, never cross-faction."

-- Session-only state (never written to ForeverAltsDB)
local routeMapFrame = nil
local activeView = "mail"
local activeCategoryId = "potions"
local planAsKey = nil
local savedPos = nil
local highlightedGateId = nil
local lastTraceText = nil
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
-- Pooled Texture-Based Orthogonal Wire Primitive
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

            if math.abs(sy1 - sy2) < 0.5 then
                -- Straight horizontal wire: single texture only
                local left = math.min(sx1, sx2)
                local w = math.abs(sx2 - sx1)
                PlaceRect(self.h1, self.parent, left, sy1 - half, w, sth, r, g, b, a)
                self.v:Hide()
                self.h2:Hide()
                return true
            elseif math.abs(sx1 - sx2) < 0.5 then
                -- Straight vertical wire: single texture only
                local top = math.min(sy1, sy2)
                local h = math.abs(sy2 - sy1)
                self.h1:Hide()
                PlaceRect(self.v, self.parent, sx1 - half, top, sth, h, r, g, b, a)
                self.h2:Hide()
                return true
            end

            -- 3-segment orthogonal elbow with corner overlap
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
-- ----------------------------------------------------------------------------
local function RenderMailView(f, theme)
    local model = ForeverAlts.GetRouteMapMail and ForeverAlts:GetRouteMapMail() or { gates = {}, streams = {}, warnings = {} }
    local bagFlow = ForeverAlts.GetRouteMapBagFlow and ForeverAlts:GetRouteMapBagFlow() or {}
    local mc = f.mailContent

    RouteMap.ReleaseAll(mc)

    local gateX = 8
    local gateW = 250
    local gateH = 40
    local gateGap = 8
    local destX = 314
    local destW = 390
    local topY = 8

    local gates = model.gates or {}
    local muted = theme.muted or { 0.53, 0.59, 0.67 }
    local textC = theme.text or { 0.89, 0.91, 0.94 }
    local accent = theme.accent or theme.primary or { 0.13, 0.83, 0.93 }
    local blocked = theme.blocked or { 0.94, 0.27, 0.27 }
    local panelBg = theme.panelBg or { 0.08, 0.10, 0.15, 0.92 }
    local border = theme.border or { 0.15, 0.20, 0.29, 0.85 }
    local highlight = theme.highlight or { 0.98, 0.75, 0.14 }

    for i = 1, 9 do
        local g = gates[i]
        local node = f.gateNodes[i]
        local dnode = f.destNodes[i]
        if g and node and dnode then
            local y = topY + (i - 1) * (gateH + gateGap)
            local isHL = (highlightedGateId ~= nil and g.id == highlightedGateId)

            node:ClearAllPoints()
            node:SetPoint("TOPLEFT", mc, "TOPLEFT", Snap(gateX, mc), Snap(-y, mc))
            node:SetSize(gateW, gateH)
            local gBr = isHL and highlight or border
            ApplyBackdropSafe(node, panelBg[1], panelBg[2], panelBg[3], 0.95, gBr[1], gBr[2], gBr[3], isHL and 1 or 0.85)
            local flowInfo = bagFlow[g.id]
            local countStr = (flowInfo and flowInfo.count and flowInfo.count > 0)
                and string.format(" |cff%s(%d in bags)|r", theme.accentHex or "22d3ee", flowInfo.count)
                or ""
            node.title:SetText(string.format("%d. %s", i, g.label))
            node.title:SetTextColor(isHL and highlight[1] or textC[1], isHL and highlight[2] or textC[2], isHL and highlight[3] or textC[3])
            node.sub:SetText(countStr ~= "" and countStr or ("Gate: " .. g.id))
            node.sub:SetTextColor(muted[1], muted[2], muted[3])
            node:Show()

            dnode:ClearAllPoints()
            dnode:SetPoint("TOPLEFT", mc, "TOPLEFT", Snap(destX, mc), Snap(-y, mc))
            dnode:SetSize(destW, gateH)

            local wireR, wireG, wireB = muted[1], muted[2], muted[3]
            local dBr = border
            if g.kind == "engine" then
                dBr = accent
                wireR, wireG, wireB = accent[1], accent[2], accent[3]
                dnode.text:SetText(string.format("|cff%s%s|r", theme.accentHex or "22d3ee", g.destLabel or ""))
            elseif g.kind == "keep" then
                dnode.text:SetText(g.destLabel or "Stays in bags")
                dnode.text:SetTextColor(muted[1], muted[2], muted[3])
            elseif g.kind == "dynamic" or g.kind == "stream" then
                dnode.text:SetText(g.destLabel or "")
                dnode.text:SetTextColor(textC[1], textC[2], textC[3])
            elseif g.destChar then
                local hex = ClassHex(g.destChar.classFile)
                local reasonSuffix = g.reason and ("  |cff" .. (theme.mutedHex or "8896ab") .. "(" .. g.reason .. ")|r") or ""
                dnode.text:SetText(string.format("|cff%s%s|r%s", hex, g.destLabel or g.destChar.name or "Unknown", reasonSuffix))
                wireR, wireG, wireB = ClassRGB(g.destChar.classFile)
            else
                dBr = blocked
                wireR, wireG, wireB = blocked[1], blocked[2], blocked[3]
                local missingMsg = (g.kind == "overflow") and "no Bank overflow alt configured" or "no alt: falls to Bank overflow"
                dnode.text:SetText(string.format("|cff%s%s|r", theme.blockedHex or "ef4444", missingMsg))
            end
            ApplyBackdropSafe(dnode, panelBg[1], panelBg[2], panelBg[3], 0.90, dBr[1], dBr[2], dBr[3], 0.85)
            dnode:Show()

            -- Straight horizontal wire: gate -> destination
            local wRight = RouteMap.AcquireWire(mc)
            wRight:Place(gateX + gateW, y + gateH * 0.5, destX, y + gateH * 0.5, {
                thickness = isHL and 3 or 2,
                r = isHL and highlight[1] or wireR,
                g = isHL and highlight[2] or wireG,
                b = isHL and highlight[3] or wireB,
                a = 0.95,
            })

            -- Straight vertical wire: gate -> next gate
            if i < 9 then
                local wDown = RouteMap.AcquireWire(mc)
                wDown:Place(gateX + 20, y + gateH, gateX + 20, y + gateH + gateGap, {
                    thickness = 2,
                    r = border[1] + 0.15,
                    g = border[2] + 0.15,
                    b = border[3] + 0.15,
                    a = 0.85,
                })
            end
        elseif node and dnode then
            node:Hide()
            dnode:Hide()
        end
    end

    local legendY = topY + 9 * (gateH + gateGap) + 2
    f.mailLegend:ClearAllPoints()
    f.mailLegend:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -legendY)
    f.mailLegend:SetText(LADDER_LEGEND)
    f.mailLegend:SetTextColor(muted[1], muted[2], muted[3])

    local tblHdrY = legendY + 30
    f.streamTitle:ClearAllPoints()
    f.streamTitle:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -tblHdrY)
    f.streamTitle:SetText("BY STREAM")
    f.streamTitle:SetTextColor(accent[1], accent[2], accent[3])

    local colHdrY = tblHdrY + 18
    f.streamColHdr:ClearAllPoints()
    f.streamColHdr:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -colHdrY)
    f.streamColHdr:SetTextColor(muted[1], muted[2], muted[3])

    local rowY = colHdrY + 18
    local rowH = 22
    local streams = model.streams or {}
    for i = 1, MAX_STREAM_ROWS do
        local s = streams[i]
        local rFrame = f.streamRows[i]
        if s and rFrame then
            rFrame:ClearAllPoints()
            rFrame:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -rowY)
            rFrame:SetSize(700, rowH)
            local bg = (i % 2 == 1) and (theme.rowOdd or panelBg) or (theme.rowEven or panelBg)
            ApplyBackdropSafe(rFrame, bg[1], bg[2], bg[3], bg[4] or 0.5, border[1], border[2], border[3], 0.35)

            rFrame.colStream:SetText(s.label or s.key)
            rFrame.colStream:SetTextColor(textC[1], textC[2], textC[3])

            if s.winner then
                local hex = ClassHex(s.classFile)
                rFrame.colDest:SetText(string.format("|cff%s%s|r", hex, s.winnerName or "Unknown"))
            else
                rFrame.colDest:SetText(string.format("|cff%sNONE|r", theme.blockedHex or "ef4444"))
            end

            rFrame.colWhy:SetText(string.format("%s (%s)", tostring(s.tier or ""), tostring(s.reason or "-")))
            rFrame.colWhy:SetTextColor(muted[1], muted[2], muted[3])

            local otherNames = {}
            for _, cl in ipairs(s.claimants or {}) do
                table.insert(otherNames, cl.name)
            end
            rFrame.colOthers:SetText(#otherNames > 0 and table.concat(otherNames, ", ") or "-")
            rFrame.colOthers:SetTextColor(muted[1], muted[2], muted[3])

            if s.warnings and #s.warnings > 0 then
                rFrame.colWarn:SetText(string.format("|cff%s%s|r", theme.pendingHex or "f59e0b", table.concat(s.warnings, ", ")))
            else
                rFrame.colWarn:SetText(string.format("|cff%sok|r", theme.readyHex or "34d399"))
            end

            rFrame.streamData = s
            rFrame:Show()
            rowY = rowY + rowH + 2
        elseif rFrame then
            rFrame.streamData = nil
            rFrame:Hide()
        end
    end

    local bankMissingText = nil
    for _, w in ipairs(model.warnings or {}) do
        if w.code == "BANK_MISSING" then
            bankMissingText = w.text
            break
        end
    end
    if bankMissingText then
        f.bankMissingLabel:ClearAllPoints()
        f.bankMissingLabel:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -(rowY + 4))
        f.bankMissingLabel:SetText(string.format("|cff%s[BANK_MISSING] %s|r", theme.blockedHex or "ef4444", bankMissingText))
        f.bankMissingLabel:Show()
        rowY = rowY + 22
    else
        f.bankMissingLabel:Hide()
    end

    mc:SetHeight(math.max(460, rowY + 12))
    if f.mailScroll and f.mailScroll.UpdateScrollChildRect then
        f.mailScroll:UpdateScrollChildRect()
    end

    if lastTraceText then
        f.traceResult:SetText(lastTraceText)
    end
end

-- ----------------------------------------------------------------------------
-- Consumables View Rendering
-- ----------------------------------------------------------------------------
local function FormatShortfalls(shortfalls)
    if not shortfalls or #shortfalls == 0 then return "ok" end
    local parts = {}
    for i = 1, math.min(3, #shortfalls) do
        local sf = shortfalls[i]
        table.insert(parts, string.format("%s %d/%d", sf.short, sf.have, sf.target))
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

local function RenderConsumablesView(f, theme)
    local model = ForeverAlts.GetConsumablesActModel and ForeverAlts:GetConsumablesActModel({
        planAsKey = planAsKey,
        categoryId = activeCategoryId,
    }) or { rows = {}, flows = {}, totals = { toAlts = 0, toBank = 0, waiting = 0 } }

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
        local sf = FormatShortfalls(sr.shortfalls)
        youStr = string.format("You (%s Lv%d): %s", sr.name, sr.level, sf)
    end
    local totals = model.totals or {}
    f.consSummary:SetText(string.format(
        "%s   |   To alts: |cff%s%d|r   Bank sale: |cff%s%d|r   Waiting alts: |cff%s%d|r%s",
        youStr,
        theme.readyHex or "34d399", totals.toAlts or 0,
        theme.accentHex or "22d3ee", totals.toBank or 0,
        theme.pendingHex or "f59e0b", totals.waiting or 0,
        (model.enabled == false) and ("   |cff" .. (theme.blockedHex or "ef4444") .. "[PAUSED]|r") or ""
    ))

    local muted = theme.muted or { 0.53, 0.59, 0.67 }
    local border = theme.border or { 0.15, 0.20, 0.29, 0.85 }
    local panelBg = theme.panelBg or { 0.08, 0.10, 0.15, 0.92 }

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
                row.priority or i, hex, row.name, row.level or 1, FormatShortfalls(row.shortfalls)))

            local detailParts = {}
            local incText = FormatIncoming(row.incoming)
            if incText then
                table.insert(detailParts, string.format("|cff%s%s|r", theme.readyHex or "34d399", incText))
            end
            if row.waiting and #row.waiting > 0 then
                table.insert(detailParts, string.format("|cff%sWaiting: %s|r", theme.pendingHex or "f59e0b", row.waiting[1].cause or ""))
            end
            local foundSrc = lastSourceResults[row.altKey .. ":" .. tostring(activeCategoryId)]
            if foundSrc ~= nil then
                if foundSrc then
                    table.insert(detailParts, string.format("|cff%sSource: %s (%d)|r", theme.accentHex or "22d3ee", foundSrc.senderName, foundSrc.totalQty or 0))
                else
                    table.insert(detailParts, string.format("|cff%sSource: none found|r", theme.mutedHex or "8896ab"))
                end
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
        f.actEmptyLabel:SetTextColor(muted[1], muted[2], muted[3])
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

    -- Flow diagram (right canvas)
    local canvas = f.flowCanvas
    RouteMap.ReleaseAll(canvas)

    local flows = model.flows or {}
    local shownFlows = math.min(MAX_FLOW_WIRES, #flows)

    local famNodes = {}
    local famIndex = {}
    local famTotals = {}
    local altNodes = {}
    local altIndex = {}
    local maxQty = 1

    for i = 1, shownFlows do
        local fl = flows[i]
        if (fl.qty or 0) > maxQty then maxQty = fl.qty end
        if not famIndex[fl.famId] and #famNodes < MAX_FLOW_NODES then
            famIndex[fl.famId] = #famNodes + 1
            table.insert(famNodes, { id = fl.famId, label = fl.famShort, r = fl.r, g = fl.g, b = fl.b })
        end
        famTotals[fl.famId] = (famTotals[fl.famId] or 0) + (fl.qty or 0)
        if not altIndex[fl.destKey] and #altNodes < MAX_FLOW_NODES then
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
    local nodeW = 92
    local nodeH = 22
    local nodeGap = 6
    local rightX = 216
    local startY = 26

    for i = 1, MAX_FLOW_NODES do
        local fn = famNodes[i]
        local widget = f.flowFamNodes[i]
        if fn and widget then
            local y = startY + (i - 1) * (nodeH + nodeGap)
            widget:ClearAllPoints()
            widget:SetPoint("TOPLEFT", canvas, "TOPLEFT", leftX, -y)
            widget:SetSize(nodeW, nodeH)
            ApplyBackdropSafe(widget, panelBg[1], panelBg[2], panelBg[3], 0.92, fn.r or 0.4, fn.g or 0.8, fn.b or 0.9, 0.85)
            widget.text:SetText(string.format("%s (%d)", fn.label, famTotals[fn.id] or 0))
            widget.text:SetTextColor(1, 1, 1)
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
            ApplyBackdropSafe(widget, panelBg[1], panelBg[2], panelBg[3], 0.92, cr, cg, cb, 0.85)
            widget.text:SetText(string.format("#%d %s", an.priority, an.name))
            widget.text:SetTextColor(cr, cg, cb)
            widget:Show()
        elseif widget then
            widget:Hide()
        end
    end

    for i = 1, MAX_FLOW_WIRES do
        local lbl = f.flowQtyLabels[i]
        if i <= shownFlows then
            local fl = flows[i]
            local fi = famIndex[fl.famId]
            local ai = altIndex[fl.destKey]
            if fi and ai then
                local y1 = startY + (fi - 1) * (nodeH + nodeGap) + nodeH * 0.5
                local y2 = startY + (ai - 1) * (nodeH + nodeGap) + nodeH * 0.5
                local thickness = 1 + math.floor(((fl.qty or 0) / maxQty) * 5 + 0.5)
                if thickness > 6 then thickness = 6 end
                local lane = 0.20 + (((i - 1) % 7) * 0.10)
                local wire = RouteMap.AcquireWire(canvas)
                wire:Place(leftX + nodeW, y1, rightX, y2, {
                    thickness = thickness,
                    r = fl.r or 0.3,
                    g = fl.g or 0.8,
                    b = fl.b or 0.9,
                    a = 0.85,
                    lane = lane,
                })
                if lbl then
                    lbl:ClearAllPoints()
                    lbl:SetPoint("TOPRIGHT", canvas, "TOPLEFT", rightX - 3, -(y2 - 7))
                    lbl:SetText(tostring(fl.qty or 0))
                    lbl:SetTextColor(fl.r or 1, fl.g or 1, fl.b or 1)
                    lbl:Show()
                end
            elseif lbl then
                lbl:Hide()
            end
        elseif lbl then
            lbl:Hide()
        end
    end

    if shownFlows == 0 then
        f.flowEmptyLabel:SetText("No outbound alt packages from this sender.")
        f.flowEmptyLabel:SetTextColor(muted[1], muted[2], muted[3])
        f.flowEmptyLabel:Show()
    else
        f.flowEmptyLabel:Hide()
    end

    if model.hint and model.hint.sender then
        f.consFooter:SetText(string.format(
            "Next: log into %s -> %d pkg, %d items",
            model.hint.sender.name or model.hint.senderKey or "?",
            model.hint.packages or 0,
            model.hint.totalQty or 0
        ))
        f.consFooter:SetTextColor((theme.ready or { 0.2, 0.83, 0.6 })[1], (theme.ready or { 0.2, 0.83, 0.6 })[2], (theme.ready or { 0.2, 0.83, 0.6 })[3])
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

    -- Register for Escape key close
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
        f:Hide()
    end)
    f.btnClose:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -8)

    f.btnRefresh = MakeButton(f, "Refresh", 66, 22, function()
        ForeverAlts:RefreshRouteMap()
    end)
    f.btnRefresh:SetPoint("RIGHT", f.btnClose, "LEFT", -6, 0)

    f.btnCons = MakeButton(f, "Consumables", 94, 22, function()
        activeView = "cons"
        ForeverAlts:RefreshRouteMap(true)
    end)
    f.btnCons:SetPoint("RIGHT", f.btnRefresh, "LEFT", -6, 0)

    f.btnMail = MakeButton(f, "Mail", 54, 22, function()
        activeView = "mail"
        ForeverAlts:RefreshRouteMap(true)
    end)
    f.btnMail:SetPoint("RIGHT", f.btnCons, "LEFT", -6, 0)

    -- Mail container (transparent, no backdrop)
    local mailC = CreateFrame("Frame", nil, f)
    mailC:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -38)
    mailC:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 10)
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

    local traceRes = mailC:CreateFontString(nil, "OVERLAY")
    ApplyFont(traceRes, 11, "")
    traceRes:SetPoint("LEFT", f.traceBtn, "RIGHT", 10, 0)
    traceRes:SetSize(420, 20)
    if traceRes.SetJustifyH then traceRes:SetJustifyH("LEFT") end
    traceRes:SetText("Enter an item ID or link to highlight its gate.")
    f.traceResult = traceRes

    local scrollWrap, scroll, content = ForeverAlts:CreateScrollArea(mailC, nil, 716)
    scrollWrap:SetPoint("TOPLEFT", mailC, "TOPLEFT", 0, -28)
    scrollWrap:SetPoint("BOTTOMRIGHT", mailC, "BOTTOMRIGHT", 0, 0)
    f.mailScroll = scroll
    f.mailContent = content

    f.gateNodes = {}
    f.destNodes = {}
    for i = 1, 9 do
        local gn = CreateFrame("Frame", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
        local gt = gn:CreateFontString(nil, "OVERLAY")
        ApplyFont(gt, 11, "")
        gt:SetPoint("TOPLEFT", gn, "TOPLEFT", 8, -6)
        gt:SetSize(234, 15)
        if gt.SetJustifyH then gt:SetJustifyH("LEFT") end
        local gs = gn:CreateFontString(nil, "OVERLAY")
        ApplyFont(gs, 10, "")
        gs:SetPoint("TOPLEFT", gn, "TOPLEFT", 8, -22)
        gs:SetSize(234, 14)
        if gs.SetJustifyH then gs:SetJustifyH("LEFT") end
        gn.title = gt
        gn.sub = gs
        f.gateNodes[i] = gn

        local dn = CreateFrame("Frame", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
        local dt = dn:CreateFontString(nil, "OVERLAY")
        ApplyFont(dt, 11, "")
        dt:SetPoint("LEFT", dn, "LEFT", 8, 0)
        dt:SetSize(374, 24)
        if dt.SetJustifyH then dt:SetJustifyH("LEFT") end
        dn.text = dt
        f.destNodes[i] = dn
    end

    local legend = content:CreateFontString(nil, "OVERLAY")
    ApplyFont(legend, 10, "")
    legend:SetSize(700, 26)
    if legend.SetJustifyH then legend:SetJustifyH("LEFT") end
    if legend.SetWordWrap then legend:SetWordWrap(true) end
    f.mailLegend = legend

    local streamTitle = content:CreateFontString(nil, "OVERLAY")
    ApplyFont(streamTitle, 11, "OUTLINE")
    f.streamTitle = streamTitle

    local colHdr = content:CreateFontString(nil, "OVERLAY")
    ApplyFont(colHdr, 10, "")
    colHdr:SetText("Stream          Goes to            Why                     Also claimed by        Warnings")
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
        c2:SetPoint("LEFT", rf, "LEFT", 84, 0)
        c2:SetSize(96, 18)
        if c2.SetJustifyH then c2:SetJustifyH("LEFT") end

        local c3 = rf:CreateFontString(nil, "OVERLAY")
        ApplyFont(c3, 10, "")
        c3:SetPoint("LEFT", rf, "LEFT", 184, 0)
        c3:SetSize(134, 18)
        if c3.SetJustifyH then c3:SetJustifyH("LEFT") end

        local c4 = rf:CreateFontString(nil, "OVERLAY")
        ApplyFont(c4, 10, "")
        c4:SetPoint("LEFT", rf, "LEFT", 322, 0)
        c4:SetSize(138, 18)
        if c4.SetJustifyH then c4:SetJustifyH("LEFT") end

        local c5 = rf:CreateFontString(nil, "OVERLAY")
        ApplyFont(c5, 10, "")
        c5:SetPoint("LEFT", rf, "LEFT", 464, 0)
        c5:SetSize(230, 18)
        if c5.SetJustifyH then c5:SetJustifyH("LEFT") end

        rf.colStream = c1
        rf.colDest = c2
        rf.colWhy = c3
        rf.colOthers = c4
        rf.colWarn = c5

        AttachSimpleTooltip(rf,
            function(sRef)
                local sd = sRef.streamData
                return sd and (sd.label .. " -> " .. tostring(sd.winnerName or "NONE")) or nil
            end,
            function(sRef)
                local sd = sRef.streamData
                if not sd then return nil end
                local lines = { string.format("Tier: %s  |  Reason: %s", tostring(sd.tier), tostring(sd.reason or "-")) }
                if sd.claimants and #sd.claimants > 0 then
                    table.insert(lines, "Also claimed by:")
                    for _, cl in ipairs(sd.claimants) do
                        table.insert(lines, string.format("  - %s [%s]: %s", cl.name, cl.source, cl.detail or ""))
                    end
                end
                if sd.warnings and #sd.warnings > 0 then
                    table.insert(lines, "Warnings: " .. table.concat(sd.warnings, ", "))
                end
                return lines
            end
        )

        f.streamRows[i] = rf
    end

    local bankMissing = content:CreateFontString(nil, "OVERLAY")
    ApplyFont(bankMissing, 10, "")
    bankMissing:SetSize(700, 18)
    if bankMissing.SetJustifyH then bankMissing:SetJustifyH("LEFT") end
    f.bankMissingLabel = bankMissing

    -- Consumables container (transparent, no backdrop)
    local consC = CreateFrame("Frame", nil, f)
    consC:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -38)
    consC:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 10)
    consC:Hide()
    f.consContainer = consC

    f.catButtons = {}
    local catX = 0
    for i = 1, 6 do
        local btn = MakeButton(consC, "", 80, 22, function(bSelf)
            if bSelf.catId then
                activeCategoryId = bSelf.catId
                ForeverAlts:RefreshRouteMap(true)
            end
        end)
        btn:SetPoint("TOPLEFT", consC, "TOPLEFT", catX, 0)
        f.catButtons[i] = btn
        catX = catX + 84
    end

    f.planAsBtn = MakeButton(consC, "Plan as: You", 230, 22, function()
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
    consSum:SetSize(736, 18)
    if consSum.SetJustifyH then consSum:SetJustifyH("LEFT") end
    f.consSummary = consSum

    local actPanel = CreateFrame("Frame", nil, consC, BackdropTemplateMixin and "BackdropTemplate" or nil)
    actPanel:SetPoint("TOPLEFT", consC, "TOPLEFT", 0, -50)
    actPanel:SetSize(412, 434)
    f.actPanel = actPanel

    f.actRows = {}
    for i = 1, MAX_ACT_ROWS do
        local rf = CreateFrame("Frame", nil, actPanel, BackdropTemplateMixin and "BackdropTemplate" or nil)
        rf:SetPoint("TOPLEFT", actPanel, "TOPLEFT", 4, -(4 + (i - 1) * 34))
        rf:SetSize(404, 32)
        rf:EnableMouse(true)

        local l1 = rf:CreateFontString(nil, "OVERLAY")
        ApplyFont(l1, 10, "")
        l1:SetPoint("TOPLEFT", rf, "TOPLEFT", 6, -3)
        l1:SetSize(310, 14)
        if l1.SetJustifyH then l1:SetJustifyH("LEFT") end

        local l2 = rf:CreateFontString(nil, "OVERLAY")
        ApplyFont(l2, 9, "")
        l2:SetPoint("TOPLEFT", rf, "TOPLEFT", 6, -17)
        l2:SetSize(310, 13)
        if l2.SetJustifyH then l2:SetJustifyH("LEFT") end

        local findBtn = MakeButton(rf, "Find sources", 80, 18, function(bSelf)
            if not bSelf.altKey or not ForeverAlts.FindConsumableSourcesFor then return end
            local ok, res = pcall(ForeverAlts.FindConsumableSourcesFor, ForeverAlts, bSelf.altKey, activeCategoryId)
            if ok then
                lastSourceResults[bSelf.altKey .. ":" .. tostring(activeCategoryId)] = res or false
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
                if rd.waiting then
                    for _, w in ipairs(rd.waiting) do
                        table.insert(lines, string.format("Waiting (%s): %s", w.short, w.cause or ""))
                    end
                end
                if rd.incoming then
                    for _, inc in ipairs(rd.incoming) do
                        table.insert(lines, string.format("Incoming: %d %s", inc.qty, inc.short))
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

    local flowCanvas = CreateFrame("Frame", nil, consC, BackdropTemplateMixin and "BackdropTemplate" or nil)
    flowCanvas:SetPoint("TOPLEFT", actPanel, "TOPRIGHT", 8, 0)
    flowCanvas:SetSize(320, 434)
    f.flowCanvas = flowCanvas

    local flowHdr = flowCanvas:CreateFontString(nil, "OVERLAY")
    ApplyFont(flowHdr, 10, "OUTLINE")
    flowHdr:SetPoint("TOPLEFT", flowCanvas, "TOPLEFT", 8, -6)
    flowHdr:SetText("FLOW (family -> alt, width = qty)")
    f.flowHeader = flowHdr

    f.flowFamNodes = {}
    f.flowAltNodes = {}
    for i = 1, MAX_FLOW_NODES do
        local fn = CreateFrame("Frame", nil, flowCanvas, BackdropTemplateMixin and "BackdropTemplate" or nil)
        local ft = fn:CreateFontString(nil, "OVERLAY")
        ApplyFont(ft, 9, "")
        ft:SetPoint("CENTER", fn, "CENTER", 0, 0)
        fn.text = ft
        f.flowFamNodes[i] = fn

        local an = CreateFrame("Frame", nil, flowCanvas, BackdropTemplateMixin and "BackdropTemplate" or nil)
        local at = an:CreateFontString(nil, "OVERLAY")
        ApplyFont(at, 9, "")
        at:SetPoint("CENTER", an, "CENTER", 0, 0)
        an.text = at
        f.flowAltNodes[i] = an
    end

    f.flowQtyLabels = {}
    for i = 1, MAX_FLOW_WIRES do
        local ql = flowCanvas:CreateFontString(nil, "OVERLAY")
        ApplyFont(ql, 9, "OUTLINE")
        ql:Hide()
        f.flowQtyLabels[i] = ql
    end

    local flowEmpty = flowCanvas:CreateFontString(nil, "OVERLAY")
    ApplyFont(flowEmpty, 10, "")
    flowEmpty:SetPoint("CENTER", flowCanvas, "CENTER", 0, 0)
    flowEmpty:SetSize(280, 24)
    f.flowEmptyLabel = flowEmpty

    local consFooter = consC:CreateFontString(nil, "OVERLAY")
    ApplyFont(consFooter, 11, "")
    consFooter:SetPoint("BOTTOMLEFT", consC, "BOTTOMLEFT", 2, 2)
    consFooter:SetSize(736, 18)
    if consFooter.SetJustifyH then consFooter:SetJustifyH("LEFT") end
    f.consFooter = consFooter

    routeMapFrame = f
    return f
end

-- ----------------------------------------------------------------------------
-- Public Entry Points (all pcall-guarded)
-- ----------------------------------------------------------------------------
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
        StyleButton(routeMapFrame.btnRefresh, theme, false)
        StyleButton(routeMapFrame.btnClose, theme, false)

        if activeView == "cons" then
            routeMapFrame.mailContainer:Hide()
            routeMapFrame.consContainer:Show()
            ApplyBackdropSafe(routeMapFrame.actPanel, panelBg[1], panelBg[2], panelBg[3], 0.72, br[1], br[2], br[3], 0.65)
            ApplyBackdropSafe(routeMapFrame.flowCanvas, panelBg[1], panelBg[2], panelBg[3], 0.72, br[1], br[2], br[3], 0.65)
            routeMapFrame.flowHeader:SetTextColor(pr[1], pr[2], pr[3])
            RenderConsumablesView(routeMapFrame, theme)
        else
            routeMapFrame.consContainer:Hide()
            routeMapFrame.mailContainer:Show()
            routeMapFrame.traceLabel:SetTextColor(tx[1], tx[2], tx[3])
            ApplyBackdropSafe(routeMapFrame.traceBox, bg[1], bg[2], bg[3], 0.95, br[1], br[2], br[3], 0.85)
            StyleButton(routeMapFrame.traceBtn, theme, false)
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
        self:RefreshRouteMap()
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
            if routeMapFrame then routeMapFrame:Hide() end
            return
        end
        if show == true then
            self:OpenRouteMap(activeView)
            return
        end
        if routeMapFrame and routeMapFrame:IsShown() then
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
            self:Print(string.format("[RouteMap Trace] %s", tostring(res.note or "")))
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
