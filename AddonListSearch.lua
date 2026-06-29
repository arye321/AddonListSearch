-- AddonListSearch.lua
-- Adds a search/filter box to the WoW Classic Era addon list window.

local filteredAddons = {}   -- ordered list of real addon indices that match query
local searchBox             -- the EditBox widget we create
local filterActive   = false
local origAddonList_Update

-- ── Preserve originals ───────────────────────────────────────────────────────

-- Save original globals if they exist
local origGlobalGetNumAddOns = GetNumAddOns
local origGlobalGetAddOnInfo = GetAddOnInfo
local origGlobalGetAddOnEnableState = GetAddOnEnableState
local origGlobalGetAddOnMetadata = GetAddOnMetadata
local origGlobalGetAddOnDependencies = GetAddOnDependencies
local origGlobalIsAddOnLoaded = IsAddOnLoaded
local origGlobalLoadAddOn = LoadAddOn

-- Save original C_AddOns if they exist
local origCGetNumAddOns, origCGetAddOnInfo
local origCGetAddOnEnableState, origCGetAddOnMetadata, origCGetAddOnDependencies, origCIsAddOnLoaded, origCLoadAddOn

if C_AddOns then
    origCGetNumAddOns = C_AddOns.GetNumAddOns
    origCGetAddOnInfo = C_AddOns.GetAddOnInfo
    origCGetAddOnEnableState = C_AddOns.GetAddOnEnableState
    origCGetAddOnMetadata = C_AddOns.GetAddOnMetadata
    origCGetAddOnDependencies = C_AddOns.GetAddOnDependencies
    origCIsAddOnLoaded = C_AddOns.IsAddOnLoaded
    origCLoadAddOn = C_AddOns.LoadAddOn
end

-- Helper functions to get unfiltered list info
local function GetOriginalNumAddOns()
    return origCGetNumAddOns and origCGetNumAddOns() or (origGlobalGetNumAddOns and origGlobalGetNumAddOns() or 0)
end

local function GetOriginalAddOnInfo(i)
    if origCGetAddOnInfo then
        return origCGetAddOnInfo(i)
    elseif origGlobalGetAddOnInfo then
        return origGlobalGetAddOnInfo(i)
    end
end

-- ── Get Real Index ───────────────────────────────────────────────────────────

local function GetRealIndex(i)
    if type(i) ~= "number" then
        return i
    end
    return filteredAddons[i]
end

-- ── Shim Functions ───────────────────────────────────────────────────────────

local function ShimGlobalGetNumAddOns(...)
    return filterActive and #filteredAddons or (origGlobalGetNumAddOns and origGlobalGetNumAddOns(...) or 0)
end

local function ShimGlobalGetAddOnInfo(i, ...)
    local real = GetRealIndex(i)
    if real and origGlobalGetAddOnInfo then
        return origGlobalGetAddOnInfo(real, ...)
    end
end

local function ShimGlobalGetAddOnEnableState(character, i, ...)
    local real = GetRealIndex(i)
    if real and origGlobalGetAddOnEnableState then
        return origGlobalGetAddOnEnableState(character, real, ...)
    end
end

local function ShimGlobalGetAddOnMetadata(i, ...)
    local real = GetRealIndex(i)
    if real and origGlobalGetAddOnMetadata then
        return origGlobalGetAddOnMetadata(real, ...)
    end
end

local function ShimGlobalGetAddOnDependencies(i, ...)
    local real = GetRealIndex(i)
    if real and origGlobalGetAddOnDependencies then
        return origGlobalGetAddOnDependencies(real, ...)
    end
end

local function ShimGlobalIsAddOnLoaded(i, ...)
    local real = GetRealIndex(i)
    if real and origGlobalIsAddOnLoaded then
        return origGlobalIsAddOnLoaded(real, ...)
    end
end

local function ShimGlobalLoadAddOn(i, ...)
    local real = GetRealIndex(i)
    if real and origGlobalLoadAddOn then
        return origGlobalLoadAddOn(real, ...)
    end
end

local function ShimCGetNumAddOns(...)
    return filterActive and #filteredAddons or (origCGetNumAddOns and origCGetNumAddOns(...) or 0)
end

local function ShimCGetAddOnInfo(i, ...)
    local real = GetRealIndex(i)
    if real and origCGetAddOnInfo then
        return origCGetAddOnInfo(real, ...)
    end
end

local function ShimCGetAddOnEnableState(i, character, ...)
    local real = GetRealIndex(i)
    if real and origCGetAddOnEnableState then
        return origCGetAddOnEnableState(real, character, ...)
    end
end

local function ShimCGetAddOnMetadata(i, ...)
    local real = GetRealIndex(i)
    if real and origCGetAddOnMetadata then
        return origCGetAddOnMetadata(real, ...)
    end
end

local function ShimCGetAddOnDependencies(i, ...)
    local real = GetRealIndex(i)
    if real and origCGetAddOnDependencies then
        return origCGetAddOnDependencies(real, ...)
    end
end

local function ShimCIsAddOnLoaded(i, ...)
    local real = GetRealIndex(i)
    if real and origCIsAddOnLoaded then
        return origCIsAddOnLoaded(real, ...)
    end
end

local function ShimCLoadAddOn(i, ...)
    local real = GetRealIndex(i)
    if real and origCLoadAddOn then
        return origCLoadAddOn(real, ...)
    end
end

-- ── Filter builder ────────────────────────────────────────────────────────────

local function BuildFilteredList()
    wipe(filteredAddons)

    local query = ""
    if searchBox then
        -- trim whitespace from both ends
        query = (searchBox:GetText():lower()):match("^%s*(.-)%s*$") or ""
    end

    for i = 1, GetOriginalNumAddOns() do
        local name, title = GetOriginalAddOnInfo(i)
        local display = (title or name or ""):lower()
        if query == "" or display:find(query, 1, true) then
            filteredAddons[#filteredAddons + 1] = i
        end
    end
end

-- ── Replacement for AddonList_Update ─────────────────────────────────────────

local function FilteredAddonList_Update()
    BuildFilteredList()
    
    -- Swap globals to shimmed versions
    if origGlobalGetNumAddOns then GetNumAddOns = ShimGlobalGetNumAddOns end
    if origGlobalGetAddOnInfo then GetAddOnInfo = ShimGlobalGetAddOnInfo end
    if origGlobalGetAddOnEnableState then GetAddOnEnableState = ShimGlobalGetAddOnEnableState end
    if origGlobalGetAddOnMetadata then GetAddOnMetadata = ShimGlobalGetAddOnMetadata end
    if origGlobalGetAddOnDependencies then GetAddOnDependencies = ShimGlobalGetAddOnDependencies end
    if origGlobalIsAddOnLoaded then IsAddOnLoaded = ShimGlobalIsAddOnLoaded end
    if origGlobalLoadAddOn then LoadAddOn = ShimGlobalLoadAddOn end
    
    if C_AddOns then
        if origCGetNumAddOns then C_AddOns.GetNumAddOns = ShimCGetNumAddOns end
        if origCGetAddOnInfo then C_AddOns.GetAddOnInfo = ShimCGetAddOnInfo end
        if origCGetAddOnEnableState then C_AddOns.GetAddOnEnableState = ShimCGetAddOnEnableState end
        if origCGetAddOnMetadata then C_AddOns.GetAddOnMetadata = ShimCGetAddOnMetadata end
        if origCGetAddOnDependencies then C_AddOns.GetAddOnDependencies = ShimCGetAddOnDependencies end
        if origCIsAddOnLoaded then C_AddOns.IsAddOnLoaded = ShimCIsAddOnLoaded end
        if origCLoadAddOn then C_AddOns.LoadAddOn = ShimCLoadAddOn end
    end
    
    filterActive = true
    
    local success, err = pcall(origAddonList_Update)
    
    filterActive = false
    
    -- Restore original globals/methods immediately
    if origGlobalGetNumAddOns then GetNumAddOns = origGlobalGetNumAddOns end
    if origGlobalGetAddOnInfo then GetAddOnInfo = origGlobalGetAddOnInfo end
    if origGlobalGetAddOnEnableState then GetAddOnEnableState = origGlobalGetAddOnEnableState end
    if origGlobalGetAddOnMetadata then GetAddOnMetadata = origGlobalGetAddOnMetadata end
    if origGlobalGetAddOnDependencies then GetAddOnDependencies = origGlobalGetAddOnDependencies end
    if origGlobalIsAddOnLoaded then IsAddOnLoaded = origGlobalIsAddOnLoaded end
    if origGlobalLoadAddOn then LoadAddOn = origGlobalLoadAddOn end
    
    if C_AddOns then
        if origCGetNumAddOns then C_AddOns.GetNumAddOns = origCGetNumAddOns end
        if origCGetAddOnInfo then C_AddOns.GetAddOnInfo = origCGetAddOnInfo end
        if origCGetAddOnEnableState then C_AddOns.GetAddOnEnableState = origCGetAddOnEnableState end
        if origCGetAddOnMetadata then C_AddOns.GetAddOnMetadata = origCGetAddOnMetadata end
        if origCGetAddOnDependencies then C_AddOns.GetAddOnDependencies = origCGetAddOnDependencies end
        if origCIsAddOnLoaded then C_AddOns.IsAddOnLoaded = origCIsAddOnLoaded end
        if origCLoadAddOn then C_AddOns.LoadAddOn = origCLoadAddOn end
    end
    
    if not success then
        error(err)
    end
    
    -- Now, update all shown addon list entry IDs to the real indices
    local i = 1
    while true do
        local entry = _G["AddonListEntry" .. i]
        if not entry then break end
        if entry:IsShown() then
            local filteredIndex = entry:GetID()
            if filteredIndex and filteredIndex > 0 then
                local realIndex = filteredAddons[filteredIndex]
                if realIndex then
                    entry:SetID(realIndex)
                end
            end
        end
        i = i + 1
    end
end

-- ── Setup Function ───────────────────────────────────────────────────────────

local hooked = false

local function HookAddonList()
    if hooked then return end
    if not AddonList or not AddonList_Update then return end
    
    -- Capture Blizzard's update function, then replace it
    origAddonList_Update = AddonList_Update
    AddonList_Update = FilteredAddonList_Update

    -- ── Search EditBox ────────────────────────────────────────────────────────
    searchBox = CreateFrame("EditBox", "AddonListSearchBox", AddonList, "InputBoxTemplate")
    searchBox:SetSize(80, 20)
    -- Anchor just above the top-left of the scroll frame
    searchBox:SetPoint("BOTTOMLEFT", AddonListScrollFrame, "TOPLEFT", 185, 15)
    searchBox:SetAutoFocus(false)
    searchBox:SetMaxLetters(64)
    -- "Search:" label to the left of the box
    local label = AddonList:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    label:SetPoint("RIGHT", searchBox, "LEFT", -4, 0)
    label:SetText("Search: ")

    -- × clear button to the right of the box
    local clearBtn = CreateFrame("Button", nil, AddonList)
    clearBtn:SetSize(18, 18)
    clearBtn:SetPoint("LEFT", searchBox, "RIGHT", 4, 0)
    clearBtn:SetNormalTexture("Interface\\Buttons\\UI-StopButton")
    clearBtn:SetHighlightTexture("Interface\\Buttons\\UI-StopButton")
    clearBtn:GetHighlightTexture():SetAlpha(0.5)
    clearBtn:SetScript("OnClick", function()
        searchBox:SetText("")
        AddonList_Update()
    end)
    clearBtn:SetScript("OnEnter", function(btn)
        GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
        GameTooltip:SetText("Clear search", 1, 1, 1)
        GameTooltip:Show()
    end)
    
    clearBtn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    -- ── Search box scripts ────────────────────────────────────────────────────
    searchBox:SetScript("OnTextChanged", function()
        AddonList_Update()
    end)

    searchBox:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
        AddonList_Update()
    end)

    -- ── Clear search when AddonList is opened ─────────────────────────────────
    -- (so you don't reopen the window to a stale filter from last session)
    local origOnShow = AddonList:GetScript("OnShow")
    AddonList:SetScript("OnShow", function(self, ...)
        if origOnShow then origOnShow(self, ...) end
        searchBox:SetText("")
        searchBox:SetFocus()
    end)

    -- Initial population so the list is correct immediately
    BuildFilteredList()
    
    hooked = true
end

-- ── Event Registration ───────────────────────────────────────────────────────

local setupFrame = CreateFrame("Frame")
setupFrame:RegisterEvent("ADDON_LOADED")
setupFrame:SetScript("OnEvent", function(self, event, name)
    if name == "AddonListSearch" or name == "Blizzard_AddOnList" then
        if AddonList and AddonList_Update then
            HookAddonList()
            if hooked then
                self:UnregisterEvent("ADDON_LOADED")
            end
        end
    end
end)

-- In case it is already loaded
if AddonList and AddonList_Update then
    HookAddonList()
end
