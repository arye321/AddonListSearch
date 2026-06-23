-- AddonListSearch.lua
-- Adds a search/filter box to the WoW Classic Era addon list window.
--
-- How it works:
--   AddonList_Update() iterates addons using GetNumAddOns() / GetAddOnInfo(i).
--   We temporarily shim those two globals during each update call so the
--   original Blizzard function sees only the filtered subset — no need to
--   replicate its internal button-population logic.
--
--   EnableAddOn / DisableAddOn are permanently shimmed so that button click
--   handlers (which fire outside our filterActive window) still resolve the
--   filtered display-index back to the real addon index via indexMap.

local filteredAddons = {}   -- ordered list of real addon indices that match query
local indexMap       = {}   -- maps display-position (i + scrollOffset) -> real index
local searchBox             -- the EditBox widget we create
local filterActive   = false

-- ── Preserve originals before shimming ───────────────────────────────────────

-- Save original globals if they exist
local origGlobalGetNumAddOns = GetNumAddOns
local origGlobalGetAddOnInfo = GetAddOnInfo
local origGlobalEnableAddOn  = EnableAddOn
local origGlobalDisableAddOn = DisableAddOn
local origGlobalGetAddOnEnableState = GetAddOnEnableState
local origGlobalGetAddOnMetadata = GetAddOnMetadata
local origGlobalGetAddOnDependencies = GetAddOnDependencies
local origGlobalIsAddOnLoaded = IsAddOnLoaded
local origGlobalLoadAddOn = LoadAddOn

-- Save original C_AddOns if they exist
local origCGetNumAddOns, origCGetAddOnInfo, origCEnableAddOn, origCDisableAddOn
local origCGetAddOnEnableState, origCGetAddOnMetadata, origCGetAddOnDependencies, origCIsAddOnLoaded, origCLoadAddOn

if C_AddOns then
    origCGetNumAddOns = C_AddOns.GetNumAddOns
    origCGetAddOnInfo = C_AddOns.GetAddOnInfo
    origCEnableAddOn  = C_AddOns.EnableAddOn
    origCDisableAddOn = C_AddOns.DisableAddOn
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

-- ── Shimmed globals ───────────────────────────────────────────────────────────

if origGlobalGetNumAddOns then
    GetNumAddOns = function(...)
        return filterActive and #filteredAddons or origGlobalGetNumAddOns(...)
    end
end

if origGlobalGetAddOnInfo then
    GetAddOnInfo = function(i, ...)
        if filterActive and type(i) == "number" then
            local real = filteredAddons[i]
            if real then
                indexMap[i] = real          -- record mapping for later Enable/Disable calls
                return origGlobalGetAddOnInfo(real, ...)
            end
            return nil
        end
        return origGlobalGetAddOnInfo(i, ...)
    end
end

if origGlobalEnableAddOn then
    EnableAddOn = function(i, ...)
        origGlobalEnableAddOn(indexMap[i] or i, ...)
    end
end

if origGlobalDisableAddOn then
    DisableAddOn = function(i, ...)
        origGlobalDisableAddOn(indexMap[i] or i, ...)
    end
end

if origGlobalGetAddOnEnableState then
    GetAddOnEnableState = function(character, i, ...)
        if filterActive and type(i) == "number" then
            return origGlobalGetAddOnEnableState(character, filteredAddons[i] or i, ...)
        end
        return origGlobalGetAddOnEnableState(character, i, ...)
    end
end

if origGlobalGetAddOnMetadata then
    GetAddOnMetadata = function(i, ...)
        if filterActive and type(i) == "number" then
            return origGlobalGetAddOnMetadata(filteredAddons[i] or i, ...)
        end
        return origGlobalGetAddOnMetadata(i, ...)
    end
end

if origGlobalGetAddOnDependencies then
    GetAddOnDependencies = function(i, ...)
        if filterActive and type(i) == "number" then
            return origGlobalGetAddOnDependencies(filteredAddons[i] or i, ...)
        end
        return origGlobalGetAddOnDependencies(i, ...)
    end
end

if origGlobalIsAddOnLoaded then
    IsAddOnLoaded = function(i, ...)
        if filterActive and type(i) == "number" then
            return origGlobalIsAddOnLoaded(filteredAddons[i] or i, ...)
        end
        return origGlobalIsAddOnLoaded(i, ...)
    end
end

if origGlobalLoadAddOn then
    LoadAddOn = function(i, ...)
        if filterActive and type(i) == "number" then
            return origGlobalLoadAddOn(filteredAddons[i] or i, ...)
        end
        return origGlobalLoadAddOn(i, ...)
    end
end

-- ── Shimmed C_AddOns ─────────────────────────────────────────────────────────

if C_AddOns then
    if origCGetNumAddOns then
        C_AddOns.GetNumAddOns = function(...)
            return filterActive and #filteredAddons or origCGetNumAddOns(...)
        end
    end

    if origCGetAddOnInfo then
        C_AddOns.GetAddOnInfo = function(i, ...)
            if filterActive and type(i) == "number" then
                local real = filteredAddons[i]
                if real then
                    indexMap[i] = real          -- record mapping for later Enable/Disable calls
                    return origCGetAddOnInfo(real, ...)
                end
                return nil
            end
            return origCGetAddOnInfo(i, ...)
        end
    end

    if origCEnableAddOn then
        C_AddOns.EnableAddOn = function(i, ...)
            origCEnableAddOn(indexMap[i] or i, ...)
        end
    end

    if origCDisableAddOn then
        C_AddOns.DisableAddOn = function(i, ...)
            origCDisableAddOn(indexMap[i] or i, ...)
        end
    end

    if origCGetAddOnEnableState then
        -- Remember: Modern C_AddOns parameter order is GetAddOnEnableState(addon, character)
        C_AddOns.GetAddOnEnableState = function(i, character, ...)
            if filterActive and type(i) == "number" then
                return origCGetAddOnEnableState(filteredAddons[i] or i, character, ...)
            end
            return origCGetAddOnEnableState(i, character, ...)
        end
    end

    if origCGetAddOnMetadata then
        C_AddOns.GetAddOnMetadata = function(i, ...)
            if filterActive and type(i) == "number" then
                return origCGetAddOnMetadata(filteredAddons[i] or i, ...)
            end
            return origCGetAddOnMetadata(i, ...)
        end
    end

    if origCGetAddOnDependencies then
        C_AddOns.GetAddOnDependencies = function(i, ...)
            if filterActive and type(i) == "number" then
                return origCGetAddOnDependencies(filteredAddons[i] or i, ...)
            end
            return origCGetAddOnDependencies(i, ...)
        end
    end

    if origCIsAddOnLoaded then
        C_AddOns.IsAddOnLoaded = function(i, ...)
            if filterActive and type(i) == "number" then
                return origCIsAddOnLoaded(filteredAddons[i] or i, ...)
            end
            return origCIsAddOnLoaded(i, ...)
        end
    end

    if origCLoadAddOn then
        C_AddOns.LoadAddOn = function(i, ...)
            if filterActive and type(i) == "number" then
                return origCLoadAddOn(filteredAddons[i] or i, ...)
            end
            return origCLoadAddOn(i, ...)
        end
    end
end

-- ── Filter builder ────────────────────────────────────────────────────────────

local function BuildFilteredList()
    wipe(filteredAddons)
    wipe(indexMap)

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
    filterActive = true
    origAddonList_Update()
    filterActive = false
end

-- ── One-time setup ────────────────────────────────────────────────────────────

local setupFrame = CreateFrame("Frame")
setupFrame:RegisterEvent("ADDON_LOADED")
setupFrame:SetScript("OnEvent", function(self, event, name)
    if name ~= "AddonListSearch" then return end
    self:UnregisterEvent("ADDON_LOADED")

    -- Capture Blizzard's update function, then replace it
    origAddonList_Update = AddonList_Update
    AddonList_Update = FilteredAddonList_Update

    -- ── Search EditBox ────────────────────────────────────────────────────────
    searchBox = CreateFrame("EditBox", "AddonListSearchBox", AddonList, "InputBoxTemplate")
    searchBox:SetSize(160, 20)
    -- Anchor just above the top-left of the scroll frame
    searchBox:SetPoint("BOTTOMLEFT", AddonListScrollFrame, "TOPLEFT", 2, 4)
    searchBox:SetAutoFocus(false)
    searchBox:SetMaxLetters(64)

    -- "Search:" label to the left of the box
    local label = AddonList:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    label:SetPoint("RIGHT", searchBox, "LEFT", -4, 0)
    label:SetText("Search:")

    -- × clear button to the right of the box
    local clearBtn = CreateFrame("Button", nil, AddonList)
    clearBtn:SetSize(18, 18)
    clearBtn:SetPoint("LEFT", searchBox, "RIGHT", 4, 0)
    clearBtn:SetNormalTexture("Interface\\Buttons\\UI-StopButton")
    clearBtn:SetHighlightTexture("Interface\\Buttons\\UI-StopButton")
    clearBtn:GetHighlightTexture():SetAlpha(0.5)
    clearBtn:SetScript("OnClick", function()
        searchBox:SetText("")
        searchBox:ClearFocus()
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

    searchBox:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)

    -- ── Clear search when AddonList is opened ─────────────────────────────────
    -- (so you don't reopen the window to a stale filter from last session)
    local origOnShow = AddonList:GetScript("OnShow")
    AddonList:SetScript("OnShow", function(self, ...)
        if origOnShow then origOnShow(self, ...) end
        searchBox:SetText("")
        searchBox:ClearFocus()
    end)

    -- Initial population so the list is correct immediately
    BuildFilteredList()
end)
