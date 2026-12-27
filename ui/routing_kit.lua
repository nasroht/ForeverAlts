-- ============================================================================
-- ForeverAlts: Shared Routing UI Kit & Plain-Language Copy
-- File: ui/routing_kit.lua
-- Clean-room, zero-dependency pooled primitives built on theme.lua tokens.
-- Loads AFTER ui/widgets.lua and BEFORE ui.lua — resolve SetWidgetFont,
-- PlayRetroSound, CreateRetroButton, and GetClassColor lazily inside calls.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

-- ----------------------------------------------------------------------------
-- WP5: Centralized Plain-Language Copy Table (no raw codes, no jargon)
-- ----------------------------------------------------------------------------
ForeverAlts.ROUTING_COPY = {
    materials = {
        cloth         = "Cloth",
        herbs         = "Herbs",
        ore           = "Ore",
        leather       = "Leather",
        ench          = "Enchanting Mats",
        trade_misc    = "Gems & Misc",
        boe           = "BoE Gear",
        lockbox       = "Lockboxes",
        cooking       = "Cooking",
        firstaid      = "First Aid",
        scrolls       = "Mage Scrolls",
        bank_overflow = "Bank Overflow",
        overflow      = "Bank Overflow",
    },
    tiers = {
        CORE       = "Core",
        RESERVE    = "Reserve",
        BANK       = "Bank",
        UNASSIGNED = "Unassigned",
    },
    planners = {
        consumables = "Consumables planner",
        bags        = "Bag upgrade planner",
    },
    buckets = {
        STOCKED  = "Stocked",
        INCOMING = "Incoming",
        WAITING  = "Waiting",
        NA       = "N/A",
    },
    routeSources = {
        explicit   = "Assigned",
        profession = "Profession",
        overflow   = "Bank overflow",
        none       = "No one assigned",
    },
    warnings = {
        NO_CLAIMANT              = "no one assigned",
        BANK_MISSING             = "no bank alt",
        CONFLICT_EXPLICIT        = "shared assignment",
        EXPLICIT_OVER_PROFESSION = "overrides crafter",
        LEGACY_OVERCLAIM         = "keyword overlap",
        HIDDEN_AUTO              = "auto from profession",
        CLASS_FALLBACK           = "class fallback",
    },
    mail = {
        title               = "Mail Routing Map",
        view_map            = "Map",
        view_list           = "List",
        view_map_tip        = "Visual map where clicking any material or destination lets you assign who handles it.",
        view_list_tip       = "Classic character table and summary banner.",
        summary_ok          = "Everything has a home.",
        summary_missing_one = "1 material has no one assigned: %s",
        summary_missing_n   = "%d materials have no one assigned: %s",
        trace_label         = "Find item:",
        trace_btn           = "Trace",
        trace_clear         = "Clear",
        trace_prompt        = "Enter an item ID or link to highlight its path. Click a destination to edit.",
        legend              = "Down: no match, keep checking. Right: matched, stop. Every match is checked: never to self, never cross-faction.",
        no_match            = "no match",
        entry_label         = "Item in your bags (%d items)",
        details_btn         = "Details",
        details_title       = "Material Assignments",
        col_material        = "Material",
        col_dest            = "Goes to",
        col_source          = "How",
        col_others          = "Also eligible",
        col_notes           = "Notes",
        bank_missing        = "No bank alt configured; unmatched items stay in bags.",
        click_to_edit_tip   = "Click to choose who handles this material.",
    },
    picker = {
        title_fmt         = "Who handles %s?",
        close_tip         = "Close picker (Esc).",
        current           = "Current",
        takes_over        = "Would take over",
        loses_tier_fmt    = "Would lose to %s (higher tier)",
        loses_level_fmt   = "Would lose to %s (higher level)",
        ineligible        = "Not eligible",
        remove_others_fmt = "Also remove from other alts (%d)",
        remove_others_tip = "Clears manual assignments for this material on other alts when you pick a new handler.",
        use_default       = "Use profession default",
        use_default_tip   = "Removes all manual assignments for this material so profession auto-detection applies.",
        confirm_clear_fmt = "Clear manual %s assignment on %d alt(s)?",
        confirm           = "Confirm",
        cancel            = "Cancel",
        empty_roster      = "No characters found.",
        row_click_tip     = "Click to assign or unassign this material.",
    },
    consumables = {
        header_all_stocked = "Every eligible alt is stocked for %s.",
        header_short_one   = "1 alt is short on %s. %s can fix %d right now.",
        header_short_many  = "%d alts are short on %s. %s can fix %d right now.",
        header_short_none  = "%d alts are short on %s. %s has no spare stock to send right now.",
        header_next_hint   = "Next: log into %s (%d pkg, %d items)",
        header_no_hint     = "No other alt has outbound packages for this category.",
        header_paused      = "Auto-send is paused.",
        header_can_send    = "Ready to send %d item(s) across %d stack(s) in %s.",
        fill_mail_fmt      = "Fill mail (%d stacks)",
        fill_mail_tip      = "Stages the next outbound consumables mail package in the open mailbox.",
        priority_tip       = "Priority: tier, then next to play, then level.",
        stocked            = "Stocked",
        incoming_from_fmt  = "%d stacks from %s",
        waiting_fmt        = "Waiting: %s",
        more_fmt           = "+%d more",
        show_less          = "Show less",
        find_sources       = "Find sources",
        find_sources_tip   = "Check which other alt has spare stock for this character.",
        best_source_fmt    = "Best: %s (%d items)",
        also_source_fmt    = " · Also: %s",
        no_source          = "No other alt has spare stock",
        why                = "Why?",
        why_tip            = "Open the full routing map on the Consumables view.",
        open_map           = "Map",
        open_map_tip       = "Open the full Mail & Consumables routing map window.",
        legend_have        = "In bags",
        legend_incoming    = "Incoming",
        stocked_more_one   = "1 more alt is fully stocked",
        stocked_more_n     = "%d more alts are fully stocked",
        stocked_hide_one   = "Hide 1 stocked alt",
        stocked_hide_n     = "Hide %d stocked alts",
        no_supply_label    = "no supply",
        empty_act          = "All eligible alts are stocked for this category.",
        plan_as_you        = "Plan as: You (%s)",
        plan_as_alt        = "Plan as: %s",
        plan_as_tip        = "Click to preview what another alt would mail without logging into them.",
        flow_title         = "Outbound Flow (item -> alt, width = quantity)",
        flow_empty         = "No outbound packages from this sender.",
        flow_more_fmt      = "+%d more flows in list",
        waiting_title      = "Waiting on supply",
        waiting_empty      = "None — every shortfall is incoming or stocked.",
        waiting_more_fmt   = "+%d more waiting alts",
        bank_sale_fmt      = "Bank sale: %d",
    },
    window = {
        title       = "FOREVERALTS :: ROUTING MAP",
        tab_mail    = "Mail",
        tab_cons    = "Consumables",
        btn_refresh = "Refresh",
        btn_close   = "Close",
        refresh_tip = "Re-read live bags and routing state.",
        close_tip   = "Close the routing map window (Esc).",
        mail_tip    = "Show the step-by-step mail routing map.",
        cons_tip    = "Show the consumables flow diagram and waiting list.",
        details_tip = "Toggle the detailed material assignments table.",
    },
}

-- ----------------------------------------------------------------------------
-- RoutingKit Shared Primitives
-- ----------------------------------------------------------------------------
local RoutingKit = ForeverAlts.RoutingKit or {}
ForeverAlts.RoutingKit = RoutingKit

local DEFAULT_FONT = "Fonts\\FRIZQT__.TTF"
local WHITE_TEX = "Interface\\Buttons\\WHITE8X8"
local CLASS_ATLAS = "Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES"

local READY_ICONS = {
    ok     = "Interface\\RAIDFRAME\\ReadyCheck-Ready",
    info   = "Interface\\RAIDFRAME\\ReadyCheck-Waiting",
    warn   = "Interface\\RAIDFRAME\\ReadyCheck-Waiting",
    danger = "Interface\\RAIDFRAME\\ReadyCheck-NotReady",
}

local VARIANT_TOKENS = {
    ok     = "ready",
    info   = "info",
    warn   = "warn",
    danger = "danger",
    muted  = "muted",
}

function RoutingKit.GetTokens()
    if ForeverAlts.GetTokens then
        return ForeverAlts:GetTokens()
    end
    return ForeverAlts.TOKENS
end

function RoutingKit.TokenHex(tokenName)
    local tokens = RoutingKit.GetTokens()
    local raw = (tokens and tokens[tokenName]) or (ForeverAlts.TOKENS and ForeverAlts.TOKENS[tokenName]) or "E2E8F0"
    if type(raw) ~= "string" then
        raw = "E2E8F0"
    end
    raw = raw:gsub("^#", ""):gsub("^|c%x%x", "")
    return raw:lower()
end

function RoutingKit.HexRGBA(tokenName, alpha)
    if ForeverAlts.Hex then
        return ForeverAlts:Hex(tokenName, alpha)
    end
    return 1, 1, 1, alpha or 1
end

function RoutingKit.Snap(val, frame)
    if ForeverAlts.PixelSnap then
        return ForeverAlts:PixelSnap(val, frame)
    end
    return val
end

function RoutingKit.ApplyFont(fs, size, flags, kind)
    if not fs then return end
    local tokens = RoutingKit.GetTokens()
    local minFont = (tokens and tokens.font and tokens.font.small) or 12
    local finalSize = tonumber(size) or minFont
    if finalSize < minFont then
        finalSize = minFont
    end
    if ForeverAlts.SetWidgetFont then
        ForeverAlts:SetWidgetFont(fs, finalSize, flags or "", kind)
    elseif fs.SetFont then
        local ok = pcall(fs.SetFont, fs, DEFAULT_FONT, finalSize, flags or "")
        if not ok then
            pcall(fs.SetFont, fs, DEFAULT_FONT, finalSize, "")
        end
    end
end

function RoutingKit.ClassColor(classFile)
    if ForeverAlts.GetClassColor then
        local r, g, b, hex = ForeverAlts:GetClassColor(classFile)
        if r and g and b then
            return r, g, b, (hex or RoutingKit.TokenHex("text"))
        end
    end
    local r, g, b = RoutingKit.HexRGBA("text", 1)
    return r, g, b, RoutingKit.TokenHex("text")
end

function RoutingKit.ColorTex(tex, r, g, b, a)
    if not tex then return end
    if tex.SetColorTexture then
        pcall(tex.SetColorTexture, tex, r, g, b, a or 1)
    else
        if tex.SetTexture then pcall(tex.SetTexture, tex, WHITE_TEX) end
        if tex.SetVertexColor then pcall(tex.SetVertexColor, tex, r, g, b, a or 1) end
    end
end

function RoutingKit.PlaceRect(tex, parent, x, yTop, w, h, r, g, b, a)
    if not tex then return end
    if w <= 0 or h <= 0 then
        tex:Hide()
        return
    end
    tex:ClearAllPoints()
    tex:SetPoint("TOPLEFT", parent, "TOPLEFT", RoutingKit.Snap(x, parent), RoutingKit.Snap(-yTop, parent))
    tex:SetSize(RoutingKit.Snap(w, parent), RoutingKit.Snap(h, parent))
    RoutingKit.ColorTex(tex, r, g, b, a)
    tex:Show()
end

function RoutingKit.AttachDynamicTooltip(widget, anchor)
    if not widget or widget._rkTipAttached then return end
    widget._rkTipAttached = true
    if ForeverAlts.AttachTooltip then
        ForeverAlts:AttachTooltip(
            widget,
            function(sSelf) return sSelf._rkTipTitle end,
            function(sSelf) return sSelf._rkTipBody end,
            function(sSelf) return sSelf._rkTipNote end,
            anchor or "ANCHOR_TOP"
        )
    end
    function widget:SetTooltip(title, body, note)
        self._rkTipTitle = title
        self._rkTipBody = body
        self._rkTipNote = note
    end
end

-- ----------------------------------------------------------------------------
-- Tiny Acquire / ReleaseAll Pool
-- ----------------------------------------------------------------------------
local Pool = {}
RoutingKit.Pool = Pool

function Pool.New(createFn, resetFn)
    local p = {
        active = {},
        free = {},
        _createFn = createFn,
        _resetFn = resetFn,
    }
    function p:Acquire(...)
        local item = table.remove(self.free)
        if not item then
            item = self._createFn(...)
        end
        self.active[#self.active + 1] = item
        return item
    end
    function p:ReleaseAll()
        for i = #self.active, 1, -1 do
            local item = self.active[i]
            if self._resetFn then
                self._resetFn(item)
            end
            if item and item.Hide then
                item:Hide()
            end
            self.free[#self.free + 1] = item
            self.active[i] = nil
        end
    end
    function p:CountActive()
        return #self.active
    end
    function p:CountTotal()
        return #self.active + #self.free
    end
    return p
end

-- ----------------------------------------------------------------------------
-- Card (ApplyTemplate row / raised frame)
-- ----------------------------------------------------------------------------
function RoutingKit.Card(parent, pool, kind)
    local function CreateCard(p, k)
        local tokens = RoutingKit.GetTokens()
        local minH = (tokens and tokens.minClick) or 28
        local card = CreateFrame("Frame", nil, p, BackdropTemplateMixin and "BackdropTemplate" or nil)
        card:SetHeight(math.max(minH, (tokens and tokens.rowH) or 52))
        if ForeverAlts.ApplyTemplate then
            ForeverAlts:ApplyTemplate(card, k or "row")
        end
        card:EnableMouse(true)
        RoutingKit.AttachDynamicTooltip(card, "ANCHOR_TOP")
        return card
    end

    local card
    if pool then
        card = pool:Acquire(parent, kind)
    else
        card = CreateCard(parent, kind)
    end
    if card and ForeverAlts.ApplyTemplate and kind then
        ForeverAlts:ApplyTemplate(card, kind)
    end
    return card
end

-- ----------------------------------------------------------------------------
-- Pill (Status chip with text label + optional Classic ReadyCheck icon)
-- ----------------------------------------------------------------------------
function RoutingKit.Pill(parent, pool)
    local function CreatePill(p)
        local tokens = RoutingKit.GetTokens()
        local pill = CreateFrame("Frame", nil, p, BackdropTemplateMixin and "BackdropTemplate" or nil)
        pill:SetSize(96, 22)
        pill:EnableMouse(true)

        local icon = pill:CreateTexture(nil, "OVERLAY")
        icon:SetSize(12, 12)
        icon:SetPoint("LEFT", pill, "LEFT", 6, 0)
        icon:Hide()
        pill.icon = icon

        local lbl = pill:CreateFontString(nil, "OVERLAY")
        RoutingKit.ApplyFont(lbl, (tokens and tokens.font and tokens.font.small) or 12, "")
        lbl:SetPoint("LEFT", icon, "RIGHT", 4, 0)
        lbl:SetPoint("RIGHT", pill, "RIGHT", -6, 0)
        if lbl.SetJustifyH then lbl:SetJustifyH("LEFT") end
        if lbl.SetWordWrap then lbl:SetWordWrap(false) end
        pill.label = lbl

        RoutingKit.AttachDynamicTooltip(pill, "ANCHOR_TOP")

        function pill:SetPill(text, variant, showIcon, maxWidth)
            local tok = VARIANT_TOKENS[variant] or "muted"
            local r, g, b = RoutingKit.HexRGBA(tok, 1)
            local bgAlpha = (tok == "muted") and 0.45 or 0.16
            if ForeverAlts.ApplyTemplate then
                ForeverAlts:ApplyTemplate(self, "raised", {
                    bgToken = (tok == "muted") and "raised" or tok,
                    bgAlpha = bgAlpha,
                    borderToken = (tok == "muted") and "line" or tok,
                    borderAlpha = (tok == "muted") and 0.70 or 0.85,
                })
            end
            local display = tostring(text or "")
            local iconPath = showIcon and READY_ICONS[variant] or nil
            if iconPath and self.icon and self.icon.SetTexture then
                local ok = pcall(self.icon.SetTexture, self.icon, iconPath)
                if ok then
                    self.icon:Show()
                    self.label:ClearAllPoints()
                    self.label:SetPoint("LEFT", self.icon, "RIGHT", 4, 0)
                    self.label:SetPoint("RIGHT", self, "RIGHT", -6, 0)
                else
                    self.icon:Hide()
                    iconPath = nil
                end
            else
                if self.icon then self.icon:Hide() end
            end
            if not iconPath then
                self.label:ClearAllPoints()
                self.label:SetPoint("LEFT", self, "LEFT", 6, 0)
                self.label:SetPoint("RIGHT", self, "RIGHT", -6, 0)
            end
            self.label:SetText(display)
            if self.label.SetTextColor then
                self.label:SetTextColor(r, g, b)
            end
            local pad = iconPath and 28 or 14
            local estW = (#display * 6.8) + pad
            if maxWidth and estW > maxWidth then
                estW = maxWidth
            end
            self:SetWidth(math.max(44, math.floor(estW + 0.5)))
        end

        return pill
    end

    if pool then
        return pool:Acquire(parent)
    end
    return CreatePill(parent)
end

-- ----------------------------------------------------------------------------
-- Meter (3-segment horizontal bar: have / incoming / track, 6px PixelSnapped)
-- ----------------------------------------------------------------------------
function RoutingKit.Meter(parent, pool)
    local function CreateMeter(p)
        local tokens = RoutingKit.GetTokens()
        local fontSz = (tokens and tokens.font and tokens.font.small) or 12
        local m = CreateFrame("Frame", nil, p)
        m:SetSize(160, 24)
        m:EnableMouse(true)

        local lblLeft = m:CreateFontString(nil, "OVERLAY")
        RoutingKit.ApplyFont(lblLeft, fontSz, "")
        lblLeft:SetPoint("TOPLEFT", m, "TOPLEFT", 0, 0)
        if lblLeft.SetJustifyH then lblLeft:SetJustifyH("LEFT") end
        if lblLeft.SetWordWrap then lblLeft:SetWordWrap(false) end
        m.lblLeft = lblLeft

        local lblRight = m:CreateFontString(nil, "OVERLAY")
        RoutingKit.ApplyFont(lblRight, fontSz, "", "mono")
        lblRight:SetPoint("TOPRIGHT", m, "TOPRIGHT", 0, 0)
        if lblRight.SetJustifyH then lblRight:SetJustifyH("RIGHT") end
        if lblRight.SetWordWrap then lblRight:SetWordWrap(false) end
        m.lblRight = lblRight

        local barH = RoutingKit.Snap(6, m)
        if barH < 6 then barH = 6 end
        local track = m:CreateTexture(nil, "BACKGROUND")
        track:SetHeight(barH)
        track:SetPoint("BOTTOMLEFT", m, "BOTTOMLEFT", 0, 1)
        track:SetPoint("BOTTOMRIGHT", m, "BOTTOMRIGHT", 0, 1)
        m.track = track

        local segHave = m:CreateTexture(nil, "ARTWORK")
        segHave:SetHeight(barH)
        segHave:SetPoint("LEFT", track, "LEFT", 0, 0)
        m.segHave = segHave

        local segInc = m:CreateTexture(nil, "ARTWORK")
        segInc:SetHeight(barH)
        segInc:SetPoint("LEFT", segHave, "RIGHT", 0, 0)
        m.segInc = segInc

        RoutingKit.AttachDynamicTooltip(m, "ANCHOR_TOP")

        function m:Set(have, incoming, target, opts)
            local o = opts or {}
            local t = math.max(0, tonumber(target) or 0)
            local h = math.max(0, tonumber(have) or 0)
            local inc = math.max(0, tonumber(incoming) or 0)
            if t > 0 then
                if h > t then h = t end
                if h + inc > t then inc = math.max(0, t - h) end
            end

            local trackR, trackG, trackB, trackA = RoutingKit.HexRGBA("line", 0.90)
            local readyR, readyG, readyB, readyA = RoutingKit.HexRGBA("ready", 1.0)
            local infoR, infoG, infoB, infoA = RoutingKit.HexRGBA("info", 1.0)
            local warnR, warnG, warnB = RoutingKit.HexRGBA("warn", 1.0)
            local textR, textG, textB = RoutingKit.HexRGBA("text", 1.0)
            local mutedR, mutedG, mutedB = RoutingKit.HexRGBA("muted", 1.0)

            RoutingKit.ColorTex(self.track, trackR, trackG, trackB, trackA)

            local barW = (o.width or (self.GetWidth and self:GetWidth()) or 160)
            if barW < 24 then barW = 24 end
            local haveW = (t > 0) and RoutingKit.Snap(barW * (h / t), self) or 0
            local incW = (t > 0) and RoutingKit.Snap(barW * (inc / t), self) or 0
            if haveW + incW > barW then
                incW = math.max(0, barW - haveW)
            end

            local bh = RoutingKit.Snap(6, self)
            if bh < 6 then bh = 6 end
            self.track:SetHeight(bh)

            if haveW > 0 then
                self.segHave:SetSize(haveW, bh)
                RoutingKit.ColorTex(self.segHave, readyR, readyG, readyB, readyA)
                self.segHave:Show()
            else
                self.segHave:SetSize(0, bh)
                self.segHave:Hide()
            end

            if incW > 0 then
                self.segInc:ClearAllPoints()
                if haveW > 0 then
                    self.segInc:SetPoint("LEFT", self.segHave, "RIGHT", 0, 0)
                else
                    self.segInc:SetPoint("LEFT", self.track, "LEFT", 0, 0)
                end
                self.segInc:SetSize(incW, bh)
                RoutingKit.ColorTex(self.segInc, infoR, infoG, infoB, infoA)
                self.segInc:Show()
            else
                self.segInc:SetSize(0, bh)
                self.segInc:Hide()
            end

            local labelStr = o.label or ""
            local noSupply = (o.noSupply == true)
            if noSupply and ForeverAlts.ROUTING_COPY and ForeverAlts.ROUTING_COPY.consumables then
                local suffix = ForeverAlts.ROUTING_COPY.consumables.no_supply_label
                if suffix and labelStr ~= "" then
                    labelStr = labelStr .. " (" .. suffix .. ")"
                end
            end
            self.lblLeft:SetText(labelStr)
            if self.lblLeft.SetTextColor then
                if noSupply then
                    self.lblLeft:SetTextColor(warnR, warnG, warnB)
                else
                    self.lblLeft:SetTextColor(textR, textG, textB)
                end
            end

            local rightStr = string.format("%d/%d", h, t)
            self.lblRight:SetText(rightStr)
            if self.lblRight.SetTextColor then
                if noSupply then
                    self.lblRight:SetTextColor(warnR, warnG, warnB)
                elseif inc > 0 then
                    self.lblRight:SetTextColor(infoR, infoG, infoB)
                elseif t > 0 and h >= t then
                    self.lblRight:SetTextColor(readyR, readyG, readyB)
                else
                    self.lblRight:SetTextColor(mutedR, mutedG, mutedB)
                end
            end

            self._meterHave = h
            self._meterIncoming = inc
            self._meterTarget = t
        end

        return m
    end

    if pool then
        return pool:Acquire(parent)
    end
    return CreateMeter(parent)
end

-- ----------------------------------------------------------------------------
-- Button (variants: primary | secondary | ghost; minClick >= 28; font >= 12)
-- ----------------------------------------------------------------------------
local function ApplyButtonStyle(btn, variant, hovered)
    local tok = variant or "secondary"
    if tok == "primary" then
        if ForeverAlts.ApplyTemplate then
            ForeverAlts:ApplyTemplate(btn, "buttonActive", {
                bgToken = "brand",
                bgAlpha = hovered and 0.36 or 0.24,
                borderToken = "brand",
                borderAlpha = 1.0,
            })
        end
        if btn.label and btn.label.SetTextColor then
            local r, g, b = RoutingKit.HexRGBA(hovered and "highlight" or "text", 1)
            btn.label:SetTextColor(r, g, b)
        end
    elseif tok == "ghost" then
        if ForeverAlts.ApplyTemplate then
            ForeverAlts:ApplyTemplate(btn, "row", {
                bgToken = hovered and "raised" or "panel",
                bgAlpha = hovered and 0.72 or 0.08,
                borderToken = hovered and "brand" or "line",
                borderAlpha = hovered and 0.85 or 0.35,
            })
        end
        if btn.label and btn.label.SetTextColor then
            local r, g, b = RoutingKit.HexRGBA(hovered and "brand" or "muted", 1)
            btn.label:SetTextColor(r, g, b)
        end
    elseif tok == "active" then
        if ForeverAlts.ApplyTemplate then
            ForeverAlts:ApplyTemplate(btn, "buttonActive")
        end
        if btn.label and btn.label.SetTextColor then
            local r, g, b = RoutingKit.HexRGBA("brand", 1)
            btn.label:SetTextColor(r, g, b)
        end
    else
        if ForeverAlts.ApplyTemplate then
            ForeverAlts:ApplyTemplate(btn, hovered and "buttonActive" or "button")
        end
        if btn.label and btn.label.SetTextColor then
            local r, g, b = RoutingKit.HexRGBA(hovered and "highlight" or "text", 1)
            btn.label:SetTextColor(r, g, b)
        end
    end
end

function RoutingKit.Button(parent, label, w, h, onClick, variant, pool)
    local tokens = RoutingKit.GetTokens()
    local minH = (tokens and tokens.minClick) or 28
    local fontSz = (tokens and tokens.font and tokens.font.small) or 12
    local finalH = math.max(minH, tonumber(h) or minH)
    local finalW = tonumber(w) or 96

    local function CreateBtn(p)
        local btn = CreateFrame("Button", nil, p, BackdropTemplateMixin and "BackdropTemplate" or nil)
        btn:SetSize(finalW, finalH)
        btn:EnableMouse(true)

        local fs = btn:CreateFontString(nil, "OVERLAY")
        RoutingKit.ApplyFont(fs, fontSz, "")
        fs:SetPoint("CENTER", btn, "CENTER", 0, 0)
        if fs.SetWordWrap then fs:SetWordWrap(false) end
        btn.label = fs

        btn._rkVariant = "secondary"
        btn._rkHovered = false

        function btn:SetLabel(txt)
            self.label:SetText(txt or "")
        end
        function btn:SetVariant(v)
            self._rkVariant = v or "secondary"
            ApplyButtonStyle(self, self._rkVariant, self._rkHovered)
        end
        function btn:SetHandler(fn)
            self._rkOnClick = fn
        end

        btn:SetScript("OnEnter", function(bSelf)
            bSelf._rkHovered = true
            ApplyButtonStyle(bSelf, bSelf._rkVariant, true)
        end)
        btn:SetScript("OnLeave", function(bSelf)
            bSelf._rkHovered = false
            ApplyButtonStyle(bSelf, bSelf._rkVariant, false)
        end)
        btn:SetScript("OnClick", function(bSelf, mouseBtn)
            if bSelf.IsEnabled and not bSelf:IsEnabled() then return end
            if ForeverAlts.PlayRetroSound then
                ForeverAlts.PlayRetroSound()
            end
            if type(bSelf._rkOnClick) == "function" then
                bSelf._rkOnClick(bSelf, mouseBtn)
            end
        end)

        RoutingKit.AttachDynamicTooltip(btn, "ANCHOR_TOP")
        return btn
    end

    local btn = pool and pool:Acquire(parent) or CreateBtn(parent)
    btn:SetSize(finalW, finalH)
    btn:SetLabel(label)
    btn:SetHandler(onClick)
    btn:SetVariant(variant or "secondary")
    return btn
end

-- ----------------------------------------------------------------------------
-- ClassIcon (uses CLASS_ICON_TCOORDS with guarded fallback)
-- ----------------------------------------------------------------------------
function RoutingKit.ClassIcon(parent, size)
    local sz = size or 20
    local holder = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    holder:SetSize(sz, sz)

    local tex = holder:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints(holder)
    holder.tex = tex

    local initial = holder:CreateFontString(nil, "OVERLAY")
    local tokens = RoutingKit.GetTokens()
    RoutingKit.ApplyFont(initial, (tokens and tokens.font and tokens.font.small) or 12, "OUTLINE")
    initial:SetPoint("CENTER", holder, "CENTER", 0, 0)
    holder.initial = initial

    function holder:SetClass(classFile)
        local key = tostring(classFile or "WARRIOR"):upper()
        local coordsTable = rawget(_G, "CLASS_ICON_TCOORDS")
        local coords = type(coordsTable) == "table" and coordsTable[key] or nil
        local cr, cg, cb = RoutingKit.ClassColor(key)
        if coords and self.tex.SetTexture and self.tex.SetTexCoord then
            local ok = pcall(function()
                self.tex:SetTexture(CLASS_ATLAS)
                self.tex:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
            end)
            if ok then
                if ForeverAlts.ApplyTemplate then
                    ForeverAlts:ApplyTemplate(self, "raised", {
                        bgToken = "panel",
                        bgAlpha = 0.0,
                        borderToken = "line",
                        borderAlpha = 0.85,
                        inset = 0,
                    })
                end
                self.tex:Show()
                self.initial:Hide()
                return
            end
        end
        self.tex:Hide()
        if ForeverAlts.ApplyTemplate then
            ForeverAlts:ApplyTemplate(self, "raised", {
                bgToken = "panel",
                bgAlpha = 0.90,
                borderToken = "line",
                borderAlpha = 0.85,
                inset = 0,
            })
        end
        if self.SetBackdropBorderColor then
            self:SetBackdropBorderColor(cr, cg, cb, 0.95)
        end
        self.initial:SetText(key:sub(1, 1))
        if self.initial.SetTextColor then
            self.initial:SetTextColor(cr, cg, cb)
        end
        self.initial:Show()
    end

    return holder
end

-- ----------------------------------------------------------------------------
-- Extracted Pooled Texture-Based Orthogonal Wire Primitive (with 5x5 ports)
-- ----------------------------------------------------------------------------
local PORT_SIZE = 5
local wirePoolsByParent = {}

local function GetWirePool(parent)
    local pool = wirePoolsByParent[parent]
    if not pool then
        pool = { active = {}, free = {} }
        wirePoolsByParent[parent] = pool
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

function RoutingKit.AcquireWire(parent)
    local pool = GetWirePool(parent)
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
            local defR, defG, defB = RoutingKit.HexRGBA("muted", 1)
            local r = o.r or defR
            local g = o.g or defG
            local b = o.b or defB
            local a = o.a or 0.90
            local lane = o.lane
            if type(lane) ~= "number" or lane < 0.05 or lane > 0.95 then
                lane = 0.5
            end

            local sx1 = RoutingKit.Snap(x1, self.parent)
            local sy1 = RoutingKit.Snap(y1, self.parent)
            local sx2 = RoutingKit.Snap(x2, self.parent)
            local sy2 = RoutingKit.Snap(y2, self.parent)
            local sth = RoutingKit.Snap(th, self.parent)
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
                RoutingKit.PlaceRect(self.h1, self.parent, left, sy1 - half, w, sth, r, g, b, a)
                self.v:Hide()
                self.h2:Hide()
                placedMidX = (sx1 + sx2) * 0.5
            elseif math.abs(sx1 - sx2) < 0.5 then
                local top = math.min(sy1, sy2)
                local h = math.abs(sy2 - sy1)
                self.h1:Hide()
                RoutingKit.PlaceRect(self.v, self.parent, sx1 - half, top, sth, h, r, g, b, a)
                self.h2:Hide()
                placedMidX = sx1
            else
                local midX = RoutingKit.Snap(sx1 + (sx2 - sx1) * lane, self.parent)
                local h1Left = math.min(sx1, midX) - half
                local h1W = math.abs(midX - sx1) + sth
                RoutingKit.PlaceRect(self.h1, self.parent, h1Left, sy1 - half, h1W, sth, r, g, b, a)

                local vTop = math.min(sy1, sy2) - half
                local vH = math.abs(sy2 - sy1) + sth
                RoutingKit.PlaceRect(self.v, self.parent, midX - half, vTop, sth, vH, r, g, b, a)

                local h2Left = math.min(midX, sx2) - half
                local h2W = math.abs(sx2 - midX) + sth
                RoutingKit.PlaceRect(self.h2, self.parent, h2Left, sy2 - half, h2W, sth, r, g, b, a)
                placedMidX = midX
            end

            if showP1 then
                RoutingKit.PlaceRect(self.p1, self.parent, sx1 - pHalf, sy1 - pHalf, PORT_SIZE, PORT_SIZE, r, g, b, math.min(1, a + 0.1))
            else
                self.p1:Hide()
            end
            if showP2 then
                RoutingKit.PlaceRect(self.p2, self.parent, sx2 - pHalf, sy2 - pHalf, PORT_SIZE, PORT_SIZE, r, g, b, math.min(1, a + 0.1))
            else
                self.p2:Hide()
            end

            self.midX = placedMidX
            self.midY = (sy1 + sy2) * 0.5
            return true
        end
    end
    pool.active[#pool.active + 1] = wire
    return wire
end

function RoutingKit.ReleaseWires(parent)
    local pool = wirePoolsByParent[parent]
    if not pool then return end
    for i = #pool.active, 1, -1 do
        local wire = pool.active[i]
        HideWire(wire)
        pool.free[#pool.free + 1] = wire
        pool.active[i] = nil
    end
end

-- ----------------------------------------------------------------------------
-- Phase 0 Design System v3 Components: Row, Header, EmptyState
-- ----------------------------------------------------------------------------
local function RkHex(tok, alpha, themeKey)
    if ForeverAlts.Hex then
        return ForeverAlts:Hex(tok, alpha, themeKey)
    end
    return RoutingKit.HexRGBA(tok, alpha)
end

local function RkTemplate(frame, kind, overrides)
    if ForeverAlts.ApplyTemplate then
        ForeverAlts:ApplyTemplate(frame, kind, overrides)
    end
end

function RoutingKit.Row(parent, pool, opts)
    local o = opts or {}
    local tokens = RoutingKit.GetTokens()
    local minH = (tokens and tokens.minClick) or 28
    local defaultH = math.max(minH, tonumber(o.height) or 44)
    local bodySz = (tokens and tokens.font and tokens.font.body) or 14
    local smallSz = (tokens and tokens.font and tokens.font.small) or 12

    local function CreateRow(p)
        local row = CreateFrame("Button", nil, p, BackdropTemplateMixin and "BackdropTemplate" or nil)
        row:SetHeight(defaultH)
        row:EnableMouse(true)

        local accent = row:CreateTexture(nil, "ARTWORK")
        accent:SetPoint("TOPLEFT", row, "TOPLEFT", 1, -1)
        accent:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 1, 1)
        accent:SetWidth(3)
        accent:Hide()
        row.accentBar = accent

        local title = row:CreateFontString(nil, "OVERLAY")
        RoutingKit.ApplyFont(title, bodySz, "")
        title:SetPoint("TOPLEFT", row, "TOPLEFT", 12, -6)
        title:SetPoint("RIGHT", row, "RIGHT", -120, 0)
        title:SetJustifyH("LEFT")
        if title.SetWordWrap then title:SetWordWrap(false) end
        row.title = title

        local subtitle = row:CreateFontString(nil, "OVERLAY")
        RoutingKit.ApplyFont(subtitle, smallSz, "")
        subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
        subtitle:SetPoint("RIGHT", row, "RIGHT", -120, 0)
        subtitle:SetJustifyH("LEFT")
        if subtitle.SetWordWrap then subtitle:SetWordWrap(false) end
        row.subtitle = subtitle

        local rightText = row:CreateFontString(nil, "OVERLAY")
        RoutingKit.ApplyFont(rightText, bodySz, "")
        rightText:SetPoint("RIGHT", row, "RIGHT", -12, 0)
        rightText:SetJustifyH("RIGHT")
        if rightText.SetWordWrap then rightText:SetWordWrap(false) end
        row.rightText = rightText

        row._rkActive = false
        row._rkHovered = false
        row._rkThemeKey = nil
        row._rkAccentTok = nil

        function row:ApplyStyle(themeKey)
            if themeKey ~= nil then self._rkThemeKey = themeKey end
            local tk = self._rkThemeKey
            if self._rkActive then
                RkTemplate(self, "rowActive", { themeKey = tk })
            elseif self._rkHovered then
                RkTemplate(self, "raised", { themeKey = tk, borderToken = "brand", borderAlpha = 0.65 })
            else
                RkTemplate(self, "row", { themeKey = tk })
            end
            local tr, tg, tb = RkHex("text", 1, tk)
            local mr, mg, mb = RkHex("muted", 1, tk)
            if self.title and self.title.SetTextColor then self.title:SetTextColor(tr, tg, tb) end
            if self.subtitle and self.subtitle.SetTextColor then self.subtitle:SetTextColor(mr, mg, mb) end
            if self.rightText and self.rightText.SetTextColor then self.rightText:SetTextColor(tr, tg, tb) end
            if self._rkAccentTok then
                local ar, ag, ab, aa = RkHex(self._rkAccentTok, 0.95, tk)
                RoutingKit.ColorTex(self.accentBar, ar, ag, ab, aa)
                self.accentBar:Show()
            else
                self.accentBar:Hide()
            end
        end

        function row:SetActive(active)
            self._rkActive = (active == true)
            self:ApplyStyle()
        end

        function row:SetAccent(tok)
            self._rkAccentTok = tok
            self:ApplyStyle()
        end

        function row:SetContent(titleTxt, subTxt, rightTxt)
            self.title:SetText(titleTxt or "")
            self.subtitle:SetText(subTxt or "")
            self.rightText:SetText(rightTxt or "")
        end

        function row:SetHandler(fn)
            self._rkOnClick = fn
        end

        row:SetScript("OnEnter", function(rSelf)
            rSelf._rkHovered = true
            rSelf:ApplyStyle()
        end)
        row:SetScript("OnLeave", function(rSelf)
            rSelf._rkHovered = false
            rSelf:ApplyStyle()
        end)
        row:SetScript("OnClick", function(rSelf, mouseBtn)
            if rSelf.IsEnabled and not rSelf:IsEnabled() then return end
            if ForeverAlts.PlayRetroSound then
                ForeverAlts.PlayRetroSound()
            end
            if type(rSelf._rkOnClick) == "function" then
                rSelf._rkOnClick(rSelf, mouseBtn)
            end
        end)

        RoutingKit.AttachDynamicTooltip(row, "ANCHOR_TOP")
        return row
    end

    local row = pool and pool:Acquire(parent) or CreateRow(parent)
    row:SetHeight(defaultH)
    row._rkThemeKey = o.themeKey
    row._rkActive = (o.active == true)
    row._rkAccentTok = o.accentToken
    row:ApplyStyle(o.themeKey)
    return row
end

function RoutingKit.Header(parent, opts)
    local o = opts or {}
    local tokens = RoutingKit.GetTokens()
    local titleSz = (tokens and tokens.font and tokens.font.title) or 19
    local smallSz = (tokens and tokens.font and tokens.font.small) or 12
    local minH = (tokens and tokens.minClick) or 28

    local hdr = CreateFrame("Frame", nil, parent)
    hdr:SetHeight(math.max(52, tonumber(o.height) or 56))

    local title = hdr:CreateFontString(nil, "OVERLAY")
    RoutingKit.ApplyFont(title, titleSz, "")
    title:SetPoint("TOPLEFT", hdr, "TOPLEFT", 0, -2)
    title:SetPoint("RIGHT", hdr, "RIGHT", -170, 0)
    title:SetJustifyH("LEFT")
    if title.SetWordWrap then title:SetWordWrap(false) end
    hdr.title = title

    local subtitle = hdr:CreateFontString(nil, "OVERLAY")
    RoutingKit.ApplyFont(subtitle, smallSz, "")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    subtitle:SetPoint("RIGHT", hdr, "RIGHT", -170, 0)
    subtitle:SetJustifyH("LEFT")
    if subtitle.SetWordWrap then subtitle:SetWordWrap(false) end
    hdr.subtitle = subtitle

    local ctaBtn = RoutingKit.Button(hdr, "", 148, minH, nil, "primary")
    ctaBtn:SetPoint("RIGHT", hdr, "RIGHT", 0, 0)
    ctaBtn:Hide()
    hdr.primaryBtn = ctaBtn

    hdr._rkThemeKey = o.themeKey

    function hdr:ApplyTheme(themeKey)
        if themeKey ~= nil then self._rkThemeKey = themeKey end
        local tk = self._rkThemeKey
        local tr, tg, tb = RkHex("text", 1, tk)
        local mr, mg, mb = RkHex("muted", 1, tk)
        if self.title and self.title.SetTextColor then self.title:SetTextColor(tr, tg, tb) end
        if self.subtitle and self.subtitle.SetTextColor then self.subtitle:SetTextColor(mr, mg, mb) end
        if self.primaryBtn then
            RkTemplate(self.primaryBtn, "buttonActive", { themeKey = tk, bgToken = "brand", bgAlpha = 0.20, borderToken = "brand", borderAlpha = 0.95 })
            if self.primaryBtn.label and self.primaryBtn.label.SetTextColor then
                local br, bg, bb = RkHex("brand", 1, tk)
                self.primaryBtn.label:SetTextColor(br, bg, bb)
            end
        end
    end

    function hdr:SetContent(titleTxt, subTxt, ctaLabel, onCta)
        self.title:SetText(titleTxt or "")
        self.subtitle:SetText(subTxt or "")
        if ctaLabel and ctaLabel ~= "" then
            self.primaryBtn:SetLabel(ctaLabel)
            self.primaryBtn:SetHandler(onCta)
            self.primaryBtn:Show()
            self.title:SetPoint("RIGHT", self, "RIGHT", -170, 0)
            self.subtitle:SetPoint("RIGHT", self, "RIGHT", -170, 0)
        else
            self.primaryBtn:Hide()
            self.title:SetPoint("RIGHT", self, "RIGHT", 0, 0)
            self.subtitle:SetPoint("RIGHT", self, "RIGHT", 0, 0)
        end
        self:ApplyTheme()
    end

    hdr:ApplyTheme(o.themeKey)
    return hdr
end

function RoutingKit.EmptyState(parent, opts)
    local o = opts or {}
    local tokens = RoutingKit.GetTokens()
    local headSz = (tokens and tokens.font and tokens.font.heading) or 16
    local bodySz = (tokens and tokens.font and tokens.font.body) or 14
    local smallSz = (tokens and tokens.font and tokens.font.small) or 12
    local minH = (tokens and tokens.minClick) or 28

    local box = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    box:SetHeight(math.max(120, tonumber(o.height) or 140))

    local title = box:CreateFontString(nil, "OVERLAY")
    RoutingKit.ApplyFont(title, headSz, "")
    title:SetPoint("TOP", box, "TOP", 0, -20)
    title:SetPoint("LEFT", box, "LEFT", 16, 0)
    title:SetPoint("RIGHT", box, "RIGHT", -16, 0)
    title:SetJustifyH("CENTER")
    box.title = title

    local body = box:CreateFontString(nil, "OVERLAY")
    RoutingKit.ApplyFont(body, bodySz, "")
    body:SetPoint("TOP", title, "BOTTOM", 0, -8)
    body:SetPoint("LEFT", box, "LEFT", 24, 0)
    body:SetPoint("RIGHT", box, "RIGHT", -24, 0)
    body:SetJustifyH("CENTER")
    if body.SetWordWrap then body:SetWordWrap(true) end
    box.body = body

    local nextLine = box:CreateFontString(nil, "OVERLAY")
    RoutingKit.ApplyFont(nextLine, smallSz, "")
    nextLine:SetPoint("TOP", body, "BOTTOM", 0, -8)
    nextLine:SetPoint("LEFT", box, "LEFT", 24, 0)
    nextLine:SetPoint("RIGHT", box, "RIGHT", -24, 0)
    nextLine:SetJustifyH("CENTER")
    box.nextLine = nextLine

    local ctaBtn = RoutingKit.Button(box, "", 160, minH, nil, "primary")
    ctaBtn:SetPoint("BOTTOM", box, "BOTTOM", 0, 14)
    ctaBtn:Hide()
    box.ctaBtn = ctaBtn

    box._rkThemeKey = o.themeKey

    function box:ApplyTheme(themeKey)
        if themeKey ~= nil then self._rkThemeKey = themeKey end
        local tk = self._rkThemeKey
        RkTemplate(self, "panel", { themeKey = tk })
        local tr, tg, tb = RkHex("text", 1, tk)
        local mr, mg, mb = RkHex("muted", 1, tk)
        local ir, ig, ib = RkHex("info", 1, tk)
        if self.title and self.title.SetTextColor then self.title:SetTextColor(tr, tg, tb) end
        if self.body and self.body.SetTextColor then self.body:SetTextColor(mr, mg, mb) end
        if self.nextLine and self.nextLine.SetTextColor then self.nextLine:SetTextColor(ir, ig, ib) end
        if self.ctaBtn then
            RkTemplate(self.ctaBtn, "buttonActive", { themeKey = tk, bgToken = "brand", bgAlpha = 0.20, borderToken = "brand", borderAlpha = 0.95 })
            if self.ctaBtn.label and self.ctaBtn.label.SetTextColor then
                local br, bg, bb = RkHex("brand", 1, tk)
                self.ctaBtn.label:SetTextColor(br, bg, bb)
            end
        end
    end

    function box:SetContent(titleTxt, bodyTxt, nextTxt, ctaLabel, onCta)
        self.title:SetText(titleTxt or "")
        self.body:SetText(bodyTxt or "")
        if nextTxt and nextTxt ~= "" then
            self.nextLine:SetText(nextTxt)
            self.nextLine:Show()
        else
            self.nextLine:SetText("")
            self.nextLine:Hide()
        end
        if ctaLabel and ctaLabel ~= "" then
            self.ctaBtn:SetLabel(ctaLabel)
            self.ctaBtn:SetHandler(onCta)
            self.ctaBtn:Show()
        else
            self.ctaBtn:Hide()
        end
        self:ApplyTheme()
    end

    box:ApplyTheme(o.themeKey)
    return box
end
