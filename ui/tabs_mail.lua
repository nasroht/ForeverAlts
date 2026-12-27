-- ============================================================================
-- ForeverAlts: Phase 4 Mail Redesign — Materials Grid Default
-- File: ui/tabs_mail.lua
-- Provides (behind settings.mailV3, default OFF):
--   1. BuildMailMaterialsRows() — read-only 12-stream table derived directly
--      from GetRouteMapMail() (zero engine duplication).
--   2. CreateMailMaterialsPanel() / RenderMailMaterialsPanel() — clean 4-col
--      grid (MATERIAL | GOES TO | WHY | ACTION) with pooled rows and Change
--      buttons wired to the existing OpenMailStreamPicker popover.
--   3. FilterExcludedMailRows(chars) — collapses excluded alts into a single
--      toggleable count inside By Alt (list) view.
-- Zero OnUpdate, zero event registrations, full frame pooling.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

local STREAM_ORDER = {
    "cloth",
    "herbs",
    "ore",
    "leather",
    "ench",
    "trade_misc",
    "boe",
    "lockbox",
    "scrolls",
    "cooking",
    "firstaid",
    "bank_overflow",
}

local SUMMARY_KEYS = { "cloth", "herbs", "ore", "leather", "ench", "trade_misc", "boe", "lockbox" }

local function DescribeStreamRow(selfRef, streamKey, st, map, copy)
    local matLabel = (copy and copy.materials and copy.materials[streamKey]) or streamKey
    local hasWinner = (st and st.winnerName and st.winnerName ~= "")
    local isSelf = (st and st.isSelf == true)
    local accent
    local goesToText
    local whyText
    local classFile = st and st.classFile

    if streamKey == "bank_overflow" then
        local g9 = map and map.gates and map.gates[9]
        local bName = (st and st.winnerName) or (g9 and g9.destLabel)
        local bSelf = isSelf or (g9 and g9.isSelf == true)
        if bName and bName ~= "" and not bName:find("^No bank") and bName ~= "Bank overflow alt" then
            if bSelf then
                goesToText = string.format("%s (You — stays in bags)", bName)
                accent = "info"
                whyText = "Bank Alt (logged in)"
            else
                goesToText = bName
                accent = "info"
                whyText = "Bank Alt (catch-all)"
            end
        else
            goesToText = "No bank alt configured"
            accent = "danger"
            whyText = "Unmatched items stay in bags"
        end
    elseif not hasWinner then
        goesToText = "No one assigned"
        accent = "danger"
        whyText = "Assign an alt to route"
    else
        if isSelf then
            goesToText = string.format("%s (You — stays in bags)", st.winnerName)
            accent = "info"
        else
            goesToText = st.winnerName
            accent = (st.health == "warn") and "warn" or ((st.tier == "overflow") and "info" or "ready")
        end

        if st.tier == "explicit" then
            whyText = (st.health == "warn") and "Assigned (check conflict)" or "Assigned"
        elseif st.tier == "profession" then
            whyText = "Profession auto-route"
        elseif st.tier == "overflow" then
            whyText = (streamKey == "boe") and "BoE upgrade, else Bank" or "Bank overflow"
        elseif st.tier == "class" then
            whyText = "Class fallback"
        else
            whyText = tostring(st.reason or "Configured")
        end
    end

    -- Append crisp secondary detail from stream reason if helpful
    if streamKey == "boe" and hasWinner and st.tier ~= "overflow" then
        whyText = "BoE stream · upgrades first"
    elseif streamKey == "lockbox" and hasWinner and st.tier == "profession" then
        whyText = "Rogue fallback"
    end

    return {
        streamKey = streamKey,
        material  = matLabel,
        goesTo    = goesToText,
        why       = whyText,
        accent    = accent,
        classFile = classFile,
        isSelf    = isSelf,
        missing   = (not hasWinner and streamKey ~= "bank_overflow")
            or (streamKey == "bank_overflow" and accent == "danger"),
    }
end

local function ResolveAuxStream(selfRef, streamKey, map)
    if streamKey ~= "scrolls" and streamKey ~= "cooking" and streamKey ~= "firstaid" then
        return nil
    end
    -- Use Gate 2 directly when populated for Mage Scrolls
    if streamKey == "scrolls" and map and map.gates and map.gates[2] then
        local g2 = map.gates[2]
        local dLabel = g2.destLabel
        if dLabel and dLabel ~= "" and dLabel ~= "Designated Mage alt" and not dLabel:find("^No ") then
            return {
                winnerName = dLabel,
                classFile  = (g2.destChar and g2.destChar.classFile) or g2.classFile,
                tier       = "explicit",
                reason     = g2.reason or "Assigned",
                isSelf     = (g2.isSelf == true),
                health     = "ok",
            }
        end
    end
    -- Read-only scan of explicit stream ticks (routeMageScrolls / routeCooking / routeFirstAid)
    local curKey = selfRef.curPlayerKey or selfRef.curPlayerFullName or selfRef.curPlayerName
    local chars = (selfRef.GetCharactersList and selfRef:GetCharactersList("level", false)) or {}
    local tierRank = { CORE = 1, RESERVE = 2, BANK = 3, UNASSIGNED = 4 }
    local bestOther, bestOtherScore
    local selfMatch = nil
    for _, c in ipairs(chars) do
        local hasTick = selfRef.HasExplicitMailStream and selfRef:HasExplicitMailStream(c, streamKey)
        if hasTick and not (selfRef.IsCharacterMailExcluded and selfRef:IsCharacterMailExcluded(c)) then
            local cKey = c.key or c.fullName or c.name
            if cKey == curKey or c.name == selfRef.curPlayerName then
                selfMatch = c
            else
                local score = (tierRank[c.tier or "UNASSIGNED"] or 4) * 1000 - (tonumber(c.level) or 1)
                if not bestOtherScore or score < bestOtherScore then
                    bestOther = c
                    bestOtherScore = score
                end
            end
        end
    end
    if bestOther then
        return {
            winnerName = bestOther.name or bestOther.fullName or "Alt",
            classFile  = bestOther.classFile,
            tier       = "explicit",
            reason     = "Assigned",
            isSelf     = false,
            health     = "ok",
        }
    end
    if selfMatch then
        return {
            winnerName = selfMatch.name or selfMatch.fullName or "You",
            classFile  = selfMatch.classFile,
            tier       = "explicit",
            reason     = "Assigned",
            isSelf     = true,
            health     = "ok",
        }
    end
    return nil
end

-- ----------------------------------------------------------------------------
-- 1. Read-Only Materials Rows Model
-- ----------------------------------------------------------------------------
function ForeverAlts:BuildMailMaterialsRows()
    local copy = self.ROUTING_COPY or { materials = {}, mail = {} }
    local map = (self.GetRouteMapMail and self:GetRouteMapMail()) or { streamsByKey = {}, gates = {} }
    local byKey = map.streamsByKey or {}

    local rows = {}
    for _, key in ipairs(STREAM_ORDER) do
        local st = byKey[key] or ResolveAuxStream(self, key, map)
        rows[#rows + 1] = DescribeStreamRow(self, key, st, map, copy)
    end

    local missingLabels = {}
    for _, key in ipairs(SUMMARY_KEYS) do
        local st = byKey[key]
        if not st or not st.winnerName or st.winnerName == "" then
            missingLabels[#missingLabels + 1] = (copy.materials and copy.materials[key]) or key
        end
    end

    local summarySentence
    if #missingLabels == 0 then
        summarySentence = (copy.mail and copy.mail.summary_ok) or "Everything has a home."
    elseif #missingLabels == 1 then
        summarySentence = string.format("1 material has no one assigned: %s", missingLabels[1])
    else
        summarySentence = string.format("%d materials have no one assigned: %s", #missingLabels, table.concat(missingLabels, ", "))
    end

    return {
        rows = rows,
        missingCount = #missingLabels,
        summarySentence = summarySentence,
    }
end

-- ----------------------------------------------------------------------------
-- 2. Collapsed Excluded Alts Helper (By Alt / List view)
-- ----------------------------------------------------------------------------
function ForeverAlts:FilterExcludedMailRows(chars)
    if type(chars) ~= "table" then return chars end
    local active = {}
    local excluded = {}
    for _, c in ipairs(chars) do
        if self.IsCharacterMailExcluded and self:IsCharacterMailExcluded(c) then
            excluded[#excluded + 1] = c
        else
            active[#active + 1] = c
        end
    end
    self._mailExcludedCount = #excluded
    if self._mailShowExcluded == true or #excluded == 0 then
        return chars
    end
    return active
end

-- ----------------------------------------------------------------------------
-- 3. Materials Grid Panel (Pooled, Zero-Allocation on Re-Render)
-- ----------------------------------------------------------------------------
function ForeverAlts:GetMailMaterialsPanel()
    local mf = self:GetMainFrame()
    return mf and mf.mailMaterialsPanel or nil
end

function ForeverAlts:CreateMailMaterialsPanel()
    local mf = self:GetMainFrame()
    if not mf then return nil end
    if mf.mailMaterialsPanel then return mf.mailMaterialsPanel end

    local rk = self.RoutingKit
    if not rk then return nil end

    local p = CreateFrame("Frame", "ForeverAltsMailMaterialsPanel", mf, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if mf.mailViewBar then
        p:SetPoint("TOPLEFT", mf.mailViewBar, "BOTTOMLEFT", 0, -6)
    else
        p:SetPoint("TOPLEFT", mf.mainCol or mf.sidebar, "TOPLEFT", 0, -44)
    end
    p:SetPoint("BOTTOMRIGHT", mf, "BOTTOMRIGHT", -12, 12)
    p:Hide()

    -- Column header strip
    local hdr = CreateFrame("Frame", nil, p)
    hdr:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -10)
    hdr:SetPoint("TOPRIGHT", p, "TOPRIGHT", -16, -10)
    hdr:SetHeight(24)
    p.colHdr = hdr

    local function MakeColHdr(text, xOffset, w, justH)
        local fs = hdr:CreateFontString(nil, "OVERLAY")
        rk.ApplyFont(fs, 12, "")
        fs:SetPoint("LEFT", hdr, "LEFT", xOffset, 0)
        if w then fs:SetWidth(w) end
        fs:SetJustifyH(justH or "LEFT")
        fs:SetText(text)
        return fs
    end
    p.hdrMaterial = MakeColHdr("MATERIAL", 10, 190, "LEFT")
    p.hdrGoesTo   = MakeColHdr("GOES TO", 210, 260, "LEFT")
    p.hdrWhy      = MakeColHdr("WHY", 480, 240, "LEFT")
    p.hdrAction   = MakeColHdr("ACTION", 740, 88, "RIGHT")
    p.hdrAction:ClearAllPoints()
    p.hdrAction:SetPoint("RIGHT", hdr, "RIGHT", -10, 0)

    local listWrap = CreateFrame("Frame", nil, p)
    listWrap:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 0, -4)
    listWrap:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -16, 48)
    p.listWrap = listWrap

    -- Footer bar: automatic always-on rules + Trace an item button
    local footer = CreateFrame("Frame", nil, p, BackdropTemplateMixin and "BackdropTemplate" or nil)
    footer:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 16, 10)
    footer:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -16, 10)
    footer:SetHeight(32)
    p.footer = footer

    local footerText = footer:CreateFontString(nil, "OVERLAY")
    rk.ApplyFont(footerText, 12, "")
    footerText:SetPoint("LEFT", footer, "LEFT", 10, 0)
    footerText:SetPoint("RIGHT", footer, "RIGHT", -150, 0)
    footerText:SetJustifyH("LEFT")
    if footerText.SetWordWrap then footerText:SetWordWrap(false) end
    footerText:SetText("Automatic: Bound/Ignored stay in bags · Tracked consumables -> Consumables planner · Bags -> Bag upgrade planner · Recipes -> Best learner")
    p.footerText = footerText

    local btnTrace = rk.Button(footer, "Trace an item...", 132, 28, function()
        if ForeverAlts.OpenRouteMap then
            ForeverAlts:OpenRouteMap("mail")
        end
    end, "ghost")
    btnTrace:SetPoint("RIGHT", footer, "RIGHT", -4, 0)
    btnTrace:SetTooltip("Trace an item", "Open the Route Map diagnostic window to trace exactly where any item ID or link goes.", nil)
    p.btnTrace = btnTrace

    p.rowPool = rk.Pool.New(function(parent)
        local row = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        row:SetHeight(34)

        local accent = row:CreateTexture(nil, "ARTWORK")
        accent:SetPoint("TOPLEFT", row, "TOPLEFT", 1, -1)
        accent:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 1, 1)
        accent:SetWidth(3)
        row.accentBar = accent

        local colMat = row:CreateFontString(nil, "OVERLAY")
        rk.ApplyFont(colMat, 14, "")
        colMat:SetPoint("LEFT", row, "LEFT", 12, 0)
        colMat:SetWidth(190)
        colMat:SetJustifyH("LEFT")
        if colMat.SetWordWrap then colMat:SetWordWrap(false) end
        row.colMat = colMat

        local colDest = row:CreateFontString(nil, "OVERLAY")
        rk.ApplyFont(colDest, 14, "")
        colDest:SetPoint("LEFT", row, "LEFT", 210, 0)
        colDest:SetWidth(260)
        colDest:SetJustifyH("LEFT")
        if colDest.SetWordWrap then colDest:SetWordWrap(false) end
        row.colDest = colDest

        local colWhy = row:CreateFontString(nil, "OVERLAY")
        rk.ApplyFont(colWhy, 12, "")
        colWhy:SetPoint("LEFT", row, "LEFT", 480, 0)
        colWhy:SetPoint("RIGHT", row, "RIGHT", -104, 0)
        colWhy:SetJustifyH("LEFT")
        if colWhy.SetWordWrap then colWhy:SetWordWrap(false) end
        row.colWhy = colWhy

        local btnChange = rk.Button(row, "Change", 84, 28, function(bSelf)
            if ForeverAlts.OpenMailStreamPicker and row.streamKey then
                ForeverAlts:OpenMailStreamPicker(bSelf, row.streamKey)
            end
        end, "secondary")
        btnChange:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        btnChange:SetTooltip("Change handler", "Preview outcomes and pick which character handles this material.", nil)
        row.btnChange = btnChange

        return row
    end, function(row)
        row.streamKey = nil
        row:Hide()
    end)

    mf.mailMaterialsPanel = p
    return p
end

function ForeverAlts:RenderMailMaterialsPanel()
    local p = self:GetMailMaterialsPanel() or self:CreateMailMaterialsPanel()
    if not p then return end

    local mf = self:GetMainFrame()
    if mf and mf.mailViewBar then
        p:ClearAllPoints()
        p:SetPoint("TOPLEFT", mf.mailViewBar, "BOTTOMLEFT", 0, -6)
        local botPad = (self.IsShellV3Enabled and self:IsShellV3Enabled()) and 12 or 42
        p:SetPoint("BOTTOMRIGHT", mf, "BOTTOMRIGHT", -12, botPad)
    end

    if self.ApplyTemplate then
        self:ApplyTemplate(p, "panel")
        self:ApplyTemplate(p.footer, "raised", { bgAlpha = 0.65 })
    end

    local tr, tg, tb = self:Hex("text")
    local mr, mg, mb = self:Hex("muted")
    local br, bg, bb = self:Hex("brand")
    local dr, dg, db = self:Hex("danger")
    local rk = self.RoutingKit

    if p.hdrMaterial then p.hdrMaterial:SetTextColor(br, bg, bb) end
    if p.hdrGoesTo then p.hdrGoesTo:SetTextColor(br, bg, bb) end
    if p.hdrWhy then p.hdrWhy:SetTextColor(br, bg, bb) end
    if p.hdrAction then p.hdrAction:SetTextColor(br, bg, bb) end
    if p.footerText then p.footerText:SetTextColor(mr, mg, mb) end

    local model = self:BuildMailMaterialsRows()
    p._lastModel = model
    p.rowPool:ReleaseAll()

    local y = 0
    for i, item in ipairs(model.rows) do
        local row = p.rowPool:Acquire(p.listWrap)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", p.listWrap, "TOPLEFT", 0, -y)
        row:SetPoint("TOPRIGHT", p.listWrap, "TOPRIGHT", 0, -y)
        row.streamKey = item.streamKey

        if self.ApplyTemplate then
            self:ApplyTemplate(row, (i % 2 == 0) and "raised" or "row", {
                bgAlpha = (i % 2 == 0) and 0.48 or 0.68,
                borderAlpha = 0.42,
            })
        end

        local ar, ag, ab, aa = self:Hex(item.accent or "muted", 0.95)
        if rk and rk.ColorTex then
            rk.ColorTex(row.accentBar, ar, ag, ab, aa)
        end

        row.colMat:SetText(item.material)
        row.colMat:SetTextColor(tr, tg, tb)

        row.colDest:SetText(item.goesTo)
        if item.missing then
            row.colDest:SetTextColor(dr, dg, db)
        elseif item.classFile and self.GetClassColor then
            local cr, cg, cb = self:GetClassColor(item.classFile)
            row.colDest:SetTextColor(cr, cg, cb)
        else
            row.colDest:SetTextColor(tr, tg, tb)
        end

        row.colWhy:SetText(item.why)
        row.colWhy:SetTextColor(mr, mg, mb)

        row:Show()
        y = y + 36
    end

    p:Show()
end
