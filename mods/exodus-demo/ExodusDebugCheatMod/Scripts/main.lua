local MOD_NAME = "ExodusDebugCheatMod"
local CommandCallbacks = {}
local CachedController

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

local function Reply(ar, message)
    local line = "[" .. MOD_NAME .. "] " .. message
    print(line .. "\n")
    if ar then pcall(function() ar:Log(line) end) end
    return true
end

local function GetPlayerContext()
    if IsValid(CachedController) then
        local pawn = Read(CachedController, "Pawn")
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
        print("[" .. MOD_NAME .. "] Cached ClientRestart context: controller=" .. ClassName(controller)
            .. "; pawn=" .. ClassName(pawn) .. "\n")
    end
)

local MOVE_WALKING = 1
local MOVE_NAV_WALKING = 2
local MOVE_CUSTOM = 6
local AE_MOVE_FLY = 2
local NO_COLLISION = 0
local GHOST_INTERVAL_MS = 33
local GHOST_VERTICAL_STEP = 22

local Ghost
local GhostRecovery
local SpaceBar = { KeyName = FName("SpaceBar") }
local CrouchKey = { KeyName = FName("C") }
local PageUp = { KeyName = FName("PageUp") }
local PageDown = { KeyName = FName("PageDown") }
local GhostInputOptions = {
    bIgnoreAllPressedKeysUntilRelease = true,
    bForceImmediately = true,
    bNotifyUserSettings = false,
}

local function ApplyGhostInput(state, controller)
    local library = StaticFindObject("/Script/Engine.Default__SubsystemBlueprintLibrary")
    local subsystemClass = StaticFindObject("/Script/EnhancedInput.EnhancedInputLocalPlayerSubsystem")
    local contextClass = StaticFindObject("/Script/EnhancedInput.InputMappingContext")
    local actionClass = StaticFindObject("/Script/EnhancedInput.InputAction")
    assert(IsValid(library) and IsValid(subsystemClass) and IsValid(contextClass) and IsValid(actionClass),
        "Enhanced Input classes unavailable")

    local subsystem = library:GetLocalPlayerSubSystemFromPlayerController(controller, subsystemClass)
    assert(IsValid(subsystem), "local Enhanced Input subsystem unavailable")
    local context = StaticConstructObject(contextClass, subsystem)
    assert(IsValid(context), "could not create Ghost input context")
    local action = StaticConstructObject(actionClass, context)
    assert(IsValid(action), "could not create Ghost input action")
    action.bConsumeInput = true
    context:MapKey(action, SpaceBar)
    context:MapKey(action, CrouchKey)

    -- Reserve just these two keys. Read their held state directly for flight.
    state.InputSubsystem = subsystem
    state.InputContext = context
    subsystem:AddMappingContext(context, 2147483647, GhostInputOptions)
end

local function GhostStatus(pawn)
    if not IsValid(pawn) then return "no local pawn" end
    local movement = Read(pawn, "CharacterMovement")
    local capsule = Read(pawn, "CapsuleComponent")
    local location = pawn:K2_GetActorLocation()
    return string.format("%s, mode=%s/%s, capsule collision=%s, position=(%.1f, %.1f, %.1f)",
        Ghost and (Ghost.Loop and "on" or "recovery pending") or "off",
        tostring(Read(movement, "MovementMode")), tostring(Read(movement, "CustomMovementMode")),
        IsValid(capsule) and tostring(capsule:GetCollisionEnabled()) or "unavailable",
        location.X, location.Y, location.Z)
end

local function StopGhost()
    local state = Ghost
    if not state then return true, "already off" end
    if state.Loop then
        CancelDelayedAction(state.Loop)
        state.Loop = nil
    end

    local failures = {}
    if state.InputContext then
        local ok = not IsValid(state.InputSubsystem) or pcall(function()
            state.InputSubsystem:RemoveMappingContext(state.InputContext, GhostInputOptions)
        end)
        if ok then state.InputContext = nil else failures[#failures + 1] = "input context removal failed" end
    end
    if state.CollisionKey then
        local ok = not IsValid(state.Collision) or pcall(function()
            state.Collision:PopCharacterCollisionOverride(state.CollisionKey)
        end)
        if ok then state.CollisionKey = nil else failures[#failures + 1] = "collision release failed" end
    end
    if state.MovementKey then
        local ok = not IsValid(state.Movement) or pcall(function()
            state.Movement:RemoveMovementModeOverrideByKey(state.MovementKey)
        end)
        if ok then state.MovementKey = nil else failures[#failures + 1] = "movement release failed" end
    end

    if #failures == 0 then
        Ghost = nil
        return true, GhostStatus(state.Pawn)
    end
    return false, table.concat(failures, ", ") .. ". Run exodus_ghost off to retry."
end

local function GhostTick()
    local state = Ghost
    if not state or not state.Loop then return end
    local controller, pawn = GetPlayerContext()
    if Address(controller) ~= state.ControllerAddress or Address(pawn) ~= state.PawnAddress then
        GhostRecovery = nil
        local _, result = StopGhost()
        Reply(nil, "Ghost ended after pawn replacement. " .. result)
        return
    end

    local up = controller:IsInputKeyDown(SpaceBar) or controller:IsInputKeyDown(PageUp)
    local down = controller:IsInputKeyDown(CrouchKey) or controller:IsInputKeyDown(PageDown)
    if up == down then return end
    -- EXODUS handles horizontal input in its Fly mode. Add only explicit vertical input.
    pawn:K2_AddActorWorldOffset({ X = 0, Y = 0, Z = up and GHOST_VERTICAL_STEP or -GHOST_VERTICAL_STEP },
        false, {}, true)
end

local function StartGhost(controller, pawn)
    if Ghost then return Ghost.Loop ~= nil, GhostStatus(pawn) end
    if not IsValid(pawn) then return false, "no local pawn" end
    if Address(controller:K2_GetPawn()) ~= Address(pawn) then
        return false, "reflected pawn lookup failed. Check the EXODUS UE4SS vtable configuration."
    end

    local movement = Read(pawn, "CharacterMovement")
    local collision = Read(pawn, "m_CharacterCollisionOverrideComponent")
    local capsule = Read(pawn, "CapsuleComponent")
    if not IsValid(movement) or not IsValid(collision) or not IsValid(capsule) then
        return false, "player movement or collision component unavailable"
    end
    local mode = Read(movement, "MovementMode")
    if mode ~= MOVE_WALKING and mode ~= MOVE_NAV_WALKING then
        return false, "stand on solid ground before enabling Ghost"
    end
    local start = pawn:K2_GetActorLocation()
    local state = {
        Pawn = pawn,
        PawnAddress = Address(pawn),
        ControllerAddress = Address(controller),
        Movement = movement,
        Collision = collision,
        Start = { X = start.X, Y = start.Y, Z = start.Z },
    }
    Ghost = state

    local ok, err = pcall(function()
        local key = movement:ApplyMovementModeOverrideForBlueprint(MOVE_CUSTOM, AE_MOVE_FLY)
        assert(type(key) == "number" and key > 0, "Fly override returned no handle")
        state.MovementKey = key
        key = collision:SetCharacterCollisionOverride({
            m_OverrideCollisionProfileName = FName("NoCollision"),
            m_OverrideCollisionEnabled = NO_COLLISION,
            m_bAlsoAffectsMovement = true,
        })
        assert(type(key) == "number" and key > 0, "collision override returned no handle")
        state.CollisionKey = key
        assert(Read(movement, "MovementMode") == MOVE_CUSTOM and Read(movement, "CustomMovementMode") == AE_MOVE_FLY
            and capsule:GetCollisionEnabled() == NO_COLLISION, "movement or collision readback did not match")
        ApplyGhostInput(state, controller)
        state.Loop = LoopInGameThreadWithDelay(GHOST_INTERVAL_MS, GhostTick)
        assert(state.Loop, "game-thread input loop unavailable")
    end)
    if not ok then
        local recovered, recovery = StopGhost()
        return false, tostring(err) .. (recovered and "" or ". " .. recovery)
    end
    GhostRecovery = state
    return true, GhostStatus(pawn)
end

local function RecoverGhost(controller, pawn)
    local state = Ghost or GhostRecovery
    if not state or not IsValid(state.Pawn) or Address(pawn) ~= state.PawnAddress
        or Address(controller) ~= state.ControllerAddress then
        return false, "no entry position for this pawn"
    end
    if not pawn:K2_SetActorLocation(state.Start, false, {}, true) then
        return false, "could not return to the entry position"
    end
    local ok, result = StopGhost()
    if not ok then return false, result end
    GhostRecovery = nil
    return true, "returned to entry. " .. GhostStatus(pawn)
end

local function GhostCommand(_, parameters, ar)
    local operation = parameters[1] and parameters[1]:lower() or "status"
    if parameters[2] or (operation ~= "on" and operation ~= "off" and operation ~= "status" and operation ~= "recover") then
        return Reply(ar, "Usage: exodus_ghost on|off|status|recover")
    end
    local controller, pawn = GetPlayerContext()
    if operation == "status" then return Reply(ar, "Ghost " .. GhostStatus(pawn)) end
    local ok, message
    if operation == "on" then
        ok, message = StartGhost(controller, pawn)
    elseif operation == "recover" then
        ok, message = RecoverGhost(controller, pawn)
    else
        ok, message = StopGhost()
    end
    return Reply(ar, (ok and "Ghost " or "Ghost failed. ") .. message)
end


local DAMAGE_IMMUNITY = 1
local GodState
local GodLoop

local function GodComponents(pawn)
    return Read(pawn, "m_DeathComponent"), Read(pawn, "PlayerHealth")
end

local function GodStatus(pawn)
    local death, health = GodComponents(pawn)
    local state = GodState and GodState.PawnAddress == Address(pawn) and GodState or nil
    local mode = GodLoop and (state and "on" or "waiting for player") or (GodState and "recovery pending" or "off")
    if not IsValid(death) or not IsValid(health) then return "God mode " .. mode .. ", no player health state" end
    return string.format("God mode %s, immortal=%s, damage immune=%s, dead or dying=%s, health=%.1f/%.1f",
        mode, tostring(death:IsImmortal()), tostring(health:IsPlayerImmuneToDamage({})),
        tostring(death:IsDeadOrDying()), health:GetPlayerHealthAbsoluteValue(), health:GetPlayerHealthMaxValue())
end

local function ReleaseGod()
    local state = GodState
    if not state then return true end
    if state.DamageKey then
        local ok = not IsValid(state.Health) or pcall(function() state.Health:RemovePlayerImmunity(state.DamageKey) end)
        if ok then state.DamageKey = nil end
    end
    if state.DeathKey then
        local ok = not IsValid(state.Death) or pcall(function() state.Death:RemoveImmortality(state.DeathKey) end)
        if ok then state.DeathKey = nil end
    end
    if state.DamageKey or state.DeathKey then return false end
    GodState = nil
    return true
end

local function ApplyGod(pawn)
    local death, health = GodComponents(pawn)
    if not IsValid(death) or not IsValid(health) or death:IsDeadOrDying() then
        return false, "no living player with health and death components"
    end
    local state = { PawnAddress = Address(pawn), Death = death, Health = health }
    GodState = state
    local ok, err = pcall(function()
        local key = death:AddImmortality(MOD_NAME)
        assert(type(key) == "number" and key >= 0, "could not add immortality")
        state.DeathKey = key
        key = health:AddPlayerImmunity(DAMAGE_IMMUNITY, MOD_NAME, {})
        assert(type(key) == "number" and key >= 0, "could not add damage immunity")
        state.DamageKey = key
        assert(death:IsImmortal() and health:IsPlayerImmuneToDamage({}), "immunity readback did not match")
    end)
    if not ok then
        local restored = ReleaseGod()
        return false, tostring(err) .. (restored and "" or ". Run exodus_god off to retry restoration.")
    end
    return true
end

local function TrackGodPawn()
    local _, pawn = GetPlayerContext()
    if GodState and GodState.PawnAddress == Address(pawn) then return end
    if not ReleaseGod() or not IsValid(pawn) then return end
    local death, health = GodComponents(pawn)
    if not IsValid(death) or not IsValid(health) or death:IsDeadOrDying() then return end
    local ok, err = ApplyGod(pawn)
    if ok then
        Reply(nil, GodStatus(pawn))
    else
        CancelDelayedAction(GodLoop)
        GodLoop = nil
        Reply(nil, "God mode failed on replacement pawn. " .. err)
    end
end

local function GodCommand(_, parameters, ar)
    local operation = parameters[1] and parameters[1]:lower() or "status"
    if parameters[2] or (operation ~= "on" and operation ~= "off" and operation ~= "status") then
        return Reply(ar, "Usage: exodus_god on|off|status")
    end
    local _, pawn = GetPlayerContext()
    if operation == "on" and not GodLoop then
        if not ReleaseGod() then return Reply(ar, "God mode restoration pending. Run exodus_god off.") end
        local ok, err = ApplyGod(pawn)
        if not ok then return Reply(ar, "God mode failed. " .. err) end
        local scheduled, handle = pcall(LoopInGameThreadWithDelay, 250, TrackGodPawn)
        if not scheduled or not handle then
            ReleaseGod()
            return Reply(ar, "God mode failed to start its pawn tracking. " .. GodStatus(pawn))
        end
        GodLoop = handle
    elseif operation == "off" then
        if GodLoop then CancelDelayedAction(GodLoop) end
        GodLoop = nil
        if not ReleaseGod() then return Reply(ar, "God mode restoration failed. Run exodus_god off to retry.") end
    end
    return Reply(ar, GodStatus(pawn))
end


local function GetActiveGunMode(pawn)
    local equipment = Read(pawn, "m_EquipmentComponent")
    if not IsValid(equipment) then return nil, "no player equipment component" end
    if not equipment:HasDrawnAnyItem() then return nil, "draw a weapon first" end

    local slot = equipment:GetDrawnSlotTag()
    local actor = equipment:GetEquippedNonConstActorFromSlotTag({ TagName = slot.TagName })
    if not IsValid(actor) then return nil, "no actor in the drawn slot" end
    local gunClass = StaticFindObject("/Script/AE.GunWeaponComponent3")
    if not IsValid(gunClass) then return nil, "gun weapon class unavailable" end
    local weapon = actor:GetComponentByClass(gunClass)
    if not IsValid(weapon) then return nil, "the drawn item is not a gun" end
    local gunMode = weapon:GetActiveGunMode()
    if not IsValid(gunMode) then return nil, "the drawn gun has no active gun mode" end
    return gunMode
end

local function ReadAmmo(gunMode)
    return {
        Available = gunMode:GetAvailableAmmo(),
        Capacity = gunMode:GetAvailableAmmoCapacity(),
        Reserve = gunMode:GetReserveAmmo(),
    }
end

local function AmmoText(ammo)
    return string.format("available=%d/%d, reserve=%d", ammo.Available, ammo.Capacity, ammo.Reserve)
end

local NoReloadLoop
local NoReloadModes = {}
local ReloadMode
local ReloadPawnAddress
local ReloadTicks = 0
local CanceledReloads = 0

local function RestoreAutoReload()
    local restored = true
    for address, state in pairs(NoReloadModes) do
        local ok = not IsValid(state.Mode) or pcall(function()
            state.Mode.m_bAutoReload = state.OriginalAuto
            assert(Read(state.Mode, "m_bAutoReload") == state.OriginalAuto, "auto-reload readback did not match")
        end)
        if ok then NoReloadModes[address] = nil else restored = false end
    end
    return restored
end

local function TrackReloadMode(pawn)
    local pawnAddress = Address(pawn)
    if pawnAddress ~= ReloadPawnAddress then
        assert(RestoreAutoReload(), "could not restore the previous pawn's gun modes")
        ReloadPawnAddress = pawnAddress
        ReloadMode = nil
    end
    local mode = IsValid(pawn) and GetActiveGunMode(pawn) or nil
    if not IsValid(mode) then return end
    ReloadMode = mode
    local address = Address(mode)
    local auto = Read(mode, "m_bAutoReload")
    if type(auto) ~= "boolean" then error("active gun mode has no auto-reload property") end
    if not NoReloadModes[address] then NoReloadModes[address] = { Mode = mode, OriginalAuto = auto } end
    if auto then
        mode.m_bAutoReload = false
        assert(Read(mode, "m_bAutoReload") == false, "could not disable automatic reload")
    end
end

local function RestoreReload()
    if NoReloadLoop then CancelDelayedAction(NoReloadLoop) end
    NoReloadLoop = nil
    ReloadMode = nil
    ReloadPawnAddress = nil
    return RestoreAutoReload()
end

local function CancelActiveReload()
    if IsValid(ReloadMode) and ReloadMode:IsReloading() then
        ReloadMode:CancelReload()
        if not ReloadMode:IsReloading() then CanceledReloads = CanceledReloads + 1 end
    end
end

local function ReloadTick()
    local ok, err = pcall(function()
        ReloadTicks = (ReloadTicks + 1) % 4
        if ReloadTicks == 0 then
            local _, pawn = GetPlayerContext()
            TrackReloadMode(pawn)
        end
        CancelActiveReload()
    end)
    if not ok then
        local restored = RestoreReload()
        Reply(nil, "No Reload stopped. " .. tostring(err) .. (restored and "" or ". Run exodus_noreload off to retry restoration."))
    end
end

local function NoReloadStatus(pawn)
    local state = NoReloadLoop and "on" or (next(NoReloadModes) and "recovery pending" or "off")
    local mode, err = GetActiveGunMode(pawn)
    if not mode then return "No Reload " .. state .. ", " .. err end
    return "No Reload " .. state .. ", auto-reload=" .. tostring(Read(mode, "m_bAutoReload"))
        .. ", reloading=" .. tostring(mode:IsReloading()) .. ", " .. AmmoText(ReadAmmo(mode))
        .. ", reloads canceled=" .. tostring(CanceledReloads)
end

local function NoReloadCommand(_, parameters, ar)
    local operation = parameters[1] and parameters[1]:lower() or "status"
    if parameters[2] or (operation ~= "on" and operation ~= "off" and operation ~= "status") then
        return Reply(ar, "Usage: exodus_noreload on|off|status")
    end
    local _, pawn = GetPlayerContext()
    if operation == "on" and not NoReloadLoop then
        if not RestoreReload() then return Reply(ar, "No Reload restoration pending. Run exodus_noreload off.") end
        local ok, err = pcall(function()
            CanceledReloads = 0
            ReloadTicks = 0
            TrackReloadMode(pawn)
            CancelActiveReload()
            NoReloadLoop = LoopInGameThreadWithDelay(25, ReloadTick)
            assert(NoReloadLoop, "no game-thread action available")
        end)
        if not ok then
            RestoreReload()
            return Reply(ar, "No Reload failed. " .. tostring(err))
        end
    elseif operation == "off" and not RestoreReload() then
        return Reply(ar, "No Reload restoration failed. Run exodus_noreload off to retry.")
    end
    return Reply(ar, NoReloadStatus(pawn))
end


local function Register(name, callback)
    CommandCallbacks[string.lower(name)] = callback
    print("[" .. MOD_NAME .. "] Registered local-player console command: " .. name .. "\n")
end

Register("exodus_help", function(_, _, ar)
    return Reply(ar, "Commands: exodus_status, exodus_ghost on|off|status|recover, exodus_walk, exodus_god on|off|status, exodus_ammo, exodus_refillammo, exodus_noreload on|off|status, exodus_summon <class>, exodus_summonlist [filter] [page]")
end)

Register("exodus_status", function(_, _, ar)
    local controller, pawn = GetPlayerContext()
    if not IsValid(controller) then return Reply(ar, "No local controller") end
    return Reply(ar, "Controller=" .. ClassName(controller) .. ", pawn=" .. ClassName(pawn)
        .. ", cheat manager=" .. ClassName(Read(controller, "CheatManager")) .. ", Ghost " .. GhostStatus(pawn))
end)

Register("exodus_ghost", GhostCommand)
Register("exodus_fly", GhostCommand)
Register("exodus_noclip", GhostCommand)
Register("exodus_walk", function(_, _, ar) return GhostCommand(nil, { "off" }, ar) end)

Register("exodus_god", GodCommand)
Register("exodus_noreload", NoReloadCommand)

Register("exodus_ammo", function(_, _, ar)
    local _, pawn = GetPlayerContext()
    if not IsValid(pawn) then return Reply(ar, "No valid player pawn was found") end
    local gunMode, err = GetActiveGunMode(pawn)
    if not gunMode then return Reply(ar, "Ammo status unavailable: " .. err) end
    return Reply(ar, "Active gun mode=" .. ClassName(gunMode) .. ", " .. AmmoText(ReadAmmo(gunMode)))
end)

local function RefillAmmo(_, parameters, ar)
    if parameters[1] then return Reply(ar, "Usage: exodus_refillammo") end
    local _, pawn = GetPlayerContext()
    if not IsValid(pawn) then return Reply(ar, "No valid player pawn was found") end
    local gunMode, err = GetActiveGunMode(pawn)
    if not gunMode then return Reply(ar, "Magazine refill unavailable: " .. err) end
    local before = ReadAmmo(gunMode)
    if before.Capacity <= 0 then return Reply(ar, "The active gun mode has no refillable magazine") end
    if before.Available >= before.Capacity then return Reply(ar, "Magazine already full. " .. AmmoText(before)) end
    gunMode:RefillMagazine()
    local after = ReadAmmo(gunMode)
    return Reply(ar, (after.Available >= after.Capacity and "Magazine refilled. " or "Magazine did not fill. ")
        .. "Before {" .. AmmoText(before) .. "}, after {" .. AmmoText(after) .. "}")
end

Register("exodus_refillammo", RefillAmmo)
Register("exodus_refillmag", RefillAmmo)

local SummonCatalog
local LastSummonPath
local SUMMON_PAGE_SIZE = 12

local function GetSummonCatalog()
    if not SummonCatalog then SummonCatalog = require("summon_catalog") end
    return SummonCatalog
end

local function ShortClassName(path)
    return path:match("([^.]+)$")
end

local function ResolveSummonPath(input)
    if input:sub(1, 1) == "/" then return input end
    local name = input:lower():gsub("_c$", "")
    local paths = {}
    for _, entry in ipairs(GetSummonCatalog()) do
        local path = entry[2]
        if ShortClassName(path):lower():gsub("_c$", "") == name then
            paths[#paths + 1] = path
        end
    end
    if #paths == 1 then return paths[1] end
    if #paths > 1 then return nil, "class name is ambiguous. Use exodus_summonlist to find its full path." end
    return nil, "class not found in the catalog. Try exodus_summonlist or enter a full class path."
end

local function SummonList(_, parameters, ar)
    local filter = (parameters[1] or "all"):lower()
    local page = tonumber(parameters[2] or "1")
    if parameters[3] or not page or page < 1 or page % 1 ~= 0 then
        return Reply(ar, "Usage: exodus_summonlist [filter|enemy|enemy:subtype|all] [page]")
    end
    local matches = {}
    local nativeEnemies = {}
    local enemyFilter = filter == "enemy" and "" or filter:match("^enemy:(.*)$")
    for _, entry in ipairs(GetSummonCatalog()) do
        local category, path = entry[1], entry[2]
        if enemyFilter then
            if category == "Enemy" and path:lower():find(enemyFilter, 1, true) then
                local results = path:sub(1, 8) == "/Script/" and nativeEnemies or matches
                results[#results + 1] = entry
            end
        elseif filter == "all" or category:lower():find(filter, 1, true) or path:lower():find(filter, 1, true) then
            matches[#matches + 1] = entry
        end
    end
    for _, entry in ipairs(nativeEnemies) do matches[#matches + 1] = entry end
    if #matches == 0 then return Reply(ar, "No actor classes match " .. filter) end
    local pages = math.ceil(#matches / SUMMON_PAGE_SIZE)
    if page > pages then return Reply(ar, "Page out of range. Valid pages: 1-" .. pages) end

    Reply(ar, string.format("Summon catalog. %d matching classes, page %d/%d.", #matches, page, pages))
    local first = (page - 1) * SUMMON_PAGE_SIZE + 1
    for index = first, math.min(first + SUMMON_PAGE_SIZE - 1, #matches) do
        local entry = matches[index]
        Reply(ar, entry[1] .. " | " .. entry[2])
    end
    return true
end

local function Summon(_, parameters, ar)
    if not parameters[1] or parameters[2] then
        return Reply(ar, "Usage: exodus_summon <class name or full class path>. Search with exodus_summonlist.")
    end
    local controller, pawn = GetPlayerContext()
    if not IsValid(pawn) then return Reply(ar, "Summon unavailable. No local pawn.") end
    local world = pawn:GetWorld()
    if not IsValid(world) then return Reply(ar, "Summon unavailable. No local world.") end
    if Address(controller:K2_GetPawn()) ~= Address(pawn) then
        return Reply(ar, "Summon unavailable. Check the EXODUS UE4SS vtable configuration.")
    end

    local path, reason = ResolveSummonPath(parameters[1])
    if not path then return Reply(ar, "Summon failed. " .. reason) end
    local class = StaticFindObject(path)
    if not IsValid(class) then
        LoadAsset(path)
        class = StaticFindObject(path)
    end
    if not IsValid(class) then return Reply(ar, "Summon failed. Could not load " .. path) end
    local actorClass = StaticFindObject("/Script/Engine.Actor")
    if not IsValid(actorClass) or not class:IsAnyClass() or not class:IsChildOf(actorClass) then
        return Reply(ar, "Summon failed. The path must identify an Actor class.")
    end

    local origin = pawn:K2_GetActorLocation()
    local view = controller:GetControlRotation()
    local yaw = math.rad(view.Yaw)
    local actor = world:SpawnActor(class, {
        X = origin.X + 350 * math.cos(yaw),
        Y = origin.Y + 350 * math.sin(yaw),
        Z = origin.Z,
    }, { Pitch = 0, Yaw = view.Yaw, Roll = 0 })
    if not IsValid(actor) then
        return Reply(ar, "Summon failed. The world rejected the spawn at this location for " .. path)
    end

    LastSummonPath = path
    return Reply(ar, "Summoned " .. actor:GetFullName())
end

Register("exodus_summon", Summon)
Register("exodus_summonlist", SummonList)


if type(RegisterULocalPlayerExecPreHook) == "function" then
    local hookOk, hookError = pcall(function()
        RegisterULocalPlayerExecPreHook(function(_, _, fullCommand, ar)
            local words = {}
            for word in tostring(fullCommand):gmatch("%S+") do
                words[#words + 1] = word
            end
            local commandName = string.lower(words[1] or "")
            local callback = CommandCallbacks[commandName]
            if not callback then return nil, nil end

            local parameters = {}
            for index = 2, #words do
                parameters[index - 1] = words[index]
            end
            local callbackOk, handled = pcall(callback, fullCommand, parameters, ar)
            if not callbackOk then
                local line = "[" .. MOD_NAME .. "] " .. commandName .. " failed: " .. tostring(handled)
                print(line .. "\n")
                pcall(function() ar:Log(line) end)
                return true, false
            end
            return handled ~= false, false
        end)
        print("[" .. MOD_NAME .. "] Installed ULocalPlayer::Exec command dispatcher\n")
    end)
    if not hookOk then
        print("[" .. MOD_NAME .. "] Could not install ULocalPlayer::Exec dispatcher: " .. tostring(hookError) .. "\n")
    end
else
    print("[" .. MOD_NAME .. "] ULocalPlayer::Exec hook API unavailable; console commands will not work\n")
end

local function TrainerKey(key, callback, operation)
    RegisterKeyBind(key, function()
        ExecuteInGameThread(function()
            local parameters = operation and { operation() } or {}
            local ok, err = pcall(callback, nil, parameters)
            if not ok then Reply(nil, "Trainer hotkey failed. " .. tostring(err)) end
        end)
    end)
end

TrainerKey(Key.NUM_ONE, GhostCommand, function() return Ghost and "off" or "on" end)
TrainerKey(Key.NUM_TWO, RefillAmmo)
TrainerKey(Key.NUM_THREE, GodCommand, function() return (GodLoop or GodState) and "off" or "on" end)
TrainerKey(Key.NUM_FOUR, NoReloadCommand, function()
    return (NoReloadLoop or next(NoReloadModes)) and "off" or "on"
end)
TrainerKey(Key.NUM_FIVE, Summon, function() return LastSummonPath end)
TrainerKey(Key.NUM_ZERO, GhostCommand, function() return "recover" end)
print("[" .. MOD_NAME .. "] Ready. Numpad 1-5 controls the trainer. Numpad 0 recovers Ghost.\n")
