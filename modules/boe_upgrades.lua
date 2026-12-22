-- ============================================================================
-- ForeverAlts: Retro Alt Tracker
-- File: modules/boe_upgrades.lua
-- Clean-room BoE gear upgrade indicator & alt mail routing.
-- STRICTLY compares item level (iLvl) after lightweight class/armor/weapon
-- and obvious primary-stat mismatch filters (no stat weighting).
-- Supports current ("now") and future-level upgrades, plus in-transit guards.
-- ============================================================================

local addonName, addonTable = ...
local ForeverAlts = addonTable or _G["ForeverAlts"] or _G["CLIAlts"] or {}
_G["ForeverAlts"] = ForeverAlts
_G["CLIAlts"] = ForeverAlts

local MAIL_EXPIRY_SECS = 30 * 86400
local MAX_TOOLTIP_ALTS = 3

-- Slots 1..18 excluding Shirt (4) and Tabard (19)
local SCANNED_EQUIP_SLOTS = {
    1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18
}

local EQUIP_LOC_TO_SLOTS = {
    INVTYPE_HEAD           = { 1 },
    INVTYPE_NECK           = { 2 },
    INVTYPE_SHOULDER       = { 3 },
    INVTYPE_CHEST          = { 5 },
    INVTYPE_ROBE           = { 5 },
    INVTYPE_WAIST          = { 6 },
    INVTYPE_LEGS           = { 7 },
    INVTYPE_FEET           = { 8 },
    INVTYPE_WRIST          = { 9 },
    INVTYPE_HAND           = { 10 },
    INVTYPE_FINGER         = { 11, 12 },
    INVTYPE_TRINKET        = { 13, 14 },
    INVTYPE_CLOAK          = { 15 },
    INVTYPE_WEAPON         = { 16, 17 },
    INVTYPE_2HWEAPON       = { 16 },
    INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND  = { 17 },
    INVTYPE_SHIELD         = { 17 },
    INVTYPE_HOLDABLE       = { 17 },
    INVTYPE_RANGED         = { 18 },
    INVTYPE_RANGEDRIGHT    = { 18 },
    INVTYPE_THROWN         = { 18 },
    INVTYPE_RELIC          = { 18 },
}

-- Classes that can dual-wield 1H weapons (for INVTYPE_WEAPON off-hand check)
local DUAL_WIELD_CLASSES = {
    WARRIOR = true,
    ROGUE   = true,
    HUNTER  = true,
}

-- Armor subclasses (Enum.ItemArmorSubclass): 1=Cloth, 2=Leather, 3=Mail, 4=Plate, 6=Shield
local CLASS_CAN_USE_SHIELD = {
    WARRIOR = true,
    PALADIN = true,
    SHAMAN  = true,
}

-- Weapon subclasses (Enum.ItemWeaponSubclass):
-- 0=1HAxe, 1=2HAxe, 2=Bow, 3=Gun, 4=1HMace, 5=2HMace, 6=Polearm,
-- 7=1HSword, 8=2HSword, 10=Staff, 13=Fist, 15=Dagger, 16=Thrown, 18=Crossbow, 19=Wand, 20=FishingPole
local CLASS_WEAPONS = {
    WARRIOR = { [0]=true,[1]=true,[2]=true,[3]=true,[4]=true,[5]=true,[6]=true,[7]=true,[8]=true,[10]=true,[13]=true,[15]=true,[16]=true,[18]=true },
    PALADIN = { [0]=true,[1]=true,[4]=true,[5]=true,[6]=true,[7]=true,[8]=true },
    HUNTER  = { [0]=true,[1]=true,[2]=true,[3]=true,[6]=true,[7]=true,[8]=true,[10]=true,[13]=true,[15]=true,[16]=true,[18]=true },
    ROGUE   = { [2]=true,[3]=true,[4]=true,[7]=true,[13]=true,[15]=true,[16]=true,[18]=true },
    PRIEST  = { [4]=true,[10]=true,[15]=true,[19]=true },
    SHAMAN  = { [0]=true,[1]=true,[4]=true,[5]=true,[10]=true,[13]=true,[15]=true },
    MAGE    = { [7]=true,[10]=true,[15]=true,[19]=true },
    WARLOCK = { [7]=true,[10]=true,[15]=true,[19]=true },
    DRUID   = { [4]=true,[5]=true,[6]=true,[10]=true,[13]=true,[15]=true },
}

local TIER_PRIORITY = { CORE = 1, RESERVE = 2, UNASSIGNED = 3, BANK = 4 }

local boeResultCache = {}

local function NormClass(char)
    return tostring((char and (char.classFile or char.class)) or ""):upper():gsub("%s+", "")
end

local function GetCharKey(char)
    if not char then return nil end
    return char.key or char.fullName or char.name
end

local function IsArmorTypeFit(classToken, targetLevel, equipLoc, classID, subclassID)
    if classID ~= 4 then return true end
    -- Jewelry, cloaks, holdables have no armor-weight restriction
    if equipLoc == "INVTYPE_CLOAK" or equipLoc == "INVTYPE_NECK"
        or equipLoc == "INVTYPE_FINGER" or equipLoc == "INVTYPE_TRINKET"
        or equipLoc == "INVTYPE_HOLDABLE" or equipLoc == "INVTYPE_RELIC" then
        return true
    end
    local sub = tonumber(subclassID) or 0
    if sub == 6 then
        return CLASS_CAN_USE_SHIELD[classToken] == true
    end
    if sub == 0 then return true end -- misc/unspecified armor

    local lvl = tonumber(targetLevel) or 1
    if classToken == "WARRIOR" or classToken == "PALADIN" then
        return (lvl >= 40) and (sub == 4) or (sub == 3)
    elseif classToken == "HUNTER" or classToken == "SHAMAN" then
        return (lvl >= 40) and (sub == 3) or (sub == 2)
    elseif classToken == "ROGUE" or classToken == "DRUID" then
        return sub == 2
    elseif classToken == "MAGE" or classToken == "PRIEST" or classToken == "WARLOCK" then
        return sub == 1
    end
    return true
end

local function IsWeaponTypeFit(classToken, classID, subclassID)
    if classID ~= 2 then return true end
    local sub = tonumber(subclassID) or -1
    if sub == 20 then return false end -- Fishing poles are never gear upgrades
    local allowed = CLASS_WEAPONS[classToken]
    if not allowed then return true end
    return allowed[sub] == true
end

local function FetchItemStats(itemLinkOrID)
    if not itemLinkOrID then return nil end
    local getStats = (C_Item and C_Item.GetItemStats) or rawget(_G, "GetItemStats")
    if not getStats then return nil end
    local ok, stats = pcall(getStats, itemLinkOrID)
    if ok and type(stats) == "table" then
        return stats
    end
    return nil
end

local function IsPrimaryStatMismatch(classToken, stats)
    if type(stats) ~= "table" then return false end
    local intVal = tonumber(stats["ITEM_MOD_INTELLECT_SHORT"]) or 0
    local strVal = tonumber(stats["ITEM_MOD_STRENGTH_SHORT"]) or 0
    local agiVal = tonumber(stats["ITEM_MOD_AGILITY_SHORT"]) or 0
    local spiVal = tonumber(stats["ITEM_MOD_SPIRIT_SHORT"]) or 0

    -- Only apply obvious quick rejects; never claim full stat weighting
    if classToken == "WARRIOR" or classToken == "ROGUE" then
        if (intVal > 0 or (spiVal > 0 and strVal <= 0 and agiVal <= 0)) and strVal <= 0 and agiVal <= 0 then
            return true
        end
    elseif classToken == "MAGE" or classToken == "PRIEST" or classToken == "WARLOCK" then
        if (strVal > 0 or agiVal > 0) and intVal <= 0 and spiVal <= 0 then
            return true
        end
    end
    return false
end

local function QueryGearInfo(self, itemLinkOrID)
    if not itemLinkOrID then return nil end
    local itemID = nil
    local link = nil
    if type(itemLinkOrID) == "number" then
        itemID = itemLinkOrID
    elseif type(itemLinkOrID) == "string" then
        link = itemLinkOrID
        itemID = tonumber(itemLinkOrID:match("item:(%d+)")) or tonumber(itemLinkOrID)
    end
    if not itemID and not link then return nil end

    local arg = link or itemID
    local raw
    if self.GetItemInfo then
        raw = { self:GetItemInfo(arg) }
    elseif C_Item and C_Item.GetItemInfo then
        raw = { C_Item.GetItemInfo(arg) }
    else
        raw = {}
    end
    local name, retLink, quality, ilvl, reqLevel = raw[1], raw[2], raw[3], raw[4], raw[5]
    local equipLoc, classID, subclassID, bindType = raw[9], raw[12], raw[13], raw[14]

    if not equipLoc or equipLoc == "" then return nil end
    if not ilvl or ilvl <= 0 then
        local getDet = C_Item and C_Item.GetDetailedItemLevelInfo
        if getDet then
            local okL, detIlvl = pcall(getDet, retLink or arg)
            if okL and type(detIlvl) == "number" and detIlvl > 0 then
                ilvl = detIlvl
            end
        end
    end

    return {
        itemID = itemID or (retLink and tonumber(retLink:match("item:(%d+)"))),
        name = name,
        link = retLink or link,
        quality = tonumber(quality) or 0,
        itemLevel = tonumber(ilvl) or 0,
        reqLevel = tonumber(reqLevel) or 1,
        equipLoc = equipLoc,
        classID = tonumber(classID) or 0,
        subclassID = tonumber(subclassID) or 0,
        bindType = tonumber(bindType) or 0,
    }
end

-- ----------------------------------------------------------------------------
-- Cache & Equipped Gear Snapshot Scanner
-- ----------------------------------------------------------------------------
function ForeverAlts:InvalidateBoeUpgradeCache()
    if wipe then
        wipe(boeResultCache)
    else
        boeResultCache = {}
    end
end

function ForeverAlts:ScanEquippedGear(existingGear)
    if not GetInventoryItemLink then
        return existingGear
    end
    local gear = {}
    local foundAny = false
    for _, slotID in ipairs(SCANNED_EQUIP_SLOTS) do
        local ok, link = pcall(GetInventoryItemLink, "player", slotID)
        if ok and link and link ~= "" then
            local info = QueryGearInfo(self, link)
            if info and info.itemLevel and info.itemLevel > 0 then
                gear[slotID] = {
                    itemID = info.itemID,
                    itemLevel = info.itemLevel,
                    equipLoc = info.equipLoc,
                    classID = info.classID,
                    subclassID = info.subclassID,
                }
                foundAny = true
            end
        end
    end
    if not foundAny and existingGear and next(existingGear) then
        -- Never wipe saved gear on a transient empty API read
        return existingGear
    end
    self:InvalidateBoeUpgradeCache()
    return gear
end

function ForeverAlts:GetCharPendingGearForSlot(char, slotID, nowTs)
    if not char or type(char.pendingGearInTransit) ~= "table" then return 0 end
    local entry = char.pendingGearInTransit[slotID]
    if type(entry) ~= "table" then return 0 end
    local sentAt = tonumber(entry.sentAt) or 0
    local now = nowTs or time()
    if sentAt > 0 and (now - sentAt) > MAIL_EXPIRY_SECS then
        return 0
    end
    return tonumber(entry.itemLevel) or 0
end

function ForeverAlts:RecordSentGearUpgrade(charOrName, slotID, itemID, itemLevel)
    if not charOrName or not slotID then return false end
    local char = type(charOrName) == "table" and charOrName or nil
    if not char and ForeverAltsDB and ForeverAltsDB.characters then
        char = ForeverAltsDB.characters[charOrName]
        if not char and self.FindCharacter then
            char = self:FindCharacter(charOrName)
        end
    end
    if not char then return false end
    char.pendingGearInTransit = char.pendingGearInTransit or {}
    local prev = self:GetCharPendingGearForSlot(char, slotID)
    if (tonumber(itemLevel) or 0) >= prev then
        char.pendingGearInTransit[slotID] = {
            itemID = tonumber(itemID),
            itemLevel = tonumber(itemLevel) or 0,
            sentAt = time(),
        }
    end
    self:InvalidateBoeUpgradeCache()
    return true
end

-- ----------------------------------------------------------------------------
-- BoE Alt Upgrade Evaluation
-- ----------------------------------------------------------------------------
function ForeverAlts:IsBoeUpgradeRoutingEnabled()
    if not ForeverAltsDB or not ForeverAltsDB.settings then return true end
    return ForeverAltsDB.settings.mailBoeUpgrades ~= false
end

function ForeverAlts:ToggleMailBoeUpgrades(enable)
    if not ForeverAltsDB then return false end
    ForeverAltsDB.settings = ForeverAltsDB.settings or {}
    if enable == nil then
        ForeverAltsDB.settings.mailBoeUpgrades = (ForeverAltsDB.settings.mailBoeUpgrades == false)
    else
        ForeverAltsDB.settings.mailBoeUpgrades = (enable == true)
    end
    self:InvalidateBoeUpgradeCache()
    return ForeverAltsDB.settings.mailBoeUpgrades
end

function ForeverAlts:IsItemEligibleBoeGear(info)
    if not info then return false end
    if info.classID ~= 2 and info.classID ~= 4 then return false end
    if info.quality < 2 then return false end -- Green+ only
    if info.bindType ~= 2 then return false end -- Strictly BoE (never BoP)
    if info.itemLevel <= 0 then return false end
    if not EQUIP_LOC_TO_SLOTS[info.equipLoc] then return false end
    if info.classID == 2 and info.subclassID == 20 then return false end -- Fishing Pole
    return true
end

local function CompareSlotIlvl(self, char, equipLoc, classToken, includeTransit, nowTs)
    local slots = EQUIP_LOC_TO_SLOTS[equipLoc]
    if not slots then return nil, nil end
    local gear = char.equippedGear
    if type(gear) ~= "table" or not next(gear) then return nil, nil end

    local bestSlot = slots[1]
    local weakestIlvl = nil
    for _, slotID in ipairs(slots) do
        -- Only consider off-hand for INVTYPE_WEAPON if class can dual-wield
        if slotID == 17 and equipLoc == "INVTYPE_WEAPON" and not DUAL_WIELD_CLASSES[classToken] then
            -- skip off-hand
        else
            local cur = gear[slotID]
            local curIlvl = (cur and tonumber(cur.itemLevel)) or 0
            -- A 2H weapon in main hand (16) occupies off-hand (17); don't treat slot 17 as empty (iLvl 0)
            if slotID == 17 and curIlvl == 0 and gear[16] and gear[16].equipLoc == "INVTYPE_2HWEAPON" then
                curIlvl = tonumber(gear[16].itemLevel) or 0
            end
            if includeTransit then
                local pendingIlvl = self:GetCharPendingGearForSlot(char, slotID, nowTs)
                if pendingIlvl > curIlvl then
                    curIlvl = pendingIlvl
                end
            end
            if weakestIlvl == nil or curIlvl < weakestIlvl then
                weakestIlvl = curIlvl
                bestSlot = slotID
            end
        end
    end
    return weakestIlvl, bestSlot
end

function ForeverAlts:FindBoeUpgradeAlts(itemLinkOrID, opts)
    local info = QueryGearInfo(self, itemLinkOrID)
    if not self:IsItemEligibleBoeGear(info) then return nil end

    local options = type(opts) == "table" and opts or {}
    local includeTransit = (options.includeTransit ~= false)
    local forMail = (options.forMail == true)
    local nowTs = options.nowTs or time()
    local cacheKey = tostring(info.link or info.itemID) .. (forMail and ":m" or ":t")
    if not options.noCache and boeResultCache[cacheKey] ~= nil then
        local cached = boeResultCache[cacheKey]
        return cached ~= false and cached or nil
    end

    local stats = FetchItemStats(info.link or info.itemID)
    local curPlayer = self.GetCurrentPlayer and self:GetCurrentPlayer() or nil
    local curFaction = (UnitFactionGroup and select(1, UnitFactionGroup("player"))) or (curPlayer and curPlayer.faction)
    local curRuleset, curSF = nil, false
    if curPlayer and self.GetCharacterRuleset then
        curRuleset, curSF = self:GetCharacterRuleset(curPlayer)
    end

    local matches = {}
    local currentPlayerUpgrade = nil
    local unscannedCount = 0

    local chars = (ForeverAltsDB and ForeverAltsDB.characters) or {}
    for k, c in pairs(chars) do
        if type(c) == "table" and not c.ignored then
            local isSelf = (curPlayer and c == curPlayer)
                or (self.IsCurrentPlayer and (self:IsCurrentPlayer(c) or self:IsCurrentPlayer(k)))
            local sameFaction = (not curFaction or not c.faction or c.faction == "" or c.faction == curFaction)
            local poolOk = true
            if not isSelf and self.GetCharacterRuleset then
                local rs, sf = self:GetCharacterRuleset(c)
                if curSF or sf then poolOk = false end
                if curRuleset and rs and curRuleset ~= rs then poolOk = false end
            end
            local isMailOk = (not forMail) or isSelf or (not self.IsCharacterMailExcluded or not self:IsCharacterMailExcluded(c))

            if sameFaction and poolOk and isMailOk and c.tier ~= "BANK" then
                if type(c.equippedGear) ~= "table" or not next(c.equippedGear) then
                    unscannedCount = unscannedCount + 1
                else
                    local classToken = NormClass(c)
                    local altLevel = tonumber(c.level) or 1
                    local evalLevel = math.max(altLevel, info.reqLevel)
                    if IsArmorTypeFit(classToken, evalLevel, info.equipLoc, info.classID, info.subclassID)
                        and IsWeaponTypeFit(classToken, info.classID, info.subclassID)
                        and not IsPrimaryStatMismatch(classToken, stats) then

                        local curIlvl, slotID = CompareSlotIlvl(self, c, info.equipLoc, classToken, includeTransit and not isSelf, nowTs)
                        if curIlvl ~= nil and info.itemLevel > curIlvl then
                            local gain = info.itemLevel - curIlvl
                            local isNow = (altLevel >= info.reqLevel)
                            local entry = {
                                char = c,
                                charKey = GetCharKey(c) or k,
                                name = c.name or k,
                                classFile = classToken,
                                level = altLevel,
                                reqLevel = info.reqLevel,
                                slotID = slotID,
                                equippedIlvl = curIlvl,
                                itemLevel = info.itemLevel,
                                gain = gain,
                                status = isNow and "now" or "future",
                                isCurrentPlayer = isSelf,
                            }
                            if isSelf then
                                currentPlayerUpgrade = entry
                            else
                                table.insert(matches, entry)
                            end
                        end
                    end
                end
            end
        end
    end

    table.sort(matches, function(a, b)
        -- "now" upgrades always beat "future" upgrades
        if a.status ~= b.status then
            return a.status == "now"
        end
        -- Larger iLvl gain first
        if a.gain ~= b.gain then
            return a.gain > b.gain
        end
        -- Higher priority tier (CORE -> RESERVE -> UNASSIGNED)
        local ta = TIER_PRIORITY[a.char.tier] or 3
        local tb = TIER_PRIORITY[b.char.tier] or 3
        if ta ~= tb then return ta < tb end
        -- For future upgrades, closest level to reqLevel first; for now, higher level first
        if a.level ~= b.level then
            return a.level > b.level
        end
        return tostring(a.name) < tostring(b.name)
    end)

    local result = {
        info = info,
        matches = matches,
        currentPlayerUpgrade = currentPlayerUpgrade,
        unscannedCount = unscannedCount,
    }
    if not options.noCache then
        boeResultCache[cacheKey] = result
    end
    return result
end

-- ----------------------------------------------------------------------------
-- Tooltip Enhancement
-- ----------------------------------------------------------------------------
function ForeverAlts:AddBoeUpgradeInfoToTooltip(tooltip, itemLinkOrID)
    if self.IsFeatureEnabled and not self:IsFeatureEnabled("showBoeUpgradeTooltips") then
        return false
    end
    if not tooltip or not tooltip.AddLine or not itemLinkOrID then return false end
    local res = self:FindBoeUpgradeAlts(itemLinkOrID)
    if not res then return false end
    local selfNow = (res.currentPlayerUpgrade and res.currentPlayerUpgrade.status == "now") and res.currentPlayerUpgrade or nil
    if #res.matches == 0 and not selfNow then return false end

    local count = math.min(#res.matches, MAX_TOOLTIP_ALTS)
    tooltip:AddLine(string.format("|cff57d6e8[ForeverAlts]|r BoE Upgrade (iLvl %d):", res.info.itemLevel))
    if selfNow and self:IsBoeUpgradeRoutingEnabled() then
        tooltip:AddLine(string.format("  |cffffb033■|r You (Lv %d, |cffffb033+%d iLvl|r) |cff888888— held by Auto-Fill|r",
            selfNow.level, selfNow.gain))
    end
    for i = 1, count do
        local m = res.matches[i]
        local cHex = "ffffff"
        if self.GetClassColor then
            local _, _, _, h = self:GetClassColor(m.classFile)
            if h then cHex = h end
        end
        if m.status == "now" then
            tooltip:AddLine(string.format("  |cff00ff66▲|r |cff%s%s|r (Lv %d, |cff00ff66+%d iLvl|r)",
                cHex, m.name, m.level, m.gain))
        else
            tooltip:AddLine(string.format("  |cffffb033◷|r |cff%s%s|r (Lv %d → req %d, |cffffb033+%d iLvl|r)",
                cHex, m.name, m.level, m.reqLevel, m.gain))
        end
    end
    if #res.matches > count then
        tooltip:AddLine(string.format("  |cff888888+%d more alt(s)|r", #res.matches - count))
    end
    return true
end
