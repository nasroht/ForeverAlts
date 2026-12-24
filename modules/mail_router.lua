-- ============================================================================
-- ForeverAlts: Inter-Alt Mail Router, Recipes, Scrolls, Ignore & Top-Up
-- File: modules/mail_router.lua
-- Extracted from data.lua (Phase 3 Seam 3c).
-- Invariant: IsTrackedConsumable / IsTrackedPotion guard in
-- GetMaterialDestination stays UNCONDITIONAL.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

-- WoW Forever Mage Comprehension Scrolls (Tier 1 - Tier 4)
local MAGE_SCROLL_IDS = {
    -- Tier 1
    [215257] = true, -- Scroll of Comprehension
    [275067] = true, -- Scroll of Imbue Chillknife
    [274947] = true, -- Scroll of Imbue Lesser Flame
    [213564] = true, -- Scroll of Minor Evocation
    [275069] = true, -- Scroll of Rat Familiar
    -- Tier 2
    [217495] = true, -- Scroll of Cryoblast
    [277484] = true, -- Scroll of Confuse Beast
    [277483] = true, -- Scroll of Frog Familiar
    [277487] = true, -- Scroll of Imbue Baleflame
    [277485] = true, -- Scroll of Imbue Frost
    [277488] = true, -- Scroll of Imbue Iceknife
    [277489] = true, -- Scroll of Imbue Spark
    [277486] = true, -- Scroll of Imbue Striking
    [277490] = true, -- Scroll of the Saber
    -- Tier 3
    [277493] = true, -- Scroll of Cat Familiar
    [277496] = true, -- Scroll of Imbue Balefrost
    [277494] = true, -- Scroll of Imbue Accuracy
    [277497] = true, -- Scroll of Imbue Flame
    [277498] = true, -- Scroll of Imbue Manablade
    [277495] = true, -- Scroll of Imbue Quickening
    [277492] = true, -- Scroll of Khadgar's Unlocking
    [277491] = true, -- Scroll of Rebuke Elemental
    [217496] = true, -- Scroll of the Blade
    -- Tier 4
    [277504] = true, -- Scroll of Wit
    [277499] = true, -- Scroll of Greater Cryoblast
    [277500] = true, -- Scroll of Imbue Greater Flame
    [277501] = true, -- Scroll of Imbue Greater Frost
    [277502] = true, -- Scroll of Imbue Precision
}

local MAGE_SCROLL_NAMES = {
    ["scroll of comprehension"] = true,
    ["scroll of imbue chillknife"] = true,
    ["scroll of imbue lesser flame"] = true,
    ["scroll of minor evocation"] = true,
    ["scroll of rat familiar"] = true,
    ["scroll of cryoblast"] = true,
    ["scroll of confuse beast"] = true,
    ["scroll of frog familiar"] = true,
    ["scroll of imbue baleflame"] = true,
    ["scroll of imbue frost"] = true,
    ["scroll of imbue iceknife"] = true,
    ["scroll of imbue spark"] = true,
    ["scroll of imbue striking"] = true,
    ["scroll of the saber"] = true,
    ["scroll of cat familiar"] = true,
    ["scroll of imbue balefrost"] = true,
    ["scroll of imbue accuracy"] = true,
    ["scroll of imbue flame"] = true,
    ["scroll of imbue manablade"] = true,
    ["scroll of imbue quickening"] = true,
    ["scroll of khadgar's unlocking"] = true,
    ["scroll of khadgar’s unlocking"] = true,
    ["scroll of rebuke elemental"] = true,
    ["scroll of the blade"] = true,
    ["scroll of wit"] = true,
    ["scroll of greater cryoblast"] = true,
    ["scroll of imbue greater flame"] = true,
    ["scroll of imbue greater frost"] = true,
    ["scroll of imbue lesser frost"] = true,
    ["scroll of imbue precision"] = true,
    ["scroll of imbue spellbreak"] = true,
    ["scroll of liminal passage"] = true,
}

function ForeverAlts:IsMageScroll(itemID, itemName)
    local numID = tonumber(itemID)
    if numID and MAGE_SCROLL_IDS[numID] then
        return true
    end
    if type(itemName) == "string" and itemName ~= "" then
        local lower = itemName:lower():match("^%s*(.-)%s*$")
        if lower and (MAGE_SCROLL_NAMES[lower] or lower:match("^scroll:%s*%S+")) then
            return true
        end
    end
    return false
end

function ForeverAlts:FindMageScrollReceiver()
    if not (ForeverAltsDB and ForeverAltsDB.characters) then return nil end
    for _, c in pairs(ForeverAltsDB.characters) do
        if c.routeMageScrolls == true and self:IsMailCandidate(c) then
            return c
        end
    end
    return nil
end

function ForeverAlts:ToggleCharacterMageScrolls(charOrName)
    local char = self:ResolveCharacter(charOrName)
    if not char then
        self:Print("Character not found. Usage: |cff00ff66/fa scrolls <name>|r")
        return false
    end

    local enable = (char.routeMageScrolls ~= true)
    if enable and ForeverAltsDB and ForeverAltsDB.characters then
        for _, other in pairs(ForeverAltsDB.characters) do
            if other ~= char then
                other.routeMageScrolls = nil
            end
        end
    end
    char.routeMageScrolls = enable

    local name = char.fullName or char.name
    local stateStr = enable
        and "|cff3fc7ebENABLED (Designated sole receiver for Mage Comprehension Scrolls)|r"
        or "|cffff4444DISABLED (Mage Comprehension Scrolls kept in bags)|r"
    self:Print(string.format("|cff57d6e8[Mail Router]|r Mage Scroll routing for |cffffffff%s|r is now %s.", name, stateStr))
    if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
    if self.RequestRender then self:RequestRender() end
    return char.routeMageScrolls
end

function ForeverAlts:FindBestCrafterForTrade(targetProfession, preferredRole, streamKey)
    local chars = self:GetCharactersList("level", false)
    local bestChar = nil
    local bestScore = -1
    local skipMaxed = (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.skipMaxedCrafters == true)

    local isCooking = (targetProfession == "Cooking" or preferredRole == "Cook")
    local isFirstAid = (targetProfession == "First Aid" or preferredRole == "First Aid")

    for _, c in ipairs(chars) do
        -- Check mail candidate (not current player, same faction)
        if self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) then
            local matches = false
            local profRank = 0
            local isOverride = false
            local srole = (c.supply_role or ""):lower()

            if isCooking then
                -- Secondary profession Cooking: ONLY route if alt has routeCooking enabled or an explicit cook/meat/fish role
                if c.routeCooking == true then
                    matches = true
                    isOverride = true
                    profRank = 150
                elseif type(c.mailStreams) ~= "table" and srole ~= "" and (srole:find("cook", 1, true) or srole:find("meat", 1, true) or srole:find("fish", 1, true)) then
                    matches = true
                    isOverride = true
                    profRank = 150
                end
            elseif isFirstAid then
                -- Secondary profession First Aid: ONLY route if alt has routeFirstAid enabled or an explicit first aid/bandage role
                if c.routeFirstAid == true then
                    matches = true
                    isOverride = true
                    profRank = 150
                elseif type(c.mailStreams) ~= "table" and srole ~= "" and (srole:find("first aid", 1, true) or srole:find("bandage", 1, true)) then
                    matches = true
                    isOverride = true
                    profRank = 150
                end
            else
                -- Explicit checkbox/override match first (whole-word for legacy supply_role via HasExplicitMailStream)
                if streamKey and type(c.mailStreams) == "table" then
                    if c.mailStreams[streamKey] == true then
                        matches = true
                        isOverride = true
                        profRank = 150
                    end
                elseif streamKey and srole ~= "" then
                    if self:HasExplicitMailStream(c, streamKey) then
                        matches = true
                        isOverride = true
                        profRank = 150
                    end
                elseif preferredRole and srole ~= "" then
                    local pLower = preferredRole:lower()
                    if srole:find(pLower, 1, true) then
                        matches = true
                        isOverride = true
                        profRank = 150
                    elseif pLower:find("tailor", 1, true) and (srole:find("cloth", 1, true) or srole:find("tailor", 1, true)) then
                        matches = true
                        isOverride = true
                        profRank = 150
                    elseif pLower:find("alch", 1, true) and (srole:find("herb", 1, true) or srole:find("alch", 1, true)) then
                        matches = true
                        isOverride = true
                        profRank = 150
                    elseif (pLower:find("miner", 1, true) or pLower:find("smith", 1, true) or pLower:find("eng", 1, true)) and (srole:find("ore", 1, true) or srole:find("miner", 1, true) or srole:find("stone", 1, true) or srole:find("smith", 1, true) or srole:find("bs", 1, true)) then
                        matches = true
                        isOverride = true
                        profRank = 150
                    elseif (pLower:find("skin", 1, true) or pLower:find("leather", 1, true)) and (srole:find("leather", 1, true) or srole:find("skin", 1, true) or srole:find("lw", 1, true)) then
                        matches = true
                        isOverride = true
                        profRank = 150
                    elseif pLower:find("de", 1, true) and (srole:find("de", 1, true) or srole:find("ench", 1, true) or srole:find("disenchant", 1, true)) then
                        matches = true
                        isOverride = true
                        profRank = 150
                    end
                end

                -- Auto-detect from primary professions (skipped if maxed 300 and skipMaxedCrafters enabled)
                if not matches and c.professions and c.professions.primary then
                    for _, p in ipairs(c.professions.primary) do
                        if self:ProfessionsMatch(targetProfession, p.name) then
                            profRank = tonumber(p.rank) or 0
                            if not (skipMaxed and profRank >= 300) then
                                matches = true
                            end
                            break
                        end
                    end
                end
            end

            if matches then
                local overrideScore = (type(c.mailStreams) == "table" and isOverride) and 3000 or (isOverride and 2000 or 0)
                local tierScore = (c.tier == "CORE" and 1000) or (c.tier == "RESERVE" and 500) or 100
                local skillNeedScore = math.max(0, 300 - profRank)
                local score = overrideScore + tierScore + skillNeedScore
                if score > bestScore then
                    bestScore = score
                    bestChar = c
                end
            end
        end
    end
    return bestChar
end

function ForeverAlts:FindBankMule()
    local chars = self:GetCharactersList("level", false)
    local bestMule = nil
    local bestScore = -1
    for _, c in ipairs(chars) do
        -- Never route mail to current player or cross-faction / cross-realm / excluded candidates
        if self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) then
            local score = -1
            if type(c.mailStreams) == "table" and c.mailStreams.bank_overflow == true then
                score = 3000 + ((c.tier == "BANK") and 200 or 100)
            elseif type(c.mailStreams) ~= "table" then
                local srole = (c.supply_role or ""):lower()
                if c.tier == "BANK" then
                    score = 2000
                elseif srole:find("bank", 1, true) or srole:find("mule", 1, true) or srole:find("storage", 1, true) then
                    score = 1000
                end
            end
            if score > bestScore then
                bestScore = score
                bestMule = c
            end
        end
    end
    return bestMule
end

function ForeverAlts:ScanRecipeTooltip(itemID, itemLink, bagID, slot)
    if self._isScanningRecipe then
        return false, nil, nil
    end
    self._isScanningRecipe = true
    local isKnown = false
    local reqProfession = nil
    local reqSkill = nil

    -- 1. Modern C_TooltipInfo API (Retail / Shadowlands+)
    if C_TooltipInfo then
        pcall(function()
            local data = nil
            if bagID and slot and C_TooltipInfo.GetBagItem then
                data = C_TooltipInfo.GetBagItem(bagID, slot)
            elseif itemID and C_TooltipInfo.GetItemByID then
                data = C_TooltipInfo.GetItemByID(itemID)
            elseif itemLink and C_TooltipInfo.GetHyperlink then
                data = C_TooltipInfo.GetHyperlink(itemLink)
            end

            if data and data.lines then
                for _, line in ipairs(data.lines) do
                    local t = (line.leftText or ""):lower()
                    if t:find("already known", 1, true) or t:find("bereits bekannt", 1, true) or t:find("déjà connu", 1, true) then
                        isKnown = true
                    end
                    local rawText = line.leftText or ""
                    local pName, pRank = rawText:match("Requires%s+([%a%s]+)%s*%((%d+)%)")
                    if not pName then
                        pName, pRank = rawText:match("Benötigt%s+([%aäöüÄÖÜß%s]+)%s*%((%d+)%)")
                    end
                    if not pName then
                        pName, pRank = rawText:match("Requiert%s+([%aàâäéèêëîïôöùûüç%s]+)%s*%((%d+)%)")
                    end
                    if pName and pRank then
                        reqProfession = pName:match("^%s*(.-)%s*$")
                        reqSkill = tonumber(pRank)
                    end
                end
            end
        end)
    end

    -- 2. Classic GameTooltipTemplate scanning (Vanilla 1.12, Classic Era 1.14/1.15, WoW Forever)
    if not reqProfession or not isKnown then
        pcall(function()
            local tip = self:GetScanTooltip()
            if tip and tip.ClearLines then
                tip:ClearLines()
                local loaded = false
                if bagID and slot and tip.SetBagItem then
                    tip:SetBagItem(bagID, slot)
                    loaded = true
                elseif itemID and tip.SetItemByID then
                    tip:SetItemByID(itemID)
                    loaded = true
                elseif itemLink and tip.SetHyperlink then
                    tip:SetHyperlink(itemLink)
                    loaded = true
                end

                if loaded and tip.NumLines then
                    local numLines = tip:NumLines() or 0
                    for i = 1, numLines do
                        local fs = _G["CLIAltsScanTipTextLeft" .. i]
                        if fs and fs.GetText then
                            local text = fs:GetText() or ""
                            local tLower = text:lower()
                            if tLower:find("already known", 1, true) or tLower:find("bereits bekannt", 1, true) or tLower:find("déjà connu", 1, true) then
                                isKnown = true
                            end
                            local pName, pRank = text:match("Requires%s+([%a%s]+)%s*%((%d+)%)")
                            if not pName then
                                pName, pRank = text:match("Benötigt%s+([%aäöüÄÖÜß%s]+)%s*%((%d+)%)")
                            end
                            if not pName then
                                pName, pRank = text:match("Requiert%s+([%aàâäéèêëîïôöùûüç%s]+)%s*%((%d+)%)")
                            end
                            if pName and pRank then
                                reqProfession = pName:match("^%s*(.-)%s*$")
                                reqSkill = tonumber(pRank)
                            end
                        end
                    end
                end
            end
        end)
    end

    local canonicalProf = nil
    if reqProfession then
        local pLower = reqProfession:lower()
        if pLower:find("tailor", 1, true) or pLower:find("schneider", 1, true) or pLower:find("coutur", 1, true) then
            canonicalProf = "Tailoring"
        elseif pLower:find("leather", 1, true) or pLower:find("leder", 1, true) or pLower:find("cuir", 1, true) then
            canonicalProf = "Leatherworking"
        elseif pLower:find("alch", 1, true) then
            canonicalProf = "Alchemy"
        elseif pLower:find("smith", 1, true) or pLower:find("schmied", 1, true) or pLower:find("forge", 1, true) then
            canonicalProf = "Blacksmithing"
        elseif pLower:find("engin", 1, true) or pLower:find("ingén", 1, true) or pLower:find("ingen", 1, true) then
            canonicalProf = "Engineering"
        elseif pLower:find("cook", 1, true) or pLower:find("koch", 1, true) or pLower:find("cuis", 1, true) then
            canonicalProf = "Cooking"
        elseif pLower:find("first aid", 1, true) or pLower:find("erste hilfe", 1, true) or pLower:find("secour", 1, true) then
            canonicalProf = "First Aid"
        elseif pLower:find("enchant", 1, true) or pLower:find("verzaub", 1, true) then
            canonicalProf = "Enchanting"
        elseif pLower:find("jewel", 1, true) or pLower:find("juwel", 1, true) or pLower:find("joail", 1, true) then
            canonicalProf = "Jewelcrafting"
        elseif pLower:find("inscript", 1, true) or pLower:find("schrift", 1, true) or pLower:find("callig", 1, true) then
            canonicalProf = "Inscription"
        end
    end

    self._isScanningRecipe = false
    return isKnown, (canonicalProf or reqProfession), reqSkill
end

function ForeverAlts:GetRecipeCraftName(itemName)
    if not itemName or type(itemName) ~= "string" then return nil end
    local clean = itemName:match("^[Pp]attern:%s*(.+)$")
        or itemName:match("^[Rr]ecipe:%s*(.+)$")
        or itemName:match("^[Pp]lans:%s*(.+)$")
        or itemName:match("^[Ss]chematic:%s*(.+)$")
        or itemName:match("^[Ff]ormula:%s*(.+)$")
        or itemName:match("^[Mm]anual:%s*(.+)$")
        or itemName:match("^[Dd]esign:%s*(.+)$")
        or itemName:match("^[Tt]echnique:%s*(.+)$")
        or itemName:match("^[Gg]uide:%s*(.+)$")
        or itemName:match("^[Mm]uster:%s*(.+)$")
        or itemName:match("^[Pp]läne:%s*(.+)$")
        or itemName:match("^[Bb]auplan:%s*(.+)$")
        or itemName:match("^[Aa]nleitung:%s*(.+)$")
        or itemName:match("^[Pp]atron%s*:%s*(.+)$")
        or itemName:match("^[Rr]ecette%s*:%s*(.+)$")
    return clean or itemName
end

function ForeverAlts:GetRecipeProfessionAndRole(itemID, itemSubClassID, itemName, itemSubTypeStr, itemLink, bagID, slot)
    local targetProfession = nil
    local preferredRole = nil
    local subID = tonumber(itemSubClassID)

    if subID == 1 then
        targetProfession = "Leatherworking"
        preferredRole = "LW"
    elseif subID == 2 then
        targetProfession = "Tailoring"
        preferredRole = "Tailor"
    elseif subID == 3 then
        targetProfession = "Engineering"
        preferredRole = "Eng"
    elseif subID == 4 then
        targetProfession = "Blacksmithing"
        preferredRole = "Smith"
    elseif subID == 5 then
        targetProfession = "Cooking"
        preferredRole = "Cook"
    elseif subID == 6 then
        targetProfession = "Alchemy"
        preferredRole = "Alch"
    elseif subID == 7 then
        targetProfession = "First Aid"
        preferredRole = "First Aid"
    elseif subID == 8 then
        targetProfession = "Enchanting"
        preferredRole = "DE"
    elseif subID == 9 then
        targetProfession = "Fishing"
        preferredRole = "Fish"
    elseif subID == 10 then
        targetProfession = "Jewelcrafting"
        preferredRole = "JC"
    elseif subID == 11 then
        targetProfession = "Inscription"
        preferredRole = "Scribe"
    end

    if not targetProfession and itemSubTypeStr and type(itemSubTypeStr) == "string" then
        local sLower = itemSubTypeStr:lower()
        if sLower:find("tailor", 1, true) or sLower:find("schneider", 1, true) or sLower:find("coutur", 1, true) then
            targetProfession = "Tailoring"
            preferredRole = "Tailor"
        elseif sLower:find("leather", 1, true) or sLower:find("leder", 1, true) or sLower:find("cuir", 1, true) then
            targetProfession = "Leatherworking"
            preferredRole = "LW"
        elseif sLower:find("alch", 1, true) then
            targetProfession = "Alchemy"
            preferredRole = "Alch"
        elseif sLower:find("smith", 1, true) or sLower:find("schmied", 1, true) or sLower:find("forge", 1, true) then
            targetProfession = "Blacksmithing"
            preferredRole = "Smith"
        elseif sLower:find("engin", 1, true) or sLower:find("ingén", 1, true) or sLower:find("ingen", 1, true) then
            targetProfession = "Engineering"
            preferredRole = "Eng"
        elseif sLower:find("cook", 1, true) or sLower:find("koch", 1, true) or sLower:find("cuis", 1, true) then
            targetProfession = "Cooking"
            preferredRole = "Cook"
        elseif sLower:find("first aid", 1, true) or sLower:find("erste hilfe", 1, true) or sLower:find("secour", 1, true) then
            targetProfession = "First Aid"
            preferredRole = "First Aid"
        elseif sLower:find("enchant", 1, true) or sLower:find("verzaub", 1, true) then
            targetProfession = "Enchanting"
            preferredRole = "DE"
        elseif sLower:find("jewel", 1, true) or sLower:find("juwel", 1, true) or sLower:find("joail", 1, true) then
            targetProfession = "Jewelcrafting"
            preferredRole = "JC"
        elseif sLower:find("inscript", 1, true) or sLower:find("schrift", 1, true) or sLower:find("callig", 1, true) then
            targetProfession = "Inscription"
            preferredRole = "Scribe"
        end
    end

    if not targetProfession and (itemID or itemLink or (bagID and slot)) then
        local _, reqProf = self:ScanRecipeTooltip(itemID, itemLink, bagID, slot)
        if reqProf then
            targetProfession = reqProf
            if reqProf == "Tailoring" then preferredRole = "Tailor"
            elseif reqProf == "Leatherworking" then preferredRole = "LW"
            elseif reqProf == "Alchemy" then preferredRole = "Alch"
            elseif reqProf == "Blacksmithing" then preferredRole = "Smith"
            elseif reqProf == "Engineering" then preferredRole = "Eng"
            elseif reqProf == "Cooking" then preferredRole = "Cook"
            elseif reqProf == "First Aid" then preferredRole = "First Aid"
            elseif reqProf == "Enchanting" then preferredRole = "DE"
            elseif reqProf == "Jewelcrafting" then preferredRole = "JC"
            elseif reqProf == "Inscription" then preferredRole = "Scribe"
            end
        end
    end

    if not targetProfession and itemName then
        local lower = itemName:lower()
        if lower:find("^plans:") or lower:find("blacksmith") or lower:find("^pläne:") then
            targetProfession = "Blacksmithing"
            preferredRole = "Smith"
        elseif lower:find("^schematic:") or lower:find("engineer") or lower:find("^bauplan:") then
            targetProfession = "Engineering"
            preferredRole = "Eng"
        elseif lower:find("^formula:") or lower:find("enchant") or lower:find("^formel:") then
            targetProfession = "Enchanting"
            preferredRole = "DE"
        elseif lower:find("^manual:") or lower:find("bandage") or lower:find("first aid") or lower:find("^anleitung:") then
            targetProfession = "First Aid"
            preferredRole = "First Aid"
        elseif lower:find("^pattern:") or lower:find("^muster:") or lower:find("^patron:") then
            if lower:find("leather") or lower:find("hide") or lower:find("scale") or lower:find("armor kit") or lower:find("kodo") or lower:find("murloc") or lower:find("scorpid") or lower:find("turtle") or lower:find("leder") or lower:find("balg") then
                targetProfession = "Leatherworking"
                preferredRole = "LW"
            else
                targetProfession = "Tailoring"
                preferredRole = "Tailor"
            end
        elseif lower:find("^recipe:") or lower:find("^rezept:") or lower:find("^recette:") then
            if lower:find("elixir") or lower:find("potion") or lower:find("flask") or lower:find("transmute") or lower:find("oil") or lower:find("alch") or lower:find("trank") or lower:find("elixier") or lower:find("fläschchen") then
                targetProfession = "Alchemy"
                preferredRole = "Alch"
            elseif lower:find("cloth") or lower:find("silk") or lower:find("linen") or lower:find("wool") or lower:find("tailor") or lower:find("robe") or lower:find("boots") or lower:find("bag") or lower:find("shirt") or lower:find("cloak") or lower:find("tunic") or lower:find("pants") or lower:find("mantle") or lower:find("vest") or lower:find("gloves") or lower:find("schneider") or lower:find("seiden") or lower:find("leinen") or lower:find("wolle") or lower:find("stoff") then
                targetProfession = "Tailoring"
                preferredRole = "Tailor"
            else
                targetProfession = "Cooking"
                preferredRole = "Cook"
            end
        elseif lower:find("^design:") or lower:find("jewel") or lower:find("^vorlage:") then
            targetProfession = "Jewelcrafting"
            preferredRole = "JC"
        elseif lower:find("^technique:") or lower:find("glyph") or lower:find("inscript") or lower:find("^technik:") then
            targetProfession = "Inscription"
            preferredRole = "Scribe"
        end
    end

    return targetProfession, preferredRole
end

function ForeverAlts:ShouldCurrentPlayerLearnRecipe(targetProfession, craftName, itemID, learner, itemLink, bagID, slot)
    local curChar = nil
    if self.curPlayerKey and ForeverAltsDB and ForeverAltsDB.characters then
        curChar = ForeverAltsDB.characters[self.curPlayerKey]
    end
    if not curChar and self.curPlayerFullName and ForeverAltsDB and ForeverAltsDB.characters then
        curChar = ForeverAltsDB.characters[self.curPlayerFullName]
    end
    if not curChar and UnitName then
        local pName = UnitName("player")
        if pName and ForeverAltsDB and ForeverAltsDB.characters then
            for _, c in pairs(ForeverAltsDB.characters) do
                if c.name == pName or c.primaryName == pName then
                    curChar = c
                    break
                end
            end
        end
    end

    if not curChar or not curChar.professions or not targetProfession then
        return false
    end

    local curHasProf = false
    local curRank = 0
    local tLower = targetProfession:lower()
    if curChar.professions.primary then
        for _, p in ipairs(curChar.professions.primary) do
            if self:ProfessionsMatch(targetProfession, p.name) then
                curHasProf = true
                curRank = tonumber(p.rank) or 0
                break
            end
        end
    end
    if not curHasProf and curChar.professions.secondary then
        for _, s in ipairs(curChar.professions.secondary) do
            if self:ProfessionsMatch(targetProfession, s.name) then
                curHasProf = true
                curRank = tonumber(s.rank) or 0
                break
            end
        end
    end

    if not curHasProf then
        return false
    end

    if craftName and curChar.knownRecipes and curChar.knownRecipes[craftName] then
        return false
    end

    local isKnownOnTooltip, _, reqSkill = self:ScanRecipeTooltip(itemID, itemLink, bagID, slot)

    if isKnownOnTooltip then
        if craftName and curChar.knownRecipes then
            curChar.knownRecipes[craftName] = true
        end
        return false
    end

    -- If another alt is designated as crafter or has superior skill, route to them instead of hoarding
    if learner then
        local learnerRank = 0
        local learnerHasSupplyRole = false
        local srole = (learner.supply_role or ""):lower()
        if srole:find(tLower, 1, true) or (tLower:find("tailor", 1, true) and (srole:find("cloth", 1, true) or srole:find("tailor", 1, true))) then
            learnerHasSupplyRole = true
        end
        if targetProfession == "Cooking" and learner.routeCooking == true then
            learnerHasSupplyRole = true
        end
        if targetProfession == "First Aid" and learner.routeFirstAid == true then
            learnerHasSupplyRole = true
        end

        if learner.professions and learner.professions.primary then
            for _, p in ipairs(learner.professions.primary) do
                if self:ProfessionsMatch(targetProfession, p.name) then
                    learnerRank = tonumber(p.rank) or 0
                    break
                end
            end
        end
        if learnerRank == 0 and learner.professions and learner.professions.secondary then
            for _, s in ipairs(learner.professions.secondary) do
                if self:ProfessionsMatch(targetProfession, s.name) then
                    learnerRank = tonumber(s.rank) or 0
                    break
                end
            end
        end

        -- If current player cannot learn it right now (skill below recipe requirement),
        -- and the alt can learn it or has higher rank or is designated crafter:
        if reqSkill and curRank < reqSkill then
            if learnerRank > curRank or learnerHasSupplyRole or learnerRank >= reqSkill then
                return false
            end
        end

        -- If alt is explicitly configured with a supply role or opt-in toggle and current player is not:
        local curRole = (curChar.supply_role or ""):lower()
        local curHasSupplyRole = curRole:find(tLower, 1, true) or (tLower:find("tailor", 1, true) and (curRole:find("cloth", 1, true) or curRole:find("tailor", 1, true)))
        if targetProfession == "Cooking" and curChar.routeCooking and not learner.routeCooking then
            curHasSupplyRole = true
        elseif targetProfession == "Cooking" and learner.routeCooking and not curChar.routeCooking then
            return false
        end
        if targetProfession == "First Aid" and curChar.routeFirstAid and not learner.routeFirstAid then
            curHasSupplyRole = true
        elseif targetProfession == "First Aid" and learner.routeFirstAid and not curChar.routeFirstAid then
            return false
        end

        if learnerHasSupplyRole and not curHasSupplyRole then
            return false
        end

        -- If alt has a higher profession rank than current character:
        if learnerRank > curRank then
            return false
        end
        if learnerRank == curRank and not curHasSupplyRole and (learner.tier == "CORE" and curChar.tier ~= "CORE") then
            return false
        end
    end

    return true
end

function ForeverAlts:FindBestRecipeLearner(targetProfession, preferredRole, craftName, itemName, reqSkill)
    local chars = self:GetCharactersList("level", false)
    local bestChar = nil
    local bestScore = -1
    local anyKnownByAlt = false

    for _, c in ipairs(chars) do
        if self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) then
            local hasProf = false
            local profRank = 0
            local hasOverride = false
            local srole = (c.supply_role or ""):lower()

            if targetProfession and c.professions and c.professions.primary then
                for _, p in ipairs(c.professions.primary) do
                    if self:ProfessionsMatch(targetProfession, p.name) then
                        hasProf = true
                        profRank = tonumber(p.rank) or 0
                        break
                    end
                end
            end

            if not hasProf and targetProfession and c.professions and c.professions.secondary then
                for _, s in ipairs(c.professions.secondary) do
                    if self:ProfessionsMatch(targetProfession, s.name) then
                        hasProf = true
                        profRank = tonumber(s.rank) or 0
                        break
                    end
                end
            end

            if targetProfession == "Cooking" and c.routeCooking == true then
                hasOverride = true
                if not c.professions then hasProf = true end
            elseif targetProfession == "First Aid" and c.routeFirstAid == true then
                hasOverride = true
                if not c.professions then hasProf = true end
            end

            if preferredRole and srole ~= "" and not hasOverride then
                local pLower = preferredRole:lower()
                local roleMatched = false
                if srole:find(pLower, 1, true) then
                    roleMatched = true
                elseif pLower:find("tailor", 1, true) and (srole:find("cloth", 1, true) or srole:find("tailor", 1, true)) then
                    roleMatched = true
                elseif pLower:find("alch", 1, true) and (srole:find("herb", 1, true) or srole:find("alch", 1, true)) then
                    roleMatched = true
                elseif (pLower:find("miner", 1, true) or pLower:find("smith", 1, true) or pLower:find("eng", 1, true)) and (srole:find("ore", 1, true) or srole:find("miner", 1, true) or srole:find("stone", 1, true) or srole:find("smith", 1, true) or srole:find("bs", 1, true)) then
                    roleMatched = true
                elseif (pLower:find("skin", 1, true) or pLower:find("leather", 1, true) or pLower:find("lw", 1, true)) and (srole:find("leather", 1, true) or srole:find("skin", 1, true) or srole:find("lw", 1, true)) then
                    roleMatched = true
                elseif pLower:find("cook", 1, true) and (srole:find("cook", 1, true) or srole:find("meat", 1, true) or srole:find("fish", 1, true)) then
                    roleMatched = true
                elseif (pLower:find("de", 1, true) or pLower:find("ench", 1, true)) and (srole:find("de", 1, true) or srole:find("ench", 1, true) or srole:find("disenchant", 1, true)) then
                    roleMatched = true
                end
                if roleMatched then
                    hasOverride = true
                    -- Never treat a Bank alt as a learner unless they actually have the profession
                    if not c.professions and c.tier ~= "BANK" and not self:HasExplicitMailStream(c, "bank_overflow") then
                        hasProf = true
                        profRank = 150
                    end
                end
            end

            if hasProf then
                local alreadyKnown = false
                if craftName and c.knownRecipes and c.knownRecipes[craftName] then
                    alreadyKnown = true
                elseif itemName and c.knownRecipes and c.knownRecipes[itemName] then
                    alreadyKnown = true
                end

                if alreadyKnown then
                    anyKnownByAlt = true
                else
                    local reqMetScore = (reqSkill and profRank >= reqSkill) and 1500 or 0
                    local overrideScore = hasOverride and 500 or 0
                    local tierScore = (c.tier == "CORE" and 1000) or (c.tier == "RESERVE" and 500) or 100
                    local skillScore = profRank * 2
                    local score = reqMetScore + overrideScore + tierScore + skillScore

                    if score > bestScore then
                        bestScore = score
                        bestChar = c
                    end
                end
            end
        end
    end

    if not bestChar then
        local mule = self:FindBankMule()
        if mule and self:IsMailCandidate(mule) then
            local bankReason = anyKnownByAlt and "Bank Mule (Duplicate Recipe)" or "Bank Mule (Unneeded Recipe)"
            return mule, bankReason
        end
        return nil, nil
    end

    return bestChar, targetProfession and (targetProfession .. " (Learn)") or "Recipe"
end

local function CallItemInfo(selfObj, arg)
    if selfObj and selfObj.GetItemInfo then
        return selfObj.GetItemInfo(selfObj, arg)
    elseif GetItemInfo then
        return GetItemInfo(arg)
    end
end

local function CallItemInfoInstant(selfObj, arg)
    if selfObj and selfObj.GetItemInfoInstant then
        return selfObj.GetItemInfoInstant(selfObj, arg)
    elseif GetItemInfoInstant then
        return GetItemInfoInstant(arg)
    end
end

function ForeverAlts:IsItemMailIgnored(itemID, itemName)
    if not ForeverAltsDB or not ForeverAltsDB.settings or not ForeverAltsDB.settings.ignoredMailItems then
        return false
    end
    local list = ForeverAltsDB.settings.ignoredMailItems
    if itemID then
        if list[itemID] or list[tostring(itemID)] then
            return true
        end
    end
    if not itemName and itemID then
        local name = CallItemInfo(self, itemID)
        if name then itemName = name end
    end
    if itemName and itemName ~= "" then
        local lowerName = itemName:lower()
        if list[lowerName] then
            return true
        end
    end
    return false
end

function ForeverAlts:IgnoreMailItem(itemIdentifier)
    if not ForeverAltsDB or not ForeverAltsDB.settings then return false end
    ForeverAltsDB.settings.ignoredMailItems = ForeverAltsDB.settings.ignoredMailItems or {}

    local itemID
    local itemName

    if not itemIdentifier or itemIdentifier == "" then
        -- Check if player is holding an item on the cursor
        local cursorFn = self.GetCursorInfo or GetCursorInfo
        if cursorFn then
            local infoType, curItemID, curLink = cursorFn()
            if infoType == "item" then
                itemID = curItemID
                itemIdentifier = curLink or curItemID
                if ClearCursor then ClearCursor() end
            end
        end
    end

    if not itemIdentifier or itemIdentifier == "" then
        self:Print("Usage: |cff00ff66/fa mailignore <[Item Link] or Item Name or Item ID>|r (or hold item on cursor)")
        return false
    end

    if type(itemIdentifier) == "string" then
        local idMatch = itemIdentifier:match("|Hitem:(%d+)")
        if idMatch then
            itemID = tonumber(idMatch)
        else
            local bracketName = itemIdentifier:match("%[([^%]]+)%]")
            if bracketName then
                itemName = bracketName
            end
        end
    end

    if not itemID then
        itemID = tonumber(itemIdentifier)
    end

    if itemID then
        local name = CallItemInfo(self, itemID)
        if name then itemName = name end
    end

    if not itemName and type(itemIdentifier) == "string" then
        itemName = itemIdentifier:gsub("^%s+", ""):gsub("%s+$", "")
    end

    -- Attempt bidirectional ID resolution if only name was provided
    if not itemID and itemName then
        local _, link = CallItemInfo(self, itemName)
        if link then
            local idMatch = link:match("|Hitem:(%d+)")
            if idMatch then itemID = tonumber(idMatch) end
        end
    end
    if not itemID and itemName then
        local instantID = CallItemInfoInstant(self, itemName)
        if instantID then itemID = instantID end
    end

    local cleanName = itemName or (itemID and ("Item #" .. tostring(itemID))) or "Unknown Item"
    if itemID then
        ForeverAltsDB.settings.ignoredMailItems[itemID] = cleanName
    end
    if itemName and itemName ~= "" then
        ForeverAltsDB.settings.ignoredMailItems[itemName:lower()] = true
    end

    self:Print(string.format("|cff57d6e8[Mail Router]|r Added |cffffffff[%s]|r to mail ignore list. It will not be auto-routed or mailed.", cleanName))
    if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
    if self.RequestRender then self:RequestRender() end
    return true, cleanName
end

function ForeverAlts:UnignoreMailItem(itemIdentifier)
    if not ForeverAltsDB or not ForeverAltsDB.settings or not ForeverAltsDB.settings.ignoredMailItems then
        self:Print("No items are currently in the mail ignore list.")
        return false
    end

    if not itemIdentifier or itemIdentifier == "" then
        self:Print("Usage: |cff00ff66/fa mailunignore <[Item Link] or Item Name or Item ID>|r")
        return false
    end

    local itemID = tonumber(itemIdentifier)
    local itemName

    if type(itemIdentifier) == "string" then
        local idMatch = itemIdentifier:match("|Hitem:(%d+)")
        if idMatch then
            itemID = tonumber(idMatch)
        else
            local bracketName = itemIdentifier:match("%[([^%]]+)%]")
            if bracketName then itemName = bracketName end
        end
    end

    if itemID then
        local name = CallItemInfo(self, itemID)
        if name then itemName = name end
    end

    if not itemName and type(itemIdentifier) == "string" then
        itemName = itemIdentifier:gsub("^%s+", ""):gsub("%s+$", "")
    end

    -- Attempt bidirectional ID resolution if only name was provided
    if not itemID and itemName then
        local _, link = CallItemInfo(self, itemName)
        if link then
            local idMatch = link:match("|Hitem:(%d+)")
            if idMatch then itemID = tonumber(idMatch) end
        end
    end
    if not itemID and itemName then
        local instantID = CallItemInfoInstant(self, itemName)
        if instantID then itemID = instantID end
    end

    local list = ForeverAltsDB.settings.ignoredMailItems
    local removed = false
    local cleanName = itemName or (itemID and tostring(itemID)) or "Unknown Item"

    if itemID and (list[itemID] or list[tostring(itemID)]) then
        list[itemID] = nil
        list[tostring(itemID)] = nil
        removed = true
    end
    if itemName and list[itemName:lower()] then
        list[itemName:lower()] = nil
        removed = true
    end

    for k, v in pairs(list) do
        if type(v) == "string" and itemName and v:lower() == itemName:lower() then
            list[k] = nil
            removed = true
        end
    end

    if removed then
        self:Print(string.format("|cff57d6e8[Mail Router]|r Removed |cffffffff[%s]|r from mail ignore list.", cleanName))
        if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
        if self.RequestRender then self:RequestRender() end
        return true, cleanName
    else
        self:Print(string.format("|cff57d6e8[Mail Router]|r [%s] was not found in the mail ignore list.", cleanName))
        return false
    end
end

function ForeverAlts:ListIgnoredMailItems()
    if not ForeverAltsDB or not ForeverAltsDB.settings or not ForeverAltsDB.settings.ignoredMailItems then
        self:Print("|cff57d6e8[Mail Router]|r No items are currently in the mail ignore list.")
        return 0
    end

    local list = ForeverAltsDB.settings.ignoredMailItems
    local unique = {}
    for k, v in pairs(list) do
        if type(k) == "number" then
            table.insert(unique, string.format("Item #%d: %s", k, tostring(v)))
        elseif type(v) == "string" and not tonumber(k) then
            table.insert(unique, v)
        elseif type(k) == "string" and type(v) == "boolean" and v == true then
            table.insert(unique, k:sub(1,1):upper() .. k:sub(2))
        end
    end

    table.sort(unique)
    if #unique == 0 then
        self:Print("|cff57d6e8[Mail Router]|r No items are currently in the mail ignore list.")
        return 0
    end

    self:Print(string.format("|cff57d6e8[Mail Router]|r Mail Ignore List (%d item%s):", #unique, #unique == 1 and "" or "s"))
    for _, itemStr in ipairs(unique) do
        self:Print(string.format("  |cffffb547*|r %s", itemStr))
    end
    self:Print("|cffa9a08cType /fa mailunignore <item> to remove an item.|r")
    return #unique
end

function ForeverAlts:ToggleAutoMailConsumables(enable)
    if not ForeverAltsDB or not ForeverAltsDB.settings then return false end
    if enable == nil then
        enable = not ForeverAltsDB.settings.autoMailConsumables
    end
    ForeverAltsDB.settings.autoMailConsumables = (enable == true)
    local stateStr = ForeverAltsDB.settings.autoMailConsumables and "|cff00ff66ENABLED|r" or "|cffff4444DISABLED|r (Safe: food/drink/potions kept in bags)"
    self:Print(string.format("|cff57d6e8[Mail Router]|r Auto-routing of Consumables is now %s.", stateStr))
    if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
    if self.RequestRender then self:RequestRender() end
    return ForeverAltsDB.settings.autoMailConsumables
end

local FIRST_AID_CLOTH_IDS = {
    [2589]  = true, -- Linen Cloth
    [2592]  = true, -- Wool Cloth
    [4306]  = true, -- Silk Cloth
    [4338]  = true, -- Mageweave Cloth
    [14047] = true, -- Runecloth
    [21877] = true, -- Netherweave Cloth
    [33470] = true, -- Frostweave Cloth
    [53010] = true, -- Embersilk Cloth
    [72988] = true, -- Windwool Cloth
}

local FIRST_AID_CLOTH_NAMES = {
    ["linen cloth"] = true,
    ["wool cloth"] = true,
    ["silk cloth"] = true,
    ["mageweave cloth"] = true,
    ["runecloth"] = true,
    ["netherweave cloth"] = true,
    ["frostweave cloth"] = true,
    ["embersilk cloth"] = true,
    ["windwool cloth"] = true,
}

local TAILORING_BOLT_IDS = {
    [2996]  = true, -- Bolt of Linen Cloth
    [2997]  = true, -- Bolt of Woolen Cloth
    [4305]  = true, -- Bolt of Silk Cloth
    [4339]  = true, -- Bolt of Mageweave
    [14048] = true, -- Bolt of Runecloth
    [21840] = true, -- Bolt of Netherweave
    [21842] = true, -- Bolt of Imbued Netherweave
    [21844] = true, -- Bolt of Soulcloth
    [41510] = true, -- Bolt of Frostweave
    [41511] = true, -- Bolt of Imbued Frostweave
}

function ForeverAlts:IsBagSlotBound(bagID, slot, itemID, itemLink)
    if bagID == nil or slot == nil then
        return false
    end

    -- 1. Container API isBound flag (fast path, covers soulbound/account-bound/equipped BoE)
    if C_Container and C_Container.GetContainerItemInfo then
        local okC, cInfo = pcall(C_Container.GetContainerItemInfo, bagID, slot)
        if okC and type(cInfo) == "table" and cInfo.isBound == true then
            return true
        end
    end

    -- 2. Modern ItemLocation + C_Item.IsBound API
    local itemLocCls = rawget(_G, "ItemLocation")
    if itemLocCls and itemLocCls.CreateFromBagAndSlot and C_Item and C_Item.IsBound then
        local okL, loc = pcall(itemLocCls.CreateFromBagAndSlot, itemLocCls, bagID, slot)
        if okL and loc then
            local okB, bound = pcall(C_Item.IsBound, loc)
            if okB and bound == true then
                return true
            end
        end
    end

    -- 3. Tooltip fallback (reentrancy-guarded) for Soulbound / Account-bound / Warbound
    if self._isScanningBoundTip then
        return false
    end
    self._isScanningBoundTip = true
    local isBound = false

    local function LineIndicatesBound(text)
        if type(text) ~= "string" or text == "" then return false end
        local tl = text:lower()
        return tl == "soulbound"
            or tl:find("soulbound", 1, true) ~= nil
            or tl:find("binds when picked up", 1, true) ~= nil
            or tl:find("bind on pickup", 1, true) ~= nil
            or tl:find("account bound", 1, true) ~= nil
            or tl:find("warbound", 1, true) ~= nil
            or tl:find("binds to battle.net account", 1, true) ~= nil
            or tl:find("binds to blizzard account", 1, true) ~= nil
            or tl:find("seelengebunden", 1, true) ~= nil
            or tl:find("lié", 1, true) ~= nil
    end

    if C_TooltipInfo and C_TooltipInfo.GetBagItem then
        pcall(function()
            local data = C_TooltipInfo.GetBagItem(bagID, slot)
            if data and type(data.lines) == "table" then
                for _, line in ipairs(data.lines) do
                    if LineIndicatesBound(line.leftText) then
                        isBound = true
                        break
                    end
                end
            end
        end)
    end

    if not isBound and self.GetScanTooltip then
        pcall(function()
            local tip = self:GetScanTooltip()
            if tip and tip.ClearLines and tip.SetBagItem then
                tip:ClearLines()
                tip:SetBagItem(bagID, slot)
                if tip.NumLines then
                    local numLines = tip:NumLines() or 0
                    for i = 1, numLines do
                        local fs = _G["CLIAltsScanTipTextLeft" .. i]
                        if fs and fs.GetText and LineIndicatesBound(fs:GetText()) then
                            isBound = true
                            break
                        end
                    end
                end
            end
        end)
    end

    self._isScanningBoundTip = false
    return isBound
end

function ForeverAlts:GetMaterialDestination(itemIdentifier, itemEquipLoc, itemClassID, itemSubClassID, itemQuality, itemLink, bagID, slot)
    local itemID = tonumber(itemIdentifier)
    local itemName = nil
    local quality = itemQuality
    local classID = itemClassID
    local subclassID = itemSubClassID
    local equipLoc = itemEquipLoc
    local bindType = nil
    local itemTypeStr = nil
    local itemSubTypeStr = nil

    if not itemID and type(itemIdentifier) == "string" then
        local idMatch = itemIdentifier:match("item:(%d+)")
        if idMatch then itemID = tonumber(idMatch) end
    end

    local queryTarget = itemID or itemIdentifier
    if queryTarget then
        local rawInfo = nil
        if self.GetItemInfo then
            local ok, res = pcall(function() return { self.GetItemInfo(queryTarget) } end)
            if ok and type(res) == "table" and res[1] then
                rawInfo = res
            end
        end
        if not rawInfo and GetItemInfo then
            local ok, res = pcall(function() return { GetItemInfo(queryTarget) } end)
            if ok and type(res) == "table" and res[1] then
                rawInfo = res
            end
        end
        if rawInfo and rawInfo[1] then
            itemName = rawInfo[1]
            quality = quality or rawInfo[3]
            itemTypeStr = rawInfo[6]
            itemSubTypeStr = rawInfo[7]
            equipLoc = equipLoc or rawInfo[9]
            classID = classID or rawInfo[12]
            subclassID = subclassID or rawInfo[13]
            bindType = bindType or rawInfo[14]
        end

        if not classID then
            local rawInstant = nil
            if self.GetItemInfoInstant then
                local ok, res = pcall(function() return { self.GetItemInfoInstant(queryTarget) } end)
                if ok and type(res) == "table" and res[6] then
                    rawInstant = res
                end
            end
            if not rawInstant and C_Item and C_Item.GetItemInfoInstant then
                local ok, res = pcall(function() return { C_Item.GetItemInfoInstant(queryTarget) } end)
                if ok and type(res) == "table" and res[6] then
                    rawInstant = res
                end
            end
            if not rawInstant and GetItemInfoInstant then
                local ok, res = pcall(function() return { GetItemInfoInstant(queryTarget) } end)
                if ok and type(res) == "table" and res[6] then
                    rawInstant = res
                end
            end
            if rawInstant and rawInstant[6] then
                equipLoc = equipLoc or rawInstant[4]
                classID = classID or rawInstant[6]
                subclassID = subclassID or rawInstant[7]
            end
        end
    end

    -- Immediate link name fallback if GetItemInfo was not yet cached
    if not itemName and itemLink and type(itemLink) == "string" then
        itemName = itemLink:match("%[(.-)%]")
    end

    -- Never auto-mail bound items (BoP template OR instance-bound in bag slot)
    if bindType == 1 then
        return nil
    end
    if bagID ~= nil and slot ~= nil and self:IsBagSlotBound(bagID, slot, itemID, itemLink) then
        return nil
    end

    -- User filter check: Ignore list
    if itemID or itemName then
        if self.IsItemMailIgnored and self:IsItemMailIgnored(itemID, itemName) then
            return nil
        end
    end

    -- Mage Comprehension Scrolls (route exclusively to the designated Mage, regardless of autoMailConsumables)
    if self.IsMageScroll and self:IsMageScroll(itemID, itemName) then
        local receiver = self.FindMageScrollReceiver and self:FindMageScrollReceiver()
        if receiver and self:IsMailCandidate(receiver) then
            return {
                destChar = receiver,
                destName = receiver.name or "Unknown",
                classFile = receiver.classFile,
                tier = receiver.tier or "UNASSIGNED",
                reason = "Mage Scrolls",
                category = "Mage Scroll",
                isCurrentPlayer = false,
            }
        end
        return nil
    end

    -- Tracked consumable buffs (Potions, Elixirs, Flasks, Stat Scrolls, Buff Food, Weapon Imbues)
    -- are managed exclusively by the reserve-protected Consumables Router (Tab 11) and must
    -- NEVER fall through to the generic router regardless of toggle states (e.g. Sagefish Delight / Grilled Squid).
    if itemID and ((self.IsTrackedConsumable and self:IsTrackedConsumable(itemID))
        or (self.IsTrackedPotion and self:IsTrackedPotion(itemID))) then
        return nil
    end

    -- Never auto-mail consumables (food, drink, potions, bandages) unless explicitly enabled
    if classID == 0 and not (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.autoMailConsumables) then
        return nil
    end

    -- Smart Bag Auto-Routing (Carried, Reagent, Bank Slots, Specialty & Bank Sale)
    local bagInfo = self:GetBagItemInfo(itemID, classID, subclassID, itemName, itemSubTypeStr, itemLink, bagID, slot, equipLoc)
    if bagInfo then
        if bagInfo.isBound then
            return nil
        end
        if bagInfo.slotSize and bagInfo.slotSize > 0 then
            return self:ResolveBagDestination(bagInfo, self:CreateVirtualBagStates(), false)
        end
        return nil
    end

    local destChar = nil
    local targetReason = nil
    local category = nil

    -- 0. Recipes, Patterns, Plans, Schematics & Formulas (Class 9 or Recipe)
    local isRecipe = (classID == 9)
    if not isRecipe and itemTypeStr and type(itemTypeStr) == "string" then
        local tLower = itemTypeStr:lower()
        if tLower == "recipe" or tLower == "rezept" or tLower == "patron" or tLower == "recette" then
            isRecipe = true
        end
    end
    if not isRecipe and itemName then
        local lName = itemName:lower()
        if lName:find("^pattern:") or lName:find("^recipe:") or lName:find("^plans:") or lName:find("^schematic:") or lName:find("^formula:") or lName:find("^manual:") or lName:find("^design:") or lName:find("^technique:") or lName:find("^muster:") or lName:find("^rezept:") or lName:find("^pläne:") or lName:find("^bauplan:") or lName:find("^patron:") or lName:find("^recette:") then
            isRecipe = true
        end
    end

    if isRecipe then
        category = "Recipe"
        local targetProf, preferredRole = self:GetRecipeProfessionAndRole(itemID, subclassID, itemName, itemSubTypeStr, itemLink, bagID, slot)
        local craftName = self:GetRecipeCraftName(itemName)
        local _, _, reqSkill = self:ScanRecipeTooltip(itemID, itemLink, bagID, slot)

        local learner, reason = self:FindBestRecipeLearner(targetProf, preferredRole, craftName, itemName, reqSkill)

        -- If current player has this profession and has NOT learned it yet, keep it in bags only if current player should learn it
        if targetProf and self:ShouldCurrentPlayerLearnRecipe(targetProf, craftName, itemID, learner, itemLink, bagID, slot) then
            return nil
        end

        if learner then
            destChar = learner
            targetReason = reason or (targetProf and (targetProf .. " (Learn)")) or "Recipe"
        end
    end

    -- 1. Trade Goods (Class 7)
    if not destChar and classID == 7 then
        category = "Trade Goods"
        if subclassID == 5 then
            local lowerName = itemName and itemName:lower() or ""
            local isTailoringSupply = (itemID == 2320 or itemID == 2321 or itemID == 4291 or itemID == 8343 or itemID == 14341 or itemID == 38426)
                or (itemID == 2324 or itemID == 2325 or itemID == 2604 or itemID == 2605 or itemID == 4340 or itemID == 4341 or itemID == 4342 or itemID == 6260 or itemID == 6261 or itemID == 10290)
                or lowerName:find("thread", 1, true) ~= nil
                or lowerName:find(" dye", 1, true) ~= nil
                or lowerName == "bleach"
            local isTailoringBolt = (itemID and TAILORING_BOLT_IDS[itemID] == true)
                or (lowerName:find("bolt of ", 1, true) ~= nil)
            local isFirstAidCloth = (not isTailoringSupply and not isTailoringBolt)
                and ((itemID and FIRST_AID_CLOTH_IDS[itemID] == true) or (lowerName ~= "" and FIRST_AID_CLOTH_NAMES[lowerName] == true))

            category = (isTailoringSupply or isTailoringBolt) and "Tailoring Supply" or "Cloth"
            destChar = self:FindExplicitStreamRecipient("cloth")
                or self:FindBestCrafterForTrade("Tailoring", "Tailor", "cloth")
            if destChar then
                targetReason = "Tailoring"
            elseif isFirstAidCloth then
                -- First Aid strictly receives raw bandage cloth (never bolts, spider silks, felcloth/mooncloth, threads, or dyes)
                destChar = self:FindBestCrafterForTrade("First Aid", "First Aid")
                if destChar then
                    targetReason = "First Aid"
                end
            elseif isTailoringSupply or isTailoringBolt then
                -- Keep vendor threads/dyes/bleach and crafted bolts in bags when no other Tailor recipient exists
                return nil
            else
                -- Tailoring-only drops (Spider's Silk, Felcloth, Mooncloth, etc.): keep in bags if current player is a Tailor
                local curChar = self:GetCurrentPlayer()
                if curChar and curChar.professions and type(curChar.professions.primary) == "table" then
                    for _, p in ipairs(curChar.professions.primary) do
                        local pName = type(p) == "table" and p.name or p
                        if self:ProfessionsMatch(pName, "Tailoring") then
                            return nil
                        end
                    end
                end
            end
        elseif subclassID == 9 then
            category = "Herb"
            destChar = self:FindExplicitStreamRecipient("herbs")
                or self:FindBestCrafterForTrade("Alchemy", "Alch", "herbs")
            targetReason = "Alchemy"
        elseif subclassID == 7 then
            category = "Ore/Stone"
            destChar = self:FindExplicitStreamRecipient("ore")
                or self:FindBestCrafterForTrade("Blacksmithing", "Miner", "ore")
                or self:FindBestCrafterForTrade("Engineering", "Miner", "ore")
            targetReason = "Blacksmithing/Engineering"
        elseif subclassID == 6 then
            category = "Leather"
            destChar = self:FindExplicitStreamRecipient("leather")
                or self:FindBestCrafterForTrade("Leatherworking", "Skinner", "leather")
            targetReason = "Leatherworking"
        elseif subclassID == 8 then
            category = "Meat"
            destChar = self:FindBestCrafterForTrade("Cooking", "Cook")
            targetReason = "Cooking"
            if not destChar then
                -- Cooking materials are strictly ignored if no character has routeCooking enabled
                return nil
            end
        elseif subclassID == 12 then
            category = "Enchanting Reagents"
            destChar = self:FindExplicitStreamRecipient("ench")
                or self:FindBestCrafterForTrade("Enchanting", "DE", "ench")
            targetReason = "Enchanting"
        else
            destChar = self:FindExplicitStreamRecipient("trade_misc")
            if destChar then
                targetReason = "Misc Trade Goods"
            end
        end
    end

    -- Secondary check for Meat/Fish by item name if trade subclass wasn't 8
    if not destChar and itemName and not isRecipe then
        local lName = itemName:lower()
        if lName:find("raw ", 1, true) or lName:find(" meat", 1, true) or lName:find("fish", 1, true) or lName:find("clam", 1, true) or lName:find("squid", 1, true) or lName:find("salmon", 1, true) or lName:find("trout", 1, true) then
            destChar = self:FindBestCrafterForTrade("Cooking", "Cook")
            if destChar then
                category = "Meat"
                targetReason = "Cooking"
            else
                -- Safe ignore: meat/fish kept in bags if no alt designated
                return nil
            end
        end
    end

    -- 2. BoE Gear (Green+ only; White/Common gear stays in bags)
    if not destChar and (classID == 2 or classID == 4) and quality and quality >= 2 then
        if bindType == 2 or (equipLoc and equipLoc ~= "") then
            -- 2a. Route BoE gear upgrades (higher iLvl + quick class/armor/stat filters) to alts first
            if bindType == 2 and self.FindBoeUpgradeAlts and self.IsBoeUpgradeRoutingEnabled and self:IsBoeUpgradeRoutingEnabled() then
                local upgRes = self:FindBoeUpgradeAlts(itemIdentifier, { forMail = true })
                if upgRes then
                    if upgRes.currentPlayerUpgrade and upgRes.currentPlayerUpgrade.status == "now" then
                        -- Hold upgrades for the currently logged-in character
                        return nil
                    elseif upgRes.matches and #upgRes.matches > 0 then
                        local best = upgRes.matches[1]
                        destChar = best.char
                        category = "BoE Upgrade"
                        if best.status == "now" then
                            targetReason = string.format("BoE Upgrade (+%d iLvl)", best.gain)
                        else
                            targetReason = string.format("Future BoE (Lv %d, +%d iLvl)", best.reqLevel, best.gain)
                        end
                    end
                end
            end

            -- 2b. Fallback: Bank Alt / Disenchanting (BoE)
            if not destChar then
                category = "BoE Gear"
                destChar = self:FindExplicitStreamRecipient("boe")
                if destChar then
                    targetReason = "BoE Gear"
                else
                    destChar = self:FindBestCrafterForTrade("Enchanting", "DE", "boe")
                    if destChar then
                        targetReason = "Disenchanting (BoE)"
                    end
                end
            end
        end
    end

    -- 3. Lockboxes (Must actually be a lockbox/strongbox by name, not a consumable)
    local isLockbox = false
    if itemName then
        local lowerName = itemName:lower()
        if lowerName:find("lockbox", 1, true) or lowerName:find("strongbox", 1, true) or lowerName:find("iron chest", 1, true) or lowerName:find("coffer", 1, true) then
            isLockbox = true
        end
    end
    if not destChar and isLockbox then
        category = "Lockbox"
        destChar = self:FindExplicitStreamRecipient("lockbox")
        if destChar then
            targetReason = "Lockboxes"
        else
            local chars = self:GetCharactersList("level", false)
            for _, c in ipairs(chars) do
                if c.classFile == "ROGUE" and self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) then
                    destChar = c
                    targetReason = "Lockpicking"
                    break
                end
            end
        end
    end

    -- 4. Fallback to Bank Overflow / Bank Mule (Cooking & White gear excluded)
    if not destChar and category and category ~= "Meat" and category ~= "Cooking" then
        destChar = self:FindBankMule()
        if destChar and self:IsMailCandidate(destChar) then
            targetReason = "Bank Overflow"
        else
            destChar = nil
        end
    end

    -- Absolute Rule: Never route mail to self or cross-faction!
    if not destChar or not self:IsMailCandidate(destChar) then return nil end

    return {
        destChar = destChar,
        destName = destChar.name or "Unknown",
        classFile = destChar.classFile,
        tier = destChar.tier or "UNASSIGNED",
        reason = targetReason or "Crafting",
        category = category or "Trade Good",
        isCurrentPlayer = false,
    }
end

function ForeverAlts:GetMailRoutingOverview()
    local overview = {}
    local bankMule = self:FindBankMule()

    local function ResolveRogueOrLockbox()
        local exp = self:FindExplicitStreamRecipient("lockbox")
        if exp then return exp, "Lockboxes" end
        local chars = self:GetCharactersList("level", false)
        for _, c in ipairs(chars) do
            if c.classFile == "ROGUE" and self:IsMailCandidate(c) and not self:IsCharacterMailExcluded(c) then
                return c, "Lockpicking"
            end
        end
        return bankMule, bankMule and "Bank Overflow" or nil
    end

    local entries = {
        { key = "cloth",      label = "Cloth",    resolve = function()
            local d = self:FindExplicitStreamRecipient("cloth")
                or self:FindBestCrafterForTrade("Tailoring", "Tailor", "cloth")
                or self:FindBestCrafterForTrade("First Aid", "First Aid")
            return d or bankMule, d and "Tailor/FA" or (bankMule and "Overflow" or nil)
        end },
        { key = "herbs",      label = "Herbs",    resolve = function()
            local d = self:FindExplicitStreamRecipient("herbs")
                or self:FindBestCrafterForTrade("Alchemy", "Alch", "herbs")
            return d or bankMule, d and "Alchemy" or (bankMule and "Overflow" or nil)
        end },
        { key = "ore",        label = "Ore",      resolve = function()
            local d = self:FindExplicitStreamRecipient("ore")
                or self:FindBestCrafterForTrade("Blacksmithing", "Miner", "ore")
                or self:FindBestCrafterForTrade("Engineering", "Miner", "ore")
            return d or bankMule, d and "Smith/Eng" or (bankMule and "Overflow" or nil)
        end },
        { key = "leather",    label = "Leather",  resolve = function()
            local d = self:FindExplicitStreamRecipient("leather")
                or self:FindBestCrafterForTrade("Leatherworking", "Skinner", "leather")
            return d or bankMule, d and "LW" or (bankMule and "Overflow" or nil)
        end },
        { key = "ench",       label = "Ench",     resolve = function()
            local d = self:FindExplicitStreamRecipient("ench")
                or self:FindBestCrafterForTrade("Enchanting", "DE", "ench")
            return d or bankMule, d and "Ench" or (bankMule and "Overflow" or nil)
        end },
        { key = "trade_misc", label = "Misc",     resolve = function()
            local d = self:FindExplicitStreamRecipient("trade_misc")
            return d or bankMule, d and "Misc" or (bankMule and "Overflow" or nil)
        end },
        { key = "boe",        label = "BoE",      resolve = function()
            local exp = self:FindExplicitStreamRecipient("boe")
            if exp then return exp, "BoE" end
            local de = self:FindBestCrafterForTrade("Enchanting", "DE", "boe")
            return de or bankMule, de and "DE" or (bankMule and "Overflow" or nil)
        end },
        { key = "lockbox",    label = "Lockbox",  resolve = ResolveRogueOrLockbox },
        { key = "scrolls",    label = "Scrolls",  resolve = function()
            local r = self.FindMageScrollReceiver and self:FindMageScrollReceiver()
            return r, r and "Mage" or nil
        end },
        { key = "overflow",   label = "Overflow", resolve = function()
            return bankMule, bankMule and "Bank" or nil
        end },
    }

    for _, entry in ipairs(entries) do
        local dest, reason = entry.resolve()
        table.insert(overview, {
            key = entry.key,
            label = entry.label,
            destChar = dest,
            destName = dest and (dest.name or "Unknown") or nil,
            classFile = dest and dest.classFile or nil,
            reason = reason,
        })
    end
    return overview
end

function ForeverAlts:EvaluateMailEligibility(itemID, count, dest, opts)
    local rawInfo = nil
    if self.GetItemInfo and itemID then
        local ok, res = pcall(function() return { self.GetItemInfo(itemID) } end)
        if ok and type(res) == "table" and res[1] then
            rawInfo = res
        end
    end
    if not rawInfo and GetItemInfo and itemID then
        local ok, res = pcall(function() return { GetItemInfo(itemID) } end)
        if ok and type(res) == "table" and res[1] then
            rawInfo = res
        end
    end

    local quality = rawInfo and rawInfo[3]
    local maxStack = (rawInfo and tonumber(rawInfo[8])) or 1
    local sellPrice = rawInfo and tonumber(rawInfo[11])
    local classID = rawInfo and rawInfo[12]
    local subclassID = rawInfo and rawInfo[13]

    local postage = self.MAIL_POSTAGE_COPPER or 30
    local qty = tonumber(count) or 1
    local totalVendor = (sellPrice and sellPrice > 0) and (sellPrice * qty) or 0
    local meta = {
        maxStack = maxStack,
        sellPrice = sellPrice,
        vendorCopper = totalVendor,
        postageCopper = postage,
        quality = quality,
    }

    local settings = ForeverAltsDB and ForeverAltsDB.settings
    local profitGuardOn = not (settings and settings.mailProfitGuard == false)
    if profitGuardOn then
        local isExempt = dest and (
            dest.category == "Mage Scroll"
            or dest.category == "Mage Scrolls"
            or dest.category == "Lockbox"
            or dest.category == "Lockboxes"
            or (dest.category == "Bag" and dest.bagAlloc ~= nil)
            or (type(dest.reason) == "string" and dest.reason:find("%(Learn%)") ~= nil)
        )
        if not isExempt and sellPrice and sellPrice > 0 and totalVendor <= postage then
            return false, "unprofitable", meta
        end
    end

    local fullStacksOnly = (settings and settings.mailFullStacksOnly == true)
    local flushPartials = (opts and opts.flushPartials == true)
    if fullStacksOnly and not flushPartials then
        local isGatheringMat = (classID == 7 and (subclassID == 6 or subclassID == 7 or subclassID == 9))
            or (dest and (
                dest.category == "Leather"
                or dest.category == "Herb"
                or dest.category == "Ore/Stone"
                or dest.category == "Leatherworking"
                or dest.category == "Herbalism"
                or dest.category == "Mining"
            ))
        if isGatheringMat and (quality or 1) <= 1 and maxStack > 1 and qty < maxStack then
            return false, "partial_stack", meta
        end
    end

    return true, nil, meta
end

function ForeverAlts:GetMailReadySummary(opts)
    local options = opts or {}
    local postage = self.MAIL_POSTAGE_COPPER or 30
    local summary = {
        totalPackages = 0,
        totalItems = 0,
        totalAttachments = 0,
        totalPostageCopper = 0,
        heldPartialStacks = 0,
        skippedUnprofitable = 0,
        savedPostageCopper = 0,
        heldItems = {},
        skippedItems = {},
        byRecipient = {},
    }

    if not C_Container or not C_Container.GetContainerNumSlots then
        if not GetContainerNumSlots or not GetContainerItemInfo then return summary end
    end

    local virtualBagStates = self:CreateVirtualBagStates(options)
    local pendingBagEntries = {}

    local function RecordRoutedItem(dest, itemID, count, itemLink, bagID, slot)
        if dest and not dest.isCurrentPlayer and not self:IsCurrentPlayer(dest.destName) and not self:IsCurrentPlayer(dest.destChar) then
            local eligible, reasonKey, meta = self:EvaluateMailEligibility(itemID, count, dest, options)
            if not eligible then
                summary.savedPostageCopper = summary.savedPostageCopper + (meta and meta.postageCopper or postage)
                local itemName = nil
                if GetItemInfo then itemName = GetItemInfo(itemID) end
                local itemLabel = itemName or (itemLink and itemLink:match("%[(.-)%]")) or string.format("Item #%d", itemID)
                if reasonKey == "unprofitable" then
                    summary.skippedUnprofitable = summary.skippedUnprofitable + 1
                    table.insert(summary.skippedItems, {
                        name = itemLabel, count = count,
                        reason = string.format("vendor value %s is at or below %s postage",
                            self:FormatMoney(meta and meta.vendorCopper or 0, true),
                            self:FormatMoney(postage, true)),
                    })
                elseif reasonKey == "partial_stack" then
                    summary.heldPartialStacks = summary.heldPartialStacks + 1
                    table.insert(summary.heldItems, {
                        name = itemLabel, count = count,
                        reason = string.format("partial stack (%d/%d); waiting for a full stack", count, meta and meta.maxStack or count),
                    })
                end
            else
                local rName = dest.destName
                if not summary.byRecipient[rName] then
                    summary.byRecipient[rName] = {
                        destKey = dest.destKey,
                        destChar = dest.destChar,
                        destName = rName,
                        classFile = dest.classFile,
                        tier = dest.tier,
                        postageCopper = 0,
                        items = {},
                    }
                    summary.totalPackages = summary.totalPackages + 1
                end
                local itemName = nil
                if GetItemInfo then itemName = GetItemInfo(itemID) end
                table.insert(summary.byRecipient[rName].items, {
                    itemID = itemID,
                    name = itemName or (itemLink and itemLink:match("%[(.-)%]")) or string.format("Item #%d", itemID),
                    link = itemLink,
                    count = count,
                    maxStack = meta and meta.maxStack or 1,
                    vendorCopper = meta and meta.vendorCopper or 0,
                    reason = dest.reason,
                    category = dest.category,
                    bag = bagID,
                    slot = slot,
                    bagAlloc = dest.bagAlloc,
                })
                summary.totalItems = summary.totalItems + count
                summary.totalAttachments = summary.totalAttachments + 1
                summary.totalPostageCopper = summary.totalPostageCopper + postage
                summary.byRecipient[rName].postageCopper = summary.byRecipient[rName].postageCopper + postage
            end
        end
    end

    local firstBag, lastBag = self:GetCarriedBagBounds()
    for bagID = firstBag, lastBag do
        local numSlots = self:GetNumContainerSlots(bagID)
        for slot = 1, numSlots do
            local isLocked = false
            local isBound = false
            if C_Container and C_Container.GetContainerItemInfo then
                local cInfo = C_Container.GetContainerItemInfo(bagID, slot)
                if cInfo then
                    if not options.includeLocked then
                        isLocked = (cInfo.isLocked == true)
                    end
                    isBound = (cInfo.isBound == true)
                end
            elseif not options.includeLocked and GetContainerItemInfo then
                local raw = { GetContainerItemInfo(bagID, slot) }
                isLocked = (raw[3] == true)
            end
            if not isLocked and not isBound then
                local itemID, count, itemLink = self:GetContainerItemData(bagID, slot)
                if itemID and itemID > 0 and (count or 0) > 0 then
                    local bagInfo = self:GetBagItemInfo(itemID, nil, nil, nil, nil, itemLink, bagID, slot, nil)
                    if bagInfo then
                        if not bagInfo.isBound and bagInfo.slotSize and bagInfo.slotSize > 0
                            and not (self.IsItemMailIgnored and self:IsItemMailIgnored(itemID, bagInfo.name)) then
                            table.insert(pendingBagEntries, {
                                bag = bagID,
                                slot = slot,
                                itemID = itemID,
                                count = count,
                                itemLink = itemLink,
                                bagInfo = bagInfo,
                            })
                        end
                    else
                        local dest = self:GetMaterialDestination(itemID, nil, nil, nil, nil, itemLink, bagID, slot)
                        RecordRoutedItem(dest, itemID, count, itemLink, bagID, slot)
                    end
                end
            end
        end
    end

    if #pendingBagEntries > 0 then
        table.sort(pendingBagEntries, function(a, b)
            local szA = a.bagInfo.slotSize or 0
            local szB = b.bagInfo.slotSize or 0
            if szA ~= szB then return szA > szB end
            if a.bag ~= b.bag then return a.bag < b.bag end
            return a.slot < b.slot
        end)
        for _, bEntry in ipairs(pendingBagEntries) do
            local bDest = self:ResolveBagDestination(bEntry.bagInfo, virtualBagStates, true)
            RecordRoutedItem(bDest, bEntry.itemID, bEntry.count, bEntry.itemLink, bEntry.bag, bEntry.slot)
        end
    end
    return summary
end

function ForeverAlts:PrintMailRouting()
    local summary = self:GetMailReadySummary()
    local t = (self.GetTheme and self:GetTheme()) or {
        borderHex = "f2c94c",
        primaryHex = "ffd34e",
        highlightHex = "ffd34e",
        readyHex = "55e39a",
        pendingHex = "ffb547",
        mutedHex = "a9a08c",
    }

    local top = string.rep("=", 72)
    local bottom = string.rep("=", 72)

    self:Print(string.format("|cff%s%s|r", t.borderHex or "f2c94c", top))
    self:Print(string.format("|cff%sFOREVERALTS :: INTER-ALT MAIL & SUPPLY CHAIN ROUTER|r", t.highlightHex or "ffd34e"))
    self:Print("  Scans your bags for materials & BoE goods destined for other alts.")
    self:Print(string.format("|cff%s%s|r", t.borderHex or "f2c94c", string.rep("-", 72)))

    if summary.totalPackages == 0 then
        DEFAULT_CHAT_FRAME:AddMessage("  No items in your bags need to be mailed to other alts right now.")
        self:Print(string.format("|cff%s%s|r", t.borderHex or "f2c94c", bottom))
        return "No mail-ready items in bags.", true
    end

    for rName, group in pairs(summary.byRecipient) do
        local cName = self:ColorizePlayerName(rName, group.classFile)
        local tierTag = (group.tier and group.tier ~= "UNASSIGNED") and string.format(" [%s]", group.tier) or ""
        DEFAULT_CHAT_FRAME:AddMessage(string.format("  * Send to: %s%s (%d item types):", cName, tierTag, #group.items))
        for _, itm in ipairs(group.items) do
            local linkStr = itm.link or string.format("|cffffffff%s|r", itm.name)
            DEFAULT_CHAT_FRAME:AddMessage(string.format("     - %s x%d |cff%s[%s]|r", linkStr, itm.count, t.readyHex or "55e39a", itm.reason))
        end
    end

    self:Print(string.format("|cff%s%s|r", t.borderHex or "f2c94c", bottom))
    local fb = string.format("Mail Router: %d packages (%d items) ready across %d alts.", summary.totalPackages, summary.totalItems, summary.totalPackages)
    self:Print(string.format("|cff%s%s|r", t.readyHex or "55e39a", fb))
    return fb, true
end

local function IsContainerSlotLocked(bagID, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local info = C_Container.GetContainerItemInfo(bagID, slot)
        return info and (info.isLocked == true) or false
    elseif GetContainerItemInfo then
        local raw = { GetContainerItemInfo(bagID, slot) }
        return (raw[3] == true)
    end
    return false
end

function ForeverAlts:FillSendMailNextBatch(targetRecipient, isSimulated, flushPartials, allowCycle)
    if InCombatLockdown and InCombatLockdown() then
        self:Print("|cffff4444Cannot auto-fill mail while in combat.|r")
        return false, "In combat"
    end

    -- Explicit safety check on targetRecipient
    if targetRecipient and self:IsCurrentPlayer(targetRecipient) then
        self:Print("|cffff4444[Mail Router]|r Cannot auto-fill mail: recipient is the currently logged in character.|r")
        return false, "Recipient is current player"
    end

    local isSendMailVisible = SendMailFrame and ((SendMailFrame.IsVisible and SendMailFrame:IsVisible()) or (SendMailFrame.IsShown and SendMailFrame:IsShown()))
    if not isSendMailVisible then
        -- Attempt to switch to Send Mail tab if MailFrame is open
        local mft2 = rawget(_G, "MailFrameTab2")
        local mf = rawget(_G, "MailFrame")
        if mf and ((mf.IsVisible and mf:IsVisible()) or (mf.IsShown and mf:IsShown())) and mft2 then
            if mft2.Click then
                mft2:Click()
            elseif mft2.GetScript and mft2:GetScript("OnClick") then
                mft2:GetScript("OnClick")(mft2)
            end
        end
    end

    isSendMailVisible = SendMailFrame and ((SendMailFrame.IsVisible and SendMailFrame:IsVisible()) or (SendMailFrame.IsShown and SendMailFrame:IsShown()))
    if not isSendMailVisible then
        self:Print("|cffff4444Mailbox Send Mail window is not open.|r")
        return false, "SendMailFrame not visible"
    end

    local function NormMailName(s)
        return tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower()
    end

    local hasAttach = self:HasAnySendMailAttachment()
    local curTo = (SendMailNameEditBox and SendMailNameEditBox.GetText and SendMailNameEditBox:GetText()) or ""
    local matchesAutoFill = (self.activeMailAutoFillRecipient ~= nil and curTo ~= ""
        and NormMailName(curTo) == NormMailName(self.activeMailAutoFillRecipient))
    local matchesPotionAutoFill = (self.activePotionAutoFillRecipient ~= nil and curTo ~= ""
        and NormMailName(curTo) == NormMailName(self.activePotionAutoFillRecipient))
    local wantsCycle = (allowCycle == true) and (not targetRecipient or targetRecipient == "")
        and matchesAutoFill and (hasAttach or isSimulated == true)
    local wantsSwitchFromPotions = (allowCycle == true) and matchesPotionAutoFill and hasAttach

    if not isSimulated and hasAttach and not wantsCycle and not wantsSwitchFromPotions then
        self:Print(string.format("|cffffb547[Mail Router]|r Mail already has attachments loaded%s. Click |cff00ff66Send Mail|r first.", curTo ~= "" and (" for " .. curTo) or ""))
        return false, "Mail already populated"
    end

    local summary = self:GetMailReadySummary({
        flushPartials = (flushPartials == true),
        includeLocked = wantsCycle,
        ignoreStagedDraft = wantsCycle,
    })
    if not summary or summary.totalPackages == 0 or not next(summary.byRecipient) then
        local held = summary and summary.heldPartialStacks or 0
        local skipped = summary and summary.skippedUnprofitable or 0
        if held > 0 or skipped > 0 then
            local parts = {}
            if held > 0 then
                table.insert(parts, string.format("%d partial gathering stacks held (Shift-Click Auto-Fill to flush)", held))
            end
            if skipped > 0 then
                local savedStr = self:FormatMoney(summary.savedPostageCopper or (skipped * (self.MAIL_POSTAGE_COPPER or 30)), true)
                table.insert(parts, string.format("%d unprofitable stacks skipped (<=30c, saved %s)", skipped, savedStr))
            end
            self:Print("|cff57d6e8[Mail Router]|r Nothing ready to send: " .. table.concat(parts, "; ") .. ".")
        else
            self:Print("No items in your bags match routing rules for other alts.")
        end
        if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
        return false, "No mail-ready items"
    end

    -- Determine recipient group (with cycling when repeatedly clicking Auto-Fill)
    local chosenGroup
    local totalSorted = 0
    local chosenIdx = 1
    local isAppendingPartials = false
    if targetRecipient and summary.byRecipient[targetRecipient] then
        if not self:IsCurrentPlayer(targetRecipient) then
            chosenGroup = summary.byRecipient[targetRecipient]
        end
    else
        local sortedRecipients = {}
        for _, group in pairs(summary.byRecipient) do
            if not self:IsCurrentPlayer(group.destName) and not self:IsCurrentPlayer(group.destChar) then
                table.insert(sortedRecipients, group)
            end
        end
        table.sort(sortedRecipients, function(a, b) return a.destName < b.destName end)
        totalSorted = #sortedRecipients
        if wantsCycle then
            local curNorm = NormMailName(curTo)
            if flushPartials == true and hasAttach and not isSimulated then
                for i, grp in ipairs(sortedRecipients) do
                    if NormMailName(grp.destName) == curNorm then
                        local hasUnlockedNewItem = false
                        for _, itm in ipairs(grp.items) do
                            if not IsContainerSlotLocked(itm.bag, itm.slot) then
                                hasUnlockedNewItem = true
                                break
                            end
                        end
                        if hasUnlockedNewItem then
                            chosenGroup = grp
                            chosenIdx = i
                            isAppendingPartials = true
                        end
                        break
                    end
                end
            end

            if not isAppendingPartials then
                if totalSorted <= 1 then
                    local onlyGroup = sortedRecipients[1]
                    if onlyGroup and NormMailName(onlyGroup.destName) == curNorm then
                        local held = summary.heldPartialStacks or 0
                        if held > 0 and not flushPartials then
                            self:Print(string.format("|cff57d6e8[Mail Router]|r Only %s has mail ready (%d partial stacks held — Shift-Click Auto-Fill to include partials).",
                                onlyGroup.destName, held))
                        else
                            self:Print(string.format("|cff57d6e8[Mail Router]|r Only %s has mail-ready items in your bags.", onlyGroup.destName))
                        end
                        return false, "Only one recipient ready"
                    end
                end
                local curIdx = nil
                for i, grp in ipairs(sortedRecipients) do
                    if NormMailName(grp.destName) == curNorm then
                        curIdx = i
                        break
                    end
                end
                if curIdx then
                    chosenIdx = (curIdx % totalSorted) + 1
                else
                    chosenIdx = 1
                    for i, grp in ipairs(sortedRecipients) do
                        if grp.destName > curTo then
                            chosenIdx = i
                            break
                        end
                    end
                end
                chosenGroup = sortedRecipients[chosenIdx]
            end
        else
            chosenGroup = sortedRecipients[1]
            chosenIdx = 1
        end
    end

    if not chosenGroup or not chosenGroup.items or #chosenGroup.items == 0 then
        self:Print("No items in your bags match routing rules for other alts.")
        return false, "No items for recipient"
    end

    -- Final absolute guard against self-mailing
    if self:IsCurrentPlayer(chosenGroup.destName) or self:IsCurrentPlayer(chosenGroup.destChar) then
        self:Print("|cffff4444[Mail Router]|r Cannot route mail to the character currently logged in.|r")
        return false, "Cannot mail to self"
    end

    local didClearExisting = false
    if (wantsCycle or wantsSwitchFromPotions) and not isSimulated and hasAttach and not isAppendingPartials then
        local cleared = self:ClearSendMailAttachments()
        if not cleared then
            self:Print("|cffffb547[Mail Router]|r Could not clear current attachments to switch. Clear or send manually.")
            return false, "Could not clear attachments"
        end
        didClearExisting = true
        self.activeBagMailDraft = nil
        self.pendingSendBagDraft = nil
        self.activePotionMailDraft = nil
        self.pendingSendPotionDraft = nil
        self.activePotionAutoFillRecipient = nil
    end

    -- Clear any active petty-cash top-up draft when loading item mail
    self.activeTopUpDraft = nil
    local prevBagDraft = didClearExisting and nil or self.activeBagMailDraft
    if not isSimulated and MoneyInputFrame_SetCopper and SendMailMoney then
        pcall(MoneyInputFrame_SetCopper, SendMailMoney, 0)
    end

    -- 1. Fill Recipient "To:"
    if SendMailNameEditBox then
        SendMailNameEditBox:SetText(chosenGroup.destName)
        if SendMailNameEditBox.HighlightText then
            SendMailNameEditBox:HighlightText(0, 0)
        end
        if SendMailNameEditBox.ClearFocus then
            SendMailNameEditBox:ClearFocus()
        end
    end

    -- 2. Fill Subject
    if SendMailSubjectEditBox then
        local primaryReason = chosenGroup.items[1] and chosenGroup.items[1].reason or "Supplies"
        local primaryCat = chosenGroup.items[1] and chosenGroup.items[1].category or "Materials"
        local subj = string.format("ForeverAlts: %s", (primaryReason and primaryReason ~= "") and primaryReason or primaryCat)
        SendMailSubjectEditBox:SetText(subj)
    end

    -- 3. Determine available mail attachment slots
    local maxAttach = ATTACHMENTS_MAX_SEND or 12
    local freeAttachSlots = {}
    for i = 1, maxAttach do
        local hasItem = false
        if GetSendMailItem then
            local itmName = GetSendMailItem(i)
            if itmName then hasItem = true end
        end
        if not hasItem then
            table.insert(freeAttachSlots, i)
        end
    end

    if #freeAttachSlots == 0 then
        self:Print("|cffffb547All mail attachment slots are currently full.|r Click Send Mail first.")
        return false, "Attachment slots full"
    end

    -- 4. Attach items destined for this recipient
    local attachedCount = 0
    local attachedBagItems = {}
    for _, itm in ipairs(chosenGroup.items) do
        if #freeAttachSlots == 0 then break end

        if isSimulated then
            table.remove(freeAttachSlots, 1)
            attachedCount = attachedCount + 1
            if itm.bagAlloc then
                table.insert(attachedBagItems, itm.bagAlloc)
            end
        else
            local isLocked = IsContainerSlotLocked(itm.bag, itm.slot)

            if not isLocked then
                local targetSlot = freeAttachSlots[1]
                local okAttach = false

                -- Direct cursor attachment via PickupContainerItem + ClickSendMailItemButton:
                -- Never use UseContainerItem first, because right-clicking usable recipes/manuals
                -- triggers on-use spell cast / learning instead of attaching to the mail slot.
                local pickupFn = (C_Container and C_Container.PickupContainerItem) or PickupContainerItem
                if pickupFn and ClickSendMailItemButton then
                    if ClearCursor then pcall(ClearCursor) end
                    local ok = pcall(pickupFn, itm.bag, itm.slot)
                    if ok then
                        pcall(ClickSendMailItemButton, targetSlot)
                        if CursorHasItem and CursorHasItem() then
                            if ClearCursor then pcall(ClearCursor) end
                        else
                            okAttach = true
                        end
                    end
                end

                if not okAttach then
                    if C_Container and C_Container.UseContainerItem then
                        local ok = pcall(C_Container.UseContainerItem, itm.bag, itm.slot)
                        okAttach = ok
                    elseif UseContainerItem then
                        local ok = pcall(UseContainerItem, itm.bag, itm.slot)
                        okAttach = ok
                    end
                end

                if okAttach then
                    table.remove(freeAttachSlots, 1)
                    attachedCount = attachedCount + 1
                    if itm.bagAlloc then
                        table.insert(attachedBagItems, itm.bagAlloc)
                    end
                end
            end
        end
    end

    if attachedCount > 0 then
        self.pendingSendBagDraft = nil
        self.activeMailAutoFillRecipient = chosenGroup.destName
        local finalBagItems = attachedBagItems
        if isAppendingPartials and prevBagDraft and type(prevBagDraft.bags) == "table"
            and NormMailName(prevBagDraft.destName) == NormMailName(chosenGroup.destName) then
            local merged = {}
            for _, oldB in ipairs(prevBagDraft.bags) do table.insert(merged, oldB) end
            for _, newB in ipairs(attachedBagItems) do table.insert(merged, newB) end
            finalBagItems = merged
        end
        if #finalBagItems > 0 then
            self.activeBagMailDraft = {
                destKey = chosenGroup.destKey,
                destName = chosenGroup.destName,
                bags = finalBagItems,
            }
        else
            self.activeBagMailDraft = nil
        end
        local coloredName = self:ColorizePlayerName(chosenGroup.destName, chosenGroup.classFile)
        local postageStr = self:FormatMoney(attachedCount * (self.MAIL_POSTAGE_COPPER or 30), true)
        if isAppendingPartials then
            self:Print(string.format("|cff57d6e8[Mail Router]|r Added %d partial stack(s) for %s (additional postage: %s). Review and click |cff00ff66Send Mail|r.",
                attachedCount, coloredName, postageStr))
        elseif totalSorted > 1 then
            self:Print(string.format("|cff57d6e8[Mail Router]|r Loaded package for %s (%d items, postage: %s) [%d/%d]. Click Auto-Fill again to cycle or |cff00ff66Send Mail|r to send.",
                coloredName, attachedCount, postageStr, chosenIdx, totalSorted))
        else
            self:Print(string.format("|cff57d6e8[Mail Router]|r Loaded package for %s (%d items, postage: %s). Review and click |cff00ff66Send Mail|r.",
                coloredName, attachedCount, postageStr))
        end
        if PlaySound and SOUNDKIT and SOUNDKIT.IG_BACKPACK_OPEN then
            pcall(PlaySound, SOUNDKIT.IG_BACKPACK_OPEN)
        end
    else
        self.activeBagMailDraft = prevBagDraft
        if didClearExisting then
            self.activeMailAutoFillRecipient = nil
        end
        self:Print(string.format("Could not attach items for %s (items may be locked).", chosenGroup.destName))
    end

    if self.UpdateMailAutoFillButton then
        self:UpdateMailAutoFillButton()
    end

    return true, chosenGroup.destName, attachedCount
end

function ForeverAlts:GetLowAltTopUpList()
    local list = {}
    if not ForeverAltsDB or not ForeverAltsDB.characters or not ForeverAltsDB.settings then
        return list
    end

    local floorCopper = tonumber(ForeverAltsDB.settings.altGoldFloorCopper) or 0
    if floorCopper <= 0 then
        return list
    end
    local triggerCopper = self:GetAltGoldTriggerCopper(floorCopper)

    local reserveCopper = tonumber(ForeverAltsDB.settings.altGoldSenderReserveCopper) or 10000
    local postage = self.MAIL_POSTAGE_COPPER or 30
    local senderMoney = (GetMoney and GetMoney()) or 0
    if senderMoney <= reserveCopper then
        return list
    end

    local curFaction = nil
    if UnitFactionGroup then
        local fac = UnitFactionGroup("player")
        if type(fac) == "string" and fac ~= "" then
            curFaction = fac
        end
    end
    local curKey = self.curPlayerKey or (self.GetCharacterKey and self:GetCharacterKey())
    local curChar = curKey and ForeverAltsDB.characters[curKey]
    if not curFaction and curChar and curChar.faction then
        curFaction = curChar.faction
    end

    local curRS, curSF = self:GetCharacterRuleset(curChar)
    if curSF then
        return list
    end

    for k, c in pairs(ForeverAltsDB.characters) do
        if type(c) == "table" and not c.ignored then
            local dispName = c.fullName or c.name or k
            local isSelf = (curKey and k == curKey)
                or self:IsCurrentPlayer(k)
                or self:IsCurrentPlayer(c)
                or self:IsCurrentPlayer(dispName)
            if not isSelf then
                local sameFaction = (not curFaction) or (not c.faction) or (c.faction == curFaction)
                local targetRS, targetSF = self:GetCharacterRuleset(c)
                if sameFaction and not targetSF and (curRS == targetRS) then
                    local altMoney = tonumber(c.money) or 0
                    local transit = tonumber(c.pendingGoldInTransit) or 0
                    if transit > 0 and c.pendingGoldSentAt
                        and (time() - (tonumber(c.pendingGoldSentAt) or 0)) > (30 * 86400) then
                        transit = 0
                    end
                    local effectiveMoney = altMoney + transit
                    local deficit = floorCopper - effectiveMoney
                    if effectiveMoney <= triggerCopper and deficit >= 100 and (senderMoney - deficit - postage) >= reserveCopper then
                        table.insert(list, {
                            key = k,
                            name = dispName,
                            classFile = c.classFile or c.class or "WARRIOR",
                            level = tonumber(c.level) or 1,
                            currentMoney = altMoney,
                            inTransit = transit,
                            deficit = deficit,
                            targetCopper = floorCopper,
                            triggerCopper = triggerCopper,
                        })
                    end
                end
            end
        end
    end

    table.sort(list, function(a, b)
        if a.deficit ~= b.deficit then
            return a.deficit > b.deficit
        end
        return (a.name or "") < (b.name or "")
    end)

    return list
end

function ForeverAlts:FillSendMailGoldTopUp(targetAltKey, isSimulated)
    if InCombatLockdown and InCombatLockdown() then
        self:Print("|cffff4444Cannot auto-fill petty cash mail while in combat.|r")
        return false, "In combat"
    end

    if targetAltKey and self:IsCurrentPlayer(targetAltKey) then
        self:Print("|cffff4444[Mail Router]|r Cannot send petty cash top-up to the currently logged in character.|r")
        return false, "Recipient is current player"
    end

    local isSendMailVisible = SendMailFrame and ((SendMailFrame.IsVisible and SendMailFrame:IsVisible()) or (SendMailFrame.IsShown and SendMailFrame:IsShown()))
    if not isSendMailVisible then
        local mft2 = rawget(_G, "MailFrameTab2")
        local mf = rawget(_G, "MailFrame")
        if mf and ((mf.IsVisible and mf:IsVisible()) or (mf.IsShown and mf:IsShown())) and mft2 then
            if mft2.Click then
                mft2:Click()
            elseif mft2.GetScript and mft2:GetScript("OnClick") then
                mft2:GetScript("OnClick")(mft2)
            end
        end
    end

    isSendMailVisible = SendMailFrame and ((SendMailFrame.IsVisible and SendMailFrame:IsVisible()) or (SendMailFrame.IsShown and SendMailFrame:IsShown()))
    if not isSendMailVisible then
        self:Print("|cffff4444Mailbox Send Mail window is not open.|r")
        return false, "SendMailFrame not visible"
    end

    local list = self:GetLowAltTopUpList()
    if #list == 0 then
        local floorCopper = tonumber(ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.altGoldFloorCopper) or 0
        if floorCopper <= 0 then
            self:Print("|cff57d6e8[Mail Router]|r Petty cash top-up is disabled (/falts topup 1g or /falts topup 50s to enable).")
        else
            local triggerPct = self:GetAltGoldTriggerPct()
            local triggerCopper = self:GetAltGoldTriggerCopper(floorCopper)
            self:Print(string.format("|cff57d6e8[Mail Router]|r No same-faction alts are at/below %s (%d%% of %s) (or sender is below gold reserve).",
                self:FormatMoney(triggerCopper, true), triggerPct, self:FormatMoney(floorCopper, true)))
        end
        if self.UpdateMailAutoFillButton then self:UpdateMailAutoFillButton() end
        return false, "No alts need top-up"
    end

    local chosen = list[1]
    if targetAltKey and targetAltKey ~= "" then
        local qLower = targetAltKey:lower()
        for _, entry in ipairs(list) do
            if entry.key:lower() == qLower or entry.name:lower() == qLower then
                chosen = entry
                break
            end
        end
    elseif self.activeTopUpDraft and #list > 1 then
        local curBoxText = SendMailNameEditBox and SendMailNameEditBox.GetText and SendMailNameEditBox:GetText() or ""
        if curBoxText == self.activeTopUpDraft.name then
            for idx, entry in ipairs(list) do
                if entry.key == self.activeTopUpDraft.key or entry.name == self.activeTopUpDraft.name then
                    chosen = list[(idx % #list) + 1]
                    break
                end
            end
        end
    end

    if self:IsCurrentPlayer(chosen.name) or self:IsCurrentPlayer(chosen.key) then
        self:Print("|cffff4444[Mail Router]|r Cannot route mail to the character currently logged in.|r")
        return false, "Cannot mail to self"
    end

    self.activeMailAutoFillRecipient = nil
    self.activeTopUpDraft = {
        key = chosen.key,
        name = chosen.name,
        amount = chosen.deficit,
        classFile = chosen.classFile,
    }

    if not isSimulated then
        if SendMailNameEditBox then
            SendMailNameEditBox:SetText(chosen.name)
            if SendMailNameEditBox.HighlightText then
                SendMailNameEditBox:HighlightText(0, 0)
            end
            if SendMailNameEditBox.ClearFocus then
                SendMailNameEditBox:ClearFocus()
            end
        end
        if SendMailSubjectEditBox then
            SendMailSubjectEditBox:SetText("ForeverAlts: Petty Cash Top-Up")
        end
        if MoneyInputFrame_SetCopper and SendMailMoney then
            pcall(MoneyInputFrame_SetCopper, SendMailMoney, chosen.deficit)
        elseif SendMailMoneyGold or SendMailMoneySilver or SendMailMoneyCopper then
            local g = math.floor(chosen.deficit / 10000)
            local s = math.floor((chosen.deficit % 10000) / 100)
            local cRem = math.floor(chosen.deficit % 100)
            if SendMailMoneyGold and SendMailMoneyGold.SetText then SendMailMoneyGold:SetText(tostring(g)) end
            if SendMailMoneySilver and SendMailMoneySilver.SetText then SendMailMoneySilver:SetText(tostring(s)) end
            if SendMailMoneyCopper and SendMailMoneyCopper.SetText then SendMailMoneyCopper:SetText(tostring(cRem)) end
        end
    end

    local coloredName = self:ColorizePlayerName(chosen.name, chosen.classFile)
    local amtStr = self:FormatMoney(chosen.deficit, true)
    self:Print(string.format("|cff57d6e8[Mail Router]|r Pre-filled %s petty cash top-up for %s. Review and click |cff00ff66Send Mail|r.",
        amtStr, coloredName))

    if self.UpdateMailAutoFillButton then
        self:UpdateMailAutoFillButton()
    end

    return true, chosen.name, chosen.deficit
end

function ForeverAlts:ConfirmSentGoldTopUp()
    local draft = self.activeTopUpDraft
    self.activeTopUpDraft = nil
    if not draft then
        return false, nil
    end

    if ForeverAltsDB and ForeverAltsDB.characters then
        local char = ForeverAltsDB.characters[draft.key]
        if not char and self.FindCharacter then
            char = self:FindCharacter(draft.name)
        end
        if char then
            char.pendingGoldInTransit = (tonumber(char.pendingGoldInTransit) or 0) + (tonumber(draft.amount) or 0)
            char.pendingGoldSentAt = time()
        end
    end

    if self.UpdateMailAutoFillButton then
        self:UpdateMailAutoFillButton()
    end

    return true, draft
end
