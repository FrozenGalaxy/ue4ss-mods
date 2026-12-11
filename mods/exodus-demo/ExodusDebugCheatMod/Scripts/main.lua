local MOD_NAME = "ExodusDebugCheatMod"
local MOVE_FLYING = 5
local MOVE_WALKING = 1

local ImmortalityHandles = {}
local FlyOverrides = {}
local NoClipStates = {}
local CachedController = nil
local CachedPawn = nil
local LastKeyFire = {}
local FLIGHT_STEP = 140.0

local function IsValid(object)
    if not object then return false end
    local ok, valid = pcall(function() return object:IsValid() end)
    return ok and valid
end

local function Read(object, property)
    local ok, value = pcall(function() return object[property] end)
    if ok then return value end
    return nil
end

local function Address(object)
    if not IsValid(object) then return nil end
    local ok, address = pcall(function() return object:GetAddress() end)
    return ok and tostring(address) or nil
end

local function ClassName(object)
    if not IsValid(object) then return "<invalid>" end
    local ok, name = pcall(function() return object:GetClass():GetFullName() end)
    return ok and name or "<unknown>"
end

local function ObjectName(object)
    if not IsValid(object) then return "<invalid>" end
    local ok, name = pcall(function() return object:GetFullName() end)
    return ok and name or "<unknown>"
end

local function Reply(ar, message)
    local line = "[" .. MOD_NAME .. "] " .. message
    print(line .. "\n")
    if ar then pcall(function() ar:Log(line) end) end
    return true
end

local function GetPlayerContext()
    if IsValid(CachedController) then
        local pawn = Read(CachedController, "Pawn")
        if not IsValid(pawn) and IsValid(CachedPawn) then pawn = CachedPawn end
        if IsValid(pawn) then return CachedController, pawn end
        return CachedController, nil
    end

    local helpersOk, UEHelpers = pcall(require, "UEHelpers")
    if not helpersOk or not UEHelpers then return nil, nil end

    local controllerOk, controller = pcall(function() return UEHelpers.GetPlayerController() end)
    if not controllerOk or not IsValid(controller) then return nil, nil end
    local pawn = Read(controller, "Pawn")
    if not IsValid(pawn) then return controller, nil end
    return controller, pawn
end

RegisterHook("/Script/Engine.PlayerController:ClientRestart",
    function() end,
    function(self, newPawn)
        local controllerOk, controller = pcall(function() return self:get() end)
        if not controllerOk or not IsValid(controller) then return end

        local pawn = nil
        if newPawn then
            local pawnOk, value = pcall(function() return newPawn:get() end)
            if pawnOk and IsValid(value) then pawn = value end
        end
        if not IsValid(pawn) then
            local value = Read(controller, "Pawn")
            if IsValid(value) then pawn = value end
        end

        CachedController = controller
        CachedPawn = pawn
        print("[" .. MOD_NAME .. "] Cached ClientRestart context: controller=" .. ClassName(controller)
            .. "; pawn=" .. ClassName(pawn) .. "\n")
    end
)

local function GetMovement(pawn)
    local movement = Read(pawn, "CharacterMovement")
    if IsValid(movement) then return movement end
    return nil
end

local function ReadCollisionEnabled(component)
    if not IsValid(component) then return nil end
    local ok, value = pcall(function() return component:GetCollisionEnabled() end)
    if ok and type(value) == "number" then return value end
    value = Read(component, "CollisionEnabled")
    if type(value) == "number" then return value end
    return nil
end

local function CollisionText(pawn)
    local capsule = Read(pawn, "CapsuleComponent")
    local collision = ReadCollisionEnabled(capsule)
    if collision ~= nil then return "capsule collision=" .. tostring(collision) end
    local ok, value = pcall(function() return pawn:GetActorEnableCollision() end)
    return "actor collision=" .. (ok and tostring(value) or "unavailable")
end

local function StepManualFlight(direction)
    local controller, pawn = GetPlayerContext()
    if not IsValid(controller) or not IsValid(pawn) then return end
    local movement = GetMovement(pawn)
    local address = Address(movement)
    local state = address and FlyOverrides[address]
    if not state or not state.Manual then return end

    local rotationOk, rotation = pcall(function() return controller:GetControlRotation() end)
    local locationOk, location = pcall(function() return pawn:GetActorLocation() end)
    if not rotationOk or not locationOk or not rotation or not location then return end

    local yaw = math.rad(tonumber(rotation.Yaw) or 0.0)
    local pitch = math.rad(tonumber(rotation.Pitch) or 0.0)
    local dx, dy, dz = 0.0, 0.0, 0.0
    if direction == "forward" or direction == "back" then
        local sign = direction == "forward" and 1.0 or -1.0
        dx = math.cos(yaw) * math.cos(pitch) * sign * FLIGHT_STEP
        dy = math.sin(yaw) * math.cos(pitch) * sign * FLIGHT_STEP
        dz = math.sin(pitch) * sign * FLIGHT_STEP
    elseif direction == "right" or direction == "left" then
        local sign = direction == "right" and 1.0 or -1.0
        dx = -math.sin(yaw) * sign * FLIGHT_STEP
        dy = math.cos(yaw) * sign * FLIGHT_STEP
    elseif direction == "up" or direction == "down" then
        dz = (direction == "up" and 1.0 or -1.0) * FLIGHT_STEP
    end

    local destination = {
        X = (tonumber(location.X) or 0.0) + dx,
        Y = (tonumber(location.Y) or 0.0) + dy,
        Z = (tonumber(location.Z) or 0.0) + dz,
    }
    local targetRotation = {
        Pitch = tonumber(rotation.Pitch) or 0.0,
        Yaw = tonumber(rotation.Yaw) or 0.0,
        Roll = tonumber(rotation.Roll) or 0.0,
    }
    local teleportOk, teleportResult = pcall(function()
        return pawn:K2_TeleportTo(destination, targetRotation)
    end)
    local afterOk, after = pcall(function() return pawn:GetActorLocation() end)
    print("[" .. MOD_NAME .. "] Manual flight step " .. direction .. "; TeleportTo="
        .. (teleportOk and tostring(teleportResult) or ("error: " .. tostring(teleportResult)))
        .. "; position=" .. (afterOk and (tostring(after.X) .. "," .. tostring(after.Y) .. "," .. tostring(after.Z)) or "unavailable") .. "\n")
end

local function EnableFly(pawn)
    local movement = GetMovement(pawn)
    if not movement then return false, "the player has no valid character movement component" end

    local address = Address(movement)
    if not address then return false, "could not identify the movement component" end
    if FlyOverrides[address] then return true, "already enabled" end

    local originalMode = Read(movement, "MovementMode")
    if type(originalMode) ~= "number" then return false, "could not read the current movement mode" end
    local originalCustomMode = Read(movement, "CustomMovementMode")
    if type(originalCustomMode) ~= "number" then originalCustomMode = 0 end
    local state = {
        Component = movement,
        Pawn = pawn,
        OriginalMode = originalMode,
        OriginalCustomMode = originalCustomMode,
        OriginalCheatFlying = Read(movement, "bCheatFlying"),
    }
    if type(state.OriginalCheatFlying) ~= "boolean" then state.OriginalCheatFlying = false end
    local actorCollision = Read(pawn, "bActorEnableCollision")
    if type(actorCollision) ~= "boolean" then
        local readOk, value = pcall(function() return pawn:GetActorEnableCollision() end)
        if readOk and type(value) == "boolean" then actorCollision = value end
    end
    state.OriginalActorCollision = actorCollision
    state.OriginalGravityScale = Read(movement, "GravityScale")

    local attempts = {}
    local controller = IsValid(CachedController) and CachedController or nil
    local cheatManager = controller and Read(controller, "CheatManager") or nil
    if IsValid(cheatManager) then
        local ok, err = pcall(function() cheatManager:Fly() end)
        attempts[#attempts + 1] = "CheatManager.Fly=" .. (ok and "called" or tostring(err))
    else
        attempts[#attempts + 1] = "CheatManager=unavailable"
    end

    if Read(movement, "MovementMode") ~= MOVE_FLYING then
        local ok, err = pcall(function() pawn:ClientCheatFly() end)
        attempts[#attempts + 1] = "ClientCheatFly=" .. (ok and "called" or tostring(err))
    end

    if Read(movement, "MovementMode") ~= MOVE_FLYING then
        local ok, key = pcall(function()
            return movement:ApplyMovementModeOverrideForBlueprint(MOVE_FLYING, 0)
        end)
        if ok and type(key) == "number" then
            state.OverrideKey = key
            attempts[#attempts + 1] = "movement override key=" .. tostring(key)
        else
            attempts[#attempts + 1] = "movement override=" .. tostring(key)
        end
    end

    if Read(movement, "MovementMode") ~= MOVE_FLYING then
        local ok, err = pcall(function() movement:SetMovementMode(MOVE_FLYING, 0) end)
        attempts[#attempts + 1] = "SetMovementMode=" .. (ok and "called" or tostring(err))
    end

    local modeAfter = Read(movement, "MovementMode")
    if modeAfter ~= MOVE_FLYING then
        local collisionCanChange = type(actorCollision) == "boolean"
        if collisionCanChange then
            local collisionOk = pcall(function() pawn:SetActorEnableCollision(false) end)
            local readOk, collisionAfter = pcall(function() return pawn:GetActorEnableCollision() end)
            collisionCanChange = collisionOk and readOk and collisionAfter == false
        end
        if collisionCanChange then
            pcall(function() movement.GravityScale = 0.0 end)
            state.Manual = true
            FlyOverrides[address] = state
            return true, "manual flight active; use W/A/S/D and Q/E for camera-relative steps; movement mode remains " .. tostring(modeAfter)
                .. "; gravity scale readback=" .. tostring(Read(movement, "GravityScale"))
        end
        if state.OverrideKey ~= nil then pcall(function() movement:RemoveMovementModeOverrideByKey(state.OverrideKey) end) end
        if Read(movement, "bCheatFlying") ~= state.OriginalCheatFlying then
            pcall(function() movement.bCheatFlying = state.OriginalCheatFlying end)
        end
        return false, "MovementMode stayed at " .. tostring(modeAfter)
            .. " and actor collision could not be disabled; " .. table.concat(attempts, "; ")
    end

    FlyOverrides[address] = state
    return true, "MovementMode readback=" .. tostring(modeAfter) .. "; " .. table.concat(attempts, "; ")
end

local function DisableFly(pawn, forceWalking)
    local movement = GetMovement(pawn)
    if not movement then return false, "the player has no valid character movement component" end

    local address = Address(movement)
    local state = address and FlyOverrides[address]
    if not state and not forceWalking then return true, "already disabled" end

    local controller = IsValid(CachedController) and CachedController or nil
    local cheatManager = controller and Read(controller, "CheatManager") or nil
    local attempts = {}
    if IsValid(cheatManager) then
        local ok, err = pcall(function() cheatManager:Walk() end)
        attempts[#attempts + 1] = "CheatManager.Walk=" .. (ok and "called" or tostring(err))
    end
    local walkPawn = state and state.Pawn or pawn
    if IsValid(walkPawn) then
        local ok, err = pcall(function() walkPawn:ClientCheatWalk() end)
        attempts[#attempts + 1] = "ClientCheatWalk=" .. (ok and "called" or tostring(err))
    end
    if state and state.OverrideKey ~= nil then
        local ok, err = pcall(function() movement:RemoveMovementModeOverrideByKey(state.OverrideKey) end)
        attempts[#attempts + 1] = "RemoveMovementModeOverrideByKey=" .. (ok and "called" or tostring(err))
    end

    local targetMode = forceWalking and MOVE_WALKING or state.OriginalMode
    local targetCustomMode = forceWalking and 0 or state.OriginalCustomMode
    local setOk, setError = pcall(function() movement:SetMovementMode(targetMode, targetCustomMode) end)
    attempts[#attempts + 1] = "SetMovementMode=" .. (setOk and "called" or tostring(setError))
    if state then
        local cheatFlyingOk, cheatFlyingError = pcall(function() movement.bCheatFlying = state.OriginalCheatFlying end)
        attempts[#attempts + 1] = "bCheatFlying restore=" .. (cheatFlyingOk and "called" or tostring(cheatFlyingError))
        if state.OriginalGravityScale ~= nil then
            local gravityOk, gravityError = pcall(function() movement.GravityScale = state.OriginalGravityScale end)
            attempts[#attempts + 1] = "GravityScale restore=" .. (gravityOk and "called" or tostring(gravityError))
        end
        if state.Manual and type(state.OriginalActorCollision) == "boolean" then
            local collisionOk, collisionError = pcall(function() state.Pawn:SetActorEnableCollision(state.OriginalActorCollision) end)
            attempts[#attempts + 1] = "actor collision restore=" .. (collisionOk and "called" or tostring(collisionError))
        end
    end

    local modeAfter = Read(movement, "MovementMode")
    if state and (modeAfter == targetMode or state.Manual) then
        FlyOverrides[address] = nil
    end

    if modeAfter == targetMode then
        return true, "MovementMode restored to " .. tostring(modeAfter) .. "; " .. table.concat(attempts, "; ")
    end
    return false, "MovementMode recovery readback=" .. tostring(modeAfter) .. "; " .. table.concat(attempts, "; ")
end

local function SetNoClip(pawn, enabled)
    local address = Address(pawn)
    if not address then return false, "could not identify the player pawn" end

    if enabled then
        if NoClipStates[address] then return true, "already enabled" end
        local actorCollision = Read(pawn, "bActorEnableCollision")
        if type(actorCollision) ~= "boolean" then
            local readOk, value = pcall(function() return pawn:GetActorEnableCollision() end)
            if readOk and type(value) == "boolean" then actorCollision = value end
        end
        local capsule = Read(pawn, "CapsuleComponent")
        local capsuleCollision = ReadCollisionEnabled(capsule)
        local controller = IsValid(CachedController) and CachedController or nil
        local cheatManager = controller and Read(controller, "CheatManager") or nil
        local nativeActions = {}
        if IsValid(cheatManager) then
            local ok, err = pcall(function() cheatManager:Ghost() end)
            nativeActions[#nativeActions + 1] = "CheatManager.Ghost=" .. (ok and "called" or tostring(err))
        end
        local ghostOk, ghostError = pcall(function() pawn:ClientCheatGhost() end)
        nativeActions[#nativeActions + 1] = "ClientCheatGhost=" .. (ghostOk and "called" or tostring(ghostError))

        local collisionOverride = Read(pawn, "m_CharacterCollisionOverrideComponent")
        if IsValid(collisionOverride) then
            local request = {
                m_OverrideCollisionEnabled = 0,
                m_bAlsoAffectsMovement = true,
            }
            local beforeOk, before = pcall(function() return collisionOverride:IsCollisionOverrideEnabled() end)
            local collisionOk, key = pcall(function()
                return collisionOverride:SetCharacterCollisionOverride(request)
            end)
            local afterOk, after = pcall(function() return collisionOverride:IsCollisionOverrideEnabled() end)
            if collisionOk and type(key) == "number" and afterOk and after == true then
                NoClipStates[address] = {
                    Pawn = pawn,
                    CollisionOverride = collisionOverride,
                    CollisionOverrideKey = key,
                    CollisionOverrideBefore = beforeOk and before or nil,
                    NativeGhostCalled = true,
                }
                return true, "collision override key=" .. tostring(key)
                    .. "; IsCollisionOverrideEnabled=true; " .. table.concat(nativeActions, "; ")
            end
            if collisionOk and type(key) == "number" then
                pcall(function() collisionOverride:PopCharacterCollisionOverride(key) end)
            end
            nativeActions[#nativeActions + 1] = "character collision override ineffective (key="
                .. tostring(key) .. ", enabled=" .. (afterOk and tostring(after) or "unavailable") .. ")"
        end

        if type(actorCollision) == "boolean" then
            local collisionOk, collisionError = pcall(function() pawn:SetActorEnableCollision(false) end)
            local readOk, collisionAfter = pcall(function() return pawn:GetActorEnableCollision() end)
            if collisionOk and readOk and collisionAfter == false then
                NoClipStates[address] = { Pawn = pawn, ActorCollision = actorCollision, NativeGhostCalled = true }
                return true, table.concat(nativeActions, "; ") .. "; actor collision readback=false"
            end
            nativeActions[#nativeActions + 1] = "actor collision disable failed (readback=" .. tostring(collisionAfter)
                .. ", error=" .. tostring(collisionError) .. ")"
        end

        if IsValid(capsule) and capsuleCollision ~= nil then
            local collisionOk, collisionError = pcall(function() capsule:SetCollisionEnabled(0) end)
            if collisionOk and ReadCollisionEnabled(capsule) == 0 then
                NoClipStates[address] = {
                    Pawn = pawn,
                    Capsule = capsule,
                    CapsuleCollision = capsuleCollision,
                    NativeGhostCalled = true,
                }
                return true, table.concat(nativeActions, "; ") .. "; capsule collision readback=0"
            end
            nativeActions[#nativeActions + 1] = "capsule collision disable failed (readback="
                .. tostring(ReadCollisionEnabled(capsule)) .. ", error=" .. tostring(collisionError) .. ")"
        end
        DisableFly(pawn, true)
        return false, "noclip failed; " .. table.concat(nativeActions, "; ")
    end

    local state = NoClipStates[address]
    if state then
        if state.NativeGhostCalled then
            local controller = IsValid(CachedController) and CachedController or nil
            local cheatManager = controller and Read(controller, "CheatManager") or nil
            if IsValid(cheatManager) then pcall(function() cheatManager:Walk() end) end
            pcall(function() pawn:ClientCheatWalk() end)
        end
        local collisionOk, collisionError
        if IsValid(state.CollisionOverride) and state.CollisionOverrideKey ~= nil then
            collisionOk, collisionError = pcall(function()
                state.CollisionOverride:PopCharacterCollisionOverride(state.CollisionOverrideKey)
            end)
            if not collisionOk then return false, "could not pop collision override: " .. tostring(collisionError) end
        elseif IsValid(state.Capsule) then
            collisionOk, collisionError = pcall(function()
                state.Capsule:SetCollisionEnabled(state.CapsuleCollision)
            end)
            if not collisionOk or ReadCollisionEnabled(state.Capsule) ~= state.CapsuleCollision then
                return false, "could not restore capsule collision: " .. tostring(collisionError or "readback mismatch")
            end
        else
            collisionOk, collisionError = pcall(function()
                pawn:SetActorEnableCollision(state.ActorCollision)
            end)
            if not collisionOk then return false, "could not restore actor collision: " .. tostring(collisionError) end
        end
        NoClipStates[address] = nil
        return true, CollisionText(pawn) .. "; noclip collision state restored"
    end

    return true, "already disabled"
end

local function ToggleImmortality(pawn, operation)
    local deathComponent = Read(pawn, "m_DeathComponent")
    if not IsValid(deathComponent) then return false, "the player has no valid death component" end

    local address = Address(deathComponent)
    if not address then return false, "could not identify the death component" end
    local state = ImmortalityHandles[address]
    local immortalOk, immortal = pcall(function() return deathComponent:IsImmortal() end)
    local observed = immortalOk and tostring(immortal) or "unavailable"

    if operation == "status" then return true, "IsImmortal=" .. observed end
    if operation == "off" or (operation ~= "on" and state) then
        if not state then return true, "no mod-owned immortality handle; IsImmortal=" .. observed end
        local removeOk, removeError = pcall(function() deathComponent:RemoveImmortality(state.Handle) end)
        if not removeOk then return false, "could not remove mod-owned handle: " .. tostring(removeError) end
        ImmortalityHandles[address] = nil
        local checkOk, checkValue = pcall(function() return deathComponent:IsImmortal() end)
        return true, "removed mod-owned handle; IsImmortal=" .. (checkOk and tostring(checkValue) or "unavailable")
    end

    if state then return true, "already enabled; IsImmortal=" .. observed end
    local addOk, handle = pcall(function() return deathComponent:AddImmortality(MOD_NAME) end)
    if not addOk or type(handle) ~= "number" then
        return false, "AddImmortality did not return a handle: " .. tostring(handle)
    end
    ImmortalityHandles[address] = { Component = deathComponent, Handle = handle }
    local checkOk, checkValue = pcall(function() return deathComponent:IsImmortal() end)
    return true, "added mod-owned handle " .. tostring(handle)
        .. "; IsImmortal=" .. (checkOk and tostring(checkValue) or "unavailable")
end

local function GetActiveGunMode(pawn)
    local weapon = Read(pawn, "EquippedWeapon")
    if not IsValid(weapon) then return nil, "no equipped weapon component was found" end
    local ok, gunMode = pcall(function() return weapon:GetActiveGunMode() end)
    if not ok or not IsValid(gunMode) then return nil, "the equipped weapon has no active gun mode" end
    return gunMode
end

local function AmmoText(gunMode)
    local parts = {}
    for _, spec in ipairs({ { "GetAvailableAmmo", "available" }, { "GetReserveAmmo", "reserve" } }) do
        local ok, value = pcall(function() return gunMode[spec[1]](gunMode) end)
        parts[#parts + 1] = spec[2] .. "=" .. (ok and tostring(value) or "unavailable")
    end
    return table.concat(parts, ", ")
end

local function Register(name, callback)
    local registerHandler = RegisterConsoleCommandGlobalHandler
    if type(registerHandler) ~= "function" then registerHandler = RegisterConsoleCommandHandler end
    if type(registerHandler) ~= "function" then
        print("[" .. MOD_NAME .. "] No UE4SS console command registration API for " .. name .. "\n")
        return
    end
    local ok, err = pcall(registerHandler, name, callback)
    if ok then
        print("[" .. MOD_NAME .. "] Registered console command handler: " .. name .. "\n")
    else
        print("[" .. MOD_NAME .. "] Failed to register " .. name .. ": " .. tostring(err) .. "\n")
    end
end

Register("exodus_help", function(_, _, ar)
    return Reply(ar, "Commands: exodus_status; exodus_god [on|off|status]; exodus_fly [on|off]; exodus_noclip [on|off]; exodus_walk; exodus_ammo; exodus_refillmag")
end)

Register("exodus_status", function(_, _, ar)
    local controller, pawn = GetPlayerContext()
    if not IsValid(controller) then return Reply(ar, "No valid local PlayerController was found") end
    if not IsValid(pawn) then return Reply(ar, "Controller=" .. ClassName(controller) .. "; no valid player pawn") end

    local manager = Read(controller, "CheatManager")
    local cheatClass = Read(controller, "CheatClass")
    local movement = GetMovement(pawn)
    local deathComponent = Read(pawn, "m_DeathComponent")
    local weapon = Read(pawn, "EquippedWeapon")
    local movementMode = movement and Read(movement, "MovementMode") or "unavailable"
    local collision = Read(pawn, "bActorEnableCollision")
    local immortal = "unavailable"
    if IsValid(deathComponent) then
        local ok, value = pcall(function() return deathComponent:IsImmortal() end)
        if ok then immortal = tostring(value) end
    end
    Reply(ar, "controller=" .. ClassName(controller) .. "; pawn=" .. ClassName(pawn)
        .. "; cheatClass=" .. ClassName(cheatClass) .. "; cheatManager=" .. ClassName(manager)
        .. "; movement=" .. (movement and ClassName(movement) or "<invalid>")
        .. "; movementMode=" .. tostring(movementMode) .. "; collision=" .. tostring(collision)
        .. "; immortal=" .. immortal .. "; equippedWeapon=" .. ClassName(weapon))
    return true
end)

Register("exodus_god", function(_, parameters, ar)
    local _, pawn = GetPlayerContext()
    if not IsValid(pawn) then return Reply(ar, "No valid player pawn was found") end
    local operation = parameters[1] and string.lower(tostring(parameters[1])) or "toggle"
    if operation ~= "on" and operation ~= "off" and operation ~= "status" and operation ~= "toggle" then
        return Reply(ar, "Usage: exodus_god [on|off|status]")
    end
    local ok, message = ToggleImmortality(pawn, operation)
    return Reply(ar, (ok and "God mode: " or "God mode failed: ") .. message)
end)

Register("exodus_fly", function(_, parameters, ar)
    local _, pawn = GetPlayerContext()
    if not IsValid(pawn) then return Reply(ar, "No valid player pawn was found") end
    local operation = parameters[1] and string.lower(tostring(parameters[1])) or "toggle"
    local enabled = operation == "on" or (operation == "toggle" and not FlyOverrides[Address(GetMovement(pawn)) or ""])
    if operation ~= "on" and operation ~= "off" and operation ~= "toggle" then
        return Reply(ar, "Usage: exodus_fly [on|off]")
    end
    local ok, message
    if enabled then
        ok, message = EnableFly(pawn)
    else
        local noClip = NoClipStates[Address(pawn) or ""]
        if noClip then
            ok, message = SetNoClip(pawn, false)
        else
            ok, message = DisableFly(pawn)
        end
    end
    local movement = GetMovement(pawn)
    return Reply(ar, "Fly mode " .. (ok and (enabled and "requested" or "restored") or "failed")
        .. "; mode readback=" .. tostring(movement and Read(movement, "MovementMode") or "unavailable")
        .. "; " .. tostring(message))
end)

Register("exodus_noclip", function(_, parameters, ar)
    local _, pawn = GetPlayerContext()
    if not IsValid(pawn) then return Reply(ar, "No valid player pawn was found") end
    local operation = parameters[1] and string.lower(tostring(parameters[1])) or "toggle"
    local address = Address(pawn)
    local enabled = operation == "on" or (operation == "toggle" and address and not NoClipStates[address])
    if operation ~= "on" and operation ~= "off" and operation ~= "toggle" then
        return Reply(ar, "Usage: exodus_noclip [on|off]")
    end
    local ok, message = SetNoClip(pawn, enabled)
    return Reply(ar, "Noclip " .. (ok and (enabled and "enabled" or "disabled") or "failed") .. "; " .. tostring(message))
end)

Register("exodus_walk", function(_, _, ar)
    local _, pawn = GetPlayerContext()
    if not IsValid(pawn) then return Reply(ar, "No valid player pawn was found") end
    local address = Address(pawn)
    local noClip = address and NoClipStates[address]
    if noClip then
        local collisionOk, collisionResult = SetNoClip(pawn, false)
        if not collisionOk then return Reply(ar, "Could not restore collision: " .. tostring(collisionResult)) end
    end
    local ok, message = DisableFly(pawn, true)
    local movement = GetMovement(pawn)
    return Reply(ar, "Walk recovery " .. (ok and "requested" or "failed")
        .. "; mode readback=" .. tostring(movement and Read(movement, "MovementMode") or "unavailable")
        .. "; " .. tostring(message))
end)

Register("exodus_ammo", function(_, _, ar)
    local _, pawn = GetPlayerContext()
    if not IsValid(pawn) then return Reply(ar, "No valid player pawn was found") end
    local gunMode, err = GetActiveGunMode(pawn)
    if not gunMode then return Reply(ar, "Ammo status unavailable: " .. err) end
    return Reply(ar, "Active gun mode=" .. ClassName(gunMode) .. "; " .. AmmoText(gunMode))
end)

Register("exodus_refillmag", function(_, _, ar)
    local _, pawn = GetPlayerContext()
    if not IsValid(pawn) then return Reply(ar, "No valid player pawn was found") end
    local gunMode, err = GetActiveGunMode(pawn)
    if not gunMode then return Reply(ar, "Magazine refill unavailable: " .. err) end
    local before = AmmoText(gunMode)
    local refillOk, refillError = pcall(function() gunMode:RefillMagazine() end)
    if not refillOk then return Reply(ar, "RefillMagazine failed: " .. tostring(refillError)) end
    return Reply(ar, "RefillMagazine called; before {" .. before .. "}; after {" .. AmmoText(gunMode) .. "}")
end)

local function ToggleFlyFromKey()
    local _, pawn = GetPlayerContext()
    if not IsValid(pawn) then
        print("[" .. MOD_NAME .. "] F7: no valid player pawn\n")
        return
    end
    local movement = GetMovement(pawn)
    local address = Address(movement)
    local enabled = address and not FlyOverrides[address]
    local ok, message
    if enabled then
        ok, message = EnableFly(pawn)
    else
        ok, message = DisableFly(pawn)
    end
    print("[" .. MOD_NAME .. "] F7 flight " .. (ok and (enabled and "enabled" or "disabled") or "failed")
        .. "; movement mode=" .. tostring(movement and Read(movement, "MovementMode") or "unavailable")
        .. "; " .. tostring(message) .. "\n")
end

local function ToggleNoClipFromKey()
    local _, pawn = GetPlayerContext()
    if not IsValid(pawn) then
        print("[" .. MOD_NAME .. "] F8: no valid player pawn\n")
        return
    end
    local address = Address(pawn)
    local enabled = address and not NoClipStates[address]
    local ok, message = SetNoClip(pawn, enabled)
    print("[" .. MOD_NAME .. "] F8 noclip " .. (ok and (enabled and "enabled" or "disabled") or "failed")
        .. "; " .. CollisionText(pawn)
        .. "; " .. tostring(message) .. "\n")
end

local function RecoverWalkFromKey()
    local _, pawn = GetPlayerContext()
    if not IsValid(pawn) then
        print("[" .. MOD_NAME .. "] F9: no valid player pawn\n")
        return
    end
    local address = Address(pawn)
    local noClip = address and NoClipStates[address]
    if noClip then
        local collisionOk, collisionError = SetNoClip(pawn, false)
        if not collisionOk then
            print("[" .. MOD_NAME .. "] F9 could not restore collision: " .. tostring(collisionError) .. "\n")
            return
        end
    end
    local ok, message = DisableFly(pawn, true)
    local movement = GetMovement(pawn)
    print("[" .. MOD_NAME .. "] F9 recovery " .. (ok and "requested" or "failed")
        .. "; movement mode=" .. tostring(movement and Read(movement, "MovementMode") or "unavailable")
        .. "; " .. CollisionText(pawn)
        .. "; " .. tostring(message) .. "\n")
end

local function RegisterTestKey(keyName, callback)
    if not RegisterKeyBind or not Key or not Key[keyName] then
        print("[" .. MOD_NAME .. "] Keybind API unavailable for " .. keyName .. "\n")
        return
    end
    local wrappedCallback = function()
        local now = os.clock()
        local last = LastKeyFire[keyName]
        if last and now - last < 0.4 then return end
        LastKeyFire[keyName] = now
        callback()
    end
    local ok, err = pcall(function() RegisterKeyBind(Key[keyName], wrappedCallback) end)
    if not ok then
        print("[" .. MOD_NAME .. "] Could not register " .. keyName .. ": " .. tostring(err) .. "\n")
    else
        print("[" .. MOD_NAME .. "] Registered " .. keyName .. " test key\n")
    end
end

local function RegisterFlightStepKey(keyName, direction)
    if not RegisterKeyBind or not Key or not Key[keyName] then return end
    local ok, err = pcall(function()
        RegisterKeyBind(Key[keyName], function() StepManualFlight(direction) end)
    end)
    if not ok then
        print("[" .. MOD_NAME .. "] Could not register flight step key " .. keyName .. ": " .. tostring(err) .. "\n")
    else
        print("[" .. MOD_NAME .. "] Registered manual flight step key " .. keyName .. "\n")
    end
end

RegisterTestKey("F7", ToggleFlyFromKey)
RegisterTestKey("F8", ToggleNoClipFromKey)
RegisterTestKey("F9", RecoverWalkFromKey)
RegisterFlightStepKey("W", "forward")
RegisterFlightStepKey("S", "back")
RegisterFlightStepKey("A", "left")
RegisterFlightStepKey("D", "right")
RegisterFlightStepKey("Q", "down")
RegisterFlightStepKey("E", "up")

print("[" .. MOD_NAME .. "] Ready. Commands: exodus_help, exodus_fly, exodus_noclip, exodus_walk. Keys: F7 flight, WASD/QE flight steps, F8 noclip, F9 recovery.\n")
