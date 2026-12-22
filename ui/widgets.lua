-- ============================================================================
-- ForeverAlts: Shared UI Widgets & Pooled Schema Renderer
-- File: ui/widgets.lua
-- Clean-room, zero-dependency widgets using Phase 1 theme/pixel primitives.
-- Note: Loads AFTER theme.lua and BEFORE ui.lua — resolve GetTheme,
-- SetWidgetFont, PlayRetroSound, and CreateRetroButton lazily inside calls.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

local function ApplyFontSafe(selfRef, fs, size, flags, kind)
    if not fs then return end
    if selfRef and selfRef.SetWidgetFont then
        selfRef:SetWidgetFont(fs, size or 12, flags or "", kind)
    elseif fs.SetFont then
        fs:SetFont("Fonts\\FRIZQT__.TTF", size or 12, flags or "")
    end
end

local function IsLightThemeActive(selfRef)
    local db = ForeverAltsDB or CLIAltsDB
    if db and db.settings and db.settings.theme == "LIGHT" then
        return true
    end
    if selfRef and selfRef.Hex then
        local r, g, b = selfRef:Hex("panel")
        if r and g and b then
            local lum = (0.299 * r) + (0.587 * g) + (0.114 * b)
            return lum > 0.6
        end
    end
    return false
end

local function CallOptional(val, arg)
    if type(val) == "function" then
        return val(arg)
    end
    return val
end

function ForeverAlts:CreateSectionHeader(parent, text, fontSize)
    local hdr = parent:CreateFontString(nil, "OVERLAY")
    ApplyFontSafe(self, hdr, fontSize or 12, "OUTLINE")
    hdr:SetText(text or "")
    local t = self.GetTheme and self:GetTheme()
    if t and t.primary and hdr.SetTextColor then
        hdr:SetTextColor(t.primary[1], t.primary[2], t.primary[3])
    elseif self.Hex and hdr.SetTextColor then
        local r, g, b = self:Hex("brand")
        hdr:SetTextColor(r, g, b)
    end
    return hdr
end

function ForeverAlts:UpdateToggleSwitch(track, knob, stateTxt, isOn)
    if not track then return end
    local lightMode = IsLightThemeActive(self)

    if isOn then
        if self.ApplyTemplate then
            if lightMode then
                self:ApplyTemplate(track, "trackOn", {
                    bgToken = "ready", bgAlpha = 0.85,
                    borderToken = "ready", borderAlpha = 1.0,
                })
            else
                self:ApplyTemplate(track, "trackOn")
            end
        end
        if knob then
            knob:ClearAllPoints()
            knob:SetPoint("RIGHT", track, "RIGHT", -2, 0)
            if self.ApplyTemplate then
                self:ApplyTemplate(knob, "raised", {
                    bgToken = lightMode and "panel" or "text",
                    bgAlpha = 1.0,
                    borderToken = "ready",
                    borderAlpha = 1.0,
                    inset = 0,
                })
            end
        end
        if stateTxt then
            stateTxt:ClearAllPoints()
            stateTxt:SetPoint("LEFT", track, "LEFT", 6, 0)
            stateTxt:SetText("ON")
            if stateTxt.SetTextColor then
                if lightMode then
                    stateTxt:SetTextColor(0.06, 0.24, 0.14)
                else
                    stateTxt:SetTextColor(0.85, 1.0, 0.90)
                end
            end
        end
    else
        if self.ApplyTemplate then
            self:ApplyTemplate(track, "trackOff")
        end
        if knob then
            knob:ClearAllPoints()
            knob:SetPoint("LEFT", track, "LEFT", 2, 0)
            if self.ApplyTemplate then
                self:ApplyTemplate(knob, "raised", {
                    bgToken = "muted",
                    bgAlpha = 0.95,
                    borderToken = "line",
                    borderAlpha = 0.90,
                    inset = 0,
                })
            end
        end
        if stateTxt then
            stateTxt:ClearAllPoints()
            stateTxt:SetPoint("RIGHT", track, "RIGHT", -5, 0)
            stateTxt:SetText("OFF")
            if stateTxt.SetTextColor then
                if lightMode then
                    stateTxt:SetTextColor(0.18, 0.22, 0.28)
                else
                    stateTxt:SetTextColor(0.75, 0.75, 0.82)
                end
            end
        end
    end
end

function ForeverAlts:CreateToggleSwitch(parent, opts)
    local o = opts or {}
    local w = o.width or 48
    local h = o.height or 20
    local knobW = o.knobWidth or 18
    local knobH = o.knobHeight or 16

    local track = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    track:SetSize(w, h)

    local knob = CreateFrame("Frame", nil, track, BackdropTemplateMixin and "BackdropTemplate" or nil)
    knob:SetSize(knobW, knobH)

    local stateTxt = track:CreateFontString(nil, "OVERLAY")
    ApplyFontSafe(self, stateTxt, 9, "OUTLINE")
    stateTxt:SetPoint("CENTER", track, "CENTER", 0, 0)

    track.knob = knob
    track.stateTxt = stateTxt
    self:UpdateToggleSwitch(track, knob, stateTxt, o.initial == true)
    return track, knob, stateTxt
end

function ForeverAlts:CreateScrollArea(parent, name, childWidth)
    -- Transparent wrapper & content frames: no backdrop (AGENTS.md §1)
    local scrollWrap = CreateFrame("Frame", nil, parent)
    local scroll = CreateFrame("ScrollFrame", name, scrollWrap)
    scroll:SetPoint("TOPLEFT", scrollWrap, "TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", scrollWrap, "BOTTOMRIGHT", -12, 0)
    if scroll.EnableMouseWheel then
        scroll:EnableMouseWheel(true)
    end

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(childWidth or 616, 100)
    if scroll.SetScrollChild then
        scroll:SetScrollChild(content)
    end
    scroll.scrollChild = content

    if scroll.SetScript then
        scroll:SetScript("OnMouseWheel", function(sSelf, delta)
            if not sSelf.GetVerticalScroll or not sSelf.SetVerticalScroll then return end
            local cur = sSelf:GetVerticalScroll() or 0
            local cH = (content.GetHeight and content:GetHeight()) or 0
            local sH = (sSelf.GetHeight and sSelf:GetHeight()) or 0
            local maxS = math.max(0, cH - sH)
            local step = (delta or 0) * 36
            local nxt = math.max(0, math.min(maxS, cur - step))
            sSelf:SetVerticalScroll(nxt)
        end)
    end

    return scrollWrap, scroll, content
end

function ForeverAlts:CreateActionButton(parent, text, width, height, onClick, fontSz)
    if self.CreateRetroButton then
        -- CreateRetroButton already calls PlayRetroSound internally on click
        return self.CreateRetroButton(parent, text, width, height, onClick, fontSz)
    end
    local btn = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    btn:SetSize(width or 100, height or 24)
    if self.ApplyTemplate then
        self:ApplyTemplate(btn, "button")
    end
    local lbl = btn:CreateFontString(nil, "OVERLAY")
    ApplyFontSafe(self, lbl, fontSz or 11, "")
    lbl:SetPoint("CENTER", btn, "CENTER", 0, 0)
    lbl:SetText(text or "")
    if self.Hex and lbl.SetTextColor then
        local r, g, b = self:Hex("text")
        lbl:SetTextColor(r, g, b)
    end
    btn.label = lbl
    if onClick and btn.SetScript then
        btn:SetScript("OnClick", function(bSelf, button)
            if ForeverAlts.PlayRetroSound then
                ForeverAlts:PlayRetroSound()
            end
            onClick(bSelf, button)
        end)
    end
    return btn
end

-- Pooled declarative schema renderer for category-grouped toggle rows.
-- Reuses existing row/header widgets across renders (0 leaks, 1 HookScript per row).
function ForeverAlts:RenderFeatureSchema(page, schema, opts)
    if not page or not page.content then return end
    local list = schema or {}
    local o = opts or {}
    local content = page.content
    local t = (self.GetTheme and self:GetTheme()) or {}
    local mutedR = (t.muted and t.muted[1]) or 0.63
    local mutedG = (t.muted and t.muted[2]) or 0.59
    local mutedB = (t.muted and t.muted[3]) or 0.53
    local textR, textG, textB
    if self.Hex then
        textR, textG, textB = self:Hex("text")
    else
        textR, textG, textB = 0.94, 0.96, 1.0
    end
    local brandR = (t.primary and t.primary[1]) or 0.94
    local brandG = (t.primary and t.primary[2]) or 0.75
    local brandB = (t.primary and t.primary[3]) or 0.25

    local blizzOn = (self.IsBlizzUiPreviewEnabled and self:IsBlizzUiPreviewEnabled()) or false
    local rowH = o.rowH or (blizzOn and 56 or 40)
    local rowGap = o.rowGap or (blizzOn and 6 or 4)
    local hdrOffset = o.hdrOffset or (blizzOn and 8 or 6)
    local hdrStep = o.hdrStep or (blizzOn and 30 or 26)
    local rowW = o.rowWidth or 600

    page.catHeaderPool = page.catHeaderPool or page.catHeaders or {}
    page.rowPool = page.rowPool or page.rows or {}
    page.catHeaders = page.catHeaderPool
    page.rows = page.rowPool

    local usedHeaders = 0
    local usedRows = 0
    local layoutY = -4
    local lastCat = nil

    for _, def in ipairs(list) do
        if def.category and def.category ~= lastCat then
            lastCat = def.category
            usedHeaders = usedHeaders + 1
            local hdr = page.catHeaderPool[usedHeaders]
            if not hdr then
                hdr = self:CreateSectionHeader(content, "", 12)
                page.catHeaderPool[usedHeaders] = hdr
            end
            hdr:ClearAllPoints()
            hdr:SetPoint("TOPLEFT", content, "TOPLEFT", 6, layoutY - hdrOffset)
            hdr:SetText("[ " .. string.upper(def.category) .. " ]")
            if hdr.SetTextColor then
                hdr:SetTextColor(brandR, brandG, brandB)
            end
            if hdr.Show then hdr:Show() end
            layoutY = layoutY - hdrStep
        end

        usedRows = usedRows + 1
        local row = page.rowPool[usedRows]
        if not row then
            row = CreateFrame("Button", nil, content, BackdropTemplateMixin and "BackdropTemplate" or nil)
            row:SetSize(rowW, rowH)

            local lbl = row:CreateFontString(nil, "OVERLAY")
            ApplyFontSafe(self, lbl, 12, "OUTLINE")
            lbl:SetPoint("TOPLEFT", row, "TOPLEFT", 10, -5)
            row.lbl = lbl

            local desc = row:CreateFontString(nil, "OVERLAY")
            ApplyFontSafe(self, desc, 10, "")
            desc:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 10, 5)
            desc:SetPoint("RIGHT", row, "RIGHT", -76, 0)
            if desc.SetJustifyH then desc:SetJustifyH("LEFT") end
            if desc.SetWordWrap then desc:SetWordWrap(false) end
            row.desc = desc

            local track, knob, stateTxt = self:CreateToggleSwitch(row, { width = 48, height = 20, knobWidth = 18, knobHeight = 16, initial = false })
            track:SetPoint("RIGHT", row, "RIGHT", -12, 0)
            row.track = track
            row.knob = knob
            row.stateTxt = stateTxt

            -- Attach tooltip ONCE at creation; callbacks read dynamic fields from sSelf
            if self.AttachTooltip then
                self:AttachTooltip(
                    row,
                    function(sSelf)
                        local d = sSelf._schemaDef
                        if not d then return nil end
                        return CallOptional(d.label, sSelf) or d.key
                    end,
                    function(sSelf)
                        local d = sSelf._schemaDef
                        if not d then return nil end
                        return CallOptional(d.desc, sSelf) or ""
                    end,
                    function(sSelf)
                        local d = sSelf._schemaDef
                        if not d then return nil end
                        local blocked = false
                        if type(sSelf._isBlockedFn) == "function" then
                            blocked = (sSelf._isBlockedFn(d) == true)
                        elseif d.dependsOn and ForeverAlts.IsFeatureEnabled then
                            blocked = not ForeverAlts:IsFeatureEnabled(d.dependsOn)
                        end
                        if blocked then
                            if d.dependsOn then
                                return "Disabled while '" .. tostring(d.dependsOn) .. "' is OFF (saved preference is kept)."
                            end
                            return "Currently disabled (saved preference is kept)."
                        end
                        return "Click to toggle ON or OFF."
                    end
                )
            end

            -- Attach click handler ONCE at creation; reads current bound item from rSelf
            if row.SetScript then
                row:SetScript("OnClick", function(rSelf)
                    local d = rSelf._schemaDef
                    if not d then return end
                    local blocked = false
                    if type(rSelf._isBlockedFn) == "function" then
                        blocked = (rSelf._isBlockedFn(d) == true)
                    elseif d.dependsOn and ForeverAlts.IsFeatureEnabled then
                        blocked = not ForeverAlts:IsFeatureEnabled(d.dependsOn)
                    end
                    if blocked then return end

                    local curVal = false
                    if type(rSelf._getRawFn) == "function" then
                        curVal = (rSelf._getRawFn(d) == true)
                    elseif ForeverAlts.IsFeatureRawEnabled then
                        curVal = (ForeverAlts:IsFeatureRawEnabled(d.key) == true)
                    end

                    if type(rSelf._onToggleFn) == "function" then
                        rSelf._onToggleFn(d, not curVal)
                    elseif ForeverAlts.SetFeatureEnabled then
                        ForeverAlts:SetFeatureEnabled(d.key, not curVal)
                    end
                    if ForeverAlts.PlayRetroSound then
                        ForeverAlts:PlayRetroSound()
                    end
                end)
            end

            page.rowPool[usedRows] = row
        end

        row.featureKey = def.key
        row.featureDef = def
        row._schemaDef = def
        row._getRawFn = o.getRaw
        row._isBlockedFn = o.isBlocked
        row._onToggleFn = o.onToggle

        local depBlocked = false
        if type(o.isBlocked) == "function" then
            depBlocked = (o.isBlocked(def) == true)
        elseif def.dependsOn and self.IsFeatureEnabled then
            depBlocked = not self:IsFeatureEnabled(def.dependsOn)
        end

        local isOn = false
        if type(o.getRaw) == "function" then
            isOn = (o.getRaw(def) == true)
        elseif self.IsFeatureRawEnabled then
            isOn = (self:IsFeatureRawEnabled(def.key) == true)
        end
        local effectiveOn = isOn and not depBlocked

        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", content, "TOPLEFT", 4, layoutY)
        row:SetSize(rowW, rowH)
        layoutY = layoutY - (rowH + rowGap)

        -- Re-anchor indent on EVERY reuse so pooled rows switching between root and child stay aligned
        local indentX = def.dependsOn and 26 or 10
        if row.lbl then
            row.lbl:ClearAllPoints()
            row.lbl:SetPoint("TOPLEFT", row, "TOPLEFT", indentX, -5)
            row.lbl:SetText(CallOptional(def.label, row) or "")
            if row.lbl.SetTextColor then
                if effectiveOn then
                    row.lbl:SetTextColor(textR, textG, textB)
                else
                    row.lbl:SetTextColor(mutedR, mutedG, mutedB)
                end
            end
        end
        if row.desc then
            row.desc:ClearAllPoints()
            row.desc:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", indentX, 5)
            row.desc:SetPoint("RIGHT", row, "RIGHT", -76, 0)
            local baseDesc = CallOptional(def.desc, row) or ""
            if depBlocked and def.dependsOn then
                row.desc:SetText("(Requires " .. tostring(def.dependsOn) .. ") " .. baseDesc)
            else
                row.desc:SetText(baseDesc)
            end
            if row.desc.SetTextColor then
                row.desc:SetTextColor(mutedR, mutedG, mutedB)
            end
        end

        if row.SetAlpha then
            row:SetAlpha(depBlocked and 0.5 or 1.0)
        end
        if self.ApplyTemplate then
            self:ApplyTemplate(row, "row", { borderAlpha = depBlocked and 0.25 or 0.45 })
        end
        self:UpdateToggleSwitch(row.track, row.knob, row.stateTxt, effectiveOn)
        if row.Show then row:Show() end
    end

    -- Hide unused pooled headers & rows (zero leaks across shrinking/growing schemas)
    for i = usedHeaders + 1, #page.catHeaderPool do
        local hdr = page.catHeaderPool[i]
        if hdr and hdr.Hide then hdr:Hide() end
    end
    for i = usedRows + 1, #page.rowPool do
        local row = page.rowPool[i]
        if row then
            row.featureKey = nil
            row.featureDef = nil
            row._schemaDef = nil
            row._getRawFn = nil
            row._isBlockedFn = nil
            row._onToggleFn = nil
            if row.Hide then row:Hide() end
        end
    end

    page.activeHeaderCount = usedHeaders
    page.activeRowCount = usedRows

    if content.SetHeight then
        content:SetHeight(math.max(120, math.abs(layoutY) + 12))
    end
    return usedRows, usedHeaders
end
