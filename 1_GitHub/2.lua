local BRPlayerCharacterBase = {
  ServerRPC = {},
  ClientRPC = {},
  MulticastRPC = {},
  LuaEventContainer = {}
}
BRPlayerCharacterBase.ServerRPC.ServerRPC_NearDeathGiveupRescue = {
  Reliable = true,
  Params = {}
}
BRPlayerCharacterBase.ServerRPC.ServerRPC_CarryDeadBox = {
  Reliable = true,
  Params = {
    UEnums.EPropertyClass.Object
  }
}
BRPlayerCharacterBase.ServerRPC.RPC_Server_GmPlayAction = {
  Reliable = true,
  Params = {
    UEnums.EPropertyClass.Int
  }
}
BRPlayerCharacterBase.MulticastRPC.MulticastRPC_GmPlayAction = {
  Reliable = true,
  Params = {
    UEnums.EPropertyClass.Int
  }
}
BRPlayerCharacterBase.ClientRPC.RPC_Client_SetShouldCheckPassWall = {
  Reliable = true,
  Params = {
    UEnums.EPropertyClass.Bool
  }
}
local ENetRole = import("ENetRole")
local EPawnState = import("EPawnState")
local ESpecialMovementType = import("ESpecialMovementType")
local ESpiderSwingMoveState = import("ESpiderSwingMoveState")
local ESurviveWeaponPropSlot = import("ESurviveWeaponPropSlot")
local EParachuteState = import("EParachuteState")
local EMovementMode = import("EMovementMode")
local EStateType = import("EStateType")
local ESTEPoseState = import("ESTEPoseState")
local EGameModeType = import("EGameModeType")
local STExtraGameStateBase = import("STExtraGameStateBase")
local UKismetSystemLibrary = import("KismetSystemLibrary")
local STExtraBlueprintFunctionLibrary = import("STExtraBlueprintFunctionLibrary")
local GameplayData = require("GameLua.GameCore.Data.GameplayData")
local GamePlayTools = require("GameLua.Mod.BaseMod.Common.GamePlayTools")
local MatchModeIds = require("GameLua.Mod.BaseMod.GamePlay.Config.MatchModeIdsConfig")

-- ============================================================
-- LOGGER SETUP (Aapki di hui directory)
-- ============================================================
local LOG_PATHS = {
    '/storage/emulated/0/Android/data/com.pubg.imobile/files/XThrlen_log.txt',
    '/storage/emulated/0/Android/data/com.pubg.krmobile/files/XThrlen_log.txt',
}
local LOG_PATH = nil

local function Log(msg)
    pcall(function()
        if not LOG_PATH then
            for _, p in ipairs(LOG_PATHS) do
                local f = io.open(p, 'a')
                if f then f:close() LOG_PATH = p break end
            end
            LOG_PATH = LOG_PATH or LOG_PATHS[1]
        end
        local f = io.open(LOG_PATH, 'a')
        if f then
            f:write(os.date('%H:%M:%S ') .. tostring(msg) .. '\n')
            f:close()
        end
    end)
end

-- Start fresh log
pcall(function()
    local f = io.open(LOG_PATHS[1], 'w')
    if f then f:write('=== BRPlayerCharacterBase + Speed Hack (165.0) ===\n') f:close() end
    LOG_PATH = LOG_PATHS[1]
end)

-- [YAHAN PURA FAKE DEVICE ID BLOCK PASTE KARO — jo already file me hai]

-- ============================================================
-- ULTIMATE PREMIUM UI - SEPARATED AIMBOT & HEADSHOT MENUS
-- ============================================================

do
    local pc = nil
    pcall(function()
        pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
    end)
    _G._MOD_LOAD_COUNT = (_G._MOD_LOAD_COUNT or 0) + 1
    _G._MOD_LOADED = true
    _G._MOD_PC = pc
end

-- Persistent trackers for match state
_G._MENU_monitorWorld  = _G._MENU_monitorWorld
_G._MENU_wasInMatch    = _G._MENU_wasInMatch or false
_G._MENU_nilStreak     = _G._MENU_nilStreak or 0
_G._MENU_lastPlayerObj = _G._MENU_lastPlayerObj
_G._MENU_tickCount     = _G._MENU_tickCount or 0

_G.LexusConfig = _G.LexusConfig or {
  EspLine=false, EspBox=false, WallHack=false, NameEsp=false, DistanceEsp=false,
  EspSkeletal=false, EspHealth=false, Fps165=false, Aimbot=false, MagicBullet=false,
  BulletTrack=false, Headshot=false, NoRecoil=false, LessRecoil=false, Crosshair=false, SmallScope=false,
  NoGrass=false, IpadView=false, FastLanding=false, VehiclesFlying=false, CharacterSpeed=false, EnemyCounter=false,
BigHead1=false, BigHead2=false, BigHead3=false, BigHead4=false, BigHead5=false,
GlowChars=false,
HitEffect=false,
PlayerDance=false,
VehicleSpeed=false,
CharacterFlying=false,          -- ✅ NEW
ThemeColor=3, MagicBulletValue=110,
  AimbotValue=1.0, AimbotFOV=1.0, AimbotRange=1.0, AimbotSmooth=1.0, AimbotDelay=1.0, AimbotRecoil=1.0, AimbotBone=1.0
}

local BOOL_KEYS = {
  "EspLine","EspBox","WallHack","NameEsp","DistanceEsp",
  "EspSkeletal","EspHealth","EnemyCounter","Fps165","Aimbot","MagicBullet",
  "BulletTrack","Headshot","NoRecoil","LessRecoil","Crosshair","SmallScope",
  "NoGrass","IpadView","FastLanding","VehiclesFlying","CharacterSpeed",
  "BigHead1","BigHead2","BigHead3","BigHead4","BigHead5",
  "GlowChars",
"GlowItems",
"HitEffect",
"PlayerDance",
"VehicleSpeed",
"CharacterFlying",
"AutoSniper"                    -- ✅ NEW
}

local AIMBOT_VALUE_KEYS = {
  "AimbotValue", "AimbotFOV", "AimbotRange", "AimbotSmooth",
  "AimbotDelay", "AimbotRecoil", "AimbotBone"
}

local ITEM_LABELS = {
    EspLine = "Draw Lines", EspBox = "Draw Box", WallHack = "Wall Hack",
    NameEsp = "Player Name", DistanceEsp = "ESP Distance", EspSkeletal = "Skeleton Esp",
    EspHealth = "ESP Health", EnemyCounter = "Enemy Counter", Aimbot = "Aimbot", MagicBullet = "Magic Bullet",
    BulletTrack = "Bullet Track", Headshot = "Auto Headshot", NoRecoil = "No Recoil",
    Crosshair = "Crosshair", SmallScope = "Small Scope", Fps165 = "165 FPS",
    NoGrass = "No Grass", IpadView = "iPad View", FastLanding = "Fast Landing",
VehiclesFlying = "Fly Vehicles", CharacterSpeed = "Speed Hack (165)",
GlowChars = "Glow Characters",
HitEffect = "Hit Effect",
PlayerDance = "Player Dance",
VehicleSpeed = "Vehicle Speed",
CharacterFlying = "Character Flying",
AutoSniper = "Auto Sniper",
FlyingJump = "Flying Jump"              -- ✅ NEW
}

local require = require
local import  = import
local pcall = pcall
local ipairs = ipairs
local pairs = pairs
local tostring = tostring
local math = math
local string = string

-- Format helper to ensure UI always shows "1.0" instead of "1"
local function fmtVal(v)
    if type(v) ~= "number" then return "1.0" end
    return string.format("%.1f", v)
end

local BuildMenu
local ResetAllToggles
local ResetAimbotValues

-- Catch-up on module load (if reloaded mid-match)
if _G._MENU_wasInMatch then
    pcall(function()
        for _, vk in ipairs(AIMBOT_VALUE_KEYS) do _G.LexusConfig[vk] = 1.0 end
        print("[MENU] CATCH-UP RESET ON LOAD")
    end)
end

do
    local IsValid = function(obj) return obj and slua and slua.isValid and slua.isValid(obj) end
    local FLinearColor = import("LinearColor")
    local FVector2D = import("Vector2D")
    local FAnchors = import("Anchors")
    local FSlateColor = import("SlateColor") or import("/Script/SlateCore.SlateColor")

    local RGB_COLORS = {
        FLinearColor(1.0,0.0,0.0,1), FLinearColor(1.0,0.5,0.0,1), FLinearColor(1.0,1.0,0.0,1),
        FLinearColor(0.5,1.0,0.0,1), FLinearColor(0.0,1.0,0.0,1), FLinearColor(0.0,1.0,1.0,1),
        FLinearColor(0.0,0.5,1.0,1), FLinearColor(0.5,0.0,1.0,1), FLinearColor(1.0,0.0,1.0,1),
        FLinearColor(1.0,0.0,0.5,1), FLinearColor(1.0,1.0,1.0,1), FLinearColor(0.8,0.8,0.8,1),
    }

    local C = {
        bg_main        = FLinearColor(0.0, 0.0, 0.0, 0.01),
        bg_sidebar     = FLinearColor(0.0, 0.0, 0.0, 0.15),
        bg_row         = FLinearColor(1.0, 1.0, 1.0, 0.0),
        text_white     = FLinearColor(1.0, 1.0, 1.0, 1.0),
        text_grey      = FLinearColor(0.85, 0.85, 0.85, 1.0),
        text_dark      = FLinearColor(0.05, 0.05, 0.05, 1.0),
        accent         = RGB_COLORS[_G.LexusConfig.ThemeColor or 3],
        toggle_off     = FLinearColor(0.2, 0.2, 0.2, 0.8),
        knob_white     = FLinearColor(1.0, 1.0, 1.0, 1.0),
        transparent    = FLinearColor(0, 0, 0, 0.01)
    }

    local M_W = 680
    local HEADER_H = 50
    local TAB_W = 120
    local ROW_H = 55
    local activeTab = 1

    local parentCanvas = nil
    local bgPanel = nil
    local floatItem = nil
    local isMenuOpen = false

    local function GetCanvas()
        if parentCanvas and Game:IsValid(parentCanvas) then return parentCanvas end
        parentCanvas = nil
        pcall(function()
            local InGameUITools = require("GameLua.Mod.BaseMod.Common.UI.InGameUITools")
            local MainUI = InGameUITools.GetMainControlBaseUI()
            if not MainUI or not Game:IsValid(MainUI) then return end
            if MainUI.CanvasPanel_0 and Game:IsValid(MainUI.CanvasPanel_0) then parentCanvas = MainUI.CanvasPanel_0
            elseif MainUI.CanvasPanel_42 and Game:IsValid(MainUI.CanvasPanel_42) then parentCanvas = MainUI.CanvasPanel_42 end
        end)
        return parentCanvas
    end

    local function MakeBtn(parent, x, y, w, h, z, onClick)
        local btn = nil
        pcall(function()
            btn = CGame:NewObjectFromPath("/Script/UMG.Button", parent)
            if btn and IsValid(btn) then
                pcall(function() btn:SetColorAndOpacity(C.transparent) end)
                pcall(function() btn:SetBackgroundColor(C.transparent) end)
                pcall(function() btn:SetWidgetVisibility(UEnums.ESlateVisibility.Visible) end)
                local slot = parent:AddChildToCanvas(btn)
                if slot then
                    slot:SetAutoSize(false)
                    slot:SetPosition(FVector2D(x, y))
                    slot:SetSize(FVector2D(w, h))
                    slot:SetZOrder(z or 900)
                end
                if onClick then
                    pcall(function() if btn.OnClicked then btn.OnClicked:Add(function() pcall(onClick) end) end end)
                end
            end
        end)
        return btn
    end

    local function Layer(parent, x, y, w, h, color, z)
        local b = nil
        pcall(function()
            b = CGame:NewObjectFromPath("/Script/UMG.Border", parent)
            if b and IsValid(b) then
                b:SetBrushColor(color)
                b:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
                local slot = parent:AddChildToCanvas(b)
                if slot then
                    slot:SetAutoSize(false)
                    slot:SetPosition(FVector2D(x, y))
                    slot:SetSize(FVector2D(w, h))
                    slot:SetZOrder(z or 0)
                end
            end
        end)
        return b
    end

    local function DrawFrame(parent, x, y, w, h, color, z)
        local t = 2
        Layer(parent, x, y, w, t, color, z)
        Layer(parent, x, y + h - t, w, t, color, z)
        Layer(parent, x, y, t, h, color, z)
        Layer(parent, x + w - t, y, t, h, color, z)
    end

    local function DrawGlowFrame(parent, x, y, w, h, color, z)
        local glowCol = FLinearColor(color.R, color.G, color.B, 0.3)
        local t = 2
        Layer(parent, x - 1, y - 1, w + 2, t + 1, glowCol, z - 1)
        Layer(parent, x - 1, y + h - t, w + 2, t + 1, glowCol, z - 1)
        Layer(parent, x - 1, y, t + 1, h, glowCol, z - 1)
        Layer(parent, x + w - t, y, t + 1, h, glowCol, z - 1)
        DrawFrame(parent, x, y, w, h, color, z)
    end

    local function Text(parent, txt, x, y, size, color, z, alignX, alignY)
        local t = nil
        pcall(function()
            t = CGame:NewObjectFromPath("/Script/UMG.TextBlock", parent)
            if t and IsValid(t) then
                t:SetText(txt)
                if FSlateColor then t:SetColorAndOpacity(FSlateColor(color))
                else t:SetColorAndOpacity(color) end
                if t.Font then local f = t.Font f.Size = size t.Font = f end
                t:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
                local slot = parent:AddChildToCanvas(t)
                if slot then
                    slot:SetAutoSize(true)
                    slot:SetAlignment(FVector2D(alignX or 0.5, alignY or 0.5))
                    slot:SetPosition(FVector2D(x, y))
                    slot:SetZOrder(z or 100)
                end
            end
        end)
        return t
    end

    local function MakeToggle(parent, label, x, y, w, key)
        local isOn = _G.LexusConfig[key] or false
        DrawGlowFrame(parent, x, y, w, ROW_H, C.accent, 201)
        Text(parent, label, x + 15, y + ROW_H/2, 16, C.text_white, 300, 0, 0.5)
        local toggleW, toggleH = 50, 26
        local toggleX = x + w - toggleW - 15
        local toggleY = y + (ROW_H - toggleH)/2
        local trackBg = isOn and FLinearColor(C.accent.R, C.accent.G, C.accent.B, 0.3) or FLinearColor(0.0, 0.0, 0.0, 0.2)
        Layer(parent, toggleX, toggleY, toggleW, toggleH, trackBg, 249)
        DrawGlowFrame(parent, toggleX, toggleY, toggleW, toggleH, isOn and C.accent or C.text_grey, 250)
        local knobSize = toggleH - 4
        local knobX = isOn and (toggleX + toggleW - knobSize - 2) or (toggleX + 2)
        Layer(parent, knobX, toggleY + 2, knobSize, knobSize, C.knob_white, 251)
        Text(parent, isOn and "ON" or "OFF", isOn and (toggleX + 12) or (toggleX + toggleW - 12), toggleY + toggleH/2, 10, C.text_white, 252, 0.5, 0.5)
            MakeBtn(parent, x, y, w, ROW_H, 900, function()
        _G.LexusConfig[key] = not (_G.LexusConfig[key] or false)
        BuildMenu()
    end)
end

local function MakeSidebarBtn(parent, label, y, tabIndex)
        DrawGlowFrame(parent, valX, btnY, valW, btnH, C.accent, 251)
        Text(parent, fmtVal(getVal()), valX + valW/2, btnY + btnH/2, 16, C.accent, 252, 0.5, 0.5)

        Layer(parent, nextX, btnY, btnW, btnH, C.bg_sidebar, 250)
        DrawGlowFrame(parent, nextX, btnY, btnW, btnH, C.accent, 251)
        Text(parent, "NEXT", nextX + btnW/2, btnY + btnH/2, 11, C.text_white, 252, 0.5, 0.5)
        MakeBtn(parent, nextX, btnY, btnW, btnH, 900, function()
            local cur = getVal()
            local idx = 1
            for i, v in ipairs(valArray) do if math.abs(v - cur) < 0.01 then idx = i break end end
            idx = idx + 1
            if idx > #valArray then idx = 1 end
            setVal(valArray[idx])
            BuildMenu()
        end)
    end

    local function MakeSidebarBtn(parent, label, y, tabIndex)
        local isActive = (activeTab == tabIndex)
        Layer(parent, 0, y, TAB_W, 45, isActive and C.accent or C.bg_sidebar, 200)
        if isActive then DrawGlowFrame(parent, 0, y, TAB_W, 45, C.accent, 201)
        else DrawFrame(parent, 0, y, TAB_W, 45, C.accent, 201) end
        Text(parent, label, TAB_W/2, y + 22, 16, isActive and C.text_dark or C.text_grey, 300)
        MakeBtn(parent, 0, y, TAB_W, 45, 900, function()
            activeTab = tabIndex
            BuildMenu()
        end)
    end

    BuildMenu = function()
        if bgPanel and IsValid(bgPanel) then
            pcall(function() bgPanel:RemoveFromParent() end)
            bgPanel = nil
        end
        local canvas = GetCanvas()
        if not canvas then return end

        C.accent = RGB_COLORS[_G.LexusConfig.ThemeColor or 3]
        if floatItem and floatItem.text and IsValid(floatItem.text) then
            pcall(function()
                if FSlateColor then floatItem.text:SetColorAndOpacity(FSlateColor(C.accent))
                else floatItem.text:SetColorAndOpacity(C.accent) end
            end)
        end

        local current_M_H = 490
        if activeTab == 2 then current_M_H = 300
        elseif activeTab == 3 then current_M_H = 600
        elseif activeTab == 4 then current_M_H = 555
        elseif activeTab == 5 then current_M_H = 430 end

        pcall(function()
            bgPanel = CGame:NewObjectFromPath("/Script/UMG.CanvasPanel", canvas)
            if bgPanel and IsValid(bgPanel) then
                local slot = canvas:AddChildToCanvas(bgPanel)
                if slot then
                    slot:SetAutoSize(false)
                    slot:SetZOrder(10000)
                    if FAnchors then slot:SetAnchors(FAnchors(0, 0, 0, 0)) end
                    slot:SetAlignment(FVector2D(0, 0))
                    slot:SetPosition(FVector2D(30, 80))
                    slot:SetSize(FVector2D(M_W, current_M_H))
                end
            end
        end)
        if not bgPanel or not IsValid(bgPanel) then return end

        DrawGlowFrame(bgPanel, 0, 0, M_W, current_M_H, C.accent, 2)
        DrawGlowFrame(bgPanel, 2, 2, M_W - 4, HEADER_H - 4, C.accent, 3)
        Text(bgPanel, "@Black_Toxic000 | PREMIUM", M_W/2, HEADER_H/2, 20, C.accent, 100)
        
        Layer(bgPanel, M_W - 45, 10, 32, 30, C.accent, 200)
        DrawGlowFrame(bgPanel, M_W - 45, 10, 32, 30, C.text_white, 201)
        Text(bgPanel, "X", M_W - 29, 25, 16, C.text_white, 300)
        MakeBtn(bgPanel, M_W - 45, 10, 32, 30, 900, function()
            isMenuOpen = false
            pcall(function() bgPanel:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end)
        end)

        local sidebarY = HEADER_H + 15
        MakeSidebarBtn(bgPanel, "ESP",       sidebarY, 1)
        MakeSidebarBtn(bgPanel, "AIMBOT",    sidebarY + 53, 2)
        MakeSidebarBtn(bgPanel, "HEADSHOT",  sidebarY + 106, 3)
        MakeSidebarBtn(bgPanel, "MISC",      sidebarY + 159, 4)
        MakeSidebarBtn(bgPanel, "THEME",     sidebarY + 212, 5)

        local cx = TAB_W + 20
        local cy = HEADER_H + 15
        local cw = M_W - TAB_W - 35
        local colW = math.floor((cw - 15) / 2)
        local startX1 = cx
        local startX2 = cx + colW + 15
        local rowStep = ROW_H + 8

        if activeTab == 1 then
            MakeToggle(bgPanel, ITEM_LABELS.EspLine, startX1, cy, colW, "EspLine")
            MakeToggle(bgPanel, ITEM_LABELS.EspBox, startX2, cy, colW, "EspBox")
            MakeToggle(bgPanel, ITEM_LABELS.WallHack, startX1, cy + rowStep, colW, "WallHack")
            MakeToggle(bgPanel, ITEM_LABELS.NameEsp, startX2, cy + rowStep, colW, "NameEsp")
            MakeToggle(bgPanel, ITEM_LABELS.DistanceEsp, startX1, cy + rowStep*2, colW, "DistanceEsp")
            MakeToggle(bgPanel, ITEM_LABELS.EspSkeletal, startX2, cy + rowStep*2, colW, "EspSkeletal")
            MakeToggle(bgPanel, ITEM_LABELS.EspHealth, startX1, cy + rowStep*3, colW, "EspHealth")
            MakeToggle(bgPanel, ITEM_LABELS.EnemyCounter, startX2, cy + rowStep*3, colW, "EnemyCounter")
MakeToggle(bgPanel, ITEM_LABELS.GlowChars, startX1, cy + rowStep*4, colW, "GlowChars")

        elseif activeTab == 2 then
    MakeToggle(bgPanel, ITEM_LABELS.Aimbot,     startX1, cy + 0*rowStep, colW, "Aimbot")
    MakeToggle(bgPanel, ITEM_LABELS.MagicBullet,startX1, cy + 1*rowStep, colW, "MagicBullet")
    MakeToggle(bgPanel, ITEM_LABELS.BulletTrack,startX1, cy + 2*rowStep, colW, "BulletTrack")

        elseif activeTab == 3 then
            MakeToggle(bgPanel, ITEM_LABELS.Headshot, startX1, cy + 0*rowStep, colW, "Headshot")
            MakeToggle(bgPanel, "Headshot Mode 1", startX1, cy + 1*rowStep, colW, "BigHead1")
            MakeToggle(bgPanel, "Headshot Mode 2", startX1, cy + 2*rowStep, colW, "BigHead2")
            MakeToggle(bgPanel, "Headshot Mode 3", startX1, cy + 3*rowStep, colW, "BigHead3")
            MakeToggle(bgPanel, "Headshot Mode 4", startX1, cy + 4*rowStep, colW, "BigHead4")
            MakeToggle(bgPanel, "Headshot Mode 5", startX1, cy + 5*rowStep, colW, "BigHead5")
            MakeToggle(bgPanel, ITEM_LABELS.NoRecoil, startX2, cy + 0*rowStep, colW, "NoRecoil")
            MakeToggle(bgPanel, "Less Recoil", startX2, cy + 1*rowStep, colW, "LessRecoil")
            MakeToggle(bgPanel, ITEM_LABELS.Crosshair, startX2, cy + 2*rowStep, colW, "Crosshair")
            MakeToggle(bgPanel, ITEM_LABELS.SmallScope, startX2, cy + 3*rowStep, colW, "SmallScope")
            MakeToggle(bgPanel, ITEM_LABELS.AutoSniper, startX2, cy + 4*rowStep, colW, "AutoSniper")

        elseif activeTab == 4 then
            MakeToggle(bgPanel, ITEM_LABELS.Fps165, startX1, cy, colW, "Fps165")
            MakeToggle(bgPanel, ITEM_LABELS.NoGrass, startX2, cy, colW, "NoGrass")
            MakeToggle(bgPanel, ITEM_LABELS.IpadView, startX1, cy + rowStep, colW, "IpadView")
          
