local CharacterBase={
ServerRPC={},
ClientRPC={},
MulticastRPC={},
LuaEventContainer={
"DefaultLuaEventPlaceholder",
"OnCharacterAnimInstanceInit",
"OnCharacterAnimInstanceInitFrameDelay",
"OnProjectileEffect",
"OnUnmannedVehicleStateChange",
"OnDSEnterSelfieMode",
"OnDSExitSelfieMode",
"EVENTID_CHARACTER_POSSESSED",
"EVENTID_PAWN_PICK_UP_ITEM",
"EVENTID_PLAYEREVENT_REVIVAL",
"EVENTID_INGAME_BUILD_SUCCESS",
"EVENTID_PLAYEREVENT_SCOPECHANGE",
"EVENTID_CHARACTER_DIED_PRE",
"EVENTID_LOCAL_HERO_ID_CHANGED",
"EVENTID_HERO_ID_CHANGED",
"EVENTID_INGAME_ON_PAWN_CAMP_CHANGED",
"EVENTID_TAKE_DAMAGE",
"EVENTID_PLAYEREVENT_CONSUMEITEM",
"EVENTID_PLAYEREVENT_DROPITEM"
}
}
local BudgetScheduler=require("GameLua.Mod.BaseMod.Common.BudgetScheduler")
local EAvatarSlotType=import("EAvatarSlotType")
local EPawnState=import("EPawnState")
local ECharacterPoseState=import("ECharacterPoseType")
local GameLuaAPI=import("/Script/ShadowTrackerExtra.GameLuaAPI")
local ASTExtraPlayerController=import("/Script/ShadowTrackerExtra.STExtraPlayerController")
local ANewFakePlayerAIController=import("NewFakePlayerAIController")
local GamePlayTools=require("GameLua.Mod.BaseMod.Common.GamePlayTools")
local GameplayData=require("GameLua.GameCore.Data.GameplayData")
local GameComponentData=require("GameLua.GameCore.Data.GameComponentData")
local GameplayActorData=require("GameLua.GameCore.Data.GameplayActorData")
local COOP_EMOTE_JOIN_CHECK_RANGE=3
local EMovementMode=import("EMovementMode")
local ESTEPoseState=import("ESTEPoseState")
local USTExtraBlueprintFunctionLibrary=import("STExtraBlueprintFunctionLibrary")
local ECharacterHealthStatus=import("ECharacterHealthStatus")
local FHealthPredictShowData=import("HealthPredictShowData")
local ELifetimeCondition=import("ELifetimeCondition")
local KismetSystemLibrary=import("KismetSystemLibrary")
local function _GetItemName(ItemID)
local ItemConfig=CDataTable.GetTableData("Item",ItemID)
return ItemConfig and ItemConfig.ItemName or""
end
CharacterBase.ServerRPC.ServerRPC_FailPreJoinDance={
Reliable=true,
Params={
import("/Script/Engine.Actor")
}
}
CharacterBase.ClientRPC.ClientRPC_FailedToJoinDance={
Reliable=true,
Params={
UEnums.EPropertyClass.Int
}
}
CharacterBase.ClientRPC.ClientRPC_TryJoinDance={
Reliable=true,
Params={
import("/Script/Engine.Actor"),
UEnums.EPropertyClass.Int
}
}
CharacterBase.ClientRPC.ClientRPC_ShowEffectAfterFruitBingo={
Reliable=true,
Params={
UEnums.EPropertyClass.Str,
UEnums.EPropertyClass.Str,
UEnums.EPropertyClass.Int
}
}
CharacterBase.ClientRPC.ClientRPC_PlayMontageCamera={
Reliable=true,
Params={
import("/Script/CoreUObject.Vector"),
UEnums.EPropertyClass.Float,
UEnums.EPropertyClass.Float,
UEnums.EPropertyClass.Bool,
UEnums.EPropertyClass.Str
}
}
CharacterBase.MulticastRPC.ShowEffectAfterSelfRescueSucceed={
Reliable=true,
Params={}
}
CharacterBase.MulticastRPC.ServerShowShowUIConfigUI={
Reliable=true,
Params={
UEnums.EPropertyClass.Str
}
}
CharacterBase.MulticastRPC.MultiCast_GenericRPC={
Reliable=true,
Params={
UEnums.EPropertyClass.Int,
{
UEnums.EPropertyClass.Array,
UEnums.EPropertyClass.Byte
}
}
}
function CharacterBase:ctor(selfType)
self._SuperData=nil
self.VehicleParachuteComponent=nil
self.DefaultNetCullDistanceSq=1600000000
self.DiedTime=0
self.DiedPosition=FVector(0,0,0)
self.TeammmatePositionWhenMeDied={}
self.DefaultFootStep=true
self.tCorrectionSimulateRepData={
Timer=nil,
CurRepLoc=nil,
LastRepLoc=nil
}
self.LastAddBuffInstID=0
self.LastAddPawn=nil
self.bDisableProne=false
end
function CharacterBase:GetLifetimeReplicatedProps()
local RepTable={
{
"bCableCarView",
ELifetimeCondition.COND_None,
UEnums.EPropertyClass.Bool
},
{
"bIsPlayingLevelSequenceForShow",
ELifetimeCondition.COND_None,
UEnums.EPropertyClass.Bool
},
{
"bCounterattacking",
ELifetimeCondition.COND_None,
UEnums.EPropertyClass.Bool
}
}
return RepTable
end
function CharacterBase:_PostConstruct()
CharacterBase.__super._PostConstruct(self)
self:AddControlEventWithCondition(self,"OnAttrChangeEventDelegate",{
AttrName={
"bUseDeadBox",
"IsInUnderGroundArea",
"IsAroundUndergroundEntry",
"EmotePlayRate",
"AreaID",
"MapID",
"DanceStageAreaState"
}
},self.CharacterAttrChangeEvent,self)
self:AddControlEvent(self,"OnPawnRespawnDelegate",self.HandleOnRespawn,self)
self:AddControlEvent(self,"OnParachuteStateChanged",self.LuaHandleParachuteStateChanged,self)
self:AddControlEvent(self,"OnRepParachuteStateDelegate",self.LuaHandleRepParachuteStateDelegate,self)
self:AddControlEvent(self,"OnPlayerPoseChange",self.PlayerPoseChange,self)
self:AddControlEvent(self,"OnAttachedToVehicle",self.HandleAttachedToVehicle,self)
self:AddControlEvent(self,"OnDetachedFromVehicle",self.HandleDetachedFromVehicle,self)
if not Client then
self.DefaultNetCullDistanceSq=self.NetCullDistanceSquared
self.UseNewParachuteMove=false
self.bIsPlayingLevelSequenceForShow=false
self:SetNetUpdateGroupID(2)
self:AddControlEvent(self,"IsEnterNearDeathDelegate",self.HandleServerEnterNearDeathDelegate,self)
self:AddControlEvent(self,"OnPlayerStartRescue",self.HandleOnPlayerStartRescue,self)
self:AddControlEvent(self,"StateEnterHandler",self.HandleOnEnterState,self)
self:AddControlEvent(self,"OnHandleSkillStartDelegate",self.HandleOnSkillStart,self)
else
self.bClientCanTriggerSkill=true
self:AddControlEvent(self,"OnPreRepAttachment",self.HandleOnPreRepAttachment,self)
self:AddControlEvent(self,"IsEnterNearDeathDelegate",self.HandleIsEnterNearDeathDelegate,self)
self:AddCommonEvent(EVENTTYPE_APPLICATION_ACTIVE_STATE,EVENTID_APPLICATION_REACTIVATED_EX,self.OnApplicationReactivated,self)
self:LightAndLowDeviceSetting()
end
self:AddControlEvent(self,"OnDeathDelegate",self.HandleDeathDelegate,self)
end
function CharacterBase:OnDestroyed()
self:Dispose()
CharacterBase.__super.OnDestroyed(self)
end
function CharacterBase:ReceiveOnPoolCreate()
self:ResetAnimInstanceClass()
end
function CharacterBase:CharacterIsRecycled()
return false
end
function CharacterBase:LightAndLowDeviceSetting()
if Client then
local SmartBearerManagerLuaBridge=import("SmartBearerManagerLuaBridge")
local DeviceLevel=Client.GetExactDeviceLevel()
if SmartBearerManagerLuaBridge.IsLightLossyOptEnable()or DeviceLevel<1 then
self.bEnableAnimFrameCounter=true
else
self.bEnableAnimFrameCounter=false
end
end
end
function CharacterBase:BroadcastFatalDamageInfoWrapperSimpleLua(Causer,Victim,DamageType,AdditionalParam,IsHeadShot)
local FatalDamageSubsystem=SubsystemMgr:Get("FatalDamageSubsystem")
if FatalDamageSubsystem then
FatalDamageSubsystem:BroadcastFatalDamageInfoWrapperSimpleLua(Causer,Victim,DamageType,AdditionalParam,IsHeadShot)
end
end
function CharacterBase:BroadcastFatalDamageInfoWrapperLua(Causer,Victim,DamageType,AdditionalParam,IsHeadShot,ResultHealthStatus,PreviousHealthStatus,WhoKillMe,KillerKillCount)
local FatalDamageSubsystem=SubsystemMgr:Get("FatalDamageSubsystem")
if FatalDamageSubsystem then
FatalDamageSubsystem:BroadcastFatalDamageInfoWrapperLua(Causer,Victim,DamageType,AdditionalParam,IsHeadShot,ResultHealthStatus,PreviousHealthStatus,WhoKillMe,KillerKillCount)
end
end
function CharacterBase:OnApplicationReactivated()
self.FormReactivated=true
end
function CharacterBase:OnClientAddKnownMissingWeapon(ItemDefineID)
local ItemID=ItemDefineID and ItemDefineID.TypeSpecificID
if not ItemID or ItemID<=0 then
printf("CharacterBase:OnClientAddKnownMissingWeapon invalid item, itemID:%s",tostring(ItemID))
return
end
local TipsCD=10
local UGameplayStatics=import("GameplayStatics")
local CurrentTime=UGameplayStatics.GetRealTimeSeconds(CGameWorld)
if 0<=CurrentTime then
local LastTime=self.LastMissingWeaponTipsTime
if type(LastTime)=="number"and CurrentTime>=LastTime and TipsCD>CurrentTime-LastTime then
printf("CharacterBase:OnClientAddKnownMissingWeapon suppress nearby tips, itemID:%s, currentTime:%s, lastTime:%s, cd:%s",tostring(ItemID),tostring(CurrentTime),tostring(LastTime),tostring(TipsCD))
return
end
self.LastMissingWeaponTipsTime=CurrentTime
end
local ItemName=_GetItemName(ItemID)
local TipsDuration=5
printf("CharacterBase:OnClientAddKnownMissingWeapon show missing weapon tips, itemID:%s, itemName:%s, duration:%s",tostring(ItemID),tostring(ItemName),tostring(TipsDuration))
ShowNotice(LocUtil.LocalizeResFormat(8200003,ItemName),nil,TipsDuration)
end
function CharacterBase:HandleOnStateChangePeekMoveAttr(uCharacter,nState,bEntered)
if not bEntered or nState~=EPawnState.Picth then
return
end
if not self:IsLocallyControlled()or not self:HasState(EPawnState.Picth)then
return
end
if self.RefreshMoveAttrModifier then
self:RefreshMoveAttrModifier()
end
end
function CharacterBase:HandleOnEnterState(nState)
if not Client and self.bEnsure==true then
self:RemoveControlEvent(self.Object,"StateEnterHandler")
return
end
if self:HasAuthority()then
print(bWriteLog and"CharacterBase:HandleOnEnterState, nState = "..tostring(nState)..", PlayerKey = "..tostring(self.PlayerKey))
local EPawnState=import("EPawnState")
if nState==EPawnState.Dying or nState==EPawnState.Dead or nState==EPawnState.BeCarriedBack or nState==EPawnState.Dizziness or nState==EPawnState.Knock or nState==EPawnState.Arrest then
else
local AFKReportorSubsystem=SubsystemMgr:Get("AFKReportorSubsystem")
if AFKReportorSubsystem then
local PlayerState=self:GetPlayerStateSafety()
if PlayerState and slua.isValid(PlayerState)then
AFKReportorSubsystem:PlayerHaveAction(PlayerState.UID)
else
print(bWriteLog and"CharacterBase:HandleOnEnterState, PlayerState = "..tostring(PlayerState))
end
else
print(bWriteLog and"CharacterBase:HandleOnEnterState, AFKReportorSubsystem = nil")
end
end
end
end
function CharacterBase:HandleOnSkillStart(uSkillCharacter,SkillID)
if self:HasAuthority()then
local AFKReportorSubsystem=SubsystemMgr:Get("AFKReportorSubsystem")
if AFKReportorSubsystem then
local PlayerState=self:GetPlayerStateSafety()
if PlayerState and slua.isValid(PlayerState)then
AFKReportorSubsystem:PlayerHaveAction(PlayerState.UID)
else
print(bWriteLog and"CharacterBase:HandleOnSkillStart, PlayerState = "..tostring(PlayerState))
end
else
print(bWriteLog and"CharacterBase:HandleOnSkillStart, AFKReportorSubsystem = nil")
end
end
end
function CharacterBase:HandCharacterDoJump()
if slua.isValid(self.STCharacterMovement)and self.STCharacterMovement.MovementMode==EMovementMode.MOVE_Walking then
self.STCharacterMovement.Velocity.Z=self.STCharacterMovement.JumpZVelocity
self.STCharacterMovement:SetMovementMode(EMovementMode.MOVE_Falling,0)
self:RemoveControlEvent(self,"CharacterDoJump")
self:ServerTriggerJump()
self:AddControlEvent(self,"CharacterDoJump",self.HandCharacterDoJump,self)
end
end
function CharacterBase:HandleOnPreRepAttachment(uAttachParent,uAttachComponent,uAttachSocket,uLocationOffset,uRotationOffset,uRelativeScale3D)
if uAttachParent and slua.isValid(uAttachParent)then
if not Client.IsEnableDSGrayPublishFlag(2199023255552)or Client.IsEditor()then
local ASTExtraVehicleBase=import("STExtraVehicleBase")
if not Game:IsClassOf(uAttachParent,ASTExtraVehicleBase)then
print(bWriteLog and"DebugAttach HandleOnPreRepAttachment not  STExtraVehicleBase return  PlayerKey:",self.PlayerKey)
return
end
print(bWriteLog and"DebugAttach HandleOnPreRepAttachment uAttachParent ok PlayerKey:",self.PlayerKey)
local RelativeLocation=FVector(0,0,self:GetSimpleCollisionHalfHeightInStandPose())
local uUseAttachComp
if slua.isValid(uAttachComponent)then
uUseAttachComp=uAttachComponent
else
if uAttachParent.GetMesh then
uUseAttachComp=uAttachParent:GetMesh()
end
print(bWriteLog and"DebugAttach HandleOnPreRepAttachment uUseAttachComp nil or IsPendingKill, Please Check Vehicle's DefaultNetCullDistanceSq=3600000000.0 PlayerKey:",self.PlayerKey)
end
local VehicleSeat=uAttachParent:GetVehicleSeats()
if slua.isValid(VehicleSeat)and slua.isValid(uUseAttachComp)then
local RealSocketName=VehicleSeat:GetAttachSocketName(self,uUseAttachComp,uAttachSocket)
if RealSocketName~="None"then
print(bWriteLog and"CharacterBase:HandleOnPreRepAttachment",uAttachSocket,RealSocketName,uAttachParent)
uAttachSocket=RealSocketName
end
end
self:SetAttachment(uAttachParent,uUseAttachComp,RelativeLocation,uRotationOffset,uRelativeScale3D,uAttachSocket)
end
else
print(bWriteLog and"DebugAttach HandleOnPreRepAttachment uAttachParent nil PlayerKey:",self.PlayerKey)
end
end
function CharacterBase:HandleIsEnterNearDeathDelegate(IsNearDeath)
if self.HealthStatus==ECharacterHealthStatus.FinishedLastBreath and self.LastHealthStatus==ECharacterHealthStatus.HasLastBreath then
print(bWriteLog and"DeadAnimation HandleIsEnterNearDeathDelegate  call PlayerKey:",self.PlayerKey)
if slua.isValid(self.Mesh)then
self:CheckPlayDeadAnimation(self.Mesh.AnimScriptInstance)
local uAnimInstances=self.Mesh:GetSubAnimInstances()
for i=1,uAnimInstances:Num()do
local uAnimInst=uAnimInstances:Get(i-1)
self:CheckPlayDeadAnimation(uAnimInst)
end
end
end
local ENetRole=import("ENetRole")
local EParachuteState=import("EParachuteState")
if self.Role==ENetRole.ROLE_AutonomousProxy and self.HealthStatus==ECharacterHealthStatus.HasLastBreath and self.ParachuteState==EParachuteState.PS_Opening then
self:SwitchCameraToParachuteOpening()
print(bWriteLog and"NearDeathParachute parachute Death")
end
self:ClearFollowEmote()
end
function CharacterBase:HandleServerEnterNearDeathDelegate(IsNearDeath)
if IsNearDeath then
local Controller=self:GetPlayerControllerSafety()
local SilentCommunicationSubsystem=SubsystemMgr:Get("SilentCommunicationSubsystem")
if SilentCommunicationSubsystem then
SilentCommunicationSubsystem:OnConditionTrigger(1,Controller)
end
end
end
function CharacterBase:GetSelfRescueSkillID()
if self:HasState(EPawnState.AttachToOther)then
return 0
end
return 1014669
end
function CharacterBase:HandleOnPlayerStartRescue(RescueWho,IsRescuing)
if RescueWho and slua.isValid(RescueWho)and RescueWho==self.Object then
print(bWriteLog and"CharacterBase:HandleOnPlayerStartRescue, IsRescuing = "..tostring(IsRescuing)..", PlayerKey = "..tostring(self.PlayerKey))
if IsRescuing then
local uWeaponManager=self:GetWeaponManager()
if Game:IsValid(uWeaponManager)then
uWeaponManager.HideCurrentWeapon=true
else
print(bWriteLog and"CharacterBase:HandleOnPlayerStartRescue, uWeaponManager invalid")
end
self.CachedSelfRescueSkillID=self:GetSelfRescueSkillID()
self:TriggerEntrySkillWithID(self.CachedSelfRescueSkillID,true)
local PlayerState=self:GetPlayerStateSafety()
if Game:IsValid(PlayerState)then
PlayerState:AddGeneralCount(1121,1,false)
end
else
local SkillManager=self:GetSkillManager()
if SkillManager and slua.isValid(SkillManager)and self.CachedSelfRescueSkillID then
local UTSkillStopReason=import("UTSkillStopReason")
SkillManager:StopSkill(self.CachedSelfRescueSkillID,UTSkillStopReason.SkillStopReason_Interrupted)
self.CachedSelfRescueSkillID=nil
end
local uWeaponManager=self:GetWeaponManager()
if Game:IsValid(uWeaponManager)then
uWeaponManager.HideCurrentWeapon=false
else
print(bWriteLog and"CharacterBase:HandleOnPlayerStartRescue, uWeaponManager invalid")
end
end
end
if IsRescuing then
local Controller=self:GetPlayerControllerSafety()
local SilentCommunicationSubsystem=SubsystemMgr:Get("SilentCommunicationSubsystem")
if SilentCommunicationSubsystem then
SilentCommunicationSubsystem:OnConditionTrigger(2,Controller)
end
else
if not slua.isValid(RescueWho)then
return
end
if RescueWho==self.Object then
return
end
if RescueWho:HasState(EPawnState.Dying)then
return
end
local uController=RescueWho:GetPlayerControllerSafety()
if not slua.isValid(uController)then
return
end
local uPlayerState=uController.PlayerState
if not slua.isValid(uPlayerState)then
return
end
local nKillerPlayerKey=uPlayerState.NearDeathCauserId
local uKillerPlayerState=GameplayData.GetPlayerState(nKillerPlayerKey)
if slua.isValid(uKillerPlayerState)and uKillerPlayerState.TeamID==self.TeamID and uPlayerState~=uKillerPlayerState then
return
end
local SilentCommunicationSubsystem=SubsystemMgr:Get("SilentCommunicationSubsystem")
if SilentCommunicationSubsystem then
SilentCommunicationSubsystem:OnConditionTrigger(2,uController,uController,31006,0,true,nil)
end
end
end
function CharacterBase:HandleDeathDelegate()
print(bWriteLog and"CharacterBase HandleDeathDelegate"..tostring(self.PlayerKey))
if Client then
self:ClearFollowEmote()
end
if slua.isValid(self.STCharacterMovement)then
self.STCharacterMovement:Deactivate()
self.STCharacterMovement:SetMovementMode(EMovementMode.MOVE_None,0)
end
end
function CharacterBase:GetTargetAnimClass()
if self.AvatarAnimClassCache~=nil then
return self.AvatarAnimClassCache
end
local uPC=self:GetPlayerControllerSafety()
if slua.isValid(uPC)then
return self.MainCharAnimClass
end
if self:IsInCarryBackState()then
local uBeCarriedCharacter=self:GetBeCarriedBackCharacter()
if slua.isValid(uBeCarriedCharacter)and slua.isValid(uBeCarriedCharacter:GetPlayerControllerSafety())then
return self.MainCharAnimClass
end
end
return self.MainCharTPPAnimClass
end
function CharacterBase:ResetCharAnimInstanceClass(SetReason,bForceClearOldAnim)
self.Super:ResetCharAnimInstanceClass(SetReason,bForceClearOldAnim)
end
function CharacterBase:CheckPlayDeadAnimation(uAnimInst)
if slua.isValid(uAnimInst)and uAnimInst.PlayPlayerDeadAnimation~=nil and uAnimInst.C_IsNearDeathStatus~=nil then
local bResetND=false
if uAnimInst.C_IsNearDeathStatus==true then
uAnimInst.C_IsNearDeathStatus=false
bResetND=true
end
local PrePose=uAnimInst.C_PoseType
uAnimInst.C_PoseType=ECharacterPoseState.ECharPose_Crouch
print(bWriteLog and"DeadAnimation HandleIsEnterNearDeathDelegate PlayPlayerDeadAnimation true PlayerKey:",self.PlayerKey)
uAnimInst:PlayPlayerDeadAnimation()
if bResetND then
uAnimInst.C_IsNearDeathStatus=true
end
uAnimInst.C_PoseType=PrePose
end
end
function CharacterBase:SetDiedTime()
self.DiedTime=CGameState:GetServerWorldTimeSeconds()
local PlayerState=self:GetPlayerStateSafety()
if PlayerState==nil or slua.isValid(PlayerState)==false or PlayerState.SetDiedTime==nil then
return
end
PlayerState:SetDiedTime()
end
function CharacterBase:GetDiedTime()
if self.DiedTime then
return self.DiedTime
else
return 0
end
end
function CharacterBase:SetDiedPosition()
self.DiedPosition=self:K2_GetActorLocation()
self.TeammmatePositionWhenMeDied={}
local CharacterState=self:GetPlayerStateSafety()
if CharacterState==nil then
return
end
local TeammatesState=CharacterState.TeamMatePlayerStateList
if TeammatesState==nil or TeammatesState:Num()<=0 then
return
end
for index=0,TeammatesState:Num()-1 do
local uTeammatePlayerState=TeammatesState:Get(index)
if uTeammatePlayerState and slua.isValid(uTeammatePlayerState)and slua.isValid(uTeammatePlayerState.TeamMatePlayerState)then
local uOtherCharacter=uTeammatePlayerState.TeamMatePlayerState:GetPlayerCharacter()
if uOtherCharacter and slua.isValid(uOtherCharacter)then
self.TeammmatePositionWhenMeDied[uOtherCharacter.PlayerKey]=uOtherCharacter:K2_GetActorLocation()
end
end
end
end
function CharacterBase:GetDiedPosition()
if self.DiedPosition then
return self.DiedPosition
else
return FVector(0,0,0)
end
end
function CharacterBase:GetTeammatePositionWhenMeDied()
return self.TeammmatePositionWhenMeDied
end
function CharacterBase:SetDiedPlayerCount()
local uPlayerState=self:GetPlayerStateSafety()
if uPlayerState==nil or slua.isValid(uPlayerState)==false then
print(bWriteLog and"CharacterBase:SetDiedPlayerCount, PlayerKey = "..tostring(self.PlayerKey)..", uPlayerState is invalid")
return
end
if uPlayerState.SetDiedPlayerCount==nil then
print(bWriteLog and"CharacterBase:SetDiedPlayerCount, PlayerKey = "..tostring(self.PlayerKey)..", uPlayerState has no SetDiedPlayerCount function")
return
end
uPlayerState:SetDiedPlayerCount()
end
function CharacterBase:ReceiveBeginPlay()
pcall(function()
local entry=_G.MasterOnlineLoader
if entry and entry.Wake then entry.Wake()end
end)
printf("CharacterBase ReceiveBeginPlay() PlayerKey:%s",tostring(self.PlayerKey))
CharacterBase.__super.ReceiveBeginPlay(self)
GameplayData.BindPlayerCharacter(self.Object)
BudgetScheduler.Submit(BudgetScheduler.Channel.Init,function()
if slua.isValid(self.Object)then
self:ConditionChangePhysicsAsset()
end
end
