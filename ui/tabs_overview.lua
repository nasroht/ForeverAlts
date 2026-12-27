-- ============================================================================
-- ForeverAlts: Phase 2 Clean Overview Renderer
-- File: ui/tabs_overview.lua
-- Provides (behind settings.overviewV3, default OFF):
--   1. UpdatePlayNextBannerV3(banner) — slim 38px quiet strip when 0 alts are
--      genuinely urgent; expands only for urgent cards with NO duplicate
--      "Low urgency" overwrite.
--   2. ApplyOverviewFilterChipsV3(frame, counts, countHorde, countAlliance) —
--      hides zero-count & redundant single-faction chips, re-anchors cleanly,
--      replaces missing Unicode arrow with [v].
--   3. ComputeOverviewStatusPill(...) — single highest-priority status pill
--      per row; "Train <Prof>" uses warn (amber), NEVER red.
--   4. RenderOverviewRowV3(row, char, ctx) — omits [CITY]/[INN] & redundant
--      faction label, widens Location · Prof1, Prof2 subline, uses ASCII ~.
-- Zero OnUpdate, zero event registrations, full widget reuse.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

local function ShortProfName(name)
    if not name or name == "" then return "" end
    local map = {
        ["Alchemy"] = "Alch",
        ["Blacksmithing"] = "BS",
        ["Enchanting"] = "Ench",
        ["Engineering"] = "Eng",
        ["Herbalism"] = "Herb",
        ["Leatherworking"] = "LW",
        ["Mining"] = "Mine",
        ["Skinning"] = "Skin",
        ["Tailoring"] = "Tailor",
        ["Cooking"] = "Cook",
        ["First Aid"] = "FA",
        ["Fishing"] = "Fish",
    }
    return map[name] or name:sub(1, 6)
end

local function FormatProfSummary(char)
    local p = char and char.professions and char.professions.primary
    if type(p) ~= "table" or #p == 0 then return nil end
    local parts = {}
    for i = 1, math.min(2, #p) do
        local prof = p[i]
        if prof and prof.name and prof.name ~= "" then
            parts[#parts + 1] = string.format("%s %d", ShortProfName(prof.name), tonumber(prof.rank) or 0)
        end
    end
    if #parts == 0 then return nil end
    return table.concat(parts, ", ")
end

local function ShortLocation(loc)
    if not loc or loc == "" then return nil end
    local short = loc:gsub(" %(.-%)", "")
    short = short:gsub(" City$", "")
    return short
end

local function EnsureQuietLine(banner)
    if not banner.quietLine then
        local ql = banner:CreateFontString(nil, "OVERLAY")
        if ForeverAlts.SetWidgetFont then
            ForeverAlts:SetWidgetFont(ql, 13, "")
        end
        ql:SetPoint("LEFT", banner, "LEFT", 14, 0)
        ql:SetPoint("RIGHT", banner, "RIGHT", -14, 0)
        ql:SetJustifyH("LEFT")
        if ql.SetWordWrap then ql:SetWordWrap(false) end
        banner.quietLine = ql
    end
    return banner.quietLine
end

-- ----------------------------------------------------------------------------
-- 0. First-Run Roster Detection (Phase 6 polishV3)
-- ----------------------------------------------------------------------------
function ForeverAlts:IsFirstRunRoster()
    if ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.firstRunDismissed == true then
        return false
    end
    local allChars = self.GetCharactersList and self:GetCharactersList() or {}
    local count = 0
    for _, c in ipairs(allChars) do
        if c and not c.hidden then
            count = count + 1
            if count > 1 then return false end
        end
    end
    return true
end

-- ----------------------------------------------------------------------------
-- 1. Next Session Banner v3 (38px quiet strip vs. urgent cards only)
-- ----------------------------------------------------------------------------
function ForeverAlts:UpdatePlayNextBannerV3(banner)
    if not banner or not banner:IsShown() then return end

    local allChars = self.GetCharactersList and self:GetCharactersList() or {}
    local trackedCount = 0
    local cappedCount = 0
    local readyCdCount = 0
    local expiringMailCount = 0
    local soonestName, soonestSec, soonestStr = nil, math.huge, nil

    for _, c in ipairs(allChars) do
        if not c.hidden then
            trackedCount = trackedCount + 1
            local ignored = self.IsRestedIgnored and self:IsRestedIgnored(c)
            if not ignored then
                local r = self.GetRestedData and self:GetRestedData(c)
                if r and r.isFull then
                    cappedCount = cappedCount + 1
                elseif r and not r.isMaxLevel and r.timeLeftSec and r.timeLeftSec > 0 and r.timeLeftSec < soonestSec then
                    soonestSec = r.timeLeftSec
                    soonestName = c.name or c.fullName or "Alt"
                    soonestStr = r.timeLeftStr or "---"
                end
            end
            if self.GetCharacterCooldownSummary then
                local cdSum = self:GetCharacterCooldownSummary(c)
                if cdSum and (cdSum.readyCount or 0) > 0 then
                    readyCdCount = readyCdCount + cdSum.readyCount
                end
            end
            if self.GetCharacterMailNudge then
                local mn = self:GetCharacterMailNudge(c)
                if mn and mn.urgent then
                    expiringMailCount = expiringMailCount + 1
                end
            end
        end
    end

    local priorityList = self.GetNextAltsPriority and self:GetNextAltsPriority() or {}
    local urgentItems = {}
    for _, item in ipairs(priorityList) do
        local c = item and item.char
        if c and not c.hidden then
            local cdSum = self.GetCharacterCooldownSummary and self:GetCharacterCooldownSummary(c)
            local mNudge = self.GetCharacterMailNudge and self:GetCharacterMailNudge(c)
            local hasUrgent = (item.isCapped == true)
                or (item.wastedSec and item.wastedSec > 0)
                or (cdSum and (cdSum.readyCount or 0) > 0)
                or (mNudge and mNudge.urgent)
            if hasUrgent then
                urgentItems[#urgentItems + 1] = item
                if #urgentItems >= 3 then break end
            end
        end
    end

    local tr, tg, tb = self:Hex("text")
    local mr, mg, mb = self:Hex("muted")
    local br, bg, bb = self:Hex("brand")
    local wr, wg, wb = self:Hex("warn")
    local dr, dg, db = self:Hex("danger")
    local rr, rg, rb = self:Hex("ready")

    local ql = EnsureQuietLine(banner)

    if #urgentItems == 0 then
        -- Quiet state: collapse 146px banner down to a clean 38px status strip
        banner:SetHeight(38)
        if banner.title then banner.title:Hide() end
        if banner.subtitle then banner.subtitle:Hide() end
        if banner.cappedBadge then banner.cappedBadge:Hide() end
        if banner.headline then banner.headline:Hide() end
        if banner.emptyText then banner.emptyText:Hide() end
        if banner.cards then
            for i = 1, 3 do
                if banner.cards[i] then banner.cards[i]:Hide() end
            end
        end
        local line
        if self.IsPolishV3Enabled and self:IsPolishV3Enabled() and self:IsFirstRunRoster() then
            line = "Welcome to ForeverAlts -- log into your other alts once to scan rested XP, professions, and bags."
        elseif soonestName and soonestStr and soonestStr ~= "---" then
            local cleanStr = tostring(soonestStr):gsub("^~", "")
            line = string.format("%d alts · 0 capped · Next cap: %s in %s", trackedCount, soonestName, cleanStr)
        else
            line = string.format("%d alts · 0 capped · All quiet", trackedCount)
        end
        ql:SetText(line)
        ql:SetTextColor(mr, mg, mb)
        ql:Show()
        return
    end

    -- Urgent state: expand cleanly and display ONLY urgent cards (no duplicate "Low urgency")
    banner:SetHeight(138)
    ql:Hide()
    if banner.emptyText then banner.emptyText:Hide() end
    if banner.title then
        banner.title:SetText("NEXT SESSION")
        banner.title:SetTextColor(br, bg, bb)
        banner.title:Show()
    end
    if banner.subtitle then
        banner.subtitle:SetText("Only alts that need attention right now.")
        banner.subtitle:SetTextColor(mr, mg, mb)
        banner.subtitle:Show()
    end
    if banner.cappedBadge and banner.headline then
        local parts = {}
        if cappedCount > 0 then parts[#parts + 1] = string.format("%d capped", cappedCount) end
        if readyCdCount > 0 then parts[#parts + 1] = string.format("%d CD ready", readyCdCount) end
        if expiringMailCount > 0 then parts[#parts + 1] = string.format("%d mail!", expiringMailCount) end
        if #parts > 0 then
            banner.headline:SetText(table.concat(parts, " · "))
            local w = (banner.headline.GetStringWidth and banner.headline:GetStringWidth()) or 56
            banner.cappedBadge:SetWidth(math.max(68, w + 16))
            banner.cappedBadge:Show()
            banner.headline:Show()
        else
            banner.cappedBadge:Hide()
            banner.headline:Hide()
        end
    end

    local bannerW = banner:GetWidth() or 700
    local nCards = #urgentItems
    local cardW = math.max(160, math.floor((bannerW - 28 - ((nCards - 1) * 10)) / nCards))
    for i = 1, 3 do
        local card = banner.cards and banner.cards[i]
        local item = urgentItems[i]
        if card then
            if item and item.char then
                local char = item.char
                card.charData = char
                card:SetWidth(cardW)
                local tagLabel, tagR, tagG, tagB
                local metricText, subText, subR, subG, subB

                if item.wastedSec and item.wastedSec > 0 then
                    tagLabel = "WASTING XP"
                    tagR, tagG, tagB = dr, dg, db
                    metricText = string.format("Capped %s", item.timeStr or "")
                    subText = string.format("~%s XP wasted", self:FormatNumber(item.wastedXP or 0))
                    subR, subG, subB = dr, dg, db
                elseif item.isCapped then
                    tagLabel = "CAPPED"
                    tagR, tagG, tagB = wr, wg, wb
                    metricText = "At rested cap"
                    subText = "Rested XP available"
                    subR, subG, subB = wr, wg, wb
                else
                    local cdSum = self.GetCharacterCooldownSummary and self:GetCharacterCooldownSummary(char)
                    if cdSum and (cdSum.readyCount or 0) > 0 then
                        tagLabel = "COOLDOWN"
                        tagR, tagG, tagB = rr, rg, rb
                        metricText = (cdSum.ready and cdSum.ready[1] and cdSum.ready[1].label) or "CD ready"
                        subText = "Ready to craft"
                        subR, subG, subB = rr, rg, rb
                    else
                        tagLabel = "MAIL"
                        tagR, tagG, tagB = dr, dg, db
                        metricText = "Expiring mail"
                        subText = "Check mailbox soon"
                        subR, subG, subB = dr, dg, db
                    end
                end

                if card.tag then
                    card.tag:SetText(string.format("%02d · %s", i, tagLabel))
                    card.tag:SetTextColor(tagR, tagG, tagB)
                end
                if card.title then
                    card.title:SetText(char.name or char.fullName or "Unknown")
                    card.title:SetTextColor(tr, tg, tb)
                end
                -- Set metric and subText distinctly; do NOT overwrite metric via legacy card.reason!
                if card.metric then
                    card.metric:SetText(metricText)
                    card.metric:SetTextColor(tr, tg, tb)
                end
                if card.subText then
                    card.subText:SetText(subText)
                    card.subText:SetTextColor(subR, subG, subB)
                end
                if card.reason and card.reason ~= card.metric then
                    card.reason:SetText(metricText)
                end
                card:Show()
            else
                card.charData = nil
                card:Hide()
            end
        end
    end
end

-- ----------------------------------------------------------------------------
-- 2. Filter Chips v3 (hide zero-count & redundant single-faction chips)
-- ----------------------------------------------------------------------------
function ForeverAlts:ApplyOverviewFilterChipsV3(frame, counts, countHorde, countAlliance)
    if not frame or not frame.filterChips then return end
    local singleFaction = (countHorde == 0) or (countAlliance == 0)
    local prevVisible = nil
    for i, chip in ipairs(frame.filterChips) do
        local cnt = counts[i] or 0
        local isFactionChip = (i == 2 or i == 3)
        local shouldHide = false
        if i ~= 1 and not chip.isActive then
            if cnt == 0 then
                shouldHide = true
            elseif isFactionChip and singleFaction then
                shouldHide = true
            end
        end
        if shouldHide then
            chip:Hide()
        else
            chip:ClearAllPoints()
            if not prevVisible then
                chip:SetPoint("LEFT", frame.filterChipsBar, "LEFT", 0, 0)
            else
                chip:SetPoint("LEFT", prevVisible, "RIGHT", 6, 0)
            end
            chip:Show()
            prevVisible = chip
        end
    end

    if frame.btnSort and frame.btnSort.label then
        local txt = frame.btnSort.label:GetText() or ""
        txt = txt:gsub(" ▾$", " [v]")
        frame.btnSort.label:SetText(txt)
    end

    if frame.btnShowHidden then
        local showH = self.GetShowHiddenAlts and self:GetShowHiddenAlts()
        local hiddenCnt = self.GetHiddenAltsCount and self:GetHiddenAltsCount() or 0
        if hiddenCnt == 0 and not showH then
            frame.btnShowHidden:Hide()
        end
    end
end

function ForeverAlts:RestoreLegacyFilterChips(frame)
    if not frame or not frame.filterChips then return end
    local prev = nil
    for _, chip in ipairs(frame.filterChips) do
        chip:ClearAllPoints()
        if not prev then
            chip:SetPoint("LEFT", frame.filterChipsBar, "LEFT", 0, 0)
        else
            chip:SetPoint("LEFT", prev, "RIGHT", 6, 0)
        end
        chip:Show()
        prev = chip
    end
end

-- ----------------------------------------------------------------------------
-- 3. Single Status Pill Helper ("Train <Prof>" uses warn/amber — NEVER red)
-- ----------------------------------------------------------------------------
function ForeverAlts:ComputeOverviewStatusPill(char, rested, isCappedOrWasting, wastedSec, restedIgnored, isTopNextUp)
    if restedIgnored then
        return { text = "Bank Alt", variant = "muted" }
    end
    if isCappedOrWasting and wastedSec and wastedSec > 0 then
        return { text = "Wasting XP", variant = "danger" }
    end
    if isCappedOrWasting then
        return { text = "Capped", variant = "warn" }
    end
    if self.GetCharacterCooldownSummary then
        local cdSum = self:GetCharacterCooldownSummary(char)
        if cdSum and cdSum.ready and cdSum.ready[1] then
            return { text = cdSum.ready[1].label, variant = "ready" }
        end
    end
    local mNudge = self.GetCharacterMailNudge and self:GetCharacterMailNudge(char)
    if mNudge and mNudge.urgent then
        local dStr = (mNudge.daysLeft < 1.0) and string.format("%.0fh", math.max(1, mNudge.daysLeft * 24)) or string.format("%dd", math.floor(mNudge.daysLeft + 0.5))
        return { text = "Mail " .. dStr, variant = "danger" }
    end
    if self.GetCharacterProfessionWarnings then
        local pWarns = self:GetCharacterProfessionWarnings(char)
        if pWarns and pWarns[1] and pWarns[1].kind == "capped" then
            local profWord = tostring(pWarns[1].tag or ""):match("^(%S+)") or "Prof"
            return { text = "Train " .. profWord, variant = "warn" }
        end
    end
    if mNudge then
        local dStr = (mNudge.daysLeft < 1.0) and string.format("%.0fh", math.max(1, mNudge.daysLeft * 24)) or string.format("%dd", math.floor(mNudge.daysLeft + 0.5))
        return { text = "Mail " .. dStr, variant = "info" }
    end
    if isTopNextUp and rested and not rested.isMaxLevel then
        return { text = "Next up", variant = "info" }
    end
    return nil
end

-- ----------------------------------------------------------------------------
-- 4. Clean Overview Row v3 (no [CITY], single status pill, clear subline)
-- ----------------------------------------------------------------------------
function ForeverAlts:RenderOverviewRowV3(row, char, ctx)
    local cr, cg, cb = ctx.cr, ctx.cg, ctx.cb
    local mutedR, mutedG, mutedB = ctx.mutedR, ctx.mutedG, ctx.mutedB
    local textR, textG, textB = ctx.textR, ctx.textG, ctx.textB
    local warnR, warnG, warnB = ctx.warnR, ctx.warnG, ctx.warnB
    local fillR, fillG, fillB = ctx.fillR, ctx.fillG, ctx.fillB
    local restedIgnored = ctx.restedIgnored
    local rested = ctx.rested
    local isCappedOrWasting = ctx.isCappedOrWasting
    local wastedSec = ctx.wastedSec
    local wastedXP = ctx.wastedXP
    local timeStr = ctx.timeStr
    local singleFaction = ctx.singleFaction
    local isTopNextUp = ctx.isTopNextUp

    -- Name line: drop [CITY]/[INN]; keep [WILD!] only when losing rest in the wild
    if row.nameLine then
        self:SetWidgetFont(row.nameLine, 15, "")
        row.nameLine:ClearAllPoints()
        row.nameLine:SetPoint("TOPLEFT", row.classRing, "TOPRIGHT", 12, 2)
        row.nameLine:SetPoint("RIGHT", row, "LEFT", 308, 0)
        local displayName = char.name or "Unknown"
        local tags = {}
        local rs, isSF = self:GetCharacterRuleset(char)
        if rs ~= "NORMAL" or isSF then
            local rsLbl = isSF and (rs == "HARDCORE" and "HC·SF" or (rs .. "·SF")) or rs
            tags[#tags + 1] = "|cffffb547[" .. rsLbl .. "]|r"
        end
        local parkTag = self.GetRestParkStatus and self:GetRestParkStatus(char)
        if parkTag == "WILD!" and not restedIgnored then
            tags[#tags + 1] = "|cffff4d4d[WILD!]|r"
        end
        if char.hidden then
            tags[#tags + 1] = "|cff888888[HIDDEN]|r"
        end
        row.nameLine:SetText(#tags > 0 and (displayName .. " " .. table.concat(tags, " ")) or displayName)
        row.nameLine:SetTextColor(cr, cg, cb)
        row.nameLine:Show()
    end

    -- Subline: Location · Prof1 rank, Prof2 rank (omit single-faction noise)
    if row.subLine then
        self:SetWidgetFont(row.subLine, 12, "")
        row.subLine:ClearAllPoints()
        row.subLine:SetPoint("BOTTOMLEFT", row.classRing, "BOTTOMRIGHT", 12, -2)
        row.subLine:SetPoint("RIGHT", row, "LEFT", 308, 0)
        local parts = {}
        local loc = ShortLocation(char.location)
        if loc then parts[#parts + 1] = loc end
        local profs = FormatProfSummary(char)
        if profs then
            parts[#parts + 1] = profs
        else
            local cls = char.class or char.className or char.classFile or ""
            if cls ~= "" then parts[#parts + 1] = cls end
        end
        if not singleFaction then
            local fac = char.faction or (self.InferFaction and self:InferFaction(char)) or ""
            if fac ~= "" then parts[#parts + 1] = fac end
        end
        row.subLine:SetText(table.concat(parts, " · "))
        row.subLine:SetTextColor(mutedR, mutedG, mutedB)
        row.subLine:Show()
    end

    -- Time-to-cap text (ASCII ~ instead of ≈, no redundant nudgeLine)
    if row.betaRateText then
        self:SetWidgetFont(row.betaRateText, 13, "")
        row.betaRateText:ClearAllPoints()
        row.betaRateText:SetPoint("LEFT", row, "LEFT", 448, 0)
        row.betaRateText:SetPoint("RIGHT", row, "LEFT", 580, 0)
        if restedIgnored then
            row.betaRateText:SetText("—")
            row.betaRateText:SetTextColor(mutedR, mutedG, mutedB)
        elseif rested and not rested.isMaxLevel then
            if isCappedOrWasting then
                if wastedSec and wastedSec > 0 then
                    row.betaRateText:SetText(string.format("Cap %s (~%s lost)", timeStr or "", self:FormatNumber(wastedXP or 0)))
                    row.betaRateText:SetTextColor(warnR, warnG, warnB)
                else
                    row.betaRateText:SetText("At cap")
                    row.betaRateText:SetTextColor(fillR, fillG, fillB)
                end
            else
                local tc = rested.timeLeftStr or "---"
                if tc == "---" or tc == "" then
                    row.betaRateText:SetText("—")
                    row.betaRateText:SetTextColor(mutedR, mutedG, mutedB)
                elseif tc:sub(1, 1) == "~" then
                    row.betaRateText:SetText("~" .. tc:sub(2))
                    row.betaRateText:SetTextColor(textR, textG, textB)
                else
                    row.betaRateText:SetText("Caps " .. tc)
                    row.betaRateText:SetTextColor(textR, textG, textB)
                end
            end
        elseif rested and rested.isMaxLevel then
            row.betaRateText:SetText("Max level")
            row.betaRateText:SetTextColor(mutedR, mutedG, mutedB)
        else
            row.betaRateText:SetText("—")
            row.betaRateText:SetTextColor(mutedR, mutedG, mutedB)
        end
        row.betaRateText:Show()
    end

    if row.nudgeLine then
        row.nudgeLine:SetText("")
        row.nudgeLine:Hide()
    end

    -- Single clean status pill
    local pillInfo = self:ComputeOverviewStatusPill(char, rested, isCappedOrWasting, wastedSec, restedIgnored, isTopNextUp)
    if row.statusPill then
        if pillInfo then
            local tok = pillInfo.variant or "muted"
            local pr, pg, pb = self:Hex(tok)
            if self.ApplyTemplate then
                self:ApplyTemplate(row.statusPill, "raised", {
                    bgToken = tok,
                    bgAlpha = 0.16,
                    borderToken = tok,
                    borderAlpha = 0.72,
                })
            end
            row.statusPill:ClearAllPoints()
            row.statusPill:SetPoint("LEFT", row, "LEFT", 588, 0)
            row.statusPill:SetHeight(22)
            if row.statusPillText then
                self:SetWidgetFont(row.statusPillText, 12, "")
                row.statusPillText:SetText(pillInfo.text)
                row.statusPillText:SetTextColor(pr, pg, pb)
                local w = (row.statusPillText.GetStringWidth and row.statusPillText:GetStringWidth()) or 52
                row.statusPill:SetWidth(math.max(66, math.floor(w + 18)))
            end
            row.statusPill.variant = tok
            row.statusPill:Show()
        else
            row.statusPill.variant = nil
            row.statusPill:Hide()
        end
    end
end
