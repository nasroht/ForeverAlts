-- ============================================================================
-- ForeverAlts: Tab 8 (Settings) & Tab 12 (Features) Panel
-- File: ui/tabs_settings.lua
-- Extracted from ui.lua (Phase 3 Seam 3e).
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

-- Interactive Settings & Preferences Modal Dialog
-- ----------------------------------------------------------------------------

local function CreateChatDropdown(sd)
    local dd = CreateFrame("Frame", "ForeverAltsChatDropdown", sd, BackdropTemplateMixin and "BackdropTemplate" or nil)
    dd:Hide()
    dd:SetFrameStrata("TOOLTIP")
    dd:EnableMouse(true)
    tinsert(UISpecialFrames, "ForeverAltsChatDropdown")
    dd:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    dd.buttons = {}
    sd.chatDropdown = dd
    return dd
end

function ForeverAlts:ToggleChatSourceDropdown()
    local sd = self:GetSettingsDialog()
    if not sd then return end
    local dd = sd.chatDropdown or CreateChatDropdown(sd)
    if dd:IsShown() then
        dd:Hide()
        return
    end

    local t = self:GetTheme()
    if dd.SetBackdropColor then
        dd:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.98)
    end
    if dd.SetBackdropBorderColor then
        dd:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1)
    end

    local profiles = self:GetChatProfilesList()
    dd:ClearAllPoints()
    dd:SetPoint("TOPLEFT", sd.btnChatSource, "BOTTOMLEFT", 0, -2)
    dd:SetWidth(260)

    for _, b in ipairs(dd.buttons) do b:Hide() end

    if #profiles == 0 then
        local btn = dd.buttons[1]
        if not btn then
            btn = ForeverAlts.CreateRetroButton(dd, "No saved chat snapshots", 252, 22, nil, 10)
            table.insert(dd.buttons, btn)
        end
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", dd, "TOPLEFT", 4, -4)
        btn.label:SetText("(No chat snapshots saved yet)")
        btn.label:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
        btn:SetScript("OnClick", function() dd:Hide() end)
        btn:Show()
        dd:SetHeight(30)
    else
        local itemH = 22
        local spacing = 2
        local totalH = 8 + (#profiles * (itemH + spacing))
        dd:SetHeight(totalH)

        for i, p in ipairs(profiles) do
            local btn = dd.buttons[i]
            if not btn then
                btn = ForeverAlts.CreateRetroButton(dd, "", 252, itemH, nil, 10)
                table.insert(dd.buttons, btn)
            end
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", dd, "TOPLEFT", 4, -4 - ((i - 1) * (itemH + spacing)))

            local isSelected = (sd.selectedChatSource == p.key)
            local tag = p.isCurrent and " (Current)" or ""
            local labelTxt = string.format("%s%s (%d tabs)%s", isSelected and "* " or "  ", p.name, p.numWindows, tag)
            btn.label:SetText(labelTxt)
            btn.label:SetJustifyH("LEFT")
            btn.label:ClearAllPoints()
            btn.label:SetPoint("LEFT", btn, "LEFT", 8, 0)

            local classColor = (ForeverAlts.FALLBACK_CLASS_COLORS and ForeverAlts.FALLBACK_CLASS_COLORS[p.class]) or t.primary
            if isSelected then
                btn.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
                if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 1) end
            else
                btn.label:SetTextColor(classColor.r or t.primary[1], classColor.g or t.primary[2], classColor.b or t.primary[3])
                if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.3) end
            end

            btn:SetScript("OnClick", function()
                sd.selectedChatSource = p.key
                sd.btnChatSource.label:SetText(string.format("Source: %s (%d tabs) [v]", p.name, p.numWindows))
                if sd.chatStatus then
                    sd.chatStatus:SetText(string.format("Selected source: |cffffd700%s|r (%d windows). Click [ Copy Chat Layout ] to apply.", p.name, p.numWindows))
                end
                dd:Hide()
                if ForeverAlts.UpdateSettingsDialog then ForeverAlts:UpdateSettingsDialog() end
                if ForeverAlts.PlayRetroSound then ForeverAlts.PlayRetroSound() end
            end)
            btn:Show()
        end
    end

    dd:Show()
end

function ForeverAlts:CreateSettingsPanel()
    local existingSD = self:GetSettingsDialog()
    if existingSD then return existingSD end

    local parent = self:GetMainFrame() or UIParent
    local sd = CreateFrame("Frame", "ForeverAltsSettingsDialog", parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    sd:Hide()
    sd:SetSize(680, 646)
    sd:EnableMouse(true)
    sd:SetScript("OnHide", function(self)
        if self.chatDropdown then
            self.chatDropdown:Hide()
        end
    end)

    sd:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })

    -- Title & Subtitle
    local function AttachSettingsTooltip(widget, ttTitle, ttBody, ttNote)
        if ForeverAlts.AttachTooltip then
            ForeverAlts:AttachTooltip(widget, ttTitle, ttBody, ttNote, "ANCHOR_TOP")
        end
    end

    local title = sd:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(title, 15, "OUTLINE")
    title:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -16)
    title:SetText("FOREVERALTS :: SETTINGS & PREFERENCES")
    sd.title = title

    local sub = sd:CreateFontString(nil, "OVERLAY")
    self:SetWidgetFont(sub, 12, "")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    sub:SetText("Configure visual themes, typography size, UI scale, and addon automations.")
    sd.sub = sub

    local topClose = ForeverAlts.CreateRetroButton(sd, "[X]", 32, 20, function()
        ForeverAlts:SwitchTab(1)
    end)
    topClose:SetPoint("TOPRIGHT", sd, "TOPRIGHT", -16, -16)
    topClose:Hide()
    sd.topClose = topClose

    -- Phase 1 shellV3: [ General | Features ] sub-tab switcher inside Settings
    local btnSubFeatures = ForeverAlts.CreateRetroButton(sd, "Features", 88, 28, function()
        sd.activeSettingsPage = "features"
        ForeverAlts:UpdateSettingsDialog()
    end, 12)
    btnSubFeatures:SetPoint("TOPRIGHT", sd, "TOPRIGHT", -16, -16)
    AttachSettingsTooltip(btnSubFeatures, "Features", "Toggle tabs, tooltips, and experimental phase flags.")
    btnSubFeatures:Hide()
    sd.btnSubFeatures = btnSubFeatures

    local btnSubGeneral = ForeverAlts.CreateRetroButton(sd, "General", 88, 28, function()
        sd.activeSettingsPage = "general"
        ForeverAlts:UpdateSettingsDialog()
    end, 12)
    btnSubGeneral:SetPoint("RIGHT", btnSubFeatures, "LEFT", -6, 0)
    AttachSettingsTooltip(btnSubGeneral, "General Settings", "Configure themes, UI size, audio, and automations.")
    btnSubGeneral:Hide()
    sd.btnSubGeneral = btnSubGeneral

        -- Section 1: Themes
        local secTheme = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(secTheme, 13, "OUTLINE")
        secTheme:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -68)
        secTheme:SetText("[ COLOR THEMES ]")
        sd.secTheme = secTheme

        local themes = {
            { key = "DEFAULT", name = "Default" },
            { key = "BLIZZARD", name = "Blizzard Gold" },
            { key = "AMBER", name = "VT220 Amber" },
            { key = "GREEN", name = "Phosphor CRT" },
            { key = "CYAN", name = "Cyberdeck Cyan" },
            { key = "MONO", name = "Monochrome" },
            { key = "COLORBLIND", name = "Phosphor Safe" },
            { key = "SYNTHWAVE", name = "Synthwave CRT" },
            { key = "DRACULA", name = "Dracula Terminal" },
            { key = "OBSIDIAN", name = "Obsidian Gold (Spacious)", desc = "Warm Obsidian & Gold palette with spacious row layout." },
        }
        sd.themeButtons = {}
        for i, info in ipairs(themes) do
            local col = (i - 1) % 3
            local row = math.floor((i - 1) / 3)
            local btn = ForeverAlts.CreateRetroButton(sd, info.name, 206, 22, function()
                ForeverAltsDB.settings = ForeverAltsDB.settings or {}
                ForeverAltsDB.settings.theme = info.key
                ForeverAltsDB.settings.themeExplicit = true
                ForeverAltsDB.settings.blizzUiPreview = (info.key == "OBSIDIAN")
                ForeverAlts:ApplyTheme()
                ForeverAlts:Render()
                ForeverAlts:UpdateSettingsDialog()
            end, 11)
            btn:SetPoint("TOPLEFT", sd, "TOPLEFT", 20 + (col * 217), -90 - (row * 26))
            btn.themeKey = info.key
            btn.themeName = info.name
            AttachSettingsTooltip(btn, "Theme: " .. info.name, info.desc or "Switch the dashboard color palette immediately.")
            table.insert(sd.themeButtons, btn)
        end

        -- Section 2: Interface Font Size
        local secFont = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(secFont, 13, "OUTLINE")
        secFont:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -200)
        secFont:SetText("[ INTERFACE FONT SIZE ]")
        sd.secFont = secFont

        local fontSizes = { 12, 14, 16, 18, 20, 22, 24 }
        sd.fontButtons = {}
        for i, sz in ipairs(fontSizes) do
            local label = (sz == 18) and string.format("%dpx*", sz) or string.format("%dpx", sz)
            local btn = ForeverAlts.CreateRetroButton(sd, label, 85, 22, function()
                ForeverAlts:SetFontSize(sz)
                ForeverAlts:UpdateSettingsDialog()
            end, 11)
            btn:SetPoint("TOPLEFT", sd, "TOPLEFT", 20 + ((i - 1) * 92), -222)
            btn.fontSize = sz
            AttachSettingsTooltip(btn, string.format("Font Size: %dpx", sz), "Adjust text size across tables and panels.", (sz == 18) and "Default size." or nil)
            table.insert(sd.fontButtons, btn)
        end

        -- Section 3: Display Scale
        local secScale = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(secScale, 13, "OUTLINE")
        secScale:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -254)
        secScale:SetText("[ DISPLAY & PANEL SCALE ]")
        sd.secScale = secScale

        local scaleList = { 0.8, 0.9, 1.0, 1.15, 1.3, 1.45 }
        sd.scaleButtons = {}
        for i, sc in ipairs(scaleList) do
            local pct = math.floor(sc * 100 + 0.5)
            local label = (math.abs(sc - 1.0) < 0.05) and string.format("%d%%*", pct) or string.format("%d%%", pct)
            local btn = ForeverAlts.CreateRetroButton(sd, label, 100, 22, function()
                ForeverAlts:SetScale(sc)
                ForeverAlts:Render()
                ForeverAlts:UpdateSettingsDialog()
            end, 11)
            btn:SetPoint("TOPLEFT", sd, "TOPLEFT", 20 + ((i - 1) * 108), -276)
            btn.scaleVal = sc
            AttachSettingsTooltip(btn, string.format("UI Scale: %d%%", pct), "Scale the entire ForeverAlts window larger or smaller.", (math.abs(sc - 1.0) < 0.05) and "Default scale." or nil)
            table.insert(sd.scaleButtons, btn)
        end

        -- Design System v3 Controls (shown only when designSystemV3 is ON)
        sd.modernThemeButtons = {}
        local modernOrder = ForeverAlts.MODERN_THEME_ORDER or { "OBSIDIAN", "MIDNIGHT", "COLORBLIND", "GRAPHITE" }
        for i, tKey in ipairs(modernOrder) do
            local tok = ForeverAlts.THEME_TOKENS and ForeverAlts.THEME_TOKENS[tKey]
            local tName = (tok and tok.name) or tKey
            local tDesc = (tok and tok.desc) or "Switch the dashboard color palette immediately."
            local col = (i - 1) % 2
            local row = math.floor((i - 1) / 2)
            local btn = ForeverAlts.CreateRetroButton(sd, tName, 310, 28, function()
                ForeverAltsDB.settings = ForeverAltsDB.settings or {}
                ForeverAltsDB.settings.theme = tKey
                ForeverAltsDB.settings.themeExplicit = true
                ForeverAltsDB.settings.blizzUiPreview = (tKey == "OBSIDIAN")
                ForeverAlts:ApplyTheme()
                ForeverAlts:Render()
                ForeverAlts:UpdateSettingsDialog()
            end, 12)
            btn:SetPoint("TOPLEFT", sd, "TOPLEFT", 20 + (col * 322), -94 - (row * 34))
            btn.themeKey = tKey
            btn.themeName = tName
            AttachSettingsTooltip(btn, "Theme: " .. tName, tDesc)
            btn:Hide()
            table.insert(sd.modernThemeButtons, btn)
        end

        local btnOpenGallery = ForeverAlts.CreateRetroButton(sd, "Open Component Gallery", 200, 28, function()
            if ForeverAlts.OpenGallery then
                ForeverAlts:OpenGallery()
            end
        end, 12)
        btnOpenGallery:SetPoint("TOPLEFT", sd, "TOPLEFT", 452, -62)
        AttachSettingsTooltip(btnOpenGallery, "Component Gallery", "Preview every Design System v3 component across all 4 themes (/falts gallery).")
        btnOpenGallery:Hide()
        sd.btnOpenGallery = btnOpenGallery

        sd.uiSizeButtons = {}
        local uiSizeOrder = ForeverAlts.UI_SIZE_ORDER or { "compact", "standard", "large", "xlarge" }
        for i, sKey in ipairs(uiSizeOrder) do
            local sDef = ForeverAlts.UI_SIZES and ForeverAlts.UI_SIZES[sKey]
            local sLabel = (sDef and sDef.label) or sKey
            local btn = ForeverAlts.CreateRetroButton(sd, sLabel, 152, 28, function()
                if ForeverAlts.SetUISize then
                    ForeverAlts:SetUISize(sKey)
                end
                ForeverAlts:UpdateSettingsDialog()
            end, 12)
            btn:SetPoint("TOPLEFT", sd, "TOPLEFT", 20 + ((i - 1) * 160), -226)
            btn.sizeKey = sKey
            btn.sizeLabel = sLabel
            AttachSettingsTooltip(btn, "UI Size: " .. sLabel, "Sets window scale and base text size together in one step.")
            btn:Hide()
            table.insert(sd.uiSizeButtons, btn)
        end

        -- Section 4: Interface & Automation Toggles
        local secToggles = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(secToggles, 13, "OUTLINE")
        secToggles:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -308)
        secToggles:SetText("[ INTERFACE & AUTOMATION ]")
        sd.secToggles = secToggles

        -- Col 1 toggles (x = 20, width = 310)
        local btnAudio = ForeverAlts.CreateRetroButton(sd, "Audio SFX: ENABLED", 310, 26, function()
            ForeverAltsDB.settings = ForeverAltsDB.settings or {}
            ForeverAltsDB.settings.soundDisabled = not ForeverAltsDB.settings.soundDisabled
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnAudio:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -332)
        AttachSettingsTooltip(btnAudio, "Audio SFX", "Play or mute interface click and confirmation sounds.")
        sd.btnAudio = btnAudio

        local btnSort = ForeverAlts.CreateRetroButton(sd, "Bag Sort Button: ENABLED", 310, 26, function()
            local cur = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showBagSortButton == false)
            ForeverAlts:ToggleBagSortButton(not cur, true)
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnSort:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -362)
        AttachSettingsTooltip(btnSort, "Bag [S] Sort Button", "Show or hide the compact [S] sort button on Blizzard bags.", "Auto-hides if Bagnon/Baganator/BetterBags is installed.")
        sd.btnSort = btnSort

        local btnTip = ForeverAlts.CreateRetroButton(sd, "Alt Count Tooltips: ENABLED", 310, 26, function()
            local cur = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showAltCountTooltips == false)
            ForeverAlts:ToggleAltCountTooltips(not cur, true)
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnTip:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -392)
        AttachSettingsTooltip(btnTip, "Alt Count Tooltips", "Show how many copies of an item each alt owns on hover.", "Auto-suppresses duplicate counts with third-party bag addons.")
        sd.btnTip = btnTip

        -- Col 2 toggles (x = 345, width = 310)
        local btnMail = ForeverAlts.CreateRetroButton(sd, "Mail Auto-Fill: ENABLED", 310, 26, function()
            local cur = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showMailAutoFillButton == false)
            ForeverAlts:ToggleMailAutoFillButton(not cur)
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnMail:SetPoint("TOPLEFT", sd, "TOPLEFT", 345, -332)
        AttachSettingsTooltip(btnMail, "Mail Auto-Fill Button", "Show or hide [ AUTO-FILL ] and [ TOP UP ] on Send Mail.")
        sd.btnMail = btnMail

        local btnCons = ForeverAlts.CreateRetroButton(sd, "Consumables & Buffs: ENABLED", 310, 26, function()
            if ForeverAlts.TogglePotionAutoSend then
                ForeverAlts:TogglePotionAutoSend()
            else
                local pdb = ForeverAlts.EnsurePotionsDB and ForeverAlts:EnsurePotionsDB()
                if pdb then pdb.enabled = (pdb.enabled == false) end
            end
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnCons:SetPoint("TOPLEFT", sd, "TOPLEFT", 345, -362)
        btnCons:HookScript("OnEnter", function(sSelf)
            if GameTooltip then
                if GameTooltip.SetOwner then GameTooltip:SetOwner(sSelf, "ANCHOR_TOP") end
                if GameTooltip.ClearLines then GameTooltip:ClearLines() end
                if GameTooltip.AddLine then
                    GameTooltip:AddLine("Consumables & Buffs Router (Tab 11)", 1, 0.82, 0)
                    GameTooltip:AddLine("Controls reserve-protected routing for Potions, Elixirs,", 0.88, 0.88, 0.88, true)
                    GameTooltip:AddLine("Flasks, Stat Scrolls, Buff Food, and Weapon Imbues.", 0.88, 0.88, 0.88, true)
                    GameTooltip:AddLine("Plain food/water/bandages stay protected in bags (/falts mailconsumables).", 0.65, 0.72, 0.82, true)
                end
                if GameTooltip.Show then GameTooltip:Show() end
            end
        end)
        btnCons:HookScript("OnLeave", function()
            if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end
        end)
        sd.btnCons = btnCons

        local btnAutoSend = ForeverAlts.CreateRetroButton(sd, "Auto-Fill Next on Send: ENABLED", 310, 26, function()
            ForeverAltsDB.settings = ForeverAltsDB.settings or {}
            ForeverAltsDB.settings.autoFillMailOnSend = (ForeverAltsDB.settings.autoFillMailOnSend == false)
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnAutoSend:SetPoint("TOPLEFT", sd, "TOPLEFT", 345, -392)
        AttachSettingsTooltip(btnAutoSend, "Auto-Fill Next on Send", "After clicking Send Mail, automatically stage the next alt's package.")
        sd.btnAutoSend = btnAutoSend

        local btnGroupFaction = ForeverAlts.CreateRetroButton(sd, "Group By Faction: DISABLED", 310, 26, function()
            ForeverAlts:ToggleGroupByFaction()
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnGroupFaction:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -422)
        AttachSettingsTooltip(btnGroupFaction, "Group By Faction", "Keep Alliance and Horde characters grouped separately when sorting.")
        sd.btnGroupFaction = btnGroupFaction

        local btnSkipMaxed = ForeverAlts.CreateRetroButton(sd, "Overflow Maxed (300) to Bank: ENABLED", 310, 26, function()
            ForeverAlts:ToggleSkipMaxedCrafters()
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnSkipMaxed:SetPoint("TOPLEFT", sd, "TOPLEFT", 345, -422)
        AttachSettingsTooltip(btnSkipMaxed, "Overflow Maxed Crafters (Skill 300)", "300 is the max Artisan profession skill level in WoW Classic/Forever. When ON, extra materials for a crafter already at 300/300 overflow to your Bank Alt instead.", "Explicit mail stream checkboxes still override this rule.")
        sd.btnSkipMaxed = btnSkipMaxed

        -- Section 5: Chat Layout Cloner
        local secChat = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(secChat, 13, "OUTLINE")
        secChat:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -462)
        secChat:SetText("[ CHAT LAYOUT CLONER ]")
        sd.secChat = secChat

        local chatDesc = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(chatDesc, 11, "")
        chatDesc:SetPoint("TOPLEFT", secChat, "BOTTOMLEFT", 0, -4)
        chatDesc:SetText("Clone chat windows, tabs, font sizes, message groups, channels, and positions from an alt to this character.")
        sd.chatDesc = chatDesc

        local btnChatSource = ForeverAlts.CreateRetroButton(sd, "Source: [Select Alt] [v]", 260, 26, function()
            ForeverAlts:ToggleChatSourceDropdown()
        end, 11)
        btnChatSource:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -502)
        AttachSettingsTooltip(btnChatSource, "Chat Source Alt", "Pick a character whose saved chat layout you want to copy or sync.")
        sd.btnChatSource = btnChatSource

        local btnChatCopy = ForeverAlts.CreateRetroButton(sd, "[ Copy Chat Layout ]", 160, 26, function()
            if not sd.selectedChatSource then
                if sd.chatStatus then
                    sd.chatStatus:SetText("|cffff4444Please select a source alt from the dropdown first.|r")
                end
                return
            end
            local ok, msg = ForeverAlts:CopyChatSettings(sd.selectedChatSource)
            if sd.chatStatus then
                sd.chatStatus:SetText(ok and ("|cff00ff66" .. msg .. "|r") or ("|cffff4444" .. msg .. "|r"))
            end
            ForeverAlts:Print(ok and ("|cff00ff66" .. msg .. "|r") or ("|cffff4444" .. msg .. "|r"))
        end, 11)
        btnChatCopy:SetPoint("LEFT", btnChatSource, "RIGHT", 10, 0)
        AttachSettingsTooltip(btnChatCopy, "Copy Chat Layout", "Apply the selected alt's chat windows, tabs, fonts, and channels to this character.")
        sd.btnChatCopy = btnChatCopy

        local btnChatSave = ForeverAlts.CreateRetroButton(sd, "[ Save Current ]", 140, 26, function()
            local ok, count = ForeverAlts:CaptureChatSettings()
            if ok then
                local msg = string.format("Snapshot saved (%d chat windows captured).", count)
                if sd.chatStatus then
                    sd.chatStatus:SetText("|cff00ff66" .. msg .. "|r")
                end
                ForeverAlts:Print("|cff00ff66" .. msg .. "|r")
                ForeverAlts:UpdateSettingsDialog()
            else
                local msg = tostring(count or "Failed to capture chat.")
                if sd.chatStatus then
                    sd.chatStatus:SetText("|cffff4444" .. msg .. "|r")
                end
                ForeverAlts:Print("|cffff4444" .. msg .. "|r")
            end
        end, 11)
        btnChatSave:SetPoint("LEFT", btnChatCopy, "RIGHT", 10, 0)
        AttachSettingsTooltip(btnChatSave, "Save Current Chat", "Snapshot this character's current chat window layout and channels.")
        sd.btnChatSave = btnChatSave

        local btnChatAutoSync = ForeverAlts.CreateRetroButton(sd, "Auto-Sync All Alts on Login: OFF", 370, 26, function()
            local enabled, masterKey = ForeverAlts:GetChatAutoSyncConfig()
            local selected = sd.selectedChatSource
            local ok, msg
            if enabled and (not selected or masterKey == selected) then
                ok, msg = ForeverAlts:SetChatAutoSync(false)
            else
                if not selected or selected == "" then
                    if sd.chatStatus then
                        sd.chatStatus:SetText("|cffff4444Please select a source alt from the dropdown first.|r")
                    end
                    return
                end
                ok, msg = ForeverAlts:SetChatAutoSync(true, selected)
            end
            if sd.chatStatus then
                sd.chatStatus:SetText(ok and ("|cff00ff66" .. msg .. "|r") or ("|cffff4444" .. msg .. "|r"))
            end
            ForeverAlts:Print(ok and ("|cff00ff66" .. msg .. "|r") or ("|cffff4444" .. msg .. "|r"))
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnChatAutoSync:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -534)
        AttachSettingsTooltip(btnChatAutoSync, "Auto-Sync Chat on Login", "Automatically apply the selected master chat layout to every alt when they log in.")
        sd.btnChatAutoSync = btnChatAutoSync

        local btnChatSyncReset = ForeverAlts.CreateRetroButton(sd, "[ Re-Sync All Alts ]", 200, 26, function()
            local ok, msg = ForeverAlts:ForceResyncAllAltsChat(sd.selectedChatSource)
            if sd.chatStatus then
                sd.chatStatus:SetText(ok and ("|cff00ff66" .. msg .. "|r") or ("|cffff4444" .. msg .. "|r"))
            end
            ForeverAlts:Print(ok and ("|cff00ff66" .. msg .. "|r") or ("|cffff4444" .. msg .. "|r"))
            ForeverAlts:UpdateSettingsDialog()
        end, 11)
        btnChatSyncReset:SetPoint("LEFT", btnChatAutoSync, "RIGHT", 10, 0)
        AttachSettingsTooltip(btnChatSyncReset, "Re-Sync All Alts", "Reset sync stamps so every alt re-applies the master chat layout on next login.")
        sd.btnChatSyncReset = btnChatSyncReset

        local chatStatus = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(chatStatus, 11, "")
        chatStatus:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -566)
        chatStatus:SetText("Select a source alt above and click [ Copy Chat Layout ] or enable Auto-Sync.")
        sd.chatStatus = chatStatus

        -- Tip Note
        local tip = sd:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(tip, 11, "")
        tip:SetPoint("TOPLEFT", sd, "TOPLEFT", 20, -584)
        tip:SetText("Tip: Commands /falts copychat <alt>, /falts syncchat <alt / now / off>, /falts theme <name> also work.")
        sd.tip = tip

        -- Bottom utility buttons
        local btnCenter = ForeverAlts.CreateRetroButton(sd, "[ Center Window ]", 150, 26, function()
            local mf = ForeverAlts:GetMainFrame()
            if mf then
                mf:ClearAllPoints()
                mf:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
                if ForeverAltsDB and ForeverAltsDB.settings then
                    ForeverAltsDB.settings.windowPos = nil
                end
                ForeverAlts:Print("Main window centered on screen.")
            end
        end, 11)
        btnCenter:SetPoint("BOTTOMLEFT", sd, "BOTTOMLEFT", 20, 14)
        AttachSettingsTooltip(btnCenter, "Center Window", "Move the ForeverAlts dashboard back to the center of your screen.")
        sd.btnCenter = btnCenter

        local btnReset = ForeverAlts.CreateRetroButton(sd, "[ Reset Defaults ]", 140, 26, function()
            ForeverAltsDB.settings = ForeverAltsDB.settings or {}
            ForeverAltsDB.settings.theme = "DEFAULT"
            ForeverAltsDB.settings.themeExplicit = true
            ForeverAltsDB.settings.blizzUiPreview = false
            ForeverAlts:SetScale(1.0)
            ForeverAlts:SetFontSize(18)
            ForeverAlts:ResetWindowGeometry(ForeverAlts:GetMainFrame())
            ForeverAlts:ApplyTheme()
            ForeverAlts:Render()
            ForeverAlts:UpdateSettingsDialog()
            ForeverAlts:Print("Visual settings, window size, and position reset to defaults.")
        end, 11)
        btnReset:SetPoint("LEFT", btnCenter, "RIGHT", 12, 0)
        AttachSettingsTooltip(btnReset, "Reset Defaults", "Restore default theme, scale (100%), font size (18px), window size, and position.")
        sd.btnReset = btnReset

        local btnClose = ForeverAlts.CreateRetroButton(sd, "[ Close ]", 90, 26, function()
            ForeverAlts:SwitchTab(1)
        end, 11)
        btnClose:SetPoint("LEFT", btnReset, "RIGHT", 12, 0)
        AttachSettingsTooltip(btnClose, "Close Settings", "Return to Overview (Tab 1).")
        sd.btnClose = btnClose

        self:SetSettingsDialog(sd)

        -- Scrollable Features Page (pooled ON/OFF pill sliders via ui/widgets.lua)
        local fPage = CreateFrame("Frame", "ForeverAltsFeaturesPage", sd, BackdropTemplateMixin and "BackdropTemplate" or nil)
        fPage:SetPoint("TOPLEFT", sd, "TOPLEFT", 16, -60)
        fPage:SetPoint("BOTTOMRIGHT", sd, "BOTTOMRIGHT", -16, 16)
        if self.ApplyTemplate then
            self:ApplyTemplate(fPage, "panel", { bgToken = "bg" })
        end
        fPage:Hide()
        sd.featuresPage = fPage

        local fNote = fPage:CreateFontString(nil, "OVERLAY")
        self:SetWidgetFont(fNote, 11, "")
        fNote:SetPoint("TOPLEFT", fPage, "TOPLEFT", 12, -10)
        fNote:SetPoint("TOPRIGHT", fPage, "TOPRIGHT", -206, -10)
        fNote:SetJustifyH("LEFT")
        fNote:SetText("Toggle tabs, tooltips, and automations safely. Passive scanning & tracked-buff protection stay always ON.")
        fPage.note = fNote

        local v3FlagKeys = {
            "designSystemV3", "shellV3", "overviewV3",
            "actionCenterV3", "mailV3", "bagsConsV3", "polishV3",
        }
        local function ApplyAllV3Flags(enable)
            if not ForeverAltsDB or not ForeverAltsDB.settings then return end
            for _, fk in ipairs(v3FlagKeys) do
                if ForeverAlts.SetFeatureEnabled then
                    ForeverAlts:SetFeatureEnabled(fk, enable)
                else
                    ForeverAltsDB.settings[fk] = (enable == true)
                end
            end
            if ForeverAlts.ApplyFeatureVisibility then ForeverAlts:ApplyFeatureVisibility() end
            if ForeverAlts.ApplyTheme then ForeverAlts:ApplyTheme() end
            if ForeverAlts.Render then ForeverAlts:Render(true) end
            if ForeverAlts.UpdateSettingsDialog then ForeverAlts:UpdateSettingsDialog() end
        end

        local btnResetV3 = ForeverAlts.CreateRetroButton(fPage, "Reset v3", 82, 24, function()
            ApplyAllV3Flags(false)
        end, 11)
        btnResetV3:SetPoint("TOPRIGHT", fPage, "TOPRIGHT", -10, -6)
        AttachSettingsTooltip(btnResetV3, "Reset All v3 Phases", "Turns off all 7 Phase 0-6 redesign flags and restores the classic layout.")
        fPage.btnResetV3 = btnResetV3

        local btnEnableV3 = ForeverAlts.CreateRetroButton(fPage, "Enable All v3", 104, 24, function()
            ApplyAllV3Flags(true)
        end, 11)
        btnEnableV3:SetPoint("RIGHT", btnResetV3, "LEFT", -6, 0)
        AttachSettingsTooltip(btnEnableV3, "Enable All v3 Phases", "Turns on all 7 Phase 0-6 redesign flags together.")
        fPage.btnEnableV3 = btnEnableV3

        local fScrollWrap, fScroll, fContent = self:CreateScrollArea(fPage, "ForeverAltsFeaturesScroll", 616)
        fScrollWrap:SetPoint("TOPLEFT", fPage, "TOPLEFT", 8, -36)
        fScrollWrap:SetPoint("BOTTOMRIGHT", fPage, "BOTTOMRIGHT", -8, 8)
        fPage.scrollWrap = fScrollWrap
        fPage.scroll = fScroll
        fPage.content = fContent

        fPage.rows = {}
        fPage.catHeaders = {}
        if self.RenderFeatureSchema then
            self:RenderFeatureSchema(fPage, self.FEATURE_REGISTRY or {})
        end

        sd.activeSettingsPage = "general"

        return sd
end

function ForeverAlts:ApplyFeatureVisibility()
    local mf = self:GetMainFrame()
    if not mf or not mf.sidebarNavButtons then return end
    local tabFeatureMap = {
        [4] = "tabProfessions",
        [6] = "tabWorldLocks",
        [7] = "mailRouter",
        [10] = "tabBagsBank",
        [11] = "tabConsumables",
    }
    local prevBtn = nil
    local acOn = (self.IsActionCenterV3Enabled and self:IsActionCenterV3Enabled()) == true
    if mf.btnActionCenter then
        if acOn then
            mf.btnActionCenter:ClearAllPoints()
            mf.btnActionCenter:SetPoint("TOPLEFT", mf.sidebar, "TOPLEFT", 10, -14)
            mf.btnActionCenter:Show()
            prevBtn = mf.btnActionCenter
        else
            mf.btnActionCenter:Hide()
        end
    end
    if not acOn and ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.activeTab == 13 then
        ForeverAltsDB.settings.activeTab = 1
    end
    local hideStandaloneFeatures = (self.IsShellV3Enabled and self:IsShellV3Enabled()) == true
    for _, navBtn in ipairs(mf.sidebarNavButtons) do
        local fKey = tabFeatureMap[navBtn.tabId]
        local visible = true
        if navBtn.tabId == 12 and hideStandaloneFeatures then
            visible = false
        elseif fKey and self.IsFeatureEnabled then
            visible = self:IsFeatureEnabled(fKey)
        end
        if visible then
            navBtn:ClearAllPoints()
            if not prevBtn then
                navBtn:SetPoint("TOPLEFT", mf.sidebar, "TOPLEFT", 10, -14)
            else
                navBtn:SetPoint("TOPLEFT", prevBtn, "BOTTOMLEFT", 0, -6)
            end
            navBtn:Show()
            prevBtn = navBtn
        else
            navBtn:Hide()
        end
    end
end

function ForeverAlts:ShowSettingsDialog()
    local mf = self:GetMainFrame()
    if not mf then
        self:Toggle(true)
    elseif not mf:IsShown() then
        mf:Show()
    end
    self:SwitchTab(8)
    local sd = self:GetSettingsDialog() or self:CreateSettingsPanel()
    if sd and sd.Show then
        sd:Show()
    end
end

function ForeverAlts:UpdateSettingsDialog()
    local settingsDialog = self:GetSettingsDialog()
    if not settingsDialog then return end
    local t = self:GetTheme()

    if settingsDialog.SetBackdropColor then
        settingsDialog:SetBackdropColor(0, 0, 0, 0)
        settingsDialog:SetBackdropBorderColor(0, 0, 0, 0)
    end
    local onFeatures = (settingsDialog.activeSettingsPage == "features")
    if settingsDialog.GetChildren then
        local children = { settingsDialog:GetChildren() }
        local keepAlways = {
            [settingsDialog.topClose or false] = true,
            [settingsDialog.featuresPage or false] = true,
        }
        for _, ch in ipairs(children) do
            if not keepAlways[ch] then
                if onFeatures then
                    if ch.Hide then ch:Hide() end
                else
                    if ch.Show then ch:Show() end
                end
            end
        end
    end
    if settingsDialog.GetRegions then
        local keepReg = {
            [settingsDialog.title or false] = true,
            [settingsDialog.sub or false] = true,
        }
        local regs = { settingsDialog:GetRegions() }
        for _, reg in ipairs(regs) do
            if not keepReg[reg] then
                if onFeatures then
                    if reg.Hide then reg:Hide() end
                else
                    if reg.Show then reg:Show() end
                end
            end
        end
    end
    if settingsDialog.featuresPage then
        local fp = settingsDialog.featuresPage
        if onFeatures then
            if fp.Show then fp:Show() end
            if self.ApplyTemplate then
                self:ApplyTemplate(fp, "panel", { bgToken = "bg" })
            end
            if fp.note then fp.note:SetTextColor(t.muted[1], t.muted[2], t.muted[3]) end
            if fp.btnEnableV3 then
                if fp.btnEnableV3.SetBackdropBorderColor then fp.btnEnableV3:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 0.9) end
                if fp.btnEnableV3.label then fp.btnEnableV3.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3]) end
            end
            if fp.btnResetV3 then
                if fp.btnResetV3.SetBackdropBorderColor then fp.btnResetV3:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 0.75) end
                if fp.btnResetV3.label then fp.btnResetV3.label:SetTextColor(t.muted[1], t.muted[2], t.muted[3]) end
            end
            if self.RenderFeatureSchema then
                self:RenderFeatureSchema(fp, self.FEATURE_REGISTRY or {})
            end
        else
            if fp.Hide then fp:Hide() end
        end
    end
    if settingsDialog.topClose then
        settingsDialog.topClose:Hide()
    end

    if settingsDialog.title then settingsDialog.title:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3]) end
    if settingsDialog.sub then settingsDialog.sub:SetTextColor(t.dim[1], t.dim[2], t.dim[3]) end
    local v3On = (self.IsDesignSystemV3Enabled and self:IsDesignSystemV3Enabled()) == true
    local shellV3On = (self.IsShellV3Enabled and self:IsShellV3Enabled()) == true
    local showLegacy = (not onFeatures) and (not v3On)
    local showV3 = (not onFeatures) and v3On

    if settingsDialog.btnSubGeneral and settingsDialog.btnSubFeatures then
        if shellV3On then
            settingsDialog.btnSubGeneral:Show()
            settingsDialog.btnSubFeatures:Show()
            local genActive = not onFeatures
            for _, pair in ipairs({ { settingsDialog.btnSubGeneral, genActive }, { settingsDialog.btnSubFeatures, onFeatures } }) do
                local b, act = pair[1], pair[2]
                if b.SetBackdropBorderColor then
                    if act then b:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 1)
                    else b:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 0.7) end
                end
                if b.SetBackdropColor then
                    if act then b:SetBackdropColor(t.border[1], t.border[2], t.border[3], 0.45)
                    else b:SetBackdropColor(t.panelBg[1], t.panelBg[2], t.panelBg[3], 0.85) end
                end
                if b.label then
                    if act then b.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
                    else b.label:SetTextColor(t.muted[1], t.muted[2], t.muted[3]) end
                end
            end
        else
            settingsDialog.btnSubGeneral:Hide()
            settingsDialog.btnSubFeatures:Hide()
        end
    end

    if settingsDialog.secTheme then
        settingsDialog.secTheme:SetText(v3On and "Color Themes (4 Modern Palettes)" or "[ COLOR THEMES ]")
        settingsDialog.secTheme:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
    end
    if settingsDialog.secFont then
        settingsDialog.secFont:SetText(v3On and "UI Size (Scale + Text)" or "[ INTERFACE FONT SIZE ]")
        settingsDialog.secFont:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
    end
    if settingsDialog.secScale then
        if showV3 then settingsDialog.secScale:Hide() elseif not onFeatures then settingsDialog.secScale:Show() end
        settingsDialog.secScale:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
    end
    local polishOn = (self.IsPolishV3Enabled and self:IsPolishV3Enabled()) == true
    if settingsDialog.secToggles then
        settingsDialog.secToggles:SetText((v3On or polishOn) and "Interface & Automation" or "[ INTERFACE & AUTOMATION ]")
        settingsDialog.secToggles:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
    end
    if settingsDialog.tip then settingsDialog.tip:SetTextColor(t.dim[1], t.dim[2], t.dim[3]) end

    -- Theme buttons (legacy 10 vs modern 4)
    local curTheme = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.theme) or "DEFAULT"
    local curModernTheme = (self.ResolveModernThemeKey and self:ResolveModernThemeKey(curTheme)) or curTheme
    for _, btn in ipairs(settingsDialog.themeButtons or {}) do
        if showLegacy then btn:Show() else btn:Hide() end
        local isSel = (btn.themeKey == curTheme)
        btn.isSelected = isSel
        btn.label:SetText(string.format("%s %s", isSel and "[*]" or "[ ]", btn.themeName or ""))
        if isSel then
            btn.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 1) end
            if btn.SetBackdropColor then btn:SetBackdropColor(t.border[1], t.border[2], t.border[3], 0.35) end
        else
            btn.label:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.4) end
            local pBg = t.panelBg or { 0.098, 0.082, 0.047, 0.90 }
            if btn.SetBackdropColor then btn:SetBackdropColor(pBg[1], pBg[2], pBg[3], 0.75) end
        end
    end

    for _, btn in ipairs(settingsDialog.modernThemeButtons or {}) do
        if showV3 then btn:Show() else btn:Hide() end
        local isSel = (btn.themeKey == curModernTheme)
        btn.isSelected = isSel
        btn.label:SetText(btn.themeName or btn.themeKey or "")
        if isSel then
            btn.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 1) end
            if btn.SetBackdropColor then btn:SetBackdropColor(t.border[1], t.border[2], t.border[3], 0.45) end
        else
            btn.label:SetTextColor(t.text[1], t.text[2], t.text[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 0.75) end
            local pBg = t.panelBg or { 0.078, 0.067, 0.051, 0.90 }
            if btn.SetBackdropColor then btn:SetBackdropColor(pBg[1], pBg[2], pBg[3], 0.85) end
        end
    end

    if settingsDialog.btnOpenGallery then
        if showV3 then settingsDialog.btnOpenGallery:Show() else settingsDialog.btnOpenGallery:Hide() end
        if settingsDialog.btnOpenGallery.label then
            settingsDialog.btnOpenGallery.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
        end
        if settingsDialog.btnOpenGallery.SetBackdropBorderColor then
            settingsDialog.btnOpenGallery:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 0.85)
        end
    end

    -- Font size buttons (legacy only)
    local curFont = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.fontSize) or 18
    for _, btn in ipairs(settingsDialog.fontButtons or {}) do
        if showLegacy then btn:Show() else btn:Hide() end
        local isSel = (btn.fontSize == curFont)
        btn.isSelected = isSel
        local base = (btn.fontSize == 18) and string.format("%dpx*", btn.fontSize) or string.format("%dpx", btn.fontSize)
        btn.label:SetText(string.format("%s %s", isSel and "[*]" or "[ ]", base))
        if isSel then
            btn.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 1) end
            if btn.SetBackdropColor then btn:SetBackdropColor(t.border[1], t.border[2], t.border[3], 0.35) end
        else
            btn.label:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.4) end
            local pBg = t.panelBg or { 0.098, 0.082, 0.047, 0.90 }
            if btn.SetBackdropColor then btn:SetBackdropColor(pBg[1], pBg[2], pBg[3], 0.75) end
        end
    end

    -- Scale buttons (legacy only)
    local curScale = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.scale) or 1.0
    for _, btn in ipairs(settingsDialog.scaleButtons or {}) do
        if showLegacy then btn:Show() else btn:Hide() end
        local isSel = (math.abs(btn.scaleVal - curScale) < 0.05)
        btn.isSelected = isSel
        local pct = math.floor(btn.scaleVal * 100 + 0.5)
        local base = (math.abs(btn.scaleVal - 1.0) < 0.05) and string.format("%d%%*", pct) or string.format("%d%%", pct)
        btn.label:SetText(string.format("%s %s", isSel and "[*]" or "[ ]", base))
        if isSel then
            btn.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 1) end
            if btn.SetBackdropColor then btn:SetBackdropColor(t.border[1], t.border[2], t.border[3], 0.35) end
        else
            btn.label:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.4) end
            local pBg = t.panelBg or { 0.098, 0.082, 0.047, 0.90 }
            if btn.SetBackdropColor then btn:SetBackdropColor(pBg[1], pBg[2], pBg[3], 0.75) end
        end
    end

    -- Unified 4-step UI Size buttons (Design System v3 only)
    local curUISize = (self.GetUISize and self:GetUISize()) or "standard"
    for _, btn in ipairs(settingsDialog.uiSizeButtons or {}) do
        if showV3 then btn:Show() else btn:Hide() end
        local isSel = (btn.sizeKey == curUISize)
        btn.isSelected = isSel
        btn.label:SetText(btn.sizeLabel or btn.sizeKey or "")
        if isSel then
            btn.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 1) end
            if btn.SetBackdropColor then btn:SetBackdropColor(t.border[1], t.border[2], t.border[3], 0.45) end
        else
            btn.label:SetTextColor(t.text[1], t.text[2], t.text[3])
            if btn.SetBackdropBorderColor then btn:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 0.75) end
            local pBg = t.panelBg or { 0.078, 0.067, 0.051, 0.90 }
            if btn.SetBackdropColor then btn:SetBackdropColor(pBg[1], pBg[2], pBg[3], 0.85) end
        end
    end

    -- Toggles
    local sfxOn = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.soundDisabled)
    if settingsDialog.btnAudio then
        settingsDialog.btnAudio.label:SetText(string.format("Audio SFX: %s", sfxOn and "|cff00ff66ENABLED|r" or "|cffff4444MUTED|r"))
    end

    local sortOn = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showBagSortButton == false)
    if settingsDialog.btnSort then
        local labelText
        if sortOn then
            labelText = "Bag Sort Button: |cff00ff66ENABLED|r"
        else
            local detected = ForeverAlts.detectedBagAddon or (ForeverAlts.DetectThirdPartyBagAddon and ForeverAlts:DetectThirdPartyBagAddon())
            if detected then
                labelText = string.format("Bag Sort Button: |cffff4444DISABLED|r |cff888888(%s)|r", detected)
            else
                labelText = "Bag Sort Button: |cffff4444DISABLED|r"
            end
        end
        settingsDialog.btnSort.label:SetText(labelText)
    end

    local tipOn = not (ForeverAltsDB and ForeverAltsDB.settings and (ForeverAltsDB.settings.showAltCountTooltips == false or ForeverAltsDB.settings.showInventoryTooltips == false))
    if settingsDialog.btnTip then
        local labelText
        if tipOn then
            labelText = "Alt Count Tooltips: |cff00ff66ENABLED|r"
        else
            local detected = ForeverAlts.detectedAltCountAddon or (ForeverAlts.DetectAltCountTooltipAddon and ForeverAlts:DetectAltCountTooltipAddon())
            if detected then
                labelText = string.format("Alt Count Tooltips: |cffff4444DISABLED|r |cff888888(%s)|r", detected)
            else
                labelText = "Alt Count Tooltips: |cffff4444DISABLED|r"
            end
        end
        settingsDialog.btnTip.label:SetText(labelText)
    end

    local mailOn = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.showMailAutoFillButton == false)
    if settingsDialog.btnMail then
        settingsDialog.btnMail.label:SetText(string.format("Mail Auto-Fill: %s", mailOn and "|cff00ff66ENABLED|r" or "|cffff4444DISABLED|r"))
    end

    local buffsOn = not (ForeverAltsDB and ForeverAltsDB.potions and ForeverAltsDB.potions.enabled == false)
    if settingsDialog.btnCons then
        settingsDialog.btnCons.label:SetText(string.format("Consumables & Buffs: %s", buffsOn and "|cff00ff66ENABLED|r" or "|cffffb033PAUSED|r"))
    end

    local autoSendOn = not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.autoFillMailOnSend == false)
    if settingsDialog.btnAutoSend and settingsDialog.btnAutoSend.label then
        settingsDialog.btnAutoSend.label:SetText(string.format("Auto-Fill Next on Send: %s", autoSendOn and "|cff00ff66ENABLED|r" or "|cffffb033DISABLED|r"))
    end

    local groupFactionOn = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.groupByFaction == true)
    if settingsDialog.btnGroupFaction and settingsDialog.btnGroupFaction.label then
        settingsDialog.btnGroupFaction.label:SetText(string.format("Group By Faction: %s", groupFactionOn and "|cff00ff66ENABLED|r" or "|cffffb033DISABLED|r"))
    end

    local skipMaxedOn = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.skipMaxedCrafters == true)
    if settingsDialog.btnSkipMaxed and settingsDialog.btnSkipMaxed.label then
        settingsDialog.btnSkipMaxed.label:SetText(string.format("Overflow Maxed (300) to Bank: %s", skipMaxedOn and "|cff00ff66ENABLED|r" or "|cffffb033DISABLED|r"))
    end

    -- Section 5: Chat Layout Cloner Controls
    if settingsDialog.secChat then settingsDialog.secChat:SetTextColor(t.primary[1], t.primary[2], t.primary[3]) end
    if settingsDialog.chatDesc then settingsDialog.chatDesc:SetTextColor(t.dim[1], t.dim[2], t.dim[3]) end
    if settingsDialog.chatStatus then
        local curStatus = settingsDialog.chatStatus:GetText() or ""
        if not curStatus:find("|c") then
            settingsDialog.chatStatus:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
        end
    end

    local profiles = self:GetChatProfilesList()
    local autoSyncOn, masterKey = self:GetChatAutoSyncConfig()
    if not settingsDialog.selectedChatSource and #profiles > 0 then
        local preferred = nil
        if autoSyncOn and masterKey then
            for _, p in ipairs(profiles) do
                if p.key == masterKey then
                    preferred = p.key
                    break
                end
            end
        end
        settingsDialog.selectedChatSource = preferred or profiles[1].key
    end

    local selProfile = nil
    local masterDisplay = masterKey
    for _, p in ipairs(profiles) do
        if p.key == settingsDialog.selectedChatSource then
            selProfile = p
        end
        if masterKey and p.key == masterKey then
            masterDisplay = p.name
        end
    end

    if settingsDialog.btnChatSource then
        if selProfile then
            settingsDialog.btnChatSource.label:SetText(string.format("Source: %s (%d tabs) [v]", selProfile.name, selProfile.numWindows))
        elseif #profiles > 0 then
            settingsDialog.btnChatSource.label:SetText(string.format("Source: %s (%d tabs) [v]", profiles[1].name, profiles[1].numWindows))
            settingsDialog.selectedChatSource = profiles[1].key
            selProfile = profiles[1]
        else
            settingsDialog.btnChatSource.label:SetText("Source: [No Alts Saved] [v]")
        end

        settingsDialog.btnChatSource.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
        if settingsDialog.btnChatSource.SetBackdropBorderColor then
            settingsDialog.btnChatSource:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 0.8)
        end
    end

    if settingsDialog.btnChatCopy then
        settingsDialog.btnChatCopy.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
        if settingsDialog.btnChatCopy.SetBackdropBorderColor then
            settingsDialog.btnChatCopy:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 0.8)
        end
    end

    if settingsDialog.btnChatSave then
        settingsDialog.btnChatSave.label:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
        if settingsDialog.btnChatSave.SetBackdropBorderColor then
            settingsDialog.btnChatSave:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.6)
        end
    end

    if settingsDialog.btnChatAutoSync then
        if autoSyncOn and masterKey then
            if settingsDialog.selectedChatSource and settingsDialog.selectedChatSource ~= masterKey then
                local selName = (selProfile and selProfile.name) or settingsDialog.selectedChatSource
                settingsDialog.btnChatAutoSync.label:SetText("Switch Auto-Sync to: " .. selName)
            else
                settingsDialog.btnChatAutoSync.label:SetText("Auto-Sync All Alts: ON (" .. tostring(masterDisplay) .. ")")
            end
            settingsDialog.btnChatAutoSync.label:SetTextColor(t.highlight[1], t.highlight[2], t.highlight[3])
            if settingsDialog.btnChatAutoSync.SetBackdropBorderColor then
                settingsDialog.btnChatAutoSync:SetBackdropBorderColor(t.primary[1], t.primary[2], t.primary[3], 0.9)
            end
        else
            settingsDialog.btnChatAutoSync.label:SetText("Auto-Sync All Alts on Login: OFF")
            settingsDialog.btnChatAutoSync.label:SetTextColor(t.dim[1], t.dim[2], t.dim[3])
            if settingsDialog.btnChatAutoSync.SetBackdropBorderColor then
                settingsDialog.btnChatAutoSync:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.6)
            end
        end
    end

    if settingsDialog.btnChatSyncReset then
        settingsDialog.btnChatSyncReset.label:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
        if settingsDialog.btnChatSyncReset.SetBackdropBorderColor then
            settingsDialog.btnChatSyncReset:SetBackdropBorderColor(t.dim[1], t.dim[2], t.dim[3], 0.6)
        end
    end
end

-- ============================================================================
-- Native Blizzard Settings / Options API Integration (Phase 4)
-- Clean-room lightweight launcher panel (zero Ace3 dependency).
-- ============================================================================
function ForeverAlts:RegisterBlizzardSettingsPanel()
    if self._blizzSettingsRegistered and self._blizzSettingsPanel then
        return self._blizzSettingsPanel
    end

    local panel = self._blizzSettingsPanel
    if not panel and CreateFrame then
        panel = CreateFrame("Frame", "ForeverAltsBlizzSettingsPanel", UIParent)
        panel.name = "ForeverAlts"

        local title = panel:CreateFontString(nil, "OVERLAY")
        if self.SetWidgetFont then
            self:SetWidgetFont(title, 18, "OUTLINE")
        elseif title.SetFont then
            title:SetFont("Fonts\\FRIZQT__.TTF", 18, "OUTLINE")
        end
        title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
        title:SetText(string.format("ForeverAlts  |cff8896abv%s|r", tostring(self.VERSION or "")))
        local tR, tG, tB = self:Hex("brand")
        if title.SetTextColor then title:SetTextColor(tR, tG, tB) end
        panel.title = title

        local desc = panel:CreateFontString(nil, "OVERLAY")
        if self.SetWidgetFont then
            self:SetWidgetFont(desc, 12, "")
        elseif desc.SetFont then
            desc:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
        end
        desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
        desc:SetWidth(520)
        if desc.SetJustifyH then desc:SetJustifyH("LEFT") end
        if desc.SetWordWrap then desc:SetWordWrap(true) end
        desc:SetText("Alt army manager for World of Warcraft: Forever. Open the full dashboard, toggle individual features on/off, or configure themes and chat layout syncing.")
        panel.desc = desc

        local function SafeOpenTab(tabId)
            if InCombatLockdown and InCombatLockdown() then
                ForeverAlts:Print("|cffffb547Cannot open ForeverAlts UI while in combat.|r")
                return false
            end
            if ForeverAlts.Toggle then
                ForeverAlts:Toggle(true)
            end
            if tabId and ForeverAlts.SwitchTab then
                ForeverAlts:SwitchTab(tabId)
            end
            return true
        end

        local btnOpen = ForeverAlts.CreateRetroButton(panel, "[ Open ForeverAlts (/falts) ]", 230, 28, function()
            SafeOpenTab(1)
        end, 12)
        btnOpen:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -20)
        if self.AttachTooltip then
            self:AttachTooltip(btnOpen, "Open Dashboard", "Launch the main ForeverAlts Overview window (/falts).", "Deferred safely if in combat.")
        end
        panel.btnOpen = btnOpen

        local btnFeatures = ForeverAlts.CreateRetroButton(panel, "[ Open Features Page ]", 190, 28, function()
            SafeOpenTab(12)
        end, 12)
        btnFeatures:SetPoint("TOPLEFT", btnOpen, "BOTTOMLEFT", 0, -10)
        if self.AttachTooltip then
            self:AttachTooltip(btnFeatures, "Open Features", "Enable or disable tabs, tooltips, and automations with ON/OFF sliders.")
        end
        panel.btnFeatures = btnFeatures

        local btnSettings = ForeverAlts.CreateRetroButton(panel, "[ Open Settings ]", 190, 28, function()
            SafeOpenTab(8)
        end, 12)
        btnSettings:SetPoint("LEFT", btnFeatures, "RIGHT", 12, 0)
        if self.AttachTooltip then
            self:AttachTooltip(btnSettings, "Open Settings", "Configure themes, font size, UI scale, core toggles, and chat layout cloner.")
        end
        panel.btnSettings = btnSettings

        local hint = panel:CreateFontString(nil, "OVERLAY")
        if self.SetWidgetFont then
            self:SetWidgetFont(hint, 11, "")
        elseif hint.SetFont then
            hint:SetFont("Fonts\\FRIZQT__.TTF", 11, "")
        end
        hint:SetPoint("TOPLEFT", btnFeatures, "BOTTOMLEFT", 0, -18)
        hint:SetText("Tip: Slash commands /falts, /foreveralts, /falts bags, /falts whoneedsbag [size], and /falts consumables always work.")
        local mR, mG, mB = self:Hex("muted")
        if hint.SetTextColor then hint:SetTextColor(mR, mG, mB) end
        panel.hint = hint

        self._blizzSettingsPanel = panel
    end

    if not panel then return nil end

    local registered = false
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, panel, "ForeverAlts")
        if ok and category then
            local okReg = pcall(Settings.RegisterAddOnCategory, category)
            if okReg then
                local cid = nil
                if category.GetID then
                    local okID, val = pcall(category.GetID, category)
                    if okID then cid = val end
                end
                if cid == nil and category.ID ~= nil then
                    cid = category.ID
                end
                self.blizzSettingsCategoryID = cid
                registered = true
            end
        end
    end

    if not registered and InterfaceOptions_AddCategory then
        local okLeg = pcall(InterfaceOptions_AddCategory, panel)
        if okLeg then
            registered = true
        end
    end

    if registered then
        self._blizzSettingsRegistered = true
    end
    return panel
end
