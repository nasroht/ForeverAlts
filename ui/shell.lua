-- ============================================================================
-- ForeverAlts: Phase 1 Modern Application Shell
-- File: ui/shell.lua
-- Provides:
--   1. Command Palette popover (ForeverAltsCommandPalette) anchored to top bar
--   2. Explicit Well Rested Perk Picker (ForeverAltsPerkPicker) — never mutates
--      saved perk rank on accidental status badge or card clicks
--   3. Contextual & collapsible right detail drawer (auto-open on Overview,
--      auto-collapsed on wide tabs like Professions / World & Locks / Mail)
--   4. ApplyShellV3Layout(frame, activeTab) behind settings.shellV3 (default OFF)
-- Zero OnUpdate, zero event registrations, full frame pooling, combat-safe.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

local commandPalette = nil
local perkPicker = nil
local drawerOverrides = {} -- per-tab manual override (true/false), session-local

local COMMAND_ITEMS = {
    { cmd = "next",        title = "Next alt to play",         sub = "Recommend the highest-urgency rested alt", right = "next" },
    { cmd = "plan 2",      title = "Plan 2-hour session",      sub = "Build a rested-XP leveling schedule",       right = "plan 2" },
    { cmd = "unlocked mc", title = "Unlocked for MC",          sub = "List alts with no active Molten Core lock", right = "unlocked mc" },
    { cmd = "digest",      title = "Print login digest",       sub = "Show ready cooldowns, caps, and mail",      right = "digest" },
    { cmd = "__routemap",  title = "Open Route Map",           sub = "Inspect mail & consumables routing rules",  right = "map" },
    { cmd = "__gallery",   title = "Open Component Gallery",   sub = "Preview all components across 4 themes",    right = "gallery" },
}

local PERK_RANKS = {
    { rank = 0, label = "Rank 0 (None)", cap = 150, speed = 0 },
    { rank = 1, label = "Rank 1",        cap = 156, speed = 4 },
    { rank = 2, label = "Rank 2",        cap = 162, speed = 8 },
    { rank = 3, label = "Rank 3",        cap = 168, speed = 12 },
    { rank = 4, label = "Rank 4",        cap = 174, speed = 16 },
    { rank = 5, label = "Rank 5 (Max)",  cap = 180, speed = 20 },
}

local function ApplyShellBtnColors(btn, isActive)
    if not btn then return end
    if ForeverAlts.ApplyTemplate then
        ForeverAlts:ApplyTemplate(btn, isActive and "buttonActive" or "button")
    end
    if btn.label and btn.label.SetTextColor and ForeverAlts.Hex then
        local r, g, b = ForeverAlts:Hex(isActive and "brand" or "text", 1)
        btn.label:SetTextColor(r, g, b)
    end
end

-- ----------------------------------------------------------------------------
-- 1. Command Palette Popover (replaces persistent bottom command bar)
-- ----------------------------------------------------------------------------
function ForeverAlts:GetCommandPalette()
    return commandPalette
end

function ForeverAlts:HideCommandPalette()
    if commandPalette and commandPalette.Hide then
        commandPalette:Hide()
    end
end

local function ExecuteCommandItem(item)
    if not item then return end
    ForeverAlts:HideCommandPalette()
    if item.cmd == "__gallery" then
        if ForeverAlts.OpenGallery then ForeverAlts:OpenGallery() end
    elseif item.cmd == "__routemap" then
        if ForeverAlts.OpenRouteMap then ForeverAlts:OpenRouteMap("mail") end
    else
        if ForeverAlts.ExecutePromptCommand then
            ForeverAlts:ExecutePromptCommand(item.cmd)
        end
    end
end

local function BuildCommandPalette()
    local rk = ForeverAlts.RoutingKit
    if not rk then return nil end

    local pop = CreateFrame("Frame", "ForeverAltsCommandPalette", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    pop:SetSize(420, 328)
    pop:SetFrameStrata("FULLSCREEN_DIALOG")
    if pop.SetToplevel then pop:SetToplevel(true) end
    pop:EnableMouse(true)
    pop:Hide()

    local title = pop:CreateFontString(nil, "OVERLAY")
    rk.ApplyFont(title, 14, "")
    title:SetPoint("TOPLEFT", pop, "TOPLEFT", 14, -12)
    title:SetText("Quick Commands")
    pop.title = title

    local sub = pop:CreateFontString(nil, "OVERLAY")
    rk.ApplyFont(sub, 12, "")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
    sub:SetText("Tip: type > followed by a command in the search box.")
    pop.sub = sub

    local closeBtn = rk.Button(pop, "Close", 64, 28, function()
        ForeverAlts:HideCommandPalette()
    end, "ghost")
    closeBtn:SetPoint("TOPRIGHT", pop, "TOPRIGHT", -10, -10)
    closeBtn:SetTooltip("Close", "Close Quick Commands (Esc).", nil)
    pop.closeBtn = closeBtn

    pop.rows = {}
    for i, item in ipairs(COMMAND_ITEMS) do
        local row = rk.Row(pop, nil, { height = 42 })
        row:SetPoint("TOPLEFT", pop, "TOPLEFT", 12, -52 - ((i - 1) * 44))
        row:SetPoint("TOPRIGHT", pop, "TOPRIGHT", -12, -52 - ((i - 1) * 44))
        row:SetContent(item.title, item.sub, item.right)
        row:SetTooltip(item.title, item.sub, "Click to run immediately.")
        row:SetHandler(function()
            ExecuteCommandItem(item)
        end)
        pop.rows[i] = row
    end

    commandPalette = pop
    return pop
end

function ForeverAlts:OpenCommandPalette(anchor)
    if InCombatLockdown and InCombatLockdown() then
        self:Print("Cannot open Quick Commands while in combat.")
        return false
    end
    local pop = commandPalette or BuildCommandPalette()
    if not pop then return false end
    if self.ApplyTemplate then
        self:ApplyTemplate(pop, "window", { bgAlpha = 0.99 })
    end
    local tr, tg, tb = self:Hex("text", 1)
    local mr, mg, mb = self:Hex("muted", 1)
    if pop.title then pop.title:SetTextColor(tr, tg, tb) end
    if pop.sub then pop.sub:SetTextColor(mr, mg, mb) end
    for _, row in ipairs(pop.rows or {}) do
        row:ApplyStyle()
    end
    pop:ClearAllPoints()
    if anchor then
        pop:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -6)
    else
        pop:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    end
    pop:Show()
    if pop.Raise then pop:Raise() end
    return true
end

-- ----------------------------------------------------------------------------
-- 2. Explicit Well Rested Perk Picker (replaces accidental click-to-cycle)
-- ----------------------------------------------------------------------------
function ForeverAlts:GetPerkPicker()
    return perkPicker
end

function ForeverAlts:HidePerkPicker()
    if perkPicker and perkPicker.Hide then
        perkPicker.targetChar = nil
        perkPicker:Hide()
    end
end

local function BuildPerkPicker()
    local rk = ForeverAlts.RoutingKit
    if not rk then return nil end

    local pop = CreateFrame("Frame", "ForeverAltsPerkPicker", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    pop:SetSize(320, 324)
    pop:SetFrameStrata("FULLSCREEN_DIALOG")
    if pop.SetToplevel then pop:SetToplevel(true) end
    pop:EnableMouse(true)
    pop:Hide()

    local title = pop:CreateFontString(nil, "OVERLAY")
    rk.ApplyFont(title, 14, "")
    title:SetPoint("TOPLEFT", pop, "TOPLEFT", 14, -12)
    title:SetPoint("RIGHT", pop, "RIGHT", -80, 0)
    title:SetJustifyH("LEFT")
    title:SetText("Well Rested Perk")
    pop.title = title

    local sub = pop:CreateFontString(nil, "OVERLAY")
    rk.ApplyFont(sub, 12, "")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
    sub:SetText("Select this character's perk rank.")
    pop.sub = sub

    local closeBtn = rk.Button(pop, "Close", 64, 28, function()
        ForeverAlts:HidePerkPicker()
    end, "ghost")
    closeBtn:SetPoint("TOPRIGHT", pop, "TOPRIGHT", -10, -10)
    closeBtn:SetTooltip("Close", "Close perk picker without saving (Esc).", nil)
    pop.closeBtn = closeBtn

    pop.rows = {}
    for i, spec in ipairs(PERK_RANKS) do
        local row = rk.Row(pop, nil, { height = 40 })
        row:SetPoint("TOPLEFT", pop, "TOPLEFT", 12, -52 - ((i - 1) * 43))
        row:SetPoint("TOPRIGHT", pop, "TOPRIGHT", -12, -52 - ((i - 1) * 43))
        row.rankVal = spec.rank
        row:SetContent(spec.label, string.format("Cap: %d%% · Speed: +%d%%", spec.cap, spec.speed), "")
        row:SetTooltip(spec.label, string.format("Sets rested XP cap to %d%% and accumulation speed to +%d%%.", spec.cap, spec.speed), "Click to apply explicitly.")
        row:SetHandler(function()
            local ch = pop.targetChar or ForeverAlts:GetSelectedOrCurChar()
            if ch and ForeverAlts.SetWellRestedRank then
                ForeverAlts:SetWellRestedRank(spec.rank, ch)
            end
            ForeverAlts:HidePerkPicker()
            if ForeverAlts.UpdateDetailPanel then ForeverAlts:UpdateDetailPanel(ch) end
            if ForeverAlts.Render then ForeverAlts:Render() end
        end)
        pop.rows[i] = row
    end

    perkPicker = pop
    return pop
end

function ForeverAlts:OpenPerkPicker(charData, anchor)
    if InCombatLockdown and InCombatLockdown() then
        self:Print("Cannot change Well Rested perk while in combat.")
        return false
    end
    local target = charData or self:GetSelectedOrCurChar()
    if not target then return false end
    local pop = perkPicker or BuildPerkPicker()
    if not pop then return false end
    pop.targetChar = target
    local curRank = self.GetWellRestedRank and self:GetWellRestedRank(target) or 0
    local cName = target.name or target.fullName or "Character"
    pop.title:SetText(string.format("Well Rested: %s", cName))
    if self.ApplyTemplate then
        self:ApplyTemplate(pop, "window", { bgAlpha = 0.99 })
    end
    local tr, tg, tb = self:Hex("text", 1)
    local mr, mg, mb = self:Hex("muted", 1)
    pop.title:SetTextColor(tr, tg, tb)
    pop.sub:SetTextColor(mr, mg, mb)
    for _, row in ipairs(pop.rows or {}) do
        local isCur = (row.rankVal == curRank)
        row.rightText:SetText(isCur and "Current" or "")
        row:SetActive(isCur)
    end
    pop:ClearAllPoints()
    if anchor then
        pop:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -6)
    else
        pop:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    end
    pop:Show()
    if pop.Raise then pop:Raise() end
    return true
end

-- ----------------------------------------------------------------------------
-- 3. Contextual & Collapsible Right Detail Drawer
-- ----------------------------------------------------------------------------
function ForeverAlts:IsDetailDrawerAllowed(activeTab)
    local t = activeTab or (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.activeTab) or 1
    if t == 8 or t == 10 or t == 11 or t == 13 then
        return false
    end
    if t == 7 then
        local mailV3 = (self.IsMailV3Enabled and self:IsMailV3Enabled()) == true
        local routingV2 = (self.IsRoutingUiV2Enabled and self:IsRoutingUiV2Enabled()) == true
        if mailV3 then
            local mode = self.mailTabMode or "materials"
            if mode == "materials" or mode == "map" then
                return false
            end
        elseif routingV2 then
            local mode = self.mailTabMode or "map"
            if mode == "map" then
                return false
            end
        end
    end
    return true
end

function ForeverAlts:IsDetailDrawerOpen(activeTab)
    local t = activeTab or (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.activeTab) or 1
    if not self:IsDetailDrawerAllowed(t) then
        return false
    end
    if drawerOverrides[t] ~= nil then
        return drawerOverrides[t] == true
    end
    -- Contextual default: open on Overview (Tab 1), auto-collapsed on wide tabs
    return (t == 1)
end

function ForeverAlts:ToggleDetailDrawer()
    local activeTab = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.activeTab) or 1
    if not self:IsDetailDrawerAllowed(activeTab) then return false end
    local cur = self:IsDetailDrawerOpen(activeTab)
    drawerOverrides[activeTab] = not cur
    if self.Render then
        self:Render()
    end
    return drawerOverrides[activeTab]
end

-- ----------------------------------------------------------------------------
-- 4. Lazy Top-Bar & Rested Card Control Injection + Layout Switcher
-- ----------------------------------------------------------------------------
local function EnsureShellV3Widgets(frame)
    if not frame then return end
    local rk = ForeverAlts.RoutingKit
    if not rk then return end

    if not frame.btnCommands and frame.topBar and frame.searchBox then
        local btnCmd = rk.Button(frame.topBar, "Commands", 92, 28, function(bSelf)
            if commandPalette and commandPalette:IsShown() then
                ForeverAlts:HideCommandPalette()
            else
                ForeverAlts:OpenCommandPalette(bSelf)
            end
        end, "secondary")
        btnCmd:SetPoint("LEFT", frame.searchBox, "RIGHT", 8, 0)
        btnCmd:SetTooltip("Quick Commands", "Open the command palette (next, plan 2, unlocked mc, digest, gallery, route map).", "Or type > command in the search box.")
        btnCmd:Hide()
        frame.btnCommands = btnCmd
    end

    if not frame.btnDrawerToggle and frame.topBar and frame.btnHelp then
        local btnDrawer = rk.Button(frame.topBar, "Details", 72, 28, function()
            ForeverAlts:ToggleDetailDrawer()
        end, "secondary")
        btnDrawer:SetPoint("RIGHT", frame.btnHelp, "LEFT", -8, 0)
        btnDrawer:SetTooltip("Character Details", "Show or collapse the contextual right detail drawer for this tab.", nil)
        btnDrawer:Hide()
        frame.btnDrawerToggle = btnDrawer
    end

    local dp = frame.detailPanel
    local rc = dp and dp.restedCard
    if rc and not rc.btnChangePerk then
        local btnChange = rk.Button(rc, "Change", 68, 28, function(bSelf)
            local selChar = ForeverAlts:GetSelectedOrCurChar()
            ForeverAlts:OpenPerkPicker(selChar, bSelf)
        end, "ghost")
        btnChange:SetPoint("BOTTOMRIGHT", rc, "BOTTOMRIGHT", -8, 6)
        btnChange:SetTooltip("Change Well Rested Perk", "Opens an explicit R0-R5 selector for this character's perk rank.", "Status badge and card clicks never modify saved ranks.")
        btnChange:Hide()
        rc.btnChangePerk = btnChange
    end
end

function ForeverAlts:ApplyShellV3Layout(frame, activeTab)
    if not frame then return end
    local v3 = (self.IsShellV3Enabled and self:IsShellV3Enabled()) == true
    local tab = activeTab or (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.activeTab) or 1

    EnsureShellV3Widgets(frame)

    if v3 then
        -- Hide persistent bottom command bar & expand workspace vertically
        if frame.cmdBar then frame.cmdBar:Hide() end
        if frame.resizeGrip and frame.SetParent then
            frame.resizeGrip:SetParent(frame)
            frame.resizeGrip:ClearAllPoints()
            frame.resizeGrip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
            frame.resizeGrip:Show()
        end
        if frame.sidebar then
            frame.sidebar:ClearAllPoints()
            frame.sidebar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -48)
            frame.sidebar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
        end

        -- Dual-purpose top search placeholder + Commands button
        if frame.searchBox and frame.searchBox.placeholder then
            frame.searchBox.placeholder:SetText("Search alts or type > command...")
        end
        if frame.btnCommands then
            frame.btnCommands:Show()
            ApplyShellBtnColors(frame.btnCommands, commandPalette and commandPalette:IsShown())
        end

        -- Clean non-bracket close button
        if frame.btnClose then
            frame.btnClose:SetHeight(28)
            if frame.btnClose.label then frame.btnClose.label:SetText("X") end
        end
        if frame.btnHelp then
            frame.btnHelp:SetHeight(28)
        end

        -- Contextual right drawer toggle + re-anchor btnPerk cleanly
        local allowDrawer = self:IsDetailDrawerAllowed(tab)
        local drawerOpen = allowDrawer and self:IsDetailDrawerOpen(tab)
        if frame.btnDrawerToggle then
            if allowDrawer then
                frame.btnDrawerToggle:Show()
                ApplyShellBtnColors(frame.btnDrawerToggle, drawerOpen)
            else
                frame.btnDrawerToggle:Hide()
            end
        end
        if frame.btnPerk then
            frame.btnPerk:SetHeight(28)
            frame.btnPerk:ClearAllPoints()
            if allowDrawer and frame.btnDrawerToggle then
                frame.btnPerk:SetPoint("RIGHT", frame.btnDrawerToggle, "LEFT", -8, 0)
            elseif frame.btnHelp then
                frame.btnPerk:SetPoint("RIGHT", frame.btnHelp, "LEFT", -8, 0)
            end
            local curTxt = frame.btnPerk.label and frame.btnPerk.label:GetText() or ""
            curTxt = curTxt:gsub("^%[%s*", ""):gsub("%s*%]$", "")
            if frame.btnPerk.label then frame.btnPerk.label:SetText(curTxt) end
        end

        -- Hide standalone Features nav button (folded inside Settings) & compact stack
        if frame.sidebarNavButtons then
            local prevNav = nil
            local acOn = (self.IsActionCenterV3Enabled and self:IsActionCenterV3Enabled()) == true
            if frame.btnActionCenter then
                if acOn then
                    frame.btnActionCenter:ClearAllPoints()
                    frame.btnActionCenter:SetPoint("TOPLEFT", frame.sidebar, "TOPLEFT", 10, -14)
                    frame.btnActionCenter:Show()
                    prevNav = frame.btnActionCenter
                else
                    frame.btnActionCenter:Hide()
                end
            end
            for _, navBtn in ipairs(frame.sidebarNavButtons) do
                if navBtn.tabId == 12 then
                    navBtn:Hide()
                elseif navBtn:IsShown() then
                    navBtn:ClearAllPoints()
                    if not prevNav then
                        navBtn:SetPoint("TOPLEFT", frame.sidebar, "TOPLEFT", 10, -14)
                    else
                        navBtn:SetPoint("TOPLEFT", prevNav, "BOTTOMLEFT", 0, -6)
                    end
                    prevNav = navBtn
                end
            end
        end

        -- Apply drawer open/collapsed state + expand mainCol full-width when closed
        if frame.detailPanel then
            if drawerOpen then
                frame.detailPanel:ClearAllPoints()
                frame.detailPanel:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -56)
                frame.detailPanel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 12)
                frame.detailPanel:Show()
            else
                frame.detailPanel:Hide()
            end
            if frame.detailPanel.restedCard and frame.detailPanel.restedCard.btnChangePerk then
                frame.detailPanel.restedCard.btnChangePerk:Show()
            end
        end
        if frame.mainCol then
            frame.mainCol:ClearAllPoints()
            frame.mainCol:SetPoint("TOPLEFT", frame.sidebar, "TOPRIGHT", 14, -8)
            if drawerOpen and frame.detailPanel then
                frame.mainCol:SetPoint("BOTTOMRIGHT", frame.detailPanel, "BOTTOMLEFT", -12, 0)
            else
                frame.mainCol:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 12)
            end
        end
    else
        -- Restore legacy Phase 0 / v1.16.0 layout 100% verbatim
        if frame.cmdBar then frame.cmdBar:Show() end
        if frame.btnCommands then frame.btnCommands:Hide() end
        if frame.btnDrawerToggle then frame.btnDrawerToggle:Hide() end
        self:HideCommandPalette()
        self:HidePerkPicker()
        if frame.searchBox and frame.searchBox.placeholder then
            frame.searchBox.placeholder:SetText("Search name, class, profession...")
        end
        if frame.btnClose then
            frame.btnClose:SetHeight(22)
            if frame.btnClose.label then frame.btnClose.label:SetText("[ X ]") end
        end
        if frame.btnHelp then
            frame.btnHelp:SetHeight(22)
        end
        if frame.btnPerk and frame.btnHelp then
            frame.btnPerk:SetHeight(22)
            frame.btnPerk:ClearAllPoints()
            frame.btnPerk:SetPoint("RIGHT", frame.btnHelp, "LEFT", -8, 0)
        end
        if frame.sidebar then
            frame.sidebar:ClearAllPoints()
            frame.sidebar:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -48)
            frame.sidebar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 34)
        end
        if frame.sidebarNavButtons then
            local prevNav = nil
            local acOn = (self.IsActionCenterV3Enabled and self:IsActionCenterV3Enabled()) == true
            if frame.btnActionCenter then
                if acOn then
                    frame.btnActionCenter:ClearAllPoints()
                    frame.btnActionCenter:SetPoint("TOPLEFT", frame.sidebar, "TOPLEFT", 10, -14)
                    frame.btnActionCenter:Show()
                    prevNav = frame.btnActionCenter
                else
                    frame.btnActionCenter:Hide()
                end
            end
            for _, navBtn in ipairs(frame.sidebarNavButtons) do
                if navBtn.tabId == 12 then navBtn:Show() end
                if navBtn:IsShown() then
                    navBtn:ClearAllPoints()
                    if not prevNav then
                        navBtn:SetPoint("TOPLEFT", frame.sidebar, "TOPLEFT", 10, -14)
                    else
                        navBtn:SetPoint("TOPLEFT", prevNav, "BOTTOMLEFT", 0, -8)
                    end
                    prevNav = navBtn
                end
            end
        end
        if frame.detailPanel then
            frame.detailPanel:ClearAllPoints()
            frame.detailPanel:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -56)
            frame.detailPanel:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 42)
            if frame.detailPanel.restedCard and frame.detailPanel.restedCard.btnChangePerk then
                frame.detailPanel.restedCard.btnChangePerk:Hide()
            end
        end
        if frame.mainCol and frame.detailPanel then
            frame.mainCol:ClearAllPoints()
            frame.mainCol:SetPoint("TOPLEFT", frame.sidebar, "TOPRIGHT", 14, -8)
            frame.mainCol:SetPoint("BOTTOMRIGHT", frame.detailPanel, "BOTTOMLEFT", -12, 0)
        end
    end
end
