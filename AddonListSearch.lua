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

local origGetNumAddOns = GetNumAddOns
local origGetAddOnInfo = GetAddOnInfo
local origEnableAddOn  = EnableAddOn
local origDisableAddOn = DisableAddOn
local origAddonList_Update  -- captured after ADDON_LOADED fires

-- ── Shimmed globals ───────────────────────────────────────────────────────────

GetNumAddOns = function()
    return filterActive and #filteredAddons or origGetNumAddOns()
end

GetAddOnInfo = function(i)
    if filterActive then
        local real = filteredAddons[i]
        if real then
            indexMap[i] = real          -- record mapping for later Enable/Disable calls
            return origGetAddOnInfo(real)
        end
        return nil
    end
    return origGetAddOnInfo(i)
end

-- These stay permanently shimmed: button OnClick fires after filterActive is
-- already false, so we rely on the indexMap populated during the last Update.
EnableAddOn = function(i)
    origEnableAddOn(indexMap[i] or i)
end

DisableAddOn = function(i)
    origDisableAddOn(indexMap[i] or i)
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

    for i = 1, origGetNumAddOns() do
        local name, title = origGetAddOnInfo(i)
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
