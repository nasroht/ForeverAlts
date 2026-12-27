-- ============================================================================
-- ForeverAlts: Phase 3 Unified Action Center
-- File: ui/tabs_action_center.lua
-- Combines actionable items from across the entire roster into one screen:
--   1. Rested XP Capped / Wasting alts (excluding Bank Alts)
--   2. Profession Training Ready (with faction-aware trainer locations)
--   3. Ready Trade Cooldowns
--   4. Unread & Expiring Mail
--   5. Active Raid Lockouts
-- When clear, displays a meaningful "All clear" EmptyState with the next
-- upcoming milestone. Zero OnUpdate, zero event registrations, full pooling.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

local function FormatDaysOrHours(daysLeft)
    if not daysLeft then return "?" end
    if daysLeft < 1.0 then
        return string.format("%.0fh", math.max(1, daysLeft * 24))
    end
    return string.format("%dd", math.floor(daysLeft + 0.5))
end

local function FormatDurationShort(sec)
    if not sec or sec <= 0 then return "0m" end
    local d = math.floor(sec / 86400)
    local h = math.floor((sec % 86400) / 3600)
    local m = math.floor((sec % 3600) / 60)
    if d > 0 then return string.format("%dd %dh", d, h) end
    if h > 0 then return string.format("%dh %dm", h, m) end
    return string.format("%dm", math.max(1, m))
end

-- ----------------------------------------------------------------------------
-- 1. Read-Only Action Center Model Builder
-- ----------------------------------------------------------------------------
function ForeverAlts:BuildActionCenterModel(nowOverride)
    local now = nowOverride or time()
    local chars = self.GetCharactersList and self:GetCharactersList() or {}

    local restedItems = {}
    local trainItems = {}
    local cdItems = {}
    local mailItems = {}
    local lockItems = {}
    local urgentCount = 0

    local soonestSec = math.huge
    local nextUpcoming = nil

    for _, char in ipairs(chars) do
        if char and not char.hidden then
            local name = char.name or char.fullName or "Alt"
            local faction = char.faction or (self.InferFaction and self:InferFaction(char)) or "Alliance"
            local loc = char.location and char.location ~= "" and char.location:gsub(" %(.-%)", "") or nil

            -- 1. Rested XP Capped / Wasting (Bank Alts excluded)
            local restedIgnored = self.IsRestedIgnored and self:IsRestedIgnored(char)
            if not restedIgnored and self.GetRestedData then
                local r = self:GetRestedData(char, false, nowOverride)
                if r and not r.isMaxLevel then
                    local wastedSec, wastedXP, _, timeStr = 0, 0, nil, nil
                    if self.GetRestedWaste then
                        local w1, w2, w3, w4 = self:GetRestedWaste(char, nowOverride, r)
                        wastedSec, wastedXP, timeStr = w1 or 0, w2 or 0, (w3 and w4) or w4
                    end
                    if wastedSec > 0 then
                        urgentCount = urgentCount + 1
                        restedItems[#restedItems + 1] = {
                            char = char,
                            title = string.format("%s — Rested XP wasting", name),
                            sub = string.format("Capped %s ago (~%s XP lost)%s", timeStr or "", self:FormatNumber(wastedXP or 0), loc and (" · " .. loc) or ""),
                            right = "Play now",
                            accent = "danger",
                            targetTab = 1,
                        }
                    elseif r.isFull then
                        restedItems[#restedItems + 1] = {
                            char = char,
                            title = string.format("%s — At rested cap", name),
                            sub = string.format("%d%% rested available%s", math.floor((r.maxPercent or 150)), loc and (" · " .. loc) or ""),
                            right = "Capped",
                            accent = "warn",
                            targetTab = 1,
                        }
                    elseif r.timeLeftSec and r.timeLeftSec > 0 and r.timeLeftSec < soonestSec then
                        soonestSec = r.timeLeftSec
                        local cleanStr = tostring(r.timeLeftStr or FormatDurationShort(r.timeLeftSec)):gsub("^~", "")
                        nextUpcoming = string.format("Next upcoming: %s reaches rested cap in %s.", name, cleanStr)
                    end
                end
            end

            -- 2. Profession Training Ready (Primary & Secondary)
            if self.GetProfessionMilestoneInfo and char.professions then
                local profGroups = { char.professions.primary, char.professions.secondary }
                for _, grp in ipairs(profGroups) do
                    if type(grp) == "table" then
                        for _, p in ipairs(grp) do
                            local m = self:GetProfessionMilestoneInfo(char, p)
                            if m and m.isCappedAtCurrentRank and m.canTrainNext then
                                local trainer = self.GetProfessionTrainerLocations and self:GetProfessionTrainerLocations(p.name, m.nextRankTitle, faction)
                                local subTxt
                                if trainer and trainer ~= "" then
                                    subTxt = string.format("Next: %s (%s)", m.nextRankTitle or "upgrade", trainer)
                                else
                                    subTxt = string.format("Ready for %s rank%s", m.nextRankTitle or "next", loc and (" · " .. loc) or "")
                                end
                                trainItems[#trainItems + 1] = {
                                    char = char,
                                    title = string.format("%s — %s %d/%d", name, p.name or "Profession", p.rank or 0, p.maxRank or 0),
                                    sub = subTxt,
                                    right = "Train " .. (m.abbr or ""),
                                    accent = "warn",
                                    targetTab = 4,
                                }
                            end
                        end
                    end
                end
            end

            -- 3. Ready Trade Cooldowns
            if self.GetCharacterCooldownSummary then
                local cdSum = self:GetCharacterCooldownSummary(char, now)
                if cdSum and cdSum.ready then
                    for _, rCd in ipairs(cdSum.ready) do
                        cdItems[#cdItems + 1] = {
                            char = char,
                            title = string.format("%s — %s", name, rCd.label or "Cooldown ready"),
                            sub = string.format("Available to craft now%s", loc and (" · " .. loc) or ""),
                            right = "Ready",
                            accent = "ready",
                            targetTab = 6,
                        }
                    end
                end
            end

            -- 4. Unread & Expiring Mail
            if self.GetCharacterMailNudge then
                local mn = self:GetCharacterMailNudge(char, now)
                if mn then
                    local dStr = FormatDaysOrHours(mn.daysLeft)
                    local acc = mn.urgent and "danger" or (mn.warning and "warn" or "info")
                    if mn.urgent then urgentCount = urgentCount + 1 end
                    mailItems[#mailItems + 1] = {
                        char = char,
                        title = string.format("%s — %d unread mail", name, mn.count or 1),
                        sub = string.format("Expires in %s%s", dStr, loc and (" · " .. loc) or ""),
                        right = mn.urgent and ("Expires " .. dStr) or ("Mail " .. dStr),
                        accent = acc,
                        targetTab = 7,
                    }
                end
            end

            -- 5. Active Raid Lockouts (unexpired)
            if type(char.lockouts) == "table" then
                for raidName, data in pairs(char.lockouts) do
                    local resetAt = (type(data) == "table" and data.resetTime) or data
                    local rem = (tonumber(resetAt) or 0) - now
                    if rem > 0 then
                        lockItems[#lockItems + 1] = {
                            char = char,
                            title = string.format("%s — %s locked", name, tostring(raidName)),
                            sub = string.format("Resets in %s", FormatDurationShort(rem)),
                            right = "In " .. FormatDurationShort(rem),
                            accent = "info",
                            targetTab = 6,
                        }
                    end
                end
            end
        end
    end

    local sections = {}
    if #restedItems > 0 then
        sections[#sections + 1] = { key = "rested", title = string.format("RESTED XP (%d)", #restedItems), items = restedItems }
    end
    if #trainItems > 0 then
        sections[#sections + 1] = { key = "training", title = string.format("PROFESSION TRAINING (%d)", #trainItems), items = trainItems }
    end
    if #cdItems > 0 then
        sections[#sections + 1] = { key = "cooldowns", title = string.format("READY COOLDOWNS (%d)", #cdItems), items = cdItems }
    end
    if #mailItems > 0 then
        sections[#sections + 1] = { key = "mail", title = string.format("INBOX & EXPIRING MAIL (%d)", #mailItems), items = mailItems }
    end
    if #lockItems > 0 then
        sections[#sections + 1] = { key = "lockouts", title = string.format("ACTIVE LOCKOUTS (%d)", #lockItems), items = lockItems }
    end

    local totalCount = #restedItems + #trainItems + #cdItems + #mailItems + #lockItems
    return {
        totalCount = totalCount,
        urgentCount = urgentCount,
        counts = {
            rested = #restedItems,
            training = #trainItems,
            cooldowns = #cdItems,
            mail = #mailItems,
            lockouts = #lockItems,
        },
        sections = sections,
        nextUpcoming = nextUpcoming,
    }
end

-- ----------------------------------------------------------------------------
-- 2. Lazy Panel Builder & Pooled Renderer
-- ----------------------------------------------------------------------------
function ForeverAlts:GetActionCenterPanel()
    local mf = self:GetMainFrame()
    return mf and mf.actionCenterPanel or nil
end

function ForeverAlts:CreateActionCenterPanel()
    local mf = self:GetMainFrame()
    if not mf then return nil end
    if mf.actionCenterPanel then return mf.actionCenterPanel end

    local rk = self.RoutingKit
    if not rk then return nil end

    local p = CreateFrame("Frame", "ForeverAltsActionCenterPanel", mf, BackdropTemplateMixin and "BackdropTemplate" or nil)
    p:SetPoint("TOPLEFT", mf.mainCol or mf.sidebar, "TOPLEFT", 0, 0)
    p:SetPoint("BOTTOMRIGHT", mf.mainCol or mf, "BOTTOMRIGHT", 0, 0)
    p:Hide()

    local hdr = rk.Header(p, { height = 56 })
    hdr:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -12)
    hdr:SetPoint("TOPRIGHT", p, "TOPRIGHT", -16, -12)
    p.header = hdr

    local scrollWrap = CreateFrame("Frame", "ForeverAltsActionCenterScrollWrap", p)
    scrollWrap:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 0, -8)
    scrollWrap:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -16, 12)
    p.scrollWrap = scrollWrap

    local emptyState = rk.EmptyState(p, { height = 152 })
    emptyState:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 0, -24)
    emptyState:SetPoint("TOPRIGHT", hdr, "BOTTOMRIGHT", 0, -24)
    emptyState:Hide()
    p.emptyState = emptyState

    p.sectionLabels = {}
    p.rowPool = rk.Pool.New(function(parent)
        return rk.Row(parent, nil, { height = 46 })
    end, function(row)
        row:Hide()
        row._acItem = nil
    end)

    mf.actionCenterPanel = p
    return p
end

function ForeverAlts:RenderActionCenterPanel(modelOverride)
    local p = self:GetActionCenterPanel() or self:CreateActionCenterPanel()
    if not p then return end

    if self.ApplyTemplate then
        self:ApplyTemplate(p, "panel")
    end

    local model = modelOverride or self:BuildActionCenterModel()
    p._lastModel = model

    local subParts = {
        string.format("%d rested", model.counts.rested),
        string.format("%d train", model.counts.training),
        string.format("%d CDs", model.counts.cooldowns),
        string.format("%d mail", model.counts.mail),
    }
    if model.counts.lockouts > 0 then
        subParts[#subParts + 1] = string.format("%d locks", model.counts.lockouts)
    end

    local headline
    if model.totalCount == 0 then
        headline = "Everything is clear right now."
    elseif model.totalCount == 1 then
        headline = "1 thing needs your attention today."
    else
        headline = string.format("%d things need your attention today.", model.totalCount)
    end
    p.header:SetContent(headline, table.concat(subParts, " · "), "Plan 2h Session", function()
        if ForeverAlts.ExecutePromptCommand then
            ForeverAlts:ExecutePromptCommand("plan 2")
        end
    end)

    -- Release pooled rows and hide previous section headers
    p.rowPool:ReleaseAll()
    for _, sl in ipairs(p.sectionLabels) do
        sl:Hide()
    end

    if model.totalCount == 0 then
        p.scrollWrap:Hide()
        if self.IsPolishV3Enabled and self:IsPolishV3Enabled() and self.IsFirstRunRoster and self:IsFirstRunRoster() then
            p.emptyState:SetContent(
                "Welcome to ForeverAlts",
                "Log into each alt once so ForeverAlts can track rested XP, professions, mail, and bags.",
                "Tip: Type /falts help or click Commands at the top anytime.",
                "Open Quick Guide",
                function()
                    if ForeverAlts.ShowQuickGuide then
                        ForeverAlts:ShowQuickGuide()
                    elseif ForeverAlts.SwitchTab then
                        ForeverAlts:SwitchTab(1)
                    end
                end
            )
        else
            p.emptyState:SetContent(
                "All clear",
                "No capped alts, training-ready professions, ready cooldowns, or expiring mail.",
                model.nextUpcoming,
                nil,
                nil
            )
        end
        p.emptyState:Show()
        return
    end

    p.emptyState:Hide()
    p.scrollWrap:Show()

    local rk = self.RoutingKit
    local br, bg, bb = self:Hex("brand")
    local y = 0
    local secIdx = 0

    for _, sec in ipairs(model.sections) do
        secIdx = secIdx + 1
        local sl = p.sectionLabels[secIdx]
        if not sl then
            sl = p.scrollWrap:CreateFontString(nil, "OVERLAY")
            if rk and rk.ApplyFont then
                rk.ApplyFont(sl, 12, "")
            end
            sl:SetJustifyH("LEFT")
            p.sectionLabels[secIdx] = sl
        end
        sl:ClearAllPoints()
        sl:SetPoint("TOPLEFT", p.scrollWrap, "TOPLEFT", 2, -y)
        sl:SetText(sec.title)
        sl:SetTextColor(br, bg, bb)
        sl:Show()
        y = y + 20

        for _, item in ipairs(sec.items) do
            local row = p.rowPool:Acquire(p.scrollWrap)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", p.scrollWrap, "TOPLEFT", 0, -y)
            row:SetPoint("TOPRIGHT", p.scrollWrap, "TOPRIGHT", 0, -y)
            row:SetAccent(item.accent)
            row:SetContent(item.title, item.sub, item.right)
            row:SetTooltip(item.title, item.sub, "Click to jump to this character's tab.")
            row._acItem = item
            row:SetHandler(function(rSelf)
                local it = rSelf._acItem
                if not it then return end
                if it.char then
                    ForeverAlts.selectedCharKey = it.char.fullName or it.char.name
                end
                if it.targetTab and ForeverAlts.SwitchTab then
                    ForeverAlts:SwitchTab(it.targetTab)
                end
            end)
            row:Show()
            y = y + 50
        end
        y = y + 10
    end
end
