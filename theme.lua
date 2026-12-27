-- ============================================================================
-- ForeverAlts: Design Tokens, Theme System & UI Sizing (Single Source of Truth)
-- File: theme.lua
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["foreveralts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts
_G["clialts"] = ForeverAlts

-- ----------------------------------------------------------------------------
-- Base Design Tokens (4-step font scale, 4/8/12/16 spacing, 28px min click)
-- ----------------------------------------------------------------------------
ForeverAlts.TOKENS = {
    bg     = "0A0E17",
    panel  = "131A26",
    raised = "1B2436",
    line   = "26334A",
    text   = "E2E8F0",
    muted  = "8896AB",
    brand  = "22D3EE",
    warn   = "F59E0B",
    fill   = "22D3EE",
    info   = "22D3EE",
    ready  = "34D399",
    danger = "EF4444",
    highlight = "FBBF24",
    radius = { row = 6, card = 10, window = 12 },
    space  = { 4, 8, 12, 16 },
    rowH   = 52,
    minClick = 28,
    font   = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
}

-- ----------------------------------------------------------------------------
-- Modern 4-Theme Order (Design System v3) & Legacy Migration Map
-- ----------------------------------------------------------------------------
ForeverAlts.MODERN_THEME_ORDER = { "OBSIDIAN", "MIDNIGHT", "COLORBLIND", "GRAPHITE" }

ForeverAlts.THEME_MIGRATION = {
    OBSIDIAN   = "OBSIDIAN",
    OBS        = "OBSIDIAN",
    AMBER      = "OBSIDIAN",
    AMB        = "OBSIDIAN",

    MIDNIGHT   = "MIDNIGHT",
    MID        = "MIDNIGHT",
    DEFAULT    = "MIDNIGHT",
    DEF        = "MIDNIGHT",
    BLIZZARD   = "MIDNIGHT",
    BLIZZ      = "MIDNIGHT",
    WOW        = "MIDNIGHT",
    DARK       = "MIDNIGHT",
    DRK        = "MIDNIGHT",
    GREEN      = "MIDNIGHT",
    GRN        = "MIDNIGHT",
    CYAN       = "MIDNIGHT",
    CYN        = "MIDNIGHT",
    SYNTHWAVE  = "MIDNIGHT",
    SYN        = "MIDNIGHT",
    DRACULA    = "MIDNIGHT",
    DRA        = "MIDNIGHT",

    GRAPHITE   = "GRAPHITE",
    GRP        = "GRAPHITE",
    MONO       = "GRAPHITE",
    MON        = "GRAPHITE",
    LIGHT      = "GRAPHITE",

    COLORBLIND = "COLORBLIND",
    SAFE       = "COLORBLIND",
    CB         = "COLORBLIND",
}

-- Unified 4-step UI Size Presets (merges legacy fontSize + scale)
ForeverAlts.UI_SIZE_ORDER = { "compact", "standard", "large", "xlarge" }
ForeverAlts.UI_SIZES = {
    compact  = { key = "compact",  label = "Compact (85%)",     scale = 0.85, fontSize = 14 },
    standard = { key = "standard", label = "Standard (100%)",   scale = 1.00, fontSize = 16 },
    large    = { key = "large",    label = "Large (115%)",      scale = 1.15, fontSize = 18 },
    xlarge   = { key = "xlarge",   label = "Extra Large (130%)", scale = 1.30, fontSize = 20 },
}

-- ----------------------------------------------------------------------------
-- Authoritative Theme Token Definitions (Modern 4 + Legacy Compatibility)
-- ----------------------------------------------------------------------------
ForeverAlts.THEME_TOKENS = {
    -- ---- Modern 4 Themes (Phase 0 Design System v3) ----
    ["OBSIDIAN"] = {
        name      = "Obsidian Gold",
        tag       = "OBS",
        desc      = "Warm dark obsidian with WoW gold accents (default).",
        bg        = "0E0D0B",
        panel     = "14110D",
        raised    = "1E1A14",
        line      = "4A3B22",
        text      = "EFECE6",
        muted     = "A09686",
        dim       = "6E6659",
        brand     = "F0C040",
        secondary = "C79B3B",
        warn      = "F5B041",
        fill      = "C79B3B",
        info      = "64C8F5",
        ready     = "4AD165",
        danger    = "E55B5B",
        highlight = "FFD100",
        barFill   = "|cffc79b3b",
        barEmpty  = "|cff2f2618",
        radius    = { row = 4, card = 6, window = 8 },
        space     = { 4, 8, 12, 16 },
        rowH      = 62,
        minClick  = 28,
        font      = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
    },
    ["MIDNIGHT"] = {
        name      = "Midnight Slate",
        tag       = "MID",
        desc      = "Cool dark slate with crisp sky-blue and gold accents.",
        bg        = "0B0F17",
        panel     = "131924",
        raised    = "1C2536",
        line      = "2B3952",
        text      = "EEF2F8",
        muted     = "94A3B8",
        dim       = "64748B",
        brand     = "E8B64A",
        secondary = "38BDF8",
        warn      = "F59E0B",
        fill      = "38BDF8",
        info      = "38BDF8",
        ready     = "34D399",
        danger    = "EF4444",
        highlight = "FFD100",
        barFill   = "|cff38bdf8",
        barEmpty  = "|cff1c2536",
        radius    = { row = 6, card = 8, window = 10 },
        space     = { 4, 8, 12, 16 },
        rowH      = 56,
        minClick  = 28,
        font      = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
    },
    ["COLORBLIND"] = {
        name      = "Colorblind High-Contrast",
        tag       = "SAFE",
        desc      = "High-contrast blue, gold, orange, and magenta palette.",
        bg        = "080F1D",
        panel     = "0E1B33",
        raised    = "172B52",
        line      = "25437E",
        borderHex = "40a6ff",
        text      = "E6F2FF",
        muted     = "7AA3CC",
        dim       = "6694C7",
        brand     = "59BFFF",
        warn      = "F27333",
        fill      = "59BFFF",
        info      = "FFD933",
        ready     = "59BFFF",
        danger    = "F472B6",
        blocked   = "F27333",
        highlight = "FFD933",
        barFill   = "|cff40a6ff",
        barEmpty  = "|cff14334d",
        radius    = { row = 6, card = 8, window = 10 },
        space     = { 4, 8, 12, 16 },
        rowH      = 56,
        minClick  = 28,
        font      = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
    },
    ["GRAPHITE"] = {
        name      = "Neutral Graphite",
        tag       = "GRP",
        desc      = "Clean neutral charcoal with muted gold highlights.",
        bg        = "111214",
        panel     = "181A1E",
        raised    = "23262C",
        line      = "363B44",
        text      = "F1F3F5",
        muted     = "9AA1AC",
        dim       = "6C737E",
        brand     = "E2C06D",
        secondary = "7EB6E8",
        warn      = "F0A83C",
        fill      = "7EB6E8",
        info      = "7EB6E8",
        ready     = "4BC47F",
        danger    = "E55B5B",
        highlight = "F5D77F",
        barFill   = "|cff7eb6e8",
        barEmpty  = "|cff23262c",
        radius    = { row = 6, card = 8, window = 10 },
        space     = { 4, 8, 12, 16 },
        rowH      = 56,
        minClick  = 28,
        font      = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
    },

    -- ---- Legacy Themes (preserved for designSystemV3 OFF & tests) ----
    ["DEFAULT"] = {
        name      = "Default",
        tag       = "DEF",
        bg        = "0A0E17",
        panel     = "131A26",
        raised    = "1B2436",
        line      = "26334A",
        text      = "E2E8F0",
        muted     = "8896AB",
        dim       = "8896AB",
        brand     = "22D3EE",
        warn      = "F59E0B",
        fill      = "22D3EE",
        info      = "22D3EE",
        ready     = "34D399",
        danger    = "EF4444",
        highlight = "FBBF24",
        barFill   = "|cff22d3ee",
        barEmpty  = "|cff1b2436",
        radius    = { row = 6, card = 10, window = 12 },
        space     = { 4, 8, 12, 16 },
        rowH      = 52,
        minClick  = 28,
        font      = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
    },
    ["BLIZZARD"] = {
        name      = "World of Warcraft Best Practice",
        tag       = "WOW",
        bg        = "0B0E14",
        panel     = "131722",
        raised    = "1B2130",
        line      = "2A3347",
        text      = "FFFFFF",
        muted     = "B0B8C8",
        dim       = "B0B8C8",
        brand     = "FFD100",
        warn      = "FFB033",
        fill      = "33D9FF",
        info      = "33D9FF",
        ready     = "33FF66",
        danger    = "FF4444",
        highlight = "FFE566",
        barFill   = "|cff33d9ff",
        barEmpty  = "|cff1c2230",
        radius    = { row = 6, card = 10, window = 12 },
        space     = { 4, 8, 12, 16 },
        rowH      = 52,
        minClick  = 28,
        font      = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
    },
    ["DARK"] = {
        name      = "Dark Slate (Phase 1)",
        tag       = "DRK",
        bg        = "0F131A",
        panel     = "171C26",
        raised    = "232B3A",
        line      = "2B3445",
        text      = "F3F5F8",
        muted     = "9AA6B8",
        dim       = "9AA6B8",
        brand     = "E8B64A",
        warn      = "F2B84B",
        fill      = "4CC2D6",
        info      = "7FDBEA",
        ready     = "33FF66",
        danger    = "FF4444",
        highlight = "FFD966",
        barFill   = "|cff4cc2d6",
        barEmpty  = "|cff1a2230",
        radius    = { row = 6, card = 10, window = 12 },
        space     = { 4, 8, 12, 16 },
        rowH      = 52,
        minClick  = 28,
        font      = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
    },
    ["AMBER"] = {
        name      = "VT220 Amber",
        tag       = "AMB",
        bg        = "100E08",
        panel     = "19150C",
        raised    = "282114",
        line      = "42361F",
        borderHex = "f2c94c",
        text      = "F4EAD2",
        muted     = "A9A08C",
        dim       = "A9A08C",
        brand     = "F2C94C",
        warn      = "FFB547",
        fill      = "F2C94C",
        info      = "57D6E8",
        ready     = "55E39A",
        danger    = "FF6B6B",
        highlight = "FFD34E",
        barFill   = "|cfff2c94c",
        barEmpty  = "|cff4d3d19",
        radius    = { row = 6, card = 10, window = 12 },
        space     = { 4, 8, 12, 16 },
        rowH      = 52,
        minClick  = 28,
        font      = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
    },
    ["GREEN"] = {
        name      = "Phosphor CRT",
        tag       = "GRN",
        bg        = "050D08",
        panel     = "0A140D",
        raised    = "0E2414",
        line      = "00FF66",
        text      = "E8FFE8",
        muted     = "5DA671",
        dim       = "3FA859",
        brand     = "00FF66",
        warn      = "FFB547",
        fill      = "00FF66",
        info      = "57D6E8",
        ready     = "55E39A",
        danger    = "FF6B6B",
        highlight = "99FFB2",
        barFill   = "|cff00ff66",
        barEmpty  = "|cff1a6633",
        radius    = { row = 6, card = 10, window = 12 },
        space     = { 4, 8, 12, 16 },
        rowH      = 52,
        minClick  = 28,
        font      = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
    },
    ["CYAN"] = {
        name      = "Cyberdeck Cyan",
        tag       = "CYN",
        bg        = "050D12",
        panel     = "08141C",
        raised    = "0D4059",
        line      = "00D9FF",
        text      = "E0F7FC",
        muted     = "5695AB",
        dim       = "338CBF",
        brand     = "33E6FF",
        warn      = "FFB547",
        fill      = "33E6FF",
        info      = "57D6E8",
        ready     = "55E39A",
        danger    = "FF6B6B",
        highlight = "B3FFFF",
        barFill   = "|cff00e5ff",
        barEmpty  = "|cff004f66",
        radius    = { row = 6, card = 10, window = 12 },
        space     = { 4, 8, 12, 16 },
        rowH      = 52,
        minClick  = 28,
        font      = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
    },
    ["LIGHT"] = {
        name      = "Light",
        tag       = "LGT",
        bg        = "F4F6F9",
        panel     = "FFFFFF",
        raised    = "E5E9F0",
        line      = "D1D7E0",
        text      = "1A202C",
        muted     = "718096",
        dim       = "718096",
        brand     = "D97706",
        warn      = "DD6B20",
        fill      = "0284C7",
        info      = "0284C7",
        highlight = "B45309",
        barFill   = "|cff0284c7",
        barEmpty  = "|cffd1d7e0",
        radius    = { row = 6, card = 10, window = 12 },
        space     = { 4, 8, 12, 16 },
        rowH      = 52,
        minClick  = 28,
        font      = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
    },
    ["MONO"] = {
        name      = "VT100 Monochrome",
        tag       = "MON",
        bg        = "0A0A0A",
        panel     = "141414",
        raised    = "222222",
        line      = "CCCCCC",
        text      = "F0F0F0",
        muted     = "999999",
        dim       = "808080",
        brand     = "E6E6E6",
        warn      = "FFB547",
        fill      = "AAAAAA",
        info      = "D9D9D9",
        ready     = "55E39A",
        danger    = "FF6B6B",
        highlight = "FFFFFF",
        barFill   = "|cffd8d8d8",
        barEmpty  = "|cff555555",
        radius    = { row = 6, card = 10, window = 12 },
        space     = { 4, 8, 12, 16 },
        rowH      = 52,
        minClick  = 28,
        font      = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
    },
    ["SYNTHWAVE"] = {
        name      = "Synthwave CRT",
        tag       = "SYN",
        bg        = "0F0514",
        panel     = "1A0A24",
        raised    = "2B103C",
        line      = "FF3399",
        text      = "FFE6F2",
        muted     = "B36B9E",
        dim       = "A640A6",
        brand     = "FF59B2",
        warn      = "FFC033",
        fill      = "33F2FF",
        info      = "33F2FF",
        ready     = "33F2FF",
        danger    = "FF4059",
        highlight = "33F2FF",
        barFill   = "|cffff3399",
        barEmpty  = "|cff4d1433",
        radius    = { row = 6, card = 10, window = 12 },
        space     = { 4, 8, 12, 16 },
        rowH      = 52,
        minClick  = 28,
        font      = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
    },
    ["DRACULA"] = {
        name      = "Dracula Terminal",
        tag       = "DRA",
        bg        = "14151F",
        panel     = "1E1F2E",
        raised    = "282A36",
        line      = "BD93F9",
        text      = "F8F8F2",
        muted     = "6272A4",
        dim       = "6272A4",
        brand     = "F8F8F2",
        warn      = "FFB86C",
        fill      = "50FA7B",
        info      = "8BE9FD",
        ready     = "50FA7B",
        danger    = "FF5555",
        highlight = "50FA7B",
        barFill   = "|cffbd93f9",
        barEmpty  = "|cff382b4a",
        radius    = { row = 6, card = 10, window = 12 },
        space     = { 4, 8, 12, 16 },
        rowH      = 52,
        minClick  = 28,
        font      = { small = 12, body = 14, heading = 16, title = 19, num = 14 },
    },
}
ForeverAlts.THEME_TOKENS["DEF"] = ForeverAlts.THEME_TOKENS["DEFAULT"]
ForeverAlts.THEME_TOKENS["WOW"] = ForeverAlts.THEME_TOKENS["BLIZZARD"]

ForeverAlts.THEME_MAP = {
    default    = "DEFAULT",
    def        = "DEFAULT",
    blizzard   = "BLIZZARD",
    blizz      = "BLIZZARD",
    wow        = "BLIZZARD",
    dark       = "DARK",
    drk        = "DARK",
    amber      = "AMBER",
    amb        = "AMBER",
    green      = "GREEN",
    grn        = "GREEN",
    cyan       = "CYAN",
    cyn        = "CYAN",
    mono       = "MONO",
    safe       = "COLORBLIND",
    colorblind = "COLORBLIND",
    cb         = "COLORBLIND",
    synthwave  = "SYNTHWAVE",
    syn        = "SYNTHWAVE",
    dracula    = "DRACULA",
    dra        = "DRACULA",
    obsidian   = "OBSIDIAN",
    obs        = "OBSIDIAN",
    midnight   = "MIDNIGHT",
    mid        = "MIDNIGHT",
    graphite   = "GRAPHITE",
    grp        = "GRAPHITE",
    light      = "LIGHT",
}

local function ParseHexRGB(hexStr, fallbackHex)
    local h = tostring(hexStr or fallbackHex or "FFFFFF"):gsub("^#", ""):gsub("^|c%x%x", "")
    if #h ~= 6 then h = tostring(fallbackHex or "FFFFFF"):gsub("^#", "") end
    local r = (tonumber(h:sub(1, 2), 16) or 255) / 255
    local g = (tonumber(h:sub(3, 4), 16) or 255) / 255
    local b = (tonumber(h:sub(5, 6), 16) or 255) / 255
    return r, g, b, h:lower()
end

local function MakeRGB(hexStr, fallbackHex, alpha)
    local r, g, b = ParseHexRGB(hexStr, fallbackHex)
    if alpha ~= nil then return { r, g, b, alpha } end
    return { r, g, b }
end

local function LowerHex(hexStr, fallbackHex)
    local _, _, _, h = ParseHexRGB(hexStr, fallbackHex)
    return h
end

function ForeverAlts:BuildLegacyThemeView(key, tok)
    if not tok then return nil end
    local bgHex = tok.bg or "0A0E17"
    local panelHex = tok.panel or "131A26"
    local raisedHex = tok.raised or "1B2436"
    local borderHex = tok.borderHex or tok.line or "26334A"
    local textHex = tok.text or "E2E8F0"
    local mutedHex = tok.muted or "8896AB"
    local dimHex = tok.dim or mutedHex
    local primaryHex = tok.brand or "22D3EE"
    local secondaryHex = tok.secondary or tok.fill or primaryHex
    local highlightHex = tok.highlight or "FBBF24"
    local accentHex = tok.info or primaryHex
    local readyHex = tok.ready or "34D399"
    local pendingHex = tok.warn or "F59E0B"
    local blockedHex = tok.blocked or tok.danger or "EF4444"
    return {
        name         = tok.name or key,
        tag          = tok.tag or tostring(key):sub(1, 3),
        desc         = tok.desc,
        bg           = MakeRGB(bgHex, "0A0E17", 0.96),
        panelBg      = MakeRGB(panelHex, "131A26", 0.92),
        border       = MakeRGB(borderHex, "26334A", 0.85),
        primary      = MakeRGB(primaryHex, "22D3EE"),
        secondary    = MakeRGB(secondaryHex, "22D3EE"),
        dim          = MakeRGB(dimHex, "8896AB"),
        highlight    = MakeRGB(highlightHex, "FBBF24"),
        accent       = MakeRGB(accentHex, "22D3EE"),
        ready        = MakeRGB(readyHex, "34D399"),
        pending      = MakeRGB(pendingHex, "F59E0B"),
        blocked      = MakeRGB(blockedHex, "EF4444"),
        text         = MakeRGB(textHex, "E2E8F0"),
        muted        = MakeRGB(mutedHex, "8896AB"),
        rowOdd       = MakeRGB(panelHex, "131A26", 0.35),
        rowEven      = MakeRGB(raisedHex, "1B2436", 0.55),
        rowHover     = MakeRGB(borderHex, "26334A", 0.55),
        borderHex    = LowerHex(borderHex, "26334A"),
        primaryHex   = LowerHex(primaryHex, "22D3EE"),
        secondaryHex = LowerHex(secondaryHex, "22D3EE"),
        dimHex       = LowerHex(dimHex, "8896AB"),
        highlightHex = LowerHex(highlightHex, "FBBF24"),
        textHex      = LowerHex(textHex, "E2E8F0"),
        mutedHex     = LowerHex(mutedHex, "8896AB"),
        accentHex    = LowerHex(accentHex, "22D3EE"),
        readyHex     = LowerHex(readyHex, "34D399"),
        pendingHex   = LowerHex(pendingHex, "F59E0B"),
        blockedHex   = LowerHex(blockedHex, "EF4444"),
        barFill      = tok.barFill or ("|cff" .. LowerHex(tok.fill or primaryHex, "22D3EE")),
        barEmpty     = tok.barEmpty or ("|cff" .. LowerHex(raisedHex, "1B2436")),
    }
end

-- Derived single-source projection used across legacy ui.lua callers & tests
ForeverAlts.THEMES = {}
for k, tok in pairs(ForeverAlts.THEME_TOKENS) do
    if k ~= "DEF" and k ~= "WOW" then
        ForeverAlts.THEMES[k] = ForeverAlts:BuildLegacyThemeView(k, tok)
    end
end

function ForeverAlts:ResolveModernThemeKey(rawKey)
    if type(rawKey) == "string" and rawKey ~= "" then
        local up = rawKey:upper()
        if self.THEME_MIGRATION[up] then
            return self.THEME_MIGRATION[up]
        end
    end
    return "OBSIDIAN"
end

function ForeverAlts:GetTokens(overrideThemeKey)
    local themeKey = overrideThemeKey
    if not themeKey then
        local db = ForeverAltsDB or CLIAltsDB
        themeKey = (db and db.settings and db.settings.theme) or nil
        if self.IsDesignSystemV3Enabled and self:IsDesignSystemV3Enabled() then
            themeKey = self:ResolveModernThemeKey(themeKey)
        else
            themeKey = themeKey or "DEFAULT"
        end
    end
    return self.THEME_TOKENS[themeKey] or self.THEME_TOKENS["OBSIDIAN"] or self.THEME_TOKENS["DEFAULT"] or self.TOKENS
end

function ForeverAlts:Hex(token, alpha, overrideThemeKey)
    if type(token) == "table" then
        if token.r and token.g and token.b then
            return token.r, token.g, token.b, alpha or token.a or 1
        elseif token[1] and token[2] and token[3] then
            return token[1], token[2], token[3], alpha or token[4] or 1
        end
    end
    local hexStr = token
    if type(token) == "string" then
        local activeTokens = (self.GetTokens and self:GetTokens(overrideThemeKey)) or self.TOKENS
        if activeTokens and activeTokens[token] and type(activeTokens[token]) == "string" then
            hexStr = activeTokens[token]
        elseif self.TOKENS and self.TOKENS[token] and type(self.TOKENS[token]) == "string" then
            hexStr = self.TOKENS[token]
        end
        hexStr = hexStr:gsub("^#", ""):gsub("^|c%x%x", "")
        if #hexStr == 6 then
            local r = tonumber(hexStr:sub(1, 2), 16) or 255
            local g = tonumber(hexStr:sub(3, 4), 16) or 255
            local b = tonumber(hexStr:sub(5, 6), 16) or 255
            return r / 255, g / 255, b / 255, alpha or 1
        elseif #hexStr == 8 then
            local a = tonumber(hexStr:sub(1, 2), 16) or 255
            local r = tonumber(hexStr:sub(3, 4), 16) or 255
            local g = tonumber(hexStr:sub(5, 6), 16) or 255
            local b = tonumber(hexStr:sub(7, 8), 16) or 255
            return r / 255, g / 255, b / 255, alpha or (a / 255)
        end
    end
    return 1, 1, 1, alpha or 1
end

-- ============================================================================
-- Phase 1 Architecture Primitives: Pixel Snapping, Templates & Shared Tooltips
-- (Clean-room, zero external dependencies, nil-safe on headless Lua 5.1)
-- ============================================================================
local TEMPLATE_SPECS = {
    window       = { bg = "bg",     bgAlpha = 0.96, border = "line",   borderAlpha = 0.90, inset = 1 },
    panel        = { bg = "panel",  bgAlpha = 0.85, border = "line",   borderAlpha = 0.65, inset = 1 },
    raised       = { bg = "raised", bgAlpha = 0.92, border = "line",   borderAlpha = 0.75, inset = 1 },
    row          = { bg = "panel",  bgAlpha = 0.72, border = "line",   borderAlpha = 0.45, inset = 1 },
    rowActive    = { bg = "raised", bgAlpha = 0.95, border = "brand",  borderAlpha = 1.00, inset = 1 },
    input        = { bg = "bg",     bgAlpha = 0.95, border = "line",   borderAlpha = 0.80, inset = 1 },
    button       = { bg = "raised", bgAlpha = 0.90, border = "line",   borderAlpha = 0.85, inset = 1 },
    buttonActive = { bg = "raised", bgAlpha = 1.00, border = "brand",  borderAlpha = 1.00, inset = 1 },
    trackOn      = { bg = "ready",  bgAlpha = 0.28, border = "ready",  borderAlpha = 1.00, inset = 1 },
    trackOff     = { bg = "bg",     bgAlpha = 0.90, border = "muted",  borderAlpha = 0.65, inset = 1 },
}

function ForeverAlts:GetPixelScale(frame)
    local effScale = (frame and frame.GetEffectiveScale and frame:GetEffectiveScale())
        or (UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale())
        or 1
    if type(effScale) ~= "number" or effScale ~= effScale or effScale <= 0 then
        effScale = 1
    end
    local physH = nil
    if GetPhysicalScreenSize then
        local ok, _, h = pcall(GetPhysicalScreenSize)
        if ok and type(h) == "number" and h == h and h > 0 then
            physH = h
        end
    end
    if not physH then
        return 1
    end
    local mult = 768 / physH / effScale
    if mult ~= mult or mult <= 0 or mult == math.huge then
        return 1
    end
    return mult
end

function ForeverAlts:PixelSnap(value, frame)
    if type(value) ~= "number" or value ~= value then
        return 0
    end
    if value == 0 then
        return 0
    end
    if not GetPhysicalScreenSize then
        return value
    end
    local mult = self:GetPixelScale(frame)
    if not mult or mult <= 0 then
        return value
    end
    local snapped = math.floor((value / mult) + 0.5) * mult
    if snapped == 0 then
        return (value > 0) and mult or -mult
    end
    return snapped
end

function ForeverAlts:ApplyTemplate(frame, kind, overrides)
    if not frame then return frame end
    local spec = TEMPLATE_SPECS[kind] or TEMPLATE_SPECS.panel
    local bgTok = (overrides and overrides.bgToken) or spec.bg
    local brTok = (overrides and overrides.borderToken) or spec.border
    local bgAlpha = (overrides and overrides.bgAlpha ~= nil) and overrides.bgAlpha or spec.bgAlpha
    local brAlpha = (overrides and overrides.borderAlpha ~= nil) and overrides.borderAlpha or spec.borderAlpha
    local inset = (overrides and overrides.inset ~= nil) and overrides.inset or spec.inset
    local themeKey = overrides and overrides.themeKey or nil

    local edgeSz = self:PixelSnap(1, frame)
    if edgeSz < 1 then edgeSz = 1 end

    if frame.SetBackdrop and (frame._lastTemplateEdge ~= edgeSz or frame._lastTemplateInset ~= inset) then
        frame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = edgeSz,
            insets = { left = inset, right = inset, top = inset, bottom = inset },
        })
        frame._lastTemplateEdge = edgeSz
        frame._lastTemplateInset = inset
    end
    if frame.SetBackdropColor then
        local r, g, b, a = self:Hex(bgTok, bgAlpha, themeKey)
        frame:SetBackdropColor(r, g, b, a)
    end
    if frame.SetBackdropBorderColor then
        local r, g, b, a = self:Hex(brTok, brAlpha, themeKey)
        frame:SetBackdropBorderColor(r, g, b, a)
    end
    return frame
end

function ForeverAlts:AttachTooltip(widget, ttTitle, ttBody, ttNote, anchor)
    if not widget or not widget.HookScript then return end
    local tipAnchor = anchor or "ANCHOR_TOP"
    widget:HookScript("OnEnter", function(sSelf)
        if not GameTooltip then return end
        if GameTooltip.SetOwner then
            GameTooltip:SetOwner(sSelf, tipAnchor)
        end
        if GameTooltip.ClearLines then
            GameTooltip:ClearLines()
        end
        local tText = ttTitle
        if type(ttTitle) == "function" then tText = ttTitle(sSelf) end
        local bText = ttBody
        if type(ttBody) == "function" then bText = ttBody(sSelf) end
        local nText = ttNote
        if type(ttNote) == "function" then nText = ttNote(sSelf) end
        if tText and tText ~= "" and GameTooltip.AddLine then
            GameTooltip:AddLine(tText, 1, 0.82, 0)
        end
        if bText and bText ~= "" and GameTooltip.AddLine then
            GameTooltip:AddLine(bText, 0.9, 0.9, 0.9, true)
        end
        if nText and nText ~= "" and GameTooltip.AddLine then
            GameTooltip:AddLine(nText, 0.65, 0.72, 0.82, true)
        end
        if GameTooltip.Show then
            GameTooltip:Show()
        end
    end)
    widget:HookScript("OnLeave", function()
        if GameTooltip and GameTooltip.Hide then
            GameTooltip:Hide()
        end
    end)
end
