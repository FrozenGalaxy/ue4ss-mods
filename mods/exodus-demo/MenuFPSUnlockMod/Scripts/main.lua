local PAUSE_EVENT = "/Script/AE.FrameRateThrottleComponent:OnPauseMenuEvent"
local PAUSE_TAG = "ui.menus.pausemenu"
local VIEW_OPENED = 0
local VIEW_CLOSED = 1
local DEFAULT_LIMIT = 90
local localAppData = os.getenv("LOCALAPPDATA")
local configPath = localAppData and (localAppData .. "\\Exodus (Demo)\\Saved\\Config\\Windows\\MenuFPSUnlock.ini")
local menu
local releasingThrottle = false

local function ReadMenuLimit()
    local file = configPath and io.open(configPath, "r")
    if not file then return DEFAULT_LIMIT end
    for line in file:lines() do
        local value = line:match("^%s*MenuFPS%s*=%s*([^;#]+)")
        if value then
            file:close()
            local limit = tonumber(value)
            if limit and limit == math.floor(limit) and (limit == 0 or (limit >= 15 and limit <= 1000)) then
                return limit
            end
            print("[MenuFPSUnlockMod] Invalid MenuFPS. Using 90 FPS.\n")
            return DEFAULT_LIMIT
        end
    end
    file:close()
    return DEFAULT_LIMIT
end

local function ReadGameLimit()
    local defaults = StaticFindObject("/Script/Engine.Default__GameUserSettings")
    if not defaults:IsValid() then return nil end
    local settings = defaults:GetGameUserSettings()
    if settings:IsValid() then return settings:GetFrameRateLimit() end
end

local function UpdateLimit(system, controller, limit)
    system:ExecuteConsoleCommand(controller, "t.MaxFPS " .. limit, controller)
    return system:GetConsoleVariableFloatValue("t.MaxFPS") == limit
end

RegisterHook(PAUSE_EVENT, function() end, function(context, eventType, widgetId)
    local event = eventType:get()
    if releasingThrottle or (event ~= VIEW_OPENED and event ~= VIEW_CLOSED) then return end
    local component = context:get()
    if not component:IsValid() then return end

    local tag = widgetId:get()
    if tag.TagName:ToString():lower() ~= PAUSE_TAG then return end
    if event == VIEW_OPENED then
        -- Call the throttle component only. The synthetic close never reaches the UI.
        releasingThrottle = true
        local ok, err = pcall(function() component:OnPauseMenuEvent(VIEW_CLOSED, tag) end)
        releasingThrottle = false
        if not ok then error(err) end
        if menu then return end
    elseif not menu then
        return
    end

    local controller = require("UEHelpers").GetPlayerController()
    local system = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
    if not controller:IsValid() or not system:IsValid() then return end
    local current = system:GetConsoleVariableFloatValue("t.MaxFPS")
    local configured = ReadGameLimit()
    if event == VIEW_OPENED then
        local limit = ReadMenuLimit()
        if limit == 0 or current == limit then return end
        if UpdateLimit(system, controller, limit) then
            menu = { Limit = limit, Previous = current, GameSetting = configured }
            print(string.format("[MenuFPSUnlockMod] Menu limit %g FPS. Previous t.MaxFPS %g.\n", limit, current))
        end
    else
        if current == menu.Limit then
            local restore = configured and configured ~= menu.GameSetting and configured or menu.Previous
            if not UpdateLimit(system, controller, restore) then return end
            print(string.format("[MenuFPSUnlockMod] Restored t.MaxFPS to %g.\n", restore))
        end
        menu = nil
    end
end)

print("[MenuFPSUnlockMod] Ready.\n")
