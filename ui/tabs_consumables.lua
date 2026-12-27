-- ============================================================================
-- ForeverAlts: Phase 5 Bags & Consumables v3 Helpers
-- File: ui/tabs_consumables.lua
-- Provides (behind settings.bagsConsV3, default OFF):
--   1. Level-aware bag upgrade thresholds (GetBagUpgradeThresholdForChar,
--      CharHasSmallBagV3) so low-level & Bank alts don't trigger fatigue.
--   2. Consumable family minimum level checks (GetConsumableFamilyMinLevel,
--      IsConsumableLevelLocked) to replace nonsense shortages on low alts.
--   3. 4-state non-red Targets palette (GetPotionStatusStyleV3).
--   4. Shared waiting banner detector (ComputeSharedWaitingBanner).
--   5. Consolidated Consumables Options popover menu (Plan/Kit/Bank/Optimize).
-- Zero OnUpdate, zero event registrations, full frame pooling, combat-safe.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

-- ----------------------------------------------------------------------------
-- 1. Level-Aware Bag Thresholds (Bags & Bank Tab 10)
-- ----------------------------------------------------------------------------
function ForeverAlts:GetBagUpgradeThresholdForChar(char)
    if not char then return 0 end
    if char.tier == "BANK" then return 0 end
    local lvl = tonumber(char.level) or 1
    if lvl <= 9 then
        return 0 -- Lv 1-9: flag empty slots only
    elseif lvl <= 29 then
        return 10 -- Lv 10-29: flag <10 slot bags
    elseif lvl <= 49 then
        return 12 -- Lv 30-49: flag <12 slot bags
    end
    return 14 -- Lv 50+: flag <14 slot bags
end

function ForeverAlts:CharHasSmallBagV3(char, summary)
    local thresh = self:GetBagUpgradeThresholdForChar(char)
    if thresh <= 0 then return false end
    if summary and summary.carriedSlots then
        for _, slot in ipairs(summary.carriedSlots) do
            if slot and not slot.isBase and not slot.locked then
                local sz = tonumber(slot.size) or 0
                if sz > 0 and sz < thresh then
                    return true
                end
            end
        end
        return false
    end
    local smallest = summary and tonumber(summary.smallestBag)
    return (smallest ~= nil and smallest > 0 and smallest < thresh)
end

-- ----------------------------------------------------------------------------
-- 2. Consumable Family Min-Level & Level-Lock Check
-- ----------------------------------------------------------------------------
function ForeverAlts:GetConsumableFamilyMinLevel(fam)
    if not fam or type(fam.ranks) ~= "table" or #fam.ranks == 0 then
        return 1
    end
    local minReq = nil
    for _, r in ipairs(fam.ranks) do
        local req = tonumber(r and r.req) or 1
        if minReq == nil or req < minReq then
            minReq = req
        end
    end
    return minReq or 1
end

function ForeverAlts:IsConsumableLevelLocked(char, fam)
    if not char or not fam then return false end
    local minReq = self:GetConsumableFamilyMinLevel(fam)
    if minReq <= 1 then return false end
    local lvl = tonumber(char.level) or 1
    return lvl < minReq
end

-- ----------------------------------------------------------------------------
-- 3. 4-State Non-Red Targets Style (Stocked / Incoming / Low-Wait / N/A)
-- ----------------------------------------------------------------------------
function ForeverAlts:GetPotionStatusStyleV3(status, levelLocked)
    if levelLocked or status == "na" or status == "paused" then
        local mr, mg, mb = self:Hex("muted")
        local pr, pg, pb = self:Hex("panel")
        local lr, lg, lb = self:Hex("line")
        return lr, lg, lb, 0.45, pr, pg, pb, 0.50, mr, mg, mb
    end
    if status == "ok" or status == "sender-surplus" or status == "sender-exact" then
        local rr, rg, rb = self:Hex("ready")
        return rr, rg, rb, 0.85, rr * 0.14, rg * 0.22, rb * 0.16, 0.65, rr, rg, rb
    end
    if status == "queued" or status == "partial" then
        local ir, ig, ib = self:Hex("info")
        return ir, ig, ib, 0.85, ir * 0.12, ig * 0.20, ib * 0.28, 0.65, ir, ig, ib
    end
    -- Waiting / low / sender-low -> amber (warn), NEVER red!
    local wr, wg, wb = self:Hex("warn")
    return wr, wg, wb, 0.68, wr * 0.18, wg * 0.13, wb * 0.06, 0.52, wr, wg, wb
end

-- ----------------------------------------------------------------------------
-- 4. Shared Waiting Banner Detector (Consumables Actions View)
-- ----------------------------------------------------------------------------
function ForeverAlts:ComputeSharedWaitingBanner(actModel)
    if not actModel or type(actModel.rows) ~= "table" then
        return { shared = false }
    end
    local waitingCount = 0
    local commonReason = nil
    for _, rd in ipairs(actModel.rows) do
        local hasWaiting = (rd.waiting and #rd.waiting > 0)
        local hasIncoming = (rd.incoming and #rd.incoming > 0)
        if hasWaiting and not hasIncoming then
            local r = tostring(rd.waiting[1].cause or "")
            waitingCount = waitingCount + 1
            if commonReason == nil then
                commonReason = r
            elseif commonReason ~= r then
                return { shared = false }
            end
        end
    end
    if waitingCount >= 2 and commonReason and commonReason ~= "" then
        return { shared = true, reason = commonReason, count = waitingCount }
    end
    return { shared = false }
end

-- ----------------------------------------------------------------------------
-- 5. Consolidated Consumables Options Popover (Plan / Kit / Bank / Optimize)
-- ----------------------------------------------------------------------------
local optionsMenu = nil

function ForeverAlts:GetConsumablesOptionsMenu()
    return optionsMenu
end

function ForeverAlts:HideConsumablesOptionsMenu()
    if optionsMenu and optionsMenu.Hide then
        optionsMenu:Hide()
    end
end

local function RunHiddenButtonClick(btn)
    if btn and btn.GetScript then
        local fn = btn:GetScript("OnClick")
        if fn then fn(btn) end
    end
end

local function BuildConsumablesOptionsMenu()
    local rk = ForeverAlts.RoutingKit
    if not rk then return nil end

    local pop = CreateFrame("Frame", "ForeverAltsConsumablesOptionsMenu", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    pop:SetSize(300, 236)
    pop:SetFrameStrata("FULLSCREEN_DIALOG")
    if pop.SetToplevel then pop:SetToplevel(true) end
    pop:EnableMouse(true)
    pop:Hide()

    local title = pop:CreateFontString(nil, "OVERLAY")
    rk.ApplyFont(title, 14, "")
    title:SetPoint("TOPLEFT", pop, "TOPLEFT", 14, -12)
    title:SetText("Consumables Options")
    pop.title = title

    local closeBtn = rk.Button(pop, "Close", 64, 28, function()
        ForeverAlts:HideConsumablesOptionsMenu()
    end, "ghost")
    closeBtn:SetPoint("TOPRIGHT", pop, "TOPRIGHT", -10, -10)
    closeBtn:SetTooltip("Close", "Close options menu (Esc).", nil)
    pop.closeBtn = closeBtn

    local specs = {
        { key = "planAs",   title = "Plan as sender",    sub = "Cycle what-if sender preview" },
        { key = "kit",      title = "Kit size preset",   sub = "Cycle Light / Standard / Heavy" },
        { key = "bank",     title = "Bank Alt",          sub = "Cycle or clear liquidation Bank Alt" },
        { key = "optimize", title = "Optimize by class", sub = "Reset category defaults by class" },
    }
    pop.rows = {}
    for i, sp in ipairs(specs) do
        local row = rk.Row(pop, nil, { height = 42 })
        row:SetPoint("TOPLEFT", pop, "TOPLEFT", 12, -48 - ((i - 1) * 45))
        row:SetPoint("TOPRIGHT", pop, "TOPRIGHT", -12, -48 - ((i - 1) * 45))
        row.optKey = sp.key
        row:SetContent(sp.title, sp.sub, "")
        row:SetTooltip(sp.title, sp.sub, "Click to cycle or apply.")
        row:SetHandler(function()
            local mf = ForeverAlts:GetMainFrame()
            local pp = mf and mf.potionsPanel
            if not pp then return end
            if sp.key == "planAs" then
                RunHiddenButtonClick(pp.btnPlanAs)
            elseif sp.key == "kit" then
                RunHiddenButtonClick(pp.btnKitPreset)
            elseif sp.key == "bank" then
                RunHiddenButtonClick(pp.btnBankAlt)
            elseif sp.key == "optimize" then
                RunHiddenButtonClick(pp.btnOptimize)
                ForeverAlts:HideConsumablesOptionsMenu()
                return
            end
            -- Refresh labels live while menu stays open
            ForeverAlts:OpenConsumablesOptionsMenu(pop._anchor)
        end)
        pop.rows[i] = row
    end

    optionsMenu = pop
    return pop
end

function ForeverAlts:OpenConsumablesOptionsMenu(anchor)
    if InCombatLockdown and InCombatLockdown() then
        self:Print("Cannot open Consumables Options while in combat.")
        return false
    end
    local pop = optionsMenu or BuildConsumablesOptionsMenu()
    if not pop then return false end
    pop._anchor = anchor

    if self.ApplyTemplate then
        self:ApplyTemplate(pop, "window", { bgAlpha = 0.99 })
    end
    local tr, tg, tb = self:Hex("text")
    if pop.title then pop.title:SetTextColor(tr, tg, tb) end

    local mf = self:GetMainFrame()
    local pp = mf and mf.potionsPanel
    local vals = {
        planAs   = (pp and pp.btnPlanAs and pp.btnPlanAs.label and pp.btnPlanAs.label:GetText()) or "You",
        kit      = (pp and pp.btnKitPreset and pp.btnKitPreset.label and pp.btnKitPreset.label:GetText()) or "Standard",
        bank     = (pp and pp.btnBankAlt and pp.btnBankAlt.label and pp.btnBankAlt.label:GetText()) or "None",
        optimize = "Reset",
    }
    for _, row in ipairs(pop.rows or {}) do
        row.rightText:SetText(tostring(vals[row.optKey] or ""):gsub("^Plan:%s*", ""):gsub("^Kit:%s*", ""):gsub("^Bank:%s*", ""))
        row:ApplyStyle()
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
