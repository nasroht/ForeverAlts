-- ============================================================================
-- ForeverAlts: Tab 10 — Bags & Bank Overview Panel (Who Needs Bag)
-- File: ui/tabs_bags.lua
-- Extracted from ui.lua (Phase 3 Seam 3d).
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

-- Tab 10: Bags & Bank Overview Panel
-- ----------------------------------------------------------------------------
local function GetBagSlotTierStyle(self, slot)
    local panelR, panelG, panelB = self:Hex("panel")
    local raisedR, raisedG, raisedB = self:Hex("raised")
    local lineR, lineG, lineB = self:Hex("line")
    local textR, textG, textB = self:Hex("text")
    local mutedR, mutedG, mutedB = self:Hex("muted")
    local warnR, warnG, warnB = self:Hex("warn")
    local readyR, readyG, readyB = self:Hex("ready")
    local dangerR, dangerG, dangerB = self:Hex("danger")

    if not slot or slot.locked then
        return mutedR, mutedG, mutedB, 0.45, panelR, panelG, panelB, 0.45, mutedR, mutedG, mutedB
    end
    if slot.isBase then
        return lineR, lineG, lineB, 0.90, raisedR, raisedG, raisedB, 0.85, textR, textG, textB
    end
    local sz = slot.size or 0
    if sz <= 0 then
        return dangerR, dangerG, dangerB, 0.90, dangerR * 0.18, dangerG * 0.10, dangerB * 0.10, 0.60, dangerR, dangerG, dangerB
    elseif sz <= 8 then
        return warnR, warnG, warnB, 0.95, warnR * 0.20, warnG * 0.16, warnB * 0.08, 0.60, warnR, warnG, warnB
    elseif sz <= 12 then
        return 0.35, 0.68, 1.00, 0.95, 0.10, 0.20, 0.34, 0.60, 0.48, 0.78, 1.00
    else
        return readyR, readyG, readyB, 0.95, readyR * 0.12, readyG * 0.22, readyB * 0.16, 0.60, readyR, readyG, readyB
    end
end

local function GetBagSlotUpgradeHint(slot, scope)
    if not slot then
        return "Select or hover a slot"
    end
    if slot.locked then
        return "Purchase slot or tab at a Bank NPC"
    end
    if slot.isBase then
        return "Base bank vault (fixed slots)"
    end
    local sz = slot.size or 0
    if sz <= 0 then
        return (scope == "carried") and "Equip a spare bag (10-14 slots)" or "Place a spare bag in this bank slot"
    elseif sz <= 8 then
        return "Upgrade candidate - replace with 10+ slot bag"
    elseif sz <= 12 then
        return "Solid mid-tier capacity"
    end
    return "Well-equipped"
end

function ForeverAlts:UpdateBagsInspector(char, slot, scope)
    local mf = self:GetMainFrame()
    if not mf or not mf.bagsPanel or not mf.bagsPanel.inspector then
        return
    end
    local insp = mf.bagsPanel.inspector
    if not char or not slot then
        local panelR, panelG, panelB = self:Hex("panel")
        local lineR, lineG, lineB = self:Hex("line")
        local textR, textG, textB = self:Hex("text")
        local mutedR, mutedG, mutedB = self:Hex("muted")
        if insp.badge then
            if insp.badge.SetBackdropColor then insp.badge:SetBackdropColor(panelR, panelG, panelB, 0.85) end
            if insp.badge.SetBackdropBorderColor then insp.badge:SetBackdropBorderColor(lineR, lineG, lineB, 0.85) end
            if insp.badge.text then
                insp.badge.text:SetText("--")
                insp.badge.text:SetTextColor(mutedR, mutedG, mutedB)
            end
        end
        if insp.title then
            if self.GetWhoNeedsBagList then
                local wnb = self:GetWhoNeedsBagList(10)
                local parts = {}
                if wnb and wnb.selfUpgrade then
                    table.insert(parts, string.format("You (%s)", wnb.selfUpgrade.label))
                end
                if wnb and wnb.alts then
                    for i = 1, math.min(#wnb.alts, 3) do
                        local a = wnb.alts[i]
                        table.insert(parts, string.format("#%d %s (%s)", i, a.name, a.label))
                    end
                end
                if #parts > 0 then
                    insp.title:SetText("Who Needs Bag (10-slot): " .. table.concat(parts, "  ·  "))
                else
                    insp.title:SetText("Who Needs Bag: All scanned alts have 10+ slot bags")
                end
            else
                insp.title:SetText("Select or hover any bag or bank slot above to inspect")
            end
            insp.title:SetTextColor(textR, textG, textB)
        end
        if insp.detail then
            insp.detail:SetText("Hover or click any slot to inspect · Type /falts whoneedsbag [size] for priority list.")
            insp.detail:SetTextColor(mutedR, mutedG, mutedB)
        end
        if insp.hintText then
            local isCohort = self.IsBagPreferCohortEnabled and self:IsBagPreferCohortEnabled()
            insp.hintText:SetText(isCohort and "Priority: Cohort" or "Priority: Level")
            insp.hintText:SetTextColor(mutedR, mutedG, mutedB)
        end
        return
    end

    local br, bg, bb, ba, fr, fg, fb, fa, tr, tg, tb = GetBagSlotTierStyle(self, slot)
    if insp.badge then
        if insp.badge.SetBackdropColor then insp.badge:SetBackdropColor(fr, fg, fb, fa) end
        if insp.badge.SetBackdropBorderColor then insp.badge:SetBackdropBorderColor(br, bg, bb, ba) end
        if insp.badge.text then
            local badgeStr = slot.locked and "LK" or ((slot.size or 0) <= 0 and "--" or tostring(slot.size))
            insp.badge.text:SetText(badgeStr)
            insp.badge.text:SetTextColor(tr, tg, tb)
        end
    end

    local tag = slot.tag or "?"
    local scopeLabel
    if scope == "carried" then
        if tag == "BP" then
            scopeLabel = "Backpack"
        elseif tag == "R" then
            scopeLabel = "Reagent Bag Slot"
        else
            scopeLabel = "Carried Bag Slot " .. tag
        end
    else
        scopeLabel = slot.isBase and "Base Bank" or ("Bank Slot " .. tag)
    end

    local charLabel = string.format("%s (Lv %d %s)", char.name or char.fullName or "Alt", char.level or 1, char.class or char.className or "")
    local bagName = slot.name or scopeLabel
    if insp.title then
        insp.title:SetText(string.format("%s · %s — %s", charLabel, scopeLabel, bagName))
    end

    if insp.detail then
        if slot.locked then
            insp.detail:SetText("Slot is not purchased yet on this character.")
        elseif (slot.size or 0) <= 0 then
            insp.detail:SetText("0 capacity — this slot currently has no bag equipped.")
        else
            local sz = slot.size or 0
            local used = slot.used or 0
            local free = math.max(0, sz - used)
            insp.detail:SetText(string.format("Capacity: %d slots · Used: %d · Free: %d", sz, used, free))
        end
    end

    if insp.hintText then
        insp.hintText:SetText(GetBagSlotUpgradeHint(slot, scope))
        insp.hintText:SetTextColor(tr, tg, tb)
    end
end

local function CreateSlotBoxButton(self, parent, sizePx)
    local btn = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    btn:SetSize(sizePx, sizePx)
    btn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })

    local numText = btn:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(numText, 12, "OUTLINE", "mono")
    numText:SetPoint("CENTER", btn, "CENTER", 0, 5)
    numText:SetText("--")
    btn.numText = numText

    local tagText = btn:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(tagText, 10, "")
    tagText:SetPoint("CENTER", btn, "CENTER", 0, -10)
    tagText:SetText("")
    btn.tagText = tagText

    btn:SetScript("OnEnter", function(sSelf)
        if not sSelf.charData or not sSelf.slotData then return end
        if sSelf.SetBackdropBorderColor then
            sSelf:SetBackdropBorderColor(1.0, 0.92, 0.55, 1.0)
        end
        ForeverAlts:UpdateBagsInspector(sSelf.charData, sSelf.slotData, sSelf.slotScope)
        if GameTooltip then
            GameTooltip:SetOwner(sSelf, "ANCHOR_TOP")
            local slot = sSelf.slotData
            local title = slot.link or slot.name or "Bag Slot"
            GameTooltip:AddLine(title, 1, 1, 1)
            if slot.locked then
                GameTooltip:AddLine("Locked: purchase at a Bank NPC.", 0.7, 0.7, 0.7)
            elseif (slot.size or 0) <= 0 then
                GameTooltip:AddLine("Empty slot (0 capacity)", 1, 0.35, 0.35)
            else
                local free = math.max(0, (slot.size or 0) - (slot.used or 0))
                GameTooltip:AddDoubleLine("Capacity:", string.format("%d slots", slot.size or 0), 0.8, 0.8, 0.8, 1, 1, 1)
                GameTooltip:AddDoubleLine("Usage:", string.format("%d used · %d free", slot.used or 0, free), 0.8, 0.8, 0.8, 0.33, 0.89, 0.60)
            end
            GameTooltip:AddLine(GetBagSlotUpgradeHint(slot, sSelf.slotScope), 1, 0.82, 0, true)
            GameTooltip:Show()
        end
    end)

    btn:SetScript("OnLeave", function(sSelf)
        if GameTooltip then GameTooltip:Hide() end
        if sSelf.slotData then
            local br, bg, bb, ba = GetBagSlotTierStyle(ForeverAlts, sSelf.slotData)
            if sSelf.isSelectedSlot then
                br, bg, bb, ba = 1.0, 0.92, 0.55, 1.0
            end
            if sSelf.SetBackdropBorderColor then
                sSelf:SetBackdropBorderColor(br, bg, bb, ba)
            end
        end
    end)

    btn:SetScript("OnClick", function(sSelf)
        if not sSelf.charData or not sSelf.slotData then return end
        local mf = ForeverAlts:GetMainFrame()
        local bp = mf and mf.bagsPanel
        if bp then
            bp.selectedSlotKey = sSelf.slotKey
        end
        ForeverAlts.selectedCharKey = sSelf.charData.fullName or sSelf.charData.name
        ForeverAlts.PlayRetroSound()
        ForeverAlts:UpdateBagsInspector(sSelf.charData, sSelf.slotData, sSelf.slotScope)
        ForeverAlts:RenderBagsPanel()
    end)

    return btn
end

function ForeverAlts:CreateBagsPanel()
    local mf = self:GetMainFrame()
    if not mf then return nil end
    if mf.bagsPanel then return mf.bagsPanel end

    local panelR, panelG, panelB, panelA = self:Hex("panel")
    local raisedR, raisedG, raisedB = self:Hex("raised")
    local lineR, lineG, lineB, lineA = self:Hex("line")
    local textR, textG, textB = self:Hex("text")
    local mutedR, mutedG, mutedB = self:Hex("muted")
    local brandR, brandG, brandB = self:Hex("brand")
    local readyR, readyG, readyB = self:Hex("ready")
    local warnR, warnG, warnB = self:Hex("warn")
    local dangerR, dangerG, dangerB = self:Hex("danger")

    local bp = CreateFrame("Frame", "ForeverAltsBagsPanel", mf)
    bp:SetSize(1206, 702)
    bp:SetPoint("TOPLEFT", mf.sidebar, "TOPRIGHT", 12, -8)
    bp:SetPoint("BOTTOMRIGHT", mf, "BOTTOMRIGHT", -12, 42)
    bp:Hide()
    mf.bagsPanel = bp

    -- 1. Header & Bank Mode Switcher
    local hdr = CreateFrame("Frame", nil, bp)
    hdr:SetPoint("TOPLEFT", bp, "TOPLEFT", 0, 0)
    hdr:SetPoint("TOPRIGHT", bp, "TOPRIGHT", 0, 0)
    hdr:SetHeight(38)
    bp.headerBar = hdr

    local hdrTitle = hdr:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(hdrTitle, 15, "OUTLINE")
    hdrTitle:SetPoint("TOPLEFT", hdr, "TOPLEFT", 2, -2)
    hdrTitle:SetText("BAGS & BANK")
    hdrTitle:SetTextColor(brandR, brandG, brandB)
    bp.hdrTitle = hdrTitle

    local hdrSub = hdr:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(hdrSub, 11, "")
    hdrSub:SetPoint("TOPLEFT", hdrTitle, "BOTTOMLEFT", 0, -2)
    hdrSub:SetText("Who Needs Bag — equipped bags, bank storage, and alt bag upgrade priority.")
    hdrSub:SetTextColor(mutedR, mutedG, mutedB)
    bp.hdrSub = hdrSub

    local modeWrap = CreateFrame("Frame", "ForeverAltsBankModeSwitcher", hdr, BackdropTemplateMixin and "BackdropTemplate" or nil)
    modeWrap:SetSize(296, 26)
    modeWrap:SetPoint("TOPRIGHT", hdr, "TOPRIGHT", 0, -4)
    modeWrap:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    if modeWrap.SetBackdropColor then modeWrap:SetBackdropColor(panelR, panelG, panelB, panelA) end
    if modeWrap.SetBackdropBorderColor then modeWrap:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    bp.modeWrap = modeWrap

    local btnModeBags = ForeverAlts.CreateRetroButton(modeWrap, "Bank Bag Slots", 132, 20, function()
        ForeverAlts:SetBagBankMode("bags")
        ForeverAlts.PlayRetroSound()
        ForeverAlts:RenderBagsPanel()
    end, 11)
    btnModeBags:SetPoint("LEFT", modeWrap, "LEFT", 3, 0)
    bp.btnModeBags = btnModeBags

    local btnModeTabs = ForeverAlts.CreateRetroButton(modeWrap, "Bank Tabs (98-slot)", 154, 20, function()
        ForeverAlts:SetBagBankMode("tabs")
        ForeverAlts.PlayRetroSound()
        ForeverAlts:RenderBagsPanel()
    end, 11)
    btnModeTabs:SetPoint("LEFT", btnModeBags, "RIGHT", 4, 0)
    bp.btnModeTabs = btnModeTabs

    local modeLabel = hdr:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(modeLabel, 11, "")
    modeLabel:SetPoint("RIGHT", modeWrap, "LEFT", -8, 0)
    modeLabel:SetText("Bank Mode:")
    modeLabel:SetTextColor(mutedR, mutedG, mutedB)
    bp.modeLabel = modeLabel

    -- 2. Four Compact KPI Cards
    local kpiWrap = CreateFrame("Frame", nil, bp)
    kpiWrap:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 0, -8)
    kpiWrap:SetPoint("TOPRIGHT", hdr, "BOTTOMRIGHT", 0, -8)
    kpiWrap:SetHeight(64)
    bp.kpiWrap = kpiWrap

    local kpiDefs = {
        { key = "carried", title = "TOTAL CARRIED SLOTS" },
        { key = "bank", title = "TOTAL BANK SLOTS" },
        { key = "empty", title = "EMPTY BAG SLOTS" },
        { key = "smallest", title = "SMALLEST EQUIPPED BAG" },
    }
    bp.kpis = {}
    local prevKpi = nil
    for _, kd in ipairs(kpiDefs) do
        local card = CreateFrame("Frame", nil, kpiWrap, BackdropTemplateMixin and "BackdropTemplate" or nil)
        card:SetSize(294, 62)
        if not prevKpi then
            card:SetPoint("TOPLEFT", kpiWrap, "TOPLEFT", 0, 0)
        else
            card:SetPoint("TOPLEFT", prevKpi, "TOPRIGHT", 10, 0)
        end
        card:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        if card.SetBackdropColor then card:SetBackdropColor(panelR, panelG, panelB, panelA) end
        if card.SetBackdropBorderColor then card:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end

        local cTitle = card:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(cTitle, 11, "")
        cTitle:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -8)
        cTitle:SetText(kd.title)
        cTitle:SetTextColor(mutedR, mutedG, mutedB)
        card.title = cTitle

        local cVal = card:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(cVal, 17, "OUTLINE", "mono")
        cVal:SetPoint("TOPLEFT", cTitle, "BOTTOMLEFT", 0, -4)
        cVal:SetText("--")
        cVal:SetTextColor(textR, textG, textB)
        card.val = cVal

        local cSub = card:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(cSub, 11, "")
        cSub:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 12, 7)
        cSub:SetPoint("RIGHT", card, "RIGHT", -10, 0)
        cSub:SetJustifyH("LEFT")
        cSub:SetWordWrap(false)
        cSub:SetText("--")
        cSub:SetTextColor(mutedR, mutedG, mutedB)
        card.sub = cSub

        bp.kpis[kd.key] = card
        prevKpi = card
    end

    kpiWrap:SetScript("OnSizeChanged", function(kSelf)
        local kw = kSelf:GetWidth() or 1200
        local cw = math.floor((kw - 30) / 4)
        if cw < 150 then cw = 150 end
        for _, kd in ipairs(kpiDefs) do
            if bp.kpis[kd.key] then
                bp.kpis[kd.key]:SetWidth(cw)
            end
        end
    end)

    -- 3. Controls Bar: Filter Chips, Tier Legend, Sort Button
    local ctrlBar = CreateFrame("Frame", nil, bp)
    ctrlBar:SetPoint("TOPLEFT", kpiWrap, "BOTTOMLEFT", 0, -8)
    ctrlBar:SetPoint("TOPRIGHT", kpiWrap, "BOTTOMRIGHT", 0, -8)
    ctrlBar:SetHeight(28)
    bp.ctrlBar = ctrlBar

    local bagsChipDefs = {
        { key = "all", label = "All Alts", w = 90 },
        { key = "needs", label = "Needs Bags", w = 104 },
        { key = "empty", label = "Empty Slots", w = 104 },
        { key = "small", label = "Small (<10)", w = 104 },
        { key = "unscanned", label = "Bank Unscanned", w = 128 },
    }
    bp.filterChips = {}
    local prevFChip = nil
    for i, fdef in ipairs(bagsChipDefs) do
        local chip = ForeverAlts.CreateRetroButton(ctrlBar, fdef.label, fdef.w, 22, function()
            ForeverAlts.bagsFilter = fdef.key
            ForeverAlts:SetCurrentPage(1)
            ForeverAlts.PlayRetroSound()
            ForeverAlts:RenderBagsPanel()
        end, 11)
        chip.filterKey = fdef.key
        chip.baseLabel = fdef.label
        if not prevFChip then
            chip:SetPoint("LEFT", ctrlBar, "LEFT", 0, 0)
        else
            chip:SetPoint("LEFT", prevFChip, "RIGHT", 6, 0)
        end
        bp.filterChips[i] = chip
        prevFChip = chip
    end

    local btnSort = ForeverAlts.CreateRetroButton(ctrlBar, "Sort: Smallest Bags", 184, 22, function()
        local cycle = { "smallest", "empty", "capacity", "level", "name" }
        local cur = ForeverAlts.bagsSort or "smallest"
        local nextSort = "smallest"
        for idx, k in ipairs(cycle) do
            if k == cur then
                nextSort = cycle[(idx % #cycle) + 1]
                break
            end
        end
        ForeverAlts.bagsSort = nextSort
        ForeverAlts:SetCurrentPage(1)
        ForeverAlts.PlayRetroSound()
        ForeverAlts:RenderBagsPanel()
    end, 11)
    btnSort:SetPoint("RIGHT", ctrlBar, "RIGHT", 0, 0)
    bp.btnSort = btnSort

    local tierLegend = ctrlBar:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(tierLegend, 11, "")
    tierLegend:SetPoint("RIGHT", btnSort, "LEFT", -14, 0)
    tierLegend:SetText(string.format(
        "|cff%02x%02x%02x[Empty]|r  |cff%02x%02x%02x[6-8]|r  |cff5aaeff[10-12]|r  |cff%02x%02x%02x[14+]|r",
        math.floor(dangerR * 255), math.floor(dangerG * 255), math.floor(dangerB * 255),
        math.floor(warnR * 255), math.floor(warnG * 255), math.floor(warnB * 255),
        math.floor(readyR * 255), math.floor(readyG * 255), math.floor(readyB * 255)
    ))
    bp.tierLegend = tierLegend

    -- 4. Table Column Headers + Pagination
    local colHdr = CreateFrame("Frame", nil, bp, BackdropTemplateMixin and "BackdropTemplate" or nil)
    colHdr:SetPoint("TOPLEFT", ctrlBar, "BOTTOMLEFT", 0, -8)
    colHdr:SetPoint("TOPRIGHT", ctrlBar, "BOTTOMRIGHT", 0, -8)
    colHdr:SetHeight(24)
    colHdr:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    if colHdr.SetBackdropColor then colHdr:SetBackdropColor(raisedR, raisedG, raisedB, 0.75) end
    if colHdr.SetBackdropBorderColor then colHdr:SetBackdropBorderColor(lineR, lineG, lineB, 0.55) end
    bp.colHdr = colHdr

    local colChar = colHdr:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(colChar, 11, "OUTLINE")
    colChar:SetPoint("LEFT", colHdr, "LEFT", 12, 0)
    colChar:SetText("CHARACTER")
    colChar:SetTextColor(brandR, brandG, brandB)
    bp.colChar = colChar

    local colCarried = colHdr:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(colCarried, 11, "OUTLINE")
    colCarried:SetPoint("LEFT", colHdr, "LEFT", 270, 0)
    colCarried:SetText("EQUIPPED BAGS (BP + 4 Bags + Reagent)")
    colCarried:SetTextColor(brandR, brandG, brandB)
    bp.colCarried = colCarried

    local colBank = colHdr:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(colBank, 11, "OUTLINE")
    colBank:SetPoint("LEFT", colHdr, "LEFT", 570, 0)
    colBank:SetText("BANK STORAGE")
    colBank:SetTextColor(brandR, brandG, brandB)
    bp.colBank = colBank

    local btnPageNext = ForeverAlts.CreateRetroButton(colHdr, ">", 24, 18, function()
        if ForeverAlts:GetCurrentPage() < (bp.totalPages or 1) then
            ForeverAlts:SetCurrentPage(ForeverAlts:GetCurrentPage() + 1)
            ForeverAlts.PlayRetroSound()
            ForeverAlts:RenderBagsPanel()
        end
    end, 11)
    btnPageNext:SetPoint("RIGHT", colHdr, "RIGHT", -6, 0)
    bp.btnPageNext = btnPageNext

    local pageLabel = colHdr:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(pageLabel, 11, "", "mono")
    pageLabel:SetPoint("RIGHT", btnPageNext, "LEFT", -6, 0)
    pageLabel:SetText("1 / 1")
    pageLabel:SetTextColor(mutedR, mutedG, mutedB)
    bp.pageLabel = pageLabel

    local btnPagePrev = ForeverAlts.CreateRetroButton(colHdr, "<", 24, 18, function()
        if ForeverAlts:GetCurrentPage() > 1 then
            ForeverAlts:SetCurrentPage(ForeverAlts:GetCurrentPage() - 1)
            ForeverAlts.PlayRetroSound()
            ForeverAlts:RenderBagsPanel()
        end
    end, 11)
    btnPagePrev:SetPoint("RIGHT", pageLabel, "LEFT", -6, 0)
    bp.btnPagePrev = btnPagePrev

    -- 5. Bottom Slot Inspector Bar (anchored at bottom)
    local insp = CreateFrame("Frame", "ForeverAltsBagsInspector", bp, BackdropTemplateMixin and "BackdropTemplate" or nil)
    insp:SetPoint("BOTTOMLEFT", bp, "BOTTOMLEFT", 0, 0)
    insp:SetPoint("BOTTOMRIGHT", bp, "BOTTOMRIGHT", 0, 0)
    insp:SetHeight(50)
    insp:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    if insp.SetBackdropColor then insp:SetBackdropColor(panelR, panelG, panelB, panelA) end
    if insp.SetBackdropBorderColor then insp:SetBackdropBorderColor(lineR, lineG, lineB, lineA) end
    bp.inspector = insp

    local inspBadge = CreateFrame("Frame", nil, insp, BackdropTemplateMixin and "BackdropTemplate" or nil)
    inspBadge:SetSize(36, 36)
    inspBadge:SetPoint("LEFT", insp, "LEFT", 12, 0)
    inspBadge:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    local inspBadgeText = inspBadge:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(inspBadgeText, 13, "OUTLINE", "mono")
    inspBadgeText:SetPoint("CENTER", inspBadge, "CENTER", 0, 0)
    inspBadgeText:SetText("--")
    inspBadge.text = inspBadgeText
    insp.badge = inspBadge

    local inspHint = CreateFrame("Frame", nil, insp, BackdropTemplateMixin and "BackdropTemplate" or nil)
    inspHint:SetSize(280, 24)
    inspHint:SetPoint("RIGHT", insp, "RIGHT", -12, 0)
    inspHint:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 },
    })
    if inspHint.SetBackdropColor then inspHint:SetBackdropColor(raisedR, raisedG, raisedB, 0.85) end
    if inspHint.SetBackdropBorderColor then inspHint:SetBackdropBorderColor(lineR, lineG, lineB, 0.7) end
    local inspHintText = inspHint:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(inspHintText, 11, "")
    inspHintText:SetPoint("CENTER", inspHint, "CENTER", 0, 0)
    inspHintText:SetText("Ready")
    insp.hintFrame = inspHint
    insp.hintText = inspHintText

    local inspTitle = insp:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(inspTitle, 12, "OUTLINE")
    inspTitle:SetPoint("TOPLEFT", inspBadge, "TOPRIGHT", 10, -2)
    inspTitle:SetPoint("RIGHT", inspHint, "LEFT", -10, 0)
    inspTitle:SetJustifyH("LEFT")
    inspTitle:SetWordWrap(false)
    inspTitle:SetText("Select or hover any bag or bank slot above to inspect")
    insp.title = inspTitle

    local inspDetail = insp:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(inspDetail, 11, "")
    inspDetail:SetPoint("BOTTOMLEFT", inspBadge, "BOTTOMRIGHT", 10, 2)
    inspDetail:SetPoint("RIGHT", inspHint, "LEFT", -10, 0)
    inspDetail:SetJustifyH("LEFT")
    inspDetail:SetWordWrap(false)
    inspDetail:SetText("Displays bag name, slot capacity, used/free counts, and upgrade recommendations.")
    insp.detail = inspDetail

    -- 6. Character Rows Container (Clipped ScrollFrame with slim scrollbar)
    local listContainer = CreateFrame("ScrollFrame", "ForeverAltsBagsList", bp)
    listContainer:SetPoint("TOPLEFT", colHdr, "BOTTOMLEFT", 0, -4)
    listContainer:SetPoint("BOTTOMRIGHT", insp, "TOPRIGHT", 0, 6)
    local bagsScrollChild = CreateFrame("Frame", "ForeverAltsBagsScrollChild", listContainer)
    bagsScrollChild:SetSize(1180, 420)
    ForeverAlts.AttachSlimScrollBar(listContainer, bagsScrollChild, 54)
    bp.listContainer = listContainer
    bp.scrollChild = bagsScrollChild

    local emptyListMsg = listContainer:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(emptyListMsg, 13, "OUTLINE")
    emptyListMsg:SetPoint("CENTER", listContainer, "CENTER", 0, 0)
    emptyListMsg:SetText("No characters match the active filter.")
    emptyListMsg:SetTextColor(mutedR, mutedG, mutedB)
    emptyListMsg:Hide()
    bp.emptyListMsg = emptyListMsg

    bp.rows = {}
    local function CreateBagsRow(i)
        local row = CreateFrame("Button", "ForeverAltsBagsRow" .. i, bagsScrollChild, BackdropTemplateMixin and "BackdropTemplate" or nil)
        row:SetHeight(50)
        row:SetPoint("TOPLEFT", bagsScrollChild, "TOPLEFT", 0, -((i - 1) * 54))
        row:SetPoint("RIGHT", bagsScrollChild, "RIGHT", 0, 0)
        row:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetScript("OnClick", function(rSelf, button)
            if not rSelf.charData then return end
            ForeverAlts.selectedCharKey = rSelf.charData.fullName or rSelf.charData.name
            if button == "RightButton" then
                ForeverAlts:ShowRowContextMenu(rSelf, rSelf.charData)
            else
                ForeverAlts.PlayRetroSound()
                ForeverAlts:RenderBagsPanel()
            end
        end)

        local classRing = CreateFrame("Frame", nil, row, BackdropTemplateMixin and "BackdropTemplate" or nil)
        classRing:SetSize(32, 32)
        classRing:SetPoint("LEFT", row, "LEFT", 12, 0)
        classRing:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 2,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        row.classRing = classRing

        local lvlText = classRing:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(lvlText, 13, "OUTLINE", "mono")
        lvlText:SetPoint("CENTER", classRing, "CENTER", 0, 0)
        lvlText:SetText("1")
        row.lvlText = lvlText

        local nameText = row:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(nameText, 14, "OUTLINE")
        nameText:SetPoint("TOPLEFT", classRing, "TOPRIGHT", 10, -1)
        nameText:SetPoint("RIGHT", row, "LEFT", 262, 0)
        nameText:SetJustifyH("LEFT")
        nameText:SetWordWrap(false)
        nameText:SetText("")
        row.nameText = nameText

        local subText = row:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(subText, 11, "")
        subText:SetPoint("BOTTOMLEFT", classRing, "BOTTOMRIGHT", 10, 1)
        subText:SetPoint("RIGHT", row, "LEFT", 262, 0)
        subText:SetJustifyH("LEFT")
        subText:SetWordWrap(false)
        subText:SetText("")
        row.subText = subText

        -- 6 Carried bag slot boxes (BP | 1 2 3 4 | R)
        row.carriedSlots = {}
        local xOffsets = { 270, 322, 365, 408, 451, 503 }
        for j = 1, 6 do
            local slotBtn = CreateSlotBoxButton(self, row, 38)
            slotBtn:SetPoint("LEFT", row, "LEFT", xOffsets[j], 0)
            row.carriedSlots[j] = slotBtn
        end

        local sep1 = row:CreateTexture(nil, "ARTWORK")
        sep1:SetTexture("Interface\\Buttons\\WHITE8X8")
        sep1:SetSize(1, 28)
        sep1:SetPoint("LEFT", row, "LEFT", 315, 0)
        sep1:SetVertexColor(lineR, lineG, lineB, 0.7)
        row.sep1 = sep1

        local sep2 = row:CreateTexture(nil, "ARTWORK")
        sep2:SetTexture("Interface\\Buttons\\WHITE8X8")
        sep2:SetSize(1, 28)
        sep2:SetPoint("LEFT", row, "LEFT", 496, 0)
        sep2:SetVertexColor(lineR, lineG, lineB, 0.7)
        row.sep2 = sep2

        local carriedNotice = row:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(carriedNotice, 11, "")
        carriedNotice:SetPoint("LEFT", row, "LEFT", 270, 0)
        carriedNotice:SetText("Log in on this alt to scan equipped bags")
        carriedNotice:SetTextColor(mutedR, mutedG, mutedB)
        carriedNotice:Hide()
        row.carriedNotice = carriedNotice

        -- 9 Bank storage slot boxes
        row.bankSlots = {}
        for j = 1, 9 do
            local slotBtn = CreateSlotBoxButton(self, row, 38)
            slotBtn:SetPoint("LEFT", row, "LEFT", 570 + ((j - 1) * 44), 0)
            row.bankSlots[j] = slotBtn
        end

        local bankSep = row:CreateTexture(nil, "ARTWORK")
        bankSep:SetTexture("Interface\\Buttons\\WHITE8X8")
        bankSep:SetSize(1, 28)
        bankSep:SetPoint("LEFT", row, "LEFT", 614, 0)
        bankSep:SetVertexColor(lineR, lineG, lineB, 0.7)
        bankSep:Hide()
        row.bankSep = bankSep

        local bankNoticeBtn = CreateFrame("Button", nil, row, BackdropTemplateMixin and "BackdropTemplate" or nil)
        bankNoticeBtn:SetSize(310, 32)
        bankNoticeBtn:SetPoint("LEFT", row, "LEFT", 570, 0)
        bankNoticeBtn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        if bankNoticeBtn.SetBackdropColor then bankNoticeBtn:SetBackdropColor(panelR, panelG, panelB, 0.75) end
        if bankNoticeBtn.SetBackdropBorderColor then bankNoticeBtn:SetBackdropBorderColor(lineR, lineG, lineB, 0.65) end
        local bankNoticeText = bankNoticeBtn:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(bankNoticeText, 11, "")
        bankNoticeText:SetPoint("CENTER", bankNoticeBtn, "CENTER", 0, 0)
        bankNoticeText:SetText("Visit Bank on this alt to scan")
        bankNoticeText:SetTextColor(mutedR, mutedG, mutedB)
        bankNoticeBtn.label = bankNoticeText
        bankNoticeBtn:SetScript("OnClick", function(nSelf)
            if nSelf.targetMode then
                ForeverAlts:SetBagBankMode(nSelf.targetMode)
                ForeverAlts.PlayRetroSound()
                ForeverAlts:RenderBagsPanel()
            end
        end)
        bankNoticeBtn:Hide()
        row.bankNoticeBtn = bankNoticeBtn

        bp.rows[i] = row
        return row
    end
    bp.createRow = CreateBagsRow
    for i = 1, 8 do
        CreateBagsRow(i)
    end

    self:UpdateBagsInspector(nil, nil, nil)
    return bp
end

function ForeverAlts:RenderBagsPanel()
    local mf = self:GetMainFrame()
    local bp = (mf and mf.bagsPanel) or self:CreateBagsPanel()
    if not bp then return end

    local bankMode = self:GetBagBankMode()
    local activeFilter = self.bagsFilter or "all"
    local activeSort = self.bagsSort or "smallest"

    local lineR, lineG, lineB = self:Hex("line")
    local textR, textG, textB = self:Hex("text")
    local mutedR, mutedG, mutedB = self:Hex("muted")
    local brandR, brandG, brandB = self:Hex("brand")
    local warnR, warnG, warnB = self:Hex("warn")
    local readyR, readyG, readyB = self:Hex("ready")
    local dangerR, dangerG, dangerB = self:Hex("danger")

    if bp.hdrTitle then bp.hdrTitle:SetTextColor(brandR, brandG, brandB) end
    if bp.hdrSub then bp.hdrSub:SetTextColor(mutedR, mutedG, mutedB) end
    if bp.modeLabel then bp.modeLabel:SetTextColor(mutedR, mutedG, mutedB) end
    if bp.tierLegend then
        bp.tierLegend:SetText(string.format(
            "|cff%02x%02x%02x[Empty]|r  |cff%02x%02x%02x[6-8]|r  |cff5aaeff[10-12]|r  |cff%02x%02x%02x[14+]|r",
            math.floor(dangerR * 255), math.floor(dangerG * 255), math.floor(dangerB * 255),
            math.floor(warnR * 255), math.floor(warnG * 255), math.floor(warnB * 255),
            math.floor(readyR * 255), math.floor(readyG * 255), math.floor(readyB * 255)
        ))
    end
    if bp.modeWrap and self.ApplyTemplate then
        self:ApplyTemplate(bp.modeWrap, "panel")
    end
    if bp.btnModeBags then
        local isBags = (bankMode == "bags")
        if self.ApplyTemplate then
            self:ApplyTemplate(bp.btnModeBags, isBags and "buttonActive" or "button", { bgAlpha = isBags and 1.0 or 0.4, borderAlpha = isBags and 1.0 or 0.4 })
        end
        if bp.btnModeBags.label then bp.btnModeBags.label:SetTextColor(isBags and brandR or mutedR, isBags and brandG or mutedG, isBags and brandB or mutedB) end
    end
    if bp.btnModeTabs then
        local isTabs = (bankMode == "tabs")
        if self.ApplyTemplate then
            self:ApplyTemplate(bp.btnModeTabs, isTabs and "buttonActive" or "button", { bgAlpha = isTabs and 1.0 or 0.4, borderAlpha = isTabs and 1.0 or 0.4 })
        end
        if bp.btnModeTabs.label then bp.btnModeTabs.label:SetTextColor(isTabs and brandR or mutedR, isTabs and brandG or mutedG, isTabs and brandB or mutedB) end
    end
    if bp.colHdr and self.ApplyTemplate then
        self:ApplyTemplate(bp.colHdr, "raised", { bgAlpha = 0.75, borderAlpha = 0.55 })
    end
    if bp.colChar then bp.colChar:SetTextColor(brandR, brandG, brandB) end
    if bp.colCarried then bp.colCarried:SetTextColor(brandR, brandG, brandB) end
    local bagsConsV3 = (self.IsBagsConsV3Enabled and self:IsBagsConsV3Enabled()) == true
    if bp.btnModeTabs and bp.btnModeTabs.label then
        bp.btnModeTabs.label:SetText(bagsConsV3 and "Bank Tabs" or "Bank Tabs (98-slot)")
    end
    if bp.colBank then
        if bankMode == "bags" then
            bp.colBank:SetText("BANK STORAGE (Base Vault + 6 Bag Slots)")
        else
            bp.colBank:SetText(bagsConsV3 and "BANK STORAGE (Purchased Bank Tabs)" or "BANK STORAGE (Purchased 98-Slot Bank Tabs)")
        end
        bp.colBank:SetTextColor(brandR, brandG, brandB)
    end
    if bp.pageLabel then bp.pageLabel:SetTextColor(mutedR, mutedG, mutedB) end
    if bp.emptyListMsg then bp.emptyListMsg:SetTextColor(mutedR, mutedG, mutedB) end

    -- Gather characters & KPI metrics
    local allChars = self:GetCharactersList("name", true)
    local metrics = self:GetRosterBagMetrics(allChars, bankMode)
    if bp.kpis then
        for _, card in pairs(bp.kpis) do
            if self.ApplyTemplate then self:ApplyTemplate(card, "panel") end
            if card.title then card.title:SetTextColor(mutedR, mutedG, mutedB) end
            if card.sub then card.sub:SetTextColor(mutedR, mutedG, mutedB) end
        end
        if bp.kpis.carried then
            bp.kpis.carried.val:SetText(string.format("%d slots", metrics.totalCarried))
            bp.kpis.carried.val:SetTextColor(textR, textG, textB)
            bp.kpis.carried.sub:SetText(string.format("Across %d alts (avg %d/alt)", metrics.totalAlts, metrics.avgCarried))
        end
        if bp.kpis.bank then
            bp.kpis.bank.val:SetText(string.format("%d slots", metrics.totalBank))
            bp.kpis.bank.val:SetTextColor(textR, textG, textB)
            bp.kpis.bank.sub:SetText(string.format("%d of %d banks scanned", metrics.scannedBanks, metrics.totalAlts))
        end
        if bp.kpis.empty then
            bp.kpis.empty.val:SetText(string.format("%d slots", metrics.emptyBagSlots))
            if metrics.emptyBagSlots > 0 then
                bp.kpis.empty.val:SetTextColor(dangerR, dangerG, dangerB)
            else
                bp.kpis.empty.val:SetTextColor(readyR, readyG, readyB)
            end
            bp.kpis.empty.sub:SetText(string.format("%d alts with open bag slots", metrics.altsMissingBags))
        end
        if bp.kpis.smallest then
            if metrics.smallestBagSize then
                bp.kpis.smallest.val:SetText(string.format("%d-slot", metrics.smallestBagSize))
                if metrics.smallestBagSize <= 8 then
                    bp.kpis.smallest.val:SetTextColor(warnR, warnG, warnB)
                else
                    bp.kpis.smallest.val:SetTextColor(readyR, readyG, readyB)
                end
                bp.kpis.smallest.sub:SetText("First seen on " .. (metrics.smallestBagOwner or "--"))
            else
                bp.kpis.smallest.val:SetText("--")
                bp.kpis.smallest.val:SetTextColor(mutedR, mutedG, mutedB)
                bp.kpis.smallest.sub:SetText("Scan alts to detect bags")
            end
        end
    end

    -- Filter counts & chips styling
    local counts = { all = #allChars, needs = 0, empty = 0, small = 0, unscanned = 0 }
    local summaries = {}
    local isSmallByChar = {}
    for _, c in ipairs(allChars) do
        local s = self:GetCharacterBagSummary(c, bankMode)
        summaries[c] = s
        local hasSmall = bagsConsV3 and self.CharHasSmallBagV3 and self:CharHasSmallBagV3(c, s) or (not bagsConsV3 and s.hasSmallBag)
        isSmallByChar[c] = (hasSmall == true)
        if s.emptyBagSlots > 0 then counts.empty = counts.empty + 1 end
        if hasSmall then counts.small = counts.small + 1 end
        if s.emptyBagSlots > 0 or hasSmall then counts.needs = counts.needs + 1 end
        if not s.bankScanned then counts.unscanned = counts.unscanned + 1 end
    end

    for _, chip in ipairs(bp.filterChips or {}) do
        local cnt = counts[chip.filterKey] or 0
        local lbl = string.format("%s (%d)", chip.baseLabel, cnt)
        chip.label:SetText(lbl)
        local isAct = (chip.filterKey == activeFilter)
        if self.ApplyTemplate then
            self:ApplyTemplate(chip, isAct and "buttonActive" or "button", { bgAlpha = isAct and 1.0 or 0.75, borderAlpha = isAct and 1.0 or 0.75 })
        end
        chip.label:SetTextColor(isAct and brandR or mutedR, isAct and brandG or mutedG, isAct and brandB or mutedB)
    end

    local sortLabels = {
        smallest = "Sort: Smallest Bags",
        empty = "Sort: Most Empty",
        capacity = "Sort: Capacity",
        level = "Sort: Level",
        name = "Sort: Name",
    }
    if bp.btnSort and bp.btnSort.label then
        bp.btnSort.label:SetText(sortLabels[activeSort] or "Sort: Smallest Bags")
    end

    -- Filter & sort visible character list
    local filtered = {}
    for _, c in ipairs(allChars) do
        local s = summaries[c]
        local keep = true
        if activeFilter == "needs" then
            keep = (s.emptyBagSlots > 0 or isSmallByChar[c] == true)
        elseif activeFilter == "empty" then
            keep = (s.emptyBagSlots > 0)
        elseif activeFilter == "small" then
            keep = (isSmallByChar[c] == true)
        elseif activeFilter == "unscanned" then
            keep = (not s.bankScanned)
        end
        if keep then
            table.insert(filtered, c)
        end
    end

    table.sort(filtered, function(a, b)
        local sa = summaries[a]
        local sb = summaries[b]
        if activeSort == "smallest" then
            local ma = sa.smallestBag or (sa.scanned and 99 or 999)
            local mb = sb.smallestBag or (sb.scanned and 99 or 999)
            if ma ~= mb then return ma < mb end
            if sa.emptyBagSlots ~= sb.emptyBagSlots then return sa.emptyBagSlots > sb.emptyBagSlots end
        elseif activeSort == "empty" then
            if sa.emptyBagSlots ~= sb.emptyBagSlots then return sa.emptyBagSlots > sb.emptyBagSlots end
            local ma = sa.smallestBag or 99
            local mb = sb.smallestBag or 99
            if ma ~= mb then return ma < mb end
        elseif activeSort == "capacity" then
            local ta = sa.carriedTotal + sa.bankTotal
            local tb = sb.carriedTotal + sb.bankTotal
            if ta ~= tb then return ta > tb end
        elseif activeSort == "level" then
            local la = a.level or 0
            local lb = b.level or 0
            if la ~= lb then return la > lb end
        end
        return (a.name or "") < (b.name or "")
    end)

    bp.totalPages = 1
    ForeverAlts:SetTotalPages(1)
    ForeverAlts:SetCurrentPage(1)

    if bp.pageLabel then
        bp.pageLabel:SetText(string.format("%d Alts", #filtered))
    end
    if bp.btnPagePrev then bp.btnPagePrev:Hide() end
    if bp.btnPageNext then bp.btnPageNext:Hide() end

    if bp.createRow and #filtered > #(bp.rows or {}) then
        for i = #(bp.rows or {}) + 1, #filtered do
            bp.createRow(i)
        end
    end

    if bp.emptyListMsg then
        if #filtered == 0 then bp.emptyListMsg:Show() else bp.emptyListMsg:Hide() end
    end

    local bagRowPitch = (self.IsBlizzUiPreviewEnabled and self:IsBlizzUiPreviewEnabled()) and 62 or 54
    for rowIdx, row in ipairs(bp.rows or {}) do
        if row and row.SetHeight and row.ClearAllPoints and row.GetParent then
            row:SetHeight(bagRowPitch - 2)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", row:GetParent(), "TOPLEFT", 0, -((rowIdx - 1) * bagRowPitch))
            row:SetPoint("TOPRIGHT", row:GetParent(), "TOPRIGHT", 0, -((rowIdx - 1) * bagRowPitch))
        end
        local char = filtered[rowIdx]
        if char then
            local s = summaries[char]
            local isSelected = (ForeverAlts.selectedCharKey and (char.fullName == ForeverAlts.selectedCharKey or char.name == ForeverAlts.selectedCharKey))
            if self.ApplyTemplate then
                if isSelected then
                    self:ApplyTemplate(row, "rowActive")
                else
                    self:ApplyTemplate(row, "row", {
                        bgToken = (rowIdx % 2 == 0) and "raised" or "panel",
                        bgAlpha = 0.65,
                        borderAlpha = 0.40,
                    })
                end
            end

            row.charData = char
            local classFile = char.classFile or "WARRIOR"
            local cr, cg, cb = self:GetClassColor(classFile)
            if row.classRing then
                if row.classRing.SetBackdropBorderColor then row.classRing:SetBackdropBorderColor(cr, cg, cb, 0.95) end
                if row.classRing.SetBackdropColor then row.classRing:SetBackdropColor(cr * 0.15, cg * 0.15, cb * 0.15, 0.70) end
            end
            if row.lvlText then
                row.lvlText:SetText(tostring(char.level or 1))
                row.lvlText:SetTextColor(cr, cg, cb)
            end
            if row.nameText then
                local tierTag = (char.tier == "BANK") and " |cff33ccff[BANK]|r" or (char.tier == "CORE" and " |cffffd100[CORE]|r" or "")
                row.nameText:SetText((char.name or "Unknown") .. tierTag)
                row.nameText:SetTextColor(cr, cg, cb)
            end
            if row.subText then
                local className = char.class or char.className or classFile
                local bankStr = s.bankScanned and tostring(s.bankTotal) or "--"
                local carriedStr = s.scanned and tostring(s.carriedTotal) or "--"
                local inMail = self.GetPendingBagTransitSummary and self:GetPendingBagTransitSummary(char) or 0
                local mailStr = (inMail > 0) and string.format(" · |cff57d6e8+%d mail|r", inMail) or ""
                row.subText:SetText(string.format("Lv %d %s · %s / %s slots%s", char.level or 1, className, carriedStr, bankStr, mailStr))
                row.subText:SetTextColor(mutedR, mutedG, mutedB)
            end

            if row.sep1 and row.sep1.SetVertexColor then
                row.sep1:SetVertexColor(lineR, lineG, lineB, 0.7)
            end
            if row.sep2 and row.sep2.SetVertexColor then
                row.sep2:SetVertexColor(lineR, lineG, lineB, 0.7)
            end
            if row.bankSep and row.bankSep.SetVertexColor then
                row.bankSep:SetVertexColor(lineR, lineG, lineB, 0.7)
            end
            if row.carriedNotice then
                row.carriedNotice:SetTextColor(mutedR, mutedG, mutedB)
            end
            if row.bankNoticeBtn then
                if self.ApplyTemplate then
                    self:ApplyTemplate(row.bankNoticeBtn, "panel", { bgAlpha = 0.75, borderAlpha = 0.65 })
                end
                if row.bankNoticeBtn.label then
                    row.bankNoticeBtn.label:SetTextColor(mutedR, mutedG, mutedB)
                end
            end

            -- Carried Bag Slots
            if s.scanned then
                if row.carriedNotice then row.carriedNotice:Hide() end
                if row.sep1 then row.sep1:Show() end
                if row.sep2 then row.sep2:Show() end
                for j = 1, 6 do
                    local btn = row.carriedSlots[j]
                    local slotData = s.carried[j]
                    if btn and slotData then
                        local skey = (char.fullName or char.name or "") .. ":c:" .. (slotData.tag or j)
                        btn.charData = char
                        btn.slotData = slotData
                        btn.slotScope = "carried"
                        btn.slotKey = skey
                        btn.isSelectedSlot = (bp.selectedSlotKey == skey)
                        local br, bg, bb, ba, fr, fg, fb, fa, tr, tg, tb = GetBagSlotTierStyle(self, slotData)
                        if btn.isSelectedSlot then
                            br, bg, bb, ba = 1.0, 0.92, 0.55, 1.0
                        end
                        if btn.SetBackdropColor then btn:SetBackdropColor(fr, fg, fb, fa) end
                        if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(br, bg, bb, ba) end
                        local numStr = (slotData.size or 0) <= 0 and "--" or tostring(slotData.size)
                        btn.numText:SetText(numStr)
                        btn.numText:SetTextColor(tr, tg, tb)
                        btn.tagText:SetText(slotData.tag or tostring(j))
                        btn.tagText:SetTextColor(mutedR, mutedG, mutedB)
                        btn:Show()
                    elseif btn then
                        btn.charData = nil
                        btn.slotData = nil
                        btn:Hide()
                    end
                end
            else
                if row.sep1 then row.sep1:Hide() end
                if row.sep2 then row.sep2:Hide() end
                for j = 1, 6 do
                    if row.carriedSlots[j] then
                        row.carriedSlots[j].charData = nil
                        row.carriedSlots[j].slotData = nil
                        row.carriedSlots[j]:Hide()
                    end
                end
                if row.carriedNotice then row.carriedNotice:Show() end
            end

            -- Bank Storage Slots
            local bankSlots = s.bankSlots or {}
            if not s.bankScanned or #bankSlots == 0 then
                if row.bankSep then row.bankSep:Hide() end
                for j = 1, 9 do
                    if row.bankSlots[j] then
                        row.bankSlots[j].charData = nil
                        row.bankSlots[j].slotData = nil
                        row.bankSlots[j]:Hide()
                    end
                end
                if row.bankNoticeBtn then
                    row.bankNoticeBtn.targetMode = nil
                    if not s.bankScanned then
                        row.bankNoticeBtn.label:SetText("Visit Bank on this alt to scan")
                    elseif bankMode == "bags" and s.altBankHasTabs then
                        row.bankNoticeBtn.label:SetText("Scanned via Bank Tabs — Click to switch mode")
                        row.bankNoticeBtn.targetMode = "tabs"
                    elseif bankMode == "tabs" and s.altBankHasBags then
                        row.bankNoticeBtn.label:SetText("Scanned via Bank Bags — Click to switch mode")
                        row.bankNoticeBtn.targetMode = "bags"
                    else
                        row.bankNoticeBtn.label:SetText("Visit Bank on this alt to scan")
                    end
                    row.bankNoticeBtn:Show()
                end
            else
                if row.bankNoticeBtn then row.bankNoticeBtn:Hide() end
                local hasBase = (bankSlots[1] and bankSlots[1].isBase == true)
                if row.bankSep then
                    if hasBase then row.bankSep:Show() else row.bankSep:Hide() end
                end
                local shownNextLocked = false
                for j = 1, 9 do
                    local btn = row.bankSlots[j]
                    local slotData = bankSlots[j]
                    local hideExtraLocked = (bagsConsV3 and bankMode == "tabs" and slotData and slotData.locked and shownNextLocked)
                    if btn and slotData and not hideExtraLocked then
                        local isNextTab = (bagsConsV3 and bankMode == "tabs" and slotData.locked)
                        if isNextTab then shownNextLocked = true end
                        local xPos = 570 + ((j - 1) * 44) + ((hasBase and j > 1) and 8 or 0)
                        btn:ClearAllPoints()
                        btn:SetPoint("LEFT", row, "LEFT", xPos, 0)
                        local skey = (char.fullName or char.name or "") .. ":b:" .. (slotData.tag or j)
                        btn.charData = char
                        btn.slotData = slotData
                        btn.slotScope = "bank"
                        btn.slotKey = skey
                        btn.isSelectedSlot = (bp.selectedSlotKey == skey)
                        btn:SetAlpha(slotData.locked and 0.65 or 1.0)
                        local br, bg, bb, ba, fr, fg, fb, fa, tr, tg, tb = GetBagSlotTierStyle(self, slotData)
                        if btn.isSelectedSlot then
                            br, bg, bb, ba = 1.0, 0.92, 0.55, 1.0
                        end
                        if btn.SetBackdropColor then btn:SetBackdropColor(fr, fg, fb, fa) end
                        if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(br, bg, bb, ba) end
                        local numStr = isNextTab and "+" or (slotData.locked and "LK" or ((slotData.size or 0) <= 0 and "--" or tostring(slotData.size)))
                        btn.numText:SetText(numStr)
                        btn.numText:SetTextColor(tr, tg, tb)
                        btn.tagText:SetText(isNextTab and "Next" or (slotData.tag or tostring(j)))
                        btn.tagText:SetTextColor(mutedR, mutedG, mutedB)
                        btn:Show()
                    elseif btn then
                        btn.charData = nil
                        btn.slotData = nil
                        btn:Hide()
                    end
                end
            end

            row:Show()
        else
            row.charData = nil
            row:Hide()
        end
    end
    if bp.listContainer and bp.listContainer.UpdateScrollLayout then
        bp.listContainer:UpdateScrollLayout(#filtered * bagRowPitch, false)
    end

    if bp.inspector then
        if self.ApplyTemplate then
            self:ApplyTemplate(bp.inspector, "panel")
            if bp.inspector.hintFrame then
                self:ApplyTemplate(bp.inspector.hintFrame, "raised", { bgAlpha = 0.85, borderAlpha = 0.70 })
            end
        end
        if not bp.selectedSlotKey and self.UpdateBagsInspector then
            self:UpdateBagsInspector(nil, nil, nil)
        end
    end
end
