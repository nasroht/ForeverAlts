-- ============================================================================
-- ForeverAlts: Route Map UI (Mail + Consumables) - Iteration 3
-- File: ui/tabs_routing_map.lua
-- Design-system migrated, extractable Mail view, pooled, zero OnUpdate/events.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

local RK = ForeverAlts.RoutingKit
local COPY = ForeverAlts.ROUTING_COPY

local FRAME_NAME = "ForeverAltsRouteMapFrame"
local FRAME_W = 920
local FRAME_H = 660
local MAX_ACT_ROWS = 10
local MAX_FLOW_WIRES = 12
local MAX_FLOW_NODES = 12
local MAX_WAITING_NODES = 6
local MAX_STREAM_ROWS = 10

local TRADE_STREAM_KEYS = { "cloth", "herbs", "ore", "leather", "ench", "trade_misc" }
local TRADE_STREAM_LANES = { 0.22, 0.33, 0.44, 0.55, 0.66, 0.77 }

local GATE_ASSIGN_KEYS = {
    [2] = "scrolls",
    [7] = "boe",
    [8] = "lockbox",
    [9] = "bank_overflow",
}

local CAT_BUTTON_LABELS = {
    imbues = "Imbues",
}

local DIM_ALPHA = 0.45

-- Session-only state (never written to ForeverAltsDB)
local routeMapFrame = nil
local activeView = "mail"
local activeCategoryId = "potions"
local planAsKey = nil
local savedPos = nil
local showDetails = false
local highlightedGateId = nil
local highlightedStreamKey = nil
local focusedAltKey = nil
local lastTraceText = nil
local lastModelSenderKey = nil
local lastSourceResults = {}

local RouteMap = ForeverAlts.RouteMap or {}
ForeverAlts.RouteMap = RouteMap

-- Wire primitive now lives in ui/routing_kit.lua (WP0)
RouteMap.AcquireWire = RK.AcquireWire
RouteMap.ReleaseAll = RK.ReleaseWires

-- ----------------------------------------------------------------------------
-- Local Helpers (strictly token-based; zero colour literals)
-- ----------------------------------------------------------------------------
local function PrintError(ctx, err)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff%s[ForeverAlts]|r RouteMap %s error: %s",
            RK.TokenHex("danger"), tostring(ctx), tostring(err)))
    end
end

local function SetAlphaSafe(widget, a)
    if widget and widget.SetAlpha then
        widget:SetAlpha(a)
    end
end

local function TierLabel(tier)
    return (COPY.routeSources and COPY.routeSources[tier]) or tostring(tier or "-")
end

local function WarningShortLabel(code)
    return (COPY.warnings and COPY.warnings[code]) or "note"
end

local function MaterialLabel(key, fallback)
    return (COPY.materials and COPY.materials[key]) or fallback or tostring(key or "")
end

local function StreamHealthToken(stream)
    local health = (stream and stream.health) or "ok"
    if health == "error" then
        return "danger", "[X]"
    elseif health == "warn" then
        return "warn", "[!]"
    elseif health == "info" then
        return "info", "[i]"
    end
    return "ready", "[OK]"
end

local function FormatWarningSummary(stream)
    local details = stream and stream.warningDetails
    if not details or #details == 0 then
        return string.format("|cff%s[OK]|r", RK.TokenHex("ready"))
    end
    local parts = {}
    local seen = {}
    for _, wd in ipairs(details) do
        if not seen[wd.code] then
            seen[wd.code] = true
            local tok = "warn"
            local marker = "!"
            if wd.severity == "error" then
                tok = "danger"
                marker = "X"
            elseif wd.severity == "info" then
                tok = "muted"
                marker = "i"
            end
            table.insert(parts, string.format("|cff%s[%s] %s|r", RK.TokenHex(tok), marker, WarningShortLabel(wd.code)))
        end
    end
    return table.concat(parts, "  ")
end

local function BuildStreamTooltipBody(sd, isInteractive)
    if not sd then return "" end
    local lines = {
        string.format("Route: %s  |  Detail: %s", TierLabel(sd.tier), tostring(sd.reason or "-")),
    }
    if sd.claimants and #sd.claimants > 0 then
        table.insert(lines, "Also eligible:")
        for _, cl in ipairs(sd.claimants) do
            table.insert(lines, string.format("  - %s (%s): %s", cl.name, cl.source, cl.detail or ""))
        end
    end
    if sd.warningDetails and #sd.warningDetails > 0 then
        table.insert(lines, "Notes:")
        for _, wd in ipairs(sd.warningDetails) do
            table.insert(lines, "  - " .. tostring(wd.text or ""))
        end
    end
    if isInteractive then
        table.insert(lines, COPY.mail.click_to_edit_tip)
    end
    return table.concat(lines, "\n")
end

local function FormatStreamPinLine(sd)
    if not sd then return "" end
    local line = string.format("%s -> %s (%s)", MaterialLabel(sd.key, sd.label), tostring(sd.winnerName or COPY.routeSources.none), TierLabel(sd.tier))
    if sd.warningDetails and #sd.warningDetails > 0 then
        line = line .. " — " .. tostring(sd.warningDetails[1].text or "")
    end
    return line
end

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
        return string.format(COPY.consumables.plan_as_you, tostring(senderName or "?"))
    end
    return string.format(COPY.consumables.plan_as_alt, tostring(senderName or planAsKey))
end

local function ApplyCardTemplate(frame, kind, bgToken, brToken, bgAlpha, brAlpha)
    if ForeverAlts.ApplyTemplate then
        ForeverAlts:ApplyTemplate(frame, kind or "panel", {
            bgToken = bgToken,
            borderToken = brToken,
            bgAlpha = bgAlpha,
            borderAlpha = brAlpha,
        })
    end
end

local function SetFSColor(fs, tokenName)
    if fs and fs.SetTextColor then
        local r, g, b = RK.HexRGBA(tokenName, 1)
        fs:SetTextColor(r, g, b)
    end
end

-- ----------------------------------------------------------------------------
-- WP1: Extractable Mail View (renders into ANY container frame, pooled)
-- ----------------------------------------------------------------------------
local function EnsureMailState(container)
    if container._mailState then return container._mailState end

    local tokens = RK.GetTokens()
    local fontSmall = (tokens and tokens.font and tokens.font.small) or 12
    local minClick = (tokens and tokens.minClick) or 28

    local state = {
        gateNodes = {},
        destNodes = {},
        streamFanNodes = {},
        streamDestNodes = {},
        streamRows = {},
    }

    local scrollWrap, scroll, content = ForeverAlts:CreateScrollArea(container, nil, 844)
    scrollWrap:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    scrollWrap:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)
    state.scrollWrap = scrollWrap
    state.mailScroll = scroll
    state.mailContent = content

    -- Entry node
    local entryNode = CreateFrame("Frame", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
    entryNode:SetSize(240, minClick)
    entryNode:EnableMouse(true)
    local entryText = entryNode:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(entryText, fontSmall, "OUTLINE")
    entryText:SetPoint("CENTER", entryNode, "CENTER", 0, 0)
    entryNode.text = entryText
    RK.AttachDynamicTooltip(entryNode, "ANCHOR_RIGHT")
    state.entryNode = entryNode

    -- "no match" label beside first down-connector
    local noMatchLbl = content:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(noMatchLbl, fontSmall, "")
    noMatchLbl:Hide()
    state.noMatchLabel = noMatchLbl

    -- Reusable click dispatcher for assignable destination/material buttons
    local function HandleNodeClick(btnSelf)
        if state._interactive and type(state._onNodeClick) == "function" and btnSelf.assignStreamKey then
            state._onNodeClick(btnSelf, btnSelf.assignStreamKey, btnSelf.streamData)
        elseif type(state._onPinLine) == "function" and btnSelf.streamData then
            state._onPinLine(FormatStreamPinLine(btnSelf.streamData))
        end
    end

    for i = 1, 9 do
        local gn = CreateFrame("Frame", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
        gn:SetSize(240, 38)
        gn:EnableMouse(true)
        local gt = gn:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(gt, fontSmall, "OUTLINE")
        gt:SetPoint("TOPLEFT", gn, "TOPLEFT", 8, -4)
        gt:SetPoint("RIGHT", gn, "RIGHT", -8, 0)
        if gt.SetJustifyH then gt:SetJustifyH("LEFT") end
        if gt.SetWordWrap then gt:SetWordWrap(false) end
        local gs = gn:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(gs, fontSmall, "")
        gs:SetPoint("BOTTOMLEFT", gn, "BOTTOMLEFT", 8, 4)
        gs:SetPoint("RIGHT", gn, "RIGHT", -8, 0)
        if gs.SetJustifyH then gs:SetJustifyH("LEFT") end
        if gs.SetWordWrap then gs:SetWordWrap(false) end
        gn.title = gt
        gn.sub = gs
        RK.AttachDynamicTooltip(gn, "ANCHOR_RIGHT")
        state.gateNodes[i] = gn

        local dn = CreateFrame("Button", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
        dn:SetSize(280, minClick)
        dn:EnableMouse(true)
        local dt = dn:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(dt, fontSmall, "")
        dt:SetPoint("LEFT", dn, "LEFT", 8, 0)
        dt:SetPoint("RIGHT", dn, "RIGHT", -8, 0)
        if dt.SetJustifyH then dt:SetJustifyH("LEFT") end
        if dt.SetWordWrap then dt:SetWordWrap(false) end
        dn.text = dt
        dn.assignStreamKey = GATE_ASSIGN_KEYS[i]
        RK.AttachDynamicTooltip(dn, "ANCHOR_RIGHT")
        dn:SetScript("OnClick", HandleNodeClick)
        state.destNodes[i] = dn
    end

    for i = 1, #TRADE_STREAM_KEYS do
        local sKey = TRADE_STREAM_KEYS[i]

        local sn = CreateFrame("Button", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
        sn:SetSize(160, minClick)
        sn:EnableMouse(true)
        local st = sn:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(st, fontSmall, "")
        st:SetPoint("LEFT", sn, "LEFT", 8, 0)
        st:SetPoint("RIGHT", sn, "RIGHT", -34, 0)
        if st.SetJustifyH then st:SetJustifyH("LEFT") end
        if st.SetWordWrap then st:SetWordWrap(false) end
        local sm = sn:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(sm, fontSmall, "OUTLINE")
        sm:SetPoint("RIGHT", sn, "RIGHT", -6, 0)
        sn.text = st
        sn.marker = sm
        sn.assignStreamKey = sKey
        RK.AttachDynamicTooltip(sn, "ANCHOR_RIGHT")
        sn:SetScript("OnClick", HandleNodeClick)
        state.streamFanNodes[i] = sn

        local sd = CreateFrame("Button", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
        sd:SetSize(280, minClick)
        sd:EnableMouse(true)
        local sdt = sd:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(sdt, fontSmall, "")
        sdt:SetPoint("LEFT", sd, "LEFT", 8, 0)
        sdt:SetPoint("RIGHT", sd, "RIGHT", -8, 0)
        if sdt.SetJustifyH then sdt:SetJustifyH("LEFT") end
        if sdt.SetWordWrap then sdt:SetWordWrap(false) end
        sd.text = sdt
        sd.assignStreamKey = sKey
        RK.AttachDynamicTooltip(sd, "ANCHOR_RIGHT")
        sd:SetScript("OnClick", HandleNodeClick)
        state.streamDestNodes[i] = sd
    end

    local legend = content:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(legend, fontSmall, "")
    legend:SetSize(820, 20)
    if legend.SetJustifyH then legend:SetJustifyH("LEFT") end
    if legend.SetWordWrap then legend:SetWordWrap(true) end
    state.mailLegend = legend

    local bankMissing = content:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(bankMissing, fontSmall, "")
    bankMissing:SetSize(820, 20)
    if bankMissing.SetJustifyH then bankMissing:SetJustifyH("LEFT") end
    state.bankMissingLabel = bankMissing

    local streamTitle = content:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(streamTitle, fontSmall, "OUTLINE")
    streamTitle:SetText(COPY.mail.details_title)
    streamTitle:Hide()
    state.streamTitle = streamTitle

    local colHdr = content:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(colHdr, fontSmall, "")
    colHdr:SetText(string.format("%s          %s                %s               %s             %s",
        COPY.mail.col_material, COPY.mail.col_dest, COPY.mail.col_source, COPY.mail.col_others, COPY.mail.col_notes))
    colHdr:Hide()
    state.streamColHdr = colHdr

    for i = 1, MAX_STREAM_ROWS do
        local rf = CreateFrame("Frame", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
        rf:SetHeight(minClick)
        rf:EnableMouse(true)

        local c1 = rf:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(c1, fontSmall, "")
        c1:SetPoint("LEFT", rf, "LEFT", 8, 0)
        c1:SetSize(110, 18)
        if c1.SetJustifyH then c1:SetJustifyH("LEFT") end

        local c2 = rf:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(c2, fontSmall, "")
        c2:SetPoint("LEFT", rf, "LEFT", 124, 0)
        c2:SetSize(116, 18)
        if c2.SetJustifyH then c2:SetJustifyH("LEFT") end

        local c3 = rf:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(c3, fontSmall, "")
        c3:SetPoint("LEFT", rf, "LEFT", 246, 0)
        c3:SetSize(116, 18)
        if c3.SetJustifyH then c3:SetJustifyH("LEFT") end

        local c4 = rf:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(c4, fontSmall, "")
        c4:SetPoint("LEFT", rf, "LEFT", 368, 0)
        c4:SetSize(160, 18)
        if c4.SetJustifyH then c4:SetJustifyH("LEFT") end

        local c5 = rf:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(c5, fontSmall, "")
        c5:SetPoint("LEFT", rf, "LEFT", 534, 0)
        c5:SetPoint("RIGHT", rf, "RIGHT", -8, 0)
        if c5.SetJustifyH then c5:SetJustifyH("LEFT") end

        rf.colStream = c1
        rf.colDest = c2
        rf.colWhy = c3
        rf.colOthers = c4
        rf.colWarn = c5

        RK.AttachDynamicTooltip(rf, "ANCHOR_RIGHT")
        rf:Hide()
        state.streamRows[i] = rf
    end

    container._mailState = state
    return state
end

function RouteMap.RenderMail(container, opts)
    if not container then return nil end
    local o = opts or {}
    local state = EnsureMailState(container)
    local mc = state.mailContent

    state._interactive = (o.interactive == true)
    state._onNodeClick = o.onNodeClick
    state._onPinLine = o.onPinLine

    if o.topOffset then
        state.scrollWrap:ClearAllPoints()
        state.scrollWrap:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -o.topOffset)
        state.scrollWrap:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)
    else
        state.scrollWrap:ClearAllPoints()
        state.scrollWrap:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
        state.scrollWrap:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)
    end

    RK.ReleaseWires(mc)

    local model = ForeverAlts.GetRouteMapMail and ForeverAlts:GetRouteMapMail() or { gates = {}, streams = {}, warnings = {}, streamsByKey = {} }
    local bagFlow = ForeverAlts.GetRouteMapBagFlow and ForeverAlts:GetRouteMapBagFlow() or {}
    local gates = model.gates or {}
    local streamsByKey = model.streamsByKey or {}

    local tokens = RK.GetTokens()
    local minClick = (tokens and tokens.minClick) or 28
    local compact = (o.compact == true)

    local availW = tonumber(o.width) or (container.GetWidth and container:GetWidth()) or 880
    if availW < 780 then availW = 880 end
    local contentW = availW - 20
    if mc.SetWidth then mc:SetWidth(contentW) end

    local gateX = 8
    local gateW = math.min(380, math.max(230, math.floor(contentW * 0.32)))
    local gap1 = math.max(40, math.floor(contentW * 0.05))
    local streamX = gateX + gateW + gap1
    local streamW = math.min(200, math.max(150, math.floor(contentW * 0.19)))
    local gap2 = math.max(36, math.floor(contentW * 0.045))
    local destX = streamX + streamW + gap2
    local destW = math.max(240, contentW - destX - 12)

    local gateH = compact and 34 or 38
    local gateGap = compact and 5 or 6
    local streamH = minClick
    local streamGap = 4

    local mutedR, mutedG, mutedB = RK.HexRGBA("muted", 1)
    local hlR, hlG, hlB = RK.HexRGBA("highlight", 1)
    local brandR, brandG, brandB = RK.HexRGBA("brand", 1)
    local dangerR, dangerG, dangerB = RK.HexRGBA("danger", 1)

    local hGate = o.highlightedGateId
    local hStream = o.highlightedStreamKey
    local hasTrace = (hGate ~= nil)
    local matchIdx = nil
    if hasTrace then
        for i, g in ipairs(gates) do
            if g.id == hGate then
                matchIdx = i
                break
            end
        end
    end

    local totalBagItems = 0
    for _, bf in pairs(bagFlow) do
        totalBagItems = totalBagItems + (tonumber(bf.count) or 0)
    end

    -- Entry node
    local entryY = 4
    local entryH = minClick
    state.entryNode:ClearAllPoints()
    state.entryNode:SetPoint("TOPLEFT", mc, "TOPLEFT", gateX, -entryY)
    state.entryNode:SetSize(gateW, entryH)
    ApplyCardTemplate(state.entryNode, hasTrace and "rowActive" or "panel", "panel", hasTrace and "highlight" or "line", 0.95, 0.95)
    state.entryNode.text:SetText(string.format(COPY.mail.entry_label, totalBagItems))
    SetFSColor(state.entryNode.text, "text")
    local entryLines = { "Items enter at step 1 and stop at the first match." }
    for _, g in ipairs(gates) do
        local info = bagFlow[g.id]
        if info and (info.count or 0) > 0 then
            table.insert(entryLines, string.format("- %s: %d items (%d stacks)", g.label, info.count or 0, info.stacks or 0))
        end
    end
    if #entryLines == 1 then
        table.insert(entryLines, "No routable items currently scanned in bags 0-4.")
    end
    state.entryNode:SetTooltip(string.format("Bag Scan Summary (%d items)", totalBagItems), table.concat(entryLines, "\n"), nil)
    SetAlphaSafe(state.entryNode, 1.0)
    state.entryNode:Show()

    local gate1Y = entryY + entryH + 10
    local wEntry = RK.AcquireWire(mc)
    wEntry:Place(gateX + 18, entryY + entryH, gateX + 18, gate1Y, {
        thickness = hasTrace and 3 or 2,
        r = hasTrace and hlR or mutedR,
        g = hasTrace and hlG or mutedG,
        b = hasTrace and hlB or mutedB,
        a = 0.90,
        portStart = false,
        portEnd = true,
    })

    local gateY = {}
    local curY = gate1Y
    for i = 1, 9 do
        gateY[i] = curY
        if i == 6 then
            local fanH = #TRADE_STREAM_KEYS * streamH + (#TRADE_STREAM_KEYS - 1) * streamGap
            curY = curY + fanH + 8
        else
            curY = curY + gateH + gateGap + ((i == 1) and 10 or 0)
        end
    end

    for i = 1, 9 do
        local g = gates[i]
        local node = state.gateNodes[i]
        local dnode = state.destNodes[i]
        if g and node and dnode then
            local y = gateY[i]
            local isPathGate = (matchIdx ~= nil and i <= matchIdx)
            local isMatchGate = (matchIdx ~= nil and i == matchIdx)
            local nodeAlpha = (not hasTrace or isPathGate) and 1.0 or DIM_ALPHA

            node:ClearAllPoints()
            node:SetPoint("TOPLEFT", mc, "TOPLEFT", gateX, -y)
            node:SetSize(gateW, gateH)
            ApplyCardTemplate(node, isPathGate and "rowActive" or "panel", "panel", isPathGate and "highlight" or "line", 0.95, isPathGate and 1 or 0.85)
            local flowInfo = bagFlow[g.id]
            local countStr = (flowInfo and flowInfo.count and flowInfo.count > 0)
                and string.format(" |cff%s(%d)|r", RK.TokenHex("info"), flowInfo.count)
                or ""
            node.title:SetText(string.format("%d. %s%s", i, g.label, countStr))
            SetFSColor(node.title, isPathGate and "highlight" or "text")
            node.sub:SetText(g.desc or "")
            SetFSColor(node.sub, "muted")
            local prevLbl = (i > 1 and gates[i - 1]) and gates[i - 1].label or "Item in your bags"
            local nextLbl = (i < 9 and gates[i + 1]) and gates[i + 1].label or "Done"
            node:SetTooltip(
                string.format("%d. %s", i, g.label or ""),
                g.desc or "",
                string.format("Step %d of 9  ·  After: %s  ·  Before: %s", i, prevLbl, nextLbl)
            )
            SetAlphaSafe(node, nodeAlpha)
            node:Show()

            if i < 9 then
                local isDownPath = (matchIdx ~= nil and i < matchIdx)
                local nextY = gateY[i + 1]
                local wDown = RK.AcquireWire(mc)
                wDown:Place(gateX + 18, y + gateH, gateX + 18, nextY, {
                    thickness = isDownPath and 3 or 2,
                    r = isDownPath and hlR or mutedR,
                    g = isDownPath and hlG or mutedG,
                    b = isDownPath and hlB or mutedB,
                    a = isDownPath and 0.95 or ((hasTrace and 0.35) or 0.75),
                    portStart = false,
                    portEnd = true,
                })
                if i == 1 then
                    state.noMatchLabel:ClearAllPoints()
                    state.noMatchLabel:SetPoint("TOPLEFT", mc, "TOPLEFT", gateX + 26, -(y + gateH + 1))
                    state.noMatchLabel:SetText(COPY.mail.no_match)
                    SetFSColor(state.noMatchLabel, "muted")
                    SetAlphaSafe(state.noMatchLabel, hasTrace and 0.45 or 0.85)
                    state.noMatchLabel:Show()
                end
            end

            if i == 6 then
                dnode:Hide()
                local g6RightY = y + gateH * 0.5
                for si, sKey in ipairs(TRADE_STREAM_KEYS) do
                    local st = streamsByKey[sKey]
                    local snode = state.streamFanNodes[si]
                    local sdnode = state.streamDestNodes[si]
                    if snode and sdnode then
                        local sy = y + (si - 1) * (streamH + streamGap)
                        local sCenterY = sy + streamH * 0.5
                        local tokName, marker = StreamHealthToken(st)
                        local sr, sg, sb = RK.HexRGBA(tokName, 1)
                        local isMatchStream = (isMatchGate and hStream == sKey)
                        local sAlpha = (not hasTrace or isMatchStream) and 1.0 or DIM_ALPHA

                        local wireR = isMatchStream and hlR or sr
                        local wireG = isMatchStream and hlG or sg
                        local wireB = isMatchStream and hlB or sb
                        local wElbow = RK.AcquireWire(mc)
                        wElbow:Place(gateX + gateW, g6RightY, streamX, sCenterY, {
                            thickness = isMatchStream and 3 or 2,
                            r = wireR, g = wireG, b = wireB,
                            a = isMatchStream and 1.0 or ((hasTrace and 0.35) or 0.85),
                            lane = TRADE_STREAM_LANES[si] or 0.5,
                        })

                        snode:ClearAllPoints()
                        snode:SetPoint("TOPLEFT", mc, "TOPLEFT", streamX, -sy)
                        snode:SetSize(streamW, streamH)
                        ApplyCardTemplate(snode, isMatchStream and "rowActive" or "raised", tokName, isMatchStream and "highlight" or tokName, 0.14, isMatchStream and 1 or 0.90)
                        snode.text:SetText(MaterialLabel(sKey, st and st.label))
                        SetFSColor(snode.text, "text")
                        snode.marker:SetText(string.format("|cff%s%s|r", RK.TokenHex(tokName), marker))
                        snode.marker:Show()
                        snode.streamData = st
                        snode.assignStreamKey = sKey
                        snode:SetTooltip(
                            MaterialLabel(sKey, st and st.label) .. " -> " .. tostring(st and st.winnerName or COPY.routeSources.none),
                            BuildStreamTooltipBody(st, state._interactive),
                            nil
                        )
                        SetAlphaSafe(snode, sAlpha)
                        snode:Show()

                        sdnode:ClearAllPoints()
                        sdnode:SetPoint("TOPLEFT", mc, "TOPLEFT", destX, -sy)
                        sdnode:SetSize(destW, streamH)
                        if st and st.winner and st.tier ~= "overflow" then
                            local _, _, _, hex = RK.ClassColor(st.classFile)
                            local badgeTok = st.isSelf and "ready" or "muted"
                            local badgeTxt = st.isSelf and (st.reason or "You — stays in bags") or TierLabel(st.tier)
                            sdnode.text:SetText(string.format("|cff%s%s|r  |cff%s(%s)|r",
                                hex, st.winnerName or "Unknown", RK.TokenHex(badgeTok), badgeTxt))
                            ApplyCardTemplate(sdnode, isMatchStream and "rowActive" or "raised", "info", isMatchStream and "highlight" or tokName, 0.14, isMatchStream and 1 or 0.85)
                        elseif st and st.winner and st.tier == "overflow" then
                            sdnode.text:SetText(string.format("|cff%s%s|r  |cff%s(%s)|r",
                                RK.TokenHex("danger"), st.winnerName or "Unknown", RK.TokenHex("muted"), COPY.routeSources.overflow))
                            ApplyCardTemplate(sdnode, "panel", "panel", "danger", 0.92, 0.95)
                        else
                            sdnode.text:SetText(string.format("|cff%s%s|r", RK.TokenHex("danger"), COPY.routeSources.none))
                            ApplyCardTemplate(sdnode, "panel", "panel", "danger", 0.92, 0.95)
                        end
                        sdnode.streamData = st
                        sdnode.assignStreamKey = sKey
                        sdnode:SetTooltip(
                            MaterialLabel(sKey, st and st.label) .. " -> " .. tostring(st and st.winnerName or COPY.routeSources.none),
                            BuildStreamTooltipBody(st, state._interactive),
                            nil
                        )
                        SetAlphaSafe(sdnode, sAlpha)
                        sdnode:Show()

                        local wDest = RK.AcquireWire(mc)
                        wDest:Place(streamX + streamW, sCenterY, destX, sCenterY, {
                            thickness = isMatchStream and 3 or 2,
                            r = wireR, g = wireG, b = wireB,
                            a = isMatchStream and 1.0 or ((hasTrace and 0.35) or 0.90),
                        })
                    end
                end
            else
                local dAlpha = (not hasTrace or isMatchGate) and 1.0 or DIM_ALPHA
                dnode:ClearAllPoints()
                dnode:SetPoint("TOPLEFT", mc, "TOPLEFT", destX, -y)
                dnode:SetSize(destW, gateH)

                local wireR, wireG, wireB = mutedR, mutedG, mutedB
                local bgTok, brTok, bgA
                local sdRef = (i == 7 and streamsByKey["boe"]) or (i == 8 and streamsByKey["lockbox"]) or nil
                local tipLines = { g.desc or "" }

                if g.kind == "engine" then
                    bgTok, brTok, bgA = "raised", "brand", 0.85
                    wireR, wireG, wireB = brandR, brandG, brandB
                    dnode.text:SetText(g.destLabel or "")
                    SetFSColor(dnode.text, "brand")
                elseif g.kind == "keep" then
                    bgTok, brTok, bgA = "panel", "line", 0.72
                    dnode.text:SetText(g.destLabel or "Stays in bags")
                    SetFSColor(dnode.text, "muted")
                elseif g.kind == "dynamic" then
                    bgTok, brTok, bgA = "raised", "info", 0.16
                    wireR, wireG, wireB = RK.HexRGBA("info", 1)
                    dnode.text:SetText(g.destLabel or "")
                    SetFSColor(dnode.text, "text")
                elseif g.destChar then
                    bgTok, brTok, bgA = "info", "info", 0.14
                    wireR, wireG, wireB = RK.ClassColor(g.destChar.classFile)
                    local _, _, _, hex = RK.ClassColor(g.destChar.classFile)
                    local reasonSuffix = g.reason and ("  |cff" .. RK.TokenHex("muted") .. "(" .. g.reason .. ")|r") or ""
                    dnode.text:SetText(string.format("|cff%s%s|r%s", hex, g.destLabel or g.destChar.name or "Unknown", reasonSuffix))
                else
                    bgTok, brTok, bgA = "panel", "danger", 0.92
                    wireR, wireG, wireB = dangerR, dangerG, dangerB
                    local missingMsg = (g.kind == "overflow") and "No bank alt configured" or "No alt: falls to bank alt"
                    dnode.text:SetText(string.format("|cff%s%s|r", RK.TokenHex("danger"), missingMsg))
                    if i == 9 then
                        table.insert(tipLines, COPY.mail.bank_missing)
                    end
                end

                if isMatchGate then
                    brTok = "highlight"
                    wireR, wireG, wireB = hlR, hlG, hlB
                end

                if flowInfo and (flowInfo.count or 0) > 0 then
                    table.insert(tipLines, string.format("In bags: %d items (%d stacks)", flowInfo.count or 0, flowInfo.stacks or 0))
                    for dName, dQty in pairs(flowInfo.dests or {}) do
                        table.insert(tipLines, string.format("  - %s: %d", dName, dQty))
                    end
                end

                dnode.streamData = sdRef
                dnode.assignStreamKey = GATE_ASSIGN_KEYS[i]
                if sdRef then
                    dnode:SetTooltip(
                        MaterialLabel(sdRef.key, sdRef.label) .. " -> " .. tostring(sdRef.winnerName or COPY.routeSources.none),
                        BuildStreamTooltipBody(sdRef, state._interactive),
                        nil
                    )
                else
                    local note = (state._interactive and dnode.assignStreamKey) and COPY.mail.click_to_edit_tip or nil
                    dnode:SetTooltip(g.label or "", table.concat(tipLines, "\n"), note)
                end

                ApplyCardTemplate(dnode, isMatchGate and "rowActive" or "panel", bgTok, brTok, bgA, isMatchGate and 1 or 0.90)
                SetAlphaSafe(dnode, dAlpha)
                dnode:Show()

                local wRight = RK.AcquireWire(mc)
                wRight:Place(gateX + gateW, y + gateH * 0.5, destX, y + gateH * 0.5, {
                    thickness = isMatchGate and 3 or 2,
                    r = wireR, g = wireG, b = wireB,
                    a = isMatchGate and 1.0 or ((hasTrace and 0.35) or 0.90),
                })
            end
        elseif node and dnode then
            node:Hide()
            dnode:Hide()
        end
    end

    local legendY = gateY[9] + gateH + 10
    state.mailLegend:ClearAllPoints()
    state.mailLegend:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -legendY)
    state.mailLegend:SetWidth(contentW - 16)
    state.mailLegend:SetText(COPY.mail.legend)
    SetFSColor(state.mailLegend, "muted")
    state.mailLegend:Show()

    local bottomY = legendY + 28
    local bankMissingText = nil
    for _, w in ipairs(model.warnings or {}) do
        if w.code == "BANK_MISSING" then
            bankMissingText = COPY.mail.bank_missing
            break
        end
    end
    if bankMissingText then
        state.bankMissingLabel:ClearAllPoints()
        state.bankMissingLabel:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -(bottomY + 2))
        state.bankMissingLabel:SetWidth(contentW - 16)
        state.bankMissingLabel:SetText(string.format("|cff%s[X] %s|r", RK.TokenHex("danger"), bankMissingText))
        state.bankMissingLabel:Show()
        bottomY = bottomY + 22
    else
        state.bankMissingLabel:Hide()
    end

    if o.showDetails then
        local tblHdrY = bottomY + 10
        state.streamTitle:ClearAllPoints()
        state.streamTitle:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -tblHdrY)
        SetFSColor(state.streamTitle, "brand")
        state.streamTitle:Show()

        local colHdrY = tblHdrY + 20
        state.streamColHdr:ClearAllPoints()
        state.streamColHdr:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -colHdrY)
        SetFSColor(state.streamColHdr, "muted")
        state.streamColHdr:Show()

        local rowY = colHdrY + 20
        local rowH = minClick
        local streams = model.streams or {}
        for i = 1, MAX_STREAM_ROWS do
            local s = streams[i]
            local rFrame = state.streamRows[i]
            if s and rFrame then
                rFrame:ClearAllPoints()
                rFrame:SetPoint("TOPLEFT", mc, "TOPLEFT", 8, -rowY)
                rFrame:SetSize(contentW - 16, rowH)
                ApplyCardTemplate(rFrame, "row", (i % 2 == 1) and "panel" or "raised", "line", 0.65, 0.40)

                rFrame.colStream:SetText(MaterialLabel(s.key, s.label))
                SetFSColor(rFrame.colStream, "text")
                if s.winner then
                    local _, _, _, hex = RK.ClassColor(s.classFile)
                    rFrame.colDest:SetText(string.format("|cff%s%s|r", hex, s.winnerName or "Unknown"))
                else
                    rFrame.colDest:SetText(string.format("|cff%s%s|r", RK.TokenHex("danger"), COPY.routeSources.none))
                end
                rFrame.colWhy:SetText(TierLabel(s.tier))
                SetFSColor(rFrame.colWhy, "muted")

                local otherNames = {}
                for _, cl in ipairs(s.claimants or {}) do
                    table.insert(otherNames, cl.name)
                end
                rFrame.colOthers:SetText(#otherNames > 0 and table.concat(otherNames, ", ") or "-")
                SetFSColor(rFrame.colOthers, "muted")

                rFrame.colWarn:SetText(FormatWarningSummary(s))
                rFrame:SetTooltip(
                    MaterialLabel(s.key, s.label) .. " -> " .. tostring(s.winnerName or COPY.routeSources.none),
                    BuildStreamTooltipBody(s, false),
                    nil
                )
                rFrame:Show()
                rowY = rowY + rowH + 3
            elseif rFrame then
                rFrame:Hide()
            end
        end
        bottomY = rowY + 12
    else
        state.streamTitle:Hide()
        state.streamColHdr:Hide()
        for i = 1, MAX_STREAM_ROWS do
            if state.streamRows[i] then
                state.streamRows[i]:Hide()
            end
        end
        if state.mailScroll and state.mailScroll.SetVerticalScroll then
            state.mailScroll:SetVerticalScroll(0)
        end
    end

    mc:SetHeight(math.max(544, bottomY))
    if state.mailScroll and state.mailScroll.UpdateScrollChildRect then
        state.mailScroll:UpdateScrollChildRect()
    end

    return state
end

-- ----------------------------------------------------------------------------
-- Consumables View Rendering (Standalone Window)
-- ----------------------------------------------------------------------------
local function FormatShortfallsColored(shortfalls)
    if not shortfalls or #shortfalls == 0 then
        return string.format("|cff%s%s|r", RK.TokenHex("ready"), COPY.consumables.stocked)
    end
    local parts = {}
    for i = 1, math.min(3, #shortfalls) do
        local sf = shortfalls[i]
        local have = tonumber(sf.have) or 0
        local target = tonumber(sf.target) or 1
        local tok = "muted"
        if have <= 0 then
            tok = "danger"
        elseif (have / target) < 0.5 then
            tok = "warn"
        end
        table.insert(parts, string.format("|cff%s%s %d/%d|r", RK.TokenHex(tok), sf.short, have, target))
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
    return COPY.consumables.legend_incoming .. ": " .. table.concat(parts, ", ")
end

local function FormatSourceResult(res)
    if res == false then
        return string.format("|cff%s%s|r", RK.TokenHex("muted"), COPY.consumables.no_source)
    end
    local best = res.best or res
    local text = string.format("|cff%s" .. COPY.consumables.best_source_fmt .. "|r",
        RK.TokenHex("info"),
        tostring(best.senderName or "?"),
        tonumber(best.totalQty) or 0)
    if res.others and #res.others > 0 then
        local otherParts = {}
        for _, o in ipairs(res.others) do
            table.insert(otherParts, string.format("%s (%d)", tostring(o.senderName or "?"), tonumber(o.totalQty) or 0))
        end
        text = text .. string.format("|cff%s" .. COPY.consumables.also_source_fmt .. "|r",
            RK.TokenHex("muted"), table.concat(otherParts, ", "))
    end
    return text
end

local function RenderConsumablesView(f)
    local model = ForeverAlts.GetConsumablesActModel and ForeverAlts:GetConsumablesActModel({
        planAsKey = planAsKey,
        categoryId = activeCategoryId,
    }) or { rows = {}, waitingAlts = {}, flows = {}, bankFlows = {}, bankSale = { totalQty = 0 }, totals = { toAlts = 0, toBank = 0, waiting = 0 } }

    lastModelSenderKey = model.senderKey

    local cats = ForeverAlts.CONSUMABLE_CATEGORIES or {}
    for i, btn in ipairs(f.catButtons) do
        local c = cats[i]
        if c then
            btn:SetLabel(CAT_BUTTON_LABELS[c.id] or c.label)
            btn.catId = c.id
            btn:SetVariant((c.id == activeCategoryId) and "active" or "secondary")
            btn:Show()
        else
            btn:Hide()
        end
    end

    f.planAsBtn:SetLabel(GetPlanAsLabel(model.senderName))
    f.planAsBtn:SetVariant((planAsKey ~= nil) and "active" or "secondary")

    local sr = model.senderRow
    local youStr = "You: " .. tostring(model.senderName or "?")
    if sr then
        youStr = string.format("You (%s Lv%d): %s", sr.name, sr.level, FormatShortfallsColored(sr.shortfalls))
    end
    local totals = model.totals or {}
    f.consSummary:SetText(string.format(
        "%s   |   |cff%s%s: %d|r   |cff%s%s: %d|r   |cff%s%s: %d|r%s",
        youStr,
        RK.TokenHex("info"), COPY.buckets.INCOMING, totals.toAlts or 0,
        RK.TokenHex("muted"), "Bank sale", totals.toBank or 0,
        RK.TokenHex("warn"), COPY.buckets.WAITING, totals.waiting or 0,
        (model.enabled == false) and ("   |cff" .. RK.TokenHex("danger") .. "[PAUSED]|r") or ""
    ))

    local rows = model.rows or {}
    if focusedAltKey ~= nil and #rows > MAX_ACT_ROWS then
        local focusIdx = nil
        for idx, r in ipairs(rows) do
            if r.altKey == focusedAltKey or r.name == focusedAltKey then
                focusIdx = idx
                break
            end
        end
        if focusIdx and focusIdx > MAX_ACT_ROWS then
            local promoted = {}
            for idx = 1, MAX_ACT_ROWS - 1 do promoted[idx] = rows[idx] end
            promoted[MAX_ACT_ROWS] = rows[focusIdx]
            for idx = MAX_ACT_ROWS, #rows do
                if idx ~= focusIdx then promoted[#promoted + 1] = rows[idx] end
            end
            rows = promoted
        end
    end
    local shownRows = math.min(MAX_ACT_ROWS, #rows)
    for i = 1, MAX_ACT_ROWS do
        local row = rows[i]
        local rf = f.actRows[i]
        if row and rf then
            local isFocused = (focusedAltKey ~= nil and (row.altKey == focusedAltKey or row.name == focusedAltKey))
            ApplyCardTemplate(rf, isFocused and "rowActive" or "row",
                isFocused and "raised" or ((i % 2 == 1) and "panel" or "raised"),
                isFocused and "brand" or "line", 0.85, isFocused and 1.0 or 0.45)

            local _, _, _, hex = RK.ClassColor(row.classFile)
            rf.line1:SetText(string.format("#%d  |cff%s%s|r  Lv%d  |  %s",
                row.priority or i, hex, row.name, row.level or 1, FormatShortfallsColored(row.shortfalls)))

            local foundSrc = lastSourceResults[row.altKey .. ":" .. tostring(activeCategoryId) .. ":" .. tostring(lastModelSenderKey or "")]
            local detailParts = {}
            local incText = FormatIncoming(row.incoming)
            if incText then
                table.insert(detailParts, string.format("|cff%s%s|r", RK.TokenHex("info"), incText))
            end
            if foundSrc ~= nil then
                table.insert(detailParts, FormatSourceResult(foundSrc))
            elseif row.waiting and #row.waiting > 0 then
                table.insert(detailParts, string.format("|cff%s" .. COPY.consumables.waiting_fmt .. "|r",
                    RK.TokenHex("warn"), tostring(row.waiting[1].cause or "")))
            end
            rf.line2:SetText(table.concat(detailParts, "  "))

            local tipLines = {}
            if row.incoming then
                for _, inc in ipairs(row.incoming) do
                    table.insert(tipLines, string.format("Incoming: %d %s", inc.qty, inc.short))
                end
            end
            if row.waiting then
                for _, w in ipairs(row.waiting) do
                    table.insert(tipLines, string.format("Waiting (%s): %s", w.short, w.cause or ""))
                end
            end
            rf:SetTooltip(string.format("#%d %s (Lv %d)", row.priority or i, row.name, row.level or 1), table.concat(tipLines, "\n"), COPY.consumables.priority_tip)

            if row.waiting and #row.waiting > 0 then
                rf.findBtn.altKey = row.altKey
                rf.findBtn:SetVariant("ghost")
                rf.findBtn:Show()
            else
                rf.findBtn.altKey = nil
                rf.findBtn:Hide()
            end
            rf:Show()
        elseif rf then
            rf.findBtn.altKey = nil
            rf:Hide()
        end
    end

    if #rows == 0 then
        f.actEmptyLabel:SetText(COPY.consumables.empty_act)
        SetFSColor(f.actEmptyLabel, "ready")
        f.actEmptyLabel:Show()
    else
        f.actEmptyLabel:Hide()
    end

    if #rows > shownRows then
        f.actMoreLabel:SetText(string.format(COPY.consumables.more_fmt, #rows - shownRows))
        SetFSColor(f.actMoreLabel, "muted")
        f.actMoreLabel:Show()
    else
        f.actMoreLabel:Hide()
    end

    -- Flow diagram
    local canvas = f.flowCanvas
    RK.ReleaseWires(canvas)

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
            table.insert(famNodes, { id = fl.famId, label = fl.famShort })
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
    local nodeW = 152
    local nodeH = 26
    local nodeGap = 4
    local rightX = 290
    local startY = 28

    local mutedR, mutedG, mutedB = RK.HexRGBA("muted", 1)
    local infoR, infoG, infoB = RK.HexRGBA("info", 1)
    local brR, brG, brB, brA = RK.HexRGBA("line", 0.90)

    for i = 1, MAX_FLOW_NODES do
        local fn = famNodes[i]
        local widget = f.flowFamNodes[i]
        if fn and widget then
            local y = startY + (i - 1) * (nodeH + nodeGap)
            widget:ClearAllPoints()
            widget:SetPoint("TOPLEFT", canvas, "TOPLEFT", leftX, -y)
            widget:SetSize(nodeW, nodeH)
            ApplyCardTemplate(widget, "raised", "panel", "info", 0.92, 0.85)
            widget.text:SetText(string.format("%s (%d)", fn.label, famTotals[fn.id] or 0))
            SetFSColor(widget.text, "text")
            local destParts = {}
            for _, cw in ipairs(combinedWires) do
                if cw.flow.famId == fn.id then
                    local dn = cw.isBank and "Bank sale" or (cw.flow.destName or "?")
                    table.insert(destParts, string.format("- %s: %d", dn, cw.flow.qty or 0))
                end
            end
            widget:SetTooltip(string.format("%s (%d total)", fn.label, famTotals[fn.id] or 0),
                (#destParts > 0) and table.concat(destParts, "\n") or "No outbound items.", nil)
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
            local isFocused = (focusedAltKey ~= nil and (an.key == focusedAltKey or an.name == focusedAltKey))
            local cr, cg, cb = RK.ClassColor(an.classFile)
            ApplyCardTemplate(widget, isFocused and "rowActive" or "raised", "panel", isFocused and "brand" or "line", 0.92, 0.95)
            if not isFocused and widget.SetBackdropBorderColor then
                widget:SetBackdropBorderColor(cr, cg, cb, 0.90)
            end
            widget.text:SetText(string.format("#%d %s", an.priority, an.name))
            if widget.text.SetTextColor then widget.text:SetTextColor(cr, cg, cb) end
            local incLines = {}
            for _, fl in ipairs(flows) do
                if fl.destKey == an.key then
                    table.insert(incLines, string.format("- %dx %s", fl.qty or 0, fl.famShort or "?"))
                end
            end
            widget:SetTooltip(string.format("#%d %s", an.priority, an.name), table.concat(incLines, "\n"), COPY.consumables.priority_tip)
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
        ApplyCardTemplate(f.flowBankNode, "panel", "panel", "muted", 0.88, 0.85)
        f.flowBankNode.text:SetText(string.format(COPY.consumables.bank_sale_fmt, bankSaleQty))
        SetFSColor(f.flowBankNode.text, "muted")
        local bLines = {}
        for _, bf in ipairs(bankFlows) do
            for _, rk in ipairs(bf.ranks or {}) do
                table.insert(bLines, string.format("- %dx %s", rk.qty or 0, rk.name or rk.short or "?"))
            end
        end
        f.flowBankNode:SetTooltip("Bank Sale -> " .. tostring((model.bankSale and model.bankSale.destName) or "Bank Alt"),
            (#bLines > 0) and table.concat(bLines, "\n") or "Outgrown surplus queued for vendor/AH sale.", nil)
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
                local wire = RK.AcquireWire(canvas)
                wire:Place(leftX + nodeW, y1, rightX, y2, {
                    thickness = thickness,
                    r = cw.isBank and mutedR or infoR,
                    g = cw.isBank and mutedG or infoG,
                    b = cw.isBank and mutedB or infoB,
                    a = 0.88,
                    lane = lane,
                })
                activeWireCount = activeWireCount + 1

                local lx = (wire.midX or ((leftX + nodeW + rightX) * 0.5)) - 15
                local ly = (wire.midY or ((y1 + y2) * 0.5)) - 9
                lblFrame:ClearAllPoints()
                lblFrame:SetPoint("TOPLEFT", canvas, "TOPLEFT", lx, -ly)
                lblFrame:SetSize(30, 18)
                ApplyCardTemplate(lblFrame, "raised", "panel", cw.isBank and "muted" or "info", 0.96, 0.90)
                lblFrame.text:SetText(tostring(fl.qty or 0))
                SetFSColor(lblFrame.text, "text")
                local destLabel = cw.isBank and ("Bank sale" .. (model.bankSale.destName and (" (" .. model.bankSale.destName .. ")") or "")) or (fl.destName or "?")
                local rkLines = {}
                for _, rk in ipairs(fl.ranks or {}) do
                    table.insert(rkLines, string.format("%dx %s", rk.qty or 0, rk.name or rk.short or "?"))
                end
                lblFrame:SetTooltip(string.format("%s -> %s (%d)", fl.famShort or "?", destLabel, fl.qty or 0),
                    table.concat(rkLines, "\n"), nil)
                lblFrame:Show()
            else
                lblFrame:Hide()
            end
        elseif lblFrame then
            lblFrame:Hide()
        end
    end

    if activeWireCount == 0 then
        f.flowEmptyLabel:SetText(COPY.consumables.flow_empty)
        SetFSColor(f.flowEmptyLabel, "muted")
        f.flowEmptyLabel:Show()
    else
        f.flowEmptyLabel:Hide()
    end

    local totalWires = #flows + (hasBankSale and #bankFlows or 0)
    if totalWires > MAX_FLOW_WIRES then
        f.flowMoreLabel:SetText(string.format(COPY.consumables.flow_more_fmt, totalWires - MAX_FLOW_WIRES))
        SetFSColor(f.flowMoreLabel, "muted")
        f.flowMoreLabel:Show()
    else
        f.flowMoreLabel:Hide()
    end

    local divY = 368
    RK.PlaceRect(f.flowDivider, canvas, 8, divY, 434, 1, brR, brG, brB, brA)
    f.flowWaitHdr:ClearAllPoints()
    f.flowWaitHdr:SetPoint("TOPLEFT", canvas, "TOPLEFT", 8, -(divY + 6))
    f.flowWaitHdr:SetText(COPY.consumables.waiting_title)
    SetFSColor(f.flowWaitHdr, "warn")

    local waitingAlts = model.waitingAlts or {}
    local shownWait = math.min(MAX_WAITING_NODES, #waitingAlts)
    for i = 1, MAX_WAITING_NODES do
        local wr = waitingAlts[i]
        local wn = f.flowWaitNodes[i]
        if wr and wn then
            local col = (i - 1) % 2
            local rIdx = math.floor((i - 1) / 2)
            local wx = 8 + col * 219
            local wy = divY + 24 + rIdx * 28
            wn:ClearAllPoints()
            wn:SetPoint("TOPLEFT", canvas, "TOPLEFT", wx, -wy)
            wn:SetSize(212, 24)
            local isFocused = (focusedAltKey ~= nil and (wr.altKey == focusedAltKey or wr.name == focusedAltKey))
            ApplyCardTemplate(wn, isFocused and "rowActive" or "row", "panel", isFocused and "brand" or "warn", 0.85, 0.80)
            local _, _, _, hex = RK.ClassColor(wr.classFile)
            wn.text:SetText(string.format("|cff%s[!]|r  |cff%s#%d %s|r", RK.TokenHex("warn"), hex, wr.priority or i, wr.name))
            local wLines = {}
            for _, item in ipairs(wr.waiting or {}) do
                table.insert(wLines, string.format("%s: %s", item.short or "?", item.cause or ""))
            end
            wn:SetTooltip(string.format("Waiting: %s (Lv %d)", wr.name or "?", wr.level or 1), table.concat(wLines, "\n"), nil)
            wn:Show()
        elseif wn then
            wn:Hide()
        end
    end

    if #waitingAlts == 0 then
        f.flowWaitEmpty:ClearAllPoints()
        f.flowWaitEmpty:SetPoint("TOPLEFT", canvas, "TOPLEFT", 10, -(divY + 28))
        f.flowWaitEmpty:SetText(COPY.consumables.waiting_empty)
        SetFSColor(f.flowWaitEmpty, "muted")
        f.flowWaitEmpty:Show()
    else
        f.flowWaitEmpty:Hide()
    end

    if #waitingAlts > shownWait then
        f.flowWaitMore:ClearAllPoints()
        f.flowWaitMore:SetPoint("BOTTOMLEFT", canvas, "BOTTOMLEFT", 8, 6)
        f.flowWaitMore:SetText(string.format(COPY.consumables.waiting_more_fmt, #waitingAlts - shownWait))
        SetFSColor(f.flowWaitMore, "muted")
        f.flowWaitMore:Show()
    else
        f.flowWaitMore:Hide()
    end

    if model.hint and model.hint.sender then
        f.consFooter:SetText(string.format(COPY.consumables.header_next_hint,
            model.hint.sender.name or model.hint.senderKey or "?",
            model.hint.packages or 0,
            model.hint.totalQty or 0))
        SetFSColor(f.consFooter, "ready")
    else
        f.consFooter:SetText(COPY.consumables.header_no_hint)
        SetFSColor(f.consFooter, "muted")
    end
end

-- ----------------------------------------------------------------------------
-- Lazy Standalone Window Construction
-- ----------------------------------------------------------------------------
local function EnsureRouteMapFrame()
    if routeMapFrame then return routeMapFrame end

    local tokens = RK.GetTokens()
    local fontSmall = (tokens and tokens.font and tokens.font.small) or 12
    local fontBody = (tokens and tokens.font and tokens.font.body) or 14
    local minClick = (tokens and tokens.minClick) or 28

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
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    if f.SetToplevel then f:SetToplevel(true) end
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

    local title = f:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(title, fontBody, "OUTLINE")
    title:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -14)
    title:SetText(COPY.window.title)
    f.title = title

    f.btnClose = RK.Button(f, COPY.window.btn_close, 64, minClick, function()
        highlightedGateId = nil
        highlightedStreamKey = nil
        focusedAltKey = nil
        lastTraceText = nil
        f:Hide()
    end, "ghost")
    f.btnClose:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -8)
    f.btnClose:SetTooltip(COPY.window.btn_close, COPY.window.close_tip, nil)

    f.btnRefresh = RK.Button(f, COPY.window.btn_refresh, 74, minClick, function()
        highlightedGateId = nil
        highlightedStreamKey = nil
        lastTraceText = nil
        ForeverAlts:RefreshRouteMap()
    end, "secondary")
    f.btnRefresh:SetPoint("RIGHT", f.btnClose, "LEFT", -6, 0)
    f.btnRefresh:SetTooltip(COPY.window.btn_refresh, COPY.window.refresh_tip, nil)

    f.btnDetails = RK.Button(f, COPY.mail.details_btn, 72, minClick, function()
        showDetails = not showDetails
        ForeverAlts:RefreshRouteMap(true)
    end, "secondary")
    f.btnDetails:SetPoint("RIGHT", f.btnRefresh, "LEFT", -6, 0)
    f.btnDetails:SetTooltip(COPY.mail.details_btn, COPY.window.details_tip, nil)

    f.btnCons = RK.Button(f, COPY.window.tab_cons, 110, minClick, function()
        activeView = "cons"
        ForeverAlts:RefreshRouteMap(true)
    end, "secondary")
    f.btnCons:SetPoint("RIGHT", f.btnDetails, "LEFT", -6, 0)
    f.btnCons:SetTooltip(COPY.window.tab_cons, COPY.window.cons_tip, nil)

    f.btnMail = RK.Button(f, COPY.window.tab_mail, 64, minClick, function()
        activeView = "mail"
        ForeverAlts:RefreshRouteMap(true)
    end, "secondary")
    f.btnMail:SetPoint("RIGHT", f.btnCons, "LEFT", -6, 0)
    f.btnMail:SetTooltip(COPY.window.tab_mail, COPY.window.mail_tip, nil)

    -- Mail container (transparent, no backdrop)
    local mailC = CreateFrame("Frame", nil, f)
    mailC:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -44)
    mailC:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 8)
    f.mailContainer = mailC

    local traceLbl = mailC:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(traceLbl, fontSmall, "")
    traceLbl:SetPoint("TOPLEFT", mailC, "TOPLEFT", 4, -7)
    traceLbl:SetText(COPY.mail.trace_label)
    f.traceLabel = traceLbl

    local traceBox = CreateFrame("EditBox", nil, mailC, BackdropTemplateMixin and "BackdropTemplate" or nil)
    traceBox:SetSize(190, minClick)
    traceBox:SetPoint("TOPLEFT", mailC, "TOPLEFT", 72, 0)
    traceBox:SetAutoFocus(false)
    RK.ApplyFont(traceBox, fontSmall, "")
    if traceBox.SetTextInsets then traceBox:SetTextInsets(6, 6, 0, 0) end
    RK.AttachDynamicTooltip(traceBox, "ANCHOR_TOP")
    traceBox:SetTooltip(COPY.mail.trace_label, COPY.mail.trace_prompt, nil)
    f.traceBox = traceBox

    local function RunTrace()
        local raw = traceBox:GetText() or ""
        local res = ForeverAlts:TraceMailItem(raw)
        highlightedGateId = res.gateId
        highlightedStreamKey = res.streamKey
        lastTraceText = res.note
        f.traceResult:SetText(lastTraceText or "")
        if activeView == "mail" then
            RouteMap.RenderMail(mailC, {
                topOffset = 34,
                width = FRAME_W - 20,
                highlightedGateId = highlightedGateId,
                highlightedStreamKey = highlightedStreamKey,
                showDetails = showDetails,
                interactive = false,
                onPinLine = function(line)
                    lastTraceText = line
                    f.traceResult:SetText(line)
                end,
            })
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

    f.traceBtn = RK.Button(mailC, COPY.mail.trace_btn, 64, minClick, function()
        local ok, err = pcall(RunTrace)
        if not ok then PrintError("trace", err) end
    end, "secondary")
    f.traceBtn:SetPoint("LEFT", traceBox, "RIGHT", 6, 0)
    f.traceBtn:SetTooltip(COPY.mail.trace_btn, "Highlight where this item would go.", nil)

    f.btnClearTrace = RK.Button(mailC, COPY.mail.trace_clear, 60, minClick, function()
        traceBox:SetText("")
        highlightedGateId = nil
        highlightedStreamKey = nil
        lastTraceText = nil
        f.traceResult:SetText(COPY.mail.trace_prompt)
        if activeView == "mail" then
            RouteMap.RenderMail(mailC, {
                topOffset = 34,
                width = FRAME_W - 20,
                highlightedGateId = nil,
                highlightedStreamKey = nil,
                showDetails = showDetails,
                interactive = false,
                onPinLine = function(line)
                    lastTraceText = line
                    f.traceResult:SetText(line)
                end,
            })
        end
    end, "ghost")
    f.btnClearTrace:SetPoint("LEFT", f.traceBtn, "RIGHT", 4, 0)
    f.btnClearTrace:SetTooltip(COPY.mail.trace_clear, "Clear the highlighted path.", nil)

    local traceRes = mailC:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(traceRes, fontSmall, "")
    traceRes:SetPoint("LEFT", f.btnClearTrace, "RIGHT", 10, 0)
    traceRes:SetPoint("RIGHT", mailC, "RIGHT", -4, 0)
    traceRes:SetHeight(24)
    if traceRes.SetJustifyH then traceRes:SetJustifyH("LEFT") end
    if traceRes.SetWordWrap then traceRes:SetWordWrap(false) end
    traceRes:SetText(COPY.mail.trace_prompt)
    f.traceResult = traceRes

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

    -- Pre-initialize mail view state & alias fields for backwards compatibility
    local mState = EnsureMailState(mailC)
    f.mailScroll = mState.mailScroll
    f.mailContent = mState.mailContent
    f.entryNode = mState.entryNode
    f.gateNodes = mState.gateNodes
    f.destNodes = mState.destNodes
    f.streamFanNodes = mState.streamFanNodes
    f.streamDestNodes = mState.streamDestNodes
    f.streamRows = mState.streamRows

    -- Consumables container (transparent, no backdrop)
    local consC = CreateFrame("Frame", nil, f)
    consC:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -44)
    consC:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 8)
    consC:Hide()
    f.consContainer = consC

    f.catButtons = {}
    local catX = 0
    for i = 1, 6 do
        local btn = RK.Button(consC, "", 96, minClick, function(bSelf)
            if bSelf.catId then
                activeCategoryId = bSelf.catId
                ForeverAlts:RefreshRouteMap(true)
            end
        end, "secondary")
        btn:SetPoint("TOPLEFT", consC, "TOPLEFT", catX, 0)
        btn:SetTooltip("Category", "Show consumables flow for this category.", nil)
        f.catButtons[i] = btn
        catX = catX + 100
    end

    f.planAsBtn = RK.Button(consC, "Plan as: You", 276, minClick, function()
        CyclePlanAsKey()
        ForeverAlts:RefreshRouteMap(true)
    end, "secondary")
    f.planAsBtn:SetPoint("TOPRIGHT", consC, "TOPRIGHT", 0, 0)
    f.planAsBtn:SetTooltip("Simulate Sender", COPY.consumables.plan_as_tip, nil)

    local consSum = consC:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(consSum, fontSmall, "")
    consSum:SetPoint("TOPLEFT", consC, "TOPLEFT", 2, -34)
    consSum:SetPoint("RIGHT", consC, "RIGHT", -2, 0)
    consSum:SetHeight(20)
    if consSum.SetJustifyH then consSum:SetJustifyH("LEFT") end
    f.consSummary = consSum

    local actPanel = CreateFrame("Frame", nil, consC, BackdropTemplateMixin and "BackdropTemplate" or nil)
    actPanel:SetPoint("TOPLEFT", consC, "TOPLEFT", 0, -58)
    actPanel:SetSize(442, 520)
    f.actPanel = actPanel

    f.actRows = {}
    for i = 1, MAX_ACT_ROWS do
        local rf = CreateFrame("Frame", nil, actPanel, BackdropTemplateMixin and "BackdropTemplate" or nil)
        rf:SetPoint("TOPLEFT", actPanel, "TOPLEFT", 6, -(6 + (i - 1) * 48))
        rf:SetSize(430, 44)
        rf:EnableMouse(true)

        local l1 = rf:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(l1, fontSmall, "")
        l1:SetPoint("TOPLEFT", rf, "TOPLEFT", 8, -6)
        l1:SetPoint("RIGHT", rf, "RIGHT", -114, 0)
        if l1.SetJustifyH then l1:SetJustifyH("LEFT") end
        if l1.SetWordWrap then l1:SetWordWrap(false) end

        local l2 = rf:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(l2, fontSmall, "")
        l2:SetPoint("BOTTOMLEFT", rf, "BOTTOMLEFT", 8, 6)
        l2:SetPoint("RIGHT", rf, "RIGHT", -114, 0)
        if l2.SetJustifyH then l2:SetJustifyH("LEFT") end
        if l2.SetWordWrap then l2:SetWordWrap(false) end

        local findBtn = RK.Button(rf, COPY.consumables.find_sources, 102, minClick, function(bSelf)
            if not bSelf.altKey or not ForeverAlts.FindConsumableSourcesFor then return end
            local ok, res = pcall(ForeverAlts.FindConsumableSourcesFor, ForeverAlts, bSelf.altKey, activeCategoryId, lastModelSenderKey)
            if ok then
                local cacheKey = bSelf.altKey .. ":" .. tostring(activeCategoryId) .. ":" .. tostring(lastModelSenderKey or "")
                lastSourceResults[cacheKey] = res or false
                RenderConsumablesView(f)
            else
                PrintError("FindSources", res)
            end
        end, "ghost")
        findBtn:SetPoint("RIGHT", rf, "RIGHT", -6, 0)
        findBtn:SetTooltip(COPY.consumables.find_sources, COPY.consumables.find_sources_tip, nil)
        findBtn:Hide()

        rf.line1 = l1
        rf.line2 = l2
        rf.findBtn = findBtn
        RK.AttachDynamicTooltip(rf, "ANCHOR_TOP")
        f.actRows[i] = rf
    end

    local actEmpty = actPanel:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(actEmpty, fontSmall, "")
    actEmpty:SetPoint("CENTER", actPanel, "CENTER", 0, 0)
    actEmpty:SetSize(400, 24)
    f.actEmptyLabel = actEmpty

    local actMore = actPanel:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(actMore, fontSmall, "")
    actMore:SetPoint("BOTTOMLEFT", actPanel, "BOTTOMLEFT", 8, 6)
    actMore:SetSize(220, 16)
    f.actMoreLabel = actMore

    local flowCanvas = CreateFrame("Frame", nil, consC, BackdropTemplateMixin and "BackdropTemplate" or nil)
    flowCanvas:SetPoint("TOPLEFT", actPanel, "TOPRIGHT", 8, 0)
    flowCanvas:SetSize(450, 520)
    f.flowCanvas = flowCanvas

    local flowHdr = flowCanvas:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(flowHdr, fontSmall, "OUTLINE")
    flowHdr:SetPoint("TOPLEFT", flowCanvas, "TOPLEFT", 8, -8)
    flowHdr:SetText(COPY.consumables.flow_title)
    f.flowHeader = flowHdr

    f.flowFamNodes = {}
    f.flowAltNodes = {}
    for i = 1, MAX_FLOW_NODES do
        local fn = CreateFrame("Frame", nil, flowCanvas, BackdropTemplateMixin and "BackdropTemplate" or nil)
        fn:EnableMouse(true)
        local ft = fn:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(ft, fontSmall, "")
        ft:SetPoint("CENTER", fn, "CENTER", 0, 0)
        fn.text = ft
        RK.AttachDynamicTooltip(fn, "ANCHOR_TOP")
        f.flowFamNodes[i] = fn

        local an = CreateFrame("Frame", nil, flowCanvas, BackdropTemplateMixin and "BackdropTemplate" or nil)
        an:EnableMouse(true)
        local at = an:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(at, fontSmall, "")
        at:SetPoint("CENTER", an, "CENTER", 0, 0)
        an.text = at
        RK.AttachDynamicTooltip(an, "ANCHOR_TOP")
        f.flowAltNodes[i] = an
    end

    local bankNode = CreateFrame("Frame", nil, flowCanvas, BackdropTemplateMixin and "BackdropTemplate" or nil)
    bankNode:EnableMouse(true)
    local bankTxt = bankNode:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(bankTxt, fontSmall, "")
    bankTxt:SetPoint("CENTER", bankNode, "CENTER", 0, 0)
    bankNode.text = bankTxt
    RK.AttachDynamicTooltip(bankNode, "ANCHOR_TOP")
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
        RK.ApplyFont(wt, fontSmall, "OUTLINE")
        wt:SetPoint("CENTER", wf, "CENTER", 0, 0)
        wf.text = wt
        RK.AttachDynamicTooltip(wf, "ANCHOR_TOP")
        wf:Hide()
        f.flowWireLabels[i] = wf
    end

    local flowEmpty = flowCanvas:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(flowEmpty, fontSmall, "")
    flowEmpty:SetPoint("TOP", flowCanvas, "TOP", 0, -180)
    flowEmpty:SetSize(380, 20)
    f.flowEmptyLabel = flowEmpty

    local flowMore = flowCanvas:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(flowMore, fontSmall, "")
    flowMore:SetPoint("TOPLEFT", flowCanvas, "TOPLEFT", 8, -348)
    flowMore:SetSize(320, 16)
    flowMore:Hide()
    f.flowMoreLabel = flowMore

    f.flowDivider = flowCanvas:CreateTexture(nil, "ARTWORK")
    local waitHdr = flowCanvas:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(waitHdr, fontSmall, "OUTLINE")
    f.flowWaitHdr = waitHdr

    f.flowWaitNodes = {}
    for i = 1, MAX_WAITING_NODES do
        local wn = CreateFrame("Frame", nil, flowCanvas, BackdropTemplateMixin and "BackdropTemplate" or nil)
        wn:EnableMouse(true)
        local wt = wn:CreateFontString(nil, "OVERLAY")
        RK.ApplyFont(wt, fontSmall, "")
        wt:SetPoint("LEFT", wn, "LEFT", 6, 0)
        wt:SetPoint("RIGHT", wn, "RIGHT", -6, 0)
        if wt.SetJustifyH then wt:SetJustifyH("LEFT") end
        if wt.SetWordWrap then wt:SetWordWrap(false) end
        wn.text = wt
        RK.AttachDynamicTooltip(wn, "ANCHOR_TOP")
        wn:Hide()
        f.flowWaitNodes[i] = wn
    end

    local waitEmpty = flowCanvas:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(waitEmpty, fontSmall, "")
    waitEmpty:SetSize(400, 18)
    if waitEmpty.SetJustifyH then waitEmpty:SetJustifyH("LEFT") end
    waitEmpty:Hide()
    f.flowWaitEmpty = waitEmpty

    local waitMore = flowCanvas:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(waitMore, fontSmall, "")
    waitMore:SetSize(300, 16)
    if waitMore.SetJustifyH then waitMore:SetJustifyH("LEFT") end
    waitMore:Hide()
    f.flowWaitMore = waitMore

    local consFooter = consC:CreateFontString(nil, "OVERLAY")
    RK.ApplyFont(consFooter, fontSmall, "")
    consFooter:SetPoint("BOTTOMLEFT", consC, "BOTTOMLEFT", 2, 4)
    consFooter:SetPoint("RIGHT", consC, "RIGHT", -2, 0)
    consFooter:SetHeight(20)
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

        if ForeverAlts.ApplyTemplate then
            ForeverAlts:ApplyTemplate(routeMapFrame, "window", { bgAlpha = 0.99 })
        end
        SetFSColor(routeMapFrame.title, "brand")
        routeMapFrame.btnMail:SetVariant((activeView == "mail") and "active" or "secondary")
        routeMapFrame.btnCons:SetVariant((activeView == "cons") and "active" or "secondary")
        routeMapFrame.btnDetails:SetVariant(showDetails and "active" or "secondary")
        routeMapFrame.btnRefresh:SetVariant("secondary")
        routeMapFrame.btnClose:SetVariant("ghost")

        if activeView == "cons" then
            routeMapFrame.btnDetails:Hide()
            routeMapFrame.mailContainer:Hide()
            routeMapFrame.consContainer:Show()
            ApplyCardTemplate(routeMapFrame.actPanel, "panel")
            ApplyCardTemplate(routeMapFrame.flowCanvas, "panel")
            SetFSColor(routeMapFrame.flowHeader, "brand")
            RenderConsumablesView(routeMapFrame)
        else
            routeMapFrame.btnDetails:Show()
            routeMapFrame.consContainer:Hide()
            routeMapFrame.mailContainer:Show()
            SetFSColor(routeMapFrame.traceLabel, "text")
            if ForeverAlts.ApplyTemplate then
                ForeverAlts:ApplyTemplate(routeMapFrame.traceBox, "input")
            end
            routeMapFrame.traceBtn:SetVariant("secondary")
            routeMapFrame.btnClearTrace:SetVariant("ghost")
            SetFSColor(routeMapFrame.traceResult, "text")
            routeMapFrame.traceResult:SetText(lastTraceText or COPY.mail.trace_prompt)
            RouteMap.RenderMail(routeMapFrame.mailContainer, {
                topOffset = 34,
                width = FRAME_W - 20,
                highlightedGateId = highlightedGateId,
                highlightedStreamKey = highlightedStreamKey,
                showDetails = showDetails,
                interactive = false,
                onPinLine = function(line)
                    lastTraceText = line
                    routeMapFrame.traceResult:SetText(line)
                end,
            })
        end
    end)
    if not ok then
        PrintError("Refresh", err)
    end
end

function ForeverAlts:OpenRouteMap(view, focusAltKey)
    if InCombatLockdown and InCombatLockdown() then
        if self.Print then
            self:Print(string.format("|cff%sCannot open Route Map while in combat.|r", RK.TokenHex("warn")))
        end
        return false
    end
    local ok, err = pcall(function()
        if view == "mail" or view == "cons" then
            activeView = view
        end
        if view == "cons" then
            if ForeverAlts.consumablesSubTab then
                activeCategoryId = ForeverAlts.consumablesSubTab
            end
            if focusAltKey ~= nil then
                planAsKey = ForeverAlts.potionsPlanAsKey
            end
        end
        if focusAltKey ~= nil then
            focusedAltKey = focusAltKey
        end
        local f = EnsureRouteMapFrame()
        f:Show()
        if f.Raise then f:Raise() end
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
            self:Print(string.format("|cff%sCannot toggle Route Map while in combat.|r", RK.TokenHex("warn")))
        end
        return false
    end
    local ok, err = pcall(function()
        if show == false then
            highlightedGateId = nil
            highlightedStreamKey = nil
            focusedAltKey = nil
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
            focusedAltKey = nil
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
                self:Print(string.format("Usage: |cff%s/falts routemap trace <itemID or link>|r", RK.TokenHex("ready")))
                return
            end
            local res = self:TraceMailItem(rest)
            highlightedGateId = res.gateId
            highlightedStreamKey = res.streamKey
            lastTraceText = res.note
            self:Print(string.format("[RouteMap Trace] %s", tostring(res.note or "")))
            if routeMapFrame and routeMapFrame:IsShown() and activeView == "mail" then
                routeMapFrame.traceResult:SetText(lastTraceText or "")
                RouteMap.RenderMail(routeMapFrame.mailContainer, {
                    topOffset = 34,
                    width = FRAME_W - 20,
                    highlightedGateId = highlightedGateId,
                    highlightedStreamKey = highlightedStreamKey,
                    showDetails = showDetails,
                    interactive = false,
                })
            end
            return
        end

        if InCombatLockdown and InCombatLockdown() then
            self:Print(string.format("|cff%sCannot open Route Map while in combat.|r", RK.TokenHex("warn")))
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
            self:Print(string.format("Usage: |cff%s/falts routemap [mail | cons | trace <itemID or link> | off]|r", RK.TokenHex("ready")))
        end
    end)
    if not ok then
        PrintError("Slash", err)
    end
end
