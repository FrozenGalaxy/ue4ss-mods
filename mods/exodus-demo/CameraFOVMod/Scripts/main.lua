local ConfiguredFOVSteps = {85.0, 95.0, 105.0}
local localAppData = os.getenv("LOCALAPPDATA")
if localAppData then
    local configPath = localAppData .. "\\Exodus (Demo)\\Saved\\Config\\Windows\\CameraFOV.ini"
    local configFile = io.open(configPath, "r")
    if configFile then
        local contents = configFile:read("*a")
        configFile:close()
        for index = 1, 3 do
            local value = tonumber(contents:match("FOVStep" .. tostring(index) .. "%s*=%s*([%d%.]+)"))
            if value and value >= 60.0 and value <= 110.0 then
                ConfiguredFOVSteps[index] = value
            end
        end
    end
end

local Modes = {
    { Name = "Default", Kind = "default" },
    { Name = string.format("Sane 1 (%.0f)", ConfiguredFOVSteps[1]), Value = ConfiguredFOVSteps[1] },
    { Name = string.format("Sane 2 (%.0f)", ConfiguredFOVSteps[2]), Value = ConfiguredFOVSteps[2] },
    { Name = string.format("Sane 3 (%.0f)", ConfiguredFOVSteps[3]), Value = ConfiguredFOVSteps[3] },
}
local CurrentModeIndex = 1
local CurrentMode = Modes[CurrentModeIndex]
local OriginalBehaviorFOV = nil
local OriginalFollowCameraFOV = nil
local OriginalManagerFOV = nil
local CurrentAnimInstanceAddress = nil
local CurrentControllerAddress = nil
local LoopHandle = nil
local ErrorLogged = false
local StatusLogged = {}
local CaptureLogged = false
local LastAppliedMode = nil
local IsValid, GetClassName

local function ReadProperty(object, name)
    local ok, value = pcall(function() return object[name] end)
    return ok and value or nil
end

local function ObjectName(object)
    if not IsValid(object) then return tostring(object) end
    local ok, name = pcall(function() return object:GetFullName() end)
    return ok and name or GetClassName(object)
end

local function ReadActiveViewFOV(cameraManager)
    if not IsValid(cameraManager) then return nil end
    local ok, value = pcall(function() return cameraManager.CameraCachePrivate.POV.FOV end)
    if ok and type(value) == "number" and value > 0 then return value end
    ok, value = pcall(function() return cameraManager.ViewTarget.POV.FOV end)
    if ok and type(value) == "number" and value > 0 then return value end
    return nil
end

local function GetObjectPath(object)
    local name = ObjectName(object)
    return name:match("^.-%s(.+)$") or name
end

local function FindCameraBehaviorAnimInstance(component)
    local ok, animInstance = pcall(function() return component:GetAnimInstance() end)
    if ok and IsValid(animInstance) then return animInstance end

    local componentPath = GetObjectPath(component)
    local allOk, instances = pcall(function() return FindAllOf("PlayerCameraBehavior_ABP_C") end)
    if not allOk or type(instances) ~= "table" then return nil end

    for _, candidate in ipairs(instances) do
        if IsValid(candidate) then
            local outerOk, outer = pcall(function() return candidate:GetOuter() end)
            if outerOk and outer == component then return candidate end

            local candidatePath = GetObjectPath(candidate)
            if type(candidatePath) == "string" and string.find(candidatePath, componentPath, 1, true) then
                return candidate
            end
        end
    end
    return nil
end

local function ReportOnce(key, message)
    if not StatusLogged[key] then
        StatusLogged[key] = true
        print("[CameraFOVMod] " .. message .. "\n")
    end
end

IsValid = function(object)
    if not object then return false end
    local ok, valid = pcall(function() return object:IsValid() end)
    return ok and valid
end

GetClassName = function(object)
    local ok, name = pcall(function() return object:GetClass():GetFullName() end)
    if ok then return name end
    return "<unknown class>"
end

local function ApplyMode(playerController)
    if not IsValid(playerController) then
        ReportOnce("no_controller", "No valid PlayerController")
        return false
    end
    ReportOnce("controller", "PlayerController class: " .. GetClassName(playerController))

    local pawn = playerController.Pawn
    if not IsValid(pawn) then
        ReportOnce("no_pawn", "PlayerController has no valid Pawn yet")
        return false
    end
    ReportOnce("pawn", "Player Pawn class: " .. GetClassName(pawn))

    local cameraBehaviorComponent = pawn.m_CameraBehavior
    local followCamera = pawn.m_FollowCamera
    if not IsValid(cameraBehaviorComponent) then
        ReportOnce("no_behavior_component", "Pawn.m_CameraBehavior is missing or invalid")
        return false
    end
    if not IsValid(followCamera) then
        ReportOnce("no_follow_camera", "Pawn.m_FollowCamera is missing or invalid")
        return false
    end
    ReportOnce("camera_components", "Found m_CameraBehavior and m_FollowCamera")

    local cameraManager = playerController.PlayerCameraManager
    local activeViewFOV = ReadActiveViewFOV(cameraManager)
    if not StatusLogged["camera_trace"] then
        StatusLogged["camera_trace"] = true
        print("[CameraFOVMod] Follow camera object: " .. ObjectName(followCamera) .. " (FieldOfView=" .. tostring(ReadProperty(followCamera, "FieldOfView")) .. ")\n")
        print("[CameraFOVMod] Camera behavior object: " .. ObjectName(cameraBehaviorComponent) .. " (AnimClass=" .. ObjectName(ReadProperty(cameraBehaviorComponent, "AnimClass")) .. ")\n")
        print("[CameraFOVMod] Camera manager: " .. ObjectName(cameraManager) .. "; active view FOV=" .. tostring(activeViewFOV) .. "; DefaultFOV=" .. tostring(ReadProperty(cameraManager, "DefaultFOV")) .. "; GetFOVAngle=" .. tostring((function() local ok, v = pcall(function() return cameraManager:GetFOVAngle() end); return ok and v or "error" end)()) .. "\n")
        local viewTarget = ReadProperty(cameraManager, "ViewTarget")
        print("[CameraFOVMod] View target: " .. tostring(ReadProperty(viewTarget, "Target")) .. "; target class=" .. ObjectName(ReadProperty(viewTarget, "Target")) .. "; POV FOV=" .. tostring(ReadProperty(ReadProperty(viewTarget, "POV"), "FOV")) .. "\n")
        local modifierList = ReadProperty(cameraManager, "ModifierList")
        if type(modifierList) == "table" then
            for index, modifier in ipairs(modifierList) do
                if index > 8 then break end
                print("[CameraFOVMod] Camera modifier " .. tostring(index) .. ": " .. ObjectName(modifier) .. " (class=" .. GetClassName(modifier) .. ")\n")
            end
        else
            print("[CameraFOVMod] Camera modifier list readback: " .. tostring(modifierList) .. "\n")
        end
        for _, className in ipairs({"CameraAnimInstance", "PlayerCameraBehavior_ABP_C"}) do
            local ok, instances = pcall(function() return FindAllOf(className) end)
            local count = 0
            if ok and type(instances) == "table" then
                for _, instance in ipairs(instances) do
                    if IsValid(instance) then
                        count = count + 1
                        if count <= 6 then
                            print("[CameraFOVMod] " .. className .. " instance " .. tostring(count) .. ": " .. ObjectName(instance)
                                .. "; Default FOV=" .. tostring(ReadProperty(instance, "Default FOV"))
                                .. "; Scope FOV Coefficient=" .. tostring(ReadProperty(instance, "Scope FOV Coefficient"))
                                .. "; m_AnimatedCameraFieldOfView=" .. tostring(ReadProperty(instance, "m_AnimatedCameraFieldOfView"))
                                .. "; m_ADSBlendAlpha=" .. tostring(ReadProperty(instance, "m_ADSBlendAlpha")) .. "\n")
                        end
                    end
                end
            end
            print("[CameraFOVMod] " .. className .. " live instance count=" .. tostring(count) .. (ok and "" or "; lookup error=" .. tostring(instances)) .. "\n")
        end
    end

    local animInstance = FindCameraBehaviorAnimInstance(cameraBehaviorComponent)
    if IsValid(animInstance) then
        ReportOnce("anim_instance", "Using player camera behavior instance: " .. ObjectName(animInstance))
    else
        ReportOnce("no_anim_instance", "Could not find a live PlayerCameraBehavior_ABP_C under m_CameraBehavior")
        return false
    end

    local animAddress = IsValid(animInstance) and animInstance:GetAddress() or nil
    if OriginalFollowCameraFOV == nil then
        CurrentAnimInstanceAddress = animAddress
        OriginalBehaviorFOV = animInstance["Default FOV"]
        local baselineFOV = OriginalBehaviorFOV or activeViewFOV
        if baselineFOV and baselineFOV > 0 then
            OriginalFollowCameraFOV = baselineFOV
            OriginalManagerFOV = IsValid(cameraManager) and cameraManager.DefaultFOV or nil
        end
        if OriginalFollowCameraFOV and not CaptureLogged then
            CaptureLogged = true
            print(string.format(
                "[CameraFOVMod] Captured defaults: active view %s, behavior %s, follow camera %s, manager %s\n",
                tostring(activeViewFOV), tostring(OriginalBehaviorFOV), tostring(ReadProperty(followCamera, "FieldOfView")), tostring(OriginalManagerFOV)
            ))
        end
    end
    if not OriginalFollowCameraFOV then
        ReportOnce("waiting_for_baseline", "Waiting for a valid active camera FOV before applying a mode")
        return false
    end

    local targetFOV
    if CurrentMode.Kind == "default" then
        targetFOV = OriginalBehaviorFOV or OriginalFollowCameraFOV
    else
        targetFOV = CurrentMode.Value
    end

    local animWriteOk, animWriteError = pcall(function() animInstance["Default FOV"] = targetFOV end)

    if LastAppliedMode ~= CurrentModeIndex then
        LastAppliedMode = CurrentModeIndex
        local appliedActiveFOV = ReadActiveViewFOV(cameraManager)
        print(string.format(
            "[CameraFOVMod] Applied %s (%.1f): camera behavior Default FOV readback %s, active view now %s, GetFOVAngle %s\n",
            CurrentMode.Name, targetFOV,
            tostring(animWriteOk and animInstance["Default FOV"]),
            tostring(appliedActiveFOV),
            tostring((function() local ok, v = pcall(function() return cameraManager:GetFOVAngle() end); return ok and v or "error" end)())
        ))
    end
    if not animWriteOk then ReportOnce("anim_write_error", "Camera behavior Default FOV write failed: " .. tostring(animWriteError)) end

    return true
end

local function FindControllerByAddress(address)
    local controllers = FindAllOf("PlayerController")
    if type(controllers) ~= "table" then return nil end
    for _, controller in ipairs(controllers) do
        local ok, matches = pcall(function()
            return controller:IsValid() and controller:GetAddress() == address
        end)
        if ok and matches then return controller end
    end
    return nil
end

local function UpdateCamera()
    local playerController = CurrentControllerAddress and FindControllerByAddress(CurrentControllerAddress)
        or FindFirstOf("PlayerController")
    local ok, err = pcall(function() ApplyMode(playerController) end)
    if not ok and not ErrorLogged then
        ErrorLogged = true
        print("[CameraFOVMod] Camera update failed: " .. tostring(err) .. "\n")
    end
end

local function StartCameraLoop(address)
    if LoopHandle then
        pcall(function() CancelDelayedAction(LoopHandle) end)
        LoopHandle = nil
    end
    CurrentControllerAddress = address
    LoopHandle = LoopInGameThreadWithDelay(16, UpdateCamera)
end

local function CycleMode()
    CurrentModeIndex = (CurrentModeIndex % #Modes) + 1
    CurrentMode = Modes[CurrentModeIndex]
    ErrorLogged = false
    print("[CameraFOVMod] Mode: " .. CurrentMode.Name .. "\n")
    UpdateCamera()
end

if RegisterKeyBind and Key and Key.F6 then
    local ok, err = pcall(function() RegisterKeyBind(Key.F6, CycleMode) end)
    if not ok then
        print("[CameraFOVMod] Could not register F6 mode toggle: " .. tostring(err) .. "\n")
    else
        print("[CameraFOVMod] F6 cycles Default -> " .. Modes[2].Name .. " -> " .. Modes[3].Name .. " -> " .. Modes[4].Name .. " -> Default\n")
    end
else
    print("[CameraFOVMod] Keybind API unavailable; F6 mode toggle not registered\n")
end

RegisterHook("/Script/Engine.PlayerController:ClientRestart",
    function(self, NewPawn)
    end,
    function(self, NewPawn)
        local ok, err = pcall(function()
            local playerController = self:get()
            if not IsValid(playerController) then
                ReportOnce("invalid_hook_controller", "ClientRestart supplied an invalid PlayerController")
                return
            end
            CurrentControllerAddress = playerController:GetAddress()
            print("[CameraFOVMod] ClientRestart received " .. GetClassName(playerController) .. "\n")
            StartCameraLoop(CurrentControllerAddress)
            ApplyMode(playerController)
        end)
        if not ok then
            print("[CameraFOVMod] ClientRestart hook failed: " .. tostring(err) .. "\n")
        end
    end
)

print("[CameraFOVMod] Enabled; starting in Default mode\n")
