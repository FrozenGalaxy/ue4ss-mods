# EXODUS Demo console command reference

The in-game console opens in the Steam demo build 26657393. This page lists game and Unreal Engine commands found in the build's reflected command declarations. A declaration does not guarantee that a command is available in every gameplay state or has a visible effect.

## Observed in gameplay

| Command | Result |
| --- | --- |
| Unalive | Works; kills the player character. |
| ToggleDebugMsgText | Opens a debug text overlay. The overlay displays target, location, rotation, instigator, owner, controller, pawn, and state fields. Its hint says PageUp and PageDown cycle between targets. No working close command was identified; appending 0 did not close it. |
| Fly | No visible effect. |
| Ghost | No visible effect. |
| Walk | No visible response. |
| RefillPlayerAmmo | No visible effect. |
| God | Not verified. |

## EXODUS commands

The following commands are declared by the game's AECheatManager class. Statuses are included only for commands tested in gameplay.

| Command | Signature | Status |
| --- | --- | --- |
| AIForgetKnowledge | AIForgetKnowledge() | Declared |
| ClearPlayerQuestState | ClearPlayerQuestState() const | Declared |
| ClearRagdolls | ClearRagdolls() | Declared |
| CompleteActiveNarrativeConversation | CompleteActiveNarrativeConversation() | Declared |
| CopyAECamera | CopyAECamera() const | Declared |
| Crash | Crash() | Declared; crashes the game |
| DecreaseCameraPlaybackSpeed | DecreaseCameraPlaybackSpeed() | Declared |
| DumpObjectCountData | DumpObjectCountData() const | Declared |
| Ensure | Ensure() | Declared |
| EnsureAlways | EnsureAlways() | Declared |
| EraseCameraRecording | EraseCameraRecording() | Declared |
| ForceClearAndRemoveQuest | ForceClearAndRemoveQuest(const FGameplayTag& QuestTag) | Declared |
| ForceClearPlayerQuestState | ForceClearPlayerQuestState(const FGameplayTag QuestTag) | Declared |
| GenerateCoverData | GenerateCoverData() | Declared |
| GrantAllItems | GrantAllItems() | Declared |
| IncreaseCameraPlaybackSpeed | IncreaseCameraPlaybackSpeed() | Declared |
| PasteAECamera | PasteAECamera() const | Declared |
| PrintCheckpointToSpawnAt | PrintCheckpointToSpawnAt() const | Declared |
| PrintMapInfo | PrintMapInfo() | Declared |
| QAStartRecording | QAStartRecording() | Declared |
| QAStopRecording | QAStopRecording() | Declared |
| QuickLog | QuickLog() const | Declared |
| RefillPlayerAmmo | RefillPlayerAmmo() | No visible effect |
| RefillPlayerHealth | RefillPlayerHealth() | Declared |
| ResetActivitiesCooldown | ResetActivitiesCooldown() const | Declared |
| ResetPlayerCharacter | ResetPlayerCharacter() | Declared |
| RespawnPlayer | RespawnPlayer() | Declared |
| SetAEMouseSensitivity | SetAEMouseSensitivity(float InSensitivity) | Declared |
| SetAimSensitivityModifier | SetAimSensitivityModifier(float InSensitivity) | Declared |
| SetGamepadSensitivity | SetGamepadSensitivity(int32 InSensitivity) | Declared |
| SetTimeDilation | SetTimeDilation(float Global, float Player) | Declared |
| StartQuest | StartQuest(const FGameplayTag& QuestTag, bool bCheckQuestEligibilityConditions) const | Declared |
| TestNarration | TestNarration() const | Declared |
| ToggleCameraCapture | ToggleCameraCapture() | Declared |
| ToggleCameraPlayback | ToggleCameraPlayback() | Declared |
| ToggleDebugMenu | ToggleDebugMenu() | Declared |
| ToggleDebugMsgText | ToggleDebugMsgText() | Opens the debug text overlay |
| ToggleFeedbackWindow | ToggleFeedbackWindow() | Declared |
| ToggleFramebufferRecordingDisplay | ToggleFramebufferRecordingDisplay() | Declared |
| ToggleInvertLookHorizontal | ToggleInvertLookHorizontal() | Declared |
| ToggleInvertLookup | ToggleInvertLookup() | Declared |
| ToggleJiraReportWindow | ToggleJiraReportWindow() const | Declared |
| TriggerNearestEnemyDeath | TriggerNearestEnemyDeath(bool bDestroyBody) | Declared |
| TriggerNearestEnemyDeathNoBody | TriggerNearestEnemyDeathNoBody() | Declared |
| TriggerNPCDeath | TriggerNPCDeath() | Declared |
| TriggerNPCDeathExceptSelected | TriggerNPCDeathExceptSelected() | Declared |
| TriggerSpawner | TriggerSpawner(const FString& Tag) | Declared |
| Unalive | Unalive() | Works; kills the player character |

## Unreal Engine commands

These methods are declared by Unreal Engine's CheatManager, PlayerController, HUD, debug camera, and related systems. Except where noted in the observed-results table, their effects have not been tested in EXODUS.

| Command | Signature or group |
| --- | --- |
| AIIgnorePlayers | AIIgnorePlayers() |
| AILoggingVerbose | AILoggingVerbose() |
| AbilityActivate | AbilityActivate(const FString& PartialName) |
| AbilityCancel | AbilityCancel(const FString& PartialName) |
| AbilityGrant | AbilityGrant(const FString& AssetSearchString) |
| AbilityListGranted | AbilityListGranted() |
| BugIt | BugIt(const FString& ScreenShotDescription) |
| BugItGo | BugItGo(float X, float Y, float Z, float Pitch, float Yaw, float Roll) |
| BugItStringCreator | BugItStringCreator(FVector ViewLocation, FRotator ViewRotation, FString& GoString, FString& LocString) |
| Camera | Camera(FName NewMode) |
| ChangeSize | ChangeSize(float F) |
| CheatScript | CheatScript(const FString& ScriptName) |
| CineFrames | CineFrames() |
| ClearSmoothing | ClearSmoothing() |
| ConsoleKey | ConsoleKey(FKey Key) |
| DamageTarget | DamageTarget(float DamageAmount) |
| DebugCapsuleSweep | DebugCapsuleSweep() |
| DebugCapsuleSweepCapture | DebugCapsuleSweepCapture() |
| DebugCapsuleSweepChannel | DebugCapsuleSweepChannel(TEnumAsByte<ECollisionChannel> Channel) |
| DebugCapsuleSweepClear | DebugCapsuleSweepClear() |
| DebugCapsuleSweepComplex | DebugCapsuleSweepComplex(bool bTraceComplex) |
| DebugCapsuleSweepPawn | DebugCapsuleSweepPawn() |
| DebugCapsuleSweepSize | DebugCapsuleSweepSize(float HalfHeight, float Radius) |
| DebugCreatePlayer | DebugCreatePlayer(int32 ControllerId) |
| DebugRemovePlayer | DebugRemovePlayer(int32 ControllerId) |
| DestroyAll | DestroyAll(TSubclassOf<AActor> aClass) |
| DestroyAllPawnsExceptTarget | DestroyAllPawnsExceptTarget() |
| DestroyPawns | DestroyPawns(TSubclassOf<APawn> aClass) |
| DestroyServerStatReplicator | DestroyServerStatReplicator() |
| DestroyTarget | DestroyTarget() |
| DumpChatState | DumpChatState() |
| DumpOnlineSessionState | DumpOnlineSessionState() |
| DumpPartyState | DumpPartyState() |
| DumpVoiceMutingState | DumpVoiceMutingState() |
| EffectApply | EffectApply(const FString& PartialName, float EffectLevel) |
| EffectListActive | EffectListActive() |
| EffectRemove | EffectRemove(const FString& NameOrHandle) |
| EnableCheats | EnableCheats() |
| FOV | FOV(float NewFOV) |
| Fly | Fly() |
| FlushLog | FlushLog() |
| FreezeFrame | FreezeFrame(float Delay) |
| Formulas_SetLogMax | Formulas_SetLogMax(int32 max) |
| Formulas_SetLoggingEnabled | Formulas_SetLoggingEnabled(bool bEnabled) |
| God | God() |
| Ghost | Ghost() |
| InvertAxis | InvertAxis(const FName AxisName) |
| InvertAxisKey | InvertAxisKey(const FKey AxisKey) |
| InvertMouse | InvertMouse() |
| LocalTravel | LocalTravel(const FString& URL) |
| LogLoc | LogLoc() |
| LogPerformanceSnapshot | LogPerformanceSnapshot(const FString& SnapshotTitle, bool bResetStats) |
| NextDebugTarget | NextDebugTarget() |
| OnlyLoadLevel | OnlyLoadLevel(FName PackageName) |
| Pause | Pause() |
| PlayersOnly | PlayersOnly() |
| PreviousDebugTarget | PreviousDebugTarget() |
| RestartLevel | RestartLevel() |
| SendToConsole | SendToConsole(const FString& Command) |
| ServerExec | ServerExec(const FString& Msg) |
| SetBind | SetBind(FName BindName, const FString& Command) |
| SetConsoleTarget | SetConsoleTarget(int32 PlayerIndex) |
| SetMouseSensitivity | SetMouseSensitivity(const float Sensitivity) |
| SetMouseSensitivityToDefault | SetMouseSensitivityToDefault() |
| SetName | SetName(const FString& S) |
| SetWorldOrigin | SetWorldOrigin() |
| ShowDebug | ShowDebug(FName DebugType) |
| ShowDebugForReticleTargetToggle | ShowDebugForReticleTargetToggle(TSubclassOf<AActor> DesiredClass) |
| ShowDebugSelectedInfo | ShowDebugSelectedInfo() |
| ShowDebugToggleSubCategory | ShowDebugToggleSubCategory(FName Category) |
| ShowHUD | ShowHUD() |
| ShowTitleSafeArea | ShowTitleSafeArea() |
| Slomo | Slomo(float NewTimeDilation) |
| SSSwapControllers | SSSwapControllers() |
| SpawnServerStatReplicator | SpawnServerStatReplicator() |
| StartFire | StartFire(uint8 FireModeNum) |
| StartPerformanceSnapshots | StartPerformanceSnapshots() |
| StopPerformanceSnapshots | StopPerformanceSnapshots() |
| StreamLevelIn | StreamLevelIn(FName PackageName) |
| StreamLevelOut | StreamLevelOut(FName PackageName) |
| Summon | Summon(const FString& ClassName) |
| SwitchLevel | SwitchLevel(const FString& URL) |
| TestCollisionDistance | TestCollisionDistance() |
| TestServerLevelVisibilityChange | TestServerLevelVisibilityChange(FName PackageName, FName Filename) |
| ToggleAILogging | ToggleAILogging() |
| ToggleDebugCamera | ToggleDebugCamera() |
| ToggleHUD | ToggleHUD() |
| ToggleServerStatReplicatorClientOverwrite | ToggleServerStatReplicatorClientOverwrite() |
| ToggleServerStatReplicatorUpdateStatNet | ToggleServerStatReplicatorUpdateStatNet() |
| ToggleSpeaking | ToggleSpeaking(bool) |
| Teleport | Teleport() |
| UpdateSafeArea | UpdateSafeArea() |
| ViewActor | ViewActor(FName ActorName) |
| ViewClass | ViewClass(TSubclassOf<AActor> DesiredClass) |
| ViewPlayer | ViewPlayer(const FString& S) |
| ViewSelf | ViewSelf() |
| Walk | Walk() |

Commands that alter quests, player state, actors, levels, or time can change gameplay or interrupt the current session. Several commands, including Crash, DestroyTarget, DestroyAll, DestroyPawns, and DamageTarget, can disrupt or destroy game state.
