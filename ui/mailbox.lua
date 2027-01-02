-- ============================================================================
-- ForeverAlts: Phase 6 Unified Split Mailbox Routing Control
-- File: ui/mailbox.lua
-- Provides (behind settings.polishV3, default OFF):
--   Replaces the three bracket-style mailbox buttons ([ AUTO-FILL ],
--   [ TOP UP ], [ BUFFS ]) with one coherent split button:
--     [ Auto-Fill Mail (N) ] [v]
--   Modes: Materials / Consumables / Petty Cash.
--   Zero changes to underlying FillSendMail* routing safety logic.
--   BackdropTemplateMixin guarded, combat-safe, zero OnUpdate.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

local VALID_MODES = {
    materials   = true,
    consumables = true,
    pettycash   = true,
}

local MODE_SPECS = {
    { key = "materials",   title = "Materials",   sub = "Mats, BoEs, bags, recipes" },
    { key = "consumables", title = "Consumables", sub = "Potions, elixirs, food" },
    { key = "pettycash",   title = "Petty Cash",  sub = "Gold for low-gold alts" },
}

local modeMenu = nil

function ForeverAlts:GetMailboxMode()
    local m = self._mailboxMode
    if m and VALID_MODES[m] then
        return m
    end
    return "materials"
end

function ForeverAlts:GetMailboxModeCounts()
    local summary = self.GetMailReadySummary and self:GetMailReadySummary() or nil
    local matCount = (summary and summary.totalPackages) or 0
    local heldCount = (summary and summary.heldPartialStacks) or 0
    local skippedCount = (summary and summary.skippedUnprofitable) or 0
    local potEnabled = not (ForeverAltsDB and ForeverAltsDB.potions and ForeverAltsDB.potions.enabled == false)
    local pDist = (potEnabled and self.ComputePotionDistribution) and self:ComputePotionDistribution() or nil
    local consCount = (pDist and pDist.totalPackages) or 0
    local lowAlts = (self.GetLowAltTopUpList) and self:GetLowAltTopUpList() or {}
    return {
        materials   = matCount,
        held        = heldCount,
        skipped     = skippedCount,
        consumables = consCount,
        pettycash   = #lowAlts,
        summary     = summary,
        pDist       = pDist,
        lowAlts     = lowAlts,
    }
end

function ForeverAlts:SetMailboxMode(mode)
    if not mode or not VALID_MODES[mode] then return false end
    self._mailboxMode = mode
    if self.UpdateMailAutoFillButton then
        self:UpdateMailAutoFillButton()
    end
    return true
end

function ForeverAlts:RunActiveMailboxMode(flushPartials)
    local mode = self:GetMailboxMode()
    if mode == "consumables" then
        if self.FillSendMailPotions then
            return self:FillSendMailPotions(nil, false, true)
        end
    elseif mode == "pettycash" then
        if self.FillSendMailGoldTopUp then
            return self:FillSendMailGoldTopUp()
        end
    else
        if self.FillSendMailNextBatch then
            return self:FillSendMailNextBatch(nil, false, flushPartials == true, true)
        end
    end
    return false
end

function ForeverAlts:GetMailboxModeMenu()
    return modeMenu
end

function ForeverAlts:HideMailboxModeMenu()
    if modeMenu and modeMenu.Hide then
        modeMenu:Hide()
    end
end

function ForeverAlts:HideSplitMailboxControl()
    if self.mailSplitButton and self.mailSplitButton.Hide then
        self.mailSplitButton:Hide()
    end
    if self.mailModeButton and self.mailModeButton.Hide then
        self.mailModeButton:Hide()
    end
    self:HideMailboxModeMenu()
end

local function BuildMailboxModeMenu()
    local rk = ForeverAlts.RoutingKit
    if not rk then return nil end

    local pop = CreateFrame("Frame", "ForeverAltsMailModeMenu", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    pop:SetSize(268, 174)
    pop:SetFrameStrata("FULLSCREEN_DIALOG")
    if pop.SetToplevel then pop:SetToplevel(true) end
    if pop.SetClampedToScreen then pop:SetClampedToScreen(true) end
    pop:EnableMouse(true)
    pop:Hide()

    local title = pop:CreateFontString(nil, "OVERLAY")
    rk.ApplyFont(title, 13, "")
    title:SetPoint("TOPLEFT", pop, "TOPLEFT", 12, -10)
    title:SetText("Mailbox Mode")
    pop.title = title

    pop.rows = {}
    for i, sp in ipairs(MODE_SPECS) do
        local row = rk.Row(pop, nil, { height = 42 })
        row:SetPoint("TOPLEFT", pop, "TOPLEFT", 10, -34 - ((i - 1) * 45))
        row:SetPoint("TOPRIGHT", pop, "TOPRIGHT", -10, -34 - ((i - 1) * 45))
        row.modeKey = sp.key
        row:SetContent(sp.title, sp.sub, "")
        row:SetTooltip(sp.title, sp.sub, "Click to switch the mailbox action button to this mode.")
        row:SetHandler(function()
            ForeverAlts:SetMailboxMode(sp.key)
            ForeverAlts:HideMailboxModeMenu()
        end)
        pop.rows[i] = row
    end

    modeMenu = pop
    return pop
end

function ForeverAlts:OpenMailboxModeMenu(anchor)
    if InCombatLockdown and InCombatLockdown() then
        self:Print("Cannot open Mailbox Mode menu while in combat.")
        return false
    end
    local pop = modeMenu or BuildMailboxModeMenu()
    if not pop then return false end

    if self.ApplyTemplate then
        self:ApplyTemplate(pop, "window", { bgAlpha = 0.99 })
    end
    local tr, tg, tb = self:Hex("text")
    if pop.title then pop.title:SetTextColor(tr, tg, tb) end

    local counts = self:GetMailboxModeCounts()
    local active = self:GetMailboxMode()
    for _, row in ipairs(pop.rows or {}) do
        local right = ""
        if row.modeKey == "materials" then
            if counts.materials > 0 then
                right = string.format("%d ready", counts.materials)
            elseif counts.held > 0 then
                right = string.format("%d held", counts.held)
            else
                right = "0 ready"
            end
        elseif row.modeKey == "consumables" then
            right = string.format("%d ready", counts.consumables)
        elseif row.modeKey == "pettycash" then
            right = string.format("%d alts", counts.pettycash)
        end
        row.rightText:SetText(right)
        if row.SetActive then row:SetActive(row.modeKey == active) end
        row:ApplyStyle()
    end

    pop:ClearAllPoints()
    if anchor then
        pop:SetPoint("TOPLEFT", anchor, "BOTTOMRIGHT", -268, -4)
    else
        pop:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    end
    pop:Show()
    if pop.Raise then pop:Raise() end
    return true
end

local function ApplyButtonChrome(btn, borderToken, textToken, bgAlpha)
    local pr, pg, pb = ForeverAlts:Hex("panel")
    local br, bg, bb = ForeverAlts:Hex(borderToken or "line")
    local tr, tg, tb = ForeverAlts:Hex(textToken or "text")
    if btn.SetBackdropColor then btn:SetBackdropColor(pr, pg, pb, bgAlpha or 0.95) end
    if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(br, bg, bb, 0.92) end
    if btn.label and btn.label.SetTextColor then btn.label:SetTextColor(tr, tg, tb) end
end

local function ShowSplitTooltip(anchor)
    if not GameTooltip then return end
    local counts = ForeverAlts:GetMailboxModeCounts()
    local mode = ForeverAlts:GetMailboxMode()
    local autoSend = ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.autoFillMailOnSend

    GameTooltip:SetOwner(anchor, "ANCHOR_TOPRIGHT")
    GameTooltip:ClearLines()
    if mode == "consumables" then
        GameTooltip:AddLine("ForeverAlts: Consumables & Buffs", 0.41, 0.80, 0.94)
        GameTooltip:AddLine("Left-Click: Attach queued consumables with exact stack splitting.", 0.9, 0.9, 0.9, true)
        if counts.pDist and counts.pDist.packages then
            for idx = 1, math.min(#counts.pDist.packages, 6) do
                local pkg = counts.pDist.packages[idx]
                local tag = pkg.isBankSale and " [Bank Sale]" or string.format(" (#%d)", pkg.priority or idx)
                GameTooltip:AddLine(string.format("  * %s%s: %d item(s)", pkg.destName, tag, pkg.totalQty or 0), 0.9, 0.9, 0.9)
            end
        end
    elseif mode == "pettycash" then
        GameTooltip:AddLine("ForeverAlts: Petty Cash Top-Up", 0.33, 0.89, 0.60)
        GameTooltip:AddLine("Left-Click: Load gold top-up mail for the next low-gold alt.", 0.9, 0.9, 0.9, true)
        for idx = 1, math.min(#counts.lowAlts, 6) do
            local a = counts.lowAlts[idx]
            GameTooltip:AddLine(string.format("  * %s (Lv %d): %s -> +%s",
                a.name, a.level, ForeverAlts:FormatMoney(a.currentMoney, true), ForeverAlts:FormatMoney(a.deficit, true)), 0.9, 0.9, 0.9)
        end
    else
        GameTooltip:AddLine("ForeverAlts: Mail Auto-Fill (Materials)", 0.94, 0.75, 0.25)
        GameTooltip:AddLine("Left-Click: Fill & attach items (click again to cycle alts)", 0.9, 0.9, 0.9)
        GameTooltip:AddLine("Shift+Left-Click: Flush profitable partial stacks now", 0.9, 0.9, 0.9)
        local sum = counts.summary
        if sum and (sum.totalPostageCopper or 0) > 0 then
            GameTooltip:AddLine(string.format("Ready Postage (%d slots): %s",
                sum.totalAttachments or 0, ForeverAlts:FormatMoney(sum.totalPostageCopper, true)), 0.9, 0.9, 0.9)
        end
        if counts.held > 0 then
            GameTooltip:AddLine(string.format("Held Partial Stacks: %d (wait for full stack)", counts.held), 0.96, 0.69, 0.25)
        end
        if counts.skipped > 0 then
            GameTooltip:AddLine(string.format("Profit Guard Skipped (<=30c): %d", counts.skipped), 0.33, 0.89, 0.60)
        end
    end
    GameTooltip:AddLine(string.format("Right-Click: Auto-load next on Send (%s)", autoSend and "ON" or "OFF"), 0.75, 0.85, 0.95)
    GameTooltip:AddLine(string.format("Other modes: Materials %d · Consumables %d · Petty Cash %d",
        counts.materials, counts.consumables, counts.pettycash), 0.65, 0.65, 0.65)
    GameTooltip:Show()
end

function ForeverAlts:EnsureSplitMailboxControl(parent)
    if self.mailSplitButton and self.mailModeButton then
        return self.mailSplitButton, self.mailModeButton
    end
    local host = parent or SendMailFrame
    if not host then return nil, nil end

    local mainBtn = _G["ForeverAltsMailSplitBtn"] or CreateFrame("Button", "ForeverAltsMailSplitBtn", host, BackdropTemplateMixin and "BackdropTemplate" or nil)
    mainBtn:SetSize(98, 22)
    mainBtn:ClearAllPoints()
    -- Below the window, beside its tabs: the game shows the postage right of the To box
    mainBtn:SetPoint("TOPRIGHT", host, "BOTTOMRIGHT", -31, -3)
    mainBtn:SetFrameStrata("HIGH")
    if mainBtn.SetBackdrop then
        mainBtn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            tile = false, tileSize = 0, edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
    end
    local mainLbl = mainBtn.label or mainBtn:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(mainLbl, 11, "")
    mainLbl:SetPoint("CENTER", mainBtn, "CENTER", 0, 0)
    mainBtn.label = mainLbl
    mainBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    mainBtn:SetScript("OnEnter", function(s) ShowSplitTooltip(s) end)
    mainBtn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    mainBtn:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            if ForeverAltsDB and ForeverAltsDB.settings then
                ForeverAltsDB.settings.autoFillMailOnSend = not ForeverAltsDB.settings.autoFillMailOnSend
                local state = ForeverAltsDB.settings.autoFillMailOnSend and "|cff00ff66ENABLED|r" or "|cffff8800DISABLED|r"
                ForeverAlts:Print(string.format("Auto-load next package on Send: %s.", state))
                ForeverAlts:UpdateMailAutoFillButton()
            end
        else
            local flushPartials = (IsShiftKeyDown and IsShiftKeyDown()) and true or false
            ForeverAlts:RunActiveMailboxMode(flushPartials)
        end
    end)

    local dropBtn = _G["ForeverAltsMailModeBtn"] or CreateFrame("Button", "ForeverAltsMailModeBtn", host, BackdropTemplateMixin and "BackdropTemplate" or nil)
    dropBtn:SetSize(22, 22)
    dropBtn:ClearAllPoints()
    dropBtn:SetPoint("LEFT", mainBtn, "RIGHT", 2, 0)
    dropBtn:SetFrameStrata("HIGH")
    if dropBtn.SetBackdrop then
        dropBtn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            tile = false, tileSize = 0, edgeSize = 1,
            insets = { left = 1, right = 1, top = 1, bottom = 1 },
        })
    end
    local dropLbl = dropBtn.label or dropBtn:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(dropLbl, 11, "")
    dropLbl:SetPoint("CENTER", dropBtn, "CENTER", 0, 0)
    dropLbl:SetText("v")
    dropBtn.label = dropLbl
    dropBtn:RegisterForClicks("LeftButtonUp")
    dropBtn:SetScript("OnEnter", function(s)
        if GameTooltip then
            GameTooltip:SetOwner(s, "ANCHOR_TOPRIGHT")
            GameTooltip:ClearLines()
            GameTooltip:AddLine("Switch Mailbox Mode", 0.94, 0.75, 0.25)
            GameTooltip:AddLine("Choose Materials, Consumables, or Petty Cash.", 0.9, 0.9, 0.9)
            GameTooltip:Show()
        end
    end)
    dropBtn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    dropBtn:SetScript("OnClick", function(s)
        local m = ForeverAlts:GetMailboxModeMenu()
        if m and m:IsShown() then
            ForeverAlts:HideMailboxModeMenu()
        else
            ForeverAlts:OpenMailboxModeMenu(s)
        end
    end)

    self.mailSplitButton = mainBtn
    self.mailModeButton = dropBtn
    return mainBtn, dropBtn
end

function ForeverAlts:UpdateSplitMailboxControl()
    -- Always hide the 3 legacy bracket buttons while polishV3 is active
    if self.mailAutoFillButton and self.mailAutoFillButton.Hide then self.mailAutoFillButton:Hide() end
    if self.mailTopUpButton and self.mailTopUpButton.Hide then self.mailTopUpButton:Hide() end
    if self.mailPotionsButton and self.mailPotionsButton.Hide then self.mailPotionsButton:Hide() end

    local mailEnabled = (not self.IsFeatureEnabled) or self:IsFeatureEnabled("mailRouter")
    local prefEnabled = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showMailAutoFillButton == false)
    if not mailEnabled or not prefEnabled then
        self:HideSplitMailboxControl()
        return
    end

    local mainBtn, dropBtn = self:EnsureSplitMailboxControl(SendMailFrame)
    if not mainBtn or not dropBtn then return end

    local counts = self:GetMailboxModeCounts()
    local mode = self:GetMailboxMode()
    local labelText, borderTok, textTok

    if mode == "consumables" then
        if counts.consumables > 0 then
            labelText = string.format("Buffs (%d)", counts.consumables)
            borderTok, textTok = "info", "info"
        else
            labelText = "No Buffs"
            borderTok, textTok = "line", "muted"
        end
    elseif mode == "pettycash" then
        if counts.pettycash > 0 then
            labelText = string.format("Top Up (%d)", counts.pettycash)
            borderTok, textTok = "ready", "ready"
        else
            labelText = "No Alts"
            borderTok, textTok = "line", "muted"
        end
    else
        if counts.materials > 0 then
            labelText = string.format("Auto-Fill (%d)", counts.materials)
            borderTok, textTok = "brand", "brand"
        elseif counts.held > 0 then
            labelText = string.format("Held (%d)", counts.held)
            borderTok, textTok = "warn", "warn"
        else
            labelText = "No Mail"
            borderTok, textTok = "line", "muted"
        end
    end

    if mainBtn.label then mainBtn.label:SetText(labelText) end
    ApplyButtonChrome(mainBtn, borderTok, textTok, 0.94)
    ApplyButtonChrome(dropBtn, borderTok, "text", 0.94)
    mainBtn:Show()
    dropBtn:Show()
end
