local skippedClasses = {
    ["/Game/UI/FrontEnd/HealthWarning/wbp_frontend_healthwarning.wbp_frontend_healthwarning_C"] = true,
    ["/Game/UI/FrontEnd/DemoDisclaimer/wbp_frontend_demo.wbp_frontend_demo_C"] = true,
    ["/Game/UI/FrontEnd/StudioLogos/wbp_frontend_studio_logo_wizards.wbp_frontend_studio_logo_wizards_C"] = true,
    ["/Game/UI/FrontEnd/StudioLogos/wbp_frontend_studio_logo_archetype.wbp_frontend_studio_logo_archetype_C"] = true,
    ["/Game/UI/FrontEnd/TechLogos/wbp_frontend_techlogos.wbp_frontend_techlogos_C"] = true,
}

local function replaceClasses(screens, classes)
    screens:Empty()
    for i, class in ipairs(classes) do
        screens[i] = class
    end
end

ExecuteInGameThread(function()
    local settings = StaticFindObject("/Script/AE.Default__AppStateSettings")
    if not settings:IsValid() then
        print("[StartupLogoSkipMod] AppStateSettings unavailable\n")
        return
    end

    local screens = settings.BootScreens
    local original, kept = {}, {}
    for i = 1, #screens do
        local class = screens[i]
        if not class:IsValid() then
            print("[StartupLogoSkipMod] Unresolved boot screen at index " .. i .. "\n")
            return
        end
        original[i] = class
        local path = class:GetFullName():match("^%S+ (.+)$")
        if not skippedClasses[path] then kept[#kept + 1] = class end
    end

    if #original == #kept then return end
    -- Edit before AppBootState opens its first view. The game still decides
    -- which of the remaining entries are eligible for the current player.
    local ok, err = pcall(function()
        replaceClasses(screens, kept)
        assert(#screens == #kept, "boot screen count mismatch")
        for i, class in ipairs(kept) do
            assert(screens[i]:GetFullName() == class:GetFullName(), "boot screen order mismatch")
        end
    end)
    if not ok then
        replaceClasses(screens, original)
        print("[StartupLogoSkipMod] Restored boot screen list after error: " .. tostring(err) .. "\n")
        return
    end
    print("[StartupLogoSkipMod] Removed " .. (#original - #kept) .. " startup entries from the boot screen list\n")
end)
