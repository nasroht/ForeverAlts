-- ============================================================================
-- ForeverAlts: Design Tokens and Color System
-- File: theme.lua
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["foreveralts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts
_G["clialts"] = ForeverAlts

-- Design Tokens (Base Phase 1 Tokens: Default Palette)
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
    font   = { title = 19, body = 14, small = 12, num = 14 },
}

-- Alternative Theme Token Sets
ForeverAlts.THEME_TOKENS = {
    ["DEFAULT"] = ForeverAlts.TOKENS,
    ["OBSIDIAN"] = {
        bg     = "0E0D0B",
        panel  = "14110D",
        raised = "1E1A14",
        line   = "4A3B22",
        text   = "EFECE6",
        muted  = "A09686",
        brand  = "F0C040",
        warn   = "F5B041",
        fill   = "C79B3B",
        info   = "64C8F5",
        ready  = "4AD165",
        danger = "E55B5B",
        highlight = "FFD100",
        radius = { row = 4, card = 6, window = 8 },
        space  = { 6, 10, 14, 18 },
        rowH   = 62,
        minClick = 28,
        font   = { title = 19, body = 15, small = 12, num = 14 },
    },
    ["BLIZZARD"] = {
        bg     = "0B0E14",
        panel  = "131722",
        raised = "1B2130",
        line   = "2A3347",
        text   = "FFFFFF",
        muted  = "B0B8C8",
        brand  = "FFD100",
        warn   = "FFB033",
        fill   = "33D9FF",
        info   = "33D9FF",
        ready  = "33FF66",
        danger = "FF4444",
        radius = { row = 6, card = 10, window = 12 },
        space  = { 4, 8, 12, 16 },
        rowH   = 52,
        minClick = 28,
        font   = { title = 19, body = 14, small = 12, num = 14 },
    },
    ["DARK"] = {
        bg     = "0F131A",
        panel  = "171C26",
        raised = "232B3A",
        line   = "2B3445",
        text   = "F3F5F8",
        muted  = "9AA6B8",
        brand  = "E8B64A",
        warn   = "F2B84B",
        fill   = "4CC2D6",
        info   = "7FDBEA",
        ready  = "33FF66",
        danger = "FF4444",
        radius = { row = 6, card = 10, window = 12 },
        space  = { 4, 8, 12, 16 },
        rowH   = 52,
        minClick = 28,
        font   = { title = 19, body = 14, small = 12, num = 14 },
    },
    ["AMBER"] = {
        bg     = "100E08",
        panel  = "19150C",
        raised = "282114",
        line   = "42361F",
        text   = "F4EAD2",
        muted  = "A9A08C",
        brand  = "F2C94C",
        warn   = "FFB547",
        fill   = "F2C94C",
        info   = "57D6E8",
        radius = { row = 6, card = 10, window = 12 },
        space  = { 4, 8, 12, 16 },
        rowH   = 52,
        minClick = 28,
        font   = { title = 19, body = 14, small = 12, num = 14 },
    },
    ["LIGHT"] = {
        bg     = "F4F6F9",
        panel  = "FFFFFF",
        raised = "E5E9F0",
        line   = "D1D7E0",
        text   = "1A202C",
        muted  = "718096",
        brand  = "D97706",
        warn   = "DD6B20",
        fill   = "0284C7",
        info   = "0284C7",
        radius = { row = 6, card = 10, window = 12 },
        space  = { 4, 8, 12, 16 },
        rowH   = 52,
        minClick = 28,
        font   = { title = 19, body = 14, small = 12, num = 14 },
    },
    ["MONO"] = {
        bg     = "0A0A0A",
        panel  = "141414",
        raised = "222222",
        line   = "383838",
        text   = "F0F0F0",
        muted  = "888888",
        brand  = "CCCCCC",
        warn   = "FFAA00",
        fill   = "AAAAAA",
        info   = "CCCCCC",
        radius = { row = 6, card = 10, window = 12 },
        space  = { 4, 8, 12, 16 },
        rowH   = 52,
        minClick = 28,
        font   = { title = 19, body = 14, small = 12, num = 14 },
    },
    ["COLORBLIND"] = {
        bg     = "080F1D",
        panel  = "0E1B33",
        raised = "172B52",
        line   = "25437E",
        text   = "E6F2FF",
        muted  = "7AA3CC",
        brand  = "FFD933",
        warn   = "F27333",
        fill   = "59BFFF",
        info   = "FFD933",
        ready  = "59BFFF",
        danger = "F472B6",
        radius = { row = 6, card = 10, window = 12 },
        space  = { 4, 8, 12, 16 },
        rowH   = 52,
        minClick = 28,
        font   = { title = 19, body = 14, small = 12, num = 14 },
    },
    ["SYNTHWAVE"] = {
        bg     = "0F0514",
        panel  = "1A0A24",
        raised = "2B103C",
        line   = "441A5E",
        text   = "FFE6F2",
        muted  = "B36B9E",
        brand  = "FF3399",
        warn   = "FFB86C",
        fill   = "33F2FF",
        info   = "33F2FF",
        radius = { row = 6, card = 10, window = 12 },
        space  = { 4, 8, 12, 16 },
        rowH   = 52,
        minClick = 28,
        font   = { title = 19, body = 14, small = 12, num = 14 },
    },
    ["DRACULA"] = {
        bg     = "14151F",
        panel  = "1E1F2E",
        raised = "282A36",
        line   = "44475A",
        text   = "F8F8F2",
        muted  = "6272A4",
        brand  = "BD93F9",
        warn   = "FFB86C",
        fill   = "50FA7B",
        info   = "8BE9FD",
        radius = { row = 6, card = 10, window = 12 },
        space  = { 4, 8, 12, 16 },
        rowH   = 52,
        minClick = 28,
        font   = { title = 19, body = 14, small = 12, num = 14 },
    },
}
ForeverAlts.THEME_TOKENS["DEF"] = ForeverAlts.THEME_TOKENS["DEFAULT"]
ForeverAlts.THEME_TOKENS["WOW"] = ForeverAlts.THEME_TOKENS["BLIZZARD"]

function ForeverAlts:GetTokens()
    local db = ForeverAltsDB or CLIAltsDB
    local themeKey = (db and db.settings and db.settings.theme) or "DEFAULT"
    return self.THEME_TOKENS[themeKey] or self.THEME_TOKENS["DEFAULT"] or self.TOKENS
end

function ForeverAlts:Hex(token, alpha)
    if type(token) == "table" then
        if token.r and token.g and token.b then
            return token.r, token.g, token.b, alpha or token.a or 1
        elseif token[1] and token[2] and token[3] then
            return token[1], token[2], token[3], alpha or token[4] or 1
        end
    end
    local hexStr = token
    if type(token) == "string" then
        local activeTokens = (self.GetTokens and self:GetTokens()) or self.TOKENS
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
        local r, g, b, a = self:Hex(bgTok, bgAlpha)
        frame:SetBackdropColor(r, g, b, a)
    end
    if frame.SetBackdropBorderColor then
        local r, g, b, a = self:Hex(brTok, brAlpha)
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
