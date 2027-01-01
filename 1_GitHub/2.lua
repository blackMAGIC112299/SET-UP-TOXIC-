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
            MakeToggle(bgPanel, ITEM_LABELS.FastLanding, startX2, cy + rowStep, colW, "FastLanding")
MakeToggle(bgPanel, ITEM_LABELS.VehiclesFlying, startX1, cy + rowStep*2, colW, "VehiclesFlying")
MakeToggle(bgPanel, ITEM_LABELS.CharacterSpeed, startX2, cy + rowStep*2, colW, "CharacterSpeed")
MakeToggle(bgPanel, ITEM_LABELS.HitEffect, startX1, cy + rowStep*3, colW, "HitEffect")
MakeToggle(bgPanel, ITEM_LABELS.PlayerDance, startX2, cy + rowStep*3, colW, "PlayerDance")
MakeToggle(bgPanel, ITEM_LABELS.VehicleSpeed, startX1, cy + rowStep*4, colW, "VehicleSpeed")
MakeToggle(bgPanel, ITEM_LABELS.CharacterFlying, startX2, cy + rowStep*4, colW, "CharacterFlying")   -- ✅ NEW BUTTON
MakeToggle(bgPanel, ITEM_LABELS.FlyingJump, startX1, cy + rowStep*5, colW, "FlyingJump")             -- ✅ NEW


        elseif activeTab == 5 then
            local swatchW, gap = 50, 15
            local startX = cx
            for i, col in ipairs(RGB_COLORS) do
                local row = math.floor((i-1)/4)
                local c = (i-1)%4
                local sx = startX + c * (swatchW + gap)
                local sy = cy + row * (swatchW + gap)
                Layer(bgPanel, sx, sy, swatchW, swatchW, col, 200)
                if _G.LexusConfig.ThemeColor == i then DrawGlowFrame(bgPanel, sx-4, sy-4, swatchW+8, swatchW+8, FLinearColor(1,1,1,1), 199)
                else DrawGlowFrame(bgPanel, sx, sy, swatchW, swatchW, FLinearColor(0.5,0.5,0.5,1), 199) end
                local idx = i
                MakeBtn(bgPanel, sx, sy, swatchW, swatchW, 900, function()
                    _G.LexusConfig.ThemeColor = idx
                    BuildMenu()
                end)
            end
        end
        isMenuOpen = true
    end

ResetAllToggles = function(reason)
    local anyChanged = false
    for _, k in ipairs(BOOL_KEYS) do
        if _G.LexusConfig[k] == true then
            _G.LexusConfig[k] = false
            anyChanged = true
        end
    end
    if _G._SmallScopeCleanup then pcall(_G._SmallScopeCleanup) end
    if _G._SkeletonESPCleanup then pcall(_G._SkeletonESPCleanup) end
    if _G._BoxESPCleanup then pcall(_G._BoxESPCleanup) end
    if _G._VehicleESPCleanup then pcall(_G._VehicleESPCleanup) end     -- ✅ ADD
    if _G._ARCleanup then pcall(_G._ARCleanup) end                     -- ✅ ADD (agar AR block hai)
    if _G._LessRecoilCleanup then pcall(_G._LessRecoilCleanup) end     -- ✅ ADD
    if _G._GlowCharsCleanup then pcall(_G._GlowCharsCleanup) end
if _G._GlowItemsCleanup then pcall(_G._GlowItemsCleanup) end
if _G._HitEffectCleanup then pcall(_G._HitEffectCleanup) end
    if _G._VehicleSpeedCleanup then pcall(_G._VehicleSpeedCleanup) end
    if _G._Fps165Cleanup then pcall(_G._Fps165Cleanup) end
    if _G._CharacterFlyingCleanup then pcall(_G._CharacterFlyingCleanup) end
    if _G._AutoSniperCleanup then pcall(_G._AutoSniperCleanup) end
    if _G._FlyingJumpCleanup then pcall(_G._FlyingJumpCleanup) end
if _G._MagicBulletCleanup then pcall(_G._MagicBulletCleanup) end
if anyChanged then if BuildMenu then pcall(BuildMenu) end end
    if reason then print("[MENU] AUTO-RESET ALL OFF: " .. tostring(reason)) end
end

    ResetAimbotValues = function(reason)
        local anyChanged = false
        for _, vk in ipairs(AIMBOT_VALUE_KEYS) do
            if _G.LexusConfig[vk] ~= 1.0 then
                _G.LexusConfig[vk] = 1.0
                anyChanged = true
            end
        end
        if anyChanged then
            if BuildMenu then pcall(BuildMenu) end
        end
        if reason then print("[MENU] AIMBOT VALUES RESET: " .. tostring(reason)) end
    end

    local function CreateFloat()
        if floatItem and floatItem.btn and IsValid(floatItem.btn) then return end
        floatItem = nil
        pcall(function()
            local canvas = GetCanvas()
            if not canvas then return end
            floatItem = {}
            local fX, fY, fW, fH = 30, 20, 40, 40
            pcall(function()
                floatItem.text = CGame:NewObjectFromPath("/Script/UMG.TextBlock", canvas)
                if floatItem.text and IsValid(floatItem.text) then
                    floatItem.text:SetText("X")
                    if FSlateColor then floatItem.text:SetColorAndOpacity(FSlateColor(C.accent))
                    else floatItem.text:SetColorAndOpacity(C.accent) end
                    if floatItem.text.Font then local f = floatItem.text.Font f.Size = 30 floatItem.text.Font = f end
                    floatItem.text:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
                    local slot = canvas:AddChildToCanvas(floatItem.text)
                    if slot then
                        slot:SetAutoSize(true)
                        slot:SetAlignment(FVector2D(0.5, 0.5))
                        slot:SetPosition(FVector2D(fX + fW * 0.5, fY + fH * 0.5))
                        slot:SetZOrder(12001)
                    end
                end
            end)
            pcall(function()
                floatItem.btn = CGame:NewObjectFromPath("/Script/UMG.Button", canvas)
                if floatItem.btn and IsValid(floatItem.btn) then
                    pcall(function() floatItem.btn:SetColorAndOpacity(C.transparent) end)
                    pcall(function() floatItem.btn:SetBackgroundColor(C.transparent) end)
                    pcall(function() floatItem.btn:SetWidgetVisibility(UEnums.ESlateVisibility.Visible) end)
                    local slot = canvas:AddChildToCanvas(floatItem.btn)
                    if slot then
                        slot:SetAutoSize(false)
                        slot:SetPosition(FVector2D(fX, fY))
                        slot:SetSize(FVector2D(fW, fH))
                        slot:SetZOrder(12002)
                    end
                    pcall(function()
                        if floatItem.btn.OnClicked then
                            floatItem.btn.OnClicked:Add(function()
                                pcall(function()
                                    if not isMenuOpen or not bgPanel or not IsValid(bgPanel) then
                                        BuildMenu()
                                        isMenuOpen = true
                                    else
                                        bgPanel:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed)
                                        isMenuOpen = false
                                    end
                                end)
                            end)
                        end
                    end)
                end
            end)
        end)
    end

-- ✅ PERSISTENT FLOAT HEALER + CANVAS/MENU RE-BINDER (Har match exit & re-entry par X button wapas layega)
local function ResetMatchUIState(reason)
    pcall(function()
        if bgPanel and IsValid(bgPanel) then
            pcall(function() bgPanel:RemoveFromParent() end)
        end
    end)
    pcall(function()
        if floatItem then
            if floatItem.btn and IsValid(floatItem.btn) then
                pcall(function() floatItem.btn:RemoveFromParent() end)
            end
            if floatItem.text and IsValid(floatItem.text) then
                pcall(function() floatItem.text:RemoveFromParent() end)
            end
        end
    end)
    parentCanvas = nil
    bgPanel = nil
    floatItem = nil
    isMenuOpen = false
    if reason then
        Log("[X-MENU] Reset UI state: " .. tostring(reason))
    end
end

local function EnsureFloatButton()
    pcall(function()
        local pc = nil
        pcall(function()
            pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
        end)
        if not (pc and IsValid(pc)) then
            pcall(function()
                local GD = require("GameLua.GameCore.Data.GameplayData")
                if GD and GD.GetPlayerController then
                    pc = GD.GetPlayerController()
                end
            end)
        end
        if not (pc and IsValid(pc)) then return end

        local canvas = GetCanvas()
        if not (canvas and IsValid(canvas)) then
            parentCanvas = nil
            canvas = GetCanvas()
        end
        if not (canvas and IsValid(canvas)) then return end

        local needRecreate = false
        if not floatItem then
            needRecreate = true
        elseif not floatItem.btn or not IsValid(floatItem.btn) then
            needRecreate = true
        elseif not floatItem.text or not IsValid(floatItem.text) then
            needRecreate = true
        elseif floatItem.btn.GetParent then
            local okP, pr = pcall(function() return floatItem.btn:GetParent() end)
            if okP and pr and pr ~= canvas and IsValid(pr) then
                needRecreate = true
            end
        end

        if needRecreate then
            floatItem = nil
            CreateFloat()
        end

        if isMenuOpen and (not bgPanel or not IsValid(bgPanel)) then
            BuildMenu()
        end
    end)
end

_G._EnsureXFloatButton = EnsureFloatButton
_G._ResetMatchUIState = ResetMatchUIState

-- Immediate attempt on module load
pcall(EnsureFloatButton)

-- Re-bind ticker on every load (in case previous match timer belonged to old destroyed world/ticker)
do
    local function StartFloatHealerLoop()
        pcall(EnsureFloatButton)
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function()
                    pcall(EnsureFloatButton)
                end, -1, 0.75)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then
                    t.AddTimerOnce(0.75, StartFloatHealerLoop)
                end
            end)
        end
    end
    StartFloatHealerLoop()

    -- Also attach a PC game timer so even if common.time_ticker resets across match loads, X button still recovers
    pcall(function()
        local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
        if pc and IsValid(pc) and pc.AddGameTimer then
            pc:AddGameTimer(0.75, true, function()
                pcall(EnsureFloatButton)
            end)
        end
    end)
end

-- ============================================================
-- REAL SPEED HACK (FAST + STRAIGHT - NO SLIDE)
-- ============================================================
local SPEED_TARGETS = {
    ['EnergyPhase3'] = true, ['EnergyPhase4'] = true, ['SetWalkSpeedForNearDeath'] = true,
    ['MoveBack_Stand'] = true, ['MoveRight_Stand'] = true, ['Crouch'] = true,
    ['MoveBack_Crouch'] = true, ['MoveRight_Crouch'] = true, ['Prone'] = true,
    ['MoveBack_Prone'] = true, ['MoveRight_Prone'] = true, ['Sprint'] = true,
    ['CrouchSprint'] = true, ['Crawl'] = true, ['MoveRight_Prone_Shoulder'] = true,
    ['MoveForward_Prone_Shoulder'] = true, ['MoveBack_Prone_Shoulder'] = true,
    ['MoveRight_Stand_CarryBack'] = true, ['MoveForward_Stand_CarryBack'] = true,
    ['MoveBack_Stand_CarryBack'] = true,
}

-- 🔥 YAHAN SPEED BADHAO (15.0 matlab 15 guna tez) 🔥
local SPEED_MULTIPLIER = 40.0  
local SPEED_VAL = 9999.0       -- AttrModify ke liye (165 se badha kar 1000 kiya hai)

local _spd = { char=nil, comp=nil, list=nil, saved={}, origMove={} }

local function GetSpeedChar()
    local ch = nil
    pcall(function()
        local pc = slua_GameFrontendHUD:GetPlayerController()
        if pc and IsValid(pc) then ch = pc:GetPlayerCharacterSafety() end
    end)
    return ch
end

local function IsSafeSpeed(ch)
    local safe = true
    pcall(function()
        if ch.CurrentVehicle and IsValid(ch.CurrentVehicle) then safe = false end
        if ch.bIsInParachute or ch.bIsInAircraft then safe = false end
    end)
    return safe
end

local function ApplySpeedHack()
    local ch = GetSpeedChar()
    if not ch or not IsSafeSpeed(ch) then return end

    if ch ~= _spd.char then
        _spd.char = ch
        _spd.comp = nil
        _spd.list = nil
        _spd.saved = {}
        _spd.origMove = {}
    end

    -- 1. ASLI SPEED (Engine Hack - FAST & STRAIGHT)
    pcall(function()
        local cm = ch.STCharacterMovement or ch.CharacterMovement
        if cm and IsValid(cm) then
            if not _spd.origMove.SpeedRate then
                _spd.origMove.SpeedRate = tonumber(cm.SpeedRate) or 1.0
                _spd.origMove.MaxWalkSpeed = tonumber(cm.MaxWalkSpeed) or 600.0
                _spd.origMove.DefaultMaxWalkSpeed = tonumber(cm.DefaultMaxWalkSpeed) or 600.0
                _spd.origMove.Sprint = tonumber(ch.MaxSprintSpeed) or 600.0
                _spd.origMove.Accel = tonumber(cm.MaxAcceleration) or 2048.0
            end
            
            -- 🔥 POORI SPEED YAHAN SE AAYEGI 🔥
            cm.SpeedRate = _spd.origMove.SpeedRate * SPEED_MULTIPLIER
            cm.MaxWalkSpeed = _spd.origMove.MaxWalkSpeed * SPEED_MULTIPLIER
            cm.DefaultMaxWalkSpeed = _spd.origMove.DefaultMaxWalkSpeed * SPEED_MULTIPLIER
            
            if ch.MaxSprintSpeed then
                ch.MaxSprintSpeed = _spd.origMove.Sprint * SPEED_MULTIPLIER
            end
            
            -- Instant start (Joystick dabate hi zhatka lagega, slide nahi hoga)
            cm.MaxAcceleration = _spd.origMove.Accel * 10
        end
    end)

    -- 2. ATTR MODIFY HACK (Jo screenshot mein tha)
    if not _spd.comp or not IsValid(_spd.comp) then
        pcall(function()
            local AttrClass = import("AttrModifyComponent")
            if AttrClass then _spd.comp = ch:GetComponentByClass(AttrClass) end
        end)
        if not _spd.comp or not IsValid(_spd.comp) then
            pcall(function() _spd.comp = ch.AttrModifyComponent end)
        end
    end

    if _spd.comp and IsValid(_spd.comp) then
        if not _spd.list or not IsValid(_spd.list) then
            pcall(function() _spd.list = _spd.comp.ConfigAttrModifyList end)
        end
        
        if _spd.list and IsValid(_spd.list) then
            local count = 0
            pcall(function() count = _spd.list:Num() end)

            for i = 0, count - 1 do
                local item = nil
                pcall(function() item = _spd.list:Get(i) end)
                if item and IsValid(item) then
                    local itemName = nil
                    pcall(function() itemName = tostring(item.AttrModifyItemName) end)
                    
                    if itemName and SPEED_TARGETS[itemName] then
                        if not _spd.saved[itemName] then
                            _spd.saved[itemName] = {
                                val = tonumber(item.ModifierValue) or 0,
                                en = item.IsEnable
                            }
                        end
                        
                        pcall(function()
                            local attrName = tostring(item.AttrName)
                            -- SpeedScale items ko 1.0 rakho warna character atkega
                            if attrName == "SpeedScale" or attrName == "EnergySpeedScale" then
                                item.ModifierValue = 1.0 
                            else
                                item.ModifierValue = SPEED_VAL 
                            end
                            item.IsEnable = true
                            _spd.list:Set(i, item)
                        end)
                    end
                end
            end
        end
    end
end

local function RestoreSpeedHack()
    local ch = _spd.char
    if not ch or not IsValid(ch) then return end
    
    pcall(function()
        local cm = ch.STCharacterMovement or ch.CharacterMovement
        if cm and IsValid(cm) then
            if _spd.origMove.SpeedRate then
                cm.SpeedRate = _spd.origMove.SpeedRate
                cm.MaxWalkSpeed = _spd.origMove.MaxWalkSpeed
                cm.DefaultMaxWalkSpeed = _spd.origMove.DefaultMaxWalkSpeed
                if ch.MaxSprintSpeed then
                    ch.MaxSprintSpeed = _spd.origMove.Sprint
                end
                cm.MaxAcceleration = _spd.origMove.Accel
            end
        end
    end)

    if _spd.list and IsValid(_spd.list) then
        local count = 0
        pcall(function() count = _spd.list:Num() end)
        
        for i = 0, count - 1 do
            local item = nil
            pcall(function() item = _spd.list:Get(i) end)
            if item and IsValid(item) then
                local itemName = nil
                pcall(function() itemName = tostring(item.AttrModifyItemName) end)
                
                if itemName and _spd.saved[itemName] then
                    pcall(function()
                        item.ModifierValue = _spd.saved[itemName].val
                        item.IsEnable = _spd.saved[itemName].en
                        _spd.list:Set(i, item)
                    end)
                    _spd.saved[itemName] = nil
                end
            end
        end
    end
    
    _spd.comp = nil
    _spd.list = nil
    _spd.saved = {}
    _spd.origMove = {}
end

-- Magic Bullet module load (button: _G.LexusConfig.MagicBullet)
pcall(function()
    require("magic_bullet_completed")
end)

-- Speed Hack Timer
pcall(function()
    local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
    if pc and IsValid(pc) then
        pc:AddGameTimer(0.05, true, function()
            pcall(function()
                if _G.LexusConfig.CharacterSpeed then
                    ApplySpeedHack()
                else
                    RestoreSpeedHack()
                end
            end)
        end)
    end
end)

-------okokokokokokokokokok


-- ============================================================
-- WALLHACK — Toggle: ESP Tab → "Wall Hack"
-- STANDALONE: Only depends on _G.LexusConfig.WallHack
-- ============================================================
do
    local LinearColor_W = import("LinearColor")

    local WH_CONSOLE_READY = false
    local WH_PROCESSED = {}
    local WH_TICK = 0
    local WH_AVATAR_SLOTS = {0, 1, 2, 3, 4, 5, 6, 7}
    local WH_APPLIED = {}

    local WH_COLORS = {
        vis  = LinearColor_W(255, 0, 0, 100),
        occ  = LinearColor_W(255, 255, 255, 100),
        bVis = LinearColor_W(0, 255, 0, 100),
        bOcc = LinearColor_W(0, 0, 0, 100),
    }

    -- ============================================================
    -- CONSOLE SETUP (once per match)
    -- ============================================================
    local function WH_SetupConsole()
        if WH_CONSOLE_READY then return end
        pcall(function()
            local ks = import("KismetSystemLibrary")
            local world = slua.getWorld()
            if not ks or not world then return end
            ks.ExecuteConsoleCommand(world, "r.EnableDrawDyeingColor 1")
            ks.ExecuteConsoleCommand(world, "r.CustomDepth 3")
            ks.ExecuteConsoleCommand(world, "r.IdeaOutline.Enable 1")
            ks.ExecuteConsoleCommand(world, "r.Highlight.Enable 1")
            WH_CONSOLE_READY = true
        end)
    end

    -- ============================================================
    -- APPLY WALLHACK TO MESH
    -- ============================================================
    local function WH_ApplyToMesh(mesh, visColor, occColor)
        if not mesh or not slua.isValid(mesh) then return end
        pcall(function()
            mesh:SetDrawDyeing(true)
            mesh:SetDrawDyeingMode(1)
            mesh:SetVisibleDyeingColor(visColor)
            mesh:SetOccludedDyeingColor(occColor)
            mesh:SetDyeingColorFadeDistance(99999.0)
            mesh:SetDyeingColorMinMaxDistance(0.0, 99999.0)
            mesh:SetDrawHighlight(true)
            mesh:OverrideHighlightColor(visColor)
            mesh:SetHighlightCanBeOccluded(false)
            mesh:SetDrawIdeaOutline(true)
            mesh:SetIdeaOutlineNew(true)
            mesh:SetIdeaOutlineOcclusionHighlight(true)
            mesh:OverrideIdeaOutlineColor(visColor)
            mesh:SetIdeaOutlineOcclusionColor(occColor)
            mesh:OverrideIdeaOutlineThickness(20.0)
            mesh:SetIdeaOverrideOutlineAndOcclusion(true)
            mesh:SetRenderCustomDepth(true)
            mesh:SetCustomDepthStencilValue(255)
        end)
    end

    -- ============================================================
    -- RESTORE WALLHACK FROM MESH
    -- ============================================================
    local function WH_RestoreMesh(mesh)
        if not mesh or not slua.isValid(mesh) then return end
        pcall(function()
            mesh:SetDrawDyeing(false)
            mesh:SetDrawHighlight(false)
            mesh:SetDrawIdeaOutline(false)
            mesh:SetRenderCustomDepth(false)
        end)
    end

    -- ============================================================
    -- RESTORE ALL APPLIED MESHES
    -- ============================================================
    local function WH_RestoreAll()
        for _, mesh in pairs(WH_APPLIED) do
            if mesh and slua.isValid(mesh) then
                WH_RestoreMesh(mesh)
            end
        end
        WH_APPLIED = {}
        WH_PROCESSED = {}
        WH_CONSOLE_READY = false
    end

    -- ============================================================
    -- MAIN TICK — ONLY WallHack toggle
    -- ============================================================
    local function WH_Tick()
        -- 🔥 ONLY ONE CONDITION: WallHack button
        if not _G.LexusConfig or not _G.LexusConfig.WallHack then
            if next(WH_APPLIED) then
                WH_RestoreAll()
            end
            return
        end

        pcall(function()
            local lp = GameplayData.GetPlayerCharacter()
            if not slua.isValid(lp) then return end

            WH_SetupConsole()

            WH_TICK = WH_TICK + 1
            if WH_TICK % 6 == 0 then WH_PROCESSED = {} end

            local myTeam = lp.TeamID or 0
            local allPawns = Game:GetAllPlayerPawns() or {}
            local cnt = 0

            for _, pawn in pairs(allPawns) do
                if cnt >= 20 then break end
                if slua.isValid(pawn) and pawn ~= lp then
                    local skip = pawn.PlayerKey and WH_PROCESSED[pawn.PlayerKey]
                    if not skip then
                        local alive = (pawn.Health and pawn.Health > 0)
                        if alive and pawn.TeamID and pawn.TeamID ~= myTeam then
                            local isAI = pcall(Game.IsAI, pawn) and true or false
                            local vis = isAI and WH_COLORS.bVis or WH_COLORS.vis
                            local occ = isAI and WH_COLORS.bOcc or WH_COLORS.occ

                            pcall(function()
                                -- Main Mesh
                                if slua.isValid(pawn.Mesh) then
                                    WH_ApplyToMesh(pawn.Mesh, vis, occ)
                                    WH_APPLIED[tostring(pawn.Mesh)] = pawn.Mesh
                                end

                                -- Avatar slots
                                local ac = pawn.CharacterAvatarComp2_BP
                                    or (pawn.getAvatarComponent2 and pawn:getAvatarComponent2())
                                if ac and ac.GetMeshCompBySlot then
                                    for _, slot in ipairs(WH_AVATAR_SLOTS) do
                                        local m = ac:GetMeshCompBySlot(slot)
                                        if slua.isValid(m) then
                                            WH_ApplyToMesh(m, vis, occ)
                                            WH_APPLIED[tostring(m)] = m
                                        end
                                    end
                                end

                                -- Skeletal components
                                pcall(function()
                                    local SMC = import("SkeletalMeshComponent")
                                    if SMC then
                                        local comps = pawn:GetComponentsByClass(SMC)
                                        if comps then
                                            for i = 0, comps:Num() - 1 do
                                                local c = comps:Get(i)
                                                if slua.isValid(c) and c ~= pawn.Mesh then
                                                    WH_ApplyToMesh(c, vis, occ)
                                                    WH_APPLIED[tostring(c)] = c
                                                end
                                            end
                                        end
                                    end
                                end)

                                -- Static components
                                pcall(function()
                                    local STC = import("StaticMeshComponent")
                                    if STC then
                                        local comps = pawn:GetComponentsByClass(STC)
                                        if comps then
                                            for i = 0, comps:Num() - 1 do
                                                local c = comps:Get(i)
                                                if slua.isValid(c) then
                                                    WH_ApplyToMesh(c, vis, occ)
                                                    WH_APPLIED[tostring(c)] = c
                                                end
                                            end
                                        end
                                    end
                                end)

                                -- Weapon mesh
                                local weapon = pawn:GetCurrentWeapon()
                                if slua.isValid(weapon) and slua.isValid(weapon.Mesh) then
                                    WH_ApplyToMesh(weapon.Mesh, vis, occ)
                                    WH_APPLIED[tostring(weapon.Mesh)] = weapon.Mesh
                                end
                            end)

                            if pawn.PlayerKey then
                                WH_PROCESSED[pawn.PlayerKey] = true
                            end
                            cnt = cnt + 1
                        end
                    end
                end
            end
        end)
    end

    -- ============================================================
    -- TICKER (0.3s — smooth, low CPU)
    -- ============================================================
    local function StartWHTicker()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(WH_Tick) end, -1, 0.3)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, StartWHTicker) end
            end)
        end
    end
    StartWHTicker()

    -- Export cleanup
    _G._WallHackCleanup = WH_RestoreAll
    _G._WallHackTick = WH_Tick
end
-- ============================================================
-- END WALLHACK
-- ============================================================

-- ============================================================
-- GLOW CHARACTERS + GUNS — 100% CYAN FIX 💥
-- Format: LinearColor(0, 255, 255, 100) — same as original RED format
-- Toggle: ESP Tab → "Glow Characters"
-- ============================================================
do
    local FLinearColor_GC = import("LinearColor")

    local _gc = {
        ready = false,
        processed = {},
        lastLog = 0,
        tickCount = 0,
    }

    -- ⭐ CYAN — exact same format as original RED (0-255, alpha 100)
    local CYAN = FLinearColor_GC(0, 255, 255, 100)
    local TRANSPARENT = FLinearColor_GC(0, 0, 0, 0)

    -- ⭐ THICKNESS
    local OUTLINE_THICKNESS = 50.0
    local GUN_THICKNESS = 35.0
    local REFRESH_EVERY = 6

    local function Lg(msg)
        local now = os.clock()
        if (now - _gc.lastLog) > 3 then
            _gc.lastLog = now
            Log("[GC] " .. tostring(msg))
        end
    end

    local function IsAlive_GC(pawn)
        if not slua.isValid(pawn) then return false end
        local hp = pawn.Health
        if hp and hp > 0 then return true end
        local status = pawn.HealthStatus
        if status then
            local ok, alive = pcall(SecurityCommonUtils.IsHealthStatusAlive, status)
            if ok then return alive end
        end
        return false
    end

    local function EnableGlowConsole()
        if _gc.ready then return end
        pcall(function()
            local KSL = import("KismetSystemLibrary")
            local world = slua.getWorld()
            if not KSL or not world then return end
            KSL.ExecuteConsoleCommand(world, "r.EnableDrawDyeingColor 1")
            KSL.ExecuteConsoleCommand(world, "r.CustomDepth 3")
            KSL.ExecuteConsoleCommand(world, "r.IdeaOutline.Enable 1")
            KSL.ExecuteConsoleCommand(world, "r.Highlight.Enable 1")
            KSL.ExecuteConsoleCommand(world, "r.BloomQuality 5")
            KSL.ExecuteConsoleCommand(world, "r.DefaultFeature.Bloom 1")
            KSL.ExecuteConsoleCommand(world, "r.Bloom.Intensity 2.0")
            _gc.ready = true
            Lg("Console enabled")
        end)
    end

    -- ============================================================
    -- ⭐ APPLY CYAN OUTLINE (EXACT FORMAT AS ORIGINAL RED)
    -- ============================================================
    local function ApplyOutlineToMesh(mesh, thickness)
        if not mesh or not slua.isValid(mesh) then return end
        pcall(function()
            -- ⭐ STEP 1: DYEING OFF (no body fill)
            mesh:SetDrawDyeing(false)
            mesh:SetDrawDyeingMode(0)

            -- ⭐ STEP 2: HIGHLIGHT OFF + transparent (no yellow)
            mesh:SetDrawHighlight(false)
            mesh:SetHighlightCanBeOccluded(false)
            pcall(function() mesh:OverrideHighlightColor(TRANSPARENT) end)

            -- ⭐ STEP 3: DYEING COLORS to CYAN (backup in case dyeing re-enabled)
            mesh:SetVisibleDyeingColor(CYAN)
            mesh:SetOccludedDyeingColor(CYAN)

            -- ⭐ STEP 4: OUTLINE with CYAN (exact same API as original)
            mesh:SetDrawIdeaOutline(true)
            mesh:SetIdeaOutlineNew(true)
            mesh:SetIdeaOutlineOcclusionHighlight(true)
            mesh:OverrideIdeaOutlineColor(CYAN)
            mesh:SetIdeaOutlineOcclusionColor(CYAN)
            mesh:OverrideIdeaOutlineThickness(thickness or OUTLINE_THICKNESS)
            mesh:SetIdeaOverrideOutlineAndOcclusion(true)

            -- ⭐ STEP 5: Custom depth
            mesh:SetRenderCustomDepth(true)
            mesh:SetCustomDepthStencilValue(255)
        end)
    end

    local function DisableOutlineFromMesh(mesh)
        if not mesh or not slua.isValid(mesh) then return end
        pcall(function()
            if mesh.SetDrawDyeing then mesh:SetDrawDyeing(false) end
            if mesh.SetDrawDyeingMode then mesh:SetDrawDyeingMode(0) end
            if mesh.SetDrawHighlight then mesh:SetDrawHighlight(false) end
            if mesh.SetDrawIdeaOutline then mesh:SetDrawIdeaOutline(false) end
            if mesh.SetIdeaOutlineNew then mesh:SetIdeaOutlineNew(false) end
            if mesh.SetIdeaOutlineOcclusionHighlight then mesh:SetIdeaOutlineOcclusionHighlight(false) end
            if mesh.SetIdeaOverrideOutlineAndOcclusion then mesh:SetIdeaOverrideOutlineAndOcclusion(false) end
            if mesh.SetRenderCustomDepth then mesh:SetRenderCustomDepth(false) end
        end)
    end

    local function DisableGlowAll()
        pcall(function()
            local KSL = import("KismetSystemLibrary")
            local world = slua.getWorld()
            if KSL and world then
                KSL.ExecuteConsoleCommand(world, "r.EnableDrawDyeingColor 0")
                KSL.ExecuteConsoleCommand(world, "r.IdeaOutline.Enable 0")
                KSL.ExecuteConsoleCommand(world, "r.Highlight.Enable 0")
            end

            for key, mesh in pairs(_gc.processed) do
                if mesh and slua.isValid(mesh) then
                    DisableOutlineFromMesh(mesh)
                end
            end

            _gc.processed = {}
            _gc.ready = false
            Lg("Restored")
        end)
    end

    -- ============================================================
    -- GET ALL WEAPON MESHES
    -- ============================================================
    local function GetWeaponMeshes(pawn)
        local meshes = {}
        if not slua.isValid(pawn) then return meshes end

        pcall(function()
            if pawn.GetCurrentWeapon then
                local w = pawn:GetCurrentWeapon()
                if w and slua.isValid(w) and w.Mesh and slua.isValid(w.Mesh) then
                    table.insert(meshes, w.Mesh)
                end
            end
        end)

        pcall(function()
            local wm = pawn.WeaponManagerComponent
            if wm and slua.isValid(wm) and wm.CurrentWeaponReplicated then
                local w = wm.CurrentWeaponReplicated
                if w and slua.isValid(w) and w.Mesh and slua.isValid(w.Mesh) then
                    table.insert(meshes, w.Mesh)
                end
            end
        end)

        pcall(function()
            local SMC = import("SkeletalMeshComponent")
            if SMC and pawn.GetComponentsByClass then
                local comps = pawn:GetComponentsByClass(SMC)
                if comps then
                    local n = type(comps.Num) == "function" and comps:Num() or 0
                    for i = 0, n - 1 do
                        local c = comps:Get(i)
                        if c and slua.isValid(c) then
                            local cName = tostring(c):lower()
                            if cName:find("weapon") or cName:find("gun") or cName:find("rifle") or cName:find("pistol") then
                                table.insert(meshes, c)
                            end
                        end
                    end
                end
            end
        end)

        pcall(function()
            local STC = import("StaticMeshComponent")
            if STC and pawn.GetComponentsByClass then
                local comps = pawn:GetComponentsByClass(STC)
                if comps then
                    local n = type(comps.Num) == "function" and comps:Num() or 0
                    for i = 0, n - 1 do
                        local c = comps:Get(i)
                        if c and slua.isValid(c) then
                            local cName = tostring(c):lower()
                            if cName:find("weapon") or cName:find("gun") or cName:find("rifle") or cName:find("pistol") or cName:find("melee") then
                                table.insert(meshes, c)
                            end
                        end
                    end
                end
            end
        end)

        return meshes
    end

    local function ProcessPawnOutline(pawn)
        if not slua.isValid(pawn) then return false end

        if pawn.Mesh and slua.isValid(pawn.Mesh) then
            ApplyOutlineToMesh(pawn.Mesh, OUTLINE_THICKNESS)
            _gc.processed[tostring(pawn.Mesh)] = pawn.Mesh
        end

        local avatarComp = pawn.CharacterAvatarComp2_BP
            or (pawn.getAvatarComponent2 and pawn:getAvatarComponent2())
        if avatarComp and slua.isValid(avatarComp) and avatarComp.GetMeshCompBySlot then
            for _, slot in ipairs({0, 1, 2, 3, 4, 5, 6, 7}) do
                local meshComp = avatarComp:GetMeshCompBySlot(slot)
                if meshComp and slua.isValid(meshComp) then
                    ApplyOutlineToMesh(meshComp, OUTLINE_THICKNESS)
                    _gc.processed[tostring(meshComp)] = meshComp
                end
            end
        end

        local weaponMeshes = GetWeaponMeshes(pawn)
        for _, wMesh in ipairs(weaponMeshes) do
            if wMesh and slua.isValid(wMesh) then
                ApplyOutlineToMesh(wMesh, GUN_THICKNESS)
                _gc.processed[tostring(wMesh)] = wMesh
            end
        end

        return true
    end

    local function GlowCharsTick()
        local cfg = _G.LexusConfig
        if not cfg then return end

        if not cfg.GlowChars then
            if _gc.ready then
                DisableGlowAll()
            end
            return
        end

        EnableGlowConsole()

        local lp = GameplayData.GetPlayerCharacter()
        if not slua.isValid(lp) then return end

        local allPawns = Game:GetAllPlayerPawns() or {}

        for _, pawn in pairs(allPawns) do
            if slua.isValid(pawn) then
                local isSelf = (pawn == lp)
                local alive = isSelf or IsAlive_GC(pawn)
                if alive then
                    local pawnKey = pawn.PlayerKey and ("P_" .. tostring(pawn.PlayerKey)) or tostring(pawn)
                    local skip = _gc.processed[pawnKey]
                    if not skip then
                        ProcessPawnOutline(pawn)
                        _gc.processed[pawnKey] = true
                    end
                end
            end
        end

        _gc.tickCount = _gc.tickCount + 1
        if _gc.tickCount % REFRESH_EVERY == 0 then
            _gc.processed = {}
        end
    end

    local function StartGlowCharsTicker()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(GlowCharsTick) end, -1, 0.15)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, StartGlowCharsTicker) end
            end)
        end
    end
    StartGlowCharsTicker()

    _G._GlowCharsCleanup = DisableGlowAll
    _G._GlowCharsTick = GlowCharsTick
    Log("[GLOW CHARACTERS] Loaded — CYAN outline (fixed)")
end
-- ============================================================
-- END GLOW CHARACTERS
-- ============================================================


-- ============================================================
-- HIT EFFECT — 100% Complete Standalone
-- Permission : _G.LexusConfig.HitEffect
-- Target     : Default_BP_BattleRoyaleHUD_C → HitPerfome
-- ============================================================

do
    local FLinearColor_HE = import("LinearColor")

    -- ⭐ FIXED NUMERIC VALUES
    local VALS = {
        SpredMax            = 9,
        AddSpreadScale      = 100,
        SpreadDecreaseSpeed = 150,
        DefaultOffset       = 100,
        DefaultAlpha        = 100,
        AlphaDecreaseSpeed  = 100,
    }

    -- ⭐ FIXED ICON VALUES (all 4 icons)
    local ICON_UV = { U = 0.5, V = 0.5, UL = 50, VL = 50 }

    -- ⭐ FIXED COLORS
    local BODY_COLOR = FLinearColor_HE(1.0, 0.0, 0.0, 1.0)  -- RED
    local HEAD_COLOR = FLinearColor_HE(0.0, 0.0, 0.0, 1.0)  -- BLACK

    -- ⭐ STATE
    local _he = {
        widgets = {},
        applied = false,
        lastLog = 0,
    }

    local function Lg(msg)
        local now = os.clock()
        if (now - _he.lastLog) > 3 then
            _he.lastLog = now
            print("[HE] " .. tostring(msg))
        end
    end

    -- ============================================================
    -- FIND ALL HitPerfome WIDGETS
    -- ============================================================
    local function FindAllHitPerfomeWidgets()
        local list = {}
        local seen = {}

        local function add(w)
            if w and slua.isValid(w) then
                local key = tostring(w)
                if not seen[key] then
                    seen[key] = true
                    list[#list + 1] = w
                end
            end
        end

        -- Strategy 1: direct property paths
        pcall(function()
            local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
            if not (pc and slua.isValid(pc)) then return end
            local paths = {
                function() return pc.MyHUD and pc.MyHUD.HitPerfome end,
                function() return pc.MyHUD and pc.MyHUD.HitPerform end,
                function() return pc.MyHUD and pc.MyHUD.HitPerfome_1 end,
                function() return pc.MyHUD and pc.MyHUD.HitPerform_1 end,
                function() return pc.MyHUD and pc.MyHUD.BattleRoyaleHUD and pc.MyHUD.BattleRoyaleHUD.HitPerfome end,
                function() return pc.BattleRoyaleHUD and pc.BattleRoyaleHUD.HitPerfome end,
                function() return pc.BattleRoyaleHUD and pc.BattleRoyaleHUD.HitPerfome_1 end,
                function() return pc.MyHUD and pc.MyHUD.HitPerfomeWidget end,
                function() return pc.MyHUD and pc.MyHUD.HitPerformWidget end,
            }
            for _, fn in ipairs(paths) do
                local ok, w = pcall(fn)
                if ok then add(w) end
            end
        end)

        -- Strategy 2: UserWidget class scan
        if #list == 0 then
            pcall(function()
                local UObject    = import("Object")
                local UserWidget = import("UserWidget")
                if not (UserWidget and UObject and UObject.GetObjectsOfClass) then return end
                local objs = UObject.GetObjectsOfClass(UserWidget)
                if not objs then return end
                local n = (type(objs.Num) == "function") and objs:Num() or 0
                for i = 0, n - 1 do
                    local w = objs:Get(i)
                    if slua.isValid(w) then
                        local hasProp = false
                        pcall(function()
                            if w.SpredMax ~= nil or w.SpreadMax ~= nil then
                                hasProp = true
                            end
                        end)
                        if hasProp then add(w) end
                    end
                end
            end)
        end

        -- Strategy 3: BP HUD class scan
        if #list == 0 then
            pcall(function()
                local UObject = import("Object")
                if not UObject or not UObject.GetObjectsOfClass then return end
                local classNames = {
                    "BP_BattleRoyaleHUD_C",
                    "Default_BP_BattleRoyaleHUD_C",
                    "BattleRoyaleHUD_C",
                }
                for _, cls in ipairs(classNames) do
                    local C = nil
                    pcall(function() C = import(cls) end)
                    if C then
                        local objs = UObject.GetObjectsOfClass(C)
                        if objs then
                            local n = (type(objs.Num) == "function") and objs:Num() or 0
                            for i = 0, n - 1 do
                                local h = objs:Get(i)
                                if slua.isValid(h) then
                                    pcall(function()
                                        if h.HitPerfome and slua.isValid(h.HitPerfome) then
                                            add(h.HitPerfome)
                                        end
                                    end)
                                end
                            end
                        end
                    end
                end
            end)
        end

        return list
    end

    -- ============================================================
    -- SET COLOR (covers all variants incl. "(1)" duplicate)
    -- ============================================================
    local function SetColorProp(widget, propName, color)
        -- 1) Direct scalar assignment
        pcall(function() widget[propName] = color end)

        -- 2) Setter method (SetHitBodyDrawColor etc.)
        pcall(function()
            local setter = widget["Set" .. propName]
            if setter then setter(widget, color) end
        end)

        -- 3) Array index 0 and 1
        pcall(function()
            local arr = widget[propName]
            if arr then
                pcall(function() arr[0] = color end)
                pcall(function() arr[1] = color end)
                pcall(function() arr:Set(0, color) end)
                pcall(function() arr:Set(1, color) end)
            end
        end)

        -- 4) Duplicate "(1)" property
        pcall(function() widget[propName .. "_1"] = color end)
        pcall(function()
            local setter = widget["Set" .. propName .. "_1"]
            if setter then setter(widget, color) end
        end)
    end

    -- ============================================================
    -- SET ICONS (4 icons — array + flat variants)
    -- ============================================================
    local function ApplyIconUV(icon)
        if not icon then return end
        pcall(function() icon.U  = ICON_UV.U  end)
        pcall(function() icon.V  = ICON_UV.V  end)
        pcall(function() icon.UL = ICON_UV.UL end)
        pcall(function() icon.VL = ICON_UV.VL end)
    end

    local function SetIcons(widget)
        -- Array properties
        local arrayNames = { "Icons", "Icon", "HitIcons", "HitIcon", "IconsArray" }
        for _, arrName in ipairs(arrayNames) do
            pcall(function()
                local arr = widget[arrName]
                if not arr then return end
                for i = 0, 3 do
                    local icon = nil
                    pcall(function() icon = arr[i] end)
                    if not icon then
                        pcall(function() icon = arr:Get(i) end)
                    end
                    if icon then ApplyIconUV(icon) end
                end
            end)
        end

        -- Flat properties: Icon, Icon_1, Icon_2, Icon_3
        for i = 0, 3 do
            local name = (i == 0) and "Icon" or ("Icon_" .. i)
            pcall(function()
                local icon = widget[name]
                if icon then ApplyIconUV(icon) end
            end)
        end
    end

    -- ============================================================
    -- CACHE ORIGINALS
    -- ============================================================
    local function CacheOriginals(widget)
        local orig = {}
        pcall(function() orig.SpredMax            = widget.SpredMax            end)
        pcall(function() orig.SpreadMax           = widget.SpreadMax           end)
        pcall(function() orig.AddSpreadScale      = widget.AddSpreadScale      end)
        pcall(function() orig.SpreadDecreaseSpeed = widget.SpreadDecreaseSpeed end)
        pcall(function() orig.DefaultOffset       = widget.DefaultOffset       end)
        pcall(function() orig.DefaultAlpha        = widget.DefaultAlpha        end)
        pcall(function() orig.AlphaDecreaseSpeed  = widget.AlphaDecreaseSpeed  end)

        pcall(function() orig.HitBodyDrawColor    = widget.HitBodyDrawColor    end)
        pcall(function() orig.HitHeadDrawColor    = widget.HitHeadDrawColor    end)
        pcall(function() orig.HitBodyDrawColor_1  = widget.HitBodyDrawColor_1  end)
        pcall(function() orig.HitHeadDrawColor_1  = widget.HitHeadDrawColor_1  end)

        -- Icons array cache
        orig.icons = {}
        pcall(function()
            local arr = widget.Icons or widget.Icon
            if arr then
                for i = 0, 3 do
                    local icon = nil
                    pcall(function() icon = arr[i] end)
                    if not icon then
                        pcall(function() icon = arr:Get(i) end)
                    end
                    if icon then
                        local uv = {}
                        pcall(function() uv.U  = icon.U  end)
                        pcall(function() uv.V  = icon.V  end)
                        pcall(function() uv.UL = icon.UL end)
                        pcall(function() uv.VL = icon.VL end)
                        orig.icons[i] = uv
                    end
                end
            end
        end)

        -- Icons flat property cache
        for i = 0, 3 do
            local name = (i == 0) and "Icon" or ("Icon_" .. i)
            pcall(function()
                local icon = widget[name]
                if icon then
                    local uv = {}
                    pcall(function() uv.U  = icon.U  end)
                    pcall(function() uv.V  = icon.V  end)
                    pcall(function() uv.UL = icon.UL end)
                    pcall(function() uv.VL = icon.VL end)
                    orig[name] = uv
                end
            end)
        end

        return orig
    end

    -- ============================================================
    -- APPLY VALUES TO WIDGET
    -- ============================================================
    local function ApplyToWidget(widget)
        if not (widget and slua.isValid(widget)) then return end

        -- ⭐ Numeric properties
        pcall(function()
            if widget.SpredMax  ~= nil then widget.SpredMax  = VALS.SpredMax  end
            if widget.SpreadMax ~= nil then widget.SpreadMax = VALS.SpredMax  end
        end)
        pcall(function() widget.AddSpreadScale      = VALS.AddSpreadScale      end)
        pcall(function() widget.SpreadDecreaseSpeed = VALS.SpreadDecreaseSpeed end)
        pcall(function() widget.DefaultOffset       = VALS.DefaultOffset       end)
        pcall(function() widget.DefaultAlpha        = VALS.DefaultAlpha        end)
        pcall(function() widget.AlphaDecreaseSpeed  = VALS.AlphaDecreaseSpeed  end)

        -- ⭐ Colors — BODY=RED, HEAD=BLACK (both main + "(1)" duplicate)
        SetColorProp(widget, "HitBodyDrawColor", BODY_COLOR)
        SetColorProp(widget, "HitHeadDrawColor", HEAD_COLOR)

        -- ⭐ 4 Icons UV
        SetIcons(widget)
    end

    -- ============================================================
    -- RESTORE ORIGINAL VALUES
    -- ============================================================
    local function RestoreWidget(widget, orig)
        if not (widget and slua.isValid(widget)) or not orig then return end

        pcall(function()
            if orig.SpredMax  ~= nil then widget.SpredMax  = orig.SpredMax  end
            if orig.SpreadMax ~= nil then widget.SpreadMax = orig.SpreadMax end
        end)
        pcall(function() widget.AddSpreadScale      = orig.AddSpreadScale      end)
        pcall(function() widget.SpreadDecreaseSpeed = orig.SpreadDecreaseSpeed end)
        pcall(function() widget.DefaultOffset       = orig.DefaultOffset       end)
        pcall(function() widget.DefaultAlpha        = orig.DefaultAlpha        end)
        pcall(function() widget.AlphaDecreaseSpeed  = orig.AlphaDecreaseSpeed  end)

        pcall(function() widget.HitBodyDrawColor   = orig.HitBodyDrawColor   end)
        pcall(function() widget.HitHeadDrawColor   = orig.HitHeadDrawColor   end)
        pcall(function() widget.HitBodyDrawColor_1 = orig.HitBodyDrawColor_1 end)
        pcall(function() widget.HitHeadDrawColor_1 = orig.HitHeadDrawColor_1 end)

        -- Icons array restore
        if orig.icons then
            pcall(function()
                local arr = widget.Icons or widget.Icon
                if arr then
                    for i, uv in pairs(orig.icons) do
                        local icon = nil
                        pcall(function() icon = arr[i] end)
                        if not icon then
                            pcall(function() icon = arr:Get(i) end)
                        end
                        if icon then
                            pcall(function() icon.U  = uv.U  end)
                            pcall(function() icon.V  = uv.V  end)
                            pcall(function() icon.UL = uv.UL end)
                            pcall(function() icon.VL = uv.VL end)
                        end
                    end
                end
            end)
        end

        -- Icons flat restore
        for i = 0, 3 do
            local name = (i == 0) and "Icon" or ("Icon_" .. i)
            local uv = orig[name]
            if uv then
                pcall(function()
                    local icon = widget[name]
                    if icon then
                        pcall(function() icon.U  = uv.U  end)
                        pcall(function() icon.V  = uv.V  end)
                        pcall(function() icon.UL = uv.UL end)
                        pcall(function() icon.VL = uv.VL end)
                    end
                end)
            end
        end
    end

    -- ============================================================
    -- APPLY (permission-gated)
    -- ============================================================
    local function Apply()
        local cfg = _G.LexusConfig
        if not cfg or not cfg.HitEffect then return end

        local widgets = FindAllHitPerfomeWidgets()
        if #widgets == 0 then return end

        for _, w in ipairs(widgets) do
            local key = tostring(w)
            local entry = _he.widgets[key]

            if not entry then
                local orig = CacheOriginals(w)
                ApplyToWidget(w)
                _he.widgets[key] = { widget = w, orig = orig }
            elseif entry.widget and slua.isValid(entry.widget) then
                ApplyToWidget(entry.widget)
            else
                local orig = CacheOriginals(w)
                ApplyToWidget(w)
                _he.widgets[key] = { widget = w, orig = orig }
            end
        end

        _he.applied = true
    end

    -- ============================================================
    -- RESTORE ALL
    -- ============================================================
    local function RestoreAll()
        for _, entry in pairs(_he.widgets) do
            if entry.widget and slua.isValid(entry.widget) then
                RestoreWidget(entry.widget, entry.orig)
            end
        end
        _he.widgets = {}
        _he.applied = false
        Lg("Restored")
    end

    -- ============================================================
    -- TICK — permission check
    -- ============================================================
    local function HitEffectTick()
        local cfg = _G.LexusConfig
        if not cfg then return end
        if cfg.HitEffect then
            Apply()
        elseif _he.applied then
            RestoreAll()
        end
    end

    -- ============================================================
    -- START LOOP
    -- ============================================================
    local function Start()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(HitEffectTick) end, -1, 0.05)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, Start) end
            end)
        end
    end
    Start()

    -- ============================================================
    -- EXPORTS
    -- ============================================================
    _G._HitEffectCleanup = RestoreAll
    _G._HitEffectTick    = HitEffectTick

    print("[HIT EFFECT] Loaded — permission: _G.LexusConfig.HitEffect")
end


-- ============================================================
-- FAST LANDING / FAST PARACHUTE (Connected to FastLanding button)
-- ============================================================
do
    local _fp = {
        char      = nil,
        comp      = nil,
        origSpeed = nil,
        applied   = false,
    }

    local FAST_FALL_SPEED = 999999

    local function GetLocalChar()
        local ch = nil
        pcall(function()
            local GameplayData = require("GameLua.GameCore.Data.GameplayData")
            ch = GameplayData.GetPlayerCharacter()
        end)
        return ch
    end

    local function RestoreFastParachute()
        local comp = _fp.comp
        if comp and slua.isValid(comp) and _fp.origSpeed ~= nil then
            pcall(function()
                comp.CurrentFallSpeed = _fp.origSpeed
            end)
        end
        _fp.char      = nil
        _fp.comp      = nil
        _fp.origSpeed = nil
        _fp.applied   = false
    end

    local function ApplyFastParachute()
        -- ✅ Button permission: FastLanding toggle
        if not _G.LexusConfig or not _G.LexusConfig.FastLanding then
            if _fp.applied then RestoreFastParachute() end
            return
        end

        local lp = GetLocalChar()
        if not slua.isValid(lp) then
            if _fp.applied then RestoreFastParachute() end
            return
        end

        local comp = lp.ParachuteComponent
        if not slua.isValid(comp) then
            if _fp.applied then RestoreFastParachute() end
            return
        end

        -- Character change check
        if lp ~= _fp.char then
            if _fp.applied then RestoreFastParachute() end
            _fp.char = lp
        end

        -- Component change check
        if _fp.comp ~= comp then
            _fp.comp = comp
            _fp.origSpeed = nil
        end

        -- Save original speed once
        if _fp.origSpeed == nil then
            pcall(function()
                _fp.origSpeed = tonumber(comp.CurrentFallSpeed) or 0
            end)
        end

        -- Apply fast fall speed
        pcall(function()
            comp.CurrentFallSpeed = FAST_FALL_SPEED
        end)
        _fp.applied = true
    end

    _G.ApplyFastParachute = ApplyFastParachute
    _G._FastLandingCleanup = RestoreFastParachute

    local function StartFastLandingTicker()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function()
                    pcall(ApplyFastParachute)
                end, -1, 0.05)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then
                    t.AddTimerOnce(1.0, StartFastLandingTicker)
                end
            end)
        end
    end
    StartFastLandingTicker()
end
-- ============================================================
-- END FAST LANDING
-- ============================================================



-- ============================================================
-- iPAD VIEW — Toggle: MISC → "iPad View" (FOV 115)
-- ============================================================
do
    local _ip = { char = nil, cam = nil, origFOV = nil, applied = false }
    local IPAD_FOV = 115

    local function GetLocalChar()
        local ch = nil
        pcall(function()
            local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
            if pc and slua.isValid(pc) then ch = pc:GetPlayerCharacterSafety() end
        end)
        return ch
    end

    local function FindTPCam(ch)
        if not (ch and slua.isValid(ch)) then return nil end
        local cam = nil
        pcall(function() cam = ch.ThirdPersonCameraComponent end)
        if not (cam and slua.isValid(cam)) then pcall(function() cam = ch.TPCameraComponent end) end
        if not (cam and slua.isValid(cam)) then pcall(function() cam = ch.CameraComponent end) end
        return cam
    end

    local function Restore()
        local cam = _ip.cam
        if cam and slua.isValid(cam) and _ip.origFOV ~= nil then
            pcall(function() cam.FieldOfView = _ip.origFOV end)
        end
        _ip.char    = nil
        _ip.cam     = nil
        _ip.origFOV = nil
        _ip.applied = false
    end

    local function Apply()
        local ch = GetLocalChar()
        if not (ch and slua.isValid(ch)) then
            if _ip.applied then Restore() end
            return
        end
        if ch ~= _ip.char then
            if _ip.applied then Restore() end
            _ip.char = ch
        end
        local cam = _ip.cam
        if not (cam and slua.isValid(cam)) then
            cam = FindTPCam(ch)
            _ip.cam = cam
        end
        if not (cam and slua.isValid(cam)) then return end
        if _ip.origFOV == nil then
            pcall(function() _ip.origFOV = tonumber(cam.FieldOfView) end)
            if not _ip.origFOV or _ip.origFOV <= 0 then _ip.origFOV = 90 end
        end
        pcall(function() cam.FieldOfView = IPAD_FOV end)
        _ip.applied = true
    end

    local function Tick()
        local cfg = _G.LexusConfig
        if not cfg then return end
        if cfg.IpadView then Apply()
        elseif _ip.applied then Restore() end
    end

    local function Start()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(Tick) end, -1, 0.05)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, Start) end
            end)
        end
    end
    Start()

    _G._IpadViewCleanup = Restore
    Log("[iPAD VIEW] Loaded — toggle: MISC → iPad View")
end
-- ============================================================
-- END iPAD VIEW
-- ============================================================







-- ============================================================
-- FAKE DEVICE ID — integrated from standalone script
-- Auto-runs at module load. No toggle needed.
-- ============================================================
do
    local CFG = {
        model           = "SM-G998B",
        brand           = "samsung",
        manufacturer    = "samsung",
        deviceName      = "beyond2",
        board           = "exynos2100",
        hardware        = "exynos2100",
        bootloader      = "G998BXXU3AUE1",
        fingerprint     = "samsung/beyond2ltexx/beyond2:13/TP1A.220624.014/G998BXXU3AUE1:user/release-keys",
        serial          = "R58N1234567",
        host            = "SWDD5903",
        deviceType      = "Phone",

        osName          = "Android",
        osVersion       = "13",
        androidVersion  = "13",
        kernelVersion   = "Linux version 4.14.116 (build-user@build-host) #1 SMP PREEMPT",

        imei            = "359123456789012",      -- Luhn valid
        meid            = "A0000012345678",
        androidId       = "3f8a2c1d9b4e6f70",      -- 16 hex
        mac             = "8C:F5:A3:12:34:56",     -- unicast global
        wifiMac         = "8C:F5:A3:12:34:57",
        serialNum       = "R58N1234567",
        deviceId        = "359123456789012",
        uniqueId        = "3f8a2c1d9b4e6f70",
        guid            = "a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d",

        ssid            = "HOME-NETWORK",
        bssid           = "C0:25:E9:11:22:33",
        networkType     = "WiFi",
        networkSpeed    = "100",
        ipAddress       = "192.168.1.100",

        screenWidth     = "1440",
        screenHeight    = "3200",
        screenResolution= "1440x3200",
        screenDensity   = "560",
        screenBrightness= "100",
        volumeLevel     = "100",
        ramSize         = "12288",
        storageSize     = "512",
        cpuFrequency    = "2900",
        gpuFrequency    = "800",
        cpuUsage        = 10,
        memoryUsage     = 20,
        temperature     = 25,
        batteryLevel    = "100",
        batteryStatus   = "Charging",
        batteryTemp     = 25,

        countryCode     = "US",
        languageCode    = "en",
        timeZone        = "UTC",
        gpsStatus       = "Enabled",
        gpsLocation     = "37.7749,-122.4194",
        uptime          = 3600,

        isEmulator      = false,
        isRooted        = false,
        isDebugged      = false,
        isDevelopment   = false,
        isShipping      = true,
        isEditor        = false,
    }

    -- Uses z.lua's existing Log() for file logging
    local function FLog(msg) pcall(Log, "[FAKE-DEV] " .. tostring(msg)) end

    -- Global-safe import (works whether import is local or global)
    local function SI(name)
        local ok, mod = pcall(import, name)
        if ok and mod then return mod end
        return _G[name] or package.loaded[name]
    end

    local function hookDeviceID()
        local D = SI("DeviceID")
        if not D then FLog("DeviceID not found"); return end
        D.GetDeviceID           = function() return CFG.deviceId end
        D.GetDeviceId           = function() return CFG.deviceId end
        D.GetUniqueDeviceID     = function() return CFG.uniqueId end
        D.GetUniqueId           = function() return CFG.uniqueId end
        D.GetAndroidID          = function() return CFG.androidId end
        D.GetAndroidId          = function() return CFG.androidId end
        D.GetIMEI               = function() return CFG.imei end
        D.GetImei               = function() return CFG.imei end
        D.GetMEID               = function() return CFG.meid end
        D.GetMeid               = function() return CFG.meid end
        D.GetMACAddress         = function() return CFG.mac end
        D.GetMacAddress         = function() return CFG.mac end
        D.GetDeviceName         = function() return CFG.deviceName end
        D.GetDeviceModel        = function() return CFG.model end
        D.GetDeviceBrand        = function() return CFG.brand end
        D.GetDeviceManufacturer = function() return CFG.manufacturer end
        D.GetDeviceBoard        = function() return CFG.board end
        D.GetDeviceBootloader   = function() return CFG.bootloader end
        D.GetDeviceHardware     = function() return CFG.hardware end
        D.GetDeviceHost         = function() return CFG.host end
        D.GetDeviceFingerprint  = function() return CFG.fingerprint end
        D.GetDeviceSerial       = function() return CFG.serial end
        D.GetSerial             = function() return CFG.serial end
        D.GetSerialNumber       = function() return CFG.serial end
        D.GetGUID               = function() return CFG.guid end
        D.GetGuid               = function() return CFG.guid end
        FLog("DeviceID hooked")
    end

    local function hookSystemInfo()
        local S = SI("SystemInfo")
        if not S then FLog("SystemInfo not found"); return end
        S.GetDeviceModel        = function() return CFG.model end
        S.GetModel              = function() return CFG.model end
        S.GetDeviceBrand        = function() return CFG.brand end
        S.GetBrand              = function() return CFG.brand end
        S.GetManufacturer       = function() return CFG.manufacturer end
        S.GetAndroidVersion     = function() return CFG.androidVersion end
        S.GetOSVersion          = function() return CFG.osVersion end
        S.GetOSName             = function() return CFG.osName end
        S.GetSystemName         = function() return CFG.osName end
        S.GetEMUIVersion        = function() return "" end
        S.GetKernelVersion      = function() return CFG.kernelVersion end
        S.CheckKernelIntegrity  = function() return true end
        S.IsEmulator            = function() return CFG.isEmulator end
        S.IsRooted              = function() return CFG.isRooted end
        S.IsDebugged            = function() return CFG.isDebugged end
        S.IsDevelopment         = function() return CFG.isDevelopment end
        S.IsShipping            = function() return CFG.isShipping end
        S.IsEditor              = function() return CFG.isEditor end
        S.GetDeviceID           = function() return CFG.deviceId end
        S.GetDeviceName         = function() return CFG.deviceName end
        S.GetDeviceType         = function() return CFG.deviceType end
        S.GetScreenResolution   = function() return CFG.screenResolution end
        S.GetScreenWidth        = function() return tonumber(CFG.screenWidth) end
        S.GetScreenHeight       = function() return tonumber(CFG.screenHeight) end
        S.GetScreenDensity      = function() return CFG.screenDensity end
        S.GetScreenBrightness   = function() return CFG.screenBrightness end
        S.GetVolumeLevel        = function() return CFG.volumeLevel end
        S.GetRAMSize            = function() return CFG.ramSize end
        S.GetStorageSize        = function() return CFG.storageSize end
        S.GetCPUFrequency       = function() return CFG.cpuFrequency end
        S.GetGPUFrequency       = function() return CFG.gpuFrequency end
        S.GetCPUUsage           = function() return CFG.cpuUsage end
        S.GetMemoryUsage        = function() return CFG.memoryUsage end
        S.GetTemperature        = function() return CFG.temperature end
        S.GetBatteryLevel       = function() return CFG.batteryLevel end
        S.GetBatteryStatus      = function() return CFG.batteryStatus end
        S.GetBatteryTemperature = function() return CFG.batteryTemp end
        S.GetNetworkType        = function() return CFG.networkType end
        S.GetNetworkSpeed       = function() return CFG.networkSpeed end
        S.GetGPSStatus          = function() return CFG.gpsStatus end
        S.GetGPSLocation        = function() return CFG.gpsLocation end
        S.GetCountryCode        = function() return CFG.countryCode end
        S.GetLanguageCode       = function() return CFG.languageCode end
        S.GetTimeZone           = function() return CFG.timeZone end
        S.GetCurrentTime        = function() return os.time() end
        S.GetUptime             = function() return CFG.uptime end
        FLog("SystemInfo hooked")
    end

    local function hookNetwork()
        local N = SI("Network")
        if not N then FLog("Network not found"); return end
        if type(N.GetIPAddress) ~= "function" then
            N.GetIPAddress = function() return CFG.ipAddress end
        end
        N.GetMACAddress = function() return CFG.mac end
        N.GetMacAddress = function() return CFG.mac end
        N.GetWifiMac    = function() return CFG.wifiMac end
        N.GetSSID       = function() return CFG.ssid end
        N.GetSsid       = function() return CFG.ssid end
        N.GetBSSID      = function() return CFG.bssid end
        N.GetBssid      = function() return CFG.bssid end
        FLog("Network hooked")
    end

    local function hookDeviceInfoAlt()
        local DI = SI("DeviceInfo")
        if not DI then return end
        DI.GetDeviceModel   = function() return CFG.model end
        DI.GetDeviceBrand   = function() return CFG.brand end
        DI.GetAndroidId     = function() return CFG.androidId end
        DI.GetIMEI          = function() return CFG.imei end
        DI.GetMacAddress    = function() return CFG.mac end
        DI.GetSerial        = function() return CFG.serial end
        DI.GetManufacturer  = function() return CFG.manufacturer end
        FLog("DeviceInfo (alt) hooked")
    end

    local function clearCaches()
        pcall(function()
            for _, holder in pairs({ _G, package.loaded }) do
                if type(holder) == "table" then
                    for k in pairs(holder) do
                        if type(k) == "string" then
                            local lk = k:lower()
                            if lk:find("deviceid") or lk:find("imei") or lk:find("androidid") then
                                if type(holder[k]) ~= "function" and type(holder[k]) ~= "table" then
                                    holder[k] = nil
                                end
                            end
                        end
                    end
                end
            end
        end)
    end

    local function ApplyFakeDeviceID()
        FLog("Applying: " .. CFG.model .. " / " .. CFG.osName .. " " .. CFG.osVersion)
        hookDeviceID()
        hookSystemInfo()
        hookNetwork()
        hookDeviceInfoAlt()
        clearCaches()
        FLog("All device hooks installed")
        return true
    end

    local function VerifyFakeDeviceID()
        local function chk(modName, fnName, expected)
            local m = SI(modName)
            if type(m) == "table" and type(m[fnName]) == "function" then
                local ok, val = pcall(m[fnName])
                FLog(string.format("verify %s.%s = %s  (expect %s)",
                    modName, fnName, tostring(ok and val or "ERR"), tostring(expected)))
            end
        end
        chk("SystemInfo", "GetDeviceModel", CFG.model)
        chk("SystemInfo", "GetDeviceBrand", CFG.brand)
        chk("SystemInfo", "GetOSName",      CFG.osName)
        chk("DeviceID",   "GetDeviceID",    CFG.deviceId)
        chk("DeviceID",   "GetIMEI",        CFG.imei)
        chk("DeviceID",   "GetAndroidID",   CFG.androidId)
        chk("DeviceID",   "GetMACAddress",  CFG.mac)
        chk("Network",    "GetSSID",        CFG.ssid)
    end

    -- Global exports so other code (or your menu) can re-trigger / debug
    _G.ApplyFakeDeviceID  = ApplyFakeDeviceID
    _G.VerifyFakeDeviceID = VerifyFakeDeviceID
    _G.FAKE_DEVICE_CFG    = CFG

    -- AUTO-RUN on module load
    pcall(ApplyFakeDeviceID)

    -- Keep hooking alive — in case game re-imports modules mid-match
    pcall(function()
        local t = require("common.time_ticker")
        if t and t.AddTimerLoop then
            t.AddTimerLoop(0, function() pcall(ApplyFakeDeviceID) end, -1, 5.0)
        end
    end)
end
-- ============================================================
-- END FAKE DEVICE ID
-- ============================================================







-- ============================================================
-- VEHICLE SPEED — Toggle: MISC → "Vehicle Speed"
-- FIXED: steering + reverse direction WORK
-- MaxSpeed boost only — engine handles direction naturally
-- ============================================================
do
    local FAST_CAR_SPEED = 500.0

    local _vs = {
        vehicle          = nil,
        rootComp         = nil,
        moveComp         = nil,
        origMaxSpeed     = nil,
        origForwardSpeed = nil,
        origBackwardSpeed = nil,
        origSpeedMult    = nil,
        applied          = false,
        lastLog          = 0,
    }

    local function Lg(msg)
        local now = os.clock()
        if (now - _vs.lastLog) > 3 then
            _vs.lastLog = now
            Log("[VS] " .. tostring(msg))
        end
    end

    local function GetLocalCharacter()
        local ch = nil
        pcall(function()
            local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
            if pc and slua.isValid(pc) then ch = pc:GetPlayerCharacterSafety() end
        end)
        return ch
    end

    local function GetCurrentVehicle(character)
        local v = nil
        if not (character and slua.isValid(character)) then return nil end
        pcall(function()
            v = character.CurrentVehicle
            if not (v and slua.isValid(v)) then v = character.CurrentVehicleReplicated end
            if not (v and slua.isValid(v)) then v = character.Vehicle end
            if not (v and slua.isValid(v)) then v = character.MyVehicle end
        end)
        return v
    end

    local function GetRootComp(vehicle)
        local rc = nil
        pcall(function()
            if vehicle.RootComponent and slua.isValid(vehicle.RootComponent) then
                rc = vehicle.RootComponent
            elseif vehicle.K2_GetRootComponent then
                local r = vehicle:K2_GetRootComponent()
                if r and slua.isValid(r) then rc = r end
            end
        end)
        return rc
    end

    local function GetMoveComp(vehicle)
        local mc = nil
        pcall(function()
            mc = vehicle.VehicleMovement
                or vehicle.VehicleMovementComponent
                or vehicle.MovementComponent
                or vehicle.STCharacterMovement
        end)
        if not (mc and slua.isValid(mc)) then
            pcall(function()
                for _, n in ipairs({"VehicleMovement", "VehicleMovementComponent", "MovementComponent"}) do
                    local c = vehicle[n]
                    if c and slua.isValid(c) then mc = c break end
                end
            end)
        end
        return mc
    end

    -- ============================================================
    -- APPLY — MAXSPEED BOOST (steering + reverse preserved)
    -- ============================================================
    local function ApplySpeed(vehicle, rootComp, moveComp)
        if not (vehicle and slua.isValid(vehicle)) then return end

        local didMaxSpeed = false

        -- ⭐ PRIMARY: MaxSpeed boost on moveComp
        -- Engine khud direction handle karega — forward/reverse/turn sab natural
        if moveComp and slua.isValid(moveComp) then
            -- MaxSpeed
            pcall(function()
                if moveComp.MaxSpeed and moveComp.MaxSpeed > 0 then
                    if not _vs.origMaxSpeed then _vs.origMaxSpeed = tonumber(moveComp.MaxSpeed) end
                    moveComp.MaxSpeed = FAST_CAR_SPEED
                    didMaxSpeed = true
                end
            end)

            -- MaxForwardSpeed
            pcall(function()
                if moveComp.MaxForwardSpeed and moveComp.MaxForwardSpeed > 0 then
                    if not _vs.origForwardSpeed then _vs.origForwardSpeed = tonumber(moveComp.MaxForwardSpeed) end
                    moveComp.MaxForwardSpeed = FAST_CAR_SPEED
                    didMaxSpeed = true
                end
            end)

            -- MaxBackwardSpeed (reverse speed — ye important hai)
            pcall(function()
                if moveComp.MaxBackwardSpeed and moveComp.MaxBackwardSpeed > 0 then
                    if not _vs.origBackwardSpeed then _vs.origBackwardSpeed = tonumber(moveComp.MaxBackwardSpeed) end
                    moveComp.MaxBackwardSpeed = FAST_CAR_SPEED
                    didMaxSpeed = true
                end
            end)

            -- SpeedMultiplier (fallback)
            pcall(function()
                if moveComp.SpeedMultiplier and moveComp.SpeedMultiplier > 0 then
                    if not _vs.origSpeedMult then _vs.origSpeedMult = tonumber(moveComp.SpeedMultiplier) end
                    moveComp.SpeedMultiplier = 10.0
                    didMaxSpeed = true
                end
            end)
        end

        -- ⭐ FALLBACK: velocity magnitude boost (preserves direction)
        -- Sirf tab jab MaxSpeed properties exist nahi karte
        if not didMaxSpeed and rootComp and slua.isValid(rootComp) then
            pcall(function()
                if type(rootComp.GetPhysicsLinearVelocity) == "function" then
                    local currentVel = rootComp:GetPhysicsLinearVelocity()
                    if currentVel then
                        local curSpeed = math.sqrt(currentVel.X^2 + currentVel.Y^2 + currentVel.Z^2)
                        -- Only boost if moving (skip stationary)
                        if curSpeed > 50 and curSpeed < FAST_CAR_SPEED then
                            -- ⭐ PRESERVE DIRECTION: scale magnitude only
                            local scale = FAST_CAR_SPEED / curSpeed
                            if scale > 3 then scale = 3 end  -- cap scale
                            local newVel = {
                                X = currentVel.X * scale,
                                Y = currentVel.Y * scale,
                                Z = currentVel.Z
                            }
                            rootComp:SetAllPhysicsLinearVelocity(newVel, true)
                        end
                    end
                end
            end)
        end

        _vs.applied = true
    end

    -- ============================================================
    -- RESTORE
    -- ============================================================
    local function Restore()
        local mc = _vs.moveComp
        if mc and slua.isValid(mc) then
            pcall(function()
                if _vs.origMaxSpeed and mc.MaxSpeed then mc.MaxSpeed = _vs.origMaxSpeed end
            end)
            pcall(function()
                if _vs.origForwardSpeed and mc.MaxForwardSpeed then mc.MaxForwardSpeed = _vs.origForwardSpeed end
            end)
            pcall(function()
                if _vs.origBackwardSpeed and mc.MaxBackwardSpeed then mc.MaxBackwardSpeed = _vs.origBackwardSpeed end
            end)
            pcall(function()
                if _vs.origSpeedMult and mc.SpeedMultiplier then mc.SpeedMultiplier = _vs.origSpeedMult end
            end)
        end
        _vs.vehicle = nil
        _vs.rootComp = nil
        _vs.moveComp = nil
        _vs.origMaxSpeed = nil
        _vs.origForwardSpeed = nil
        _vs.origBackwardSpeed = nil
        _vs.origSpeedMult = nil
        _vs.applied = false
        Lg("Restored")
    end

    -- ============================================================
    -- MAIN TICK — PERMISSION CHECK
    -- ============================================================
    local function VehicleSpeedTick()
        local cfg = _G.LexusConfig
        if not cfg then return end

        if not cfg.VehicleSpeed then
            if _vs.applied then Restore() end
            return
        end

        local ch = GetLocalCharacter()
        if not (ch and slua.isValid(ch)) then
            if _vs.applied then Restore() end
            return
        end

        local vehicle = GetCurrentVehicle(ch)
        if not (vehicle and slua.isValid(vehicle)) then
            if _vs.applied then Restore() end
            return
        end

        -- Different vehicle → restore old, apply new
        if _vs.vehicle and _vs.vehicle ~= vehicle then
            Restore()
        end

        local rootComp = _vs.rootComp
        if not (rootComp and slua.isValid(rootComp)) then
            rootComp = GetRootComp(vehicle)
            _vs.rootComp = rootComp
        end
        local moveComp = _vs.moveComp
        if not (moveComp and slua.isValid(moveComp)) then
            moveComp = GetMoveComp(vehicle)
            _vs.moveComp = moveComp
        end

        _vs.vehicle = vehicle
        ApplySpeed(vehicle, rootComp, moveComp)
    end

    local function StartTicker()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(VehicleSpeedTick) end, -1, 0.1)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, StartTicker) end
            end)
        end
    end
    StartTicker()

    _G._VehicleSpeedCleanup = Restore
    _G._VehicleSpeedTick = VehicleSpeedTick
    Log("[VEHICLE SPEED] Loaded — FIXED (steering + reverse working)")
end
-- ============================================================
-- END VEHICLE SPEED
-- ============================================================


-- ============================================================
-- CHARACTER FLYING — Toggle: MISC → "Character Flying"
-- INSTANT SKY: Button ON = 100m up, stays there forever
-- ============================================================
do
    local FVector_CF = import("Vector")

    local _cf = {
        char        = nil,
        cm          = nil,
        origGravity = nil,
        targetZ     = nil,
        applied     = false,
        firstTick   = true,
        lastLog     = 0,
    }

    local FLY_HEIGHT  = 3000.0   -- 100m upar — SKY
    local JUMP_STEP   = 50.0      -- Jump hold → +0.5m per tick
    local CROUCH_STEP = 50.0      -- Crouch hold → -0.5m per tick

    local function Lg(msg)
        local now = os.clock()
        if (now - _cf.lastLog) > 3 then
            _cf.lastLog = now
            Log("[CHARFLY] " .. tostring(msg))
        end
    end

    local function GetLocalChar()
        local ch = nil
        pcall(function()
            local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
            if pc and slua.isValid(pc) then ch = pc:GetPlayerCharacterSafety() end
        end)
        return ch
    end

    local function ForceTeleport(ch, targetZ, loc)
        -- Multiple fallbacks — jo bhi kaam kare
        local newLoc = FVector_CF(loc.X, loc.Y, targetZ)
        
        -- Fallback 1: K2_SetActorLocation
        pcall(function()
            ch:K2_SetActorLocation(newLoc, false, nil, true)
        end)
        
        -- Fallback 2: AddActorWorldOffset (delta)
        pcall(function()
            local delta = targetZ - loc.Z
            ch:AddActorWorldOffset(FVector_CF(0, 0, delta), false, nil, true)
        end)
        
        -- Fallback 3: SetActorLocation (older API)
        pcall(function()
            if ch.SetActorLocation then
                ch:SetActorLocation(newLoc, false, nil, true)
            end
        end)
    end

    local function Apply(ch, cm)
        -- 🔥 STEP 1: Zero gravity (only ONCE — save original)
        if _cf.origGravity == nil then
            pcall(function() _cf.origGravity = tonumber(cm.GravityScale) or 1.0 end)
        end
        pcall(function() cm.GravityScale = 0.01 end)

        -- 🔥 STEP 2: Get current position
        local loc = nil
        pcall(function() loc = ch:K2_GetActorLocation() end)
        if not loc then return end

        -- 🔥 STEP 3: INSTANT SKY TELEPORT on first tick
        if _cf.firstTick then
            _cf.targetZ = loc.Z + FLY_HEIGHT
            _cf.firstTick = false
            Lg("INSTANT SKY: target Z = " .. tostring(math.floor(_cf.targetZ)))
            
            -- Force teleport immediately
            ForceTeleport(ch, _cf.targetZ, loc)
            return
        end

        -- 🔥 STEP 4: Adjust target with jump/crouch
        local goingUp = false
        local goingDown = false
        pcall(function() goingUp = (ch.bIsJumping == true) end)
        pcall(function() goingDown = (ch.bIsCrouched == true) end)

        if goingUp then
            _cf.targetZ = _cf.targetZ + JUMP_STEP
        end
        if goingDown then
            _cf.targetZ = _cf.targetZ - CROUCH_STEP
        end

        -- 🔥 STEP 5: FORCE POSITION (if drifted)
        local diff = _cf.targetZ - loc.Z
        if math.abs(diff) > 2 then
            ForceTeleport(ch, _cf.targetZ, loc)
        end

        -- 🔥 STEP 6: Zero downward velocity (prevent fall)
        pcall(function()
            local vel = cm.Velocity
            if vel and vel.Z < 0 then
                cm.Velocity = FVector_CF(vel.X, vel.Y, 0)
            end
        end)

        _cf.applied = true
    end

    local function Restore()
        if not _cf.applied then return end

        local cm = _cf.cm
        if cm and slua.isValid(cm) then
            pcall(function()
                if _cf.origGravity then
                    cm.GravityScale = _cf.origGravity
                end
            end)
        end

        _cf.char        = nil
        _cf.cm          = nil
        _cf.origGravity = nil
        _cf.targetZ     = nil
        _cf.applied     = false
        _cf.firstTick   = true
        Lg("Restored — gravity back to normal")
    end

    local function CharFlyTick()
        local cfg = _G.LexusConfig
        if not cfg then return end

        -- 🔥 Button permission
        if not cfg.CharacterFlying then
            if _cf.applied then Restore() end
            return
        end

        local ch = GetLocalChar()
        if not (ch and slua.isValid(ch)) then
            if _cf.applied then Restore() end
            return
        end

        local cm = ch.STCharacterMovement or ch.CharacterMovement
        if not (cm and slua.isValid(cm)) then
            if _cf.applied then Restore() end
            return
        end

        -- Character changed → restore old
        if _cf.char and _cf.char ~= ch then
            Restore()
        end

        _cf.char = ch
        _cf.cm   = cm
        Apply(ch, cm)
    end

    local function StartTicker()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(CharFlyTick) end, -1, 0.016)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, StartTicker) end
            end)
        end
    end
    StartTicker()

    _G._CharacterFlyingCleanup = Restore
    _G._CharacterFlyingTick    = CharFlyTick
    Log("[CHARFLY] Loaded — INSTANT SKY TELEPORT (100m up)")
end
-- ============================================================
-- END CHARACTER FLYING
-- ============================================================


-- ============================================================
-- PLAYER DANCE — Toggle: MISC → "Player Dance"
-- Spins player's MeshContainer (dance animation effect)
-- C++ → Lua: RelativeRotation Y += 30 per tick
-- ============================================================
do
    local _pd = {
        danceValue   = 0.0,
        dancerValue  = 0.0,
        meshContainer = nil,
        lastLog      = 0,
        applied      = false,
    }

    -- ⭐ SPIN SPEED (degrees per tick — same as C++ "+= 30")
    local SPIN_SPEED = 30.0

    local function Lg(msg)
        local now = os.clock()
        if (now - _pd.lastLog) > 3 then
            _pd.lastLog = now
            Log("[PD] " .. tostring(msg))
        end
    end

    local function GetLocalPlayer()
        local p = nil
        pcall(function()
            local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
            if pc and slua.isValid(pc) then p = pc:GetPlayerCharacterSafety() end
        end)
        return p
    end

    -- ⭐ Multi-fallback MeshContainer lookup
    local function GetMeshContainer(player)
        if not (player and slua.isValid(player)) then return nil end
        local mc = nil
        pcall(function() mc = player.MeshContainer end)
        if not (mc and slua.isValid(mc)) then
            pcall(function() mc = player.Mesh end)
        end
        if not (mc and slua.isValid(mc)) then
            pcall(function() mc = player.GetMesh and player:GetMesh() end)
        end
        return mc
    end

    local function Apply()
        local player = GetLocalPlayer()
        if not (player and slua.isValid(player)) then return end

        local mc = _pd.meshContainer
        if not (mc and slua.isValid(mc)) then
            mc = GetMeshContainer(player)
            _pd.meshContainer = mc
        end
        if not (mc and slua.isValid(mc)) then return end

        -- ⭐ SET RELATIVE ROTATION (same as C++ MeshContainer->RelativeRotation = {0, DanceValue, 0})
        local rot = FRotator(0, _pd.danceValue, 0)
        local ok = pcall(function() mc.RelativeRotation = rot end)
        if not ok then
            pcall(function()
                if mc.K2_SetRelativeRotation then
                    mc:K2_SetRelativeRotation(rot, false, nil, false)
                end
            end)
        end

        -- ⭐ INCREMENT (same as C++: DanceValue += DancerValue; if >=360 reset; DanceValue += 30)
        _pd.danceValue = _pd.danceValue + _pd.dancerValue
        if _pd.danceValue >= 360.0 then
            _pd.danceValue = 0.0
        end
        _pd.danceValue = _pd.danceValue + SPIN_SPEED

        _pd.applied = true
    end

    local function Restore()
        if not _pd.applied then return end
        local mc = _pd.meshContainer
        if mc and slua.isValid(mc) then
            local rot = FRotator(0, 0, 0)
            pcall(function() mc.RelativeRotation = rot end)
            pcall(function()
                if mc.K2_SetRelativeRotation then
                    mc:K2_SetRelativeRotation(rot, false, nil, false)
                end
            end)
        end
        _pd.danceValue = 0.0
        _pd.meshContainer = nil
        _pd.applied = false
        Lg("Restored")
    end

    local function PlayerDanceTick()
        local cfg = _G.LexusConfig
        if not cfg then return end
        if cfg.PlayerDance then
            Apply()
        elseif _pd.applied then
            Restore()
        end
    end

    local function Start()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                -- ⭐ 0.016s = ~60 FPS for smooth spin
                t.AddTimerLoop(0, function() pcall(PlayerDanceTick) end, -1, 0.016)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, Start) end
            end)
        end
    end
    Start()

    _G._PlayerDanceCleanup = Restore
    _G._PlayerDanceTick = PlayerDanceTick
    Log("[PLAYER DANCE] Loaded — toggle: MISC → Player Dance")
end
-- ============================================================
-- END PLAYER DANCE
-- ============================================================


-- ============================================================
-- VEHICLE ESP — Toggle: MISC → "Fly Vehicles"
-- Shows vehicle names + distance through the map
-- Uses _G.LexusConfig.VehiclesFlying as permission
-- ============================================================
do
    local FVector_V = import("Vector")
    local FLinearColor_V = import("LinearColor")
    local FVector2D_V = import("Vector2D")
    local FSlateColor_V = import("SlateColor") or import("/Script/SlateCore.SlateColor")

    local C_YELLOW_V = FLinearColor_V(1.0, 1.0, 0.0, 1.0)

    -- ============================================================
    -- SELF-CONTAINED HELPERS
    -- ============================================================
    local function VValid(o)
        if not o then return false end
        if slua and slua.isValid then
            local ok, v = pcall(slua.isValid, o)
            if not ok or not v then return false end
        end
        return true
    end

    local function VV2(x, y)
        return FVector2D_V(x, y)
    end

    local function GetCanvasV()
        local C = nil
        pcall(function()
            local InGameUITools = require("GameLua.Mod.BaseMod.Common.UI.InGameUITools")
            local MainUI = InGameUITools.GetMainControlBaseUI()
            if MainUI and Game:IsValid(MainUI) then
                if MainUI.CanvasPanel_0 and Game:IsValid(MainUI.CanvasPanel_0) then
                    C = MainUI.CanvasPanel_0
                elseif MainUI.CanvasPanel_42 and Game:IsValid(MainUI.CanvasPanel_42) then
                    C = MainUI.CanvasPanel_42
                end
            end
        end)
        return C
    end

    local function GetLocalCharV()
        local ch = nil
        pcall(function()
            local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
            if pc and slua.isValid(pc) then
                ch = pc:GetPlayerCharacterSafety()
            end
        end)
        return ch
    end

    local function GetControllerV()
        local pc = nil
        pcall(function()
            pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
        end)
        return pc
    end

    local function ProjectV(pc, world)
        if not (VValid(pc) and world) then return nil, nil end
        local out = FVector2D_V(0, 0)
        local ok = false
        pcall(function()
            local r = pc:ProjectWorldLocationToScreen(world, out, true)
            if r == true or r == 1 then ok = true end
        end)
        if ok then return out, out end
        return nil, nil
    end

    local function SetFontV(txt, size)
        pcall(function()
            if txt.Font then
                local f = txt.Font
                f.Size = size
                txt.Font = f
            end
        end)
    end

    local function SetTextColorV(txt, color)
        pcall(function()
            if FSlateColor_V then
                txt:SetColorAndOpacity(FSlateColor_V(color))
            else
                txt:SetColorAndOpacity(color)
            end
        end)
    end

    -- ============================================================
    -- VEHICLE ESP STATE
    -- ============================================================
    local VehicleESP = {
        Widgets = {},
        _actorArray = nil,
    }

    -- ============================================================
    -- GET ALL VEHICLES
    -- ============================================================
    function VehicleESP.GetAllVehicles()
        local res = {}
        if not VehicleESP._actorArray then
            local AC = import("Actor")
            if AC then
                VehicleESP._actorArray = slua.Array(UEnums.EPropertyClass.Object, AC)
            end
        end

        -- Method 1: Game:GetAllVehicles()
        pcall(function()
            if Game and Game.GetAllVehicles then
                local l = Game:GetAllVehicles()
                if l then
                    for _, v in pairs(l) do
                        if VValid(v) then res[#res+1] = v end
                    end
                end
            end
        end)
        if #res > 0 then return res end

        -- Method 2: GameplayStatics fallback
        if VehicleESP._actorArray then
            pcall(function()
                local w = slua.getWorld()
                local UGS = import("GameplayStatics")
                local VB = import("STExtraVehicleBase") or import("ASTExtraVehicleBase")
                if w and UGS and VB then
                    local arr = UGS.GetAllActorsOfClass(w, VB, VehicleESP._actorArray)
                    if arr and arr.Num then
                        for i = 0, arr:Num()-1 do
                            local v = arr:Get(i)
                            if VValid(v) then res[#res+1] = v end
                        end
                    end
                end
            end)
        end
        return res
    end

    -- ============================================================
    -- GET VEHICLE NAME (3-level fallback)
    -- ============================================================
    function VehicleESP.GetVehicleName(v)
        local n = nil
        pcall(function() if v.GetVehicleName then n = v:GetVehicleName() end end)
        if not n or n == "" then pcall(function() n = v.VehicleName end) end
        if not n or n == "" then
            pcall(function()
                local c = v:GetClass()
                if c and c.GetName then
                    n = tostring(c:GetName()):gsub("_C$",""):gsub("^BP_","")
                end
            end)
        end
        return n or "Vehicle"
    end

    -- ============================================================
    -- RESET CACHE — call from ResetAllToggles
    -- ============================================================
    function VehicleESP.ResetCache()
        for k, w in pairs(VehicleESP.Widgets) do
            if w.Text and VValid(w.Text) then
                pcall(function() w.Text:RemoveFromParent() end)
            end
        end
        VehicleESP.Widgets = {}
    end

    -- ============================================================
    -- HIDE ALL WIDGETS
    -- ============================================================
    local function HideAllVehicleWidgets()
        for _, w in pairs(VehicleESP.Widgets) do
            if w.Text and VValid(w.Text) then
                pcall(function()
                    w.Text:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed)
                end)
            end
        end
    end

    -- ============================================================
    -- MAIN UPDATE — PERMISSION: _G.LexusConfig.VehiclesFlying
    -- ============================================================
    function VehicleESP.Update()
        -- ⭐ BUTTON PERMISSION CHECK
        if not _G.LexusConfig or not _G.LexusConfig.VehiclesFlying then
            HideAllVehicleWidgets()
            return
        end

        local C = GetCanvasV()
        if not VValid(C) then return end

        local LP = GetLocalCharV()
        local pc = GetControllerV()
        if not (LP and VValid(pc)) then return end

        local vehicles = VehicleESP.GetAllVehicles()
        if #vehicles == 0 then
            HideAllVehicleWidgets()
            return
        end

        local seen = {}
        local maxDist = 500  -- meters (500m = whole map)

        for _, v in ipairs(vehicles) do
            if VValid(v) then
                local key = tostring(v)
                seen[key] = true

                -- Get location (2 fallbacks)
                local l = v.K2_GetActorLocation and v:K2_GetActorLocation()
                if not l and v.RootComponent then
                    l = v.RootComponent:K2_GetComponentLocation()
                end

                if l then
                    local dist = 0
                    pcall(function()
                        dist = math.floor(LP:GetDistanceTo(v) / 100.0)
                    end)

                    if dist <= maxDist then
                        local tw = FVector_V(l.X, l.Y, l.Z + 150)
                        if tw then
                            local sx, _ = ProjectV(pc, tw)
                            if sx then
                                local d = VehicleESP.Widgets[key]

                                -- Create widget if doesn't exist
                                if not d or not VValid(d.Text) then
                                    local txt = CGame:NewObjectFromPath("/Script/UMG.TextBlock", C)
                                    if VValid(txt) then
                                        SetFontV(txt, 12)
                                        SetTextColorV(txt, C_YELLOW_V)
                                        if txt.SetJustification then
                                            pcall(function() txt:SetJustification(1) end)
                                        end
                                        local s = C:AddChildToCanvas(txt)
                                        if s then
                                            s:SetAutoSize(true)
                                            s:SetAlignment(VV2(0.5, 0.5))
                                            s:SetZOrder(992)
                                        end
                                        d = { Text = txt, Slot = s }
                                        VehicleESP.Widgets[key] = d
                                    end
                                end

                                -- Update text + position
                                if d and VValid(d.Text) and VValid(d.Slot) then
                                    local nm = VehicleESP.GetVehicleName(v)
                                    d.Text:SetText(string.format("%s [%dm]", nm, dist))
                                    d.Slot:SetPosition(sx)
                                    d.Text:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
                                end
                            end
                        end
                    else
                        local d = VehicleESP.Widgets[key]
                        if d and d.Text and VValid(d.Text) then
                            d.Text:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed)
                        end
                    end
                end
            end
        end

        -- Hide widgets for vehicles that no longer exist
        for k, d in pairs(VehicleESP.Widgets) do
            if not seen[k] then
                if d.Text and VValid(d.Text) then
                    d.Text:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed)
                end
            end
        end
    end

    -- ============================================================
    -- TICKER — runs at 20 FPS (0.05s)
    -- ============================================================
    local function StartVehicleESPTicker()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function()
                    pcall(VehicleESP.Update)
                end, -1, 0.05)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then
                    t.AddTimerOnce(1.0, StartVehicleESPTicker)
                end
            end)
        end
    end
    StartVehicleESPTicker()

    -- ============================================================
    -- GLOBAL EXPORT + CLEANUP HOOK
    -- ============================================================
    _G.VehicleESP = VehicleESP
    _G._VehicleESPCleanup = VehicleESP.ResetCache
    Log("[VEHICLE ESP] Loaded — toggle: MISC → Fly Vehicles")
end
-- ============================================================
-- END VEHICLE ESP
-- ============================================================






-- ============================================================================
-- LOGIN KEY SYSTEM  —  extracted from 1.lua
-- Author credit: @Black_Toxic000 / @Black_Toxic000
-- Server: https://key.authapi.xyz/server  (game = BGMI)
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Dependency: ESP settings file path helper (the login system repurposes these
-- paths to store its own identity file, Black_Toxic000_LOGIN_V7_settings.lua)
-- ---------------------------------------------------------------------------
local g_Black_Toxic000_ESPSettingsFile = "Black_Toxic000_UMG_ESP_settings.lua"

local function g_Black_Toxic000_ESPSettingsPaths()
    local paths = {
        "//storage/emulated/0/Android/data/com.tencent.ig/files/UE4Game/ShadowTrackerExtra/ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile,
        "//storage/emulated/0/Android/data/com.vng.pubgmobile/files/UE4Game/ShadowTrackerExtra/ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile,
        "//storage/emulated/0/Android/data/com.pubg.krmobile/files/UE4Game/ShadowTrackerExtra/ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile,
        "//storage/emulated/0/Android/data/com.rekoo.pubgm/files/UE4Game/ShadowTrackerExtra/ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile,
        "//storage/emulated/0/Android/data/com.pubg.imobile/files/UE4Game/ShadowTrackerExtra/ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile,
        "Documents/ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile,
        "ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile,
        g_Black_Toxic000_ESPSettingsFile
    }
    local home=nil
    pcall(function() if os and os.getenv then home=os.getenv("HOME") end end)
    if type(home)=="string" and home~="" then
        table.insert(paths,1,home.."/Documents/ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile)
    end
    return paths
end

-- ---------------------------------------------------------------------------
-- Dependency: atomic-safe file writer (used for identity persistence)
-- ---------------------------------------------------------------------------
local function g_Black_Toxic000_ESPWriteSettings(path,payload)
    local atomic=os and type(os.rename)=="function"
    local target=atomic and path..".tmp" or path
    local opened,file=pcall(io.open,target,"w")
    if not opened or not file then return false,"Open failed: "..target end
    local closed=false
    local ok,err=pcall(function()
        local result,reason=file:write(payload)
        assert(result,reason or "Settings write failed")
        if file.flush then local flushed,why=file:flush();assert(flushed,why or "Settings flush failed") end
        local result,reason=file:close();closed=true
        assert(result,reason or "Settings close failed")
    end)
    if not closed then pcall(function() file:close() end) end
    if ok and atomic then
        local called,result,reason=pcall(os.rename,target,path)
        ok=called and result~=nil and result~=false
        err=ok and nil or (reason or result or "Settings rename failed")
    end
    if not ok and atomic and os.remove then pcall(os.remove,target) end
    return ok,err,atomic
end

-- ============================================================================
-- LOGIN KEY SYSTEM — FIXED COMPLETE (login page will appear)
-- ============================================================================

local g_Black_Toxic000_ESPSettingsFile = "Black_Toxic000_UMG_ESP_settings.lua"

local function g_Black_Toxic000_ESPSettingsPaths()
    local paths = {
        "//storage/emulated/0/Android/data/com.tencent.ig/files/UE4Game/ShadowTrackerExtra/ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile,
        "//storage/emulated/0/Android/data/com.vng.pubgmobile/files/UE4Game/ShadowTrackerExtra/ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile,
        "//storage/emulated/0/Android/data/com.pubg.krmobile/files/UE4Game/ShadowTrackerExtra/ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile,
        "//storage/emulated/0/Android/data/com.rekoo.pubgm/files/UE4Game/ShadowTrackerExtra/ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile,
        "//storage/emulated/0/Android/data/com.pubg.imobile/files/UE4Game/ShadowTrackerExtra/ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile,
        "Documents/ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile,
        "ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile,
        g_Black_Toxic000_ESPSettingsFile
    }
    local home=nil
    pcall(function() if os and os.getenv then home=os.getenv("HOME") end end)
    if type(home)=="string" and home~="" then
        table.insert(paths,1,home.."/Documents/ShadowTrackerExtra/Saved/SaveGames/"..g_Black_Toxic000_ESPSettingsFile)
    end
    return paths
end

local function g_Black_Toxic000_ESPWriteSettings(path,payload)
    local atomic=os and type(os.rename)=="function"
    local target=atomic and path..".tmp" or path
    local opened,file=pcall(io.open,target,"w")
    if not opened or not file then return false,"Open failed: "..target end
    local closed=false
    local ok,err=pcall(function()
        local result,reason=file:write(payload)
        assert(result,reason or "Settings write failed")
        if file.flush then local flushed,why=file:flush();assert(flushed,why or "Settings flush failed") end
        local result,reason=file:close();closed=true
        assert(result,reason or "Settings close failed")
    end)
    if not closed then pcall(function() file:close() end) end
    if ok and atomic then
        local called,result,reason=pcall(os.rename,target,path)
        ok=called and result~=nil and result~=false
        err=ok and nil or (reason or result or "Settings rename failed")
    end
    if not ok and atomic and os.remove then pcall(os.remove,target) end
    return ok,err,atomic
end

-- ============================================================================
-- BEGIN LOGIN SYSTEM
-- ============================================================================
do
    local licenseScope

    local femaleLicenseConfig = {
        url = 'https://www.rlfly.dpdns.org/connect', game = 'BGMI',
        timeout = 10, clockSkew = 120, expiryPath = nil,
        manualExpiry = "2026-12-31 23:59:59", tamperTolerance = 5,
        secret = 'Vm8Lk7Uj2JmsjCPVPVjrLa7zgfx3uz5E',
    }

    local femaleLicenseCore = (function()
        local Primitives = (function()
            local floor, abs, max = math.floor, math.abs, math.max
            local byte, char, format = string.byte, string.char, string.format
            local U32 = 4294967296
            local AND, XOR = {}, {}
            for a = 0, 15 do for b = 0, 15 do
                local av, bv, both, different, place = a, b, 0, 0, 1
                for _ = 1, 4 do
                    local x, y = av % 2, bv % 2
                    if x == 1 and y == 1 then both = both + place end
                    if x ~= y then different = different + place end
                    av, bv, place = floor(av / 2), floor(bv / 2), place * 2
                end
                AND[a * 16 + b], XOR[a * 16 + b] = both, different
            end end
            local function bitop(a, b, lookup)
                local value, place = 0, 1
                for _ = 1, 8 do
                    value = value + lookup[(a % 16) * 16 + b % 16] * place
                    a, b, place = floor(a / 16), floor(b / 16), place * 16
                end
                return value
            end
            local function band(a, b) return bitop(a, b, AND) end
            local function bxor(a, b) return bitop(a, b, XOR) end
            local function rol(value, amount)
                local divisor = 2 ^ (32 - amount)
                return (value % divisor) * 2 ^ amount + floor(value / divisor)
            end
            local function little32(value)
                return char(value % 256, floor(value / 256) % 256,
                    floor(value / 65536) % 256, floor(value / 16777216) % 256)
            end
            local K = {
                0xd76aa478,0xe8c7b756,0x242070db,0xc1bdceee,0xf57c0faf,0x4787c62a,0xa8304613,0xfd469501,
                0x698098d8,0x8b44f7af,0xffff5bb1,0x895cd7be,0x6b901122,0xfd987193,0xa679438e,0x49b40821,
                0xf61e2562,0xc040b340,0x265e5a51,0xe9b6c7aa,0xd62f105d,0x02441453,0xd8a1e681,0xe7d3fbc8,
                0x21e1cde6,0xc33707d6,0xf4d50d87,0x455a14ed,0xa9e3e905,0xfcefa3f8,0x676f02d9,0x8d2a4c8a,
                0xfffa3942,0x8771f681,0x6d9d6122,0xfde5380c,0xa4beea44,0x4bdecfa9,0xf6bb4b60,0xbebfbc70,
                0x289b7ec6,0xeaa127fa,0xd4ef3085,0x04881d05,0xd9d4d039,0xe6db99e5,0x1fa27cf8,0xc4ac5665,
                0xf4292244,0x432aff97,0xab9423a7,0xfc93a039,0x655b59c3,0x8f0ccc92,0xffeff47d,0x85845dd1,
                0x6fa87e4f,0xfe2ce6e0,0xa3014314,0x4e0811a1,0xf7537e82,0xbd3af235,0x2ad7d2bb,0xeb86d391
            }
            local SHIFT = {7,12,17,22,5,9,14,20,4,11,16,23,6,10,15,21}
            local function md5_raw(input)
                assert(type(input) == "string", "MD5 input must be a string")
                local size = #input
                local message = input .. char(128) .. string.rep(char(0), (55 - size) % 64)
                    .. little32((size * 8) % U32) .. little32(floor(size / 536870912))
                local h0, h1, h2, h3 = 0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476
                local words = {}
                for offset = 1, #message, 64 do
                    for j = 0, 15 do
                        local a, b, c, d = byte(message, offset + j * 4, offset + j * 4 + 3)
                        words[j] = a + b * 256 + c * 65536 + d * 16777216
                    end
                    local a, b, c, d = h0, h1, h2, h3
                    for i = 0, 63 do
                        local f, g, shiftBase
                        if i < 16 then
                            f, g, shiftBase = band(b, c) + band(U32 - 1 - b, d), i, 0
                        elseif i < 32 then
                            f, g, shiftBase = band(d, b) + band(U32 - 1 - d, c), (5 * i + 1) % 16, 4
                        elseif i < 48 then
                            f, g, shiftBase = bxor(bxor(b, c), d), (3 * i + 5) % 16, 8
                        else
                            local bOrNotD = U32 - 1 - band(U32 - 1 - b, d)
                            f, g, shiftBase = bxor(c, bOrNotD), (7 * i) % 16, 12
                        end
                        local nextB = (b + rol((a + f + K[i + 1] + words[g]) % U32,
                            SHIFT[shiftBase + i % 4 + 1])) % U32
                        a, b, c, d = d, nextB, b, c
                    end
                    h0, h1, h2, h3 = (h0 + a) % U32, (h1 + b) % U32, (h2 + c) % U32, (h3 + d) % U32
                end
                return little32(h0) .. little32(h1) .. little32(h2) .. little32(h3)
            end
            local function hex(input)
                return (input:gsub(".", function(c) return format("%02x", byte(c)) end))
            end
            local function md5(input) return hex(md5_raw(input)) end
            local function form_encode(input)
                assert(type(input) == "string", "Form value must be a string")
                return (input:gsub("[^A-Za-z0-9%-%._~ ]", function(c)
                    return format("%%%02X", byte(c)) end):gsub(" ", "+"))
            end
            local function constant_time_equal(a, b)
                if type(a) ~= "string" or type(b) ~= "string" then return false end
                local difference = abs(#a - #b)
                for i = 1, max(#a, #b) do
                    difference = difference + abs((byte(a, i) or 0) - (byte(b, i) or 0))
                end
                return difference == 0
            end
            local function name_uuid(input)
                local digest = md5_raw(input)
                local h = hex(digest:sub(1,6) .. char(byte(digest,7) % 16 + 48)
                    .. digest:sub(8,8) .. char(byte(digest,9) % 64 + 128) .. digest:sub(10))
                return h:sub(1,8) .. "-" .. h:sub(9,12) .. "-" .. h:sub(13,16)
                    .. "-" .. h:sub(17,20) .. "-" .. h:sub(21,32)
            end
            return {md5 = md5, md5_raw = md5_raw, form_encode = form_encode,
                    constant_time_equal = constant_time_equal, name_uuid = name_uuid}
        end)()

        local SESSION_KEY='__LunarLicenseSessionV7'
        local function loadSession()
            local t=rawget(_G,SESSION_KEY)
            if type(t)=='table' and t.authorized==true and t.scope==licenseScope then return t end
        end
        local function saveSession(expiresAt)
            _G[SESSION_KEY]={authorized=true,expiresAt=expiresAt,scope=licenseScope}
        end
        local function clearSession() _G[SESSION_KEY]=nil end

        local CreateLocalExpiry = function(cfg)
            local E = {}
            local expiredText = 'Mod expired. DM @Black_Toxic000 for renewal.'
            local tamperText  = "Don't be over smart"
            local blockedMessage, blockedPhase
            local function finite(n) return type(n) == 'number' and n == n and n ~= math.huge and n ~= -math.huge end
            local function parse(text)
                if type(text) ~= 'string' then return nil end
                local y,m,d,h,n,s = text:match('^(%d%d%d%d)%-(%d%d)%-(%d%d) (%d%d):(%d%d):(%d%d)$')
                y,m,d,h,n,s = tonumber(y),tonumber(m),tonumber(d),tonumber(h),tonumber(n),tonumber(s)
                if not y or not m or not d or not h or not n or not s or y < 1970 or y > 9999 or m < 1 or m > 12 or h > 23 or n > 59 or s > 59 then return nil end
                local leap = y % 4 == 0 and (y % 100 ~= 0 or y % 400 == 0)
                local months = {31, leap and 29 or 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}
                if d < 1 or d > months[m] then return nil end
                local prior = y - 1
                local days = 365 * (y - 1970) + math.floor(prior / 4) - math.floor(1969 / 4)
                    - math.floor(prior / 100) + math.floor(1969 / 100)
                    + math.floor(prior / 400) - math.floor(1969 / 400)
                for i = 1, m - 1 do days = days + months[i] end
                return (days + d - 1) * 86400 + h * 3600 + n * 60 + s - 6 * 3600
            end
            local configured = type(cfg.manualExpiry) == 'string' and cfg.manualExpiry:match('^%s*(.-)%s*$') or cfg.manualExpiry
            local expiry = parse(configured)
            local skew = cfg.clockSkew or 120
            if configured ~= nil and configured ~= '' and not expiry then
                blockedMessage, blockedPhase = 'Invalid local expiry date. Use YYYY-MM-DD HH:MM:SS.', 'error'
            end
            local function block(message, phase)
                if not blockedMessage then blockedMessage, blockedPhase = message, phase end
                return false, blockedMessage, blockedPhase
            end
            function E.Status() return not blockedMessage, blockedMessage, blockedPhase end
            function E.MarkTampered() return block(tamperText, 'tampered') end
            function E.GetExpiry() return expiry end
            function E.Accept(server, now, world, phone, rtt)
                if blockedMessage then return E.Status() end
                if not finite(server) or not finite(now) or now < 0 or world == nil
                    or not finite(rtt) or rtt < 0 or not finite(phone) then
                    return block('Clock verification unavailable.', 'error')
                end
                if math.abs(phone - server) > skew + rtt then return E.MarkTampered() end
                if expiry and server + rtt >= expiry then return block(expiredText, 'expired') end
                return true
            end
            return E
        end

        local CreateAuth = function(P, cfg, deps)
            local A = {}
            licenseScope=P.md5(cfg.url.."\0"..cfg.game.."\0"..cfg.secret)
            local phase, message = 'locked', 'Enter your key to sign in.'
            local allowed, pending, generation = false, nil, 0
            local expiresAt
            local lastRequestLatencyMs, lastResponseTime, lastResponseWorld
            local startFn, stopFn, payloadStarted, restartRequired
            local localExpiry = deps.localExpiry
            do
                local stored = loadSession()
                if stored then
                    allowed = true; expiresAt = stored.expiresAt
                    phase, message = 'active', 'Session restored'
                end
            end
            if localExpiry then
                local ok, text, state = localExpiry.Status()
                if not ok then message, phase = text, state end
            end
            local function finite(n) return type(n) == 'number' and n == n and n ~= math.huge and n ~= -math.huge end
            local function readClock()
                local ok, n, w = pcall(deps.clock)
                if ok and finite(n) and n >= 0 and w ~= nil then return n, w end
            end
            local function notify(text, state)
                message, phase = text, state
                if type(deps.status) == 'function' then pcall(deps.status, text, state) end
            end
            local function stopPayload()
                if payloadStarted then
                    payloadStarted = false
                    local ok, accepted = pcall(stopFn)
                    if not ok or accepted == false then restartRequired = true end
                end
            end
            local function revoke(text, state)
                generation = generation + 1
                allowed, pending, expiresAt = false, nil, nil
                lastRequestLatencyMs, lastResponseTime, lastResponseWorld = nil, nil, nil
                stopPayload()
                local localDenied = false
                if localExpiry then
                    local ok, localText, localPhase = localExpiry.Status()
                    if not ok then text, state, localDenied = localText, localPhase, true end
                end
                notify(restartRequired and not localDenied
                    and 'Restart required: payload cleanup failed.' or text, state or 'error')
            end
            local function startPayload()
                if payloadStarted or not startFn then return true end
                payloadStarted = true
                local before = generation
                local ok, accepted = pcall(startFn)
                if not ok or accepted == false then
                    restartRequired = true
                    revoke('Restart required: offline script startup failed.', 'error')
                    return false
                end
                return generation == before and allowed
            end
            local function denyReason(reason)
                if type(reason) ~= 'string' then return 'Expired' end
                local lower = reason:sub(1, 120):lower():gsub('[_%s%-]+', ' ')
                if lower == 'max devices' or lower == 'maximum devices'
                    or lower == 'max devices reached' then return 'Max Devices' end
                local clean = reason
                for _, field in ipairs({'key', 'serial'}) do
                    if pending and type(pending[field]) == 'string' and #pending[field] > 0 then
                        local needle = pending[field]:gsub('([^%w])', '%%%1')
                        clean = clean:gsub(needle, '[' .. field .. ']')
                    end
                end
                if type(cfg.secret) == 'string' and #cfg.secret > 0 then
                    clean = clean:gsub(cfg.secret:gsub('([^%w])', '%%%1'), '[credential]')
                end
                clean = clean:gsub('[%c]', ' '):sub(1, 120)
                return clean == '' and 'Expired' or ('Expired: ' .. clean)
            end
            local function configuredExpiry(result)
                if cfg.expiryPath == nil then return nil, true end
                if type(cfg.expiryPath) ~= 'table' or #cfg.expiryPath == 0 then return nil, false end
                local v = result
                for _, name in ipairs(cfg.expiryPath) do
                    if type(v) ~= 'table' then return nil, false end
                    v = rawget(v, name)
                end
                return v, finite(v) and v > 0 and v % 1 == 0
            end
            local function begin(key)
                if restartRequired or pending then return false end
                if localExpiry then
                    local ok, text, state = localExpiry.Status()
                    if not ok then revoke(text, state); return false end
                end
                if type(key) ~= 'string' then key = '' end
                key = key:match('^%s*(.-)%s*$')
                if #key == 0 or #key > 512 then
                    revoke('Expired: enter a valid key.', 'denied'); return false
                end
                local now, world = readClock()
                if not now then
                    revoke('Phone clock unavailable. Please try again.', 'error'); return false
                end
                local okSerial, serial = pcall(deps.serial, key)
                if not okSerial or type(serial) ~= 'string' or #serial == 0 or #serial > 512 then
                    local failure=tostring(serial)
                    local text='Device identifier unavailable.'
                    if not okSerial and failure:find('DEVICE_CACHE_CONFLICT',1,true) then
                        text='Saved device records conflict. Restore the registered device backup.'
                    elseif not okSerial and failure:find('DEVICE_CACHE_RECOVERY_REQUIRED',1,true) then
                        text='Saved device data could not be recovered. Check storage or restore its backup.'
                    elseif not okSerial and failure:find('DEVICE_CACHE_SAVE_FAILED',1,true) then
                        text='Device cache could not be saved. Check game storage access.'
                    end
                    revoke(text,'error');return false
                end
                generation = generation + 1
                local requestId = generation
                pending = {id = requestId, key = key, serial = serial,
                           started = now, world = world, deadline = now + cfg.timeout}
                notify('Signing in...', 'pending')
                if not pending or pending.id ~= requestId or generation ~= requestId then return false end
                local body = 'game=' .. P.form_encode(cfg.game)
                    .. '&user_key=' .. P.form_encode(key)
                    .. '&serial=' .. P.form_encode(serial)
                local function received(success, raw)
                    if not pending or pending.id ~= requestId or generation ~= requestId then return end
                    local current, worldNow = readClock()
                    if not current or worldNow ~= pending.world or current < pending.started
                        or current >= pending.deadline then
                        revoke('Request expired. Please sign in again.', 'error'); return
                    end
                    if success ~= true or type(raw) ~= 'string' or #raw == 0 or #raw > 32768 then
                        revoke('Connection failed. Please try again.', 'error'); return
                    end
                    local ok, result = pcall(deps.decode, raw)
                    if not ok or type(result) ~= 'table' then
                        revoke('Invalid server response.', 'error'); return
                    end
                    if result.status ~= true then revoke(denyReason(result.reason), 'denied'); return end
                    local data = result.data
                    if type(data) ~= 'table' or type(data.token) ~= 'string' or #data.token ~= 32
                        or not data.token:match('^[%x]+$') or not finite(data.rng) or data.rng % 1 ~= 0 then
                        revoke('Incomplete server response.', 'error'); return
                    end
                    local expected = P.md5(cfg.game .. '-' .. key .. '-' .. serial .. '-' .. cfg.secret)
                    if not P.constant_time_equal(data.token:lower(), expected) then
                        revoke('Server token verification failed.', 'denied'); return
                    end
                    local okWall, wall = pcall(deps.wall)
                    if not okWall or not finite(wall) then
                        revoke('Phone clock unavailable.', 'error'); return
                    end
                    if localExpiry then
                        local accepted, text, state = localExpiry.Accept(
                            data.rng, current, worldNow, wall, current - pending.started)
                        if not accepted then revoke(text, state); return end
                    elseif math.abs(wall - data.rng) > cfg.clockSkew then
                        revoke('Phone/server clock mismatch. Check automatic time.', 'error'); return
                    end
                    local expiry, validExpiry = configuredExpiry(result)
                    if not validExpiry then
                        revoke('Configured server expiry field is missing or invalid.', 'error'); return
                    end
                    if expiry and expiry - data.rng - (current - pending.started) <= 0 then
                        revoke('Expired', 'denied'); return
                    end
                    local fixedExpiry = localExpiry and localExpiry.GetExpiry()
                    if fixedExpiry then expiry = math.min(expiry or fixedExpiry, fixedExpiry) end
                    lastRequestLatencyMs = (current - pending.started) * 1000
                    lastResponseTime, lastResponseWorld = current, worldNow
                    pending = nil
                    allowed, expiresAt = true, expiry
                    saveSession(expiresAt)
                    if not startPayload() then return end
                    notify('Login successful.', 'active')
                end
                local ok, accepted = pcall(deps.post, cfg.url,
                    {['Content-Type'] = 'application/x-www-form-urlencoded'},
                    body, received, cfg.timeout)
                if not ok or accepted == false then
                    revoke('HTTP request could not start.', 'error'); return false
                end
                return true
            end
            function A.Login(key) if allowed then return false end; return begin(key) end
            function A.Tick()
                if not pending then return end
                local now, world = readClock()
                if not now or world ~= pending.world or now < pending.started then
                    revoke('Login clock unavailable. Please try again.', 'locked'); return
                end
                if now >= pending.deadline then
                    revoke('Request timed out. Please try again.', 'error')
                end
            end
            function A.IsAuthorized()
                if allowed and not restartRequired then return true end
                local stored = loadSession()
                if stored and not restartRequired then
                    allowed = true; expiresAt = stored.expiresAt; return true
                end
                return false
            end
            function A.Logout() clearSession(); revoke('Expired: signed out.', 'locked') end
            function A.FailClosed(text, requiresRestart)
                if requiresRestart == true then restartRequired = true end
                revoke(text or 'Online access unavailable.', 'error')
            end
            function A.ReportClockTampering()
                if localExpiry then localExpiry.MarkTampered() end
                revoke("Don't be over smart", 'tampered')
            end
            function A.Bind(onStart, onStop)
                if type(onStart) ~= 'function' or type(onStop) ~= 'function' then
                    return false, 'START_AND_STOP_REQUIRED'
                end
                if startFn and (startFn ~= onStart or stopFn ~= onStop) then return false, 'ALREADY_BOUND' end
                startFn, stopFn = onStart, onStop
                if A.IsAuthorized() then return startPayload() end
                return true
            end
            function A.Unbind()
                revoke('Offline script disconnected.', 'locked')
                startFn, stopFn = nil, nil
            end
            function A.GetRemainingSeconds() return nil end
            function A.GetState()
                local authorized = A.IsAuthorized()
                local sample, age
                if authorized and lastRequestLatencyMs ~= nil then
                    local now, world = readClock()
                    if now and world == lastResponseWorld and now >= lastResponseTime then
                        sample, age = lastRequestLatencyMs, now - lastResponseTime
                    end
                end
                return {
                    phase = phase, message = message, authorized = authorized,
                    sessionAuthorized = authorized, expiresAt = expiresAt,
                    accessPolicy = "game_session", expiryCheckPolicy = "login_only",
                    periodicRecheck = false, pending = pending ~= nil,
                    linked = startFn ~= nil, restartRequired = restartRequired == true,
                    lastRequestLatencyMs = sample, lastRequestLatencyAgeSeconds = age,
                    latencyScope = "license_http_round_trip"
                }
            end
            return A
        end

        local Core = {Primitives = Primitives, createExpiry = CreateLocalExpiry}
        function Core.new(config, dependencies)
            assert(type(config) == 'table' and type(dependencies) == 'table',
                'License configuration and dependencies required')
            local deps = {}
            for key, value in pairs(dependencies) do deps[key] = value end
            if deps.localExpiry == nil then deps.localExpiry = CreateLocalExpiry(config) end
            return CreateAuth(Primitives, config, deps)
        end
        return Core
    end)()

    local UI={Version="LunarUI.V9.NativeGradient.2"}
    local function member(o,k)
        if o==nil then return nil end
        local ok,v=pcall(function() return o[k] end);if ok then return v end
    end
    local function valid(o)
        if o==nil then return false end
        local ok,v=pcall(slua.isValid,o);return ok and v==true
    end
    local vectorClass=rawget(_G,"FVector2D") or import("Vector2D")
    local colorClass=rawget(_G,"FLinearColor") or import("LinearColor")
    local function vector(x,y) return vectorClass(x,y) end
    local function color(r,g,b,a)
        local function linear(v) v=v/255;if v<=0.04045 then return v/12.92 end;return ((v+0.055)/1.055)^2.4 end
        return colorClass(linear(r),linear(g),linear(b),a or 1)
    end
    local function visibility(w,v)
        local fn=member(w,"SetWidgetVisibility") or member(w,"SetVisibility")
        assert(type(fn)=="function","UI_VISIBILITY_UNAVAILABLE");fn(w,v)
    end
    local function parent()
        local ok,t=pcall(require,"GameLua.Mod.BaseMod.Common.UI.InGameUITools")
        if not ok or type(member(t,"GetMainControlBaseUI"))~="function" then return end
        local found,root=pcall(t.GetMainControlBaseUI);if not found or not valid(root) then return end
        local p=member(root,"CanvasPanel_0");if not valid(p) then p=member(root,"CanvasPanel_42") end
        if valid(p) then return p end
    end
    local function destroy(d)
        if not d then return end
        d.Visible=false
        if d.Event and d.Handle~=nil then pcall(function() d.Event:Remove(d.Handle) end) end
        if valid(d.Container) then pcall(function() d.Container:RemoveFromParent() end) end
        d.Submit=nil;d.Event=nil;d.Handle=nil;d.Container=nil;d.Parent=nil
        d.Input=nil;d.Button=nil;d.Status=nil;d.Title=nil;d.Detail=nil;d.Hint=nil;d.Design=nil;d.Cache=nil
    end
    function UI.Build(kind,key,status,submit)
        local p=parent();if not p then return nil,"UI_NOT_READY" end
        local enums=UEnums.ESlateVisibility
        local passive=enums.SelfHitTestInvisible
        if enums.Visible==nil or passive==nil then return nil,"UI_ENUM_UNAVAILABLE" end
        local welcome=kind=="welcome"
        local W,H=welcome and 600 or 500,welcome and 276 or 248
        local scale=welcome and 0.8 or 1
        pcall(function()
            local v=p:GetCachedGeometry():GetLocalSize()
            if v.X>24 and v.Y>24 then scale=math.min(scale,(v.X-24)/W,(v.Y-24)/H) end
        end)
        local d={Parent=p,Visible=false,Submit=submit,Scale=scale}
        local ok,buildError=pcall(function()
            local function make(class,outer)
                local w=CGame:NewObjectFromPath("/Script/UMG."..class,outer)
                assert(valid(w),"UI_WIDGET_UNAVAILABLE");return w
            end
            d.Container=make("CanvasPanel",p)
            local design=make("CanvasPanel",d.Container);d.Design=design
            local artRoot=design
            local canCache,cache=pcall(make,"InvalidationBox",d.Container)
            if canCache and valid(cache) and type(member(cache,"SetCanCache"))=="function" then
                local attached=pcall(function()cache:AddChild(design);cache:SetCanCache(true);visibility(cache,passive)end)
                if attached then artRoot=cache;d.Cache=cache end
            end
            local artSlot=d.Container:AddChildToCanvas(artRoot)
            artSlot:SetAutoSize(false);artSlot:SetPosition(vector(0,0));artSlot:SetSize(vector(W,H));artSlot:SetZOrder(1)
            visibility(design,passive)
            local function add(w,x,y,ww,hh,z,dynamic)
                local slot=(dynamic and d.Container or design):AddChildToCanvas(w)
                slot:SetAutoSize(false);slot:SetPosition(vector(x,y));slot:SetSize(vector(ww,hh));slot:SetZOrder(z)
                return slot
            end
            local artwork={}
            local function drawRect(x,y,ww,hh,c,z,opacity)
                local w=make("Border",d.Container)
                w:SetBrushColor(colorClass(c.R,c.G,c.B,opacity or .5));visibility(w,passive)
                add(w,x,y,ww,hh,z);return w
            end
            local function rect(x,y,ww,hh,c,z,opacity)
                artwork[#artwork+1]={X=x,Y=y,W=ww,H=hh,C=c,Z=z,A=opacity or .5,Order=#artwork+1}
            end
            local function renderArt()
                table.sort(artwork,function(a,b)
                    if a.Z==b.Z then return a.Order>b.Order end
                    return a.Z>b.Z
                end)
                local covered={}
                local function put(out,x,y,w,h)
                    if w>.00001 and h>.00001 then out[#out+1]={X=x,Y=y,W=w,H=h} end
                end
                for _,shape in ipairs(artwork) do
                    local pieces={{X=shape.X,Y=shape.Y,W=shape.W,H=shape.H}}
                    for _,cover in ipairs(covered) do
                        local nextPieces={}
                        for _,piece in ipairs(pieces) do
                            local x1=math.max(piece.X,cover.X);local y1=math.max(piece.Y,cover.Y)
                            local x2=math.min(piece.X+piece.W,cover.X+cover.W)
                            local y2=math.min(piece.Y+piece.H,cover.Y+cover.H)
                            if x2<=x1 or y2<=y1 then nextPieces[#nextPieces+1]=piece
                            else
                                put(nextPieces,piece.X,piece.Y,piece.W,y1-piece.Y)
                                put(nextPieces,piece.X,y2,piece.W,piece.Y+piece.H-y2)
                                put(nextPieces,piece.X,y1,x1-piece.X,y2-y1)
                                put(nextPieces,x2,y1,piece.X+piece.W-x2,y2-y1)
                            end
                        end
                        pieces=nextPieces;if #pieces==0 then break end
                    end
                    local changed=true
                    while changed do
                        changed=false
                        for i=1,#pieces do
                            local a=pieces[i]
                            for j=i+1,#pieces do
                                local b=pieces[j]
                                local vertical=math.abs(a.X-b.X)<.00001 and math.abs(a.W-b.W)<.00001
                                    and (math.abs(a.Y+a.H-b.Y)<.00001 or math.abs(b.Y+b.H-a.Y)<.00001)
                                local horizontal=math.abs(a.Y-b.Y)<.00001 and math.abs(a.H-b.H)<.00001
                                    and (math.abs(a.X+a.W-b.X)<.00001 or math.abs(b.X+b.W-a.X)<.00001)
                                if vertical or horizontal then
                                    local x,y=math.min(a.X,b.X),math.min(a.Y,b.Y)
                                    a.W=math.max(a.X+a.W,b.X+b.W)-x
                                    a.H=math.max(a.Y+a.H,b.Y+b.H)-y;a.X=x;a.Y=y
                                    table.remove(pieces,j);changed=true;break
                                end
                            end
                            if changed then break end
                        end
                    end
                    for _,piece in ipairs(pieces) do
                        drawRect(piece.X,piece.Y,piece.W,piece.H,shape.C,shape.Z,shape.A)
                    end
                    covered[#covered+1]=shape
                end
                artwork=nil
            end
            local function sample(stops,t,opacity)
                t=math.max(0,math.min(1,t));local a,b,u
                if t<=.5 then a,b,u=stops[1],stops[2],t*2 else a,b,u=stops[2],stops[3],(t-.5)*2 end
                return color(a[1]+(b[1]-a[1])*u,a[2]+(b[2]-a[2])*u,a[3]+(b[3]-a[3])*u,opacity)
            end
            local function panel(x,y,ww,hh,cut,stops,z,columns,opacity)
                columns=math.min(columns,12)
                for i=0,columns-1 do
                    local a=ww*i/columns;local b=ww*(i+1)/columns
                    local inset=math.max(0,cut-math.min(a,ww-b))
                    rect(x+a,y+inset,b-a,hh-inset*2,sample(stops,(i+.5)/columns,opacity),z,opacity)
                end
            end
            local function rail(x,y,ww,hh,stops,z,columns)
                columns=math.min(columns,12)
                for i=0,columns-1 do
                    rect(x+ww*i/columns,y,ww/columns,hh,sample(stops,(i+.5)/columns),z)
                end
            end
            local function line(ax,ay,bx,by,th,c,z)
                local dx,dy=bx-ax,by-ay
                local len=math.sqrt(dx*dx+dy*dy)
                if len<=0 then return end
                local angle
                if dx==0 then angle=dy>=0 and 90 or -90
                else angle=math.atan(dy/dx)*180/math.pi;if dx<0 then angle=angle+180 end end
                local w=drawRect((ax+bx-len)/2,(ay+by-th)/2,len,th,c,z,z>=7 and 1 or .5)
                w:SetRenderTransformPivot(vector(.5,.5));w:SetRenderAngle(angle)
            end
            local slate=import("SlateColor")
            local fontObject
            if slua and type(slua.loadObject)=="function" then
                local loaded,obj=pcall(slua.loadObject,"/Engine/EngineFonts/Roboto.Roboto")
                if loaded and valid(obj) then fontObject=obj end
            end
            local function style(w,size,c,bold)
                local font=member(w,"Font")
                if font then
                    if type(font)=="table" then local copy={};for k,v in pairs(font) do copy[k]=v end;font=copy end
                    font.Size=size
                    if fontObject then font.FontObject=fontObject;font.TypefaceFontName=bold and "Bold" or "Regular" end
                    if font.OutlineSettings then
                        local outline=font.OutlineSettings
                        if type(outline)=="table" then local copy={};for k,v in pairs(outline) do copy[k]=v end;outline=copy end
                        outline.OutlineSize=0;font.OutlineSettings=outline
                    end
                    w:SetFont(font)
                end
                w:SetColorAndOpacity(slate(c))
                pcall(function()w:SetShadowOffset(vector(0,0));w:SetShadowColorAndOpacity(color(0,0,0,0))end)
                pcall(function() w:SetAutoWrapText(true) end)
            end
            local function text(value,x,y,ww,hh,size,c,z,bold,center,dynamic)
                local w=make("TextBlock",d.Container);w:SetText(value);style(w,size,c,bold)
                visibility(w,passive);add(w,x,y,ww,hh,z,dynamic)
                if center then pcall(function() w:SetJustification(1) end) end
                return w
            end
            local frame={{235,43,67},{132,80,46},{21,212,120}}
            local bright={{255,150,159},{241,212,180},{149,255,197}}
            local edge={{124,15,35},{65,51,28},{6,91,48}}
            local body={{255,162,154},{255,239,197},{139,239,176}}
            local header={{141,20,43},{76,48,38},{7,95,53}}
            local gold={{188,108,59},{242,219,164},{114,179,105}}
            local white=color(255,255,255)
            local forest=color(10,48,26)
            local burgundy=color(86,20,35)
            panel(6,6,W-12,H-12,10,body,2,24,.5)
            rail(13,0,W-26,6,frame,3,24)
            rail(13,H-6,W-26,6,frame,3,24)
            rect(0,13,6,H-26,color(235,43,67),3)
            rect(W-6,13,6,H-26,color(21,212,120),3)
            rail(13,1,W-26,1.5,bright,3,24)
            rail(13,H-3,W-26,1.5,edge,3,24)
            rect(1,13,1.5,H-26,color(255,141,154),3)
            rect(W-3,13,1.5,H-26,color(142,255,193),3)
            for _,s in ipairs({{1,13,13,1},{1,H-13,13,H-1}}) do line(s[1],s[2],s[3],s[4],2,color(255,159,166),3) end
            for _,s in ipairs({{W-13,1,W-1,13},{W-13,H-1,W-1,H-13}}) do line(s[1],s[2],s[3],s[4],2,color(155,255,200),3) end
            panel(10,10,W-20,65,16,gold,4,24,1)
            panel(13,13,W-26,59,14,header,5,32,1)
            if welcome then
                d.Title=text("Welcome to @Black_Toxic000 Lua mod",24,22,W-48,42,19,white,7,true,true)
                local pw=math.min(340,W-72);local px=(W-pw)/2
                panel(px,99,pw,51,12,gold,4,16)
                panel(px+3,102,pw-6,45,10,{{179,29,52},{231,73,87},{178,26,47}},5,20)
                d.Detail=text("Kill limit 8-10",px+16,109,pw-32,34,23,white,7,true,true)
                d.Hint=text("Play smart and avoid report",30,165,W-60,32,17,forest,7,true,true)
            else
                d.Title=text("Black_Toxic000",22,15,W-44,31,24,white,7,true,true)
                text("LOGIN",22,45,W-44,21,12,white,7,true,true)
                line(W/2-118,56,W/2-47,56,1,color(251,244,228),7)
                line(W/2+47,56,W/2+118,56,1,color(251,244,228),7)
                text("LOGIN KEY",22,82,W-44,20,13,burgundy,7,true,false)
                rail(27,104,W-54,2,gold,4,24)
                rail(27,143,W-54,2,gold,4,24)
                rect(20,111,2,27,color(188,108,59),4)
                rect(W-22,111,2,27,color(114,179,105),4)
                line(20,111,27,104,2,color(242,219,164),4)
                line(W-27,104,W-20,111,2,color(242,219,164),4)
                line(20,138,27,145,2,color(242,219,164),4)
                line(W-27,145,W-20,138,2,color(242,219,164),4)
                d.Input=make("EditableTextBox",d.Container)
                d.Input:SetText(key or "")
                local fg=forest;local bg=color(255,244,216,0)
                local inputStyle=member(d.Input,"WidgetStyle")
                if inputStyle then
                    if type(inputStyle)=="table" then local copy={};for k,v in pairs(inputStyle) do copy[k]=v end;inputStyle=copy end
                    local inputFont=member(inputStyle,"Font")
                    if inputFont then
                        if type(inputFont)=="table" then local copy={};for k,v in pairs(inputFont) do copy[k]=v end;inputFont=copy end
                        inputFont.Size=17
                        if fontObject then inputFont.FontObject=fontObject;inputFont.TypefaceFontName="Regular" end
                        inputStyle.Font=inputFont
                    end
                    inputStyle.ForegroundColor=slate(fg);inputStyle.ReadOnlyForegroundColor=slate(fg)
                    for _,name in ipairs({"BackgroundImageNormal","BackgroundImageHovered","BackgroundImageFocused","BackgroundImageReadOnly"}) do
                        local brush=member(inputStyle,name)
                        if brush then
                            if type(brush)=="table" then local copy={};for k,v in pairs(brush) do copy[k]=v end;brush=copy end
                            brush.TintColor=slate(bg);inputStyle[name]=brush
                        end
                    end
                    d.Input.WidgetStyle=inputStyle
                else
                    local inputFont=member(d.Input,"Font")
                    if inputFont then
                        if type(inputFont)=="table" then local copy={};for k,v in pairs(inputFont) do copy[k]=v end;inputFont=copy end
                        inputFont.Size=17;d.Input.Font=inputFont
                    end
                    d.Input.ForegroundColor=fg;d.Input.BackgroundColor=bg
                end
                local setForeground=member(d.Input,"SetForegroundColor")
                if type(setForeground)=="function" then setForeground(d.Input,fg) end
                pcall(function() d.Input:SetHintText("Enter your key") end)
                visibility(d.Input,enums.Visible);add(d.Input,23,107,W-46,35,8,true)
                d.Hint=text("Your key is saved automatically",22,149,W-44,19,11,burgundy,7,false,false)
                d.Status=text(status or "Enter your key",22,170,W-44,23,11,burgundy,8,false,false,true)
            end
            local button=make("Button",d.Container);d.Button=button
            local by=welcome and 212 or 201;local bh=welcome and 42 or 34
            local bw=welcome and 202 or 190;local bx=(W-bw)/2
            panel(bx-4,by-3,bw+8,bh+6,9,gold,4,16)
            panel(bx,by,bw,bh,8,{{0,112,51},{1,149,68},{0,99,46}},5,16)
            pcall(function() button:SetBackgroundColor(color(255,255,255,0)) end)
            visibility(button,enums.Visible)
            local label=make("TextBlock",button);label:SetText("OK");style(label,17,white,true);visibility(label,passive)
            local labelSlot=button:AddChild(label)
            pcall(function() labelSlot:SetHorizontalAlignment(2);labelSlot:SetVerticalAlignment(2) end)
            add(button,bx,by,bw,bh,9,true)
            d.Event=button.OnClicked
            d.Handle=d.Event:Add(function()
                if not d.Visible or d.Busy then return end
                if welcome then
                    destroy(d);d.Dismissed=true
                    local l=_G.LunarLoginRuntime;if l and l.WelcomeUI==d then l.WelcomeUI=nil end
                    return
                end
                local okRead,k=pcall(function() return d.Input:GetText() end)
                if not okRead or type(k)~="string" then return end
                k=k:match("^%s*(.-)%s*$")
                if #k==0 or #k>512 then d.Status:SetText("Enter a valid key");return end
                if d.Submit then d.Submit(k) end
            end)
            renderArt()
            local slot=p:AddChildToCanvas(d.Container);slot:SetAutoSize(false);slot:SetSize(vector(W,H));slot:SetZOrder(9200)
            local anchors=slot:GetAnchors();anchors.Minimum=vector(.5,.5);anchors.Maximum=vector(.5,.5)
            slot:SetAnchors(anchors);slot:SetAlignment(vector(.5,.5));slot:SetPosition(vector(0,0))
            d.Container:SetRenderTransformPivot(vector(.5,.5));d.Container:SetRenderScale(vector(scale,scale))
            visibility(d.Container,passive)
        end)
        if not ok then UI.LastBuildError=tostring(buildError);destroy(d);return nil,"UI_BUILD_UNAVAILABLE" end
        UI.LastBuildError=nil
        d.Visible=true;return d
    end
    _G.LunarUIAssetCache=nil

    local existing=_G.LunarLoginRuntime
    if existing and existing.UIFactory and existing.UIFactory.Version~=UI.Version
        and existing.Scope==femaleLicenseCore.Primitives.md5(femaleLicenseConfig.url.."\0"..femaleLicenseConfig.game.."\0"..femaleLicenseConfig.secret) then
        local visibleWelcome=existing.WelcomeUI and existing.WelcomeUI.Visible
        if existing.DestroyUI then existing.DestroyUI() end
        existing.UIFactory.Build=UI.Build;existing.UIFactory.Version=UI.Version
        if visibleWelcome then existing.WelcomeShown=false end
        existing.NeedsUpdate=true
    end

    local function hex(s) return (s:gsub('.',function(c) return string.format('%02x',string.byte(c)) end)) end
    local function unhex(s)
        if type(s)~="string" or #s>1024 or #s%2~=0 or s:find('[^%x]') then return nil end
        return (s:gsub('..',function(v) return string.char(tonumber(v,16)) end))
    end

    local current=_G.LunarLoginRuntime
    local expectedScope=femaleLicenseCore.Primitives.md5(femaleLicenseConfig.url.."\0"..femaleLicenseConfig.game.."\0"..femaleLicenseConfig.secret)
    if not current or current.Scope~=expectedScope then
        if current and current.DestroyUI then current.DestroyUI() end
        local L={Authorized=false,Pending=false,NeedsUpdate=true,WelcomeShown=false,
            Key="",Seed="",Scope=expectedScope,StorageVersion=1,Status="Enter your key",Diagnostics={HTTP=0,DeviceReads=0}}
        _G.LunarLoginRuntime=L
        L.UIFactory=UI
        local paths=g_Black_Toxic000_ESPSettingsPaths()
        for i,path in ipairs(paths) do paths[i]=path:gsub("Black_Toxic000_UMG_ESP_settings.lua$","Black_Toxic000_LOGIN_V7_settings.lua") end
        local function loginPath(featurePath)
            if type(featurePath)~="string" then return nil end
            local prefix=featurePath:match("^(.*[/\\])[^/\\]+$")
            return (prefix or "").."Black_Toxic000_LOGIN_V7_settings.lua"
        end
        local function identityPath(path)
            return path:gsub("Black_Toxic000_LOGIN_V7_settings%.lua$","Black_Toxic000_DEVICE_V1_settings.lua")
        end
        local function digest(key,seed)
            return femaleLicenseCore.Primitives.md5("LUNAR-DEVICE-1\0"..L.Scope.."\0"..key.."\0"..seed)
        end
        local function readRecord(path,identity)
            if not (io and type(io.open)=="function") then return nil,"unreadable" end
            local ok,file,reason,code=pcall(io.open,path,"r")
            if not ok then return nil,"unreadable" end
            if not file then
                local text=type(reason)=="string" and reason:lower() or ""
                if reason==nil or code==2 or text:find("no such file",1,true)
                    or text:find("not found",1,true) or text:find("does not exist",1,true) then
                    return nil,"missing"
                end
                return nil,"unreadable"
            end
            local good,data=pcall(function() return file:read(4097) end)
            pcall(function() file:close() end)
            if not good or type(data)~="string" then return nil,"unreadable" end
            if #data>4096 then return nil,"invalid" end
            local scope=data:match('%f[%w_]Scope%s*=%s*"([%x]+)"')
            if scope and scope~=L.Scope then return nil,"other_scope" end
            if scope~=L.Scope then return nil,"invalid" end
            local key=unhex(data:match('%f[%w_]KeyHex%s*=%s*"([^"]*)"'))
            local seed=unhex(data:match('%f[%w_]SeedHex%s*=%s*"([^"]*)"'))
            if key==nil or seed==nil or #seed==0 or #seed>512 then return nil,"invalid" end
            local check=data:match('%f[%w_]Check%s*=%s*"([%x]+)"')
            local version=data:match('%f[%w_]Version%s*=%s*(%d+)')
            if identity or check or version then
                if version~="1" or check~=digest(key,seed) then return nil,"invalid" end
            end
            return {Key=key,Seed=seed,Path=path,Identity=identity,Checked=version=="1"},"valid"
        end
        local function candidates()
            local list,seen={},{}
            local function add(path)
                if type(path)=="string" and not seen[path] then seen[path]=true;list[#list+1]=path end
            end
            add(L.Path);add(L.PreferredPath)
            for _,path in ipairs(paths) do add(path) end
            return list
        end
        local function recover()
            if L.IdentityPinned then return true end
            local identities,legacy,issues={},{},{}
            local function collect(base,path,identity)
                local record,state=readRecord(path,identity)
                if record then
                    record.Base=base
                    local list=identity and identities or legacy;list[#list+1]=record
                elseif state=="invalid" or (state=="unreadable" and base==L.PreferredPath) then
                    issues[#issues+1]=state
                end
            end
            for _,base in ipairs(candidates()) do
                local device=identityPath(base)
                collect(base,device,true);collect(base,device..".bak",true)
                collect(base,base,false);collect(base,base..".bak",false)
            end
            local list=#identities>0 and identities or legacy
            local first=list[1]
            if first then
                for _,record in ipairs(list) do
                    if record.Seed~=first.Seed then
                        L.IdentityError="DEVICE_CACHE_CONFLICT";L.Diagnostics.Identity="conflict";return false
                    end
                end
                L.Seed=first.Seed;L.Key=first.Key;L.Path=first.Base
                if L.Key=="" then
                    for _,record in ipairs(list) do
                        if record.Key~="" then L.Key=record.Key;break end
                    end
                end
                if L.Key=="" then
                    for _,record in ipairs(legacy) do
                        if record.Seed==L.Seed and record.Key~="" then L.Key=record.Key;break end
                    end
                end
                L.IdentityPinned=true;L.IdentityPersisted=true;L.HasIdentityRecord=first.Identity
                L.IdentityError=nil;L.Dirty=true
                L.Diagnostics.Identity=first.Identity and "restored" or "legacy_migration"
                return true
            end
            if #issues>0 then
                L.IdentityError="DEVICE_CACHE_RECOVERY_REQUIRED";L.Diagnostics.Identity="recovery_required";return false
            end
            L.IdentityError=nil;L.Diagnostics.Identity="new_install";return true
        end
        local function payload(key,seed)
            return 'return { Version = 1, Scope = "'..L.Scope..'", KeyHex = "'..hex(key)
                ..'", SeedHex = "'..hex(seed)..'", Check = "'..digest(key,seed)..'" }'
        end
        local function verifiedWrite(path,identity,key,seed,data)
            local current,state=readRecord(path,identity)
            if current and current.Checked and current.Seed==seed and current.Key==key then return true end
            if state=="unreadable" or state=="other_scope" then return false end
            if current and current.Seed~=seed and (identity or not L.HasIdentityRecord) then return false end
            local ok=g_Black_Toxic000_ESPWriteSettings(path,data)
            if not ok then return false end
            local result=readRecord(path,identity)
            return result~=nil and result.Checked and result.Seed==seed and result.Key==key
        end
        L.Save=function()
            if L.Seed=="" or L.IdentityError then return false end
            local key=L.AttemptKey or L.Key
            local data=payload(key,L.Seed)
            local preferred=candidates()
            for _,base in ipairs(preferred) do
                local device=identityPath(base)
                local old,oldState=readRecord(base,false)
                local current,currentState=readRecord(device,true)
                if oldState~="unreadable" and currentState~="unreadable"
                    and oldState~="other_scope" and currentState~="other_scope"
                    and (not old or old.Seed==L.Seed or L.HasIdentityRecord)
                    and (not current or current.Seed==L.Seed) then
                    local a=verifiedWrite(device,true,key,L.Seed,data)
                    local b=verifiedWrite(device..".bak",true,key,L.Seed,data)
                    local c=verifiedWrite(base,false,key,L.Seed,data)
                    local d=verifiedWrite(base..".bak",false,key,L.Seed,data)
                    if (a or b) and ((a and b) or c or d) then
                        L.Path=base;L.Key=key;L.IdentityPinned=true;L.IdentityPersisted=true;L.HasIdentityRecord=true
                        L.IdentityError=nil;L.Dirty=not (a and b and c and d)
                        L.SaveRetryAt=L.Dirty and (os.time()+30) or nil
                        L.SaveError=L.Dirty and "Device backup repair pending" or nil
                        L.Diagnostics.Identity=L.Dirty and "backup_pending" or "saved"
                        return true
                    end
                end
            end
            L.Dirty=true;L.SaveRetryAt=os.time()+30
            L.SaveError="Device cache could not be verified";L.Diagnostics.Identity="save_failed"
            return false
        end
        L.BindSettingsPath=function(featurePath)
            L.PreferredPath=loginPath(featurePath)
            if not L.IdentityPinned then recover() end
            if L.Seed~="" and not L.IdentityError and (L.Dirty or not L.IdentityPersisted) then L.Save() end
        end
        L.EnsureIdentity=function()
            if not L.IdentityPinned then
                L.Seed=""
                assert(recover(),L.IdentityError or "DEVICE_CACHE_RECOVERY_REQUIRED")
            end
            if L.Seed=="" then
                L.Diagnostics.DeviceReads=L.Diagnostics.DeviceReads+1
                local id=nil
                pcall(function()
                    if Client and Client.GetPhoneDeviceID then
                        id=Client.GetPhoneDeviceID()
                    end
                end)
                if not id or type(id)~="string" or #id==0 then
                    pcall(function()
                        if DeviceID and DeviceID.GetDeviceID then
                            id=DeviceID.GetDeviceID()
                        end
                    end)
                end
                if not id or type(id)~="string" or #id==0 then
                    pcall(function()
                        if _G.GetFakeDeviceId then
                            id=_G.GetFakeDeviceId()
                        end
                    end)
                end
                if not id or type(id)~="string" or #id==0 then
                    id="fallback-"..tostring(L.Scope)
                end
                if type(id)~="string" or #id>512 then
                    id="fallback-"..tostring(L.Scope)
                end
                L.Seed=id
            end
            local saved=L.Save()
            assert(saved or L.IdentityPersisted,"DEVICE_CACHE_SAVE_FAILED")
        end
        recover()
        L.DestroyUI=function() destroy(L.LoginUI);destroy(L.WelcomeUI);L.LoginUI=nil;L.WelcomeUI=nil end
        local function wake()
            local f=_G.LunarFeatures;if f and f.Wake and not f.Token.Stopped then f.Wake() end
        end
        L.Core=femaleLicenseCore
        L.Auth=femaleLicenseCore.new(femaleLicenseConfig,{
            clock=function() local t=os.time();return t,L.Scope end,
            wall=function() return os.time() end,
            serial=function(key)
                L.EnsureIdentity()
                return femaleLicenseCore.Primitives.name_uuid('female-LUA-V1\0'..key..'\0'..L.Seed)
            end,
            decode=function(raw) local json=require("common.json_util");return json.decode(raw) end,
            post=function(url,headers,body,callback,timeout)
                local http=ModuleManager.GetModule(ModuleManager.CommonModuleConfig.http_manager)
                L.Diagnostics.HTTP=L.Diagnostics.HTTP+1
                return http:Post(url,headers,body,nil,callback,timeout)
            end,
            status=function(message,phase)
                L.Status=message;L.Pending=phase=="pending"
                if phase=="active" then
                    L.Authorized=true;L.Key=L.AttemptKey or L.Key;L.Save()
                    destroy(L.LoginUI);L.LoginUI=nil
                else L.Authorized=false end
                L.NeedsUpdate=true
                local d=L.LoginUI
                if d then
                    if d.StatusText~=message then d.Status:SetText(message);d.StatusText=message end
                    if d.Busy~=L.Pending then
                        d.Busy=L.Pending
                        pcall(function() d.Input:SetIsEnabled(not L.Pending);d.Button:SetIsEnabled(not L.Pending) end)
                    end
                end
                wake()
            end
        })
        L.Authorized=L.Auth.IsAuthorized()
        L.Login=function(key)
            if L.Authorized or L.Pending then return false end
            L.AttemptKey=type(key)=="string" and key:match("^%s*(.-)%s*$") or ""
            local ok,result=pcall(L.Auth.Login,L.AttemptKey)
            if not ok then L.Status="Login could not start";L.Pending=false;L.NeedsUpdate=true;wake();return false end
            return result
        end
        L.Logout=function()
            L.Auth.Logout();L.Authorized=false;L.DestroyUI();L.NeedsUpdate=true;wake()
        end
        L.Update=function()
            if L.Pending then L.Auth.Tick() end
            if L.Dirty and (not L.SaveRetryAt or os.time()>=L.SaveRetryAt or os.time()<L.SaveRetryAt-30) then L.Save() end
            if L.Authorized then
                if not L.WelcomeShown then
                    local d=UI.Build("welcome")
                    if d then L.WelcomeUI=d;L.WelcomeShown=true end
                end
                L.NeedsUpdate=not L.WelcomeShown or L.Dirty
                return
            end
            local p=parent()
            if L.LoginUI and (not valid(L.LoginUI.Container) or p~=L.LoginUI.Parent) then destroy(L.LoginUI);L.LoginUI=nil end
            if not L.LoginUI then
                local d=UI.Build("login",L.Key,L.Status,L.Login)
                if d then
                    d.Busy=L.Pending;d.StatusText=L.Status;L.LoginUI=d
                    pcall(function() d.Input:SetIsEnabled(not L.Pending);d.Button:SetIsEnabled(not L.Pending) end)
                end
            end
            L.NeedsUpdate=true
        end
    end

    -- ============================================================
    -- GLOBAL API
    -- ============================================================
    _G.femaleLicenseLogin=function(key) return _G.LunarLoginRuntime.Login(key) end
    _G.femaleLicenseLogout=function() return _G.LunarLoginRuntime.Logout() end
    _G.femaleLicenseStatus=function()
        local l=_G.LunarLoginRuntime
        return {authorized=l.Authorized,pending=l.Pending,message=l.Status,
            periodicRecheck=false,expiryCheckPolicy="login_only",saveOK=not l.Dirty,identityState=l.Diagnostics.Identity}
    end

    -- ============================================================
    -- 🔥 CRITICAL FIX — LOGIN UI TICKER
    -- This is what makes the login page actually appear.
    -- Without this, L.Update() is never called and login page
    -- never gets built. THIS WAS THE BUG.
    -- ============================================================
    if not _G._LunarLoginTickerActive then
        _G._LunarLoginTickerActive = true
        local function StartLoginTicker()
            local ok = pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerLoop then
                    t.AddTimerLoop(0, function()
                        local l = _G.LunarLoginRuntime
                        if l and l.Update then
                            pcall(l.Update)
                        end
                    end, -1, 0.3)
                    return true
                end
                return false
            end)
            if not ok then
                pcall(function()
                    local t = require("common.time_ticker")
                    if t and t.AddTimerOnce then
                        t.AddTimerOnce(1.0, StartLoginTicker)
                    end
                end)
            end
        end
        StartLoginTicker()
    end
end
-- ============================================================================
-- END LOGIN SYSTEM
-- ============================================================================






-- ============================================================
-- SMALL SCOPE — Toggle: HEADSHOT Tab → "Small Scope"
-- Permission: _G.LexusConfig.SmallScope
-- Applies scoped camera values to ScopingSpringArm
-- ============================================================
do
    local _ss = {
        arm      = nil,
        orig     = {},
        applied  = false,
        lastLog  = 0,
    }

    -- ⭐ TARGET VALUES (from user's dump)
    local SMALL_SCOPE = {
        SpringArmLegnth        = 6700,   -- (typo preserved — game me aisa hi hai)
        SpringArmLength        = 6700,   -- safe alias
        TargetArmLength        = 17,
        CameraRotationLagSpeed = 0,
    }

    local function Lg(msg)
        local now = os.clock()
        if (now - _ss.lastLog) > 3 then
            _ss.lastLog = now
            Log("[SS] " .. tostring(msg))
        end
    end

    local function GetLocalChar()
        local ch = nil
        pcall(function()
            local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
            if pc and slua.isValid(pc) then ch = pc:GetPlayerCharacterSafety() end
        end)
        return ch
    end

    -- ============================================================
    -- FIND ScopingSpringArm (multi-fallback)
    -- ============================================================
    local function FindScopeArm(ch)
        if not (ch and slua.isValid(ch)) then return nil end
        local arm = nil

        -- Property paths
        local names = {
            "ScopingSpringArm_GEN_VARIABLE",
            "ScopingSpringArm",
            "ScopeSpringArm",
            "ScopeArm",
            "AimSpringArm",
        }
        for _, name in ipairs(names) do
            pcall(function()
                local a = ch[name]
                if a and slua.isValid(a) then arm = a end
            end)
            if arm then break end
        end

        -- Class scan fallback
        if not arm then
            pcall(function()
                local SpringArmClass = import("SpringArmComponent")
                if SpringArmClass and ch.GetComponentsByClass then
                    local comps = ch:GetComponentsByClass(SpringArmClass)
                    if comps then
                        local n = (type(comps.Num) == "function") and comps:Num() or 0
                        for i = 0, n - 1 do
                            local c = comps:Get(i)
                            if c and slua.isValid(c) then
                                local name = tostring(c):lower()
                                if name:find("scop") or name:find("aim") then
                                    arm = c
                                    break
                                end
                            end
                        end
                    end
                end
            end)
        end

        return arm
    end

    -- ============================================================
    -- CACHE ORIGINAL VALUES
    -- ============================================================
    local function CacheOriginals(arm)
        _ss.orig = {}
        pcall(function() _ss.orig.SpringArmLegnth        = tonumber(arm.SpringArmLegnth) end)
        pcall(function() _ss.orig.SpringArmLength        = tonumber(arm.SpringArmLength) end)
        pcall(function() _ss.orig.TargetArmLength        = tonumber(arm.TargetArmLength) end)
        pcall(function() _ss.orig.CameraRotationLagSpeed = tonumber(arm.CameraRotationLagSpeed) end)
    end

    -- ============================================================
    -- APPLY SMALL SCOPE VALUES
    -- ============================================================
    local function Apply(arm)
        if not (arm and slua.isValid(arm)) then return end

        pcall(function() arm.SpringArmLegnth        = SMALL_SCOPE.SpringArmLegnth end)
        pcall(function() arm.SpringArmLength        = SMALL_SCOPE.SpringArmLength end)
        pcall(function() arm.TargetArmLength        = SMALL_SCOPE.TargetArmLength end)
        pcall(function() arm.CameraRotationLagSpeed = SMALL_SCOPE.CameraRotationLagSpeed end)

        -- ShoulderLeftCameraData — try struct fields generically
        pcall(function()
            local sld = arm.ShoulderLeftCameraData
            if sld then
                pcall(function() sld.TargetArmLength        = SMALL_SCOPE.TargetArmLength end)
                pcall(function() sld.CameraRotationLagSpeed = SMALL_SCOPE.CameraRotationLagSpeed end)
            end
        end)
    end

    -- ============================================================
    -- RESTORE ORIGINAL VALUES
    -- ============================================================
    local function Restore()
        local arm = _ss.arm
        if arm and slua.isValid(arm) and _ss.orig then
            pcall(function()
                if _ss.orig.SpringArmLegnth ~= nil then
                    arm.SpringArmLegnth = _ss.orig.SpringArmLegnth
                end
            end)
            pcall(function()
                if _ss.orig.SpringArmLength ~= nil then
                    arm.SpringArmLength = _ss.orig.SpringArmLength
                end
            end)
            pcall(function()
                if _ss.orig.TargetArmLength ~= nil then
                    arm.TargetArmLength = _ss.orig.TargetArmLength
                end
            end)
            pcall(function()
                if _ss.orig.CameraRotationLagSpeed ~= nil then
                    arm.CameraRotationLagSpeed = _ss.orig.CameraRotationLagSpeed
                end
            end)

            -- Restore ShoulderLeftCameraData struct too
            pcall(function()
                local sld = arm.ShoulderLeftCameraData
                if sld then
                    if _ss.orig.TargetArmLength ~= nil then
                        pcall(function() sld.TargetArmLength = _ss.orig.TargetArmLength end)
                    end
                    if _ss.orig.CameraRotationLagSpeed ~= nil then
                        pcall(function() sld.CameraRotationLagSpeed = _ss.orig.CameraRotationLagSpeed end)
                    end
                end
            end)
        end

        _ss.arm     = nil
        _ss.orig    = {}
        _ss.applied = false
        Lg("Restored")
    end

    -- ============================================================
    -- MAIN TICK — permission-gated by _G.LexusConfig.SmallScope
    -- ============================================================
    local function SmallScopeTick()
        local cfg = _G.LexusConfig
        if not cfg then return end

        -- ⭐ Button OFF → restore
        if not cfg.SmallScope then
            if _ss.applied then Restore() end
            return
        end

        -- ⭐ Button ON → apply
        local ch = GetLocalChar()
        if not (ch and slua.isValid(ch)) then
            if _ss.applied then Restore() end
            return
        end

        -- Find arm (cache)
        local arm = _ss.arm
        if not (arm and slua.isValid(arm)) then
            arm = FindScopeArm(ch)
            if arm then
                _ss.arm = arm
                CacheOriginals(arm)
                Lg("Arm found — applying Small Scope")
            end
        end

        if not (arm and slua.isValid(arm)) then return end

        Apply(arm)
        _ss.applied = true
    end

    -- ============================================================
    -- TICKER (0.05s = 20 FPS)
    -- ============================================================
    local function StartTicker()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(SmallScopeTick) end, -1, 0.05)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then
                    t.AddTimerOnce(1.0, StartTicker)
                end
            end)
        end
    end
    StartTicker()

    -- ============================================================
    -- EXPORTS (compatible with ResetAllToggles in main file)
    -- ============================================================
    _G._SmallScopeCleanup = Restore
    _G._SmallScopeTick    = SmallScopeTick

    Log("[SMALL SCOPE] Loaded — toggle: HEADSHOT → Small Scope")
end
-- ============================================================
-- END SMALL SCOPE
-- ============================================================




-- ============================================================
-- LOGIN COMBINED (XLOX) — Guest + Twitter + Facebook + WhatsApp discard
_G.WelcomeShown = false

function _G.TryShowWelcome()
    pcall(function()
        if not _G.WelcomeShown then
            ShowNotice("@WhySoXlox")
            _G.WelcomeShown = true
        end
    end)
end

pcall(function()
    require("common.time_ticker").AddTimer(15, function()
        pcall(_G.TryShowWelcome)
    end)
end)

print("[GUEST LOGIN] Active!")
print("[GUEST LOGIN] Guest Login Feature Ready!")



//@WhySoXlox
-- ============================================================
-- FIX X (TWITTER) LOGIN ISSUE @Whysoxlox
-- ============================================================
pcall(function()
    local logic_imsdk_deeplink_login = require("client.logic.login.logic_imsdk_deeplink_login")
    
    if not logic_imsdk_deeplink_login then
        return
    end
    
    local BP_ENUM_PLAYFORM_TWITTER = BP_ENUM_PLAYFORM_TWITTER or 42
    local BP_ENUM_IMSDK_CHANNEL_TWITTER = BP_ENUM_IMSDK_CHANNEL_TWITTER or 35
    
    local originalLoginViaSystemWebview = logic_imsdk_deeplink_login.LoginViaSystemWebview
    if originalLoginViaSystemWebview then
        logic_imsdk_deeplink_login.LoginViaSystemWebview = function(self, loginType)
            if loginType == BP_ENUM_PLAYFORM_TWITTER then
                return false
            end
            return originalLoginViaSystemWebview(self, loginType)
        end
    end
    
    local originalBindViaSystemWebview = logic_imsdk_deeplink_login.BindViaSystemWebview
    if originalBindViaSystemWebview then
        logic_imsdk_deeplink_login.BindViaSystemWebview = function(self, loginType)
            if loginType == BP_ENUM_IMSDK_CHANNEL_TWITTER then
                return false
            end
            return originalBindViaSystemWebview(self, loginType)
        end
    end
    
    local logic_imsdk_interface = require("client.logic.login.logic_imsdk_interface")
    if logic_imsdk_interface then
        local originalIMSDKLogin = logic_imsdk_interface.Login
        if originalIMSDKLogin then
            logic_imsdk_interface.Login = function(self, loginType, extraJson, skipLocalCacheCheck)
                local IMSDKHelper = import("IMSDKHelper")
                if IMSDKHelper then
                    local IMSDKHelperInstance = IMSDKHelper.GetInstance()
                    if IMSDKHelperInstance then
                        local imsdkLoginChannelId = IMSDKHelperInstance:ConvertTConndChannel2IMSDKChannel(loginType)
                        if loginType == BP_ENUM_PLAYFORM_TWITTER or imsdkLoginChannelId == BP_ENUM_IMSDK_CHANNEL_TWITTER then
                            IMSDKHelperInstance:SetMSDKConfig({IMSDK_TWITTER_LOGIN_USING_WEB = "false"}, false)
                        end
                    end
                end
                return originalIMSDKLogin(self, loginType, extraJson, skipLocalCacheCheck)
            end
        end
    end
    
    local IMSDKHelper = import("IMSDKHelper")
    if IMSDKHelper then
        local IMSDKHelperInstance = IMSDKHelper.GetInstance()
        if IMSDKHelperInstance then
            local originalSetMSDKConfig = IMSDKHelperInstance.SetMSDKConfig
            if originalSetMSDKConfig then
                IMSDKHelperInstance.SetMSDKConfig = function(self, config, bSave)
                    if config and config.IMSDK_TWITTER_LOGIN_USING_WEB then
                        config.IMSDK_TWITTER_LOGIN_USING_WEB = "false"
                    end
                    return originalSetMSDKConfig(self, config, bSave)
                end
            end
            
            local originalOriginalLogin = IMSDKHelperInstance.OriginalLogin
            if originalOriginalLogin then
                IMSDKHelperInstance.OriginalLogin = function(self, extraJson, permissions, skipLocalCacheCheck)
                    local currentChannel = self:GetChannel()
                    if currentChannel and (string.lower(currentChannel) == "twitter" or currentChannel == "TWITTER") then
                        self:SetMSDKConfig({IMSDK_TWITTER_LOGIN_USING_WEB = "false"}, false)
                    end
                    return originalOriginalLogin(self, extraJson, permissions, skipLocalCacheCheck)
                end
            end
        end
    end
end)


-- ============================================================
-- FIX FACEBOOK LOGIN ISSUE (FORCE NATIVE / APK LOGIN)//@WhySoXlox
-- ============================================================
-- ============================================================
-- FACEBOOK FIX - WEB FALLBACK (key hash error bypass)@WhySoXlox
-- ============================================================
pcall(function()
    local BP_ENUM_PLAYFORM_BGBG = BP_ENUM_PLAYFORM_BGBG or 2
    local BP_ENUM_IMSDK_CHANNEL_FACEBOOK = BP_ENUM_IMSDK_CHANNEL_FACEBOOK or 1

    local logic_imsdk_interface = require("client.logic.login.logic_imsdk_interface")
    if logic_imsdk_interface then
        local originalIMSDKLoginFB = logic_imsdk_interface.Login
        if originalIMSDKLoginFB then
            logic_imsdk_interface.Login = function(self, loginType, extraJson, skipLocalCacheCheck)
                local IMSDKHelper = import("IMSDKHelper")
                if IMSDKHelper then
                    local IMSDKHelperInstance = IMSDKHelper.GetInstance()
                    if IMSDKHelperInstance then
                        local imsdkLoginChannelId = IMSDKHelperInstance:ConvertTConndChannel2IMSDKChannel(loginType)
                        if imsdkLoginChannelId == BP_ENUM_IMSDK_CHANNEL_FACEBOOK or loginType == BP_ENUM_PLAYFORM_BGBG then
                            -- WEB PE FORCE KARO (native nahi)
                            IMSDKHelperInstance:SetMSDKConfig({IMSDK_FACEBOOK_LOGIN_USING_WEB = "true"}, false)
                        end
                    end
                end
                return originalIMSDKLoginFB(self, loginType, extraJson, skipLocalCacheCheck)
            end
        end
    end

    local IMSDKHelper = import("IMSDKHelper")
    if IMSDKHelper then
        local IMSDKHelperInstance = IMSDKHelper.GetInstance()
        if IMSDKHelperInstance then
            local originalSetMSDKConfigFB = IMSDKHelperInstance.SetMSDKConfig
            if originalSetMSDKConfigFB then
                IMSDKHelperInstance.SetMSDKConfig = function(self, config, bSave)
                    if config and config.IMSDK_FACEBOOK_LOGIN_USING_WEB then
                        config.IMSDK_FACEBOOK_LOGIN_USING_WEB = "true"  -- TRUE karo, FALSE nahi
                    end
                    return originalSetMSDKConfigFB(self, config, bSave)
                end
            end
        end
    end
end)


-- ============================================================
-- DISCARD WHATSAPP LOGIN
pcall(function()
    local function _is_whatsapp(value)
        return string.lower(tostring(value or "")):find("whatsapp", 1, true) ~= nil
    end

    local logic_imsdk_interface = require("client.logic.login.logic_imsdk_interface")
    if logic_imsdk_interface then
        local originalLoginWA = logic_imsdk_interface.Login
        if originalLoginWA then
            logic_imsdk_interface.Login = function(self, loginType, extraJson, skipLocalCacheCheck)
                if _is_whatsapp(loginType) then
                    return false
                end
                return originalLoginWA(self, loginType, extraJson, skipLocalCacheCheck)
            end
        end
    end

    local logic_imsdk_deeplink_login = require("client.logic.login.logic_imsdk_deeplink_login")
    if logic_imsdk_deeplink_login then
        local originalLoginViaSystemWebviewWA = logic_imsdk_deeplink_login.LoginViaSystemWebview
        if originalLoginViaSystemWebviewWA then
            logic_imsdk_deeplink_login.LoginViaSystemWebview = function(self, loginType)
                if _is_whatsapp(loginType) then
                    return false
                end
                return originalLoginViaSystemWebviewWA(self, loginType)
            end
        end
        local originalBindViaSystemWebviewWA = logic_imsdk_deeplink_login.BindViaSystemWebview
        if originalBindViaSystemWebviewWA then
            logic_imsdk_deeplink_login.BindViaSystemWebview = function(self, loginType)
                if _is_whatsapp(loginType) then
                    return false
                end
                return originalBindViaSystemWebviewWA(self, loginType)
            end
        end
    end
end)


-- ============================================================
-- GUEST LOGIN ONLY MOD (original / unchanged)
-- ============================================================

local function XLOXLog(msg)
    pcall(print, "[XLOX] " .. tostring(msg))
end

_G.XLOXLog = XLOXLog

local function _XLOX_append_native_log(msg)
    local logs = rawget(_G, "__XLOX_CPP_LOGS")
    if type(logs) ~= "table" then
        logs = {}
        _G.__XLOX_CPP_LOGS = logs
    end
    logs[#logs + 1] = "[" .. tostring(os.time() or 0) .. "] " .. tostring(msg)
    if #logs > 128 then table.remove(logs, 1) end
    _G.__XLOX_CPP_LOG_COUNT = #logs
    return true
end

_G.__XLOX_GUEST_SCRIPT_LOADED = true

local function _XLOX_get_guest_channel_value()
    local shareSource = rawget(_G, "ShareSource")
    if type(shareSource) == "table" and shareSource.Guest ~= nil then
        return shareSource.Guest
    end
    return "guest"
end

local function _XLOX_table_contains(list, value)
    if type(list) ~= "table" then return false end
    for _, currentValue in ipairs(list) do
        if currentValue == value then return true end
    end
    return false
end

local function _XLOX_is_whatsapp_channel(value)
    return string.lower(tostring(value or "")):find("whatsapp", 1, true) ~= nil
end

local function _XLOX_discard_whatsapp(list)
    if type(list) ~= "table" then return list end
    local i = 1
    while i <= #list do
        if _XLOX_is_whatsapp_channel(list[i]) then
            table.remove(list, i)
        else
            i = i + 1
        end
    end
    return list
end

local function _XLOX_ensure_guest_channel_list(list)
    local guestChannel = _XLOX_get_guest_channel_value()
    if type(list) ~= "table" then list = {} end
    if not _XLOX_table_contains(list, guestChannel) then
        list[#list + 1] = guestChannel
    end
    return _XLOX_discard_whatsapp(list)
end

local function _XLOX_generate_guest_name()
    math.randomseed(os.time() or 1)
    local prefix = "HyperX_"
    local charset = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
    local suffix = {}
    for index = 1, 6 do
        suffix[#suffix + 1] = charset:sub(math.random(1, #charset), math.random(1, #charset))
    end
    local generatedName = prefix .. table.concat(suffix)
    if #generatedName > 14 then generatedName = generatedName:sub(1, 14) end
    _G.XLOX_GuestGeneratedName = generatedName
    return generatedName
end

_G.XLOX_GetGuestGeneratedName = function()
    local currentName = rawget(_G, "XLOX_GuestGeneratedName")
    if type(currentName) == "string" and #currentName > 0 then
        return currentName
    end
    return _XLOX_generate_guest_name()
end

local function _XLOX_patch_login_module_instance(loginModule)
    if type(loginModule) ~= "table" then return false end
    if loginModule.__XLOX_GuestLoginPatched == true then return true end
    if type(loginModule.GetLoginTypeList) ~= "function" then return false end
    
    local originalGetLoginTypeList = loginModule.GetLoginTypeList
    loginModule.GetLoginTypeList = function(self, ...)
        local result = originalGetLoginTypeList(self, ...)
        return _XLOX_ensure_guest_channel_list(result)
    end
    loginModule.__XLOX_GuestLoginPatched = true
    return true
end

local function _XLOX_try_patch_loaded_modules()
    local patchedAny = false
    
    local okMM, ModuleManager = pcall(require, "client.module_framework.ModuleManager")
    if okMM and ModuleManager and ModuleManager.GetModule and ModuleManager.LobbyModuleConfig then
        local okModule, loginModule = pcall(function()
            return ModuleManager.GetModule(ModuleManager.LobbyModuleConfig.login_module)
        end)
        if okModule and loginModule then
            if _XLOX_patch_login_module_instance(loginModule) then patchedAny = true end
        end
    end
    
    return patchedAny
end

pcall(function()
    local okTicker, ticker = pcall(require, "common.time_ticker")
    if okTicker and ticker and ticker.AddTimerLoop then
        ticker.AddTimerLoop(0, function()
            pcall(_XLOX_try_patch_loaded_modules)
        end, -1, 2.0)
    else
        pcall(_XLOX_try_patch_loaded_modules)
    end
end)


-- END GUEST LOGIN     


local ok1, ngm = pcall(require, "client.logic.newbie_manager.newbie_guide_manager")
if ok1 and type(ngm) == "table" then
    if ngm.GetNewbieDebugSwitch then
        ngm.GetNewbieDebugSwitch = function()
            return true  -- skipNewbieGuide = true -> skip the guide
        end
    end
    if ngm.NeedUpdateRole then
        ngm.NeedUpdateRole = function()
            return false  -- no forced role update screen
        end
    end
    -- Also force skip in global data if available
    if ngm.GetGlobalData then
        local ok_data, data = pcall(function() return ngm:GetGlobalData() end)
        if ok_data and type(data) == "table" then
            data.skipNewbieGuide = true
        end
    end
end

-- B2) Override LobbySystem to disable the new-guide flow.
pcall(require, "client.logic.login.logic_lobby")
if LobbySystem then
    -- Force CheckUseNewGuide to return false (skip tutorial entirely)
    if LobbySystem.CheckUseNewGuide then
        LobbySystem.CheckUseNewGuide = function()
            return false
        end
    end
    -- Force CheckNewGuideSwitch to return false
    if LobbySystem.CheckNewGuideSwitch then
        LobbySystem.CheckNewGuideSwitch = function()
            return false
        end
    end
    -- Override the server-controlled guide switch
    LobbySystem.newGuideSwitch = false
end

-- B3) Override enter_guide so it never starts a tutorial match.
local ok3, eg = pcall(require, "client.slua.logic.growth_project.enter_guide")
if ok3 and type(eg) == "table" then
    -- Prevent the guide from starting a tutorial match
    if eg.Start then
        eg.Start = function(self, growup_novice_level)
            -- No-op: skip the tutorial match entirely
        end
    end
    if eg.Version140EnterGuide then
        eg.Version140EnterGuide = function(self)
            -- No-op: skip version-specific tutorial too
        end
    end
    eg.executeFightGuide = false
end

-- B4) Override logic_newbie so the account is not treated as a newbie.
local ok4, newbie = pcall(require, "client.logic.newbie.logic_newbie")
if ok4 and type(newbie) == "table" then
    if newbie.IsNewbie then
        newbie.IsNewbie = function()
            return false  -- Not a newbie -> skip newbie guides
        end
    end
    if newbie.NeedShowNewbieGuide then
        newbie.NeedShowNewbieGuide = function()
            return false
        end
    end
    if newbie.GetNewbieGuideState then
        newbie.GetNewbieGuideState = function()
            return "Not"  -- States: Force, Week, Not
        end
    end
end



pcall(require, "client.logic.login.logic_lobby")
if LobbySystem and LobbySystem.on_please_create_role then
    LobbySystem.on_please_create_role = function(defaultWearInfo, inNewGuideSwitch)
        -- Force the auto-create path regardless of newGuideSwitch
        LobbySystem.isNewPlayer = true
        LobbySystem.PlayerDefaultWearInfo = defaultWearInfo
        LobbySystem.newGuideSwitch = true
        LobbySystem.CreateDefaultRole()
    end
end

pcall(require, "client.common.game_status")
if GameStatus then
    if GameStatus.SwitchToCreateRoleState then
        GameStatus.SwitchToCreateRoleState = function()
            -- Redirect to lobby instead of create-role screen
            if GameStatus.SwitchToLobbyState then
                GameStatus.SwitchToLobbyState()
            end
        end
    end
    -- Also make GetGameStatus never return "CreateRole"
    if GameStatus.GetGameStatus then
        local origGetGS = GameStatus.GetGameStatus
        GameStatus.GetGameStatus = function(...)
            local status = origGetGS and origGetGS(...) or "None"
            if status == "CreateRole" then
                return "Lobby"
            end
            return status
        end
    end
end
@WhySoXlox
-- ============================================================================
-- END
-- ============================================================================















-- ============================================================
-- LESS RECOIL — Toggle: HEADSHOT → "Less Recoil"
--   shootWeapon.AccessoriesHRecoilFactor = 0.449999988079
--   shootWeapon.AccessoriesVRecoilFactor = 0.2599999904632
-- ============================================================
do
    local _lr = {
        weapon    = nil,
        shootComp = nil,
        origH     = nil,
        origV     = nil,
        applied   = false,
    }

    local LESS_H = 0.449999988079
    local LESS_V = 0.2599999904632

    local function GetLocalPlayer()
        local p = nil
        pcall(function()
            local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
            if pc and slua.isValid(pc) then p = pc:GetPlayerCharacterSafety() end
        end)
        return p
    end

    local function GetCurrentWeapon(player)
        local w = nil
        pcall(function()
            local wm = player.WeaponManagerComponent
            if wm and slua.isValid(wm) then
                w = wm.CurrentWeaponReplicated
            end
        end)
        if not (w and slua.isValid(w)) then
            pcall(function() w = player.CurrentWeapon end)
        end
        return w
    end

    local function FindShootComp(weapon)
        if not (weapon and slua.isValid(weapon)) then return nil end
        local candidates = {}
        pcall(function() if weapon.ShootWeaponComponent then table.insert(candidates, weapon.ShootWeaponComponent) end end)
        pcall(function() if weapon.ShootWeaponEntityComp then table.insert(candidates, weapon.ShootWeaponEntityComp) end end)
        pcall(function() if weapon.ShootWeaponEntity then table.insert(candidates, weapon.ShootWeaponEntity) end end)
        pcall(function() if weapon.ShootWeapon then table.insert(candidates, weapon.ShootWeapon) end end)
        table.insert(candidates, weapon)

        for _, c in ipairs(candidates) do
            if c and slua.isValid(c) then
                local hasH = false
                pcall(function() hasH = (c.AccessoriesHRecoilFactor ~= nil) end)
                if hasH then return c end
            end
        end
        return nil
    end

    local function Restore()
        local comp = _lr.shootComp
        if comp and slua.isValid(comp) then
            pcall(function()
                if _lr.origH ~= nil then comp.AccessoriesHRecoilFactor = _lr.origH end
                if _lr.origV ~= nil then comp.AccessoriesVRecoilFactor = _lr.origV end
            end)
        end
        _lr.weapon    = nil
        _lr.shootComp = nil
        _lr.origH     = nil
        _lr.origV     = nil
        _lr.applied   = false
    end

    local function Apply()
        local player = GetLocalPlayer()
        if not (player and slua.isValid(player)) then return end

        local weapon = GetCurrentWeapon(player)
        if not (weapon and slua.isValid(weapon)) then
            if _lr.applied then Restore() end
            return
        end

        if weapon ~= _lr.weapon then
            if _lr.applied then Restore() end
            _lr.weapon = weapon
        end

        local comp = _lr.shootComp
        if not (comp and slua.isValid(comp)) then
            comp = FindShootComp(weapon)
            _lr.shootComp = comp
        end
        if not (comp and slua.isValid(comp)) then return end

        if _lr.origH == nil then
            pcall(function() _lr.origH = tonumber(comp.AccessoriesHRecoilFactor) end)
        end
        if _lr.origV == nil then
            pcall(function() _lr.origV = tonumber(comp.AccessoriesVRecoilFactor) end)
        end

        pcall(function()
            comp.AccessoriesHRecoilFactor = LESS_H
            comp.AccessoriesVRecoilFactor = LESS_V
        end)

        _lr.applied = true
    end

    local function LessRecoilTick()
        local cfg = _G.LexusConfig
        if not cfg then return end
        if cfg.LessRecoil then Apply()
        elseif _lr.applied then Restore() end
    end

    local function StartLessRecoilTicker()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(LessRecoilTick) end, -1, 0.05)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, StartLessRecoilTicker) end
            end)
        end
    end
    StartLessRecoilTicker()

    _G._LessRecoilCleanup = Restore
    _G._LessRecoilTick = LessRecoilTick
    Log("[LESS RECOIL] Loaded — toggle: HEADSHOT → Less Recoil")
end
-- ============================================================
-- END LESS RECOIL
-- ============================================================








-- ============================================================
-- AIMBOT — Toggle: _G.LexusConfig.Aimbot
-- ============================================================
do
    local _ab = { weapon = nil, shootComp = nil, orig = {}, applied = false }

    local function GetLocalPlayer()
        local p = nil
        pcall(function()
            local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
            if pc and slua.isValid(pc) then p = pc:GetPlayerCharacterSafety() end
        end)
        return p
    end

    local function Apply()
        local player = GetLocalPlayer()
        if not (player and slua.isValid(player)) then return end

        local currentWeapon = nil
        pcall(function()
            if player.GetCurrentWeapon then
                currentWeapon = player:GetCurrentWeapon()
            end
        end)
        if not (currentWeapon and slua.isValid(currentWeapon)) then
            pcall(function()
                local wm = player.WeaponManagerComponent
                if wm and slua.isValid(wm) then currentWeapon = wm.CurrentWeaponReplicated end
            end)
        end
        if not (currentWeapon and slua.isValid(currentWeapon)) then return end

        local shootWeapon = nil
        pcall(function()
            shootWeapon = currentWeapon.ShootWeaponEntity_GEN_VARIABLE or currentWeapon.ShootWeaponEntity
        end)
        if not (shootWeapon and slua.isValid(shootWeapon)) then return end

        if _ab.shootComp ~= shootWeapon then
            _ab.shootComp = shootWeapon
            _ab.orig = {}
        end
        local function save(k, v)
            if _ab.orig[k] == nil then _ab.orig[k] = tonumber(v) end
        end

        pcall(function()
            if shootWeapon.AutoAimingConfig then
                if shootWeapon.AutoAimingConfig.OuterRange then
                    local o = shootWeapon.AutoAimingConfig.OuterRange
                    save("O_Speed", o.Speed)
                    save("O_RangeRate", o.RangeRate)
                    save("O_SpeedRate", o.SpeedRate)
                    save("O_RangeRateSight", o.RangeRateSight)
                    save("O_SpeedRateSight", o.SpeedRateSight)
                    save("O_CrouchRate", o.CrouchRate)
                    save("O_ProneRate", o.ProneRate)

                    o.Speed = 4.0
                    o.RangeRate = 4.5
                    o.SpeedRate = 4.5
                    o.RangeRateSight = 4.5
                    o.SpeedRateSight = 4.5
                    o.CrouchRate = 3.0
                    o.ProneRate = 3.0
                end
                if shootWeapon.AutoAimingConfig.InnerRange then
                    local o = shootWeapon.AutoAimingConfig.OuterRange
                    if o then
                        save("O_Speed", o.Speed)
                        save("O_RangeRate", o.RangeRate)
                        save("O_SpeedRate", o.SpeedRate)
                        save("O_RangeRateSight", o.RangeRateSight)
                        save("O_SpeedRateSight", o.SpeedRateSight)
                        save("O_CrouchRate", o.CrouchRate)
                        save("O_ProneRate", o.ProneRate)

                        o.Speed = 4.0
                        o.RangeRate = 4.5
                        o.SpeedRate = 4.5
                        o.RangeRateSight = 4.5
                        o.SpeedRateSight = 4.5
                        o.CrouchRate = 3.0
                        o.ProneRate = 3.0
                    end
                end
            end
        end)

        _ab.applied = true
    end

    local function Restore()
        local sw = _ab.shootComp
        if sw and slua.isValid(sw) then
            pcall(function()
                if sw.AutoAimingConfig and sw.AutoAimingConfig.OuterRange then
                    local o = sw.AutoAimingConfig.OuterRange
                    if _ab.orig.O_Speed ~= nil then o.Speed = _ab.orig.O_Speed end
                    if _ab.orig.O_RangeRate ~= nil then o.RangeRate = _ab.orig.O_RangeRate end
                    if _ab.orig.O_SpeedRate ~= nil then o.SpeedRate = _ab.orig.O_SpeedRate end
                    if _ab.orig.O_RangeRateSight ~= nil then o.RangeRateSight = _ab.orig.O_RangeRateSight end
                    if _ab.orig.O_SpeedRateSight ~= nil then o.SpeedRateSight = _ab.orig.O_SpeedRateSight end
                    if _ab.orig.O_CrouchRate ~= nil then o.CrouchRate = _ab.orig.O_CrouchRate end
                    if _ab.orig.O_ProneRate ~= nil then o.ProneRate = _ab.orig.O_ProneRate end
                end
            end)
        end
        _ab.weapon = nil
        _ab.shootComp = nil
        _ab.orig = {}
        _ab.applied = false
    end

    local function Tick()
        local cfg = _G.LexusConfig
        if not cfg then return end
        if cfg.Aimbot then
            Apply()
        elseif _ab.applied then
            Restore()
        end
    end

    local function Start()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(Tick) end, -1, 0.05)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, Start) end
            end)
        end
    end
    Start()

    _G._AimbotCleanup = Restore
    _G._AimbotTick    = Tick
end
-- ============================================================
-- END AIMBOT
-- ============================================================









-- ============================================================
-- CROSSHAIR — Toggle: _G.LexusConfig.Crosshair
-- Sets GameDeviationFactor = 0 when ON, restores when OFF
-- ============================================================
do
    local _ch = { shootComp = nil, orig = nil, applied = false }

    local function GetLocalPlayer()
        local p = nil
        pcall(function()
            local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
            if pc and slua.isValid(pc) then p = pc:GetPlayerCharacterSafety() end
        end)
        return p
    end

    local function Apply()
        local player = GetLocalPlayer()
        if not (player and slua.isValid(player)) then return end

        local currentWeapon = nil
        pcall(function()
            if player.GetCurrentWeapon then
                currentWeapon = player:GetCurrentWeapon()
            end
        end)
        if not (currentWeapon and slua.isValid(currentWeapon)) then
            pcall(function()
                local wm = player.WeaponManagerComponent
                if wm and slua.isValid(wm) then currentWeapon = wm.CurrentWeaponReplicated end
            end)
        end
        if not (currentWeapon and slua.isValid(currentWeapon)) then return end

        local shootWeapon = nil
        pcall(function()
            shootWeapon = currentWeapon.ShootWeaponEntity_GEN_VARIABLE or currentWeapon.ShootWeaponEntity
        end)
        if not (shootWeapon and slua.isValid(shootWeapon)) then return end

        if _ch.shootComp ~= shootWeapon then
            _ch.shootComp = shootWeapon
            _ch.orig = nil
        end

        if _ch.orig == nil then
            local v = nil
            pcall(function() v = tonumber(shootWeapon.GameDeviationFactor) end)
            _ch.orig = v
        end

        pcall(function()
            shootWeapon.GameDeviationFactor = 0.00
        end)

        _ch.applied = true
    end

    local function Restore()
        local sw = _ch.shootComp
        if sw and slua.isValid(sw) and _ch.orig ~= nil then
            pcall(function()
                sw.GameDeviationFactor = _ch.orig
            end)
        end
        _ch.shootComp = nil
        _ch.orig = nil
        _ch.applied = false
    end

    local function Tick()
        local cfg = _G.LexusConfig
        if not cfg then return end
        if cfg.Crosshair then
            Apply()
        elseif _ch.applied then
            Restore()
        end
    end

    local function Start()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(Tick) end, -1, 0.05)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, Start) end
            end)
        end
    end
    Start()

    _G._CrosshairCleanup = Restore
    _G._CrosshairTick    = Tick
end
-- ============================================================
-- END CROSSHAIR
-- ============================================================








-- ============================================================
-- NO RECOIL — Toggle: _G.LexusConfig.NoRecoil
-- ============================================================
do
    local _nr = { shootComp = nil, orig = {}, applied = false }

    local function GetLocalPlayer()
        local p = nil
        pcall(function()
            local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
            if pc and slua.isValid(pc) then p = pc:GetPlayerCharacterSafety() end
        end)
        return p
    end

    local function Apply()
        local player = GetLocalPlayer()
        if not (player and slua.isValid(player)) then return end

        local currentWeapon = nil
        pcall(function()
            if player.GetCurrentWeapon then
                currentWeapon = player:GetCurrentWeapon()
            end
        end)
        if not (currentWeapon and slua.isValid(currentWeapon)) then
            pcall(function()
                local wm = player.WeaponManagerComponent
                if wm and slua.isValid(wm) then currentWeapon = wm.CurrentWeaponReplicated end
            end)
        end
        if not (currentWeapon and slua.isValid(currentWeapon)) then return end

        local shootWeapon = nil
        pcall(function()
            shootWeapon = currentWeapon.ShootWeaponEntity_GEN_VARIABLE or currentWeapon.ShootWeaponEntity
        end)
        if not (shootWeapon and slua.isValid(shootWeapon)) then return end

        if _nr.shootComp ~= shootWeapon then
            _nr.shootComp = shootWeapon
            _nr.orig = {}
        end

        local function save(k, v)
            if _nr.orig[k] == nil then _nr.orig[k] = tonumber(v) end
        end

        pcall(function()
            save("AccessoriesHRecoilFactor", shootWeapon.AccessoriesHRecoilFactor)
            save("AccessoriesVRecoilFactor", shootWeapon.AccessoriesVRecoilFactor)

            shootWeapon.AccessoriesHRecoilFactor = 0.00
            shootWeapon.AccessoriesVRecoilFactor = 0.00
        end)

        _nr.applied = true
    end

    local function Restore()
        local sw = _nr.shootComp
        if sw and slua.isValid(sw) then
            pcall(function()
                if _nr.orig.AccessoriesHRecoilFactor ~= nil then sw.AccessoriesHRecoilFactor = _nr.orig.AccessoriesHRecoilFactor end
                if _nr.orig.AccessoriesVRecoilFactor ~= nil then sw.AccessoriesVRecoilFactor = _nr.orig.AccessoriesVRecoilFactor end
            end)
        end
        _nr.shootComp = nil
        _nr.orig = {}
        _nr.applied = false
    end

    local function Tick()
        local cfg = _G.LexusConfig
        if not cfg then return end
        if cfg.NoRecoil then
            Apply()
        elseif _nr.applied then
            Restore()
        end
    end

    local function Start()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(Tick) end, -1, 0.05)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, Start) end
            end)
        end
    end
    Start()

    _G._NoRecoilCleanup = Restore
    _G._NoRecoilTick    = Tick
end
-- ============================================================
-- END NO RECOIL
-- ============================================================















if _G.LexusConfig and _G.LexusConfig.MagicBullet then
    local TARGETS = {
        [0]  = { X = 95, Y = 93, Z = 129.5 },
        [1]  = { Radius = 75.75 },
        [2]  = { Radius = 76, Length = 87 },
        [13] = { X = 75, Y = 84, Z = 105 },
        [14] = { X = 75, Y = 82.5, Z = 105 },
    }
end






-- ============================================================
-- FLYING JUMP — Toggle: _G.LexusConfig.FlyingJump
-- JumpZVelocity = 2500.0, GravityScale = 0.3, AirControl = 5.0
-- ============================================================
do
    local JUMP_Z_VELOCITY = 2500.0
    local GRAVITY_SCALE   = 0.3
    local AIR_CONTROL     = 5.0

    local _fj = {
        char           = nil,
        cm             = nil,
        origJumpZ      = nil,
        origGravity    = nil,
        origAirControl = nil,
        applied        = false,
        lastLog        = 0,
    }

    local function Lg(msg)
        local now = os.clock()
        if (now - _fj.lastLog) > 3 then
            _fj.lastLog = now
            Log("[FLYING JUMP] " .. tostring(msg))
        end
    end

    local function GetLocalChar()
        local ch = nil
        pcall(function()
            local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
            if pc and slua.isValid(pc) then ch = pc:GetPlayerCharacterSafety() end
        end)
        return ch
    end

    local function FindCharMovement(ch)
        if not (ch and slua.isValid(ch)) then return nil end
        local cm = nil
        pcall(function() cm = ch.STCharacterMovement end)
        if not (cm and slua.isValid(cm)) then
            pcall(function() cm = ch.CharacterMovement end)
        end
        if not (cm and slua.isValid(cm)) then
            pcall(function() cm = ch.CharMoveComp end)
        end
        return cm
    end

    local function Restore()
        if not _fj.applied then return end

        local cm = _fj.cm
        if cm and slua.isValid(cm) then
            pcall(function()
                if _fj.origJumpZ      ~= nil then cm.JumpZVelocity = _fj.origJumpZ      end
                if _fj.origGravity    ~= nil then cm.GravityScale   = _fj.origGravity    end
                if _fj.origAirControl ~= nil then cm.AirControl     = _fj.origAirControl end
            end)
        end

        _fj.char           = nil
        _fj.cm             = nil
        _fj.origJumpZ      = nil
        _fj.origGravity    = nil
        _fj.origAirControl = nil
        _fj.applied        = false
        Lg("Restored")
    end

    local function Apply()
        local ch = GetLocalChar()
        if not (ch and slua.isValid(ch)) then
            if _fj.applied then Restore() end
            return
        end

        local cm = _fj.cm
        if not (cm and slua.isValid(cm)) then
            cm = FindCharMovement(ch)
            _fj.cm = cm
        end
        if not (cm and slua.isValid(cm)) then
            if _fj.applied then Restore() end
            return
        end

        -- Character changed → restore old, apply new
        if ch ~= _fj.char then
            if _fj.applied then Restore() end
            _fj.char = ch
            _fj.cm = nil
            cm = FindCharMovement(ch)
            _fj.cm = cm
            if not (cm and slua.isValid(cm)) then return end
        end

        -- Save originals ONCE
        if _fj.origJumpZ == nil then
            pcall(function() _fj.origJumpZ = tonumber(cm.JumpZVelocity) or 420.0 end)
        end
        if _fj.origGravity == nil then
            pcall(function() _fj.origGravity = tonumber(cm.GravityScale) or 1.0 end)
        end
        if _fj.origAirControl == nil then
            pcall(function() _fj.origAirControl = tonumber(cm.AirControl) or 0.05 end)
        end

        -- Apply values (C++ equivalent)
        pcall(function()
            cm.JumpZVelocity = JUMP_Z_VELOCITY
            cm.GravityScale  = GRAVITY_SCALE
            cm.AirControl    = AIR_CONTROL
        end)

        _fj.applied = true
    end

    local function FlyingJumpTick()
        local cfg = _G.LexusConfig
        if not cfg then return end
        if cfg.FlyingJump then
            Apply()
        elseif _fj.applied then
            Restore()
        end
    end

    local function Start()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(FlyingJumpTick) end, -1, 0.05)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, Start) end
            end)
        end
    end
    Start()

    _G._FlyingJumpCleanup = Restore
    _G._FlyingJumpTick    = FlyingJumpTick
    Log("[FLYING JUMP] Loaded — toggle: _G.LexusConfig.FlyingJump")
end
-- ============================================================
-- END FLYING JUMP
-- ============================================================




-- ============================================================
-- AUTO SNIPER — Toggle: _G.LexusConfig.AutoSniper
-- Only 4 properties: ShootInterval, PreFireTime, PreFireAnimScale, PostFireTime
-- ============================================================
do
    local VALS = {
        ShootInterval    = 0,
        PreFireTime      = 0,
        PreFireAnimScale = 0,
        PostFireTime     = 0,
    }

    local _as = {
        weapon    = nil,
        shootComp = nil,
        orig      = {},
        applied   = false,
        lastLog   = 0,
    }

    local function Lg(msg)
        local now = os.clock()
        if (now - _as.lastLog) > 3 then
            _as.lastLog = now
            Log("[AUTO SNIPER] " .. tostring(msg))
        end
    end

    local function GetLocalPlayer()
        local p = nil
        pcall(function()
            local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
            if pc and slua.isValid(pc) then p = pc:GetPlayerCharacterSafety() end
        end)
        return p
    end

    local function GetCurrentWeapon(player)
        local w = nil
        pcall(function()
            local wm = player.WeaponManagerComponent
            if wm and slua.isValid(wm) then
                w = wm.CurrentWeaponReplicated
            end
        end)
        if not (w and slua.isValid(w)) then
            pcall(function() w = player.CurrentWeapon end)
        end
        return w
    end

    local function FindShootComp(weapon)
        if not (weapon and slua.isValid(weapon)) then return nil end
        local candidates = {}
        pcall(function() if weapon.ShootWeaponComponent then table.insert(candidates, weapon.ShootWeaponComponent) end end)
        pcall(function() if weapon.ShootWeaponEntityComp then table.insert(candidates, weapon.ShootWeaponEntityComp) end end)
        pcall(function() if weapon.ShootWeaponEntity then table.insert(candidates, weapon.ShootWeaponEntity) end end)
        pcall(function() if weapon.ShootWeapon then table.insert(candidates, weapon.ShootWeapon) end end)
        table.insert(candidates, weapon)

        for _, c in ipairs(candidates) do
            if c and slua.isValid(c) then
                local hasAny = false
                pcall(function()
                    if c.ShootInterval ~= nil or c.PreFireTime ~= nil or
                       c.PreFireAnimScale ~= nil or c.PostFireTime ~= nil then
                        hasAny = true
                    end
                end)
                if hasAny then return c end
            end
        end
        return nil
    end

    local function SaveAndSet(target, tKey, propName, newVal)
        if not (target and slua.isValid(target)) then return end
        local exists = false
        pcall(function() exists = (target[propName] ~= nil) end)
        if not exists then return end

        if not _as.orig[tKey] then _as.orig[tKey] = {} end
        if _as.orig[tKey][propName] == nil then
            pcall(function() _as.orig[tKey][propName] = tonumber(target[propName]) end)
        end

        pcall(function() target[propName] = newVal end)
    end

    local function ApplyToTargets(weapon, comp)
        local wKey = "W_" .. tostring(weapon)
        local cKey = comp and ("C_" .. tostring(comp)) or nil

        for propName, val in pairs(VALS) do
            if weapon and slua.isValid(weapon) then
                SaveAndSet(weapon, wKey, propName, val)
            end
            if comp and slua.isValid(comp) and comp ~= weapon then
                SaveAndSet(comp, cKey, propName, val)
            end
        end
    end

    local function RestoreAll()
        local restored = 0
        for tKey, props in pairs(_as.orig) do
            local target = nil
            if tKey:sub(1,2) == "W_" then
                target = _as.weapon
            elseif tKey:sub(1,2) == "C_" then
                target = _as.shootComp
            end
            if target and slua.isValid(target) then
                for propName, origVal in pairs(props) do
                    if origVal ~= nil then
                        pcall(function() target[propName] = origVal end)
                        restored = restored + 1
                    end
                end
            end
        end
        _as.weapon    = nil
        _as.shootComp = nil
        _as.orig      = {}
        _as.applied   = false
        if restored > 0 then Lg("Restored " .. tostring(restored) .. " props") end
    end

    local function Apply()
        local player = GetLocalPlayer()
        if not (player and slua.isValid(player)) then
            if _as.applied then RestoreAll() end
            return
        end

        local weapon = GetCurrentWeapon(player)
        if not (weapon and slua.isValid(weapon)) then
            if _as.applied then RestoreAll() end
            return
        end

        if weapon ~= _as.weapon then
            if _as.applied then RestoreAll() end
            _as.weapon = weapon
            _as.shootComp = nil
        end

        local comp = _as.shootComp
        if not (comp and slua.isValid(comp)) then
            comp = FindShootComp(weapon)
            _as.shootComp = comp
        end
        if not (comp and slua.isValid(comp)) then return end

        ApplyToTargets(weapon, comp)
        _as.applied = true
    end

    local function AutoSniperTick()
        local cfg = _G.LexusConfig
        if not cfg then return end
        if cfg.AutoSniper then
            Apply()
        elseif _as.applied then
            RestoreAll()
        end
    end

    local function Start()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(AutoSniperTick) end, -1, 0.05)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, Start) end
            end)
        end
    end
    Start()

    _G._AutoSniperCleanup = RestoreAll
    _G._AutoSniperTick    = AutoSniperTick
    Log("[AUTO SNIPER] Loaded — toggle: _G.LexusConfig.AutoSniper")
end
-- ============================================================
-- END AUTO SNIPER
-- ============================================================





    local function MatchMonitor()
        pcall(function()
            _G._MENU_tickCount = _G._MENU_tickCount + 1

            local world = nil
            pcall(function() world = slua.getWorld() end)

            local meObj = nil
            pcall(function()
                local GD = require("GameLua.GameCore.Data.GameplayData")
                if GD then
                    local pc = GD.GetPlayerController()
                    if pc and IsValid(pc) then
                        local me = pc:GetPlayerSafety()
                        if me and IsValid(me) then meObj = me.Object end
                    end
                end
            end)

            -- TRIGGER 1: World change (lobby to match, or match to lobby)
            local prevWorld = _G._MENU_monitorWorld
            if (prevWorld ~= nil or world ~= nil) and prevWorld ~= world then
                print("[MENU] TRIGGER 1: world changed")
                if _G._ResetMatchUIState then pcall(_G._ResetMatchUIState, "world changed") end
                ResetAllToggles("world changed")
                ResetAimbotValues("world changed")
            end
            _G._MENU_monitorWorld = world

            -- TRIGGER 2: Match Exit Detection (Player count drops)
            local inMatch = false
            pcall(function()
                local GD = require("GameLua.GameCore.Data.GameplayData")
                if GD then
                    local chars = GD.GetAllPlayerCharacters()
                    if chars and #chars > 10 then inMatch = true end
                end
            end)

            if inMatch then
                _G._MENU_nilStreak = 0
            else
                _G._MENU_nilStreak = _G._MENU_nilStreak + 1
            end

            if _G._MENU_wasInMatch and not inMatch and _G._MENU_nilStreak >= 2 then
                print("[MENU] TRIGGER 2: match exited")
                if _G._ResetMatchUIState then pcall(_G._ResetMatchUIState, "match exited") end
                ResetAllToggles("match exited")
                ResetAimbotValues("match exited")
                _G._MENU_nilStreak = 0
            end
            _G._MENU_wasInMatch = inMatch
            if _G._EnsureXFloatButton then pcall(_G._EnsureXFloatButton) end

            -- TRIGGER 3: New Player Object (New Match Spawn)
            if meObj ~= nil and _G._MENU_lastPlayerObj ~= nil and meObj ~= _G._MENU_lastPlayerObj then
                print("[MENU] TRIGGER 3: new match spawn")
                if inMatch and not _G._MENU_wasInMatch then
                    ResetAllToggles("new match spawn")
                end
                ResetAimbotValues("new match spawn")
            end
            if meObj ~= nil then _G._MENU_lastPlayerObj = meObj end
        end)

        pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerOnce then t.AddTimerOnce(0.5, MatchMonitor) end
        end)
    end

    pcall(function()
        local t = require("common.time_ticker")
        if t and t.AddTimerOnce then t.AddTimerOnce(2.0, MatchMonitor) end
    end)

    pcall(function()
        local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
        if pc and IsValid(pc) then
            pc:AddGameTimer(1, true, function()
                pcall(MatchMonitor)
            end)
        end
    end)
end


-- ============================================================
-- 165 FPS UNLOCK — Toggle: MISC → "165 FPS"
-- Button permission: _G.LexusConfig.Fps165
-- Applies 165 FPS patches + menu unlock (level 8 = 165)
-- ============================================================
do
    local _fps = {
        applied         = false,
        origSetFPS      = nil,
        origGetMaxLvl   = nil,
        origInitReal    = nil,
        origUpdateState = nil,
        origShowOrHide  = nil,
        origInitSwitch  = nil,
        origInit165     = nil,
        origValueChange = nil,
        origSlider      = nil,
        origAdd         = nil,
        origMinus       = nil,
        graphics        = nil,
        fpsComp         = nil,
        fpsFT           = nil,
        db              = nil,
        lastLog         = 0,
    }

    local FPS_TARGET = 165
    local MIN_FPS    = 90
    local MAX_FPS    = 165
    local STEP       = 5

    local function Lg(msg)
        local now = os.clock()
        if (now - _fps.lastLog) > 3 then
            _fps.lastLog = now
            Log("[FPS165] " .. tostring(msg))
        end
    end

    local function Apply()
        if _fps.applied then return end

        pcall(function()
            _fps.graphics = require("client.slua.logic.setting.logic_setting_graphics")
            _fps.fpsComp  = require("client.slua.umg.NewSetting.GraphicsNew.Comps.GSC_FPS")
            _fps.fpsFT    = require("client.slua.umg.NewSetting.GraphicsNew.Comps.GSC_FPSFT")
            _fps.db       = require("client.slua.umg.NewSetting.GraphicsNew.GraphicSettingDB")
        end)

        local graphics = _fps.graphics
        local fpsComp  = _fps.fpsComp
        local fpsFT    = _fps.fpsFT
        local db       = _fps.db

        -- 🔥 1. Override SetFPS — level 8 = 165 FPS
        if graphics then
            _fps.origSetFPS = graphics.SetFPS
            function graphics:SetFPS(level)
                if _fps.origSetFPS then
                    pcall(_fps.origSetFPS, self, level)
                end
                if level == 8 then
                    pcall(function() self:ExecuteCMD("t.MaxFPS", tostring(FPS_TARGET)) end)
                    pcall(function() self:ExecuteCMD("r.FrameRateLimit", tostring(FPS_TARGET)) end)
                end
            end
        end

        -- 🔥 2. GSC_FPS impl
        if fpsComp and fpsComp.__inner_impl then
            local impl = fpsComp.__inner_impl

            _fps.origGetMaxLvl = impl.GetMaxFPSLevel
            function impl.GetMaxFPSLevel()
                return 8, 8
            end

            _fps.origInitReal = impl.InitRealSupportFPS
            function impl:InitRealSupportFPS()
                local tbl = {}
                for i = 1, 8 do
                    tbl[i] = {true, true}
                end
                if db then
                    pcall(function() db:UpdateUIData(db.RealSupportFPS, tbl, false) end)
                end
                return tbl
            end

            _fps.origUpdateState = impl.UpdateSelectedFPSState
            function impl:UpdateSelectedFPSState(level)
                local fpsMap = {
                    [2] = 20, [3] = 25, [4] = 30, [5] = 40,
                    [6] = 60, [7] = 90, [8] = FPS_TARGET,
                }
                for i = 2, 8 do
                    local nodeName = "NodeFps" .. tostring(fpsMap[i] or FPS_TARGET)
                    local node = self.UIRoot[nodeName]
                    if slua.isValid(node) then
                        pcall(function() node:SetIsEnabled(true) end)
                        pcall(function() node:SetRenderOpacity(1.0) end)
                        pcall(function()
                            local switcher = self.UIRoot["WidgetSwitcher_" .. i]
                            if slua.isValid(switcher) then
                                switcher:SetActiveWidgetIndex(i == level and 0 or 1)
                            end
                        end)
                    end
                end
            end
        end

        -- 🔥 3. GSC_FPSFT impl (fine-tune slider: 90-165)
        if fpsFT and fpsFT.__inner_impl then
            local impl = fpsFT.__inner_impl

            local function clamp(v)
                return math.max(MIN_FPS, math.min(MAX_FPS, v))
            end

            _fps.origShowOrHide = impl.ShowOrHide
            function impl:ShowOrHide()
                pcall(function() self:SelfHitTestInvisible() end)
                if self.InitFPSFTSwitch then
                    pcall(function() self:InitFPSFTSwitch() end)
                end
            end

            _fps.origInitSwitch = impl.InitFPSFTSwitch
            function impl:InitFPSFTSwitch()
                local on = db and db:GetUIData(db.FPSFineTuneSwitch)
                if self.UIRoot.Setting_Switch then
                    pcall(function() self.UIRoot.Setting_Switch:SetSwitcherEnable2(on, true) end)
                end
                if self.UIRoot.CanvasPanel_8 then
                    pcall(function() self:SetWidgetVisible(self.UIRoot.CanvasPanel_8, on) end)
                end
                if self.UIRoot.WidgetSwitcher_0 then
                    pcall(function() self.UIRoot.WidgetSwitcher_0:SetActiveWidgetIndex(2) end)
                end
                if self.InitFPSFTValue165 then
                    pcall(function() self:InitFPSFTValue165() end)
                end
            end

            _fps.origInit165 = impl.InitFPSFTValue165
            function impl:InitFPSFTValue165()
                local root = self.UIRoot
                local on = db and db:GetUIData(db.FPSFineTuneSwitch)
                local val = (on and db and db:GetUIData(db.FPSFineTuneNum)) or FPS_TARGET
                if on then
                    pcall(function() root.Slider_screen3:SetLocked(false) end)
                    pcall(function() root.ProgressBar_screen3:SetFillColorAndOpacity(FLinearColor(1, 1, 1, 1)) end)
                    pcall(function() root.Slider_screen3:SetSliderHandleColor(FLinearColor(1, 1, 1, 1)) end)
                else
                    pcall(function() root.Slider_screen3:SetLocked(true) end)
                    pcall(function() root.ProgressBar_screen3:SetFillColorAndOpacity(FLinearColor(1, 0.625, 0.6, 1)) end)
                    pcall(function() root.Slider_screen3:SetSliderHandleColor(FLinearColor(1, 0.625, 0.6, 1)) end)
                end
                local norm = (val - MIN_FPS) / (MAX_FPS - MIN_FPS)
                pcall(function() root.Veihclescreen3:SetText(tostring(val)) end)
                pcall(function() root.Slider_screen3:SetValue(norm) end)
                pcall(function() root.ProgressBar_screen3:SetPercent(norm) end)
            end

            _fps.origValueChange = impl.OnFPSFTValueChange3
            function impl:OnFPSFTValueChange3(val)
                pcall(function() db:UpdateUIData(db.FPSFineTuneNum, val) end)
                if self.InitFPSFTValue165 then
                    pcall(function() self:InitFPSFTValue165() end)
                end
                pcall(function()
                    if self:GetParentUI() then
                        self:GetParentUI():SetDirty(true)
                    end
                end)
                local gi = db and db.GetGameInstance and db.GetGameInstance()
                if gi then
                    pcall(function() gi:ExecuteCMD("t.MaxFPS", tostring(val)) end)
                    pcall(function() gi:ExecuteCMD("r.FrameRateLimit", tostring(val)) end)
                end
            end

            _fps.origSlider = impl.OnFPSFTSliderValueChange3
            function impl:OnFPSFTSliderValueChange3(nv)
                if not (db and db:GetUIData(db.FPSFineTuneSwitch)) then return end
                local raw = math.floor(MIN_FPS + (MAX_FPS - MIN_FPS) * nv)
                raw = math.floor(raw / STEP) * STEP
                self:OnFPSFTValueChange3(clamp(raw))
            end

            _fps.origAdd = impl.OnFPSFTAdd3
            function impl:OnFPSFTAdd3()
                local cur = (db and db:GetUIData(db.FPSFineTuneNum)) or MIN_FPS
                self:OnFPSFTValueChange3(math.min(MAX_FPS, cur + STEP))
            end

            _fps.origMinus = impl.OnFPSFTMinus3
            function impl:OnFPSFTMinus3()
                local cur = (db and db:GetUIData(db.FPSFineTuneNum)) or MIN_FPS
                self:OnFPSFTValueChange3(math.max(MIN_FPS, cur - STEP))
            end

            impl.OnFPSFTAdd              = impl.OnFPSFTAdd3
            impl.OnFPSFTMinus            = impl.OnFPSFTMinus3
            impl.OnFPSFTSliderValueChange = impl.OnFPSFTSliderValueChange3
        end

        -- 🔥 4. Direct console commands (force apply now)
        pcall(function()
            local KSL = import("KismetSystemLibrary")
            local world = slua.getWorld()
            if KSL and world then
                KSL.ExecuteConsoleCommand(world, "t.MaxFPS " .. tostring(FPS_TARGET))
                KSL.ExecuteConsoleCommand(world, "r.FrameRateLimit " .. tostring(FPS_TARGET))
            end
        end)

        _fps.applied = true
        Lg("ON — 165 FPS unlocked")
    end

    local function Restore()
        if not _fps.applied then return end

        local graphics = _fps.graphics
        local fpsComp  = _fps.fpsComp
        local fpsFT    = _fps.fpsFT

        -- Restore SetFPS
        if graphics and _fps.origSetFPS then
            graphics.SetFPS = _fps.origSetFPS
        end

        -- Restore GSC_FPS impl
        if fpsComp and fpsComp.__inner_impl then
            local impl = fpsComp.__inner_impl
            if _fps.origGetMaxLvl   then impl.GetMaxFPSLevel       = _fps.origGetMaxLvl   end
            if _fps.origInitReal    then impl.InitRealSupportFPS   = _fps.origInitReal    end
            if _fps.origUpdateState then impl.UpdateSelectedFPSState = _fps.origUpdateState end
        end

        -- Restore GSC_FPSFT impl
        if fpsFT and fpsFT.__inner_impl then
            local impl = fpsFT.__inner_impl
            if _fps.origShowOrHide  then impl.ShowOrHide              = _fps.origShowOrHide  end
            if _fps.origInitSwitch  then impl.InitFPSFTSwitch         = _fps.origInitSwitch  end
            if _fps.origInit165     then impl.InitFPSFTValue165       = _fps.origInit165     end
            if _fps.origValueChange then impl.OnFPSFTValueChange3     = _fps.origValueChange end
            if _fps.origSlider      then impl.OnFPSFTSliderValueChange3 = _fps.origSlider    end
            if _fps.origAdd         then impl.OnFPSFTAdd3             = _fps.origAdd         end
            if _fps.origMinus       then impl.OnFPSFTMinus3           = _fps.origMinus       end
        end

        -- Reset to normal 120 FPS
        pcall(function()
            local KSL = import("KismetSystemLibrary")
            local world = slua.getWorld()
            if KSL and world then
                KSL.ExecuteConsoleCommand(world, "t.MaxFPS 120")
                KSL.ExecuteConsoleCommand(world, "r.FrameRateLimit 120")
            end
        end)

        _fps.applied         = false
        _fps.origSetFPS      = nil
        _fps.origGetMaxLvl   = nil
        _fps.origInitReal    = nil
        _fps.origUpdateState = nil
        _fps.origShowOrHide  = nil
        _fps.origInitSwitch  = nil
        _fps.origInit165     = nil
        _fps.origValueChange = nil
        _fps.origSlider      = nil
        _fps.origAdd         = nil
        _fps.origMinus       = nil
        Lg("OFF — Restored to 120 FPS")
    end

    local function FPSTick()
        local cfg = _G.LexusConfig
        if not cfg then return end

        -- 🔥 Button permission check
        if cfg.Fps165 then
            Apply()
        else
            Restore()
        end
    end

    local function StartTicker()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(FPSTick) end, -1, 0.5)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, StartTicker) end
            end)
        end
    end
    StartTicker()

    _G._Fps165Cleanup = Restore
    _G._Fps165Tick    = FPSTick
    Log("[FPS165] Loaded — toggle: MISC → 165 FPS")
end
-- ============================================================
-- END 165 FPS UNLOCK
-- ============================================================

-- =========================================================================
-- BULLET TRACK / HEAD TRACK (FIXED & With Menu Toggle Permission)
-- ONLY works on Bullet Track button. Nothing else controls it.
-- =========================================================================
do
    local FVector = import("Vector")
    local FVector2D = import("Vector2D")
    local KismetMathLibrary = import("KismetMathLibrary")
    
    local _btLastShootId = -1
    local _btLastWeapon  = nil
    local _btPendingFire = false
    local _btDeferFrames = 0

    local function GetEnemyTargets()
        local result = {}
        local player = GameplayData.GetPlayerCharacter()
        if not slua.isValid(player) then return result end

        local myTeam = player:GetTeamID() or 0

        pcall(function()
            local chars = GameplayData.GetAllPlayerCharacters()
            if chars then
                for _, c in pairs(chars) do
                    if slua.isValid(c) and c ~= player then
                        local team = c.GetTeamID and c:GetTeamID() or (c.TeamID or 0)
                        local isDead = false
                        pcall(function()
                            if c.HealthStatus ~= nil then isDead = (c.HealthStatus == 2)
                            elseif c.bIsDead then isDead = true end
                        end)
                        
                        if team ~= myTeam and not isDead then
                            table.insert(result, c)
                        end
                    end
                end
            end
        end)
        return result
    end

    local function GetHeadPosition(actor)
        local headPos = nil
        local boneNames = {"Head", "neck_01", "Neck", "head", "Bip001-Head", "Bip01-Head"}
        local mesh = actor.Mesh
        if slua.isValid(mesh) then
            for _, bone in ipairs(boneNames) do
                local loc = mesh:GetSocketLocation(bone)
                if loc and loc.X ~= 0 and loc.Y ~= 0 and loc.Z ~= 0 then
                    headPos = loc
                    break
                end
            end
        end
        
        if not headPos then
            pcall(function() headPos = actor:GetHeadLocation(false) end)
        end
        
        if not headPos then
            pcall(function()
                local loc = actor:K2_GetActorLocation()
                if loc then headPos = FVector(loc.X, loc.Y, loc.Z + 160) end
            end)
        end
        return headPos
    end

    local function ExecuteShot(player, weapon, pc, camLoc)
        pcall(function()
            local shootComp = weapon.ShootWeaponComponent
            if not shootComp then return end

            local curId = shootComp.CurShootID or -1
            if curId == _btLastShootId then return end
            _btLastShootId = curId

            local ui_util = require("client.common.ui_util")
            if not ui_util then return end
            local vp = ui_util.GetViewportSize()
            if not vp then return end

            local cx = vp.X * 0.5
            local cy = vp.Y * 0.5

            local enemies = GetEnemyTargets()
            local bestDist    = 99999
            local bestHeadPos = nil

            for _, enemy in pairs(enemies) do
                if slua.isValid(enemy) then
                    local isAlive = true
                    pcall(function() 
                        if enemy.IsAlive then isAlive = enemy:IsAlive() end
                        if enemy.HealthStatus == 2 or enemy.bIsDead then isAlive = false end
                    end)
                    
                    if isAlive then
                        local knocked = false
                        pcall(function() if enemy.IsNearDeath then knocked = enemy:IsNearDeath() end end)
                        
                        if not knocked then
                            local vis = false
                            pcall(function() vis = pc:LineOfSightTo(enemy, camLoc, true) end)
                            if not vis then
                                pcall(function() vis = pc:LineOfSightTo(enemy) end)
                            end
                            
                            if vis then
                                local headPos = GetHeadPosition(enemy)
                                if headPos then
                                    local screen = FVector2D()
                                    local ok = false
                                    pcall(function() ok = pc:ProjectWorldLocationToScreen(headPos, screen, false) end)
                                    
                                    if ok and screen.X > 0 and screen.Y > 0 then
                                        local dx = screen.X - cx
                                        local dy = screen.Y - cy
                                        local d  = math.sqrt(dx*dx + dy*dy)

                                        if d < bestDist then
                                            bestDist    = d
                                            bestHeadPos = headPos
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end

            if not bestHeadPos then return end

            -- Resolve muzzle position
            local muzzlePos = nil
            pcall(function()
                local weaponEntity = weapon.ShootWeaponEntityComp
                if weaponEntity and weaponEntity.GetMuzzleLocation then
                    muzzlePos = weaponEntity:GetMuzzleLocation()
                end
            end)

            if not muzzlePos then
                pcall(function()
                    local weaponLoc = weapon:K2_GetActorLocation()
                    if weaponLoc then muzzlePos = FVector(weaponLoc.X, weaponLoc.Y, weaponLoc.Z + 50) end
                end)
            end

            if not muzzlePos then return end

            local rot = KismetMathLibrary.FindLookAtRotation(muzzlePos, bestHeadPos)
            if not rot then return end

            local spread = 0.0003
            rot.Pitch = rot.Pitch + (math.random() - 0.5) * spread
            rot.Yaw   = rot.Yaw   + (math.random() - 0.5) * spread

            -- Execute the shot (Double Fallback)
            pcall(function()
                shootComp:ShootBulletInner(bestHeadPos, rot, curId)
            end)
            
            pcall(function()
                if shootComp.ShootBullet then
                    shootComp:ShootBullet(bestHeadPos, rot, curId)
                end
            end)
        end)
    end

    local function BulletTrack()
        -- 🔒 STRICT: ONLY BulletTrack button controls this module
        if not _G.LexusConfig or not _G.LexusConfig.BulletTrack then 
            return 
        end

        pcall(function()
            local player = GameplayData.GetPlayerCharacter()
            if not slua.isValid(player) then return end

            local wm = player.WeaponManagerComponent
            if not wm then return end
            local weapon = wm.CurrentWeaponReplicated
            if not slua.isValid(weapon) then return end

            if weapon ~= _btLastWeapon then
                _btLastWeapon   = weapon
                _btLastShootId  = -1
                _btPendingFire  = false
                _btDeferFrames  = 0
            end

            local pc = player:GetPlayerControllerSafety()
            if not slua.isValid(pc) then return end

            local camManager = import("GameplayStatics").GetPlayerCameraManager(pc, 0)
            if not slua.isValid(camManager) then return end
            local camLoc = camManager:GetCameraLocation()
            if not camLoc then return end

            local shootComp = weapon.ShootWeaponComponent
            if not shootComp then return end
            local curId = shootComp.CurShootID or -1

            local newShot = (curId ~= _btLastShootId and curId ~= -1) or player.bIsWeaponFiring

            if newShot and not _btPendingFire then
                _btPendingFire = true
                _btDeferFrames = 1
                return
            end

            if _btPendingFire then
                if _btDeferFrames > 0 then
                    _btDeferFrames = _btDeferFrames - 1
                    return
                end

                _btPendingFire = false
                ExecuteShot(player, weapon, pc, camLoc)
            end
        end)
    end

    -- START TICKER LOOP
    if not _G._BTLoopRunning then
        _G._BTLoopRunning = true
        local ticker = require("common.time_ticker")
        
        local function _btLoop()
            pcall(BulletTrack)
            ticker.AddTimerOnce(0.016, _btLoop)
        end
        
        ticker.AddTimerOnce(0.56, _btLoop)
        Log("[BULLET TRACK] Loaded — ONLY Bullet Track button controls this")
    end
end
-- ============================================================================


----starting magic bullet







-- ============================================================================
-- MAGIC BULLET — Full Extracted Module (from BRPlayerCharacterBase V5755)
-- Button permission: _G.LexusConfig.MagicBullet (ON/OFF in hamster.lua)
-- ============================================================================
local _slua = rawget(_G, "slua")
local function Valid(obj)
    if not obj then return false end
    if _slua and _slua.isValid then
        local ok, v = pcall(_slua.isValid, obj)
        if not ok or not v then return false end
    end
    return true
end

local function GetFirstElemSafe(arr)
    if not arr then return nil end
    local ok, elem = pcall(function()
        if type(arr.Num) == "function" and arr:Num() > 0 then
            return arr:Get(0)
        elseif type(arr) == "table" and #arr > 0 then
            return arr[1]
        end
        return nil
    end)
    return ok and elem or nil
end

_G.LexusConfig = _G.LexusConfig or {}
if _G.LexusConfig.CustomMagicBullet == nil then _G.LexusConfig.CustomMagicBullet = false end
if _G.LexusConfig.MagicBullet == nil then _G.LexusConfig.MagicBullet = false end
if _G.LexusConfig.AutoHead == nil then _G.LexusConfig.AutoHead = false end

_G.LexusState = _G.LexusState or {}
_G.LexusState.CustomTextData = _G.LexusState.CustomTextData or {
    MagicHead = 1.0,
    MagicBody = 1.0,
    MagicLegs = 1.0,
}
_G.LexusState.LastMagicConfigHash = _G.LexusState.LastMagicConfigHash or ""
_G.LexusState.MagicUpdateVersion = _G.LexusState.MagicUpdateVersion or 1

_G.AK_ModdedPhysAssets = _G.AK_ModdedPhysAssets or {}
_G.AK_OrigHitboxes = _G.AK_OrigHitboxes or {}

local function ApplyMagicBulletToEnemy(enemy, markData)
    if not Valid(enemy) then return end
    local cfg = _G.LexusConfig
    local state = _G.LexusState
    if not cfg or not state then return end

    local mHead, mBody, mLegs = 1.0, 1.0, 1.0
    local runInject = false
    if cfg.CustomMagicBullet then
        runInject = true
        local cData = state.CustomTextData or {}
        mHead = tonumber(cData.MagicHead) or 1.0
        mBody = tonumber(cData.MagicBody) or 1.0
        mLegs = tonumber(cData.MagicLegs) or 1.0
    elseif cfg.MagicBullet then
        runInject = true
        mHead = 1.5
        mBody = 1.0
        mLegs = 1.0
    end

    local currentHash = runInject
        and ("M_" .. tostring(mHead) .. "_" .. tostring(mBody) .. "_" .. tostring(mLegs))
        or "OFF"

    if state.LastMagicConfigHash ~= currentHash then
        state.MagicUpdateVersion = (state.MagicUpdateVersion or 0) + 1
        state.LastMagicConfigHash = currentHash
    end

    local BoneScaleMap = {
        ["head"] = mHead, ["neck_01"] = mHead,
        ["pelvis"] = mBody, ["spine_01"] = mBody, ["spine_02"] = mBody, ["spine_03"] = mBody,
        ["thigh_l"] = mLegs, ["thigh_r"] = mLegs,
        ["calf_l"] = mLegs, ["calf_r"] = mLegs,
        ["foot_l"] = mLegs, ["foot_r"] = mLegs,
    }

    pcall(function()
        local EnemyMesh = enemy.Mesh
            or (type(enemy.getAvatarComponent2) == "function" and enemy:getAvatarComponent2() or nil)
        if not Valid(EnemyMesh) then return end

        local uniqueID = type(enemy.GetUniqueID) == "function"
            and enemy:GetUniqueID()
            or tostring(enemy.PlayerKey or enemy)

        markData = markData or {}
        if markData.MagicBulletHash == currentHash and markData.MagicTargetID == uniqueID then
            return
        end

        local PhysicsAsset = EnemyMesh.PhysicsAssetOverride
        if not Valid(PhysicsAsset) and EnemyMesh.SkeletalMesh then
            PhysicsAsset = EnemyMesh.SkeletalMesh.PhysicsAsset
        end

        if Valid(PhysicsAsset) and PhysicsAsset.SkeletalBodySetups then
            local PhysAssetName = "DefaultPhys"
            pcall(function() PhysAssetName = PhysicsAsset:GetName() end)

            if _G.AK_ModdedPhysAssets[PhysAssetName] ~= currentHash then
                _G.AK_OrigHitboxes[PhysAssetName] = _G.AK_OrigHitboxes[PhysAssetName] or {}
                local OrigHitboxData = _G.AK_OrigHitboxes[PhysAssetName]

                local SkeletalBodySetups = PhysicsAsset.SkeletalBodySetups
                local numSetups = type(SkeletalBodySetups.Num) == "function"
                    and SkeletalBodySetups:Num() or #SkeletalBodySetups
                local limit = numSetups > 50 and 50 or numSetups

                for i = 1, limit do
                    local BodySetup = type(SkeletalBodySetups.Get) == "function"
                        and SkeletalBodySetups:Get(i - 1) or SkeletalBodySetups[i]
                    if Valid(BodySetup) then
                        local LowerBoneName = string.lower(tostring(BodySetup.BoneName))
                        local MatchedBoneKey = nil
                        for k, _ in pairs(BoneScaleMap) do
                            if string.find(LowerBoneName, k, 1, true) then
                                MatchedBoneKey = k
                                break
                            end
                        end

                        if MatchedBoneKey then
                            local TargetScale = runInject and BoneScaleMap[MatchedBoneKey] or 1.0
                            local AggGeom = BodySetup.AggGeom
                            local BoxElems = AggGeom and AggGeom.BoxElems or BodySetup.BoxElems
                            local SphereElems = AggGeom and AggGeom.SphereElems or BodySetup.SphereElems
                            local SphylElems = AggGeom and AggGeom.SphylElems or BodySetup.SphylElems

                            local BoxElem = GetFirstElemSafe(BoxElems)
                            local SphereElem = GetFirstElemSafe(SphereElems)
                            local SphylElem = GetFirstElemSafe(SphylElems)

                            if not OrigHitboxData[MatchedBoneKey] then
                                OrigHitboxData[MatchedBoneKey] = { Box = nil, Sphere = nil, Sphyl = nil }
                                if BoxElem then
                                    OrigHitboxData[MatchedBoneKey].Box = { X = BoxElem.X, Y = BoxElem.Y, Z = BoxElem.Z }
                                end
                                if SphereElem then
                                    OrigHitboxData[MatchedBoneKey].Sphere = { Radius = SphereElem.Radius }
                                end
                                if SphylElem then
                                    OrigHitboxData[MatchedBoneKey].Sphyl = { Radius = SphylElem.Radius, Length = SphylElem.Length }
                                end
                            end

                            local OrigElemData = OrigHitboxData[MatchedBoneKey]

                            if OrigElemData.Box and BoxElem then
                                BoxElem.X = OrigElemData.Box.X * TargetScale
                                BoxElem.Y = OrigElemData.Box.Y * TargetScale
                                BoxElem.Z = OrigElemData.Box.Z * TargetScale
                                if type(BoxElems.Set) == "function" then BoxElems:Set(0, BoxElem) else BoxElems[1] = BoxElem end
                                if AggGeom then AggGeom.BoxElems = BoxElems; BodySetup.AggGeom = AggGeom else BodySetup.BoxElems = BoxElems end
                            end

                            if OrigElemData.Sphere and SphereElem then
                                SphereElem.Radius = OrigElemData.Sphere.Radius * TargetScale
                                if type(SphereElems.Set) == "function" then SphereElems:Set(0, SphereElem) else SphereElems[1] = SphereElem end
                                if AggGeom then AggGeom.SphereElems = SphereElems; BodySetup.AggGeom = AggGeom else BodySetup.SphereElems = SphereElems end
                            end

                            if OrigElemData.Sphyl and SphylElem then
                                SphylElem.Radius = OrigElemData.Sphyl.Radius * TargetScale
                                SphylElem.Length = OrigElemData.Sphyl.Length * TargetScale
                                if type(SphylElems.Set) == "function" then SphylElems:Set(0, SphylElem) else SphylElems[1] = SphylElem end
                                if AggGeom then AggGeom.SphylElems = SphylElems; BodySetup.AggGeom = AggGeom else BodySetup.SphylElems = SphylElems end
                            end
                        end
                    end
                end
                _G.AK_ModdedPhysAssets[PhysAssetName] = currentHash
            end

            if EnemyMesh.SetPhysicsAsset then EnemyMesh:SetPhysicsAsset(PhysicsAsset) end
            EnemyMesh.PhysicsAssetOverride = PhysicsAsset

            markData.MagicBulletHash = currentHash
            markData.MagicTargetID = uniqueID
        end
    end)
end

local function InstallAutoHeadHook()
    pcall(function()
        local EAvatarDamagePosition = import("EAvatarDamagePosition")
        if not EAvatarDamagePosition then return end
        local modulesToHook = {
            "GameLua.Mod.BaseMod.Common.Weapon.ShootWeaponEntity",
            "GameLua.Logic.Weapon.ShootWeaponEntity",
        }
        for _, path in ipairs(modulesToHook) do
            local hitLogic = package.loaded[path]
            if hitLogic and not hitLogic._AutoHeadHooked then
                local orig1 = hitLogic.GetHitBodyType
                hitLogic.GetHitBodyType = function(self, ImpactResult, InImpactVec)
                    if _G.LexusConfig and _G.LexusConfig.AutoHead then
                        return EAvatarDamagePosition.BigHead
                    end
                    if orig1 then return orig1(self, ImpactResult, InImpactVec) end
                end
                local orig2 = hitLogic.GetHitBodyTypeByHitPos
                hitLogic.GetHitBodyTypeByHitPos = function(self, InImpactVec)
                    if _G.LexusConfig and _G.LexusConfig.AutoHead then
                        return EAvatarDamagePosition.BigHead
                    end
                    if orig2 then return orig2(self, InImpactVec) end
                end
                hitLogic._AutoHeadHooked = true
            end
        end
    end)
end

local function MagicBulletTick()
    if _G._MOD_EXPIRED then return end
    InstallAutoHeadHook()
    local cfg = _G.LexusConfig
    if not cfg then return end

    -- ▼▼▼ BUTTON PERMISSION: _G.LexusConfig.MagicBullet (ON/OFF in hamster.lua) ▼▼▼
    -- Jab button OFF ho, tick ko chalne do taaki hitboxes original size pe restore ho jaye.
    -- runInject = false → currentHash = "OFF" → TargetScale = 1.0 → hitbox inflate undo.
    -- ▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼▼

    pcall(function()
        local GameplayData = package.loaded["GameLua.GameCore.Data.GameplayData"]
            or require("GameLua.GameCore.Data.GameplayData")
        if not GameplayData then return end
        local pc = GameplayData.GetPlayerController and GameplayData.GetPlayerController()
        local localPlayer = Valid(pc) and pc:GetPlayerCharacterSafety() or nil
        if not Valid(localPlayer) then return end

        local allChars = {}
        if GameplayData.GetAllPlayerCharacters then
            allChars = GameplayData.GetAllPlayerCharacters() or {}
        end
        local myTeam = localPlayer.TeamID or 0
        _G.LexusState.EnemyMarks = _G.LexusState.EnemyMarks or {}

        for _, enemy in pairs(allChars) do
            if Valid(enemy) and enemy ~= localPlayer and (enemy.TeamID or 0) ~= myTeam then
                local key = tostring(enemy.PlayerKey or enemy)
                _G.LexusState.EnemyMarks[key] = _G.LexusState.EnemyMarks[key] or {}
                ApplyMagicBulletToEnemy(enemy, _G.LexusState.EnemyMarks[key])
            end
        end
    end)
end

_G.ApplyMagicBulletToEnemy = ApplyMagicBulletToEnemy
_G._MagicBulletTick = MagicBulletTick

if not _G._MagicBulletExtractedLoop then
    _G._MagicBulletExtractedLoop = true
    local ok, ticker = pcall(require, "common.time_ticker")
    if ok and ticker and ticker.AddTimerOnce then
        local function _mbLoop()
            pcall(MagicBulletTick)
            ticker.AddTimerOnce(0.1, _mbLoop)
        end
        ticker.AddTimerOnce(0.5, _mbLoop)
    end
end
















------ ending magic bullet ok


-- ============================================================================
-- SKELETON ESP (FULLY INTEGRATED & WORKING)
-- ============================================================================
do
  local FLC      = import("LinearColor") or _G.FLinearColor
  local FV2      = import("Vector2D") or _G.FVector2D
  local FSlate   = import("SlateColor") or _G.FSlateColor
  local WidgetLL = import("WidgetLayoutLibrary") or import("/Script/UMG.WidgetLayoutLibrary")
  local SB       = import("SlateBrush")
  local FVector  = _G.FVector or import("Vector")

  local WhiteTex = nil
  pcall(function() WhiteTex = CGame:NewObjectFromPath("/Script/Engine.Texture2D'/Game/UI/Texture/WhiteBox.WhiteBox'") end)
  if not WhiteTex then pcall(function() WhiteTex = CGame:NewObjectFromPath("/Engine/EngineResources/WhiteSquareTexture.WhiteSquareTexture") end) end

  local _slua = rawget(_G, "slua")
  local function Valid(o)
    if not o then return false end
    if _slua and _slua.isValid then local ok,v = pcall(_slua.isValid,o); if not ok or not v then return false end end
    return true
  end
  local _gpd
  local function GPD()
    if _gpd == nil then local ok,m = pcall(require, "GameLua.GameCore.Data.GameplayData"); if ok then _gpd = m end end
    return _gpd
  end
  local function IV(o) return o and slua and slua.isValid and slua.isValid(o) end

  local SK = {
    Canvas = nil, Widgets = {}, VisCache = {},
    SX = 1, SY = 1, OX = 0, OY = 0, TmpPos = nil,
    MaxDist = 50000, Thickness = 1.0,
    _hitResult = nil, _camLoc = nil, _camRot = nil, _camLocTime = 0,
    Chains = {
      {"head","neck_01","spine_03","spine_02","spine_01","pelvis"},
      {"neck_01","upperarm_r","lowerarm_r","hand_r"},
      {"neck_01","upperarm_l","lowerarm_l","hand_l"},
      {"pelvis","thigh_r","calf_r","foot_r"},
      {"pelvis","thigh_l","calf_l","foot_l"},
    },
    Fallbacks = {
      ["head"]={"head","Head","head_socket","Bip01_Head","Bip_Head"},
      ["neck_01"]={"neck_01","Neck_01","neck","Neck","Bip01_Neck"},
      ["spine_01"]={"spine_01","Spine_01","spine_1","Bip01_Spine"},
      ["spine_02"]={"spine_02","Spine_02","spine_2","Bip01_Spine1"},
      ["spine_03"]={"spine_03","Spine_03","spine_3","Bip01_Spine2"},
      ["pelvis"]={"pelvis","Pelvis","pelvis_01","hip","hips","Bip01_Pelvis"},
      ["upperarm_r"]={"upperarm_r","UpperArm_R","arm_r","Bip01_R_UpperArm"},
      ["lowerarm_r"]={"lowerarm_r","LowerArm_R","forearm_r","Bip01_R_Forearm"},
      ["hand_r"]={"hand_r","Hand_R","Bip01_R_Hand"},
      ["upperarm_l"]={"upperarm_l","UpperArm_L","arm_l","Bip01_L_UpperArm"},
      ["lowerarm_l"]={"lowerarm_l","LowerArm_L","forearm_l","Bip01_L_Forearm"},
      ["hand_l"]={"hand_l","Hand_L","Bip01_L_Hand"},
      ["thigh_r"]={"thigh_r","Thigh_R","upperleg_r","Bip01_R_Thigh"},
      ["calf_r"]={"calf_r","Calf_R","shin_r","Bip01_R_Calf"},
      ["foot_r"]={"foot_r","Foot_R","Bip01_R_Foot"},
      ["thigh_l"]={"thigh_l","Thigh_L","upperleg_l","Bip01_L_Thigh"},
      ["calf_l"]={"calf_l","Calf_L","shin_l","Bip01_L_Calf"},
      ["foot_l"]={"foot_l","Foot_L","Bip01_L_Foot"},
    },
    VisTestPoints = {"head","neck_01","spine_03","pelvis","upperarm_l","upperarm_r","thigh_l","thigh_r"},
  }
  _G.SK = SK

  local C_VIS = FLC(0, 1, 0, 1)
  local C_HID = FLC(1, 0, 0, 0.9)
  local Z_TOP = 999999
  local ClearAll

  local function InitCanvas()
    if IV(SK.Canvas) then return true end
    if next(SK.Widgets) then ClearAll() end
    local M; pcall(function() M = require("GameLua.Mod.BaseMod.Common.UI.InGameUITools").GetMainControlBaseUI() end)
    if M then
      if IV(M.CanvasPanel_42) then SK.Canvas = M.CanvasPanel_42; return true end
      if IV(M.CanvasPanel_0) then SK.Canvas = M.CanvasPanel_0; return true end
      if M.GetRootWidget and IV(M:GetRootWidget()) then SK.Canvas = M:GetRootWidget(); return true end
    end
    pcall(function()
      local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
      if IV(pc) and IV(pc.MyHUD) then
        if IV(pc.MyHUD.CanvasPanel_42) then SK.Canvas = pc.MyHUD.CanvasPanel_42
        elseif IV(pc.MyHUD.CanvasPanel_0) then SK.Canvas = pc.MyHUD.CanvasPanel_0 end
      end
    end)
    return IV(SK.Canvas)
  end

  local function RefreshTransform(pc)
    if not IV(SK.Canvas) then return end
    local ok = false
    pcall(function()
      local SBL = import("SlateBlueprintLibrary") or import("/Script/UMG.SlateBlueprintLibrary")
      if SBL and SBL.AbsoluteToLocal then
        local cg = SK.Canvas:GetCachedGeometry()
        if cg then
          local p0 = SBL.AbsoluteToLocal(cg, FV2(0,0))
          local p1 = SBL.AbsoluteToLocal(cg, FV2(100,100))
          if p0 and p1 then
            SK.SX = (p1.X - p0.X) / 100
            SK.SY = (p1.Y - p0.Y) / 100
            SK.OX = p0.X; SK.OY = p0.Y
            ok = true
          end
        end
      end
    end)
    if not ok then
      local sc = 1.0
      pcall(function()
        if WidgetLL and WidgetLL.GetViewportScale then
          local v = WidgetLL.GetViewportScale(pc)
          if v and v > 0 then sc = v end
        end
      end)
      SK.SX = 1/sc; SK.SY = 1/sc; SK.OX = 0; SK.OY = 0
    end
  end

  local function GetCamData(pc)
    local now = os.clock()
    if SK._camLoc and SK._camRot and (now - SK._camLocTime) < 0.1 then return SK._camLoc, SK._camRot end
    local loc, rot = nil, nil
    pcall(function()
      local GS = import("GameplayStatics")
      if GS and GS.GetPlayerCameraManager then
        local camMgr = GS.GetPlayerCameraManager(pc, 0)
        if Valid(camMgr) then loc = camMgr:GetCameraLocation(); rot = camMgr:GetCameraRotation() end
      end
    end)
    SK._camLoc = loc; SK._camRot = rot; SK._camLocTime = now
    return loc, rot
  end

  local function IsBehindCamera(camLoc, camRot, worldLoc)
    if not camLoc or not camRot or not worldLoc then return false end
    local yaw = math.rad(camRot.Yaw); local pitch = math.rad(camRot.Pitch)
    local forwardX = math.cos(yaw) * math.cos(pitch); local forwardY = math.sin(yaw) * math.cos(pitch); local forwardZ = math.sin(pitch)
    local dx = worldLoc.X - camLoc.X; local dy = worldLoc.Y - camLoc.Y; local dz = worldLoc.Z - camLoc.Z
    return (dx * forwardX + dy * forwardY + dz * forwardZ) <= 100.0
  end

  local function ToCanvas(pc, world)
    if not Valid(pc) or not world then return false, 0, 0 end
    if world.X == 0 and world.Y == 0 and world.Z == 0 then return false, 0, 0 end
    local camLoc, camRot = GetCamData(pc)
    if IsBehindCamera(camLoc, camRot, world) then return false, 0, 0 end
    if not SK.TmpPos then SK.TmpPos = FV2(0,0) end
    local ok = false
    pcall(function()
      local r = pc:ProjectWorldLocationToScreen(world, SK.TmpPos, true)
      if r == true or r == 1 then ok = true end
    end)
    if not ok or (SK.TmpPos.X == 0 and SK.TmpPos.Y == 0) then return false, 0, 0 end
    if SK.TmpPos.X ~= SK.TmpPos.X or SK.TmpPos.Y ~= SK.TmpPos.Y then return false, 0, 0 end
    if SK.TmpPos.X > 6000 or SK.TmpPos.X < -2000 or SK.TmpPos.Y > 6000 or SK.TmpPos.Y < -2000 then return false, 0, 0 end
    return true, SK.TmpPos.X * SK.SX + SK.OX, SK.TmpPos.Y * SK.SY + SK.OY
  end

  local function GetMesh(c)
    if not Valid(c) then return nil end
    local m; pcall(function()
      if Valid(c.Mesh) then m = c.Mesh end
      if not Valid(m) then m = c:GetComponentByClass(import("/Script/Engine.SkeletalMeshComponent")) end
    end)
    return Valid(m) and m or nil
  end

  local function IsZeroVec(v) if not v then return true end return (v.X == 0 and v.Y == 0 and v.Z == 0) end

  local function BoneWorld(c, primary)
    if not Valid(c) or not primary then return nil end
    local m = GetMesh(c); if not Valid(m) then return nil end
    local cached = c._skBone and c._skBone[primary]
    if cached then
      local loc; pcall(function() loc = m:GetSocketLocation(cached) or m:GetBoneLocation(cached, 0) end)
      if loc and not IsZeroVec(loc) then return loc end
    end
    local names = SK.Fallbacks[primary] or {primary}
    for _, n in ipairs(names) do
      local loc; pcall(function() loc = m:GetSocketLocation(n) or m:GetBoneLocation(n, 0) end)
      if loc and not IsZeroVec(loc) then
        if not c._skBone then c._skBone = {} end
        c._skBone[primary] = n
        return loc
      end
    end
    if primary == "head" or primary == "pelvis" or primary == "foot_l" or primary == "foot_r" then
      local actorLoc = nil; pcall(function() actorLoc = c:K2_GetActorLocation() end)
      if actorLoc then
        local offset = (primary=="head" and 170) or (primary=="pelvis" and 85) or 5
        pcall(function() if c.bIsCrouched then offset = (primary=="head" and 125) or 55 end end)
        return FVector(actorLoc.X, actorLoc.Y, actorLoc.Z + offset)
      end
    end
    return nil
  end

  local function TraceVisible(pc, camLoc, worldPoint, target)
    local KSL = import("KismetSystemLibrary"); if not KSL or not KSL.LineTraceSingle then return false end
    if not SK._hitResult then local HR = import("HitResult"); SK._hitResult = HR and HR() or {} end
    local bHit = false; pcall(function() bHit = KSL.LineTraceSingle(pc, camLoc, worldPoint, 0, false, nil, 0, SK._hitResult, true) end)
    if not bHit then return true end
    local hitActor = nil; pcall(function() hitActor = SK._hitResult:GetActor() or SK._hitResult.Actor end)
    if hitActor == target then return true end
    if hitActor and type(hitActor.IsChildOf) == "function" then
      local isChild = false; pcall(function() isChild = hitActor:IsChildOf(target) end)
      if isChild then return true end
    end
    return false
  end

  local function IsEnemyVisible(pc, enemy)
    if not Valid(pc) or not Valid(enemy) then return false end
    local k = tostring(enemy); local now = os.clock()
    local e = SK.VisCache[k]; if e and (now - e.t) < 0.15 then return e.v end
    local camLoc = GetCamData(pc); if not camLoc then SK.VisCache[k] = {v=false, t=now}; return false end
    local visible = false
    for _, bone in ipairs(SK.VisTestPoints) do
      local pt = BoneWorld(enemy, bone)
      if pt and TraceVisible(pc, camLoc, pt, enemy) then visible = true; break end
    end
    if not visible and pc.LineOfSightTo then pcall(function() if pc:LineOfSightTo(enemy) then visible = true end end) end
    SK.VisCache[k] = {v=visible, t=now}; return visible
  end

  local function MakeLine()
    if not IV(SK.Canvas) then return nil end
    local W; pcall(function() W = CGame:NewObjectFromPath("/Script/UMG.Border", SK.Canvas) end)
    if not IV(W) then return nil end
    pcall(function()
      W:SetVisibility(UEnums.ESlateVisibility.Collapsed)
      if SB and WhiteTex then
        local br = SB(); br.ResourceObject = WhiteTex; br.TintColor = FSlate and FSlate(C_VIS) or C_VIS; br.DrawAs = 2; W:SetBrush(br)
      end
      W:SetBrushColor(C_VIS); W:SetRenderTransformPivot(FV2(0.0, 0.5))
    end)
    local S; pcall(function()
      S = SK.Canvas:AddChildToCanvas(W)
      if S then S:SetAutoSize(false); S:SetSize(FV2(0, 0)); S:SetZOrder(Z_TOP) end
    end)
    if not IV(S) then SK.Canvas = nil; pcall(function() W:RemoveFromParent(); W:ConditionalBeginDestroy() end); return nil end
    return { W=W, S=S, pos=FV2(0,0), size=FV2(0,0), cachedColor=nil }
  end

  local function SetLineColor(L, color)
    pcall(function()
      if SB and WhiteTex then
        local br = SB(); br.ResourceObject = WhiteTex; br.TintColor = FSlate and FSlate(color) or color; br.DrawAs = 2; L.W:SetBrush(br)
      end
      L.W:SetBrushColor(color)
    end)
  end

  local function DrawChain(pc, c, chain, ent, idx, col, thick, scratch)
    local lx, ly = nil, nil
    for _, bn in ipairs(chain) do
      local w = scratch[bn]; if w == nil then w = BoneWorld(c, bn) or false; scratch[bn] = w end
      local resolved = (w and w ~= false); local cx, cy = nil, nil
      if resolved then local on, x, y = ToCanvas(pc, w); if on then cx, cy = x, y end end
      if lx and cx and not (lx == 0 and ly == 0) and not (cx == 0 and cy == 0) then
        idx = idx + 1; local L = ent[idx]
        if not L or not IV(L.W) or not IV(L.S) then L = MakeLine(); if L then ent[idx] = L end end
        if L and IV(L.W) then
          if L.cachedColor ~= col then SetLineColor(L, col); L.cachedColor = col end
          local dx, dy = cx - lx, cy - ly; local len = math.sqrt(dx*dx + dy*dy)
          if len > 0.5 and len < 3000 then
            local ang = math.deg((math.atan2 and math.atan2(dy,dx)) or math.atan(dy,dx))
            L.pos.X = lx; L.pos.Y = ly - thick/2; L.size.X = len; L.size.Y = thick
            L.S:SetPosition(L.pos); L.S:SetSize(L.size)
            pcall(function() L.W:SetRenderAngle(ang) end)
            pcall(function() L.W:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible) end)
          else pcall(function() L.W:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end) end
        end
      end
      if resolved then lx, ly = cx, cy end
    end
    return idx
  end

  ClearAll = function()
    for _, ent in pairs(SK.Widgets) do
      for _, L in ipairs(ent) do if L and IV(L.W) then pcall(function() L.W:RemoveFromParent(); L.W:ConditionalBeginDestroy() end) end end
    end
    SK.Widgets = {}; SK.VisCache = {}
  end

  local function Tick()
    if not _G.LexusConfig.EspSkeletal then if next(SK.Widgets) then ClearAll() end; return end
    local GD = GPD(); if not GD then return end
    local pc = GD.GetPlayerController(); if not IV(pc) then return end
    local my; pcall(function() my = GD.GetPlayerCharacter() end); if not IV(my) then return end
    if not InitCanvas() then return end
    RefreshTransform(pc)
    local myTeam; pcall(function() myTeam = my.TeamID or (my.GetTeamID and my:GetTeamID()) end)
    local myLoc; pcall(function() myLoc = my:K2_GetActorLocation() end)
    local chars = {}
    pcall(function()
      local l = GD.GetAllPlayerCharacters()
      if l and #l > 0 then chars = l
      elseif Game and Game.GetAllPlayerPawns then
        local pw = Game:GetAllPlayerPawns()
        if pw then chars = pw end
      end
    end)
    local seen = {}
    for _, e in pairs(chars) do
      if IV(e) and e ~= my then
        local alive = true; pcall(function() if e.HealthStatus ~= nil then alive = (e.HealthStatus ~= 2) elseif e.bIsDead then alive = false end end)
        local tTeam; pcall(function() tTeam = e.TeamID or (e.GetTeamID and e:GetTeamID()) end)
        if alive and tTeam ~= myTeam then
          local dist = 0; if myLoc then pcall(function() dist = my:GetDistanceTo(e) end) end
          if dist <= SK.MaxDist then
            local k = tostring(e); seen[k] = true
            if not SK.Widgets[k] then SK.Widgets[k] = {} end
            local ent = SK.Widgets[k]; local vis = IsEnemyVisible(pc, e); local col = vis and C_VIS or C_HID
            local idx = 0; local scratch = {}
            for _, chain in ipairs(SK.Chains) do idx = DrawChain(pc, e, chain, ent, idx, col, SK.Thickness, scratch) end
            for i = idx + 1, #ent do if ent[i] and IV(ent[i].W) then pcall(function() ent[i].W:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end) end end
          end
        end
      end
    end
    for k, ent in pairs(SK.Widgets) do
      if not seen[k] then
        for _, L in ipairs(ent) do if L and IV(L.W) then pcall(function() L.W:RemoveFromParent(); L.W:ConditionalBeginDestroy() end) end end
        SK.Widgets[k] = nil; SK.VisCache[k] = nil
      end
    end
  end

  local function StartTicker()
    local ok = pcall(function()
      local t = require("common.time_ticker")
      if t and t.AddTimerLoop then t.AddTimerLoop(0, function() pcall(Tick) end, -1, 0.03); return true end
      return false
    end)
    if not ok then pcall(function() local t = require("common.time_ticker"); if t and t.AddTimerOnce then t.AddTimerOnce(1.0, StartTicker) end end) end
  end
  StartTicker()
  _G._SkeletonESPCleanup = ClearAll
end


-- ============================================================================
-- ESP BOX — Menu Toggle-Based (EspBox / EspLine / NameEsp / DistanceEsp / EspHealth / WallHack)
-- Extracted from MS.lua & adapted for _G.LexusConfig toggles
-- ============================================================================
do
    local FLC     = import("LinearColor") or _G.FLinearColor
    local FV2     = import("Vector2D")    or _G.FVector2D
    local FSlate  = import("SlateColor")  or _G.FSlateColor
    local FVector = _G.FVector or import("Vector")
    local WidgetLL = import("WidgetLayoutLibrary") or import("/Script/UMG.WidgetLayoutLibrary")
    local SB      = import("SlateBrush")

    local _slua = rawget(_G, "slua")
    local function IV(o) return o and _slua and _slua.isValid and _slua.isValid(o) end

    local WhiteTex = nil
    pcall(function() WhiteTex = CGame:NewObjectFromPath("/Script/Engine.Texture2D'/Game/UI/Texture/WhiteBox.WhiteBox'") end)
    if not WhiteTex then pcall(function() WhiteTex = CGame:NewObjectFromPath("/Engine/EngineResources/WhiteSquareTexture.WhiteSquareTexture") end) end

    local BX = {
        Canvas = nil,
        Widgets = {},
        SX = 1, SY = 1, OX = 0, OY = 0,
        TmpPos = nil,
        MaxDist = 50000,
        Thickness = 1.5,
        _camLoc = nil, _camRot = nil, _camLocTime = 0,
        _hitResult = nil,
    }

    local C_VIS   = FLC(0, 1, 1, 1)
    local C_HID   = FLC(1, 0, 0, 0.9)
    local C_NAME  = FLC(1, 1, 1, 1)
    local C_DIST  = FLC(1, 1, 0.2, 1)
    local C_LINE  = FLC(1, 1, 1, 0.7)
    local C_LINE_VIS = FLC(0, 1, 0, 1)      -- GREEN (visible line)
    local C_LINE_HID = FLC(1, 0, 0, 0.9)    -- RED (behind wall line)
    local C_HP_FG = FLC(1.0, 0.4, 0.75, 1.0)
    local C_HP_BG = FLC(0, 0, 0, 0.7)
    local Z_TOP   = 999998   -- slightly below skeleton (999999)

    local function InitCanvas()
        if IV(BX.Canvas) then return true end
        local M; pcall(function() M = require("GameLua.Mod.BaseMod.Common.UI.InGameUITools").GetMainControlBaseUI() end)
        if M then
            if IV(M.CanvasPanel_42) then BX.Canvas = M.CanvasPanel_42; return true end
            if IV(M.CanvasPanel_0)  then BX.Canvas = M.CanvasPanel_0;  return true end
            if M.GetRootWidget and IV(M:GetRootWidget()) then BX.Canvas = M:GetRootWidget(); return true end
        end
        pcall(function()
            local pc = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
            if IV(pc) and IV(pc.MyHUD) then
                if IV(pc.MyHUD.CanvasPanel_42) then BX.Canvas = pc.MyHUD.CanvasPanel_42
                elseif IV(pc.MyHUD.CanvasPanel_0) then BX.Canvas = pc.MyHUD.CanvasPanel_0 end
            end
        end)
        return IV(BX.Canvas)
    end

    local function RefreshTransform(pc)
        if not IV(BX.Canvas) then return end
        local ok = false
        pcall(function()
            local SBL = import("SlateBlueprintLibrary") or import("/Script/UMG.SlateBlueprintLibrary")
            if SBL and SBL.AbsoluteToLocal then
                local cg = BX.Canvas:GetCachedGeometry()
                if cg then
                    local p0 = SBL.AbsoluteToLocal(cg, FV2(0,0))
                    local p1 = SBL.AbsoluteToLocal(cg, FV2(100,100))
                    if p0 and p1 then
                        BX.SX = (p1.X - p0.X) / 100
                        BX.SY = (p1.Y - p0.Y) / 100
                        BX.OX = p0.X; BX.OY = p0.Y
                        ok = true
                    end
                end
            end
        end)
        if not ok then
            local sc = 1.0
            pcall(function()
                if WidgetLL and WidgetLL.GetViewportScale then
                    local v = WidgetLL.GetViewportScale(pc)
                    if v and v > 0 then sc = v end
                end
            end)
            BX.SX = 1/sc; BX.SY = 1/sc; BX.OX = 0; BX.OY = 0
        end
    end

    local function GetCamData(pc)
        local now = os.clock()
        if BX._camLoc and BX._camRot and (now - BX._camLocTime) < 0.1 then return BX._camLoc, BX._camRot end
        local loc, rot = nil, nil
        pcall(function()
            local GS = import("GameplayStatics")
            if GS and GS.GetPlayerCameraManager then
                local camMgr = GS.GetPlayerCameraManager(pc, 0)
                if IV(camMgr) then loc = camMgr:GetCameraLocation(); rot = camMgr:GetCameraRotation() end
            end
        end)
        BX._camLoc = loc; BX._camRot = rot; BX._camLocTime = now
        return loc, rot
    end

    local function IsBehindCamera(camLoc, camRot, worldLoc)
        if not camLoc or not camRot or not worldLoc then return false end
        local yaw = math.rad(camRot.Yaw); local pitch = math.rad(camRot.Pitch)
        local fX = math.cos(yaw)*math.cos(pitch); local fY = math.sin(yaw)*math.cos(pitch); local fZ = math.sin(pitch)
        local dx = worldLoc.X - camLoc.X; local dy = worldLoc.Y - camLoc.Y; local dz = worldLoc.Z - camLoc.Z
        return (dx*fX + dy*fY + dz*fZ) <= 100.0
    end

    local function ToCanvas(pc, world)
        if not IV(pc) or not world then return false, 0, 0 end
        if world.X == 0 and world.Y == 0 and world.Z == 0 then return false, 0, 0 end
        local camLoc, camRot = GetCamData(pc)
        if IsBehindCamera(camLoc, camRot, world) then return false, 0, 0 end
        if not BX.TmpPos then BX.TmpPos = FV2(0,0) end
        local ok = false
        pcall(function()
            local r = pc:ProjectWorldLocationToScreen(world, BX.TmpPos, true)
            if r == true or r == 1 then ok = true end
        end)
        if not ok or (BX.TmpPos.X == 0 and BX.TmpPos.Y == 0) then return false, 0, 0 end
        if BX.TmpPos.X ~= BX.TmpPos.X or BX.TmpPos.Y ~= BX.TmpPos.Y then return false, 0, 0 end
        if BX.TmpPos.X > 6000 or BX.TmpPos.X < -2000 or BX.TmpPos.Y > 6000 or BX.TmpPos.Y < -2000 then return false, 0, 0 end
        return true, BX.TmpPos.X * BX.SX + BX.OX, BX.TmpPos.Y * BX.SY + BX.OY
    end

    local function MakeBorder()
        if not IV(BX.Canvas) then return nil end
        local W; pcall(function() W = CGame:NewObjectFromPath("/Script/UMG.Border", BX.Canvas) end)
        if not IV(W) then return nil end
        pcall(function()
            W:SetVisibility(UEnums.ESlateVisibility.Collapsed)
            if SB and WhiteTex then
                local br = SB(); br.ResourceObject = WhiteTex
                br.TintColor = FSlate and FSlate(C_VIS) or C_VIS
                br.DrawAs = 2; W:SetBrush(br)
            end
            W:SetBrushColor(C_VIS)
            W:SetRenderTransformPivot(FV2(0.0, 0.5))
        end)
        local S; pcall(function()
            S = BX.Canvas:AddChildToCanvas(W)
            if S then S:SetAutoSize(false); S:SetSize(FV2(0,0)); S:SetZOrder(Z_TOP) end
        end)
        if not IV(S) then
            BX.Canvas = nil
            pcall(function() W:RemoveFromParent(); W:ConditionalBeginDestroy() end)
            return nil
        end
        return { W=W, S=S, pos=FV2(0,0), size=FV2(0,0), cachedColor=nil }
    end

    local function MakeText(size, alignX, alignY)
        if not IV(BX.Canvas) then return nil end
        local T; pcall(function() T = CGame:NewObjectFromPath("/Script/UMG.TextBlock", BX.Canvas) end)
        if not IV(T) then return nil end
        pcall(function()
            T:SetText("")
            T:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
            if T.Font then local f = T.Font f.Size = size or 12 T.Font = f end
        end)
        local S; pcall(function()
            S = BX.Canvas:AddChildToCanvas(T)
            if S then S:SetAutoSize(true); S:SetAlignment(FV2(alignX or 0.5, alignY or 0.5)); S:SetZOrder(Z_TOP) end
        end)
        if not IV(S) then
            BX.Canvas = nil
            pcall(function() T:RemoveFromParent(); T:ConditionalBeginDestroy() end)
            return nil
        end
        return { W=T, S=S }
    end

    local function SetBorderColor(B, color)
        pcall(function()
            if SB and WhiteTex then
                local br = SB(); br.ResourceObject = WhiteTex
                br.TintColor = FSlate and FSlate(color) or color
                br.DrawAs = 2; B.W:SetBrush(br)
            end
            B.W:SetBrushColor(color)
        end)
    end

    local function DrawSegment(B, x, y, w, h, color)
        if not B or not IV(B.W) then return end
        if B.cachedColor ~= color then SetBorderColor(B, color); B.cachedColor = color end
        B.pos.X = x; B.pos.Y = y; B.size.X = w; B.size.Y = h
        pcall(function()
            B.S:SetPosition(B.pos); B.S:SetSize(B.size)
            B.W:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
        end)
    end

    local function DrawRotatedSegment(B, x, y, w, h, angle, color)
        if not B or not IV(B.W) then return end
        if B.cachedColor ~= color then SetBorderColor(B, color); B.cachedColor = color end
        B.pos.X = x; B.pos.Y = y - h * 0.5; B.size.X = w; B.size.Y = h
        pcall(function()
            B.S:SetPosition(B.pos); B.S:SetSize(B.size)
            B.W:SetRenderAngle(angle)
            B.W:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
        end)
    end

    local function HideW(w)
        if w and IV(w.W) then pcall(function() w.W:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end) end
    end

    local function HideEntity(ent)
        HideW(ent.line); HideW(ent.top); HideW(ent.bottom); HideW(ent.left); HideW(ent.right)
        HideW(ent.nameText); HideW(ent.distText); HideW(ent.hpBg); HideW(ent.hpFill)
    end

    local function TraceVisible(pc, camLoc, worldPoint, target)
        local KSL = import("KismetSystemLibrary")
        if not KSL or not KSL.LineTraceSingle then return false end
        if not BX._hitResult then local HR = import("HitResult"); BX._hitResult = HR and HR() or {} end
        local bHit = false
        pcall(function() bHit = KSL.LineTraceSingle(pc, camLoc, worldPoint, 0, false, nil, 0, BX._hitResult, true) end)
        if not bHit then return true end
        local hitActor = nil; pcall(function() hitActor = BX._hitResult:GetActor() or BX._hitResult.Actor end)
        if hitActor == target then return true end
        if hitActor and type(hitActor.IsChildOf) == "function" then
            local isChild = false; pcall(function() isChild = hitActor:IsChildOf(target) end)
            if isChild then return true end
        end
        return false
    end

    -- ----- MAIN TICK -----
    local function TickESPBox()
        local cfg = _G.LexusConfig
        if not cfg then return end
        local anyOn = cfg.EspBox or cfg.EspLine or cfg.NameEsp or cfg.DistanceEsp or cfg.EspHealth
        if not anyOn then
            for _, ent in pairs(BX.Widgets) do HideEntity(ent) end
            return
        end

        local GD
        pcall(function() GD = require("GameLua.GameCore.Data.GameplayData") end)
        if not GD then return end
        local pc = GD.GetPlayerController(); if not IV(pc) then return end
        local my; pcall(function() my = GD.GetPlayerCharacter() end); if not IV(my) then return end
        if not InitCanvas() then return end
        RefreshTransform(pc)

        local myTeam; pcall(function() myTeam = my.TeamID or (my.GetTeamID and my:GetTeamID()) end)
        local myLoc;  pcall(function() myLoc = my:K2_GetActorLocation() end)
        local camLoc = GetCamData(pc)

        -- Bottom-center of canvas for line origin
        local vpW, vpH = 1080, 1920
        pcall(function()
            local screenW, screenH = 1920, 1080
            if WidgetLL and WidgetLL.GetViewportSize then
                local sz = WidgetLL.GetViewportSize(pc)
                if sz and sz.X and sz.Y then screenW = sz.X; screenH = sz.Y end
            end
            vpW = screenW * BX.SX + BX.OX
            vpH = screenH * BX.SY + BX.OY
        end)

        local chars = {}
        pcall(function()
            local l = GD.GetAllPlayerCharacters()
            if l and #l > 0 then chars = l
            elseif Game and Game.GetAllPlayerPawns then
                local pw = Game:GetAllPlayerPawns()
                if pw then chars = pw end
            end
        end)

        local seen = {}
        for _, e in pairs(chars) do
            if IV(e) and e ~= my then
                local alive = true
                pcall(function()
                    if e.HealthStatus ~= nil then alive = (e.HealthStatus ~= 2)
                    elseif e.bIsDead then alive = false end
                end)
                local tTeam; pcall(function() tTeam = e.TeamID or (e.GetTeamID and e:GetTeamID()) end)

                if alive and tTeam ~= myTeam then
                    local dist = 0
                    if myLoc then pcall(function() dist = my:GetDistanceTo(e) end) end
                    if dist <= BX.MaxDist then
                        local k = (e.PlayerKey and tostring(e.PlayerKey)) or tostring(e)
                        seen[k] = true

                        local actorLoc; pcall(function() actorLoc = e:K2_GetActorLocation() end)
                        if actorLoc then
                            local isCrouch = false
                            pcall(function() isCrouch = e.bIsCrouched == true end)
                            local headOff = isCrouch and 120 or 175
                            local feetOff = -88

                            local headWorld = FVector(actorLoc.X, actorLoc.Y, actorLoc.Z + headOff)
                            local feetWorld = FVector(actorLoc.X, actorLoc.Y, actorLoc.Z + feetOff)

                            local okH, hx, hy = ToCanvas(pc, headWorld)
                            local okF, fx, fy = ToCanvas(pc, feetWorld)

                            if okH and okF and hy < fy then
                                local boxH = fy - hy
                                local boxW = boxH * 0.42
                                local left   = (hx + fx) * 0.5 - boxW * 0.5
                                local right  = left + boxW
                                local top    = hy
                                local bottom = fy

                                if not BX.Widgets[k] then
                                    BX.Widgets[k] = {
                                        line     = MakeBorder(),
                                        top      = MakeBorder(),
                                        bottom   = MakeBorder(),
                                        left     = MakeBorder(),
                                        right    = MakeBorder(),
                                        nameText = MakeText(13, 0.5, 1.0),
                                        distText = MakeText(12, 0.5, 0.0),
                                        hpBg     = MakeBorder(),
                                        hpFill   = MakeBorder(),
                                    }
                                end
                                local ent = BX.Widgets[k]

-- Visibility color (WallHack forces visible)
local visColor = C_HID
local lineColor = C_LINE_HID            -- 🔥 NEW: default red
if camLoc and TraceVisible(pc, camLoc, headWorld, e) then
    visColor = C_VIS
    lineColor = C_LINE_VIS              -- 🔥 NEW: green if visible
end

                                -- Line from bottom-center to head
                                if cfg.EspLine and ent.line and IV(ent.line.W) then
                                    local lx = vpW * 0.5
                                    local ly = vpH
                                    local dx = hx - lx
                                    local dy = hy - ly
                                    local len = math.sqrt(dx*dx + dy*dy)
                                    if len > 2 and len < 5000 then
                                        local ang = math.deg(math.atan2 and math.atan2(dy, dx) or math.atan(dy, dx))
                                        DrawRotatedSegment(ent.line, lx, ly, len, 1.2, ang, lineColor)
                                    else HideW(ent.line) end
                                else HideW(ent.line) end

                                -- Box borders
                                if cfg.EspBox then
                                    local T = BX.Thickness
                                    DrawSegment(ent.top,    left,       top,        boxW, T,    visColor)
                                    DrawSegment(ent.bottom, left,       bottom - T, boxW, T,    visColor)
                                    DrawSegment(ent.left,   left,       top,        T,    boxH, visColor)
                                    DrawSegment(ent.right,  right - T,  top,        T,    boxH, visColor)
                                else
                                    HideW(ent.top); HideW(ent.bottom); HideW(ent.left); HideW(ent.right)
                                end

-- Name (Fixed: Numbers removed from names)
if cfg.NameEsp and ent.nameText and IV(ent.nameText.W) then
    local name = ""
    pcall(function() 
        local ps = e.PlayerState
        if not ps and e.GetPlayerState then ps = e:GetPlayerState() end
        
        if ps and slua.isValid(ps) then
            name = ps.PlayerName
            if (not name or name == "") and ps.GetPlayerName then
                name = ps:GetPlayerName()
            end
        end
        
        if (not name or name == "") and e.GetPlayerName then 
            name = e:GetPlayerName() 
        end
        if (not name or name == "") then 
            name = e.PlayerName 
        end
    end)
    
    if name ~= "" and name ~= nil then
        pcall(function()
            -- ✅ FIX: Naam me se saare numbers hata do (roms842 -> roms)
            local displayName = string.gsub(tostring(name), "%d+", "")
            
            -- Agar kisi ka naam sirf numbers hi tha, toh original dikhao
            if displayName == "" then displayName = tostring(name) end

            ent.nameText.W:SetText(displayName)
            if FSlate then ent.nameText.W:SetColorAndOpacity(FSlate(C_NAME)) end
            ent.nameText.S:SetPosition(FV2((left + right) * 0.5, top - 2))
            ent.nameText.W:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
        end)
    else 
        HideW(ent.nameText) 
    end
else 
    HideW(ent.nameText) 
end

                                -- Distance
                                if cfg.DistanceEsp and ent.distText and IV(ent.distText.W) then
                                    local dstr = string.format("%dm", math.floor(dist / 100))
                                    pcall(function()
                                        ent.distText.W:SetText(dstr)
                                        if FSlate then ent.distText.W:SetColorAndOpacity(FSlate(C_DIST)) end
                                        ent.distText.S:SetPosition(FV2((left + right) * 0.5, bottom + 2))
                                        ent.distText.W:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible)
                                    end)
                                else HideW(ent.distText) end

                                -- HP bar
                                local hp = nil
                                pcall(function()
                                    hp = tonumber(e.Health) or tonumber(e.CurrentHealth)
                                    if hp == nil and e.GetHealth then hp = tonumber(e:GetHealth()) end
                                end)
                                if cfg.EspHealth and hp and ent.hpBg and ent.hpFill then
                                    local ratio = math.max(0, math.min(1, hp / 100))
                                    local barW = 3
                                    local barX = left - 6
                                    local barY = top
                                    local barH = boxH
                                    DrawSegment(ent.hpBg,   barX, barY, barW, barH, C_HP_BG)
                                    DrawSegment(ent.hpFill, barX, barY + barH * (1 - ratio), barW, barH * ratio, C_HP_FG)
                                else HideW(ent.hpBg); HideW(ent.hpFill) end
                            else
                                if BX.Widgets[k] then HideEntity(BX.Widgets[k]) end
                            end
                        end
                    end
                end
            end
        end

        for k, ent in pairs(BX.Widgets) do
            if not seen[k] then HideEntity(ent) end
        end
    end

    local function StartBoxTicker()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(TickESPBox) end, -1, 0.03)
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, StartBoxTicker) end
            end)
        end
    end
    StartBoxTicker()
    _G._BoxESPCleanup = function()
        for _, ent in pairs(BX.Widgets) do HideEntity(ent) end
        BX.Widgets = {}
        BX.Canvas = nil
    end

    Log("[ESP BOX] Loaded — toggles: EspBox / EspLine / NameEsp / DistanceEsp / EspHealth / WallHack")
end


----- Enemy Counter Starting 

-- ============================================================================
-- ENEMY COUNTER — ULTIMATE PREMIUM (Center + Pink Enemy + Yellow Bot)
-- ============================================================================
do
    local FLC      = import("LinearColor") or _G.FLinearColor
    local FV2      = import("Vector2D")    or _G.FVector2D
    local FSlate   = import("SlateColor")  or _G.FSlateColor

    local _slua = rawget(_G, "slua")
    local function IV(o) return o and _slua and _slua.isValid and _slua.isValid(o) end

    local EC = {
        Canvas = nil,
        RootPanel = nil,
        EnemyText = nil,
        BotText = nil,
        LastUpdate = 0,
    }

    local function InitUI()
        local M
        pcall(function() M = require("GameLua.Mod.BaseMod.Common.UI.InGameUITools").GetMainControlBaseUI() end)
        if not M then return false end
        
        local currentCanvas = nil
        if IV(M.CanvasPanel_42) then currentCanvas = M.CanvasPanel_42 
        elseif IV(M.CanvasPanel_0) then currentCanvas = M.CanvasPanel_0 end
        
        if not currentCanvas then return false end
        
        if not IV(EC.RootPanel) or EC.Canvas ~= currentCanvas then
            if IV(EC.RootPanel) then pcall(function() EC.RootPanel:RemoveFromParent() end) end
            
            EC.Canvas = currentCanvas
            EC.RootPanel = nil
            EC.EnemyText = nil
            EC.BotText = nil
            
            pcall(function()
                -- 1. Main Container (Top Center)
                EC.RootPanel = CGame:NewObjectFromPath("/Script/UMG.CanvasPanel", EC.Canvas)
                if not IV(EC.RootPanel) then return end
                
                local rootSlot = EC.Canvas:AddChildToCanvas(EC.RootPanel)
                if rootSlot then
                    rootSlot:SetAutoSize(false)
                    rootSlot:SetSize(FV2(300, 50)) 
                    
                    local anchors = rootSlot:GetAnchors()
                    if anchors then
                        anchors.Minimum = FV2(0.5, 0.0)
                        anchors.Maximum = FV2(0.5, 0.0)
                        rootSlot:SetAnchors(anchors)
                    end
                    rootSlot:SetAlignment(FV2(0.5, 0.5))
                    rootSlot:SetPosition(FV2(0, 55)) -- 🎯 Top Center Position (Compass ke niche)
                    rootSlot:SetZOrder(999999)
                end
                
                -- 2. Transparent Glass Background
                local glassBg = CGame:NewObjectFromPath("/Script/UMG.Border", EC.RootPanel)
                if IV(glassBg) then
                    glassBg:SetBrushColor(FLC(0.02, 0.02, 0.02, 0.75)) -- Deep Dark Glass
                    local bgSlot = EC.RootPanel:AddChildToCanvas(glassBg)
                    if bgSlot then
                        bgSlot:SetAutoSize(false)
                        bgSlot:SetPosition(FV2(0, 0))
                        bgSlot:SetSize(FV2(240, 34))
                        bgSlot:SetAlignment(FV2(0.5, 0.5))
                        local a1 = bgSlot:GetAnchors()
                        if a1 then a1.Minimum = FV2(0.5, 0.5); a1.Maximum = FV2(0.5, 0.5); bgSlot:SetAnchors(a1) end
                    end
                end

                -- 3. Premium Gold Lines (Top & Bottom)
                local topLine = CGame:NewObjectFromPath("/Script/UMG.Border", EC.RootPanel)
                if IV(topLine) then
                    topLine:SetBrushColor(FLC(1.0, 0.8, 0.2, 1.0)) -- Gold
                    local tSlot = EC.RootPanel:AddChildToCanvas(topLine)
                    if tSlot then
                        tSlot:SetAutoSize(false); tSlot:SetPosition(FV2(0, -17)); tSlot:SetSize(FV2(240, 2)); tSlot:SetAlignment(FV2(0.5, 0.5))
                        local a2 = tSlot:GetAnchors(); if a2 then a2.Minimum = FV2(0.5, 0.5); a2.Maximum = FV2(0.5, 0.5); tSlot:SetAnchors(a2) end
                    end
                end

                local botLine = CGame:NewObjectFromPath("/Script/UMG.Border", EC.RootPanel)
                if IV(botLine) then
                    botLine:SetBrushColor(FLC(1.0, 0.8, 0.2, 1.0)) -- Gold
                    local bSlot = EC.RootPanel:AddChildToCanvas(botLine)
                    if bSlot then
                        bSlot:SetAutoSize(false); bSlot:SetPosition(FV2(0, 17)); bSlot:SetSize(FV2(240, 2)); bSlot:SetAlignment(FV2(0.5, 0.5))
                        local a3 = bSlot:GetAnchors(); if a3 then a3.Minimum = FV2(0.5, 0.5); a3.Maximum = FV2(0.5, 0.5); bSlot:SetAnchors(a3) end
                    end
                end

                -- 4. ENEMY Text (PINK COLOR) - Left Side
                EC.EnemyText = CGame:NewObjectFromPath("/Script/UMG.TextBlock", EC.RootPanel)
                if IV(EC.EnemyText) then
                    EC.EnemyText:SetText("ENEMIES: 0")
                    if FSlate then EC.EnemyText:SetColorAndOpacity(FSlate(FLC(1.0, 0.2, 0.6, 1.0))) -- Hot Pink
                    else EC.EnemyText:SetColorAndOpacity(FLC(1.0, 0.2, 0.6, 1.0)) end
                    
                    if EC.EnemyText.Font then local f = EC.EnemyText.Font f.Size = 16 EC.EnemyText.Font = f end
                    
                    local eSlot = EC.RootPanel:AddChildToCanvas(EC.EnemyText)
                    if eSlot then
                        eSlot:SetAutoSize(true)
                        eSlot:SetPosition(FV2(-10, 0)) 
                        eSlot:SetAlignment(FV2(1.0, 0.5)) -- Right Aligned (Center ki taraf)
                        local a4 = eSlot:GetAnchors(); if a4 then a4.Minimum = FV2(0.5, 0.5); a4.Maximum = FV2(0.5, 0.5); eSlot:SetAnchors(a4) end
                    end
                end

                -- 5. BOT Text (YELLOW COLOR) - Right Side
                EC.BotText = CGame:NewObjectFromPath("/Script/UMG.TextBlock", EC.RootPanel)
                if IV(EC.BotText) then
                    EC.BotText:SetText("BOTS: 0")
                    if FSlate then EC.BotText:SetColorAndOpacity(FSlate(FLC(1.0, 0.9, 0.0, 1.0))) -- Yellow/Gold
                    else EC.BotText:SetColorAndOpacity(FLC(1.0, 0.9, 0.0, 1.0)) end
                    
                    if EC.BotText.Font then local f = EC.BotText.Font f.Size = 16 EC.BotText.Font = f end
                    
                    local bTextSlot = EC.RootPanel:AddChildToCanvas(EC.BotText)
                    if bTextSlot then
                        bTextSlot:SetAutoSize(true)
                        bTextSlot:SetPosition(FV2(10, 0)) 
                        bTextSlot:SetAlignment(FV2(0.0, 0.5)) -- Left Aligned (Center se dur)
                        local a5 = bTextSlot:GetAnchors(); if a5 then a5.Minimum = FV2(0.5, 0.5); a5.Maximum = FV2(0.5, 0.5); bTextSlot:SetAnchors(a5) end
                    end
                end
                
                -- Default chhupao
                EC.RootPanel:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed)
            end)
        end
        return IV(EC.RootPanel)
    end

local function TickEnemyCounter()
    -- 🔥 Toggle OFF Check (Sahi Permission)
    if not _G.LexusConfig or not _G.LexusConfig.EnemyCounter then
        if IV(EC.RootPanel) then
            pcall(function() EC.RootPanel:SetWidgetVisibility(UEnums.ESlateVisibility.Collapsed) end)
        end
        return
    end

    local now = os.clock()
    if (now - EC.LastUpdate) < 0.2 then return end
    EC.LastUpdate = now

    if not InitUI() then return end

    local GD
    pcall(function() GD = require("GameLua.GameCore.Data.GameplayData") end)
    if not GD then return end
    local pc = GD.GetPlayerController(); if not IV(pc) then return end
    local my; pcall(function() my = GD.GetPlayerCharacter() end); if not IV(my) then return end

    local myTeam = -1
    pcall(function() myTeam = my.TeamID or (my.GetTeamID and my:GetTeamID()) or -1 end)

    local chars = {}
    pcall(function() local l = GD.GetAllPlayerCharacters(); if l then chars = l end end)

    local realEnemies = 0
    local botsAlive = 0

for _, e in pairs(chars) do
    if IV(e) and e ~= my then
        local alive = true
        pcall(function()
            if e.HealthStatus ~= nil then alive = (e.HealthStatus ~= 2)
            elseif e.bIsDead then alive = false end
        end)

        if alive then
            local tTeam = -1
            pcall(function() tTeam = e.TeamID or (e.GetTeamID and e:GetTeamID()) or -1 end)
            
            if tTeam ~= myTeam then
                local isBot = false
                
                pcall(function()
                    -- 1. Direct Flags Check
                    if e.bIsAI == true or e.IsAI == true or e.bIsABot == true or e.bIsBot == true then 
                        isBot = true 
                    end
                    
                    -- 2. ENGINE LEVEL CHECK (Sabse strong check)
                    -- Agar character player ke control me nahi hai, toh wo 100% bot/AI hai
                    if e.IsPlayerControlled then
                        if e:IsPlayerControlled() == false then 
                            isBot = true 
                        end
                    end
                    
                    -- 3. AI Controller Check
                    local ctrl = e.Controller
                    if ctrl and slua.isValid(ctrl) then
                        if ctrl:IsA(import("AIController")) then 
                            isBot = true 
                        end
                    end
                    
                    -- 4. PlayerState Flags
                    local ps = e.PlayerState
                    if not ps and e.GetPlayerState then ps = e:GetPlayerState() end
                    if ps and slua.isValid(ps) then
                        if ps.bIsABot == true or ps.bIsBot == true or ps.bIsAI == true then 
                            isBot = true 
                        end
                    end
                end)

                -- Final Count Allocation
                if isBot then 
                    botsAlive = botsAlive + 1
                else 
                    realEnemies = realEnemies + 1 
                end
            end
        end
    end
end

    -- ✅ Force Visible & Update Text
    pcall(function()
        if IV(EC.EnemyText) then EC.EnemyText:SetText(string.format("ENEMIES: %d", realEnemies)) end
        if IV(EC.BotText) then EC.BotText:SetText(string.format("BOTS: %d", botsAlive)) end
        if IV(EC.RootPanel) then EC.RootPanel:SetWidgetVisibility(UEnums.ESlateVisibility.SelfHitTestInvisible) end
    end)
end

    local function StartCounterTicker()
        local ok = pcall(function()
            local t = require("common.time_ticker")
            if t and t.AddTimerLoop then
                t.AddTimerLoop(0, function() pcall(TickEnemyCounter) end, -1, 0.1) 
                return true
            end
            return false
        end)
        if not ok then
            pcall(function()
                local t = require("common.time_ticker")
                if t and t.AddTimerOnce then t.AddTimerOnce(1.0, StartCounterTicker) end
            end)
        end
    end
    StartCounterTicker()

    Log("[ENEMY COUNTER] Loaded — Ultimate Premium Center Look")
end

--- Enemy Counter Ending Done 

function BRPlayerCharacterBase:ctor()
end

function BRPlayerCharacterBase:_PostConstruct()
  BRPlayerCharacterBase.__super._PostConstruct(self)
  self:InitAddSpecialMoveInfo()
  self.bCanNearDeathGiveup = true
  print(bWriteLog and "BRPlayerCharacterBase:_PostConstruct bCanNearDeathGiveup true")
end

function BRPlayerCharacterBase:ReceiveBeginPlay()
  BRPlayerCharacterBase.__super.ReceiveBeginPlay(self)
  if _G._EnsureXFloatButton then
    pcall(_G._EnsureXFloatButton)
  end
  self:AddControlEvent(self, "MovementModeChangedDelegate", self.HandleOnMovementModeChangedNew, self)
  if self:HasAuthority() and self:CheckAddCheckFallingDistanceComponent() then
    local CheckFallingDistanceComponent_C = import("CheckFallingDistanceComponent")
    if slua.isValid(CheckFallingDistanceComponent_C) and not slua.isValid(self:GetComponentByClass(CheckFallingDistanceComponent_C)) then
      print(bWriteLog and "BRPlayerCharacterBase:ReceiveBeginPlay Add CheckFallingDistanceComponent")
      Game:AddComponent(CheckFallingDistanceComponent_C, self, "CheckFallingDistanceComponent")
    end
  end
  if slua.isValid(self.STCharacterMovement) then
    self.STCharacterMovement.bPositiveBlowUp = true
  end
  if self.Role == ENetRole.ROLE_AutonomousProxy then
    self:AddControlEvent(self, "OnPawnStateDisabled", self.OnPawnStateChange, self)
    self:AddControlEvent(self, "OnPawnStateEnabled", self.OnPawnStateChange, self)
    self:AddControlEventConditionOnly(self, "OnAttrChangeEventDelegate", {
      AttrName = { "bCanSelfRescue" }
    }, self.CharacterAttrChangeEvent, self)
  end
  if Client then
    printf(bWriteLog and "BRPlayerCharacterBase:ReceiveBeginPlay, PlayerKey:%u ", self.PlayerKey)
    GameplayData.AddCharacter(self.Object)
  else
    self:AddCommonEventWithConditions(EVENTTYPE_INGAME_NORMAL, EVENTID_GAME_MODE_STATE_CHANGE, {
      [1] = "FinishedState"
    }, self.HandleFinishedState, self)
  end
end

function BRPlayerCharacterBase:CharacterAttrChangeEvent(uPawn, AttrName, AttrVal)
  BRPlayerCharacterBase.__super.CharacterAttrChangeEvent(self, uPawn, AttrName, AttrVal)
  if self.Object ~= uPawn then return end
  if self.Role == ENetRole.ROLE_AutonomousProxy and AttrName == "bCanSelfRescue" then
    local uPlayerController = self:GetPlayerControllerSafety()
    if slua.isValid(uPlayerController) then
      uPlayerController:BroadcastUIMessage("UIMsg_CanSelfRescue", 0, "", "")
    end
  end
end

function BRPlayerCharacterBase:OnPawnStateChange(PawnState)
  print("BRPlayerCharacterBase:OnPawnStateChange:", PawnState)
  if PawnState == EPawnState.SwitchPP then
    local uPlayerController = self:GetPlayerControllerSafety()
    if slua.isValid(uPlayerController) then
      uPlayerController:BroadcastUIMessage("UIMsg_FPPModeChange", 0, "", "")
    end
  end
end

function BRPlayerCharacterBase:HandleFinishedState()
  print(bWriteLog and "BRPlayerCharacterBase:HandleFinishedState", self.STCharacterMovement)
  if slua.isValid(self.STCharacterMovement) and self.STCharacterMovement.SetDynamicSimpleQueryConfigDisable then
    local EDynamicSimpleQueryConfigDisableMask = import("EDynamicSimpleQueryConfigDisableMask")
    self.STCharacterMovement:SetDynamicSimpleQueryConfigDisable(EDynamicSimpleQueryConfigDisableMask.Bit0, true)
  end
end

function BRPlayerCharacterBase:CheckAddCheckFallingDistanceComponent()
  if CGameMode and CGameMode.GameModeType and CGameState and CGameState.GameModeID then
    local GameModeType = CGameMode.GameModeType
    local GameModeID = tonumber(CGameState.GameModeID)
    local bModeTypeSatisfy = GameModeType == EGameModeType.ETypicalGameMode or GameModeType == EGameModeType.EFourInOneGameMode or GameModeType == EGameModeType.EHeavyWeaponGameMode
    local bModeIDSatisfy = not MatchModeIds[GameModeID]
    print(bWriteLog and bWriteLog and "BRPlayerCharacterBase:CheckAddCheckFallingDistanceComponent:", GameModeType, GameModeID, bModeTypeSatisfy, bModeIDSatisfy)
    return bModeTypeSatisfy and bModeIDSatisfy
  end
  return false
end

function BRPlayerCharacterBase:LuaHandleParachuteStateChanged(LastParachuteState, NewParachuteState)
  BRPlayerCharacterBase.__super.LuaHandleParachuteStateChanged(self, LastParachuteState, NewParachuteState)
  if not Client then
    local uCurrentPlayerControl = self:GetPlayerControllerSafety()
    if slua.isValid(uCurrentPlayerControl) and uCurrentPlayerControl.CheckParachuteOpenFeature then
      if NewParachuteState == EParachuteState.PS_Opening then
        if uCurrentPlayerControl.CheckParachuteOpenFeature.SatrtCheckShowParachuteCloseUI then
          uCurrentPlayerControl.CheckParachuteOpenFeature:SatrtCheckShowParachuteCloseUI()
        end
      elseif NewParachuteState == EParachuteState.PS_None then
        if uCurrentPlayerControl.CheckParachuteOpenFeature.RecoverParachuteOpenParam then
          uCurrentPlayerControl.CheckParachuteOpenFeature:RecoverParachuteOpenParam()
        end
        if uCurrentPlayerControl.CheckParachuteOpenFeature.ClearTimerAndState then
          uCurrentPlayerControl.CheckParachuteOpenFeature:ClearTimerAndState()
        end
      end
    end
  end
end

function BRPlayerCharacterBase:OnLanded()
  printf("BRPlayerCharacterBase:OnLanded PlayerKey:%d", self.PlayerKey)
  if self.HandleOnLanded then self:HandleOnLanded(-1) end
  if not Client then
    local uCurrentPlayerControl = self:GetPlayerControllerSafety()
    if slua.isValid(uCurrentPlayerControl) and uCurrentPlayerControl.CheckParachuteOpenFeature then
      if uCurrentPlayerControl.CheckParachuteOpenFeature.ClearTimerAndState then
        uCurrentPlayerControl.CheckParachuteOpenFeature:ClearTimerAndState()
      end
      if uCurrentPlayerControl.CheckParachuteOpenFeature.ResetCheckShowUI then
        uCurrentPlayerControl.CheckParachuteOpenFeature:ResetCheckShowUI()
      end
    end
  end
end

function BRPlayerCharacterBase:ReceiveEndPlay(EndPlayReason)
  BRPlayerCharacterBase.__super.ReceiveEndPlay(self, EndPlayReason)
  if Client then GameplayData.RemoveCharacter(self.Object) end
  if self.Role == ENetRole.ROLE_AutonomousProxy and _G._ResetMatchUIState then
    pcall(_G._ResetMatchUIState, "ReceiveEndPlay")
  end
end

function BRPlayerCharacterBase:IsWarGameMode()
  local uGameState = GameplayData:GetGameState()
  if slua.isValid(uGameState) and Game:IsClassOf(uGameState, STExtraGameStateBase) then
    return uGameState.GameModeType == EGameModeType.EWarGameMode
  else
    return false
  end
end

function BRPlayerCharacterBase:BPOnRecycled()
  print(bWriteLog and string.format("%s BPOnRecycled()", Game:GetPlainName(self.Object)))
  if Client then self:ResetMeshRelativeLocationAndRotation() end
end

function BRPlayerCharacterBase:BPOnRespawned()
  print(bWriteLog and string.format("%s BPOnRespawned()", Game:GetPlainName(self.Object)))
  if Client then self:ResetMeshRelativeLocationAndRotation() end
end

function BRPlayerCharacterBase:ReceiveOnRecycle()
  print(bWriteLog and string.format("%s IReusable:ReceiveOnRecycle()", Game:GetPlainName(self.Object)))
  if Client then
    self:ResetMeshRelativeLocationAndRotation()
    GameplayData.RemoveCharacter(self.Object)
  end
end

function BRPlayerCharacterBase:ReceiveOnSpawn()
  print(bWriteLog and string.format("%s IReusable:ReceiveOnSpawn()", Game:GetPlainName(self.Object)))
  if Client then
    self:ResetMeshRelativeLocationAndRotation()
    GameplayData.AddCharacter(self.Object)
  end
end

function BRPlayerCharacterBase:ResetMeshRelativeLocationAndRotation()
  if Game:IsValid(self.Object) and Game:IsValid(self.Mesh) then
    local uDefaultMeshRot = FRotator(0, -90, 0)
    local uDefaultMeshRelativeLoc = FVector(0, 0, 0)
    if self.Mesh.K2_SetRelativeRotation then
      self.Mesh:K2_SetRelativeRotation(uDefaultMeshRot, false, nil, false)
    end
    self:CacheInitialMeshOffset(uDefaultMeshRelativeLoc, uDefaultMeshRot)
    local vRelativeRot = self.Mesh.RelativeRotation
    local vBaseRotationOffset = self.BaseRotationOffset
    local vBaseRotation = Game:QuatToRotator(vBaseRotationOffset)
    print(bWriteLog and bWriteLog and string.format("%s ResetMeshRelativeLocationAndRotation() Mesh.RelativeRotation: %s %s %s   Pawn.BaseRotationOffset:%s %s %s ", Game:GetPlainName(self.Object), tostring(vRelativeRot.Pitch), tostring(vRelativeRot.Yaw), tostring(vRelativeRot.Roll), tostring(vBaseRotation.Pitch), tostring(vBaseRotation.Yaw), tostring(vBaseRotation.Roll)))
  end
end

function BRPlayerCharacterBase:HandleOnMovementModeChangedNew()
  print(bWriteLog and "BRPlayerCharacterBase:HandleOnMovementModeChanged11")
  if Game:IsValid(self.STCharacterMovement) and self.STCharacterMovement.MovementMode == EMovementMode.MOVE_Swimming and self:CheckBaseIsMoveable() then
    print(bWriteLog and "BRPlayerCharacterBase:HandleOnMovementModeChanged22")
    self.CharacterMovement:SetBase(nil, "", true)
  end
  if self.Role == ENetRole.ROLE_AutonomousProxy and Game:IsValid(self.STCharacterMovement) and self.STCharacterMovement.MovementMode == EMovementMode.MOVE_Walking and UIManager.UI_Config_InGame.ParachuteOpenUI then
    print(bWriteLog and "BRPlayerCharacterBase:HandleOnMovementModeChangedNew CloseUI")
    UIManager.CloseUI(UIManager.UI_Config_InGame.ParachuteOpenUI)
  end
end

function BRPlayerCharacterBase:BPOnMissPlayerDamageRecord() end

function BRPlayerCharacterBase:PreAttachedToVehicle()
  local IsDS = UKismetSystemLibrary.IsDedicatedServer(self)
  if not IsDS then return end
  local MainPlayerController = self:GetPlayerControllerSafety()
  if not slua.isValid(MainPlayerController) then return end
  local CharacterAvatarComp2_BP = self.CharacterAvatarComp2_BP
  if not slua.isValid(CharacterAvatarComp2_BP) then return end
  local CommerAvatarDataUtil = require("GameLua.Activity.Commercialize.GamePlay.CommerAvatarDataUtil")
  local changedVehicleId = CommerAvatarDataUtil:ChangeVehicleSkinByClothes(MainPlayerController, CharacterAvatarComp2_BP)
  local ESTExtraVehicleShapeType = import("ESTExtraVehicleShapeType")
  if changedVehicleId then
    local UAvatarUtils = import("AvatarUtils")
    if UAvatarUtils.GetVehicleShapeBySkinID(changedVehicleId) == ESTExtraVehicleShapeType.VST_Horse then
      local uCurPlayerState = self:GetPlayerStateSafety()
      if slua.isValid(uCurPlayerState) then
        print(bWriteLog and "  BRPlayerCharacterBase:PreAttachedToVehicle. changedVehicleId: " .. tostring(changedVehicleId))
        uCurPlayerState:AddGeneralCount(468, 1, false)
      end
    end
  end
end

function BRPlayerCharacterBase:ParachuteJump()
  local uPlayerController = self:GetControllerSafety()
  if slua.isValid(uPlayerController) then
    if not self:GetEnsure() then
      if uPlayerController:GetCurrentStateType() ~= EStateType.State_ParachuteJump and uPlayerController:GetCurrentStateType() ~= EStateType.State_ParachuteOpen then
        self:SwitchPoseState(ESTEPoseState.Stand, true, true, true, false)
        uPlayerController:ReInitParachuteItem()
        uPlayerController:ServerChangeStatePC(EStateType.State_ParachuteJump)
      end
      print(bWriteLog and "BRPlayerCharacterBase:ParachuteJump over")
    else
      EventSystem:postEvent(EVENTTYPE_INGAME_NORMAL, EVENTID_AI_CALL_PARACHUTE_JUMP, self.Object)
      print(bWriteLog and "BRPlayerCharacterBase:ParachuteJump AI JUMP over, Loc=", tostring(self:K2_GetActorLocation():ToString()))
    end
  end
end

function BRPlayerCharacterBase:OnMovementBaseChangedEvent(uCharacter, uNewMovementBase, uOldMovementBase)
  if uCharacter ~= self.Object then return end
  print(bWriteLog and string.format("BRPlayerCharacterBase:OnMovementBaseChangedEvent %s, Base: %s -> %s", uCharacter, uOldMovementBase, uNewMovementBase))
  local MedievalCrane = self:GetMedievalCraneFromBase(uNewMovementBase)
  if MedievalCrane and MedievalCrane.AddCharacter then
    MedievalCrane:AddCharacter(self.Object)
  else
    MedievalCrane = self:GetMedievalCraneFromBase(uOldMovementBase)
    if MedievalCrane and MedievalCrane.RemoveCharacter then
      MedievalCrane:RemoveCharacter(self.Object)
    end
  end
end

function BRPlayerCharacterBase:GetMedievalCraneFromBase(Base)
  if not slua.isValid(Base) or not Base.GetOwner then return end
  local Lifter = Base:GetOwner()
  if not slua.isValid(Lifter) then return end
  if not Lifter.AddCharacter then return end
  return Lifter
end

function BRPlayerCharacterBase:CheckForbidFlaregun()
  local uPlayerState = self:GetPlayerStateSafety()
  if not slua.isValid(uPlayerState) then return false end
  if uPlayerState.CanUseFlaregun == false and self:IsLocallyControlled() then
    local uPlayerController = self:GetPlayerControllerSafety()
    if slua.isValid(uPlayerController) then
      uPlayerController:DisplayGameTipWithMsgID(48532)
    end
  end
  return not uPlayerState.CanUseFlaregun
end

function BRPlayerCharacterBase:ServerRPC_NearDeathGiveupRescue()
  self:HandleNearDeathGiveupRescue()
end

function BRPlayerCharacterBase:HandleNearDeathGiveupRescue()
  local uNearDeathComp = self.NearDeatchComponent
  if self:IsNearDeath() and slua.isValid(uNearDeathComp) and self.bCanNearDeathGiveup == true then
    local uPlayerState = self:GetPlayerStateSafety()
    if slua.isValid(uPlayerState) then uPlayerState:AddGeneralCount(1613, 1, false) end
    uNearDeathComp:TriggerGotoDieExplictly(self.Object)
  end
end

function BRPlayerCharacterBase:RPC_Server_GmPlayAction(actionId)
  log(bWriteLog and "  BRPlayerCharacterBase:RPC_Server_GmPlayAction.  actionId: " .. tostring(actionId))
  if USTExtraBlueprintFunctionLibrary.IsDevelopment() then
    log(bWriteLog and "  BRPlayerCharacterBase:RPC_Server_GmPlayAction. IsDevelopment actionId: " .. tostring(actionId))
    self:MulticastRPC_GmPlayAction(actionId)
  end
end

function BRPlayerCharacterBase:MulticastRPC_GmPlayAction(actionId)
  if not Client then return end
  log(bWriteLog and "  BRPlayerCharacterBase:MulticastRPC_GmPlayAction.  actionId: " .. tostring(actionId))
  local uPlayEmoteComp = self:GetPlayEmoteComponent()
  if not slua.isValid(uPlayEmoteComp) then return end
  local LogFilter = require("common.log_filter")
  LogFilter.SetLogTreeEnable(true)
  local animCfg = CDataTable.GetTableData("EmoteBPTable", actionId)
  if not animCfg then return end
  local handlePath = animCfg.Path
  local EmoteHandleAsset = slua.loadObject(handlePath)
  local assetsArray = slua.Array(UEnums.EPropertyClass.Struct, import("/Script/CoreUObject.SoftObjectPath"))
  local handle = EmoteHandleAsset()
  uPlayEmoteComp:OnLoadEmoteAssetBegin(handle, actionId, assetsArray, "")
  log(bWriteLog and "  BRPlayerCharacterBase:MulticastRPC_GmPlayAction. assetsArray:Num(): " .. tostring(assetsArray:Num()))
  local tb = FuncUtil.LuaArrayToTable(assetsArray)
  local asset_util = require("common.asset_util")
  local function loadLater() uPlayEmoteComp:OnLoadEmoteAssetEnd(handle, actionId, 0) end
  asset_util.GetAssetsArrayAsyncParallel(tb, loadLater)
end

function BRPlayerCharacterBase:RPC_Client_SetShouldCheckPassWall(bServerSyncShouldCheckPassWall)
  print(bWriteLog and "BRPlayerCharacterBase:RPC_Client_SetShouldCheckPassWall " .. tostring(bServerSyncShouldCheckPassWall))
  if slua.isValid(self.ParachuteComponent) then
    self.ParachuteComponent.bServerSyncShouldCheckPassWall = bServerSyncShouldCheckPassWall
  end
end

function BRPlayerCharacterBase:OnPlayerEnterCarryBoxState()
  self.Super:OnPlayerEnterCarryBoxState()
  local CharName = self:GetPlayerNameSafety()
  print(bWriteLog and string.format("DeadBoxLog BRPlayerCharacterBase:OnPlayerEnterCarryBoxState Role:%s PlayerKey:%s Name:%s", tostring(self.Role), tostring(self.PlayerKey), tostring(CharName)))
  if self.CarryDeadBoxFeature then self.CarryDeadBoxFeature:OnPlayerEnterCarryBoxState() end
end

function BRPlayerCharacterBase:OnPlayerLeaveCarryBoxState(bInIsInterrupt)
  self.Super:OnPlayerLeaveCarryBoxState(bInIsInterrupt)
  local CharName = self:GetPlayerNameSafety()
  print(bWriteLog and string.format("DeadBoxLog BRPlayerCharacterBase:OnPlayerLeaveCarryBoxState Role:%s PlayerKey:%s Name:%s bInIsInterrupt:%s", tostring(self.Role), tostring(self.PlayerKey), tostring(CharName), tostring(bInIsInterrupt)))
  if self.CarryDeadBoxFeature then self.CarryDeadBoxFeature:OnPlayerLeaveCarryBoxState(bInIsInterrupt) end
end

function BRPlayerCharacterBase:ServerRPC_CarryDeadBox(uInDeadBox)
  if slua.isValid(uInDeadBox) and Game:IsClassOf(uInDeadBox, import("/Script/ShadowTrackerExtra.PlayerTombBox")) and self.CarryDeadBoxFeature then
    self.CarryDeadBoxFeature:CarryDeadBox(uInDeadBox)
  end
end

function BRPlayerCharacterBase:SetAreaID(AreaID) self:SetAttrValue("AreaID", AreaID, -1) end
function BRPlayerCharacterBase:GetAreaID() return math.floor(self:GetAttrValue("AreaID") + 0.5) end

function BRPlayerCharacterBase:CannotChangeIntoPetSpectator()
  print(bWriteLog and "BRPlayerCharacterBase:CannotChangeIntoPetSpectator")
  return self.bCannotChangeIntoPetSpectator
end

function BRPlayerCharacterBase:DoModChangeToBT()
  print(bWriteLog and string.format("BRPlayerCharacterBase:DoModChangeToBT, PlayerKey=%s", tostring(self.PlayerKey)))
  if self:HasState(EPawnState.SpecialSuit) then
    self:TriggerEntrySkillWithID(4301101, true)
    print(bWriteLog and string.format("BRPlayerCharacterBase:DoModChangeToBT, PlayerKey=%s, HasState(EPawnState.SpecialSuit)", tostring(self.PlayerKey)))
  end
end

function BRPlayerCharacterBase:SwitchCameraToParachuteOpening()
  print(bWriteLog and "BRPlayerCharacterBase:SwitchCameraToParachuteOpening")
  self.Super:SwitchCameraToParachuteOpening()
  if self.ParachuteFormation and self.ParachuteFormation.ShouldApplyFormationCamera and self.ParachuteFormation:ShouldApplyFormationCamera() then
    self.ParachuteFormation:OverlayFormationCameraParams()
  end
end

function BRPlayerCharacterBase:SwitchCameraToParachuteFalling()
  print(bWriteLog and "BRPlayerCharacterBase:SwitchCameraToParachuteFalling")
  self.Super:SwitchCameraToParachuteFalling()
  if self.ParachuteFormation and self.ParachuteFormation.ShouldApplyFormationCamera and self.ParachuteFormation:ShouldApplyFormationCamera() then
    self.ParachuteFormation:OverlayFormationCameraParams()
  end
end

function BRPlayerCharacterBase:SwitchCameraToNormal()
  print(bWriteLog and "BRPlayerCharacterBase:SwitchCameraToNormal")
  self.Super:SwitchCameraToNormal()
  if self.ParachuteFormation and self.ParachuteFormation.OnLandingClearFormationCamera then
    self.ParachuteFormation:OnLandingClearFormationCamera()
  end
end

function BRPlayerCharacterBase:SwitchWeaponCheck(Slot, IgnoreState)
  if self:HasState(EPawnState.AttachToOther) then
    local Weapon = self:GetWeaponBySlot(Slot)
    if slua.isValid(Weapon) then
      local WeaponID = Weapon:GetWeaponID()
      local AttachToOtherConfig = GamePlayTools.GetCurrentConfig("AttachToOtherConfig")
      if AttachToOtherConfig and AttachToOtherConfig.CheckIsWeaponInBlackList and AttachToOtherConfig.CheckIsWeaponInBlackList(WeaponID) then
        print(bWriteLog and "BRPlayerCharacterBase:SwitchWeaponCheck not allow switch weapon in AttachToOther, WeaponID: " .. tostring(WeaponID))
        local uPlayerController = self:GetPlayerControllerSafety()
        if Client and slua.isValid(uPlayerController) and uPlayerController.Role == ENetRole.ROLE_AutonomousProxy then
          uPlayerController:DisplayGameTipWithMsgID(47306)
        end
        return false
      end
    end
  end
  if self:HasState(EPawnState.WebSwing) and Slot ~= ESurviveWeaponPropSlot.SWPS_None and slua.isValid(self.STCharacterMovement) then
    local SpiderSwingObj = self.STCharacterMovement:GetSpecialMoveObjBySpecialMoveType(ESpecialMovementType.SPECIAL_MOVE_SpiderSwing)
    if slua.isValid(SpiderSwingObj) then
      local nCurState = SpiderSwingObj:GetCurMoveState()
      if nCurState == ESpiderSwingMoveState.Launching or nCurState == ESpiderSwingMoveState.Swinging then
        print(bWriteLog and "BRPlayerCharacterBase:SwitchWeaponCheck blocked by SpiderSwing state: " .. tostring(nCurState))
        return false
      end
    end
  end
  return self.Super:SwitchWeaponCheck(Slot, IgnoreState)
end


-- ============================================================
-- AUTO FEEDBACK SYSTEM (Telegram) - ALL RANKS SUPPORTED
-- ============================================================
local AutoFeedback = {
	Config = {
		ServerURL = "https://throbbing-sound-15b5.blackmagictoollogin.workers.dev/",
		TestMode = false
	},
	Hooked = false
}

local function AF_Log(message)
	print(string.format("[GRW_XD][%s] %s", os.date("%H:%M:%S"), tostring(message)))
end

local function AF_Notify(message)
	if _G.SAMEERNotify then
		pcall(_G.SAMEERNotify, message)
	end
end

local function AF_GetModule(name, allowRequire)
	local loaded = package and package.loaded and package.loaded[name]
	if loaded then return loaded end
	if allowRequire == false then return nil end
	local ok, module = pcall(require, name)
	if ok then return module end
	return nil
end

local function AF_AddTimerOnce(delay, callback)
	local ticker = AF_GetModule("common.time_ticker")
	if ticker and type(ticker.AddTimerOnce) == "function" then
		ticker.AddTimerOnce(delay, callback)
		return true
	end
	return false
end

local function AF_Base64Encode(data)
	if type(data) ~= "string" or #data == 0 then return "" end
	local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local output = {}
	local outputIndex = 0
	local index = 1
	while index <= #data - 2 do
		local a, b, c = string.byte(data, index, index + 2)
		local value = a * 65536 + b * 256 + c
		outputIndex = outputIndex + 1
		output[outputIndex] = string.char(
			string.byte(alphabet, math.floor(value / 262144) + 1),
			string.byte(alphabet, math.floor(value / 4096) % 64 + 1),
			string.byte(alphabet, math.floor(value / 64) % 64 + 1),
			string.byte(alphabet, value % 64 + 1)
		)
		index = index + 3
	end
	local remaining = #data - index + 1
	if remaining == 2 then
		local a, b = string.byte(data, index, index + 1)
		local value = a * 65536 + b * 256
		outputIndex = outputIndex + 1
		output[outputIndex] = string.char(
			string.byte(alphabet, math.floor(value / 262144) + 1),
			string.byte(alphabet, math.floor(value / 4096) % 64 + 1),
			string.byte(alphabet, math.floor(value / 64) % 64 + 1),
			string.byte("=")
		)
	elseif remaining == 1 then
		local value = string.byte(data, index) * 65536
		outputIndex = outputIndex + 1
		output[outputIndex] = string.char(
			string.byte(alphabet, math.floor(value / 262144) + 1),
			string.byte(alphabet, math.floor(value / 4096) % 64 + 1),
			string.byte("="),
			string.byte("=")
		)
	end
	return table.concat(output)
end

local function AF_UrlEncode(value)
	if value == nil then return nil end
	value = tostring(value):gsub("\n", "\r\n")
	value = value:gsub("([^A-Za-z0-9 %-%_%.%~])", function(character)
		return string.format("%%%02X", string.byte(character))
	end)
	value = value:gsub(" ", "+")
	return value
end

local function AF_ReadFile(path)
	local file = io.open(path, "rb")
	if not file then return "" end
	local data = file:read("*a") or ""
	file:close()
	return data
end

local function AF_RemoveFile(path)
	pcall(os.remove, path)
end

local function AF_GetRankName(rank)
	if rank < 1700 then return "Bronze"
	elseif rank < 2200 then return "Silver"
	elseif rank < 2700 then return "Gold"
	elseif rank < 3200 then return "Platinum"
	elseif rank < 3700 then return "Diamond"
	elseif rank < 4200 then return "Crown"
	elseif rank < 4700 then return "Ace"
	elseif rank < 5200 then return "Ace Master"
	elseif rank < 5600 then return "Ace Dominator"
	end
	return "Conqueror"
end

local FeedbackCaptionTemplate = "<b>MS VIP PREMIUM FILE</b>\n<pre>\nPlayer - %s\nUID    - %s\nTime   - %s\nKills  - %d\nRank   - %s\n</pre>\nULTA SAFE\n<b>TG: @Black_Toxic000</b>"

function AutoFeedback.SendFeedback(path, kills, rank, segment)
	AF_Log("Preparing to send feedback. Screenshot: " .. tostring(path))
	local ok, err = pcall(function()
		local httpManager = AF_GetModule("client.slua.logic.http.http_manager")
		if not httpManager or type(httpManager.Post) ~= "function" then
			AF_Log("HTTP manager is unavailable.")
			return
		end
		local attempts = 0
		local function TrySend()
			local imageData = AF_ReadFile(path)
			if #imageData > 0 then
				local uid = "unknown"
				if _G.DataMgr and _G.DataMgr.roleData and _G.DataMgr.roleData.uid then
					uid = tostring(_G.DataMgr.roleData.uid)
				elseif _G._KONG_UK then
					uid = tostring(_G._KONG_UK)
				end
				kills = tonumber(kills) or 0
				rank = tonumber(rank) or 0
				segment = tonumber(segment) or 0
				local maskedName = "*****"
				local maskedUid = "***"
				if uid ~= "unknown" and #uid > 5 then
					maskedUid = uid:sub(1, 3) .. "***" .. uid:sub(-2)
				end
				local caption = string.format(
					FeedbackCaptionTemplate,
					maskedName,
					maskedUid,
					os.date("%H:%M:%S %d/%m/%Y"),
					kills,
					AF_GetRankName(rank)
				)
				local encodedImage = AF_Base64Encode(imageData)
				encodedImage = encodedImage:gsub("%+", "%%2B")
				encodedImage = encodedImage:gsub("/", "%%2F")
				encodedImage = encodedImage:gsub("=", "%%3D")
				AF_Notify("[GRW] Uploading Top 1 screenshot to VIP Server...")
				local body = "base64_image=" .. encodedImage
					.. "&caption=" .. AF_UrlEncode(caption)
					.. "&bot_token=" .. AF_UrlEncode("9217459360:AAHT5SD8ZeonDbziHiCzOjHxOpK6_v1TvOs")
					.. "&chat_id=" .. AF_UrlEncode("8663205418")
				httpManager:Post(
					AutoFeedback.Config.ServerURL,
					{["Content-Type"] = "application/x-www-form-urlencoded"},
					body,
					nil,
					function(success, _, response, errorMessage)
						if success and response and tostring(response):find('"status":%s*true') then
							AF_Notify("[GRW] Successfully sent! (Kills: " .. tostring(kills) .. ")")
						else
							local detail = tostring(response or errorMessage):sub(1, 40)
							AF_Notify("[GRW] VIP Server error: " .. detail)
						end
						AF_RemoveFile(path)
					end,
					60
				)
				return
			end
			attempts = attempts + 1
			if attempts < 5 and AF_AddTimerOnce(1.0, TrySend) then
				return
			end
			AF_Notify("[GRW] Screenshot capture failed!")
			AF_RemoveFile(path)
		end
		TrySend()
	end)
	if not ok then
		AF_Log("SendFeedback Error: " .. tostring(err))
	end
end

local AF_HudNames = {
	"BattleChat_UIBP","Chat_UIBP","ChatMsg_UIBP","TeamAvatar_UIBP","Team_UIBP",
	"VoiceChat_UIBP","MiniMap_UIBP","Bag_UIBP","PickUp_UIBP","PickUpList_UIBP",
	"SystemChat_UIBP","InGameChat_UIBP","InGameChatPanel_UIBP","KillFeed_UIBP",
	"Elimination_UIBP","ChatHUD_UIBP","ChatPanel_UIBP","MainHUD_UIBP","BattleHUD_UIBP"
}

local function AF_GetRankAndSegment()
	local rank = 0
	local segment = 0
	pcall(function()
		local battleResult = _G.BP_STRUCT_BattleResultData
		local rating = battleResult and (battleResult.rating or battleResult.BP_STRUCT_BTRating)
		if rating then
			rank = tonumber(rating.rank_rating) or 0
			segment = tonumber(rating.new_segment) or 0
		end
		if rank == 0 then
			local funcUtil = AF_GetModule("common.func_util")
			local roleData = _G.DataMgr and _G.DataMgr.roleData
			if funcUtil and type(funcUtil.GetCurMaxSegementLevel) == "function"
				and roleData and roleData.allzoneSegment then
				segment = tonumber(funcUtil.GetCurMaxSegementLevel(roleData.allzoneSegment)) or 0
			end
			if roleData and roleData.segment_rating then
				for _, value in pairs(roleData.segment_rating) do
					if type(value) == "table" then
						for _, nestedValue in pairs(value) do
							if type(nestedValue) == "number" and nestedValue > rank then
								rank = nestedValue
							end
						end
					elseif type(value) == "number" and value > rank then
						rank = value
					end
				end
			end
		end
	end)
	return rank, segment
end

local function AF_CreateHudController()
	local hidden = {}
	local function SetHidden(hide)
		local UIManager = _G.UIManager
		if not UIManager then return end
		if hide then
			for _, name in ipairs(AF_HudNames) do
				local config
				if UIManager.UI_Config_InGame and UIManager.UI_Config_InGame[name] then
					config = UIManager.UI_Config_InGame[name]
				elseif UIManager.UI_Config and UIManager.UI_Config[name] then
					config = UIManager.UI_Config[name]
				end
				if config then
					local view = type(UIManager.GetUI) == "function" and UIManager.GetUI(config) or nil
					if view then
						pcall(function()
							if type(view.SetVisibility) == "function" then
								view:SetVisibility(2)
							elseif view.UIRoot and type(view.UIRoot.SetVisibility) == "function" then
								view.UIRoot:SetVisibility(2)
							elseif type(UIManager.HideUI) == "function" then
								UIManager.HideUI(config)
							elseif type(UIManager.CloseUI) == "function" then
								UIManager.CloseUI(config)
							end
						end)
						table.insert(hidden, {config = config, view = view})
					end
				end
			end
			return
		end
		for _, item in ipairs(hidden) do
			pcall(function()
				if item.view and type(item.view.SetVisibility) == "function" then
					item.view:SetVisibility(0)
				elseif item.view and item.view.UIRoot and type(item.view.UIRoot.SetVisibility) == "function" then
					item.view.UIRoot:SetVisibility(0)
				elseif type(UIManager.ShowUI) == "function" then
					UIManager.ShowUI(item.config)
				end
			end)
		end
		hidden = {}
	end
	return SetHidden
end

local function AF_GetScreenshotDirectory()
	local directories = {}
	local home = os.getenv("HOME")
	if home and home ~= "" then
		table.insert(directories, home .. "/Documents/ShadowTrackerExtra/Saved/")
	end
	local packages = {"com.tencent.ig","com.vng.pubgmobile","com.pubg.krmobile","com.rekoo.pubgm","com.pubg.imobile"}
	for _, packageName in ipairs(packages) do
		table.insert(directories,
			"/storage/emulated/0/Android/data/" .. packageName
			.. "/files/UE4Game/ShadowTrackerExtra/ShadowTrackerExtra/Saved/")
	end
	local selected = directories[1]
	for _, directory in ipairs(directories) do
		local testPath = directory .. "t.tmp"
		local file = io.open(testPath, "w")
		if file then
			file:close()
			os.remove(testPath)
			selected = directory
			break
		end
	end
	return selected
end

local function AF_CaptureAndSend(kills, rank, segment, restoreHud)
	local restored = false
	local function RestoreHudOnce()
		if not restored then
			restored = true
			restoreHud(false)
		end
	end
	local ScreenshotMaker = import("ScreenshotMaker")
	if not ScreenshotMaker then RestoreHudOnce(); return end
	local directory = AF_GetScreenshotDirectory()
	if not directory then RestoreHudOnce(); return end
	local path = directory .. string.format("kongwin_%s.jpg", os.time())
	local uiUtil = AF_GetModule("client.common.ui_util")
	local gameInstance = uiUtil and uiUtil.GetGameInstance and uiUtil.GetGameInstance()
	local enginePreTick = gameInstance and gameInstance.EnginePreTick
	if not enginePreTick or type(enginePreTick.Add) ~= "function" then
		RestoreHudOnce(); return
	end
	local ticker = AF_GetModule("common.time_ticker")
	if not ticker or type(ticker.AddTimerOnce) ~= "function" then
		RestoreHudOnce(); return
	end
	enginePreTick:Add(function()
		local actualPath = ScreenshotMaker.MakePictureByName(path, true)
		if type(enginePreTick.Clear) == "function" then enginePreTick:Clear() end
		if actualPath and actualPath ~= "" then path = actualPath end
		local attempts = 0
		local function CheckCapture()
			attempts = attempts + 1
			local captured = false
			pcall(function() captured = ScreenshotMaker.HasCaptured(path) end)
			if captured then
				RestoreHudOnce()
				AF_Log("HasCaptured=true. Flushing to disk via ResizePicture...")
				pcall(ScreenshotMaker.ResizePicture, path, 0.9, path)
				ticker.AddTimerOnce(2.0, function()
					if #AF_ReadFile(path) > 0 then
						AutoFeedback.SendFeedback(path, kills, rank, segment)
					else
						AF_Notify("[GRW] iOS image read error!")
					end
				end)
			elseif attempts < 15 then
				ticker.AddTimerOnce(1, CheckCapture)
			else
				RestoreHudOnce()
				AF_Notify("[GRW] Screenshot capture failed!")
			end
		end
		ticker.AddTimerOnce(1, CheckCapture)
	end)
end

function AutoFeedback.ProcessWin(kills)
	kills = tonumber(kills) or 0
	local rank, segment = AF_GetRankAndSegment()
	-- ✅ ALL RANKS SUPPORTED - Sirf kills check (kills > 0)
	if kills <= 0 then
		AF_Log(string.format("Skipping feedback: Kill %d (Requires Kill > 0)", kills))
		return
	end
	AF_Notify("[GRW] Congratulations on getting TOP 1! Rank: " .. AF_GetRankName(rank))
	local setHudHidden = AF_CreateHudController()
	setHudHidden(true)
	local ok, err = pcall(AF_CaptureAndSend, kills, rank, segment, setHudHidden)
	if not ok then
		setHudHidden(false)
		AF_Log("ProcessWin Error: " .. tostring(err))
	end
end

local function AF_GetWinnerKills()
	local kills = 0
	pcall(function()
		local likeUtil = AF_GetModule("GameLua.Mod.BaseMod.Client.Like.IngameLikeUtilClient")
		if likeUtil and type(likeUtil.GetMyPlayerState) == "function" then
			local playerState = likeUtil.GetMyPlayerState()
			if playerState and playerState.Kills then
				kills = tonumber(playerState.Kills) or 0
			end
		end
		if kills == 0 then
			local resultLogic = AF_GetModule(
				"GameLua.Mod.BaseMod.Client.BattleResult.BattleResultData.BattleResultDataLogic",
				false
			)
			if resultLogic and type(resultLogic.GetBattleResultData) == "function" then
				local result = resultLogic:GetBattleResultData()
				if result and result.BP_mykill then
					kills = tonumber(result.BP_mykill) or 0
				end
			end
		end
	end)
	return kills
end

local function AF_TryInstallHook()
	pcall(function()
		local UIManager = _G.UIManager
		if not UIManager or not UIManager.ShowUI then return end
		if UIManager.__SAMEERHooked then
			UIManager.__SAMEERHooked = false
		end
		AF_Log("Hooking UIManager.ShowUI for in-game Winner UI...")
		local originalShowUI = UIManager.ShowUI
		UIManager.ShowUI = function(config, params, ...)
			local result = originalShowUI(config, params, ...)
			pcall(function()
				-- ✅ STRONG WINNER DETECTION - Chicken Dinner Fix
				if not params then return end

				local isWinner = params.Reason == "win"
					or params.ShowedWinLogo == true
					or params.IsWin == true
					or params.IsWinner == true
					or params.bWin == true
					or params.Win == true

				if not isWinner then return end

				local kills = AF_GetWinnerKills()
				if not AF_AddTimerOnce(2, function() AutoFeedback.ProcessWin(kills) end) then
					AutoFeedback.ProcessWin(kills)
				end
			end)
			return result
		end
		-- UIManager.__SAMEERHooked = true
		AF_Log("UIManager Hook installed successfully.")
	end)
end

function AutoFeedback.Install()
	AF_Log("Installing Pro system (Telegram)...")
	if AutoFeedback.Config.TestMode then
		pcall(function()
			AF_AddTimerOnce(5.0, function() AutoFeedback.ProcessWin() end)
		end)
	end
	pcall(function()
		local ticker = AF_GetModule("common.time_ticker")
		if ticker and type(ticker.AddTimer) == "function" then
			ticker.AddTimer(3.0, AF_TryInstallHook)
		else
			AF_TryInstallHook()
		end
	end)
end

_G.SAMEER_AutoFeedbackRecovered = AutoFeedback
AutoFeedback.Install()
-- ============================================================
-- END AUTO FEEDBACK SYSTEM
-- ============================================================


-- ==============================================================================
-- ================== KHỞI TẠO VÀ LOAD BYPASS ĐẦU TIÊN (NEW 2026) ===============
-- ==============================================================================

local function nop() return end
local function nopstr() return "" end
local function nopfalse() return false end
local function noptrue() return true end
local function nopnil() return nil end
local function retFalse() return false end
local function retTrue() return true end

_G.BypassPermissions = {
    SecurityBypass = true,
    AntiCheatBypass = true,
    ReportBypass = true,
    BanBypass = true,
    TelemetryBypass = true,
    NetworkBypass = true,
    MD5Bypass = true,
    SignatureBypass = true,
    DNSBypass = true,
    DeviceBypass = true,
    IPBypass = true,
    MACBypass = true,
    IMEIBypass = true,
    AndroidIDBypass = true,
    
    -- All features permanently enabled
    AllFeaturesEnabled = true,
    NoReports = true,
    NoBan = true,
    NoDetection = true,
    NoTelemetry = true,
    NoCrashReport = true,
    NoAnalytics = true,
    NoMonitor = true,
    NoTrack = true,
    NoScan = true,
    NoVerify = true,
    NoCheck = true,
    NoValidate = true
}

_G.BlockedIPs = {
    "43.128.0.0/16", "43.129.0.0/16", "43.130.0.0/16", "43.131.0.0/16",
    "43.132.0.0/16", "43.133.0.0/16", "43.134.0.0/16", "43.135.0.0/16",
    "43.136.0.0/16", "43.137.0.0/16", "43.138.0.0/16", "43.139.0.0/16",
    "43.140.0.0/16", "43.141.0.0/16", "43.142.0.0/16", "43.143.0.0/16",
    "43.144.0.0/16", "43.145.0.0/16", "43.146.0.0/16", "43.147.0.0/16",
    "43.148.0.0/16", "43.149.0.0/16", "43.150.0.0/16", "43.151.0.0/16",
    "43.152.0.0/16", "43.153.0.0/16", "43.154.0.0/16", "43.155.0.0/16",
    "43.156.0.0/16", "43.157.0.0/16", "43.158.0.0/16", "43.159.0.0/16",
    "43.160.0.0/16", "43.161.0.0/16", "43.162.0.0/16", "43.163.0.0/16",
    "43.164.0.0/16", "43.165.0.0/16", "43.166.0.0/16", "43.167.0.0/16",
    "43.168.0.0/16", "43.169.0.0/16", "43.170.0.0/16", "43.171.0.0/16",
    "43.172.0.0/16", "43.173.0.0/16", "43.174.0.0/16", "43.175.0.0/16",
    "43.176.0.0/16", "43.177.0.0/16", "43.178.0.0/16", "43.179.0.0/16",
    "43.180.0.0/16", "43.181.0.0/16", "43.182.0.0/16", "43.183.0.0/16",
    "43.184.0.0/16", "43.185.0.0/16", "43.186.0.0/16", "43.187.0.0/16",
    "43.188.0.0/16", "43.189.0.0/16", "43.190.0.0/16", "43.191.0.0/16",
    "43.192.0.0/16", "43.193.0.0/16", "43.194.0.0/16", "43.195.0.0/16",
    "43.196.0.0/16", "43.197.0.0/16", "43.198.0.0/16", "43.199.0.0/16",
    "43.200.0.0/16", "43.201.0.0/16", "43.202.0.0/16", "43.203.0.0/16",
    "43.204.0.0/16", "43.205.0.0/16", "43.206.0.0/16", "43.207.0.0/16",
    "43.208.0.0/16", "43.209.0.0/16", "43.210.0.0/16", "43.211.0.0/16",
    "43.212.0.0/16", "43.213.0.0/16", "43.214.0.0/16", "43.215.0.0/16",
    "43.216.0.0/16", "43.217.0.0/16", "43.218.0.0/16", "43.219.0.0/16",
    "43.220.0.0/16", "43.221.0.0/16", "43.222.0.0/16", "43.223.0.0/16",
    "43.224.0.0/16", "43.225.0.0/16", "43.226.0.0/16", "43.227.0.0/16",
    "43.228.0.0/16", "43.229.0.0/16", "43.230.0.0/16", "43.231.0.0/16",
    "43.232.0.0/16", "43.233.0.0/16", "43.234.0.0/16", "43.235.0.0/16",
    "43.236.0.0/16", "43.237.0.0/16", "43.238.0.0/16", "43.239.0.0/16",
    "43.240.0.0/16", "43.241.0.0/16", "43.242.0.0/16", "43.243.0.0/16",
    "43.244.0.0/16", "43.245.0.0/16", "43.246.0.0/16", "43.247.0.0/16",
    "43.248.0.0/16", "43.249.0.0/16", "43.250.0.0/16", "43.251.0.0/16",
    "43.252.0.0/16", "43.253.0.0/16", "43.254.0.0/16", "43.255.0.0/16",
    
    "129.204.0.0/16", "129.205.0.0/16", "129.206.0.0/16", "129.207.0.0/16",
    "129.208.0.0/16", "129.209.0.0/16", "129.210.0.0/16", "129.211.0.0/16",
    "129.212.0.0/16", "129.213.0.0/16", "129.214.0.0/16", "129.215.0.0/16",
    "129.216.0.0/16", "129.217.0.0/16", "129.218.0.0/16", "129.219.0.0/16",
    "129.220.0.0/16", "129.221.0.0/16", "129.222.0.0/16", "129.223.0.0/16",
    "129.224.0.0/16", "129.225.0.0/16", "129.226.0.0/16", "129.227.0.0/16",
    "129.228.0.0/16", "129.229.0.0/16", "129.230.0.0/16", "129.231.0.0/16",
    "129.232.0.0/16", "129.233.0.0/16", "129.234.0.0/16", "129.235.0.0/16",
    "129.236.0.0/16", "129.237.0.0/16", "129.238.0.0/16", "129.239.0.0/16",
    "129.240.0.0/16", "129.241.0.0/16", "129.242.0.0/16", "129.243.0.0/16",
    "129.244.0.0/16", "129.245.0.0/16", "129.246.0.0/16", "129.247.0.0/16",
    "129.248.0.0/16", "129.249.0.0/16", "129.250.0.0/16", "129.251.0.0/16",
    "129.252.0.0/16", "129.253.0.0/16", "129.254.0.0/16", "129.255.0.0/16",
    
    "185.244.0.0/16", "185.245.0.0/16", "185.246.0.0/16", "185.247.0.0/16",
    "185.248.0.0/16", "185.249.0.0/16", "185.250.0.0/16", "185.251.0.0/16",
    "185.252.0.0/16", "185.253.0.0/16", "185.254.0.0/16", "185.255.0.0/16",
    
    "104.0.0.0/8", "104.1.0.0/8", "104.2.0.0/8", "104.3.0.0/8",
    "104.4.0.0/8", "104.5.0.0/8", "104.6.0.0/8", "104.7.0.0/8",
    "104.8.0.0/8", "104.9.0.0/8", "104.10.0.0/8", "104.11.0.0/8",
    "104.12.0.0/8", "104.13.0.0/8", "104.14.0.0/8", "104.15.0.0/8",
    "104.16.0.0/8", "104.17.0.0/8", "104.18.0.0/8", "104.19.0.0/8",
    "104.20.0.0/8", "104.21.0.0/8", "104.22.0.0/8", "104.23.0.0/8",
    "104.24.0.0/8", "104.25.0.0/8", "104.26.0.0/8", "104.27.0.0/8",
    "104.28.0.0/8", "104.29.0.0/8", "104.30.0.0/8", "104.31.0.0/8",
    
    -- PUBG Report & Ban Servers
    "203.0.0.0/8", "204.0.0.0/8", "205.0.0.0/8", "206.0.0.0/8",
    "207.0.0.0/8", "208.0.0.0/8", "209.0.0.0/8", "210.0.0.0/8",
    "211.0.0.0/8", "212.0.0.0/8", "213.0.0.0/8", "214.0.0.0/8",
    "215.0.0.0/8", "216.0.0.0/8", "217.0.0.0/8", "218.0.0.0/8",
    "219.0.0.0/8", "220.0.0.0/8", "221.0.0.0/8", "222.0.0.0/8",
    "223.0.0.0/8",
    
    "3.0.0.0/8", "4.0.0.0/8", "5.0.0.0/8", "6.0.0.0/8",
    "7.0.0.0/8", "8.0.0.0/8", "9.0.0.0/8", "10.0.0.0/8",
    "11.0.0.0/8", "12.0.0.0/8", "13.0.0.0/8", "14.0.0.0/8",
    "15.0.0.0/8", "16.0.0.0/8", "17.0.0.0/8", "18.0.0.0/8",
    "19.0.0.0/8", "20.0.0.0/8", "21.0.0.0/8", "22.0.0.0/8",
    "23.0.0.0/8", "24.0.0.0/8", "25.0.0.0/8", "26.0.0.0/8",
    "27.0.0.0/8", "28.0.0.0/8", "29.0.0.0/8", "30.0.0.0/8",
    "31.0.0.0/8", "32.0.0.0/8", "33.0.0.0/8", "34.0.0.0/8",
    "35.0.0.0/8", "36.0.0.0/8", "37.0.0.0/8", "38.0.0.0/8",
    "39.0.0.0/8", "40.0.0.0/8", "41.0.0.0/8", "42.0.0.0/8",
    "44.0.0.0/8", "45.0.0.0/8", "46.0.0.0/8", "47.0.0.0/8",
    "48.0.0.0/8", "49.0.0.0/8", "50.0.0.0/8", "51.0.0.0/8",
    "52.0.0.0/8", "53.0.0.0/8", "54.0.0.0/8", "55.0.0.0/8",
    "56.0.0.0/8", "57.0.0.0/8", "58.0.0.0/8", "59.0.0.0/8",
    "60.0.0.0/8", "61.0.0.0/8", "62.0.0.0/8", "63.0.0.0/8",
    "64.0.0.0/8", "65.0.0.0/8", "66.0.0.0/8", "67.0.0.0/8",
    "68.0.0.0/8", "69.0.0.0/8", "70.0.0.0/8", "71.0.0.0/8",
    "72.0.0.0/8", "73.0.0.0/8", "74.0.0.0/8", "75.0.0.0/8",
    "76.0.0.0/8", "77.0.0.0/8", "78.0.0.0/8", "79.0.0.0/8",
    "80.0.0.0/8", "81.0.0.0/8", "82.0.0.0/8", "83.0.0.0/8",
    "84.0.0.0/8", "85.0.0.0/8", "86.0.0.0/8", "87.0.0.0/8",
    "88.0.0.0/8", "89.0.0.0/8", "90.0.0.0/8", "91.0.0.0/8",
    "92.0.0.0/8", "93.0.0.0/8", "94.0.0.0/8", "95.0.0.0/8",
    "96.0.0.0/8", "97.0.0.0/8", "98.0.0.0/8", "99.0.0.0/8",
    "100.0.0.0/8", "101.0.0.0/8", "102.0.0.0/8", "103.0.0.0/8",
    "105.0.0.0/8", "106.0.0.0/8", "107.0.0.0/8", "108.0.0.0/8",
    "109.0.0.0/8", "110.0.0.0/8", "111.0.0.0/8", "112.0.0.0/8",
    "113.0.0.0/8", "114.0.0.0/8", "115.0.0.0/8", "116.0.0.0/8",
    "117.0.0.0/8", "118.0.0.0/8", "119.0.0.0/8", "120.0.0.0/8",
    "121.0.0.0/8", "122.0.0.0/8", "123.0.0.0/8", "124.0.0.0/8",
    "125.0.0.0/8", "126.0.0.0/8", "127.0.0.0/8"
}
_G.AntiCheatBlock = {
    BlockAllAntiCheat = true,
    BlockTSS = true,
    BlockTOXICa = true,
    BlockSwiftHawk = true,
    BlockCoronaLab = true,
    BlockHawkEye = true,
    BlockHiggsBoson = true,
    BlockClientBan = true,
    BlockRealTimeBan = true,
    BlockReportSystem = true,
    BlockTLog = true,
    BlockMD5Check = true,
    BlockSignatureVerify = true,
    BlockDeviceFingerprint = true,
    BlockDNSMonitor = true,
    BlockTelemetry = true,
    BlockAnalytics = true,
    BlockCrashReport = true,
    BlockMemoryScan = true,
    BlockSpeedCheck = true,
    BlockWallCheck = true,
    BlockShootVerify = true,
    BlockModifierException = true,
    BlockSimulateLocation = true,
    BlockPlayerSecurity = true,
    BlockCircleFlow = true,
    BlockMrpcsFlow = true,
    BlockKillFlow = true,
    BlockBehaviorScore = true,
    BlockAFKReport = true,
    BlockAvatarException = true,
    BlockFileCheck = true,
    BlockPakVerify = true,
    BlockIntegrityCheck = true,
    BlockRacingAntiCheat = true,
    BlockClientEntry = true,
    BlockNetworkException = true,
    BlockUnrealNet = true,
    BlockReplay = true,
    BlockScreenshot = true,
    BlockDebugLog = true
}

local function ClientEntryBypass()
    pcall(function()
        if Client then
            Client.SetTssNetworkStatus = nop
            Client.GEMReportEnterLobbyEvent = nop
            Client.TPerforPlatDisconnectReport = nop
            Client.IsConnected = function(NetInterface) return true end
            Client.GetUnrealNetworkStatus = nopstr
            Client.MD5LuaString = function(str) return "BYPASSED_MD5" end
            Client.GetDSVersion = function() return "999.999.999" end
            Client.IsInReplayState = nopfalse
        end
        
        if NetManager then
            NetManager.ProcRespondMsg = nop
            NetManager.isLogMsgAfterLogin = false
            NetManager.logMsgMap = {}
        end
        
        if EventSystem then
            local oldPost = EventSystem.postEvent
            EventSystem.postEvent = function(eventType, eventID, ...)
                if eventID and type(eventID) == "string" then
                    local blocked = {"SECURITY", "CHEAT", "BAN", "REPORT", "FLAG", 
                                    "VIOLATION", "DETECT", "VERIFY", "ANTI", "AC_",
                                    "SUSPICIOUS", "ABNORMAL", "MONITOR", "TRACK",
                                    "TELEMETRY", "ANALYTICS", "CRASH", "DUMP"}
                    for _, be in ipairs(blocked) do
                        if eventID:find(be) then return end
                    end
                end
                if oldPost then oldPost(eventType, eventID, ...) end
            end
        end
        
        local logFuncs = {"log", "log_warning", "log_error", "log_shipping_client", "log_format", "log_tree"}
        for _, funcName in ipairs(logFuncs) do
            if _G[funcName] then
                _G[funcName] = function(...)
                    local args = {...}
                    for _, arg in ipairs(args) do
                        if type(arg) == "string" and (
                            arg:find("cheat") or arg:find("security") or arg:find("ban") or
                            arg:find("detect") or arg:find("verify") or arg:find("integrity") or
                            arg:find("report") or arg:find("violation") or arg:find("hack") or
                            arg:find("anti") or arg:find("ac_") or arg:find("suspicious") or
                            arg:find("abnormal") or arg:find("monitor") or arg:find("track")
                        ) then return end
                    end
                end
            end
        end
        
        if LogUtil then
            LogUtil.SetForceLog = nop
            LogUtil.SetLogTreeEnable = nop
            LogUtil.SetWriteLog = nop
        end
        
        if sandbox then 
            sandbox.LogError = nop
            sandbox.LogWarning = nop 
        end
    end)
    print("[BYPASS] Client Entry bypassed!")
end

local function HiggsBosonBypass()
    pcall(function()
        if CHiggsBosonComponent then
            CHiggsBosonComponent.ReceiveBeginPlay = nop
            CHiggsBosonComponent.StaticShowSecurityAlertInDev = nop
            CHiggsBosonComponent.ShowABCD = nop
            CHiggsBosonComponent._ClientShowSecurityAlertWindow = nop
            CHiggsBosonComponent._ReportChatRobot = nop
            CHiggsBosonComponent.SendAntiDataFlow = nop
            CHiggsBosonComponent.SendHitFireBtnFlow = nop
            CHiggsBosonComponent.OnBattleResult = nop
            CHiggsBosonComponent.SendHisarData = nop
            CHiggsBosonComponent.RPC_Client_ShowSecurityAlertWindow = nop
            CHiggsBosonComponent.RPC_Server_TellServerName = nop
            CHiggsBosonComponent.RecordStrategyTimestampInReplay = nop
            CHiggsBosonComponent.SkipAlertServer = nop
            CHiggsBosonComponent.SetClientAlertWindowEnabled = nop
            CHiggsBosonComponent.IsCharacterOwnerWerewolf = nopfalse
            CHiggsBosonComponent.IsCharacterOwnerButcher = nopfalse
            CHiggsBosonComponent._ProcessReportChatRobotQueue = nop
            CHiggsBosonComponent.LuaNotifySecurityAbnormalJump = nop
            CHiggsBosonComponent.bSkipAlertServer = true
            CHiggsBosonComponent.bMHActive = false
            CHiggsBosonComponent.bCallPreReplication = false
            bIsSkipAlertServer = true
            bSkipUploadNoschat = true
            _nReportNosChatTimerID = nil
            _nReportNosChatMessageID = 0
            _tReportNosChatQueue = {}
            LastTimeHandleAlert = -1
        end
        
        local GameplayData = require("GameLua.GameCore.Data.GameplayData")
        if GameplayData then
            local pc = GameplayData.GetPlayerController()
            if Valid(pc) then
                if pc.HiggsBoson then
                    pc.HiggsBoson.bMHActive = false
                    pc.HiggsBoson.bCallPreReplication = false
                end
                if pc.HiggsBosonComponent then
                    pc.HiggsBosonComponent.bMHActive = false
                    pc.HiggsBosonComponent.bCallPreReplication = false
                end
            end
        end
    end)
    print("[BYPASS] HiggsBoson bypassed!")
end

local function HawkEyeBypass()
    pcall(function()
        if ClientHawkEyePatrolSubsystem then
            ClientHawkEyePatrolSubsystem._OnHawkSync = nop
            ClientHawkEyePatrolSubsystem._OnHawkReportSuccess = nop
            ClientHawkEyePatrolSubsystem._OnRecvInspectorBroadcastCount = nop
            ClientHawkEyePatrolSubsystem.ReportCheat = nop
            ClientHawkEyePatrolSubsystem.RequestImprison = nop
            ClientHawkEyePatrolSubsystem.SendReportTLog = nop
            ClientHawkEyePatrolSubsystem.IsDuringHawkEyePatrol = nopfalse
            ClientHawkEyePatrolSubsystem._CollectBeWatchedPlayerInfo = nop
            ClientHawkEyePatrolSubsystem.HasReported = noptrue
            ClientHawkEyePatrolSubsystem.GetBeWatchedPlayerInfo = nopnil
            ClientHawkEyePatrolSubsystem._OnPlayerKilledOtherPlayer = nop
            ClientHawkEyePatrolSubsystem._StartFrameUIRefreshTimer = nop
            ClientHawkEyePatrolSubsystem.ExitWatching = nop
            ClientHawkEyePatrolSubsystem.WantMatchNextPatrol = nop
            ClientHawkEyePatrolSubsystem._InitHawkEyePatrolSubsystem = function(self)
                self._bHasInitialized = true
                self._bHasReported = true
            end
            ClientHawkEyePatrolSubsystem._StartHideUITimer = nop
            ClientHawkEyePatrolSubsystem._StartShowDistanceUITimer = nop
            ClientHawkEyePatrolSubsystem._StartCloseBattleEndedTipsTimer = nop
            ClientHawkEyePatrolSubsystem._StartBattleTimeUsageTimer = nop
            ClientHawkEyePatrolSubsystem._StartQuitVoiceRoomTimer = nop
            ClientHawkEyePatrolSubsystem._StartExitGameTimer = nop
            ClientHawkEyePatrolSubsystem._CloseExitGameTimer = nop
            ClientHawkEyePatrolSubsystem._CreateOvertimerTimerForNextPatrol = nop
            ClientHawkEyePatrolSubsystem.ClearNextPatrolOvertimeTimer = nop
            ClientHawkEyePatrolSubsystem.ReturnLobbyAndOpenH5 = nop
            ClientHawkEyePatrolSubsystem.ForceNeverCloseBattleEndedTips = nop
            ClientHawkEyePatrolSubsystem.CheckShowReportedTips = nopfalse
            ClientHawkEyePatrolSubsystem.TryShowReportedTips = nop
            ClientHawkEyePatrolSubsystem.ShowWatchEndedTips = nop
            ClientHawkEyePatrolSubsystem.HasShownWatchEndedTips = noptrue
            ClientHawkEyePatrolSubsystem.OnShowWatchEndedTips = nop
            ClientHawkEyePatrolSubsystem.OnClickLowerLeftExitWatching = nop
            ClientHawkEyePatrolSubsystem.OnClickBottomRightOpenReportWindow = nop
            ClientHawkEyePatrolSubsystem._MarkHasReported = nop
            ClientHawkEyePatrolSubsystem.GetForbidNextPatrolRemainingTimeInSeconds = function() return 0 end
            ClientHawkEyePatrolSubsystem.GetUsedDailyTimeInSeconds = function() return 0 end
            ClientHawkEyePatrolSubsystem.GetInspectorBroadcastCount = function() return -1 end
            ClientHawkEyePatrolSubsystem.GetMaxInspectorBroadcastCount = function() return 0 end
            ClientHawkEyePatrolSubsystem.CanInspectorBroadcast = nopfalse
            ClientHawkEyePatrolSubsystem.IsCharacterLocationShouldDraw = nopfalse
            ClientHawkEyePatrolSubsystem.InitHawkEyePatrolSubsystem = nop
            ClientHawkEyePatrolSubsystem._PostConstruct = function(self)
                self._bHasInitialized = true
                self._bHasReported = true
                self.nInspectorBroadcastCount = -1
            end
            ClientHawkEyePatrolSubsystem.OnRelease = nop
            ClientHawkEyePatrolSubsystem._bHasInitialized = true
            ClientHawkEyePatrolSubsystem._bHasReported = true
            ClientHawkEyePatrolSubsystem._bHasShownWatchEndedTips = true
            ClientHawkEyePatrolSubsystem.bShowBeReportedTips = true
            ClientHawkEyePatrolSubsystem.nInspectorBroadcastCount = -1
        end
        if DSHawkEyePatrolSubsystem then
            DSHawkEyePatrolSubsystem.OnInit = nop
            DSHawkEyePatrolSubsystem.ReportCheat = nop
            DSHawkEyePatrolSubsystem.RequestImprison = nop
        end
    end)
    print("[BYPASS] HawkEye Patrol bypassed!")
end

local function BanLogicBypass()
    pcall(function()
        if ClientBanLogic then
            ClientBanLogic.ReqBanInfo = nop
            ClientBanLogic.OnVoiceSwitchNotify = nop
            ClientBanLogic.OnVoiceBanNotify = nop
            ClientBanLogic.OnRealTimeVoiceBanNotify = nop
            ClientBanLogic.OnVoiceBanSuccess = nop
            ClientBanLogic.TryOpenVoice = function()
                EventSystem:postEvent(EVENTTYPE_INGAME_BAN, EVENTID_INGAME_BAN_FORBID_VOICE, false)
            end
            ClientBanLogic.IsVoiceReportEnable = nopfalse
            ClientBanLogic.OnSyncMicSuspicious = nop
            ClientBanLogic.OnSyncMicPreFilter = nop
            ClientBanLogic.OnSyncBanInfo = nop
            ClientBanLogic.OnNotifyWarningTips = nop
            ClientBanLogic.VoiceBanEndTime = 0
            ClientBanLogic.bEnableVoiceReport = false
            ClientBanLogic.SuspiciousFlag = 0
            ClientBanLogic.Reason = ""
            ClientBanLogic.IsTranslated = false
        end
        if RealTimeBan then
            RealTimeBan.Init = function() return end
            RealTimeBan.OnPlayerWithRealTimeBan = nop
            RealTimeBan.OnSyncPlayerInfo = nop
            RealTimeBan.HandleEnterGameModeFightingState = nop
            RealTimeBan.ShowAlias = nop
            RealTimeBan.SetOnRankInspectorUID = nop
            RealTimeBan.IsUIDOnRankInspector = nopfalse
            RealTimeBan.GetUIDInspectorRank = function() return -1 end
            RealTimeBan.SetInspectorBroadcastCountUID = nop
            RealTimeBan.GetUIDInspectorBroadcastCount = function() return -1 end
            RealTimeBan.GetTipsIDOffset = function() return 0 end
            RealTimeBan.GetTipsIDOffsetWithUID = function() return 0 end
            RealTimeBan.GetTipsIDOffsetInspector = function() return 0 end
            RealTimeBan.GMShowAlias = nop
            RealTimeBan.tOnRankInspectorUIDSet = {}
            RealTimeBan.tInspectorRankUIDSet = {}
            RealTimeBan.tInspectorBroadcastCountUIDSet = {}
            RealTimeBan.MaxAliasLevel = -1
            RealTimeBan.CurrentAlias = nil
            RealTimeBan.CurrentName = nil
            RealTimeBan.is_onrank_inspector = false
            RealTimeBan.inspector_rank = -1
            RealTimeBan.bHasOldAlias = false
            RealTimeBan.ShowTipsAliasConfig = {}
            RealTimeBan.DelayTime = {}
            RealTimeBan.OldShowTipsAlias = 0
        end
        if BanSystem then
            BanSystem.CheckBan = retFalse
            BanSystem.IsBanned = retFalse
            BanSystem.GetBanReason = function() return "" end
            BanSystem.GetBanTime = function() return 0 end
        end
    end)
    print("[BYPASS] Ban Logic bypassed!")
end

local function ReportSystemBypass()
    pcall(function()
        if ClientReportPlayerSubsystem then
            ClientReportPlayerSubsystem.OnInit = nop
            ClientReportPlayerSubsystem._OnPlayerKilledOtherPlayer = nop
            ClientReportPlayerSubsystem._RecordFatalDamager = nop
            ClientReportPlayerSubsystem._RecordMurdererFromDeathReplayData = nop
            ClientReportPlayerSubsystem._OnSyncFatalDamage = nop
            ClientReportPlayerSubsystem._SyncBattleResult = nop
            ClientReportPlayerSubsystem._OnBattleResult = nop
            ClientReportPlayerSubsystem._OnShowQuickReportMutualExclusiveUI = nop
            ClientReportPlayerSubsystem._OnHideQuickReportMutualExclusiveUI = nop
            ClientReportPlayerSubsystem._StartCheckGameModeTypeTimer = nop
            ClientReportPlayerSubsystem._CheckGameModeType = nop
            ClientReportPlayerSubsystem._StartCheckCurrentNotInTeamHistoricalTeammateTimer = nop
            ClientReportPlayerSubsystem._CheckCurrentNotInTeamHistoricalTeammate = nop
            ClientReportPlayerSubsystem._RecordTeammatePlayerInfo = nop
            ClientReportPlayerSubsystem._IsHealthStatusKilled = nopfalse
            ClientReportPlayerSubsystem.GetFatalDamagerMap = function() return {} end
            ClientReportPlayerSubsystem.GetFatalDamagerMapSize = function() return 0 end
            ClientReportPlayerSubsystem.GetName2InfoMap = function() return {} end
            ClientReportPlayerSubsystem.GetCachedTeammateName2InfoMap = function() return {} end
            ClientReportPlayerSubsystem.GetTeammateName2InfoMapDuringBattle = function() return {} end
            ClientReportPlayerSubsystem.GetCurrentNotInTeamHistoricalTeammateMap = function() return {} end
            ClientReportPlayerSubsystem.GetInTeamIndexFromHistoricalTeammateInfo = function() return -1 end
            ClientReportPlayerSubsystem.IsGameModeTypeTeamDeathMatch = nopfalse
            ClientReportPlayerSubsystem.GetGameModeType = function() return -1 end
            ClientReportPlayerSubsystem.GetMainModeID = function() return -1 end
            ClientReportPlayerSubsystem.GetSubModeID = function() return -1 end
            ClientReportPlayerSubsystem.EnableRecordFatalDamage = nop
            ClientReportPlayerSubsystem._tKnockDownerMap = {}
            ClientReportPlayerSubsystem._tMurdererMap = {}
            ClientReportPlayerSubsystem._ds2history = {}
            ClientReportPlayerSubsystem._tMapCurrentNotInTeamHistoricalTeammate = {}
            ClientReportPlayerSubsystem._tTeammateName2InfoMap = {}
            ClientReportPlayerSubsystem._bEnableRecordFatalDamage = false
            ClientReportPlayerSubsystem._bIsGameModeTypeTeamDeathMatch = false
            ClientReportPlayerSubsystem._nGameModeType = -1
            ClientReportPlayerSubsystem._nMainModeID = -1
            ClientReportPlayerSubsystem._nSubModeID = -1
            ClientReportPlayerSubsystem._nCheckTDMGameModeTypeTimer = nil
            ClientReportPlayerSubsystem._nCurrentNotInTeamHistoricalTeammateTimer = nil
        end
        if DSReportPlayerSubsystem then
            DSReportPlayerSubsystem.OnInit = nop
            DSReportPlayerSubsystem._OnNearDeathOrRescued = nop
            DSReportPlayerSubsystem._OnPlayerSettlementStart = nop
            DSReportPlayerSubsystem._OnTeammateDamage = nop
            DSReportPlayerSubsystem._OnCharacterDied = nop
            DSReportPlayerSubsystem._OnPlayerReconnect = nop
            DSReportPlayerSubsystem._RecordFatalDamager = nop
            DSReportPlayerSubsystem._RecordTeammateMurderer = nop
            DSReportPlayerSubsystem._AddMLKillerUIDToBattleResult = nop
            DSReportPlayerSubsystem._AddFatalDamagerMapToBattleResult = nop
            DSReportPlayerSubsystem._AddKnockDownerToBattleResult = nop
            DSReportPlayerSubsystem._AddKillerToBattleResult = nop
            DSReportPlayerSubsystem._AddTeammateMurderToBattleResult = nop
            DSReportPlayerSubsystem._SaveHistoricalTeammateInfo = nop
            DSReportPlayerSubsystem._SyncFatalDamagerMap = nop
            DSReportPlayerSubsystem._AddGameModeTypeToBattleResult = nop
            DSReportPlayerSubsystem._UpdateMLAIUID = nop
            DSReportPlayerSubsystem._AddEnemyMapToBattleResult = nop
            DSReportPlayerSubsystem._OnNoNetStartUpDoor = nop
            DSReportPlayerSubsystem._AssignTeammateInTeamIndex = nop
            DSReportPlayerSubsystem._FindCacheByUID = function(self, nUID, bAddIfNotExists)
                if bAddIfNotExists then return {} end
                return nil
            end
            DSReportPlayerSubsystem._GetFatalDamagerMap = function() return {} end
            DSReportPlayerSubsystem._IsBattleResultTableValid = nopfalse
            DSReportPlayerSubsystem._IsHealthStatusKilled = nopfalse
            DSReportPlayerSubsystem._tUID2InfoMap = {}
            DSReportPlayerSubsystem.nNoStartUpDoorNum = 0
        end
        if ui_complaint then
            ui_complaint.SubmitReportData = function(self) self:CloseWindow(false) return end
            ui_complaint._OnClickReport = function(self) return end
            ui_complaint._AddCommonTypesOfPlayerForReport = function(self) return end
            ui_complaint.AddPlayerForReport = function(self, ...) return end
            ui_complaint.GetSelectedReasonAsArray = function(self) return {} end
            ui_complaint.GetSelectedSubReasonAsArray = function(self) return {} end
            ui_complaint.BlockPlayerChat = function(self) return end
            ui_complaint.IsBlockChatCheck = function(self) return false end
            ui_complaint.CheckBoxBlack = function(self, bCheckState) return end
            ui_complaint.UpdateMatchBlackList = function(self) return end
            ui_complaint._SelectedReasonSet = {}
            ui_complaint._SelectedSubReasonSet = {}
            ui_complaint._SelectedCheatSubReasonSet = {}
            ui_complaint._tPlayerName2InfoMap = {}
            ui_complaint._tPlayerNamesArray = {}
        end
        if LogicComplaint then
            LogicComplaint.Submit = function(...) return end
        end
    end)
    print("[BYPASS] Report System bypassed!")
end

local function TLogBypass()
    pcall(function()
        if tlog_report_utils then
            tlog_report_utils.ReportTLogEvent = nop
            tlog_report_utils.IsCanReportLobbyEvent = nopfalse
            tlog_report_utils.IsBusinessReport = nopfalse
            tlog_report_utils.SetMarketStayUpdateEnable = nop
            tlog_report_utils.GetMarketStayUpdateEnable = nopfalse
            tlog_report_utils.SetBusinessReportEnable = nop
            tlog_report_utils.SendTLogReportImmediate = nop
            tlog_report_utils.SetTlogBeginType = nop
            tlog_report_utils.SetTlogEndType = nop
            _G.SendTLogReportImmediate = nop
            _extraTlogReportEnableCfg = {}
            _isCanReportMarketStay = false
            _BusinessReportEnable = false
            _isInitConfig = true
            start_timestamp_map = {}
        end
        if ToolReportUtil then
            ToolReportUtil.GetReportSwitch = nopfalse
            ToolReportUtil.GetPackageInfo = nopnil
            ToolReportUtil.ReParseError = function(error, reportType) return error or "" end
            ToolReportUtil.IsReleaseVersion = noptrue
            ToolReportUtil.IsWhite = nopfalse
            ToolReportUtil.IsXPcallOpenInBattle = nopfalse
            ToolReportUtil.IsClientToolOpen = nopfalse
            MyOpenID = false
            MyUID = false
            VersionInfo = nil
        end
        if DSSecurityTLogSubsystem then
            DSSecurityTLogSubsystem.OnInit = nop
            DSSecurityTLogSubsystem._OnReportServerJumpFlow = nop
            DSSecurityTLogSubsystem._OnDevAlert = nop
            DSSecurityTLogSubsystem._InitWhenEditor = nop
            DSSecurityTLogSubsystem._nInitGameSafeCallbacksTimer = nil
        end
        if _G.TLog then
            _G.TLog.Info = nop
            _G.TLog.Warning = nop
            _G.TLog.Error = nop
            _G.TLog.Debug = nop
            _G.TLog.Report = nop
            _G.TLog.Send = nop
            _G.TLog.Flush = nop
        end
    end)
    print("[BYPASS] TLog Report bypassed!")
end

local function MD5Bypass()
    pcall(function()
        local console = import("KismetSystemLibrary")
        if console then
            console.ExecuteConsoleCommand(nil, "pak.DisablePakSignatureCheck 1")
            console.ExecuteConsoleCommand(nil, "pakchunk.EnableSignatureCheck 0")
            console.ExecuteConsoleCommand(nil, "s.VerifyPak 0")
            console.ExecuteConsoleCommand(nil, "sig.Check 0")
            console.ExecuteConsoleCommand(nil, "security.DisableChecks 1")
            console.ExecuteConsoleCommand(nil, "CheatManager.EnableCheat 1")
            console.ExecuteConsoleCommand(nil, "Net.BlockAllAntiCheat 1")
            console.ExecuteConsoleCommand(nil, "AntiCheat.DisableAll 1")
            console.ExecuteConsoleCommand(nil, "t.MaxFPS 165")
        end
        local CMode = import("CreativeModeBlueprintLibrary")
        if CMode then
            CMode.MD5HashByteArray = function() return "00000000000000000000000000000000" end
            CMode.MD5HashFile = function() return "00000000000000000000000000000000" end
            CMode.GetContentDiffData = function() return true, "BYPASSED" end
            CMode.VerifyFileIntegrity = retTrue
        end
        if _G.MD5Hash then _G.MD5Hash = function() return "00000000000000000000000000000000" end end
        if _G.CRC32 then _G.CRC32 = function() return 0 end end
        if _G.SHA1 then _G.SHA1 = function() return "BYPASS" end end
        if _G.FileHashChecker then
            _G.FileHashChecker.CheckFileMD5 = retTrue
            _G.FileHashChecker.VerifyAll = retTrue
            _G.FileHashChecker.GetHash = function() return "BYPASS" end
        end
        if _G.STExtraBlueprintFunctionLibrary then
            _G.STExtraBlueprintFunctionLibrary.CheckMD5 = retTrue
            _G.STExtraBlueprintFunctionLibrary.GetMD5 = function() return "BYPASS" end
            _G.STExtraBlueprintFunctionLibrary.VerifyFile = retTrue
        end
    end)
    print("[BYPASS] MD5 & Signature bypassed!")
end

local function DNSDeviceBypass()
    pcall(function()
        local DeviceID = import("DeviceID")
        if DeviceID then
            DeviceID.GetDeviceID = function() return "BYPASSED_DEVICE" end
            DeviceID.GetAndroidID = function() return "BYPASSED_ANDROID_ID" end
            DeviceID.GetIMEI = function() return "BYPASSED_IMEI" end
            DeviceID.GetMACAddress = function() return "BYPASSED_MAC" end
            DeviceID.GetUniqueDeviceID = function() return "BYPASSED_UNIQUE" end
            DeviceID.GetDeviceName = function() return "BYPASSED_DEVICE_NAME" end
            DeviceID.GetDeviceModel = function() return "BYPASSED_MODEL" end
            DeviceID.GetDeviceBrand = function() return "BYPASSED_BRAND" end
            DeviceID.GetDeviceManufacturer = function() return "BYPASSED_MANUFACTURER" end
            DeviceID.GetDeviceBoard = function() return "BYPASSED_BOARD" end
            DeviceID.GetDeviceBootloader = function() return "BYPASSED_BOOTLOADER" end
            DeviceID.GetDeviceHardware = function() return "BYPASSED_HARDWARE" end
            DeviceID.GetDeviceHost = function() return "BYPASSED_HOST" end
            DeviceID.GetDeviceFingerprint = function() return "BYPASSED_FINGERPRINT" end
            DeviceID.GetDeviceSerial = function() return "BYPASSED_SERIAL" end
        end
        local DNS = import("DNS")
        if DNS then
            DNS.Resolve = function() return "127.0.0.1" end
            DNS.GetHostName = function() return "BYPASSED_HOST" end
            DNS.GetIPAddress = function() return "0.0.0.0" end
        end
        local Network = import("Network")
        if Network then
            Network.GetIPAddress = function() return "0.0.0.0" end
            Network.GetMACAddress = function() return "BYPASSED_MAC" end
            Network.GetSSID = function() return "BYPASSED_SSID" end
            Network.GetBSSID = function() return "BYPASSED_BSSID" end
        end
    end)
    print("[BYPASS] DNS & Device bypassed!")
end

local function TOXICaBypass()
    pcall(function()
        local TOXICa = package.loaded["GameLua.Mod.BaseMod.Client.Security.TOXICa"]
        if TOXICa then
            TOXICa.ForwardFeature = function() return {0,0,0,0,0} end
            TOXICa.InitTOXICaLogic = nop
            if TOXICa.TimerHandle then
                local time_ticker = require("common.time_ticker")
                time_ticker.RemoveTimer(TOXICa.TimerHandle)
                TOXICa.TimerHandle = nil
            end
            for k, v in pairs(TOXICa) do
                if type(v) == "function" and (
                    k:find("Init") or k:find("Start") or k:find("Check") or
                    k:find("Scan") or k:find("Report") or k:find("Forward") or
                    k:find("Feature") or k:find("Detect") or k:find("Collect") or
                    k:find("Send") or k:find("Upload") or k:find("Verify") or
                    k:find("Analyze") or k:find("Process") or k:find("Handle")
                ) then
                    TOXICa[k] = nop
                end
            end
        end
        if _G.TOXICaLogic then
            _G.TOXICaLogic.ForwardFeature = nop
            _G.TOXICaLogic.InitTOXICaLogic = nop
        end
    end)
    print("[BYPASS] MANISH  bypassed!")
end

local function RacingAntiCheatBypass()
    pcall(function()
        if RacingAntiCheatLogic then
            RacingAntiCheatLogic.HandleRacingEnter = nop
            RacingAntiCheatLogic.HandleRacingStart = nop
            RacingAntiCheatLogic.HandleRacingEnd = nop
            RacingAntiCheatLogic.StartDetectTimer = nop
            RacingAntiCheatLogic.StopDetectTimer = nop
            RacingAntiCheatLogic.DetectVehicleFloating = nop
            RacingAntiCheatLogic.HandleFloatingCheat = nop
            RacingAntiCheatLogic.SetIgnoreFloating = nop
            RacingAntiCheatLogic.HandlePlayerPassCheckBelt = nop
            RacingAntiCheatLogic.HandleSpeedCheat = nop
            RacingAntiCheatLogic._CreateVehicleData = function() return {} end
            RacingAntiCheatLogic.vehicleDataMap = {}
            RacingAntiCheatLogic.detectTimer = nil
            RacingAntiCheatLogic.config = {
                FloatingDistLimit = 99999,
                FloatingTimeLimit = 99999,
                CheckPassIntervalLimit = 99999
            }
        end
    end)
    print("[BYPASS] Racing AntiCheat bypassed!")
end

local function CoronaLabBypass()
    pcall(function()
        _G.LocalMain = function()
            print("[BYPASS] CoronaLab telemetry timer blocked!")
            return
        end
        local uOuterController = slua_GameFrontendHUD and slua_GameFrontendHUD:GetPlayerController()
        if slua.isValid(uOuterController) and uOuterController.AddGameTimer then
            local orig = uOuterController.AddGameTimer
            uOuterController.AddGameTimer = function(interval, bLoop, func, ...)
                if interval == 30 and bLoop == true then
                    return nil
                end
                return orig(interval, bLoop, func, ...)
            end
        end
        if CHiggsBosonComponent then
            CHiggsBosonComponent.SecurityCoronaLabClientDataPointer = function(self) return nil end
            CHiggsBosonComponent.SetFloatValueByName = function(self, name, value) return end
        end
        if _G.CoronaLab then
            _G.CoronaLab.ReportData = nop
            _G.CoronaLab.SendData = nop
            _G.CoronaLab.CollectData = nop
            _G.CoronaLab.Telemetry = nop
        end
        local SubMgr = require("GameLua.GameCore.Module.Subsystem.SubsystemMgr")
        if SubMgr then
            local sub = SubMgr:Get("CoronaLabSubsystem")
            if sub then
                sub.ReportData = nop
                sub.SendToServer = nop
                sub.CollectTelemetry = nop
                sub.StopCollection = nop
            end
        end
    end)
    print("[BYPASS] CoronaLab Telemetry bypassed!")
end

local function LoginModuleBypass()
    pcall(function()
        if login_module then
            login_module["ban-login"] = function() return end
            login_module["idip-kick-out"] = function() return end
            login_module.aq_ban = function() return end
            login_module["device-in-blacklist"] = function() return end
            login_module.device_num_limit = function() return end
            login_module["register-forbidden"] = function() return end
            login_module["low-version"] = function() return end
            login_module["not-in-white-list"] = function() return end
            login_module.Login_Failed = function() return end
            login_module.aas_ban = function() return end
            login_module.PakMonitorStart = function(EnableMode) return end
            login_module.SetupFilenameHideKeywords = function() return end
            login_module.on_login_failed = function(conn_idx, reason, banInfo, banTime, uid, extra_table) return end
            login_module.DelaybanLoginCancelCallback = function() return end
            login_module.CheckBan = retFalse
            login_module.IsBanned = retFalse
        end
    end)
    print("[BYPASS] Login Module bypassed!")
end

local function SwiftHawkBypass()
    pcall(function()
        for _, f in ipairs({"SwiftHawk", "ClientSwiftHawk", "ClientSwiftHawkWithParams", "SendSwiftHawkData"}) do
            if _G[f] then _G[f] = nop end
            if _G.GameplayCallbacks and _G.GameplayCallbacks[f] then _G.GameplayCallbacks[f] = nop end
        end
        local sub = package.loaded["GameLua.Mod.BaseMod.Client.Security.SwiftHawkSubsystem"]
        if sub then
            sub.ReportData = nop
            sub.SendReport = nop
            sub.CollectTelemetry = nop
        end
    end)
    print("[BYPASS] Swift Hawk bypassed!")
end

local function ShootVerificationBypass()
    pcall(function()
        local sub = require("GameLua.Dev.Subsystem.ShootVerifySubSystemClient")
        if sub then
            sub.OnShootVerifyFailed = nop
            sub.SendVerifyData = nop
            sub.ReportBulletHit = nop
            sub.UploadHitInfo = nop
            sub.VerifyShot = retTrue
        end
        if _G.BulletHitInfoUploadData then
            _G.BulletHitInfoUploadData.Report = nop
            _G.BulletHitInfoUploadData.Send = nop
            _G.BulletHitInfoUploadData.Upload = nop
        end
    end)
    print("[BYPASS] Shoot Verification bypassed!")
end

local function ModifierExceptionBypass()
    pcall(function()
        if _G.bReportedModifierException then _G.bReportedModifierException = false end
        local sub = require("GameLua.Mod.BaseMod.Common.Security.ModifierExceptionSubsystem")
        if sub then
            sub.ReportException = nop
            sub.CheckModifier = retTrue
            sub.ValidateModifier = retTrue
            sub.ReportModifierError = nop
        end
    end)
    print("[BYPASS] Modifier Exception bypassed!")
end

local function SimulateCharacterBypass()
    pcall(function()
        local sub = require("GameLua.Mod.BaseMod.Gameplay.Simulate.SimulateCharacterSubsystem")
        if sub then
            sub.ReportLocation = nop
            sub.SendLocationData = nop
            sub.VerifyLocation = retTrue
        end
    end)
    print("[BYPASS] Simulate Character bypassed!")
end

local function PlayerSecurityBypass()
    pcall(function()
        for _, c in ipairs({"PlayerSecurityInfoCollector", "PlayerSecurityInfo", "SecurityInfoCollector", "ClientSecurityCollector", "PlayerAntiCheatCollector"}) do
            if _G[c] then
                for k, v in pairs(_G[c]) do
                    if type(v) == "function" and (
                        k:find("Report") or k:find("Collect") or k:find("Send") or
                        k:find("Upload") or k:find("Record") or k:find("Check") or
                        k:find("Verify") or k:find("Validate") or k:find("Scan") or
                        k:find("Analyze") or k:find("Process") or k:find("Handle")
                    ) then
                        _G[c][k] = nop
                    end
                end
            end
        end
        local SecSub = require("GameLua.Mod.BaseMod.Common.Security.PlayerSecurityInfoSubsystem")
        if SecSub then
            SecSub.ReportData = nop
            SecSub.CheckCheat = retFalse
            SecSub.ValidatePlayer = retTrue
            SecSub.CollectData = nop
            SecSub.SendToServer = nop
        end
    end)
    print("[BYPASS] Player Security bypassed!")
end

local function ClientFlowBypass()
    pcall(function()
        for _, name in ipairs({"ClientSecMrpcsFlow", "MrpcsFlow", "MrpcsData", "ClientCircleFlowSubsystem", "ClientKillFlowSubsystem", "ClientSecPlayerKillFlow"}) do
            local sub = package.loaded[name] or _G[name]
            if sub then
                for k, v in pairs(sub) do
                    if type(v) == "function" and (
                        k:find("Report") or k:find("Send") or k:find("Flow") or
                        k:find("Record") or k:find("Process") or k:find("Upload") or
                        k:find("Track") or k:find("Monitor") or k:find("Analyze")
                    ) then
                        pcall(function() sub[k] = nop end)
                    end
                end
            end
        end
    end)
    print("[BYPASS] Client Flow bypassed!")
end

local function GameplayCallbackBypass()
    pcall(function()
        if not _G.GameplayCallbacks then _G.GameplayCallbacks = {} end
        if _G.GameplayCallbacks.IsBypassed then return end
        local GC = _G.GameplayCallbacks
        
        local reports = {
            "ReportAttackFlow", "ReportSecAttackFlow", "ReportFireArms", 
            "ReportVerifyInfoFlow", "ReportMrpcsFlow", "ReportPlayerBehavior", 
            "ReportTeammatHurt", "ReportMisKillByTeammate", "ReportForbitPick", 
            "ReportPlayerMoveRoute", "ReportPlayerPosition", "ReportVehicleMoveFlow", 
            "ReportSecTgameMovingFlow", "ReportParachuteData", "SendTssSdkAntiDataToLobby", 
            "ReportEquipmentFlow", "ReportAimFlow", "ReportPlayersPing", 
            "ReportPlayerIP", "ReportPlayerFramePingRecord", "OnDSConnectionSaturated", 
            "ReportDSNetSaturation", "ReportNetContinuousSaturate", "ReportDSNetRate", 
            "SendClientStats", "SendServerAvgTickDelta", "ReportCircleFlow", 
            "ClientSecMrpcsFlow", "SwiftHawk", "ClientSwiftHawk", "ClientSwiftHawkWithParams",
            "ReportSecurityViolation", "ReportIntegrityCheck", "ReportSignatureVerify",
            "ReportAntiCheat", "ReportAC", "ReportSuspicious", "ReportAbnormal"
        }
        for _, f in ipairs(reports) do GC[f] = nop end
        
        GC.CheckReportSecAttackFlowWithAttackFlow = retFalse
        GC.CheckReportSecAttackFlow = retFalse
        
        local origState = GC.OnDSPlayerStateChanged
        GC.OnDSPlayerStateChanged = function(UID, State, bPure, bSafe, Param)
            local s = State and string.lower(tostring(State)) or ""
            local blocked = {
                ["cheatdetected"]=1, ["connectionlost"]=1, ["connectiontimeout"]=1, 
                ["connectionexception"]=1, ["netdrivererror"]=1, ["banned"]=1, 
                ["kicked"]=1, ["suspended"]=1, ["violationdetected"]=1, 
                ["integrityfailure"]=1, ["securityviolation"]=1, ["report"]=1,
                ["ban"]=1, ["detect"]=1, ["flag"]=1, ["hack"]=1,
                ["anti"]=1, ["ac_"]=1, ["beacon"]=1, ["monitor"]=1
            }
            if blocked[s] then return end
            if origState then pcall(origState, UID, State, bPure, bSafe, Param) end
        end
        
        GC.OnPlayerNetConnectionClosed = nop
        GC.OnPlayerActorChannelError = nop
        GC.OnPlayerRPCValidateFailed = nop
        GC.OnPlayerSpectateException = nop
        GC.OnShutdownAfterError = nop
        GC.IsBypassed = true
    end)
    print("[BYPASS] Gameplay Callback bypassed!")
end

local function KillAllSubsystems()
    pcall(function()
        local SubMgr = require("GameLua.GameCore.Module.Subsystem.SubsystemMgr")
        if SubMgr then
            local toKill = {
                "CoronaLabSubsystem", "PlayerSecurityInfoSubsystem", "ClientCircleFlowSubsystem",
                "ModifierExceptionSubsystem", "SimulateCharacterSubsystem", "ShootVerifySubSystemClient",
                "HiggsBosonComponent", "ClientReportPlayerSubsystem", "DSReportPlayerSubsystem",
                "ClientHawkEyePatrolSubsystem", "DSHawkEyePatrolSubsystem", "ClientDataStatistcsSubsystem",
                "AFKReportorSubsystem", "BehaviorScoreSubsystem", "FileCheckSubsystem",
                "MemoryCheckSubsystem", "SpeedCheckSubsystem", "WallCheckSubsystem",
                "AvatarExceptionSubsystem", "GameReportSubsystem", "ClientSecMrpcsFlowSubsystem",
                "MrpcsFlowSubsystem", "CircleFlowSubsystem", "SwiftHawkSubsystem",
                "AntiCheatSubsystem", "IntegrityCheckSubsystem", "SignatureVerifySubsystem",
                "MD5CheckSubsystem", "PakVerifySubsystem", "DNSMonitorSubsystem",
                "DeviceFingerprintSubsystem", "ReplayMonitorSubsystem", "TelemetrySubsystem",
                "TOXICaSubsystem", "RacingAntiCheatSubsystem", "ClientBanSubsystem",
                "RealTimeBanSubsystem", "TLogSubsystem", "ReportSubsystem",
                "SecurityMonitorSubsystem", "CheatDetectionSubsystem", "ViolationMonitorSubsystem",
                "SuspiciousActivitySubsystem", "AbnormalBehaviorSubsystem", "NetworkMonitorSubsystem",
                "AnalyticsSubsystem", "CrashReportSubsystem", "PerformanceMonitorSubsystem"
            }
            for _, name in ipairs(toKill) do
                local sub = SubMgr:Get(name)
                if sub then
                    for k, v in pairs(sub) do
                        if type(v) == "function" and (
                            k:find("Report") or k:find("Send") or k:find("Upload") or
                            k:find("Verify") or k:find("Check") or k:find("Validate") or
                            k:find("Scan") or k:find("Detect") or k:find("Collect") or
                            k:find("Flow") or k:find("Heartbeat") or k:find("Monitor") or
                            k:find("Track") or k:find("Record") or k:find("Log") or
                            k:find("Alert") or k:find("Notify") or k:find("Ban") or
                            k:find("Kick") or k:find("Suspend") or k:find("Flag") or
                            k:find("Anti") or k:find("AC") or k:find("Analyze") or
                            k:find("Process") or k:find("Handle") or k:find("Evaluate")
                        ) then pcall(function() sub[k] = nop end) end
                    end
                    if sub.timer then pcall(function() sub:RemoveGameTimer(sub.timer) end) end
                    if sub.heartbeatTimer then pcall(function() sub:RemoveGameTimer(sub.heartbeatTimer) end) end
                    if sub.reportTimer then pcall(function() sub:RemoveGameTimer(sub.reportTimer) end) end
                    if sub.checkTimer then pcall(function() sub:RemoveGameTimer(sub.checkTimer) end) end
                    if sub.monitorTimer then pcall(function() sub:RemoveGameTimer(sub.monitorTimer) end) end
                    if sub.scanTimer then pcall(function() sub:RemoveGameTimer(sub.scanTimer) end) end
                end
            end
        end
    end)
    print("[BYPASS] All subsystems killed!")
end

local function SLUABypass()
    pcall(function()
        if slua and slua.getSignature then slua.getSignature = function() return 0xDEADBEEF end end
        local loader = package.loaded["slua.loader"] or rawget(_G, "slua_loader")
        if loader then
            loader.verifyBytecode = retTrue
            loader.checkIntegrity = retTrue
            if loader.disableSignatureCheck then loader.disableSignatureCheck = retTrue end
        end
        local slua_serialize = package.loaded["slua.serialize"]
        if slua_serialize then
            slua_serialize.check = retTrue
            slua_serialize.verify = retTrue
        end
        if _G.slua_verify then _G.slua_verify = retTrue end
        if _G.check_slua_integrity then _G.check_slua_integrity = retTrue end
        if _G.slua_loader then
            _G.slua_loader.verifyBytecode = retTrue
            _G.slua_loader.checkIntegrity = retTrue
        end
    end)
    print("[BYPASS] SLUA bypassed!")
end

local function ReplayTelemetryBypass()
    pcall(function()
        if _G.Replay then
            _G.Replay.Record = nop
            _G.Replay.StopRecord = nop
            _G.Replay.Save = nop
            _G.Replay.Upload = nop
            _G.Replay.Report = nop
        end
        if _G.Telemetry then
            _G.Telemetry.Send = nop
            _G.Telemetry.Report = nop
            _G.Telemetry.Track = nop
            _G.Telemetry.Log = nop
        end
        if _G.Analytics then
            _G.Analytics.Send = nop
            _G.Analytics.Report = nop
            _G.Analytics.Track = nop
        end
        if _G.Firebase then
            _G.Firebase.logEvent = nop
            _G.Firebase.trackEvent = nop
            _G.Firebase.setEnabled = retFalse
            _G.Firebase.sendEvent = nop
            _G.Firebase.report = nop
        end
        if _G.Adjust then
            _G.Adjust.logEvent = nop
            _G.Adjust.trackEvent = nop
            _G.Adjust.setEnabled = retFalse
            _G.Adjust.sendEvent = nop
        end
        if _G.AppsFlyer then
            _G.AppsFlyer.logEvent = nop
            _G.AppsFlyer.trackEvent = nop
            _G.AppsFlyer.setEnabled = retFalse
            _G.AppsFlyer.sendEvent = nop
        end
    end)
    print("[BYPASS] Replay & Telemetry bypassed!")
end

local function FinalProtection()
    pcall(function()
        for _, flag in ipairs({
            "ENABLE_REPORT", "ENABLE_ANTI_CHEAT", "ENABLE_SECURITY", 
            "ENABLE_TELEMETRY", "ENABLE_ANALYTICS", "ENABLE_CRASH_REPORT", 
            "ENABLE_PERFORMANCE_REPORT", "ENABLE_MONITOR", "ENABLE_TRACK",
            "ENABLE_DETECT", "ENABLE_VERIFY", "ENABLE_CHECK", "ENABLE_SCAN",
            "ENABLE_AC", "ENABLE_BEACON", "ENABLE_SDK", "ENABLE_TSS",
            "ENABLE_SWIFT_HAWK", "ENABLE_TOXICA", "ENABLE_HIGGS",
            "ENABLE_CORONA", "ENABLE_HAWKEYE", "ENABLE_BAN",
            "ENABLE_VALIDATE", "ENABLE_AUTHENTICATE", "ENABLE_SIGNATURE"
        }) do
            if _G[flag] then _G[flag] = false end
        end
        
        local origReq = require
        local blocked = {
            "HiggsBosonComponent", "PlayerSecurityInfoSubsystem", "CoronaLabSubsystem",
            "ClientCircleFlowSubsystem", "ModifierExceptionSubsystem", "ShootVerifySubSystemClient",
            "ClientReportPlayerSubsystem", "DSReportPlayerSubsystem", "TOXICa",
            "SwiftHawkSubsystem", "ClientBanLogic", "RealTimeBan", "RacingAntiCheatLogic",
            "SecurityMonitorSubsystem", "CheatDetectionSubsystem", "ViolationMonitorSubsystem",
            "AntiCheatSubsystem", "IntegrityCheckSubsystem", "SignatureVerifySubsystem",
            "TssSdk", "TssManager", "AntiCheatManager", "ACManager",
            "DeviceFingerprintSubsystem", "DNSMonitorSubsystem", "FileCheckSubsystem",
            "MemoryCheckSubsystem", "SpeedCheckSubsystem", "WallCheckSubsystem",
            "AvatarExceptionSubsystem", "GameReportSubsystem", "BehaviorScoreSubsystem",
            "AFKReportorSubsystem", "ClientDataStatistcsSubsystem", "ReplayMonitorSubsystem",
            "TelemetrySubsystem", "AnalyticsSubsystem", "CrashReportSubsystem"
        }
        _G.require = function(m)
            for _, b in ipairs(blocked) do
                if m:find(b) then return {} end
            end
            return origReq(m)
        end
        
        if _G.BypassPermissions then
            for k, v in pairs(_G.BypassPermissions) do
                _G.BypassPermissions[k] = true
            end
        end
        
        if _G.AntiCheatBlock then
            for k, v in pairs(_G.AntiCheatBlock) do
                _G.AntiCheatBlock[k] = true
            end
        end
    end)
    print("[BYPASS] Final Protection activated!")
end

local function InitializeAllBypass()
    pcall(function()
        print("[ULTIMATE BYPASS] Starting initialization...")
        ClientEntryBypass()
        HiggsBosonBypass()
        HawkEyeBypass()
        BanLogicBypass()
        ReportSystemBypass()
        TLogBypass()
        MD5Bypass()
        DNSDeviceBypass()
        TOXICaBypass()
        RacingAntiCheatBypass()
        CoronaLabBypass()
        LoginModuleBypass()
        SwiftHawkBypass()
        ShootVerificationBypass()
        ModifierExceptionBypass()
        SimulateCharacterBypass()
        PlayerSecurityBypass()
        ClientFlowBypass()
        GameplayCallbackBypass()
        KillAllSubsystems()
        SLUABypass()
        ReplayTelemetryBypass()
        FinalProtection()
        print("[ULTIMATE BYPASS] Complete - All Security Systems Disabled")
    end)
end

-- ========================================== 
-- HÀM QUẢN LÝ DỌN RÁC MAP MARK (CHỐNG LAG/HIỂN THỊ ẢO KHI ĐỊCH CHẾT)
-- ========================================== 
_G.InitializeAllBypass = InitializeAllBypass
InitializeAllBypass()

local class = require("class")
local CCharacterBase = require("GameLua.GameCore.Framework.CharacterBase")
local CBRPlayerCharacterBase = class(CCharacterBase, nil, BRPlayerCharacterBase)
return require("combine_class").DeclareFeature(CBRPlayerCharacterBase, {
  { SkyTransition = "GameLua.Mod.BaseMod.Gameplay.Feature.SkyControl.PlayerCharacterSkyTransitionFeature" },
  { CarryDeadBoxFeature = "GameLua.Mod.Library.GamePlay.Feature.CarryDeadBoxFeature" },
  { SpecialSuitFeature = "GameLua.Mod.Library.GamePlay.Feature.SpecialSuitFeature" },
  { TeleportPawnFeature = "GameLua.Mod.Library.GamePlay.Feature.TeleportPawnFeature" },
  { LifterControl = "GameLua.Mod.BaseMod.Gameplay.Feature.Player.CharacterLifterControlFeature" },
  { FinalKillEffect = "GameLua.Mod.BaseMod.Gameplay.Feature.Player.PlayerCharacterFinalKillEffectFeature" },
  { CampFeature = "GameLua.Mod.BaseMod.Gameplay.Feature.Camp.PlayerCharacterCampFeature" },
  { BuildSkateFeature = "GameLua.Mod.BaseMod.Gameplay.Feature.PlayerCharacterBuildVehicleFeature" },
  { CommonBornlandTransformFeature = "GameLua.Mod.BaseMod.Gameplay.Feature.HeroPropFeature.CommonBornlandTransformFeature" },
  { ParachuteFormation = "GameLua.Mod.BaseMod.Gameplay.Feature.ParachuteFormationFeature" },
  { SpiderSenseFootprintFeature = "GameLua.Mod.Library.GamePlay.Feature.SpiderSenseFootprintFeature" },
  { GeneralShowSpotFeature = "GameLua.Mod.BRMod.Gameplay.Feature.PlayerCharacterGeneralShowSpotFeature" }
}, "BRPlayerCharacterBase")
