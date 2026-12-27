-- ============================================================================
-- ForeverAlts: Design System v3 Component Gallery (/falts gallery)
-- File: ui/gallery.lua
-- Visual regression showcase: renders every RoutingKit component across all
-- 4 modern themes (preview-only; never mutates SavedVariables unless the user
-- explicitly clicks "Apply Theme"). Zero OnUpdate, zero event registrations,
-- full frame pooling on re-render.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

local galleryFrame = nil

local SWATCH_TOKENS = {
    { key = "bg",     label = "bg" },
    { key = "panel",  label = "panel" },
    { key = "raised", label = "raised" },
    { key = "line",   label = "line" },
    { key = "brand",  label = "brand" },
    { key = "ready",  label = "ready" },
    { key = "info",   label = "info" },
    { key = "warn",   label = "warn" },
    { key = "danger", label = "danger" },
}

local PILL_SAMPLES = {
    { variant = "ok",     label = "Stocked" },
    { variant = "info",   label = "Incoming" },
    { variant = "warn",   label = "Train Alch" },
    { variant = "danger", label = "Wasting XP" },
    { variant = "muted",  label = "N/A" },
}

local METER_SAMPLES = {
    { label = "Healing (Stocked)",  have = 10, incoming = 0, target = 10, sub = "10/10" },
    { label = "Mana (In Transit)",  have = 4,  incoming = 4, target = 10, sub = "4/10 +4" },
    { label = "Swift (Waiting)",    have = 0,  incoming = 0, target = 10, sub = "0/10" },
}

local function ApplyGalleryThemeToButton(btn, variant, themeKey)
    if not btn then return end
    local bgTok, bgA, brTok, brA, txtTok = "raised", 0.90, "line", 0.85, "text"
    if variant == "primary" then
        bgTok, bgA, brTok, brA, txtTok = "brand", 0.22, "brand", 0.95, "brand"
    elseif variant == "ghost" then
        bgTok, bgA, brTok, brA, txtTok = "panel", 0.0, "line", 0.45, "muted"
    elseif variant == "active" then
        bgTok, bgA, brTok, brA, txtTok = "raised", 1.0, "brand", 1.0, "brand"
    elseif variant == "disabled" then
        bgTok, bgA, brTok, brA, txtTok = "panel", 0.45, "line", 0.35, "muted"
    end
    if ForeverAlts.ApplyTemplate then
        ForeverAlts:ApplyTemplate(btn, "button", {
            bgToken = bgTok,
            bgAlpha = bgA,
            borderToken = brTok,
            borderAlpha = brA,
            themeKey = themeKey,
        })
    end
    if btn.label and btn.label.SetTextColor and ForeverAlts.Hex then
        local r, g, b = ForeverAlts:Hex(txtTok, 1, themeKey)
        btn.label:SetTextColor(r, g, b)
    end
end

local function ApplyGalleryPill(pill, variant, text, themeKey)
    if not pill then return end
    local tok = "muted"
    local bgA = 0.16
    if variant == "ok" then tok = "ready"; bgA = 0.18
    elseif variant == "info" then tok = "info"; bgA = 0.18
    elseif variant == "warn" then tok = "warn"; bgA = 0.20
    elseif variant == "danger" then tok = "danger"; bgA = 0.22
    end
    if ForeverAlts.ApplyTemplate then
        ForeverAlts:ApplyTemplate(pill, "raised", {
            bgToken = tok,
            bgAlpha = bgA,
            borderToken = tok,
            borderAlpha = 0.72,
            themeKey = themeKey,
        })
    end
    if pill.text then
        pill.text:SetText(text or "")
        if pill.text.SetTextColor and ForeverAlts.Hex then
            local r, g, b = ForeverAlts:Hex(tok, 1, themeKey)
            pill.text:SetTextColor(r, g, b)
        end
    end
    local w = (pill.text and pill.text.GetStringWidth and pill.text:GetStringWidth()) or 48
    pill:SetWidth(math.max(54, math.floor(w + 18)))
end

local function CreateSectionLabel(parent, text, yOffset)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    local rk = ForeverAlts.RoutingKit
    if rk and rk.ApplyFont then
        rk.ApplyFont(fs, 12, "")
    end
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 16, yOffset)
    fs:SetText(text)
    return fs
end

local function BuildGalleryFrame()
    local rk = ForeverAlts.RoutingKit
    if not rk then return nil end

    local f = CreateFrame("Frame", "ForeverAltsGalleryFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(920, 720)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    if f.SetToplevel then f:SetToplevel(true) end
    f:EnableMouse(true)
    if f.SetMovable then f:SetMovable(true) end
    if f.RegisterForDrag then f:RegisterForDrag("LeftButton") end
    f:SetScript("OnDragStart", function(selfRef)
        if selfRef.StartMoving then selfRef:StartMoving() end
    end)
    f:SetScript("OnDragStop", function(selfRef)
        if selfRef.StopMovingOrSizing then selfRef:StopMovingOrSizing() end
    end)
    f:Hide()

    -- Header Bar
    local hdr = CreateFrame("Frame", nil, f)
    hdr:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -10)
    hdr:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -10)
    hdr:SetHeight(36)
    f.hdrBar = hdr

    local title = hdr:CreateFontString(nil, "OVERLAY")
    rk.ApplyFont(title, 16, "")
    title:SetPoint("LEFT", hdr, "LEFT", 0, 0)
    title:SetText("ForeverAlts — Component Gallery")
    f.titleText = title

    local closeBtn = rk.Button(hdr, "Close", 72, 28, function()
        ForeverAlts:CloseGallery()
    end, "ghost")
    closeBtn:SetPoint("RIGHT", hdr, "RIGHT", 0, 0)
    closeBtn:SetTooltip("Close Gallery", "Close the component gallery preview (Esc).", nil)
    f.closeBtn = closeBtn

    local applyBtn = rk.Button(hdr, "Apply Theme", 108, 28, function()
        local chosen = f.previewTheme or "OBSIDIAN"
        ForeverAltsDB.settings = ForeverAltsDB.settings or {}
        ForeverAltsDB.settings.theme = chosen
        ForeverAltsDB.settings.themeExplicit = true
        ForeverAltsDB.settings.blizzUiPreview = (chosen == "OBSIDIAN")
        if ForeverAlts.ApplyTheme then ForeverAlts:ApplyTheme() end
        if ForeverAlts.Render then ForeverAlts:Render() end
        if ForeverAlts.UpdateSettingsDialog then ForeverAlts:UpdateSettingsDialog() end
        ForeverAlts:Print(string.format("Applied theme: %s", chosen))
    end, "primary")
    applyBtn:SetPoint("RIGHT", closeBtn, "LEFT", -8, 0)
    applyBtn:SetTooltip("Apply Theme", "Save the currently previewed theme to your ForeverAlts settings.", nil)
    f.applyBtn = applyBtn

    -- Theme Switcher Bar (preview-only; never mutates SavedVariables)
    local themeBar = CreateFrame("Frame", nil, f)
    themeBar:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -50)
    themeBar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -50)
    themeBar:SetHeight(32)
    f.themeBar = themeBar

    f.themeButtons = {}
    local order = ForeverAlts.MODERN_THEME_ORDER or { "OBSIDIAN", "MIDNIGHT", "COLORBLIND", "GRAPHITE" }
    local prevBtn = nil
    for _, tKey in ipairs(order) do
        local tok = ForeverAlts.THEME_TOKENS and ForeverAlts.THEME_TOKENS[tKey]
        local label = (tok and tok.name) or tKey
        local btn = rk.Button(themeBar, label, 168, 28, function()
            f.previewTheme = tKey
            ForeverAlts:RenderGallery()
        end, "secondary")
        if not prevBtn then
            btn:SetPoint("LEFT", themeBar, "LEFT", 0, 0)
        else
            btn:SetPoint("LEFT", prevBtn, "RIGHT", 8, 0)
        end
        btn.themeKey = tKey
        btn:SetTooltip("Preview " .. label, "Preview all gallery components in this palette without changing your saved theme.", nil)
        f.themeButtons[#f.themeButtons + 1] = btn
        prevBtn = btn
    end

    local previewNote = themeBar:CreateFontString(nil, "OVERLAY")
    rk.ApplyFont(previewNote, 12, "")
    previewNote:SetPoint("RIGHT", themeBar, "RIGHT", 0, 0)
    previewNote:SetText("Preview only")
    f.previewNote = previewNote

    -- Body Container (no dynamic allocations after build)
    local body = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
    body:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -88)
    body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 14)
    f.body = body

    f.sectionLabels = {}

    -- 1. Typography (4-step scale)
    f.sectionLabels[#f.sectionLabels + 1] = CreateSectionLabel(body, "TYPOGRAPHY (4-STEP SCALE · NATIVE FONT)", -10)
    local typoSamples = {
        { size = 19, text = "Title 19pt — Everything has a home." },
        { size = 16, text = "Heading 16pt — Profession Training" },
        { size = 14, text = "Body 14pt — Nashew Ferrum · Alchemy 150/150" },
        { size = 12, text = "Small 12pt — Stormwind City · Caps in 4d 2h" },
    }
    f.typoLabels = {}
    local tx = 16
    local ty = -30
    for i, sp in ipairs(typoSamples) do
        local fs = body:CreateFontString(nil, "OVERLAY")
        rk.ApplyFont(fs, sp.size, "")
        fs:SetPoint("TOPLEFT", body, "TOPLEFT", tx, ty)
        fs:SetText(sp.text)
        f.typoLabels[i] = fs
        ty = ty - (sp.size + 6)
    end

    -- 2. Color Swatches
    f.sectionLabels[#f.sectionLabels + 1] = CreateSectionLabel(body, "SEMANTIC TOKENS", -10)
    f.sectionLabels[2]:ClearAllPoints()
    f.sectionLabels[2]:SetPoint("TOPLEFT", body, "TOPLEFT", 476, -10)
    f.swatches = {}
    for i, sw in ipairs(SWATCH_TOKENS) do
        local col = (i - 1) % 3
        local row = math.floor((i - 1) / 3)
        local card = CreateFrame("Frame", nil, body, BackdropTemplateMixin and "BackdropTemplate" or nil)
        card:SetSize(120, 28)
        card:SetPoint("TOPLEFT", body, "TOPLEFT", 476 + (col * 128), -32 - (row * 34))
        local lbl = card:CreateFontString(nil, "OVERLAY")
        rk.ApplyFont(lbl, 12, "")
        lbl:SetPoint("CENTER", card, "CENTER", 0, 0)
        lbl:SetText(sw.label)
        card.lbl = lbl
        card.tokKey = sw.key
        f.swatches[i] = card
    end

    -- 3. Buttons
    f.sectionLabels[#f.sectionLabels + 1] = CreateSectionLabel(body, "BUTTONS (MIN 28PX HEIGHT)", -144)
    f.sampleButtons = {}
    local btnDefs = {
        { label = "Primary Action", variant = "primary",  w = 136 },
        { label = "Secondary",      variant = "secondary", w = 112 },
        { label = "Ghost",          variant = "ghost",    w = 88 },
        { label = "Disabled",       variant = "disabled", w = 104 },
    }
    local bx = 16
    for i, bd in ipairs(btnDefs) do
        local b = rk.Button(body, bd.label, bd.w, 28, function() end, bd.variant)
        b:SetPoint("TOPLEFT", body, "TOPLEFT", bx, -164)
        b.sampleVariant = bd.variant
        b:SetTooltip(bd.label, "Sample " .. bd.variant .. " button (>= 28px click target).", nil)
        f.sampleButtons[i] = b
        bx = bx + bd.w + 10
    end

    -- 4. Pills
    f.sectionLabels[#f.sectionLabels + 1] = CreateSectionLabel(body, "STATUS PILLS (COLOR + TEXT)", -144)
    f.sectionLabels[4]:ClearAllPoints()
    f.sectionLabels[4]:SetPoint("TOPLEFT", body, "TOPLEFT", 476, -144)
    f.samplePills = {}
    local px = 476
    for i, pd in ipairs(PILL_SAMPLES) do
        local pill = CreateFrame("Frame", nil, body, BackdropTemplateMixin and "BackdropTemplate" or nil)
        pill:SetHeight(24)
        pill:SetPoint("TOPLEFT", body, "TOPLEFT", px, -166)
        local txt = pill:CreateFontString(nil, "OVERLAY")
        rk.ApplyFont(txt, 12, "")
        txt:SetPoint("CENTER", pill, "CENTER", 0, 0)
        pill.text = txt
        pill.sampleVariant = pd.variant
        pill.sampleLabel = pd.label
        ApplyGalleryPill(pill, pd.variant, pd.label, "OBSIDIAN")
        f.samplePills[i] = pill
        px = px + pill:GetWidth() + 6
    end

    -- 5. Meters
    f.sectionLabels[#f.sectionLabels + 1] = CreateSectionLabel(body, "METERS (HAVE / INCOMING / TRACK)", -208)
    f.sampleMeters = {}
    for i, md in ipairs(METER_SAMPLES) do
        local wrap = CreateFrame("Frame", nil, body)
        wrap:SetSize(276, 32)
        wrap:SetPoint("TOPLEFT", body, "TOPLEFT", 16 + ((i - 1) * 288), -228)
        local lbl = wrap:CreateFontString(nil, "OVERLAY")
        rk.ApplyFont(lbl, 12, "")
        lbl:SetPoint("TOPLEFT", wrap, "TOPLEFT", 0, 0)
        lbl:SetText(md.label)
        local sub = wrap:CreateFontString(nil, "OVERLAY")
        rk.ApplyFont(sub, 12, "")
        sub:SetPoint("TOPRIGHT", wrap, "TOPRIGHT", 0, 0)
        sub:SetText(md.sub)
        local track = wrap:CreateTexture(nil, "BACKGROUND")
        track:SetPoint("TOPLEFT", wrap, "TOPLEFT", 0, -18)
        track:SetSize(276, 6)
        local fillHave = wrap:CreateTexture(nil, "ARTWORK")
        fillHave:SetPoint("TOPLEFT", track, "TOPLEFT", 0, 0)
        fillHave:SetHeight(6)
        local fillInc = wrap:CreateTexture(nil, "ARTWORK")
        fillInc:SetPoint("LEFT", fillHave, "RIGHT", 0, 0)
        fillInc:SetHeight(6)
        wrap.lbl = lbl
        wrap.sub = sub
        wrap.track = track
        wrap.fillHave = fillHave
        wrap.fillInc = fillInc
        wrap.spec = md
        f.sampleMeters[i] = wrap
    end

    -- 6. Interactive Rows
    f.sectionLabels[#f.sectionLabels + 1] = CreateSectionLabel(body, "ROWS (DEFAULT / ACTIVE / ACCENT)", -270)
    f.sampleRows = {}
    local rowSpecs = {
        { title = "Nascana Stamen",  sub = "Ironforge · Tailor 92, Herb 36",  right = "Mail 30d",   active = false, accent = nil },
        { title = "Nashew Ferrum",   sub = "Stormwind · Alch 150, Herb 124",  right = "Train Alch", active = true,  accent = "warn" },
        { title = "Nasledger Arca",  sub = "Ironforge · Bank Alt",            right = "5g 59s",     active = false, accent = "info" },
    }
    for i, rs in ipairs(rowSpecs) do
        local r = rk.Row(body, nil, { height = 44, active = rs.active, accentToken = rs.accent })
        r:SetPoint("TOPLEFT", body, "TOPLEFT", 16, -290 - ((i - 1) * 48))
        r:SetPoint("TOPRIGHT", body, "TOPRIGHT", -16, -290 - ((i - 1) * 48))
        r:SetContent(rs.title, rs.sub, rs.right)
        r:SetTooltip(rs.title, rs.sub, "Interactive RoutingKit.Row component.")
        f.sampleRows[i] = r
    end

    -- 7. Header + EmptyState
    f.sectionLabels[#f.sectionLabels + 1] = CreateSectionLabel(body, "HEADER & EMPTY STATE", -442)
    local sampleHdr = rk.Header(body, { height = 48 })
    sampleHdr:SetPoint("TOPLEFT", body, "TOPLEFT", 16, -456)
    sampleHdr:SetPoint("TOPRIGHT", body, "TOPRIGHT", -16, -456)
    sampleHdr:SetContent("2 things need your attention today.", "0 rested XP wasting · 0 trade cooldowns ready", "Plan 2h Session", function() end)
    f.sampleHeader = sampleHdr

    -- Compact card height so everything fits cleanly inside 920x720 body
    local sampleEmpty = rk.EmptyState(body, { height = 100 })
    sampleEmpty:SetPoint("TOPLEFT", body, "TOPLEFT", 16, -504)
    sampleEmpty:SetPoint("TOPRIGHT", body, "TOPRIGHT", -16, -504)
    sampleEmpty:SetContent("All clear", "No capped alts, expiring mail, or ready cooldowns.", "Next upcoming: Nastrek Pellis reaches rested cap in 4d 2h.", nil, nil)
    f.sampleEmpty = sampleEmpty

    galleryFrame = f
    return f
end

function ForeverAlts:GetGalleryFrame()
    return galleryFrame
end

function ForeverAlts:RenderGallery()
    local f = galleryFrame
    if not f then return end

    local curSaved = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.theme) or "OBSIDIAN"
    local tk = f.previewTheme or (self.ResolveModernThemeKey and self:ResolveModernThemeKey(curSaved)) or "OBSIDIAN"
    f.previewTheme = tk

    if self.ApplyTemplate then
        self:ApplyTemplate(f, "window", { themeKey = tk, bgAlpha = 0.99 })
        self:ApplyTemplate(f.body, "panel", { themeKey = tk, bgAlpha = 0.88 })
    end

    local tr, tg, tb = self:Hex("text", 1, tk)
    local mr, mg, mb = self:Hex("muted", 1, tk)
    local br, bg, bb = self:Hex("brand", 1, tk)
    local lr, lg, lb = self:Hex("line", 0.9, tk)
    local rr, rg, rb = self:Hex("ready", 1, tk)
    local ir, ig, ib = self:Hex("info", 1, tk)

    f.titleText:SetTextColor(tr, tg, tb)
    f.previewNote:SetTextColor(mr, mg, mb)
    ApplyGalleryThemeToButton(f.closeBtn, "ghost", tk)
    ApplyGalleryThemeToButton(f.applyBtn, "primary", tk)

    for _, btn in ipairs(f.themeButtons or {}) do
        ApplyGalleryThemeToButton(btn, (btn.themeKey == tk) and "active" or "secondary", tk)
    end
    for _, sl in ipairs(f.sectionLabels or {}) do
        sl:SetTextColor(br, bg, bb)
    end
    for i, fs in ipairs(f.typoLabels or {}) do
        if i <= 2 then fs:SetTextColor(tr, tg, tb)
        elseif i == 3 then fs:SetTextColor(tr, tg, tb)
        else fs:SetTextColor(mr, mg, mb) end
    end
    for _, sw in ipairs(f.swatches or {}) do
        if self.ApplyTemplate then
            self:ApplyTemplate(sw, "raised", {
                bgToken = sw.tokKey,
                bgAlpha = 0.85,
                borderToken = "line",
                borderAlpha = 0.85,
                themeKey = tk,
            })
        end
        local isLight = (sw.tokKey == "brand" or sw.tokKey == "ready" or sw.tokKey == "info" or sw.tokKey == "warn")
        if isLight then
            sw.lbl:SetTextColor(0.06, 0.06, 0.06)
        else
            sw.lbl:SetTextColor(tr, tg, tb)
        end
    end
    for _, b in ipairs(f.sampleButtons or {}) do
        ApplyGalleryThemeToButton(b, b.sampleVariant, tk)
    end
    for _, p in ipairs(f.samplePills or {}) do
        ApplyGalleryPill(p, p.sampleVariant, p.sampleLabel, tk)
    end
    for _, m in ipairs(f.sampleMeters or {}) do
        m.lbl:SetTextColor(tr, tg, tb)
        m.sub:SetTextColor(mr, mg, mb)
        local rk = self.RoutingKit
        rk.ColorTex(m.track, lr, lg, lb, 0.70)
        local haveW = math.floor(276 * (m.spec.have / m.spec.target))
        local incW = math.floor(276 * (m.spec.incoming / m.spec.target))
        if haveW > 0 then
            m.fillHave:SetWidth(haveW)
            rk.ColorTex(m.fillHave, rr, rg, rb, 0.95)
            m.fillHave:Show()
        else
            m.fillHave:SetWidth(1)
            m.fillHave:Hide()
        end
        if incW > 0 then
            m.fillInc:SetWidth(incW)
            rk.ColorTex(m.fillInc, ir, ig, ib, 0.95)
            m.fillInc:Show()
        else
            m.fillInc:Hide()
        end
    end
    for _, r in ipairs(f.sampleRows or {}) do
        r:ApplyStyle(tk)
    end
    if f.sampleHeader then f.sampleHeader:ApplyTheme(tk) end
    if f.sampleEmpty then f.sampleEmpty:ApplyTheme(tk) end
end

function ForeverAlts:OpenGallery(themeKey)
    if InCombatLockdown and InCombatLockdown() then
        self:Print("Cannot open Component Gallery while in combat.")
        return false
    end
    local f = galleryFrame or BuildGalleryFrame()
    if not f then return false end
    if themeKey and self.THEME_TOKENS and self.THEME_TOKENS[themeKey] then
        f.previewTheme = themeKey
    elseif not f.previewTheme then
        local curSaved = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.theme) or "OBSIDIAN"
        f.previewTheme = (self.ResolveModernThemeKey and self:ResolveModernThemeKey(curSaved)) or "OBSIDIAN"
    end
    self:RenderGallery()
    f:Show()
    if f.Raise then f:Raise() end
    return true
end

function ForeverAlts:CloseGallery()
    if galleryFrame and galleryFrame.Hide then
        galleryFrame:Hide()
    end
end
