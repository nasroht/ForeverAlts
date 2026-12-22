-- ============================================================================
-- ForeverAlts: Smart Bag Auto-Routing & Who Needs Bag Engine
-- File: modules/bags_routing.lua
-- Extracted from data.lua (Phase 3 Seam 3b).
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

-- ============================================================================
-- Smart Bag Auto-Routing (Carried, Reagent, Bank Slots, Specialty & Sell)
-- ============================================================================
local bagSlotSizeCache = {}

local KNOWN_BAG_SLOTS = {
    -- Standard bags
    [805] = 6,   [4238] = 6,  [4496] = 6,  [4498] = 6,  [5571] = 6,  [5572] = 6, [277977] = 6,
    [4240] = 8,  [4241] = 8,  [4497] = 8,  [5573] = 8,  [5574] = 8,
    [4245] = 10, [4499] = 10, [5575] = 10, [5576] = 10,
    [5764] = 12, [10050] = 12, [10051] = 12,
    [14046] = 14, [254079] = 14,
    [4500] = 16, [14155] = 16, [21841] = 16,
    [14156] = 18, [21843] = 18,
    [21872] = 20,
    -- Specialty bags (Soul, Herb, Enchanting, Quiver/Ammo)
    [22243] = 12, [22244] = 16, [21340] = 20, [21341] = 24, [21342] = 28,
    [22250] = 12, [22251] = 20, [22252] = 24,
    [22246] = 16, [22248] = 20, [22249] = 24,
    [2101] = 6,   [2102] = 6,   [3573] = 8,   [3574] = 8,   [5439] = 8,   [5441] = 8,
    [7278] = 8,   [7279] = 8,   [11362] = 10, [11363] = 10, [7371] = 14,  [7372] = 14,
    [8217] = 16,  [8218] = 16,  [19319] = 18, [19320] = 18,
}

local KNOWN_SPECIALTY_BAGS = {
    [22243] = "soul", [22244] = "soul", [21340] = "soul", [21341] = "soul", [21342] = "soul",
    [22250] = "herb", [22251] = "herb", [22252] = "herb",
    [22246] = "enchanting", [22248] = "enchanting", [22249] = "enchanting",
    [2101] = "ammo", [2102] = "ammo", [3573] = "ammo", [3574] = "ammo", [5439] = "ammo", [5441] = "ammo",
    [7278] = "ammo", [7279] = "ammo", [11362] = "ammo", [11363] = "ammo", [7371] = "ammo", [7372] = "ammo",
    [8217] = "ammo", [8218] = "ammo", [19319] = "ammo", [19320] = "ammo",
}

local BAG_SUBCLASS_SPECS = {
    [1]  = { specKey = "soul",           label = "Soul Bag",           reqType = "class", reqValue = "WARLOCK" },
    [2]  = { specKey = "herb",           label = "Herb Bag",           reqType = "prof",  reqValue = { "Herbalism" } },
    [3]  = { specKey = "enchanting",     label = "Enchanting Bag",     reqType = "prof",  reqValue = { "Enchanting" } },
    [4]  = { specKey = "engineering",    label = "Engineering Bag",    reqType = "prof",  reqValue = { "Engineering" } },
    [5]  = { specKey = "gem",            label = "Gem Bag",            reqType = "prof",  reqValue = { "Jewelcrafting" } },
    [6]  = { specKey = "mining",         label = "Mining Bag",         reqType = "prof",  reqValue = { "Mining" } },
    [7]  = { specKey = "leatherworking", label = "Leatherworking Bag", reqType = "prof",  reqValue = { "Leatherworking", "Skinning" } },
    [8]  = { specKey = "inscription",    label = "Inscription Bag",    reqType = "prof",  reqValue = { "Inscription" } },
    [9]  = { specKey = "fishing",        label = "Tackle Box",         reqType = "prof",  reqValue = { "Fishing" } },
    [10] = { specKey = "cooking",        label = "Cooking Bag",        reqType = "prof",  reqValue = { "Cooking" } },
}

local function ParseBagTooltipMeta(self, itemID, itemLink, bagID, slot)
    if self._isScanningBagTip then
        return nil, false
    end
    self._isScanningBagTip = true
    local parsedSize = nil
    local isBound = false

    local function InspectLine(text)
        if type(text) ~= "string" or text == "" then return end
        local tl = text:lower()
        if tl == "soulbound" or tl:find("soulbound", 1, true)
            or tl:find("binds when picked up", 1, true)
            or tl:find("bind on pickup", 1, true)
            or tl:find("seelengebunden", 1, true)
            or tl:find("lié", 1, true) then
            isBound = true
        end
        if not parsedSize then
            local num = text:match("(%d+)[%s%-]+[Ss]lot")
                or text:match("(%d+)%-?[Pp]latz")
                or text:match("(%d+)%s+[Ee]mplacement")
            if num then
                local n = tonumber(num)
                if n and n >= 2 and n <= 64 then
                    parsedSize = n
                end
            end
        end
    end

    if C_TooltipInfo then
        pcall(function()
            local data = nil
            if bagID ~= nil and slot ~= nil and C_TooltipInfo.GetBagItem then
                data = C_TooltipInfo.GetBagItem(bagID, slot)
            elseif itemID and C_TooltipInfo.GetItemByID then
                data = C_TooltipInfo.GetItemByID(itemID)
            elseif itemLink and C_TooltipInfo.GetHyperlink then
                data = C_TooltipInfo.GetHyperlink(itemLink)
            end
            if data and type(data.lines) == "table" then
                for _, line in ipairs(data.lines) do
                    InspectLine(line.leftText)
                    InspectLine(line.rightText)
                end
            end
        end)
    end

    if (not parsedSize or (bagID ~= nil and slot ~= nil and not isBound)) and self.GetScanTooltip then
        pcall(function()
            local tip = self:GetScanTooltip()
            if tip and tip.ClearLines then
                tip:ClearLines()
                local loaded = false
                if bagID ~= nil and slot ~= nil and tip.SetBagItem then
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
                        local fsL = _G["CLIAltsScanTipTextLeft" .. i]
                        if fsL and fsL.GetText then
                            InspectLine(fsL:GetText())
                        end
                        local fsR = _G["CLIAltsScanTipTextRight" .. i]
                        if fsR and fsR.GetText then
                            InspectLine(fsR:GetText())
                        end
                    end
                end
            end
        end)
    end

    self._isScanningBagTip = false
    return parsedSize, isBound
end

local function ClassifySpecialtyFromNameOrID(self, itemID, name)
    if itemID and KNOWN_SPECIALTY_BAGS[itemID] then
        return KNOWN_SPECIALTY_BAGS[itemID]
    end
    if itemID then
        local rawInst = nil
        if self.GetItemInfoInstant then
            local ok, res = pcall(function() return { self.GetItemInfoInstant(itemID) } end)
            if ok and type(res) == "table" and res[6] then rawInst = res end
        elseif C_Item and C_Item.GetItemInfoInstant then
            local ok, res = pcall(function() return { C_Item.GetItemInfoInstant(itemID) } end)
            if ok and type(res) == "table" and res[6] then rawInst = res end
        end
        if rawInst then
            local cID, subID = rawInst[6], rawInst[7]
            if cID == 11 then return "ammo" end
            if cID == 1 and subID and BAG_SUBCLASS_SPECS[subID] then
                return BAG_SUBCLASS_SPECS[subID].specKey
            end
        end
    end
    if type(name) == "string" and name ~= "" then
        local nl = name:lower()
        if nl:find("soul pouch", 1, true) or nl:find("felcloth bag", 1, true) or nl:find("box of souls", 1, true) then
            return "soul"
        elseif nl:find("herb", 1, true) or nl:find("cenarius", 1, true) or nl:find("mycah", 1, true) then
            return "herb"
        elseif nl:find("enchant", 1, true) then
            return "enchanting"
        elseif nl:find("quiver", 1, true) or nl:find("ammo", 1, true) or nl:find("shot pouch", 1, true) or nl:find("bandolier", 1, true) then
            return "ammo"
        elseif nl:find("toolbox", 1, true) or nl:find("engineering", 1, true) then
            return "engineering"
        elseif nl:find("mining", 1, true) then
            return "mining"
        elseif nl:find("leatherworking", 1, true) or nl:find("trapper", 1, true) then
            return "leatherworking"
        elseif nl:find("tackle box", 1, true) then
            return "fishing"
        end
    end
    return nil
end

function ForeverAlts:GetBagItemInfo(itemIdentifier, itemClassID, itemSubClassID, itemName, itemSubTypeStr, itemLink, bagID, slot, itemEquipLoc)
    local itemID = tonumber(itemIdentifier)
    if not itemID and type(itemIdentifier) == "string" then
        local idMatch = itemIdentifier:match("item:(%d+)")
        if idMatch then itemID = tonumber(idMatch) end
    end
    local classID = itemClassID
    local subclassID = itemSubClassID
    local name = itemName
    local subTypeStr = itemSubTypeStr
    local equipLoc = itemEquipLoc
    local bindType = nil
    local queryTarget = itemID or itemIdentifier

    if queryTarget and (not classID or not name or not bindType) then
        local rawInfo = nil
        if self.GetItemInfo then
            local ok, res = pcall(function() return { self.GetItemInfo(queryTarget) } end)
            if ok and type(res) == "table" and res[1] then rawInfo = res end
        elseif GetItemInfo then
            local ok, res = pcall(function() return { GetItemInfo(queryTarget) } end)
            if ok and type(res) == "table" and res[1] then rawInfo = res end
        end
        if rawInfo and rawInfo[1] then
            name = name or rawInfo[1]
            subTypeStr = subTypeStr or rawInfo[7]
            equipLoc = equipLoc or rawInfo[9]
            classID = classID or rawInfo[12]
            subclassID = subclassID or rawInfo[13]
            bindType = bindType or rawInfo[14]
        end
    end
    if queryTarget and not classID then
        local rawInst = nil
        if self.GetItemInfoInstant then
            local ok, res = pcall(function() return { self.GetItemInfoInstant(queryTarget) } end)
            if ok and type(res) == "table" and res[6] then rawInst = res end
        elseif C_Item and C_Item.GetItemInfoInstant then
            local ok, res = pcall(function() return { C_Item.GetItemInfoInstant(queryTarget) } end)
            if ok and type(res) == "table" and res[6] then rawInst = res end
        elseif GetItemInfoInstant then
            local ok, res = pcall(function() return { GetItemInfoInstant(queryTarget) } end)
            if ok and type(res) == "table" and res[6] then rawInst = res end
        end
        if rawInst and rawInst[6] then
            equipLoc = equipLoc or rawInst[4]
            classID = classID or rawInst[6]
            subclassID = subclassID or rawInst[7]
        end
    end

    if classID ~= 1 and classID ~= 11 and equipLoc ~= "INVTYPE_BAG" then
        return nil
    end

    if not name and type(itemLink) == "string" then
        name = itemLink:match("%[(.-)%]")
    end

    local isBound = (bindType == 1)
    if not isBound and bagID ~= nil and slot ~= nil then
        local itemLocCls = rawget(_G, "ItemLocation")
        if itemLocCls and itemLocCls.CreateFromBagAndSlot and C_Item and C_Item.IsBound then
            local okL, loc = pcall(itemLocCls.CreateFromBagAndSlot, itemLocCls, bagID, slot)
            if okL and loc then
                local okB, bound = pcall(C_Item.IsBound, loc)
                if okB and bound then
                    isBound = true
                end
            end
        end
    end

    local cachedSize = itemID and (bagSlotSizeCache[itemID] or KNOWN_BAG_SLOTS[itemID]) or nil
    local parsedSize, tipBound = ParseBagTooltipMeta(self, itemID, itemLink, bagID, slot)
    if tipBound then
        isBound = true
    end
    local slotSize = parsedSize or cachedSize
    if itemID and slotSize and slotSize > 0 then
        bagSlotSizeCache[itemID] = slotSize
    end

    local bagKind = "standard"
    local specKey, specLabel, reqType, reqValue = nil, nil, nil, nil
    local subLower = type(subTypeStr) == "string" and subTypeStr:lower() or ""
    local nameLower = type(name) == "string" and name:lower() or ""

    if classID == 11 then
        bagKind = "specialty"
        specKey = "ammo"
        specLabel = "Quiver / Ammo Pouch"
        reqType = "class"
        reqValue = "HUNTER"
    elseif (classID == 1 and subclassID == 11)
        or subLower:find("reagent", 1, true)
        or nameLower:find("reagent", 1, true) then
        bagKind = "reagent"
    elseif classID == 1 and subclassID and BAG_SUBCLASS_SPECS[subclassID] then
        local sp = BAG_SUBCLASS_SPECS[subclassID]
        bagKind = "specialty"
        specKey = sp.specKey
        specLabel = sp.label
        reqType = sp.reqType
        reqValue = sp.reqValue
    else
        local inferredSpec = ClassifySpecialtyFromNameOrID(self, itemID, name)
        if inferredSpec then
            bagKind = "specialty"
            specKey = inferredSpec
            if inferredSpec == "ammo" then
                specLabel = "Quiver / Ammo Pouch"
                reqType = "class"
                reqValue = "HUNTER"
            else
                for _, sp in pairs(BAG_SUBCLASS_SPECS) do
                    if sp.specKey == inferredSpec then
                        specLabel = sp.label
                        reqType = sp.reqType
                        reqValue = sp.reqValue
                        break
                    end
                end
            end
        end
    end

    return {
        itemID = itemID,
        name = name or (itemID and ("Bag #" .. tostring(itemID))) or "Bag",
        link = itemLink,
        classID = classID,
        subclassID = subclassID,
        slotSize = slotSize,
        isBound = isBound,
        bagKind = bagKind,
        specKey = specKey,
        specLabel = specLabel,
        reqType = reqType,
        reqValue = reqValue,
    }
end

local function IsCharEligibleForSpecialty(self, char, reqType, reqValue)
    if not char or not reqType then return false end
    if reqType == "class" then
        return (char.classFile == reqValue) or (char.class == reqValue)
    elseif reqType == "prof" and type(reqValue) == "table" then
        if not char.professions then return false end
        local lists = { char.professions.primary, char.professions.secondary }
        for _, pList in ipairs(lists) do
            if type(pList) == "table" then
                for _, prof in ipairs(pList) do
                    local pName = type(prof) == "table" and prof.name or prof
                    for _, wanted in ipairs(reqValue) do
                        if self:ProfessionsMatch(pName, wanted) then
                            return true
                        end
                    end
                end
            end
        end
    end
    return false
end

local function ApplyVirtualBagEquip(state, entry, matchKind)
    if not state or not entry then return end
    local sz = tonumber(entry.slotSize) or 0
    if sz <= 0 then return end
    local kind = entry.bagKind
    local mk = matchKind or entry.matchKind

    if kind == "reagent" then
        if state.hasReagentSlot and sz > (state.reagent or 0) then
            state.reagent = sz
        end
    elseif kind == "specialty" and entry.specKey then
        if sz > (state.specialties[entry.specKey] or 0) then
            state.specialties[entry.specKey] = sz
        end
        if mk == "carried_missing" or mk == "specialty_missing" or mk == nil then
            for idx, v in ipairs(state.carried) do
                if v == 0 then
                    state.carried[idx] = sz
                    state.carriedSpecs[idx] = entry.specKey
                    return
                end
            end
        end
    elseif kind == "standard" then
        if mk == "carried_missing" or mk == "carried_upgrade" or mk == nil then
            local emptyIdx, minIdx, minSz = nil, nil, nil
            for idx, v in ipairs(state.carried) do
                if v == 0 and not emptyIdx then
                    emptyIdx = idx
                elseif v > 0 and not state.carriedSpecs[idx] and (not minSz or v < minSz) then
                    minSz = v
                    minIdx = idx
                end
            end
            if emptyIdx and (mk == "carried_missing" or mk == nil) then
                state.carried[emptyIdx] = sz
                return
            elseif minIdx and sz > minSz and (mk == "carried_upgrade" or mk == nil) then
                state.carried[minIdx] = sz
                return
            end
        end
        if mk == "bank_missing" or mk == "bank_upgrade" or mk == nil then
            local emptyIdx, minIdx, minSz = nil, nil, nil
            for idx, v in ipairs(state.bankBags) do
                if v == 0 and not emptyIdx then
                    emptyIdx = idx
                elseif v > 0 and not state.bankSpecs[idx] and (not minSz or v < minSz) then
                    minSz = v
                    minIdx = idx
                end
            end
            if emptyIdx and (mk == "bank_missing" or mk == nil) then
                state.bankBags[emptyIdx] = sz
                return
            elseif minIdx and sz > minSz and (mk == "bank_upgrade" or mk == nil) then
                state.bankBags[minIdx] = sz
                return
            end
        end
    end
end

local function BuildSingleVirtualBagState(self, char, bagMeta)
    local b = bagMeta or (char and char.bags)
    local carriedRaw = (b and type(b.carried) == "table") and b.carried or {}
    local bankRaw = (b and type(b.bankBags) == "table") and b.bankBags or {}
    local state = {
        char = char,
        carried = {},
        carriedSpecs = {},
        carriedScanned = (#carriedRaw > 0),
        hasReagentSlot = false,
        reagent = 0,
        bankBags = {},
        bankSpecs = {},
        specialties = {},
    }

    for i, slotEntry in ipairs(carriedRaw) do
        local sz = tonumber(slotEntry.size) or 0
        if sz < 0 then sz = 0 end
        local isBP = (slotEntry.tag == "BP") or (slotEntry.bagID == 0) or (i == 1 and slotEntry.tag == nil)
        local isReagent = (slotEntry.tag == "R")
        if isReagent then
            state.hasReagentSlot = true
            state.reagent = sz
        elseif not isBP then
            local spec = (sz > 0) and ClassifySpecialtyFromNameOrID(self, slotEntry.itemID, slotEntry.name) or nil
            table.insert(state.carried, sz)
            state.carriedSpecs[#state.carried] = spec
            if spec and sz > (state.specialties[spec] or 0) then
                state.specialties[spec] = sz
            end
        end
    end

    for _, slotEntry in ipairs(bankRaw) do
        if not slotEntry.locked and not slotEntry.isBase then
            local sz = tonumber(slotEntry.size) or 0
            if sz < 0 then sz = 0 end
            local spec = (sz > 0) and ClassifySpecialtyFromNameOrID(self, slotEntry.itemID, slotEntry.name) or nil
            table.insert(state.bankBags, sz)
            state.bankSpecs[#state.bankBags] = spec
            if spec and sz > (state.specialties[spec] or 0) then
                state.specialties[spec] = sz
            end
        end
    end

    if char and type(char.pendingBagsInTransit) == "table" then
        local nowTs = time()
        for _, pEntry in ipairs(char.pendingBagsInTransit) do
            if type(pEntry) == "table" and (not pEntry.sentAt or (nowTs - (tonumber(pEntry.sentAt) or 0)) <= (30 * 86400)) then
                ApplyVirtualBagEquip(state, pEntry, pEntry.matchKind)
            end
        end
    end

    return state
end

function ForeverAlts:CreateVirtualBagStates(opts)
    local states = {}
    if not ForeverAltsDB or not ForeverAltsDB.characters then
        return states
    end
    for k, c in pairs(ForeverAltsDB.characters) do
        if type(c) == "table" then
            local isSelf = self:IsCurrentPlayer(k) or self:IsCurrentPlayer(c)
            local bagMeta = c.bags
            if isSelf and (not bagMeta or type(bagMeta.carried) ~= "table" or #bagMeta.carried == 0) and self.CollectBagMetadata then
                bagMeta = self:CollectBagMetadata(c.bags, false)
            end
            states[k] = BuildSingleVirtualBagState(self, c, bagMeta)
        end
    end
    local draft = self.activeBagMailDraft
    if not (opts and opts.ignoreStagedDraft) and draft and type(draft.bags) == "table" and self.HasAnySendMailAttachment and self:HasAnySendMailAttachment() then
        local st = draft.destKey and states[draft.destKey] or nil
        if not st and draft.destName then
            local dBase = tostring(draft.destName):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)")
            for _, cand in pairs(states) do
                if cand.char and cand.char.name then
                    local cBase = tostring(cand.char.name):lower():match("^([^%-]+)")
                    if dBase and cBase and dBase == cBase then
                        st = cand
                        break
                    end
                end
            end
        end
        if st then
            for _, alloc in ipairs(draft.bags) do
                ApplyVirtualBagEquip(st, alloc, alloc.matchKind)
            end
        end
    end
    return states
end

local function FindSmallestUpgradeSlot(slots, specs, bagSize)
    local emptyIdx = nil
    local minSize = nil
    for idx, sz in ipairs(slots) do
        if sz == 0 and not emptyIdx then
            emptyIdx = idx
        elseif sz > 0 and not specs[idx] and sz < bagSize and (not minSize or sz < minSize) then
            minSize = sz
        end
    end
    return emptyIdx ~= nil, minSize
end

local function GetCohortSortRank(tier)
    if tier == "CORE" then return 1 end
    if tier == "RESERVE" then return 2 end
    if tier == "BANK" then return 4 end
    return 3
end

function ForeverAlts:ResolveBagDestination(bagInfo, virtualStates, mutate)
    if not bagInfo or bagInfo.isBound or not bagInfo.slotSize or bagInfo.slotSize <= 0 then
        return nil
    end
    local states = virtualStates or self:CreateVirtualBagStates()
    local S = bagInfo.slotSize

    -- Locate current player's virtual state (never auto-mail if bag is an upgrade for self)
    local selfState = nil
    for k, st in pairs(states) do
        if self:IsCurrentPlayer(k) or self:IsCurrentPlayer(st.char) then
            selfState = st
            break
        end
    end
    if not selfState and self.CollectBagMetadata then
        selfState = BuildSingleVirtualBagState(self, nil, self:CollectBagMetadata(nil, false))
    end

    local function CollectEligibleAlts()
        local out = {}
        for k, st in pairs(states) do
            local c = st.char
            if c and st ~= selfState and not c.hidden and st.carriedScanned
                and self:IsMailCandidate(c) then
                table.insert(out, { key = k, state = st, char = c })
            end
        end
        return out
    end

    -- Prefer CORE > RESERVE > BANK when enabled via /falts whoneedsbag cohort on
    local preferCohort = self:IsBagPreferCohortEnabled()
    local function SortMatches(matches)
        table.sort(matches, function(a, b)
            if preferCohort then
                local ca = GetCohortSortRank(a.char.tier)
                local cb = GetCohortSortRank(b.char.tier)
                if ca ~= cb then return ca < cb end
            end
            local lvlA = tonumber(a.char.level) or 1
            local lvlB = tonumber(b.char.level) or 1
            if lvlA ~= lvlB then return lvlA > lvlB end
            if a.curSize ~= b.curSize then return a.curSize < b.curSize end
            return (a.char.name or "") < (b.char.name or "")
        end)
    end

    local function MakeAltResult(winner, matchKind, reason)
        if mutate then
            ApplyVirtualBagEquip(winner.state, bagInfo, matchKind)
        end
        return {
            destKey = winner.key,
            destChar = winner.char,
            destName = winner.char.name or "Unknown",
            classFile = winner.char.classFile,
            tier = winner.char.tier or "UNASSIGNED",
            reason = reason,
            category = "Bag",
            isCurrentPlayer = false,
            bagAlloc = {
                bagKind = bagInfo.bagKind,
                slotSize = S,
                specKey = bagInfo.specKey,
                matchKind = matchKind,
            },
        }
    end

    local function FallbackToBankMule()
        local mule = self:FindBankMule()
        if mule and self:IsMailCandidate(mule) then
            return {
                destChar = mule,
                destName = mule.name or "Unknown",
                classFile = mule.classFile,
                tier = mule.tier or "UNASSIGNED",
                reason = "Bank Mule (Sell Bag)",
                category = "Bag",
                isCurrentPlayer = false,
            }
        end
        return nil
    end

    local eligible = CollectEligibleAlts()

    -- 1. Reagent Bags
    if bagInfo.bagKind == "reagent" then
        if selfState and selfState.carriedScanned and selfState.hasReagentSlot and (selfState.reagent or 0) < S then
            if mutate then ApplyVirtualBagEquip(selfState, bagInfo, "reagent") end
            return nil
        end
        local missing, upgrades = {}, {}
        for _, entry in ipairs(eligible) do
            if entry.state.hasReagentSlot then
                local rSz = entry.state.reagent or 0
                if rSz == 0 then
                    entry.curSize = 0
                    table.insert(missing, entry)
                elseif rSz < S then
                    entry.curSize = rSz
                    table.insert(upgrades, entry)
                end
            end
        end
        if #missing > 0 then
            SortMatches(missing)
            return MakeAltResult(missing[1], "reagent_missing", string.format("Bag Missing (Reagent %d-Slot)", S))
        elseif #upgrades > 0 then
            SortMatches(upgrades)
            return MakeAltResult(upgrades[1], "reagent_upgrade", string.format("Bag Upgrade (Reagent %d->%d)", upgrades[1].curSize, S))
        end
        return FallbackToBankMule()
    end

    -- 2. Specialty Bags (Soul, Herb, Enchanting, Quiver/Ammo, etc.)
    if bagInfo.bagKind == "specialty" and bagInfo.specKey then
        if selfState and selfState.carriedScanned and IsCharEligibleForSpecialty(self, selfState.char, bagInfo.reqType, bagInfo.reqValue) then
            local selfSpecSz = selfState.specialties[bagInfo.specKey] or 0
            if selfSpecSz < S then
                if mutate then ApplyVirtualBagEquip(selfState, bagInfo, "specialty") end
                return nil
            end
        end
        local missing, upgrades = {}, {}
        for _, entry in ipairs(eligible) do
            if IsCharEligibleForSpecialty(self, entry.char, bagInfo.reqType, bagInfo.reqValue) then
                local curSz = entry.state.specialties[bagInfo.specKey]
                if not curSz then
                    entry.curSize = 0
                    table.insert(missing, entry)
                elseif curSz < S then
                    entry.curSize = curSz
                    table.insert(upgrades, entry)
                end
            end
        end
        local label = bagInfo.specLabel or "Specialty Bag"
        if #missing > 0 then
            SortMatches(missing)
            return MakeAltResult(missing[1], "specialty_missing", string.format("Bag Missing (%s %d)", label, S))
        elseif #upgrades > 0 then
            SortMatches(upgrades)
            return MakeAltResult(upgrades[1], "specialty_upgrade", string.format("Bag Upgrade (%s %d->%d)", label, upgrades[1].curSize, S))
        end
        return FallbackToBankMule()
    end

    -- 3. Standard Bags (Carried Missing -> Carried Upgrade -> Bank Missing -> Bank Upgrade -> Bank Mule Sell)
    if selfState and selfState.carriedScanned then
        local selfMissing, selfMinCarried = FindSmallestUpgradeSlot(selfState.carried, selfState.carriedSpecs, S)
        if selfMissing or selfMinCarried then
            if mutate then ApplyVirtualBagEquip(selfState, bagInfo, selfMissing and "carried_missing" or "carried_upgrade") end
            return nil
        end
    end

    local cMissing, cUpgrades = {}, {}
    for _, entry in ipairs(eligible) do
        local hasMissing, minSz = FindSmallestUpgradeSlot(entry.state.carried, entry.state.carriedSpecs, S)
        if hasMissing then
            entry.curSize = 0
            table.insert(cMissing, entry)
        elseif minSz then
            entry.curSize = minSz
            table.insert(cUpgrades, entry)
        end
    end
    if #cMissing > 0 then
        SortMatches(cMissing)
        return MakeAltResult(cMissing[1], "carried_missing", string.format("Bag Missing (%d-Slot)", S))
    elseif #cUpgrades > 0 then
        SortMatches(cUpgrades)
        return MakeAltResult(cUpgrades[1], "carried_upgrade", string.format("Bag Upgrade (%d->%d)", cUpgrades[1].curSize, S))
    end

    if selfState and #selfState.bankBags > 0 then
        local selfBankMissing, selfMinBank = FindSmallestUpgradeSlot(selfState.bankBags, selfState.bankSpecs, S)
        if selfBankMissing or selfMinBank then
            if mutate then ApplyVirtualBagEquip(selfState, bagInfo, selfBankMissing and "bank_missing" or "bank_upgrade") end
            return nil
        end
    end

    local bMissing, bUpgrades = {}, {}
    for _, entry in ipairs(eligible) do
        if #entry.state.bankBags > 0 then
            local hasMissing, minSz = FindSmallestUpgradeSlot(entry.state.bankBags, entry.state.bankSpecs, S)
            if hasMissing then
                entry.curSize = 0
                table.insert(bMissing, entry)
            elseif minSz then
                entry.curSize = minSz
                table.insert(bUpgrades, entry)
            end
        end
    end
    if #bMissing > 0 then
        SortMatches(bMissing)
        return MakeAltResult(bMissing[1], "bank_missing", string.format("Bank Bag Missing (%d-Slot)", S))
    elseif #bUpgrades > 0 then
        SortMatches(bUpgrades)
        return MakeAltResult(bUpgrades[1], "bank_upgrade", string.format("Bank Bag Upgrade (%d->%d)", bUpgrades[1].curSize, S))
    end

    return FallbackToBankMule()
end

function ForeverAlts:IsBagPreferCohortEnabled()
    return (ForeverAltsDB and ForeverAltsDB.settings and ForeverAltsDB.settings.bagPreferCohort == true) or false
end

function ForeverAlts:ToggleBagPreferCohort(enable)
    if not ForeverAltsDB then ForeverAltsDB = {} end
    if not ForeverAltsDB.settings then ForeverAltsDB.settings = {} end
    if enable == nil then
        ForeverAltsDB.settings.bagPreferCohort = not self:IsBagPreferCohortEnabled()
    else
        ForeverAltsDB.settings.bagPreferCohort = (enable == true)
    end
    return ForeverAltsDB.settings.bagPreferCohort
end

function ForeverAlts:GetPendingBagTransitSummary(char)
    if not char or type(char.pendingBagsInTransit) ~= "table" then
        return 0, {}
    end
    local nowTs = time()
    local items = {}
    for _, entry in ipairs(char.pendingBagsInTransit) do
        if type(entry) == "table" and (not entry.sentAt or (nowTs - (tonumber(entry.sentAt) or 0)) <= (30 * 86400)) then
            table.insert(items, entry)
        end
    end
    return #items, items
end

function ForeverAlts:GetWhoNeedsBagList(sizeOrBagInfo, opts)
    local options = opts or {}
    local bagInfo
    if type(sizeOrBagInfo) == "table" then
        bagInfo = sizeOrBagInfo
    else
        local sz = tonumber(sizeOrBagInfo)
        if not sz or sz <= 0 then
            sz = 10
        end
        bagInfo = { bagKind = "standard", slotSize = sz }
    end

    local S = tonumber(bagInfo.slotSize) or 0
    if S <= 0 then return { selfUpgrade = nil, alts = {}, fallbackMule = nil, slotSize = 0 } end

    local states = options.virtualStates or self:CreateVirtualBagStates()
    local preferCohort = (options.preferCohort ~= nil) and options.preferCohort or self:IsBagPreferCohortEnabled()

    local selfState = nil
    for k, st in pairs(states) do
        if self:IsCurrentPlayer(k) or self:IsCurrentPlayer(st.char) then
            selfState = st
            break
        end
    end
    if not selfState and self.CollectBagMetadata then
        selfState = BuildSingleVirtualBagState(self, nil, self:CollectBagMetadata(nil, false))
    end

    local selfUpgrade = nil
    if selfState and selfState.carriedScanned then
        if bagInfo.bagKind == "reagent" then
            if selfState.hasReagentSlot and (selfState.reagent or 0) < S then
                selfUpgrade = { curSize = selfState.reagent or 0, newSize = S, label = (selfState.reagent or 0) == 0 and "Empty Reagent" or string.format("Reagent %d->%d", selfState.reagent, S) }
            end
        elseif bagInfo.bagKind == "specialty" and bagInfo.specKey then
            if IsCharEligibleForSpecialty(self, selfState.char, bagInfo.reqType, bagInfo.reqValue) then
                local curSz = selfState.specialties[bagInfo.specKey] or 0
                if curSz < S then
                    selfUpgrade = { curSize = curSz, newSize = S, label = curSz == 0 and ("Empty " .. (bagInfo.specLabel or "Specialty")) or string.format("%s %d->%d", bagInfo.specLabel or "Specialty", curSz, S) }
                end
            end
        else
            local selfMissing, selfMinCarried = FindSmallestUpgradeSlot(selfState.carried, selfState.carriedSpecs, S)
            if selfMissing then
                selfUpgrade = { curSize = 0, newSize = S, label = string.format("Empty->%d", S) }
            elseif selfMinCarried then
                selfUpgrade = { curSize = selfMinCarried, newSize = S, label = string.format("%d->%d", selfMinCarried, S) }
            elseif #selfState.bankBags > 0 then
                local selfBankMissing, selfMinBank = FindSmallestUpgradeSlot(selfState.bankBags, selfState.bankSpecs, S)
                if selfBankMissing then
                    selfUpgrade = { curSize = 0, newSize = S, label = string.format("Bank Empty->%d", S) }
                elseif selfMinBank then
                    selfUpgrade = { curSize = selfMinBank, newSize = S, label = string.format("Bank %d->%d", selfMinBank, S) }
                end
            end
        end
    end

    local matches = {}
    for k, st in pairs(states) do
        local c = st.char
        if c and st ~= selfState and not c.hidden and st.carriedScanned and self:IsMailCandidate(c) then
            local bucket = nil
            local curSize = nil
            local label = nil
            if bagInfo.bagKind == "reagent" then
                if st.hasReagentSlot then
                    local rSz = st.reagent or 0
                    if rSz == 0 then
                        bucket, curSize, label = 1, 0, "empty reagent slot"
                    elseif rSz < S then
                        bucket, curSize, label = 2, rSz, string.format("Reagent %d->%d", rSz, S)
                    end
                end
            elseif bagInfo.bagKind == "specialty" and bagInfo.specKey then
                if IsCharEligibleForSpecialty(self, c, bagInfo.reqType, bagInfo.reqValue) then
                    local sSz = st.specialties[bagInfo.specKey]
                    local sName = bagInfo.specLabel or "Specialty"
                    if not sSz then
                        bucket, curSize, label = 1, 0, "missing " .. sName
                    elseif sSz < S then
                        bucket, curSize, label = 2, sSz, string.format("%s %d->%d", sName, sSz, S)
                    end
                end
            else
                local hasMissing, minSz = FindSmallestUpgradeSlot(st.carried, st.carriedSpecs, S)
                if hasMissing then
                    bucket, curSize, label = 1, 0, "empty slot"
                elseif minSz then
                    bucket, curSize, label = 2, minSz, string.format("%d->%d", minSz, S)
                elseif #st.bankBags > 0 then
                    local bMissing, bMin = FindSmallestUpgradeSlot(st.bankBags, st.bankSpecs, S)
                    if bMissing then
                        bucket, curSize, label = 3, 0, "empty bank slot"
                    elseif bMin then
                        bucket, curSize, label = 4, bMin, string.format("bank %d->%d", bMin, S)
                    end
                end
            end

            if bucket then
                table.insert(matches, {
                    key = k,
                    char = c,
                    name = c.name or "Unknown",
                    classFile = c.classFile,
                    tier = c.tier or "UNASSIGNED",
                    bucket = bucket,
                    curSize = curSize or 0,
                    newSize = S,
                    label = label,
                })
            end
        end
    end

    table.sort(matches, function(a, b)
        if a.bucket ~= b.bucket then return a.bucket < b.bucket end
        if preferCohort then
            local ca = GetCohortSortRank(a.tier)
            local cb = GetCohortSortRank(b.tier)
            if ca ~= cb then return ca < cb end
        end
        local lvlA = tonumber(a.char.level) or 1
        local lvlB = tonumber(b.char.level) or 1
        if lvlA ~= lvlB then return lvlA > lvlB end
        if a.curSize ~= b.curSize then return a.curSize < b.curSize end
        return a.name < b.name
    end)

    local mule = self:FindBankMule()
    if mule and not self:IsMailCandidate(mule) then
        mule = nil
    end

    return {
        slotSize = S,
        selfUpgrade = selfUpgrade,
        alts = matches,
        fallbackMule = mule,
    }
end

function ForeverAlts:AddWhoNeedsBagInfoToTooltip(tooltip, itemIdentifier, itemLink, bagID, slot)
    if self.IsFeatureEnabled and not self:IsFeatureEnabled("showWhoNeedsBagTooltips") then
        return false
    end
    if not tooltip or not tooltip.AddLine or not tooltip.AddDoubleLine then
        return false
    end
    local bagInfo = self:GetBagItemInfo(itemIdentifier, nil, nil, nil, nil, itemLink, bagID, slot, nil)
    if not bagInfo or bagInfo.isBound or not bagInfo.slotSize or bagInfo.slotSize <= 0 then
        return false
    end

    local res = self:GetWhoNeedsBagList(bagInfo)
    if not res then return false end

    if res.selfUpgrade then
        tooltip:AddDoubleLine("|cff57d6e8[Who Needs Bag]|r Keep for:", string.format("|cff00ff66You (%s) — held by Auto-Fill|r", res.selfUpgrade.label))
        if #res.alts > 0 then
            local top = res.alts[1]
            local extra = (#res.alts > 1) and string.format(" +%d more", #res.alts - 1) or ""
            tooltip:AddDoubleLine(" ", string.format("|cff8896abNext alt: %s (%s)%s|r", top.name, top.label, extra))
        end
        return true
    end

    if #res.alts > 0 then
        local winner = res.alts[1]
        local _, _, _, cHex = self:GetClassColor(winner.classFile)
        cHex = cHex or "55e39a"
        local moreStr = (#res.alts > 1) and string.format(" · +%d more", #res.alts - 1) or ""
        tooltip:AddDoubleLine(
            "|cff57d6e8[Who Needs Bag]|r Send to:",
            string.format("|cff%s%s|r (|cffffd700%s|r%s)", cHex, winner.name, winner.label, moreStr)
        )
        if #res.alts > 1 then
            local nextNames = {}
            for i = 2, math.min(#res.alts, 4) do
                table.insert(nextNames, res.alts[i].name)
            end
            if #res.alts > 4 then
                table.insert(nextNames, "+" .. (#res.alts - 4))
            end
            tooltip:AddDoubleLine(" ", "|cff8896abAlso needs: " .. table.concat(nextNames, ", ") .. "|r")
        end
        return true
    end

    if res.fallbackMule then
        local _, _, _, cHex = self:GetClassColor(res.fallbackMule.classFile)
        cHex = cHex or "55e39a"
        tooltip:AddDoubleLine(
            "|cff57d6e8[Who Needs Bag]|r Bank Sale:",
            string.format("|cff%s%s|r (|cff8896aball alts %d+|r)", cHex, res.fallbackMule.name or "Bank", res.slotSize)
        )
        return true
    end

    return false
end

function ForeverAlts:PrintWhoNeedsBag(arg)
    local trimmed = (arg or ""):match("^%s*(.-)%s*$")
    local lower = trimmed:lower()

    if lower == "cohort" or lower:match("^cohort%s+") then
        local sub = lower:match("^cohort%s+(%S+)")
        local enabled
        if sub == "on" or sub == "1" or sub == "true" then
            enabled = self:ToggleBagPreferCohort(true)
        elseif sub == "off" or sub == "0" or sub == "false" then
            enabled = self:ToggleBagPreferCohort(false)
        else
            enabled = self:ToggleBagPreferCohort()
        end
        self:Print(string.format("|cff57d6e8[Who Needs Bag]|r Prefer CORE > RESERVE > BANK cohort priority: %s.",
            enabled and "|cff00ff66ON|r" or "|cffffb547OFF (level first)|r"))
        if self.RenderBagsPanel then self:RenderBagsPanel() end
        return enabled
    end

    local sz = tonumber(lower) or 10
    if sz < 4 then sz = 4 elseif sz > 64 then sz = 64 end
    local res = self:GetWhoNeedsBagList(sz)
    self:Print(string.format("|cff57d6e8[Who Needs Bag]|r Priority for a |cffffd700%d-slot bag|r%s:",
        sz, self:IsBagPreferCohortEnabled() and " (cohort priority)" or " (level first)"))

    if res.selfUpgrade then
        self:Print(string.format("  |cff00ff66You|r — %s (held by Auto-Fill)", res.selfUpgrade.label))
    end
    if #res.alts == 0 and not res.selfUpgrade then
        if res.fallbackMule then
            self:Print(string.format("  No alts need a %d-slot bag. Excess routes to |cffffd700%s|r for sale.", sz, res.fallbackMule.name or "Bank"))
        else
            self:Print(string.format("  No scanned alts need a %d-slot bag.", sz))
        end
        return res
    end
    for i = 1, math.min(#res.alts, 10) do
        local m = res.alts[i]
        local cName = self.ColorizePlayerName and self:ColorizePlayerName(m.name, m.classFile) or m.name
        local inMail = self:GetPendingBagTransitSummary(m.char)
        local mailTag = (inMail > 0) and string.format(" |cff57d6e8(+%d in mail)|r", inMail) or ""
        self:Print(string.format("  %d. %s (Lv %d) — %s%s", i, cName, tonumber(m.char.level) or 1, m.label, mailTag))
    end
    return res
end

function ForeverAlts:HasAnySendMailAttachment()
    if not GetSendMailItem then return false end
    local maxAttach = ATTACHMENTS_MAX_SEND or 12
    for i = 1, maxAttach do
        if GetSendMailItem(i) ~= nil then
            return true
        end
    end
    return false
end

function ForeverAlts:ClearSendMailAttachments()
    if not GetSendMailItem then return true end
    local maxAttach = ATTACHMENTS_MAX_SEND or 12
    if ClearCursor then pcall(ClearCursor) end
    for i = 1, maxAttach do
        if GetSendMailItem(i) ~= nil and ClickSendMailItemButton then
            pcall(ClickSendMailItemButton, i, true)
            if CursorHasItem and CursorHasItem() and ClearCursor then
                pcall(ClearCursor)
            end
        end
    end
    if self:HasAnySendMailAttachment() and ClearSendMail then
        pcall(ClearSendMail)
    end
    return not self:HasAnySendMailAttachment()
end

function ForeverAlts:CaptureOutgoingBagMailDraft(recipient)
    if not recipient or recipient == "" then
        return false, nil
    end
    local maxAttach = ATTACHMENTS_MAX_SEND or 12
    local captured = {}
    local activeDraft = self.activeBagMailDraft
    local usedDraftIdx = {}
    local activeMatchesRecipient = false
    if activeDraft and type(activeDraft.bags) == "table" then
        local rBase = tostring(recipient):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)")
        local dBase = activeDraft.destName and tostring(activeDraft.destName):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)")
        local kBase = activeDraft.destKey and tostring(activeDraft.destKey):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)")
        if rBase and (rBase == dBase or rBase == kBase) then
            activeMatchesRecipient = true
        end
    end

    for i = 1, maxAttach do
        local link = GetSendMailItemLink and GetSendMailItemLink(i) or nil
        local itmName, itmID = nil, nil
        if GetSendMailItem then
            itmName, itmID = GetSendMailItem(i)
        end
        local idArg = link or (type(itmID) == "number" and itmID > 0 and itmID) or nil
        if idArg then
            local bagInfo = self:GetBagItemInfo(idArg, nil, nil, type(itmName) == "string" and itmName or nil, nil, link, nil, nil, nil)
            if bagInfo and bagInfo.slotSize and bagInfo.slotSize > 0 then
                local matchedKind = nil
                if activeMatchesRecipient then
                    for dIdx, dAlloc in ipairs(activeDraft.bags) do
                        if not usedDraftIdx[dIdx] and dAlloc.bagKind == bagInfo.bagKind and dAlloc.slotSize == bagInfo.slotSize then
                            usedDraftIdx[dIdx] = true
                            matchedKind = dAlloc.matchKind
                            break
                        end
                    end
                end
                table.insert(captured, {
                    bagKind = bagInfo.bagKind,
                    slotSize = bagInfo.slotSize,
                    specKey = bagInfo.specKey,
                    matchKind = matchedKind,
                })
            end
        end
    end

    if #captured > 0 then
        local destChar = self.FindCharacter and self:FindCharacter(recipient)
        self.pendingSendBagDraft = {
            destKey = destChar and (destChar.key or destChar.fullName) or nil,
            destName = (destChar and destChar.name) or recipient,
            bags = captured,
        }
        return true, self.pendingSendBagDraft
    end
    return false, nil
end

local function TargetMatchesBagDraft(target, draftObj)
    if not draftObj then return false end
    if not target or target == "" then return true end
    local sBase = tostring(target):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)")
    if not sBase then return true end
    local dNameBase = draftObj.destName and tostring(draftObj.destName):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)")
    local dKeyBase = draftObj.destKey and tostring(draftObj.destKey):gsub("^%s+", ""):gsub("%s+$", ""):lower():match("^([^%-]+)")
    return (dNameBase == sBase) or (dKeyBase == sBase)
end

function ForeverAlts:ConfirmSentBagMail(sentTarget)
    local draft = nil
    if TargetMatchesBagDraft(sentTarget, self.pendingSendBagDraft) then
        draft = self.pendingSendBagDraft
    elseif TargetMatchesBagDraft(sentTarget, self.activeBagMailDraft) then
        draft = self.activeBagMailDraft
    end
    self.pendingSendBagDraft = nil
    self.activeBagMailDraft = nil
    if not draft or not draft.bags or #draft.bags == 0 then
        return false, nil
    end

    if ForeverAltsDB and ForeverAltsDB.characters then
        local char = (draft.destKey and ForeverAltsDB.characters[draft.destKey]) or nil
        if not char and self.FindCharacter then
            char = self:FindCharacter(draft.destName)
        end
        if char then
            char.pendingBagsInTransit = char.pendingBagsInTransit or {}
            local nowTs = time()
            for _, alloc in ipairs(draft.bags) do
                table.insert(char.pendingBagsInTransit, {
                    bagKind = alloc.bagKind,
                    slotSize = alloc.slotSize,
                    specKey = alloc.specKey,
                    matchKind = alloc.matchKind,
                    sentAt = nowTs,
                })
            end
        end
    end

    return true, draft
end
