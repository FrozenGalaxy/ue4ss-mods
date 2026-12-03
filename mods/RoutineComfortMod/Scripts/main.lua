local MOD = "RoutineComfortMod"
local UEHelpers = require("UEHelpers")
-- UE4SS exposes enum type stubs in local scope, not as Lua globals.
local JSON_WRITE_POLICY_CONDENSED = 1
local SAVE_CONSIGNMENT_CHECKPOINT = 1
local AI_SPEED_SLOWED = 0.35
local AI_SPEED_MODIFIER = UEHelpers.FindOrAddFName("RoutineComfortMod_EnemySpeed")
local hookValue

local state = {
    slow = false,
    stopped = false,
    invisible = false,
    infiniteBattery = false,
    flashlight = false,
    enabledOriginal = {},
    batteryOriginal = {},
    sightOriginal = {},
    flashlightRetry = 0,
    torchTurnOnOriginal = {},
    torchTurnOffOriginal = {},
    lightOriginal = {},
    startupScreenHooks = {},
    startupScreenHookWaitReported = {},
    startupScreensHandled = {},
    startupScreenTicks = 0,
    forgetTicks = 0,
    lastPawn = nil,
    pendingSubtitleStatus = nil,
    subtitleStatus = nil,
    subtitleWaitReported = false,
    statusTextLibrary = nil,
}

local function valid(object)
    if object == nil then return false end
    local ok, result = pcall(function() return object:IsValid() end)
    return ok and result == true
end

local function all(className)
    local ok, objects = pcall(FindAllOf, className)
    return ok and objects or {}
end

local function fullName(object)
    local ok, name = pcall(function() return object:GetFullName() end)
    return ok and name or tostring(object)
end

local function playerPawn()
    local ok, pawn = pcall(UEHelpers.GetPlayer)
    if ok and valid(pawn) then return pawn end
    return nil
end

local function statusTextLibrary()
    if valid(state.statusTextLibrary) then return state.statusTextLibrary end
    local library = StaticFindObject("/Script/Engine.Default__KismetTextLibrary")
    if valid(library) then state.statusTextLibrary = library end
    return library
end

local function statusTextToString(value)
    if value == nil then return "" end
    if type(value) == "string" then return value end
    local library = statusTextLibrary()
    if valid(library) then
        local ok, result = pcall(function() return library:Conv_TextToString(value) end)
        if ok and result ~= nil then
            local stringOk, text = pcall(function() return result:ToString() end)
            if stringOk and text ~= nil then return tostring(text) end
        end
    end
    local ok, result = pcall(function() return value:ToString() end)
    return ok and tostring(result) or tostring(value)
end

local function findSubtitleWidget()
    for _, widget in ipairs(all("RUI_Player_Tips_Subtitle_C")) do
        if valid(widget) then
            local ok, textBlock = pcall(function() return widget.TextBlock_80 end)
            if ok and valid(textBlock) then return widget, textBlock end
        end
    end
    return nil, nil
end

local function displaySubtitleStatus(message)
    local widget, textBlock = findSubtitleWidget()
    if not valid(widget) then return false, "subtitle widget not loaded" end

    local library = statusTextLibrary()
    if not valid(library) then return false, "KismetTextLibrary unavailable" end
    local textOk, statusText = pcall(function() return library:Conv_StringToText(message) end)
    if not textOk or statusText == nil then return false, "could not convert status to FText" end

    local previousText, previousString = nil, ""
    local previousOk, previousValue = pcall(function() return textBlock:GetText() end)
    if previousOk then
        previousText = previousValue
        previousString = statusTextToString(previousValue)
    end
    local showingOk, wasShowing = pcall(function() return widget.bShow end)
    wasShowing = showingOk and wasShowing == true

    local previousStatus = state.subtitleStatus
    if previousStatus and previousStatus.widget == widget and previousString == previousStatus.message then
        previousText = previousStatus.previousText
        previousString = previousStatus.previousString
        wasShowing = previousStatus.previousShowing
    end

    local status = {
        widget = widget,
        textBlock = textBlock,
        message = message,
        previousText = previousText,
        previousString = previousString,
        previousShowing = wasShowing,
        expires = os.time() + 4,
    }
    state.subtitleStatus = status

    -- Convert Lua text to FText before calling the chapter subtitle widget.
    local showOk, showError = pcall(function() widget:ShowSubtitle(statusText) end)
    if not showOk then
        state.subtitleStatus = nil
        return false, tostring(showError)
    end

    print(string.format("[%s] Chapter subtitle status displayed | widget=%s | text=%s\n", MOD, fullName(widget), message))
    return true
end

local function expireSubtitleStatus()
    local status = state.subtitleStatus
    if not status or os.time() < status.expires then return end
    state.subtitleStatus = nil
    if not valid(status.widget) or not valid(status.textBlock) then return end

    local currentOk, currentText = pcall(function() return status.textBlock:GetText() end)
    local currentString = currentOk and statusTextToString(currentText) or ""
    if currentString ~= status.message then
        print(string.format("[%s] Subtitle expiry skipped; game replaced status | current=%s\n", MOD, currentString))
        return
    end

    if status.previousText ~= nil then
        pcall(function() status.textBlock:SetText(status.previousText) end)
    end
    if status.previousShowing and status.previousText ~= nil then
        pcall(function() status.widget.bShow = true end)
        local animation = status.widget.Anim_Show
        if valid(animation) then pcall(function() status.widget:PlayAnimationForward(animation, 1.0, false) end) end
        print("[" .. MOD .. "] Subtitle status expired; restored the previous game subtitle.\n")
    else
        pcall(function() status.widget.bShow = false end)
        pcall(function() status.widget:HideSubtitle() end)
        local animation = status.widget.Anim_Show
        if valid(animation) then pcall(function() status.widget:PlayAnimationReverse(animation, 1.0, false) end) end
        print("[" .. MOD .. "] Subtitle status expired; hid the chapter subtitle widget.\n")
    end
end

local function tryPendingSubtitleStatus()
    local pending = state.pendingSubtitleStatus
    if not pending then return end
    if pending.expires <= os.time() then
        state.pendingSubtitleStatus = nil
        return
    end
    local shown, reason = displaySubtitleStatus(pending.message)
    if shown then
        state.pendingSubtitleStatus = nil
        state.subtitleWaitReported = false
    elseif reason ~= "subtitle widget not loaded" then
        print(string.format("[%s] Chapter subtitle status failed: %s\n", MOD, tostring(reason)))
        state.pendingSubtitleStatus = nil
    elseif not state.subtitleWaitReported then
        state.subtitleWaitReported = true
        print("[" .. MOD .. "] Waiting for the chapter subtitle widget before showing status.\n")
    end
end

local function notifyUser(message)
    print("[" .. MOD .. "] " .. message .. "\n")
    state.pendingSubtitleStatus = { message = message, expires = os.time() + 4 }
    state.subtitleWaitReported = false
    tryPendingSubtitleStatus()
end

local function setAIEnabled(enabled)
    for _, component in ipairs(all("RoutineAIEnabledComponent")) do
        if valid(component) then
            local name = fullName(component)
            if state.enabledOriginal[name] == nil then
                local ok, wasEnabled = pcall(function() return component:IsEnabled() end)
                if ok then state.enabledOriginal[name] = wasEnabled end
            end
            pcall(function() component:SetEnabled(enabled) end)
        end
    end
end

local function restoreAIEnabled()
    for _, component in ipairs(all("RoutineAIEnabledComponent")) do
        if valid(component) then
            local original = state.enabledOriginal[fullName(component)]
            if original ~= nil then pcall(function() component:SetEnabled(original) end) end
        end
    end
    state.enabledOriginal = {}
end

local function setAISpeed(multiplier)
    local applied, failed = 0, 0
    for _, component in ipairs(all("RoutineAIMovementComponent")) do
        if valid(component) then
            local modifierOk, modifier = pcall(function() return component:GetMoveModifier() end)
            if modifierOk and valid(modifier) then
                local valueOk, currentValue = pcall(function() return modifier:GetModifierValue(AI_SPEED_MODIFIER) end)
                local alreadySet = valueOk and type(currentValue) == "number" and math.abs(currentValue - multiplier) < 0.001
                local changed = not alreadySet
                local setOk = true
                if not alreadySet then
                    setOk = pcall(function() modifier:SetModifier(AI_SPEED_MODIFIER, multiplier, 0.0, 0, 1.0) end)
                end
                if setOk then
                    applied = applied + 1
                    if changed then
                        local appliedOk, appliedValue = pcall(function() return modifier:GetModifierValue(AI_SPEED_MODIFIER) end)
                        local totalOk, totalValue = pcall(function() return modifier:GetModifier() end)
                        print(string.format("[%s] AI speed modifier | component=%s | modValue=%s | effective=%s | requested=%0.2f\n", MOD, fullName(component), appliedOk and tostring(appliedValue) or "unavailable", totalOk and tostring(totalValue) or "unavailable", multiplier))
                    end
                else
                    failed = failed + 1
                    print(string.format("[%s] AI speed modifier write failed | component=%s | requested=%0.2f\n", MOD, fullName(component), multiplier))
                end
            else
                failed = failed + 1
            end
        end
    end
    return applied, failed
end

local function setAISightVisibility(enabled, pawn)
    for _, sight in ipairs(all("RoutineAISightComponent")) do
        if valid(sight) then
            local name = fullName(sight)
            if state.sightOriginal[name] == nil then
                local ok, canSee = pcall(function() return sight:GetCanSee() end)
                if ok then state.sightOriginal[name] = { component = sight, canSee = canSee } end
            end
            if enabled then
                if pawn then pcall(function() sight:RemoveSightTarget(pawn) end) end
                pcall(function() sight:ClearTrackTarget() end)
                pcall(function() sight:SetCanSee(false) end)
            else
                local entry = state.sightOriginal[name]
                local canSee = true
                if entry then canSee = entry.canSee end
                pcall(function() sight:SetCanSee(canSee) end)
                if pawn and canSee then pcall(function() sight:AddSightTarget(pawn) end) end
            end
        end
    end

    if not enabled then
        for _, entry in pairs(state.sightOriginal) do
            if valid(entry.component) then
                pcall(function() entry.component:SetCanSee(entry.canSee) end)
                if pawn and entry.canSee then pcall(function() entry.component:AddSightTarget(pawn) end) end
            end
        end
        state.sightOriginal = {}
    end
end

local function clearPlayerTracking(pawn)
    local cleared = 0
    for _, sight in ipairs(all("RoutineAISightComponent")) do
        if valid(sight) then
            pcall(function() sight:RemoveSightTarget(pawn) end)
            pcall(function() sight:ClearTrackTarget() end)
            cleared = cleared + 1
        end
    end
    return cleared
end

local function stopActiveAIChases()
    local requested = 0
    for _, behaviour in ipairs(all("RoutineAIBehaviourComponent")) do
        if valid(behaviour) then
            local killOk = pcall(function() behaviour:KillMainBehaviour() end)
            local ownerOk, owner = pcall(function() return behaviour:GetOwner() end)
            if ownerOk and valid(owner) then
                local controllerOk, controller = pcall(function() return owner:GetController() end)
                if controllerOk and valid(controller) then pcall(function() controller:StopMovement() end) end
            end
            if killOk then requested = requested + 1 end
        end
    end
    return requested
end

local function forgetPlayer()
    local pawn = playerPawn()
    if not pawn then notifyUser("Numpad 3: Player not available yet"); return end
    state.forgetTicks = 25
    setAISightVisibility(true, pawn)
    local cleared = clearPlayerTracking(pawn)
    local stopped = stopActiveAIChases()
    notifyUser(string.format("Numpad 3: AI tracking cleared; chase suppression for 5 seconds (%d AI)", stopped))
end

local function setInvisible(enabled)
    local pawn = playerPawn()
    if enabled then
        setAISightVisibility(true, pawn)
        stopActiveAIChases()
    end
    if pawn then
        local method = enabled and "Debug_Invisible" or "Debug_Visible"
        local ok = pcall(function() pawn[method](pawn) end)
        if not ok then print("[" .. MOD .. "] Player visibility function was unavailable.\n") end
    end
    if not enabled and state.forgetTicks == 0 then setAISightVisibility(false, pawn) end
end

local function setBatteriesInfinite(enabled)
    for _, battery in ipairs(all("Routine_CAT_Battery_C")) do
        if valid(battery) then
            local name = fullName(battery)
            if state.batteryOriginal[name] == nil then
                local ok, original = pcall(function() return battery.bInfiniteEnergy end)
                if ok then state.batteryOriginal[name] = original end
            end
            pcall(function() battery.bInfiniteEnergy = enabled end)
        end
    end
end

local function restoreBatteries()
    for _, battery in ipairs(all("Routine_CAT_Battery_C")) do
        if valid(battery) then
            local original = state.batteryOriginal[fullName(battery)]
            if original ~= nil then pcall(function() battery.bInfiniteEnergy = original end) end
        end
    end
    state.batteryOriginal = {}
end

local function keepFlashlightOn()
    for _, torch in ipairs(all("Routine_Torch_C")) do
        if valid(torch) then
            local torchName = fullName(torch)
            local ok, onov = pcall(function() return torch.OnovComponent end)
            if ok and valid(onov) then
                if state.torchTurnOnOriginal[torchName] == nil then
                    local timeOk, turnOnTime = pcall(function() return onov.TurnOnTime end)
                    if timeOk and type(turnOnTime) == "number" then state.torchTurnOnOriginal[torchName] = { component = onov, time = turnOnTime } end
                end
                pcall(function() onov:SetTurnOnTime(0) end)
                pcall(function() onov:TurnOn() end)
            end
            local lightOk, light = pcall(function() return torch.SpotLightComponent end)
            if lightOk and valid(light) then
                if state.lightOriginal[torchName] == nil then
                    local intensityOk, intensity = pcall(function() return light.Intensity end)
                    local radiusOk, radius = pcall(function() return light.AttenuationRadius end)
                    state.lightOriginal[torchName] = {
                        component = light,
                        intensity = intensityOk and intensity or nil,
                        radius = radiusOk and radius or nil,
                    }
                end
                local intensityOk, intensity = pcall(function() return light.Intensity end)
                if intensityOk and type(intensity) == "number" and intensity < 5000 then
                    pcall(function() light:SetIntensity(5000) end)
                end
                local radiusOk, radius = pcall(function() return light.AttenuationRadius end)
                if radiusOk and type(radius) == "number" and radius < 3000 then
                    pcall(function() light:SetAttenuationRadius(3000) end)
                end
                pcall(function() light:SetActive(true, false) end)
                pcall(function() light:SetVisibility(true, true) end)
            end
        end
    end
end

local function setFlashlight(enabled)
    for _, torch in ipairs(all("Routine_Torch_C")) do
        if valid(torch) then
            local ok, onov = pcall(function() return torch.OnovComponent end)
            if ok and valid(onov) then
                pcall(function()
                    if enabled then onov:TurnOn() else onov:TurnOff() end
                end)
                if not enabled then
                    local original = state.torchTurnOnOriginal[fullName(torch)]
                    if original and valid(original.component) then
                        pcall(function() original.component:SetTurnOnTime(original.time) end)
                    end
                    local offOriginal = state.torchTurnOffOriginal[fullName(torch)]
                    if offOriginal and valid(offOriginal.component) then
                        pcall(function() offOriginal.component:SetTurnOffTime(offOriginal.time) end)
                    end
                    local lightOriginal = state.lightOriginal[fullName(torch)]
                    if lightOriginal and valid(lightOriginal.component) then
                        if type(lightOriginal.intensity) == "number" then pcall(function() lightOriginal.component:SetIntensity(lightOriginal.intensity) end) end
                        if type(lightOriginal.radius) == "number" then pcall(function() lightOriginal.component:SetAttenuationRadius(lightOriginal.radius) end) end
                    end
                end
            end
            local lightOk, light = pcall(function() return torch.SpotLightComponent end)
            if lightOk and valid(light) then
                pcall(function() light:SetVisibility(enabled, true) end)
                if not enabled then pcall(function() light:SetActive(false, false) end) end
            end
        end
    end
    if not enabled then
        state.torchTurnOnOriginal = {}
        state.torchTurnOffOriginal = {}
        state.lightOriginal = {}
    end
end

local function startFlashlight()
    local needsEdge = false
    for _, torch in ipairs(all("Routine_Torch_C")) do
        if valid(torch) then
            local torchName = fullName(torch)
            local onovOk, onov = pcall(function() return torch.OnovComponent end)
            local lightOk, light = pcall(function() return torch.SpotLightComponent end)
            if onovOk and valid(onov) and lightOk and valid(light) then
                local onOk, isOn = pcall(function() return onov:IsOn(true) end)
                local intensityOk, intensity = pcall(function() return light.Intensity end)
                if onOk and isOn and intensityOk and type(intensity) == "number" and intensity < 1 then
                    local offTimeOk, offTime = pcall(function() return onov.TurnOffTime end)
                    if offTimeOk and type(offTime) == "number" then
                        state.torchTurnOffOriginal[torchName] = { component = onov, time = offTime }
                    end
                    pcall(function() onov:SetTurnOffTime(0) end)
                    pcall(function() onov:TurnOff() end)
                    needsEdge = true
                end
            end
        end
    end

    if needsEdge then
        ExecuteInGameThreadWithDelay(50, function()
            if state.flashlight then
                for _, torch in ipairs(all("Routine_Torch_C")) do
                    if valid(torch) then
                        local onovOk, onov = pcall(function() return torch.OnovComponent end)
                        if onovOk and valid(onov) then
                            pcall(function() onov:SetTurnOnTime(0) end)
                            pcall(function() onov:TurnOn() end)
                        end
                    end
                end
                keepFlashlightOn()
            end
        end)
    else
        keepFlashlightOn()
    end
end

local function encodeActor(saveLibrary, jsonLibrary, actor)
    local hasOk, hasInterface = pcall(function() return saveLibrary:HasSaveInterface(actor) end)
    if not hasOk then return nil, "HasSaveInterface call failed: " .. tostring(hasInterface) end
    if not hasInterface then return nil, "actor does not implement ROUTINE's save interface" end
    local dataOk, data = pcall(function() return saveLibrary:SaveActorAndComponents(actor) end)
    if not dataOk or not valid(data) then
        -- Fallback to the interface's own BlueprintSave event. ROUTINE's player
        -- pawn implements this interface, and its PlayerData must include the
        -- current transform for a checkpoint to resume at this position.
        local classOk, jsonClass = pcall(StaticFindObject, "/Script/Routine.RoutineJsonObject")
        if not classOk or not valid(jsonClass) then
            return nil, "SaveActorAndComponents failed and the JSON object class is unavailable"
        end
        local createOk, directData = pcall(StaticConstructObject, jsonClass, actor)
        if not createOk or not valid(directData) then
            return nil, "SaveActorAndComponents failed and a JSON object could not be created"
        end
        local eventOk, eventError = pcall(function() actor:BlueprintSave(directData) end)
        if not eventOk then return nil, "SaveActorAndComponents failed; BlueprintSave failed: " .. tostring(eventError) end
        data = directData
    end
    local jsonOk, encoded = pcall(function() return jsonLibrary:EncodeJson(data, JSON_WRITE_POLICY_CONDENSED) end)
    if jsonOk and type(encoded) ~= "string" and encoded ~= nil and encoded.ToString then
        local stringOk, stringValue = pcall(function() return encoded:ToString() end)
        if stringOk then encoded = stringValue end
    end
    if jsonOk and type(encoded) == "string" then return encoded end
    return nil, "EncodeJson call failed: " .. tostring(encoded)
end

local function activeSaveGame()
    local candidates = all("Routine_SaveGame_C")
    if #candidates == 0 then candidates = all("RoutineGameSaveGame") end
    local candidate = candidates[1]
    local controller = UEHelpers.GetPlayerController()
    if valid(candidate) and valid(controller) and valid(controller.Player) then
        local ok, active = pcall(function() return controller.Player:GetSaveGame(candidate:GetClass()) end)
        if ok and valid(active) then return active end
    end
    return nil
end

local function saveNow()
    notifyUser("Numpad 7: On-demand save requested")
    local pawn = playerPawn()
    if not pawn then notifyUser("Numpad 7: Save skipped; player is unavailable"); return end
    local worldOk, world = pcall(function() return pawn:GetWorld() end)
    if not worldOk or not valid(world) then world = pawn end
    local saveGame = activeSaveGame()
    if not saveGame then notifyUser("Numpad 7: Save skipped; no active save slot"); return end

    -- These are static BlueprintFunctionLibrary APIs. Resolve their class
    -- default objects; FindFirstOf(className) does not find CDOs reliably.
    local libraryOk, saveLibrary = pcall(StaticFindObject, "/Script/Routine.Default__RoutineGameSaveInterfaceLibrary")
    local jsonOk, jsonLibrary = pcall(StaticFindObject, "/Script/Routine.Default__RoutineJsonLibrary")
    local archiveOk, archiveLibrary = pcall(StaticFindObject, "/Script/Routine.Default__RoutineSaveArchiveLibrary")
    if not libraryOk then saveLibrary = nil end
    if not jsonOk then jsonLibrary = nil end
    if not archiveOk then archiveLibrary = nil end
    if not valid(saveLibrary) or not valid(jsonLibrary) or not valid(archiveLibrary) then
        notifyUser("Numpad 7: Save skipped; save libraries are unavailable")
        return
    end

    local playerData, playerError = encodeActor(saveLibrary, jsonLibrary, pawn)
    if not playerData then
        notifyUser("Numpad 7: Save skipped; player data could not be serialized")
        return
    end
    saveGame.PlayerData = playerData
    local controller = UEHelpers.GetPlayerController()
    local controllerData = encodeActor(saveLibrary, jsonLibrary, controller)
    if controllerData then saveGame.ControllerData = controllerData end

    local levelData = saveGame.LevelData
    local actors = all("Actor")
    local records = {}
    local worldName = fullName(world)
    for _, actor in ipairs(actors) do
        if valid(actor) then
            local sameWorldOk, actorWorld = pcall(function() return actor:GetWorld() end)
            if sameWorldOk and valid(actorWorld) and fullName(actorWorld) == worldName then
                local idOk, saveId = pcall(function() return actor:BlueprintGetSaveID() end)
                if idOk and saveId then
                    if type(saveId) ~= "string" and saveId.ToString then saveId = saveId:ToString() end
                    local encoded = encodeActor(saveLibrary, jsonLibrary, actor)
                    if encoded and type(saveId) == "string" and saveId ~= "" then
                        records[#records + 1] = { saveId, encoded }
                    end
                end
            end
        end
    end
    local savedActors = 0
    if levelData and levelData.Empty and levelData.Add and #records > 0 then
        levelData:Empty()
        for _, record in ipairs(records) do
            local addOk = pcall(function() levelData:Add(record[1], record[2]) end)
            if addOk then savedActors = savedActors + 1 end
        end
    end

    local oldConsignment = saveGame:GetConsignment()
    pcall(function() saveGame:SetConsignment(SAVE_CONSIGNMENT_CHECKPOINT) end)
    local ok, archived = pcall(function()
        return archiveLibrary:SaveGameToArchive(world, saveGame, saveGame:GetSaveSlot(), SAVE_CONSIGNMENT_CHECKPOINT)
    end)
    if oldConsignment ~= nil then pcall(function() saveGame:SetConsignment(oldConsignment) end) end
    if ok and archived then
        notifyUser(string.format("Numpad 7: Checkpoint saved (%d level actors)", savedActors))
    elseif ok then
        notifyUser("Numpad 7: ROUTINE rejected the checkpoint save")
    else
        notifyUser("Numpad 7: Checkpoint save failed")
    end
end

hookValue = function(value)
    if value ~= nil and value.Get then
        local ok, resolved = pcall(function() return value:Get() end)
        if ok then return resolved end
    end
    return value
end

local STARTUP_SCREEN_CLASSES = {
    "RUI_Engine_Game_LaunchScreen_C",
    "RUI_Engine_Game_LaunchScreen_Simple_C",
}

local function suppressStartupScreen(widget)
    if not valid(widget) then return end
    local name = fullName(widget)
    if state.startupScreensHandled[name] then return end
    state.startupScreensHandled[name] = true

    -- Match No-Intro's launch-screen asset overrides: hide logo layers and end the timed screen.
    for _, field in ipairs({ "Image_RawFury", "Image_Lunar", "Image_Unreal", "Image_44", "Canvas_Unreal" }) do
        local fieldOk, child = pcall(function() return widget[field] end)
        if fieldOk and valid(child) then pcall(function() child:SetVisibility(3) end) end
    end
    local backgroundOk, background = pcall(function() return widget.RUI_LoadScreen_Background end)
    if backgroundOk and valid(background) then
        local imageOk, image = pcall(function() return background.Background end)
        if imageOk and valid(image) then pcall(function() image:SetVisibility(3) end) end
    end
    pcall(function() widget:SetVisibility(3) end)
    pcall(function() widget:SetRenderOpacity(0.0) end)
    local endOk = pcall(function() widget:EndLoad() end)
    print(string.format("[%s] No-Intro launch screen | widget=%s | endLoadCall=%s\n", MOD, name, tostring(endOk)))
end

local function installStartupScreenHooks()
    for _, className in ipairs(STARTUP_SCREEN_CLASSES) do
        local path = "/Game/UI/Engine/" .. className:gsub("_C$", "") .. "." .. className .. ":Construct"
        if not state.startupScreenHooks[path] then
            local ok, preId, postId = pcall(RegisterHook, path, nil, function(context)
                suppressStartupScreen(hookValue(context))
            end)
            if ok and (preId or postId) then
                state.startupScreenHooks[path] = true
                print(string.format("[%s] No-Intro Construct hook installed: %s\n", MOD, path))
            elseif not state.startupScreenHookWaitReported[path] then
                state.startupScreenHookWaitReported[path] = true
                print(string.format("[%s] Waiting for launch-screen Construct: %s\n", MOD, path))
            end
        end
    end
end

local function suppressExistingStartupScreens()
    for _, className in ipairs(STARTUP_SCREEN_CLASSES) do
        for _, widget in ipairs(all(className)) do suppressStartupScreen(widget) end
    end
end

installStartupScreenHooks()

local function toggle(field, label, apply, restore)
    state[field] = not state[field]
    if state[field] then apply() else restore() end
    notifyUser(string.format("%s: %s", label, state[field] and "ON" or "OFF"))
end

local function registerDebouncedKey(key, debounceMs, callback)
    local handle = MakeActionHandle()
    RegisterKeyBind(key, function()
        RetriggerableExecuteInGameThreadWithDelay(handle, debounceMs, callback)
    end)
end

registerDebouncedKey(Key.NUM_ONE, 300, function()
    state.slow = not state.slow
    local multiplier = state.slow and AI_SPEED_SLOWED or 1.0
    local applied, failed = setAISpeed(multiplier)
    notifyUser(string.format("Numpad 1: Enemy movement %0.0f%% | components=%d | failed=%d", multiplier * 100, applied, failed))
end)
registerDebouncedKey(Key.NUM_TWO, 300, function()
    toggle("stopped", "Enemy AI shutdown", function() setAIEnabled(false) end, restoreAIEnabled)
end)
registerDebouncedKey(Key.NUM_THREE, 300, forgetPlayer)
registerDebouncedKey(Key.NUM_FOUR, 300, function()
    state.invisible = not state.invisible
    setInvisible(state.invisible)
    state.lastPawn = playerPawn()
    notifyUser(string.format("Numpad 4: Player invisibility %s", state.invisible and "ON" or "OFF"))
end)
registerDebouncedKey(Key.NUM_FIVE, 300, function()
    toggle("infiniteBattery", "Infinite CAT batteries", function() setBatteriesInfinite(true) end, restoreBatteries)
end)
registerDebouncedKey(Key.NUM_SIX, 300, function()
    state.flashlight = not state.flashlight
    if state.flashlight then
        state.flashlightRetry = 15
        startFlashlight()
    else
        state.flashlightRetry = 0
        setFlashlight(false)
    end
    notifyUser(string.format("Numpad 6: Constant flashlight %s", state.flashlight and "ON" or "OFF"))
end)
registerDebouncedKey(Key.NUM_SEVEN, 600, saveNow)
-- Numpad 8 and 9 development diagnostics are disabled in this release.

-- Keep enabled effects applied after actor respawns, level changes, and new equipment spawns.
LoopInGameThreadWithDelay(1000, function()
    tryPendingSubtitleStatus()
    if state.startupScreenTicks < 20 then
        state.startupScreenTicks = state.startupScreenTicks + 1
        installStartupScreenHooks()
        suppressExistingStartupScreens()
    end
    if state.slow then setAISpeed(AI_SPEED_SLOWED) end
    if state.stopped then setAIEnabled(false) end
    if state.infiniteBattery then setBatteriesInfinite(true) end
    if state.flashlight then keepFlashlightOn() end

    if state.invisible then
        setAISightVisibility(true, playerPawn())
        local pawn = playerPawn()
        if pawn then
            clearPlayerTracking(pawn)
            stopActiveAIChases()
        end
        if pawn and (not state.lastPawn or fullName(pawn) ~= fullName(state.lastPawn)) then
            setInvisible(true)
            state.lastPawn = pawn
        end
    end
end)

-- Retry shortly after enabling: the equipment actor can still be finishing
-- its equip/activation update on the first key press.
LoopInGameThreadWithDelay(200, function()
    expireSubtitleStatus()
    if state.forgetTicks > 0 then
        local pawn = playerPawn()
        if pawn then
            setAISightVisibility(true, pawn)
            clearPlayerTracking(pawn)
            stopActiveAIChases()
        end
        state.forgetTicks = state.forgetTicks - 1
        if state.forgetTicks == 0 and not state.invisible then setAISightVisibility(false, pawn) end
    end

    if state.flashlight and state.flashlightRetry > 0 then
        keepFlashlightOn()
        state.flashlightRetry = state.flashlightRetry - 1
    end
end)

print("[" .. MOD .. "] Loaded. Numpad 1-7 control the mod features; status messages use ROUTINE's chapter subtitle widget.\n")
print("[" .. MOD .. "] Numpad 1 toggles the AI speed modifier between 0.35 and 1.0.\n")
