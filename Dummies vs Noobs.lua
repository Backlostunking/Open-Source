--[[
    comment by fxengif: このスクリプトはテスト自由に使ったり、改変したりしてください！
    comment by artsynia: this script is for testing. feel free to use or modify it!
]]
local ugc = game or Game
if not ugc:IsLoaded() then
    local y = pcall(function()
        ugc:Load()
        ugc.Loaded:Wait()
    end)
    if not y then repeat task.wait() until ugc:IsLoaded() end
end
local GameName = select(2, xpcall(function() return ugc:GetService("MarketplaceService"):GetProductInfo(ugc.PlaceId).Name end, function(e) return "i don't know: "..e end))
do
    local thisid = 8657806289
    local y, r = pcall(function()
        local PlaceAsync = ugc:GetService("AssetService"):GetGamePlacesAsync(); if not PlaceAsync then return end
        local Page = PlaceAsync:GetCurrentPage()
        for _, t in pairs(Page) do
            for _, pid in pairs(t) do
                if pid == thisid then return true end
            end
        end
    end)
    if not r or ugc.PlaceId ~= thisid then return warn("you're run this script on a different game!!\n", GameName) end
end
local WindUI = loadstring(ugc:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
local this = {version = '0.8.1, testing only', author = {'artsynia', 'fxengif'}}
local Players = ugc:GetService("Players")
local RunService = ugc:GetService("RunService")
local UserInputService = ugc:GetService("UserInputService")
local ReplicatedStorage = ugc:GetService("ReplicatedStorage")local Lighting = ugc:GetService("Lighting")
local ProximityPromptService = ugc:GetService("ProximityPromptService")
local Workspace = ugc:GetService("Workspace") or workspace
local LocalPlayer = Players.LocalPlayer
local isMobile = (function()
    local IsOnMobile
    xpcall(function()
        IsOnMobile = table.find({Enum.Platform.Android, Enum.Platform.IOS}, UserInputService:GetPlatform())
    end, function()
        IsOnMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
    end)
    return IsOnMobile
end)()
local genv = getgenv()
if type(genv.DVN) ~= "table" then
    genv.DVN = {}
end
local Config = genv.DVN
local hook_connection, restore_connection, is_connection_hooked, get_hook_connections, restore_all_connections = loadstring(ugc:HttpGet("https://github.com/Backlostunking/Open-Source/raw/refs/heads/main/Function/RBXSignal.luau"))()
restore_all_connections()
Config.DamageEnabled = Config.DamageEnabled or false
Config.DamageMultiplier = Config.DamageMultiplier or 5
Config.Aimbot = Config.Aimbot or false
Config.AimbotMode = Config.AimbotMode or "VerifyHit"
Config.AimbotFOV = Config.AimbotFOV or 150
Config.AimbotFireRate = Config.AimbotFireRate or 0.05
Config.AimbotWallCheck = Config.AimbotWallCheck or false
Config.BulletAssist = Config.BulletAssist or false
Config.AimbotShowFOV = Config.AimbotShowFOV ~= false
Config.AimbotFOVColor = Config.AimbotFOVColor or Color3.fromRGB(255, 255, 255)
Config.AimbotTarget = Config.AimbotTarget or (isMobile and "Center" or "Cursor")
Config.AutoShot = Config.AutoShot or false
Config.AutoShotMode = Config.AutoShotMode or "In FOV"
Config.AutoMelee = Config.AutoMelee or false
Config.AutoMeleeRange = Config.AutoMeleeRange or 8
Config.AutoDelay = Config.AutoDelay or 0.1
Config.InfiniteAmmo = Config.InfiniteAmmo or false
Config.InfiniteAmmoValue = Config.InfiniteAmmoValue or 1
Config.NoReload = Config.NoReload or false
Config.ReloadSpeedValue = Config.ReloadSpeedValue or 100
Config.RapidFire = Config.RapidFire or false
Config.RapidFireValue = Config.RapidFireValue or 999
Config.GunNoSpread = Config.GunNoSpread or false
Config.GunNoSpreadValue = Config.GunNoSpreadValue or 100
Config.GunNoRecoil = Config.GunNoRecoil or false
Config.GunNoRecoilValue = Config.GunNoRecoilValue or 100
Config.GunModMode = Config.GunModMode or "Attr"
Config.SpeedEnabled = Config.SpeedEnabled or false
Config.SpeedBoost = Config.SpeedBoost or 1.5
Config.SpeedLock = Config.SpeedLock or false
Config.TPWalk = Config.TPWalk or false
Config.TPWalkSpeed = Config.TPWalkSpeed or 1
Config.JumpPowerEnabled = Config.JumpPowerEnabled or false
Config.JumpPower = Config.JumpPower or 50
Config.JumpPowerLock = Config.JumpPowerLock or false
Config.Fly = Config.Fly or false
Config.FlySpeed = Config.FlySpeed or 50
Config.InfJump = Config.InfJump or false
Config.NoClip = Config.NoClip or false
Config.SpinBot = Config.SpinBot or false
Config.SpinSpeed = Config.SpinSpeed or 20
Config.DeepFind = Config.DeepFind or false
Config.ESP_Enabled = Config.ESP_Enabled or false
Config.ESP_Names = Config.ESP_Names ~= false
Config.ESP_Health = Config.ESP_Health ~= false
Config.ESP_Distance = Config.ESP_Distance ~= false
Config.ESP_Chams = Config.ESP_Chams ~= false
Config.ESP_Tracer = Config.ESP_Tracer or false
Config.ESP_TracerOrigin = Config.ESP_TracerOrigin or "Bottom Center"
Config.ESP_TracerX = Config.ESP_TracerX or 50
Config.ESP_TracerY = Config.ESP_TracerY or 100
Config.ESP_Color = Config.ESP_Color or Color3.fromRGB(255, 50, 50)
Config.KillAura = Config.KillAura or false
Config.KillAuraRange = Config.KillAuraRange or 20
Config.KillAuraDelay = Config.KillAuraDelay or 0.1
Config.KillAll = Config.KillAll or false
Config.KillAllInterval = Config.KillAllInterval or 0.3
Config.InstantPrompts = Config.InstantPrompts or false
Config.AutoPickup = Config.AutoPickup or false
Config.Fullbright = Config.Fullbright or false
Config.NoFog = Config.NoFog or false
local function safeDisconnect(obj, key)
    if key then
        return restore_connection(obj, key)
    end
    if obj then
        pcall(function()
            obj:Disconnect()
        end)
    end
    return true
end
local function getCharacter()
    return LocalPlayer.Character
end
local function getHumanoidOf(char)
    char = char or getCharacter()
    return char and char:FindFirstChildOfClass("Humanoid")
end
local function getHRP(char)
    char = char or getCharacter()
    return char and char:FindFirstChild("HumanoidRootPart")
end
local originalLighting
local applyingLighting = false
local function getAtmosphere()
    return Lighting:FindFirstChildOfClass("Atmosphere")
end
local function captureOriginalLighting()
    if originalLighting then return end
    local atmosphere = getAtmosphere()
    originalLighting = {
        Brightness = Lighting.Brightness,
        ClockTime = Lighting.ClockTime,
        GlobalShadows = Lighting.GlobalShadows,
        OutdoorAmbient = Lighting.OutdoorAmbient,
        Ambient = Lighting.Ambient,
        FogStart = Lighting.FogStart,
        FogEnd = Lighting.FogEnd,
        AtmosphereDensity = atmosphere and atmosphere.Density or nil,
    }
end
local function applyFullbrightValues()
    Lighting.Brightness = 2
    Lighting.ClockTime = 14
    Lighting.GlobalShadows = false
    Lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 180)
    Lighting.Ambient = Color3.fromRGB(178, 178, 178)
end
local function restoreFullbrightValues()
    if not originalLighting then return end
    Lighting.Brightness = originalLighting.Brightness
    Lighting.ClockTime = originalLighting.ClockTime
    Lighting.GlobalShadows = originalLighting.GlobalShadows
    Lighting.OutdoorAmbient = originalLighting.OutdoorAmbient
    Lighting.Ambient = originalLighting.Ambient
end
local function applyNoFogValues()
    Lighting.FogStart = 0
    Lighting.FogEnd = 9999999
    local atmosphere = getAtmosphere()
    if atmosphere then
        atmosphere.Density = 0
    end
end
local function restoreNoFogValues()
    if not originalLighting then return end
    Lighting.FogStart = originalLighting.FogStart
    Lighting.FogEnd = originalLighting.FogEnd
    local atmosphere = getAtmosphere()
    if atmosphere and originalLighting.AtmosphereDensity ~= nil then
        atmosphere.Density = originalLighting.AtmosphereDensity
    end
end
local onLightingChanged
onLightingChanged = function()
    if applyingLighting then return end
    applyingLighting = true
    if Config.Fullbright then
        applyFullbrightValues()
    end
    if Config.NoFog then
        applyNoFogValues()
    end
    applyingLighting = false
end
local function ensureLightingHooks()
    for _, prop in ipairs({"Brightness", "ClockTime", "GlobalShadows", "OutdoorAmbient", "Ambient", "FogStart", "FogEnd"}) do
        safeDisconnect(Lighting, "DVN_Light_" .. prop)
    end
    safeDisconnect(Lighting, "DVN_Light_AtmoDensity")
    if not (Config.Fullbright or Config.NoFog) then
        return
    end
    for _, prop in ipairs({"Brightness", "ClockTime", "GlobalShadows", "OutdoorAmbient", "Ambient", "FogStart", "FogEnd"}) do
        hook_connection(Lighting, "DVN_Light_" .. prop, Lighting:GetPropertyChangedSignal(prop), onLightingChanged)
    end
    local atmosphere = getAtmosphere()
    if atmosphere then
        hook_connection(Lighting, "DVN_Light_AtmoDensity", atmosphere:GetPropertyChangedSignal("Density"), onLightingChanged)
    end
end
local function refreshLightingState()
    captureOriginalLighting()
    if applyingLighting then return end
    applyingLighting = true
    if Config.Fullbright then
        applyFullbrightValues()
    else
        restoreFullbrightValues()
    end
    if Config.NoFog then
        applyNoFogValues()
    else
        restoreNoFogValues()
    end
    applyingLighting = false
    ensureLightingHooks()
end
local function toggleFullbright(enabled)
    Config.Fullbright = enabled
    refreshLightingState()
end
local function toggleNoFog(enabled)
    Config.NoFog = enabled
    refreshLightingState()
end
genv.multiplier = Config.DamageEnabled
genv.multiplytimes = Config.DamageMultiplier
if not genv.DVN_DamageHooked then
    genv.DVN_DamageHooked = true
    local mt = getrawmetatable(ugc)
    local oldreadonly = isreadonly(mt)
    setreadonly(mt, false)
    local oldNamecall = mt.__namecall
    mt.__namecall = newcclosure(function(self, ...)
        if genv.multiplier and getnamecallmethod() == "FireServer" then
            local name = self.Name
            if name == "VerifyHit" or name == "VerifyThrowHit" then
                local args = {...}
                local times = math.max(1, tonumber(genv.multiplytimes) or 1)
                for _ = 2, times do
                    oldNamecall(self, table.unpack(args))
                end
            end
        end
        return oldNamecall(self, ...)
    end)
    setreadonly(mt, oldreadonly)
end
local machineCache = setmetatable({}, {__mode = "k"})
local hitboxCache = setmetatable({}, {__mode = "k"})
local enemyCache = {
    time = 0,
    mode = nil,
    list = {},
}
local ENEMY_CACHE_TTL = 0.12
local function getLocalTeam()
    local result
    pcall(function()
        local humanoid = getHumanoidOf()
        if humanoid then
            result = humanoid:GetAttribute("Team")
        end
    end)
    return result
end
local function isMachineEnemy(model)
    local cached = machineCache[model]
    if cached ~= nil then
        return cached
    end
    local result = false
    if model:FindFirstChild("Emplacement") then
        result = true
    elseif model.Name == "Platform" then
        result = true
    elseif model:FindFirstChild("AmmoStorage") then
        result = true
    elseif model:FindFirstChild("PropaneTank") or model.Name == "PropaneTank" then
        result = true
    else
        local pilot = model:FindFirstChild("Pilot")
        if pilot and pilot:FindFirstChild("PilotHitbox") then
            result = true
        end
    end
    machineCache[model] = result
    return result
end
local function getRealHumanoid(humanoid)
    if humanoid and humanoid:FindFirstChild("CustomHumanoid") then
        local custom = humanoid.CustomHumanoid
        if custom then
            return custom.Value
        end
    end
    return humanoid
end
local function isDestroyedModel(model)
    if not model or model.Name ~= "PropaneTank" then return false end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then return true end
    local hull = model:FindFirstChild("Hull")
    if hull and hull:IsA("BasePart") and hull.Transparency >= 0.99 then return true end
    local ropes = model:FindFirstChild("Ropes")
    if ropes and ropes:IsA("BasePart") and ropes.Transparency >= 0.99 then return true end
    return false
end
local function getMachineHumanoid(model)
    local name = model.Name
    local pilot = model:FindFirstChild("Pilot")
    if name == "APU" then
        if pilot then
            local hum = pilot:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then return hum end
        end
        local hum = model:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then return hum end
        return nil
    end
    if name == "Tank" then
        for _, propane in pairs(model:GetChildren()) do
            if propane.Name == "PropaneTank" and not isDestroyedModel(propane) then
                local hum = propane:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then return hum end
            end
        end
        local hum = model:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then return hum end
        return nil
    end
    if name == "Platform" then
        for _, child in pairs(model:GetChildren()) do
            if child:IsA("Model") and string.find(child.Name, "Emplacement") then
                local hum = child:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    return hum
                end
            end
        end
        local platformHum = model:FindFirstChildOfClass("Humanoid")
        if platformHum and platformHum.Health > 0 then
            return platformHum
        end
        local ammo = model:FindFirstChild("AmmoStorage")
        if ammo then
            local ammoHum = ammo:FindFirstChildOfClass("Humanoid")
            if ammoHum and ammoHum.Health > 0 then
                return ammoHum
            end
        end
        return nil
    end
    if pilot then
        local hum = pilot:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then return hum end
    end
    if model.Name == "PropaneTank" or (model.Parent and model.Parent.Name == "PropaneTank") then
        local parent = model.Name == "PropaneTank" and model or model.Parent
        if not isDestroyedModel(parent) then
            local hum = parent:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then return hum end
        end
    end
    return nil
end
local function getAllHumanoids(model)
    local humanoids = {}
    local function scan(parent)
        for _, child in pairs(parent:GetChildren()) do
            if child:IsA("Humanoid") then
                if child.Health > 0 then
                    table.insert(humanoids, child)
                end
            elseif child:IsA("Model") or child:IsA("Folder") then
                scan(child)
            end
        end
    end
    scan(model)
    return humanoids
end
local function getBestHumanoid(model)
    if isMachineEnemy(model) then
        return getMachineHumanoid(model)
    end
    local humanoid = model:FindFirstChild("Humanoid")
    if humanoid and humanoid.Health > 0 then
        local real = getRealHumanoid(humanoid)
        if real and real.Health > 0 then
            return real
        end
    end
    local all = getAllHumanoids(model)
    for _, hum in pairs(all) do
        local real = getRealHumanoid(hum)
        if real and real.Health > 0 then
            return real
        end
    end
    return nil
end
local function getHitbox(model)
    local cached = hitboxCache[model]
    if cached and cached.Parent then
        return cached
    end
    local result
    local hitboxesFolder = model:FindFirstChild("Hitboxes")
    if hitboxesFolder then
        result = hitboxesFolder:FindFirstChild("ChassisHitbox") or hitboxesFolder:FindFirstChildWhichIsA("BasePart")
    end
    if not result then
        for _, child in pairs(model:GetChildren()) do
            if child:IsA("Model") and not isDestroyedModel(child) then
                local hb = child:FindFirstChild("PilotHitbox") or child:FindFirstChild("Hitbox")
                if hb then
                    result = hb
                    break
                end
            end
        end
    end
    if not result then
        result = model:FindFirstChild("Hitbox")
            or model:FindFirstChild("HumanoidRootPart")
            or model:FindFirstChild("Torso")
    end
    if not result then
        local ammo = model:FindFirstChild("AmmoStorage")
        if ammo then
            result = ammo:IsA("BasePart") and ammo or ammo:FindFirstChildWhichIsA("BasePart")
        end
    end
    if not result and isMachineEnemy(model) then
        result = model:FindFirstChildWhichIsA("BasePart", true)
    end
    hitboxCache[model] = result
    return result
end
local function getMachineHitboxes(model)
    local hitboxes = {}
    local hitboxesFolder = model:FindFirstChild("Hitboxes")
    local pilot = model:FindFirstChild("Pilot")
    if model.Name == "APU" then
        if pilot then
            local hb = pilot:FindFirstChild("PilotHitbox")
            if hb and hb:IsA("BasePart") then table.insert(hitboxes, hb) end
        end
        if #hitboxes == 0 then
            local hb = getHitbox(model)
            if hb then table.insert(hitboxes, hb) end
        end
        return hitboxes
    end
    if model.Name == "Tank" then
        if hitboxesFolder then
            local chassis = hitboxesFolder:FindFirstChild("ChassisHitbox")
            if chassis and chassis:IsA("BasePart") then
                table.insert(hitboxes, chassis)
                return hitboxes
            end
            local turret = hitboxesFolder:FindFirstChild("TurretHitbox")
            if turret and turret:IsA("BasePart") then
                table.insert(hitboxes, turret)
            end
        end
        if #hitboxes == 0 then
            for _, propane in pairs(model:GetChildren()) do
                if propane.Name == "PropaneTank" and not isDestroyedModel(propane) then
                    local hb = propane:FindFirstChild("Hitbox")
                    if hb and hb:IsA("BasePart") then
                        table.insert(hitboxes, hb)
                        break
                    end
                end
            end
        end
        if #hitboxes == 0 then
            local hb = getHitbox(model)
            if hb then table.insert(hitboxes, hb) end
        end
        return hitboxes
    end
    if model.Name == "Platform" then
        local emplacements = {}
        for _, child in pairs(model:GetChildren()) do
            if child:IsA("Model") and string.find(child.Name, "Emplacement") then
                table.insert(emplacements, child)
            end
        end
        for _, emp in pairs(emplacements) do
            local mag = emp:FindFirstChild("Mag")
            if mag and mag:IsA("BasePart") and mag.Parent then
                table.insert(hitboxes, mag)
            end
        end
        if #hitboxes == 0 then
            local ammo = model:FindFirstChild("AmmoStorage")
            if ammo then
                local part = ammo:IsA("BasePart") and ammo or ammo:FindFirstChildWhichIsA("BasePart")
                if part then
                    table.insert(hitboxes, part)
                end
            end
        end
        if #hitboxes == 0 then
            local hb = getHitbox(model)
            if hb then table.insert(hitboxes, hb) end
        end
        return hitboxes
    end
    if pilot then
        local hb = pilot:FindFirstChild("PilotHitbox")
        if hb and hb:IsA("BasePart") then table.insert(hitboxes, hb) end
    end
    if model.Name == "PropaneTank" then
        local hb = model:FindFirstChild("Hitbox")
        if hb and hb:IsA("BasePart") then table.insert(hitboxes, hb) end
    end
    if #hitboxes == 0 then
        local hb = getHitbox(model)
        if hb then table.insert(hitboxes, hb) end
    end
    return hitboxes
end
local function getHitboxes(model)
    if isMachineEnemy(model) then
        return getMachineHitboxes(model)
    end
    local hitboxes = {}
    local emplacements = {}
    for _, child in pairs(model:GetChildren()) do
        if child:IsA("Model") and string.find(child.Name, "Emplacement") then
            table.insert(emplacements, child)
        end
    end
    if #emplacements > 0 then
        local allDestroyed = true
        for _, emp in pairs(emplacements) do
            local mag = emp:FindFirstChild("Mag")
            if mag and mag:IsA("BasePart") then
                allDestroyed = false
                table.insert(hitboxes, mag)
            end
        end
        if allDestroyed then
            local ammo = model:FindFirstChild("AmmoStorage")
            if ammo and ammo:IsA("BasePart") then
                table.insert(hitboxes, ammo)
            end
        end
        return hitboxes
    end
    local hb = getHitbox(model)
    if hb then
        table.insert(hitboxes, hb)
    end
    return hitboxes
end
local function getAliveEnemies()
    local now = os.clock()
    local mode = Config.DeepFind and "deep" or "fast"
    if enemyCache.mode == mode and (now - enemyCache.time) < ENEMY_CACHE_TTL then
        return enemyCache.list
    end
    local enemies = {}
    local myTeam = getLocalTeam()
    local collection = Config.DeepFind and Workspace:GetDescendants() or Workspace:GetChildren()
    for _, model in pairs(collection) do
        if model:IsA("Model") and model ~= LocalPlayer.Character then
            local isEnemy = false
            if isMachineEnemy(model) then
                local machineHumanoid = getMachineHumanoid(model)
                if machineHumanoid and machineHumanoid.Health > 0 then
                    isEnemy = true
                end
            else
                local humanoid = model:FindFirstChild("Humanoid")
                if humanoid and humanoid.Health > 0 then
                    local theirTeam = humanoid:GetAttribute("Team")
                    if myTeam and theirTeam and theirTeam ~= myTeam then
                        isEnemy = true
                    end
                end
            end
            if isEnemy and getHitbox(model) then
                table.insert(enemies, model)
            end
        end
    end
    enemyCache.time = now
    enemyCache.mode = mode
    enemyCache.list = enemies
    return enemies
end
local function getClosestEnemy(maxRange)
    local closest, closestDist = nil, maxRange or math.huge
    local hrp = getHRP()
    if not hrp then
        return nil, closestDist
    end
    for _, enemy in pairs(getAliveEnemies()) do
        local hitbox = getHitbox(enemy)
        if hitbox then
            local dist = (hitbox.Position - hrp.Position).Magnitude
            if dist < closestDist then
                closestDist = dist
                closest = enemy
            end
        end
    end
    return closest, closestDist
end
local function isGunTool(tool)
    if not tool then return false end
    if tool:FindFirstChild("VerifyFire") then return true end
    if tool:GetAttribute("Gun") then return true end
    if tool:FindFirstChild("Mags") then return true end
    return false
end
local function findTool()
    local character = getCharacter()
    if not character then return nil end
    return character:FindFirstChildOfClass("Tool")
end
local function fireVerifyHit(tool, humanoid, hitbox, myHRP)
    if not tool or not humanoid or not hitbox or not myHRP then return end
    local verifyHit = tool:FindFirstChild("VerifyHit")
    if not verifyHit then return end
    if isGunTool(tool) then
        verifyHit:FireServer(humanoid, hitbox.Position, myHRP.Position, hitbox)
    else
        verifyHit:FireServer(humanoid, "#YACHIYOOO")
    end
end
local gunModAccum = 0
local GUN_MOD_INTERVAL = 0.1
local function anyGunModEnabled()
    return Config.InfiniteAmmo or Config.NoReload or Config.RapidFire or Config.GunNoSpread or Config.GunNoRecoil
end
local gunAttrOriginals = setmetatable({}, {__mode = "k"})
local function getOriginalAttribute(tool, attr)
    local map = gunAttrOriginals[tool]
    if not map then
        map = {}
        gunAttrOriginals[tool] = map
    end
    if map[attr] == nil then
        map[attr] = tool:GetAttribute(attr)
    end
    return map[attr]
end
local function restoreAttributes(attrs)
    for tool, map in pairs(gunAttrOriginals) do
        if tool and tool.Parent then
            for _, attr in pairs(attrs) do
                if map[attr] ~= nil then
                    pcall(function()
                        tool:SetAttribute(attr, map[attr])
                    end)
                end
            end
        end
    end
end
local function applyReloadSpeed()
    local character = getCharacter()
    if not character then return end
    local target = math.clamp(tonumber(Config.ReloadSpeedValue) or 100, 1, 100)
    if character:GetAttribute("ReloadSpeedPercent") ~= target then
        character:SetAttribute("ReloadSpeedPercent", target)
    end
end
local function applyGunModsToTool(tool)
    if not tool then return end
    if Config.InfiniteAmmo then
        local multiplier = math.clamp(tonumber(Config.InfiniteAmmoValue) or 1, 1, 10)
        local clipSize = tool:GetAttribute("ClipSize")
        if clipSize then
            local targetAmmo = math.floor(clipSize * multiplier)
            local ammo = tool:GetAttribute("Ammo")
            if not ammo or ammo < targetAmmo then
                tool:SetAttribute("Ammo", targetAmmo)
            end
        end
        local mags = tool:FindFirstChild("Mags")
        if mags and mags:IsA("IntValue") then
            local maxMags = tool:GetAttribute("MaxMags")
            if maxMags then
                local targetMags = math.floor(maxMags * multiplier)
                if mags.Value < targetMags then
                    mags.Value = targetMags
                end
            end
        end
    end
    if Config.RapidFire then
        local targetFireRate = math.clamp(math.floor(tonumber(Config.RapidFireValue) or 999), 1, 999)
        if getOriginalAttribute(tool, "Firerate") ~= nil then
            tool:SetAttribute("Firerate", targetFireRate)
        end
        if getOriginalAttribute(tool, "Cooldown") ~= nil then
            tool:SetAttribute("Cooldown", 0)
        end
        if getOriginalAttribute(tool, "ShotCooldown") ~= nil then
            tool:SetAttribute("ShotCooldown", 0)
        end
    end
    if Config.GunNoSpread then
        local keep = 1 - math.clamp(tonumber(Config.GunNoSpreadValue) or 100, 0, 100) / 100
        for _, attr in ipairs({"Spread", "MaxSpread", "MinSpread"}) do
            local original = getOriginalAttribute(tool, attr)
            if original ~= nil then
                tool:SetAttribute(attr, original * keep)
            end
        end
    end
    if Config.GunNoRecoil then
        local keep = 1 - math.clamp(tonumber(Config.GunNoRecoilValue) or 100, 0, 100) / 100
        for _, attr in ipairs({"Recoil", "RecoilMult", "CamRecoil"}) do
            local original = getOriginalAttribute(tool, attr)
            if original ~= nil then
                tool:SetAttribute(attr, original * keep)
            end
        end
    end
end
local function stopGunModLoop()
    safeDisconnect(RunService, "DVN_GunModHeartbeat")
    gunModAccum = 0
end
local function applyGunModHook() genv.gunModHookEnabled = true end
local function removeGunModHook()
    genv.gunModHookEnabled = false
end
local function refreshGunMods()
    if not anyGunModEnabled() then
        stopGunModLoop()
        removeGunModHook()
        return
    end
    local tool = findTool()
    if tool then
        pcall(applyGunModsToTool, tool)
    end
    if Config.NoReload then
        pcall(applyReloadSpeed)
    end
    if Config.GunModMode == "Hook" then
        applyGunModHook()
    else
        removeGunModHook()
    end
    if not is_connection_hooked(RunService, "DVN_GunModHeartbeat") then
        hook_connection(RunService, "DVN_GunModHeartbeat", RunService.Heartbeat, function(dt)
            gunModAccum = gunModAccum + dt
            if gunModAccum < GUN_MOD_INTERVAL then return end
            gunModAccum = 0
            if not anyGunModEnabled() then return end
            local currentTool = findTool()
            if currentTool then
                pcall(applyGunModsToTool, currentTool)
            end
            if Config.NoReload then
                pcall(applyReloadSpeed)
            end
        end)
    end
end
if not genv.DVN_GunHookInstalled then
    genv.DVN_GunHookInstalled = true
    local mtGun = getrawmetatable(ugc)
    local oldReadonlyGun = isreadonly(mtGun)
    setreadonly(mtGun, false)
    local oldNamecallGun = mtGun.__namecall
    mtGun.__namecall = newcclosure(function(self, ...)
        if genv.gunModHookEnabled and getnamecallmethod() == "FireServer" then
            local name = self.Name
            if name == "VerifyFire" and Config.RapidFire then
                return nil
            end
            if name == "VerifyReload" and Config.NoReload then
                return nil
            end
        end
        return oldNamecallGun(self, ...)
    end)
    setreadonly(mtGun, oldReadonlyGun)
end
refreshGunMods()
local noClipOriginals = setmetatable({}, {__mode = "k"})
local function noClipStep()
    if not Config.NoClip then return end
    local character = getCharacter()
    if not character then return end
    for _, part in pairs(character:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            noClipOriginals[part] = true
            part.CanCollide = false
        end
    end
end
local function toggleNoClip(enabled)
    Config.NoClip = enabled
    if enabled then
        if not is_connection_hooked(RunService, "DVN_NoClipStepped") then
            hook_connection(RunService, "DVN_NoClipStepped", RunService.Stepped, noClipStep)
        end
        if not is_connection_hooked(UserInputService, "DVN_NoClipJump") then
            hook_connection(UserInputService, "DVN_NoClipJump", UserInputService.JumpRequest, function()
                if not Config.NoClip then return end
                local humanoid = getHumanoidOf()
                if humanoid and humanoid.Health > 0 then
                    humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
                end
            end)
        end
    else
        safeDisconnect(RunService, "DVN_NoClipStepped")
        safeDisconnect(UserInputService, "DVN_NoClipJump")
        for part in pairs(noClipOriginals) do
            if part and part.Parent then
                pcall(function()
                    part.CanCollide = true
                end)
            end
        end
        table.clear(noClipOriginals)
    end
end
local function toggleInstantPrompts(enabled)
    Config.InstantPrompts = enabled
    if enabled then
        if not is_connection_hooked(ProximityPromptService, "DVN_PromptHold") then
            hook_connection(ProximityPromptService, "DVN_PromptHold", ProximityPromptService.PromptButtonHoldBegan, function(prompt, input)
                if not Config.InstantPrompts or not prompt:IsA("ProximityPrompt") then return end
                if fireproximityprompt then
                    fireproximityprompt(prompt)
                else
                    pcall(function()
                        prompt.HoldDuration = 0
                        prompt:InputHoldBegin(input)
                        task.wait(0.1)
                        prompt:InputHoldEnd(input)
                    end)
                end
            end)
        end
    else
        safeDisconnect(ProximityPromptService, "DVN_PromptHold")
    end
end
local promptList = {}
local promptSet = {}
local AUTO_PICKUP_INTERVAL = 0.15
local AUTO_PICKUP_RANGE = 15
local function addPrompt(prompt)
    if promptSet[prompt] then return end
    promptSet[prompt] = true
    table.insert(promptList, prompt)
end
local function refreshPromptList()
    promptList = {}
    promptSet = {}
    for _, descendant in pairs(Workspace:GetDescendants()) do
        if descendant:IsA("ProximityPrompt") then
            addPrompt(descendant)
        end
    end
end
local function getPromptPosition(prompt)
    local worldPosition = prompt:GetAttribute("WorldPosition")
    if typeof(worldPosition) == "Vector3" then
        return worldPosition
    end
    local parent = prompt.Parent
    if parent then
        if parent:IsA("BasePart") then
            return parent.Position
        elseif parent:IsA("Attachment") then
            return parent.WorldPosition
        end
    end
    return nil
end
local function toggleAutoPickup(enabled)
    Config.AutoPickup = enabled
    if enabled then
        if is_connection_hooked(Workspace, "DVN_PromptAdded") or is_connection_hooked(Workspace, "DVN_PromptRemoved") or is_connection_hooked(RunService, "DVN_AutoPickup") then
            return
        end
        refreshPromptList()
        hook_connection(Workspace, "DVN_PromptAdded", Workspace.DescendantAdded, function(descendant)
            if descendant:IsA("ProximityPrompt") then
                addPrompt(descendant)
            end
        end)
        hook_connection(Workspace, "DVN_PromptRemoved", Workspace.DescendantRemoving, function(descendant)
            if descendant:IsA("ProximityPrompt") then
                promptSet[descendant] = nil
            end
        end)
        local accum = 0
        hook_connection(RunService, "DVN_AutoPickup", RunService.Heartbeat, function(dt)
            accum = accum + dt
            if accum < AUTO_PICKUP_INTERVAL then return end
            accum = 0
            if not Config.AutoPickup then return end
            if not fireproximityprompt then return end
            local hrp = getHRP()
            if not hrp then return end
            local myPos = hrp.Position
            for _, prompt in pairs(promptList) do
                if prompt.Parent and prompt.Enabled and prompt:IsDescendantOf(Workspace) then
                    local position = getPromptPosition(prompt)
                    if position and (position - myPos).Magnitude <= AUTO_PICKUP_RANGE then
                        pcall(fireproximityprompt, prompt)
                    end
                end
            end
        end)
    else
        safeDisconnect(RunService, "DVN_AutoPickup")
        safeDisconnect(Workspace, "DVN_PromptAdded")
        safeDisconnect(Workspace, "DVN_PromptRemoved")
        promptList = {}
        promptSet = {}
    end
end
local function toggleSpinBot(enabled)
    Config.SpinBot = enabled
    if enabled then
        if not is_connection_hooked(RunService, "DVN_Spin") then
            hook_connection(RunService, "DVN_Spin", RunService.Heartbeat, function(dt)
                if not Config.SpinBot then return end
                local hrp = getHRP()
                if not hrp then return end
                hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(Config.SpinSpeed) * (dt * 60), 0)
            end)
        end
    else
        safeDisconnect(RunService, "DVN_Spin")
    end
end
local flyBV
local flyBG
local function getFlyDirection()
    local dir = Vector3.zero
    local camera = Workspace.CurrentCamera
    if not camera then return dir end
    if isMobile then
        local humanoid = getHumanoidOf()
        local moveDir = humanoid and humanoid.MoveDirection or Vector3.zero
        local camLook = camera.CFrame.LookVector
        local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
        if moveDir.Magnitude > 0.01 and flatLook.Magnitude > 0.01 then
            flatLook = flatLook.Unit
            local flatRight = Vector3.new(camera.CFrame.RightVector.X, 0, camera.CFrame.RightVector.Z)
            if flatRight.Magnitude > 0.01 then
                flatRight = flatRight.Unit
            else
                flatRight = Vector3.new(-flatLook.Z, 0, flatLook.X)
            end
            dir = camLook * moveDir:Dot(flatLook) + flatRight * moveDir:Dot(flatRight)
        end
    else
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir = dir + camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir = dir - camera.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir = dir - camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir = dir + camera.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0, 1, 0) end
    end
    return dir
end
local function createFlyObjects(hrp)
    if not hrp then return false end
    if flyBV and flyBV.Parent == hrp and flyBG and flyBG.Parent == hrp then
        return true
    end
    if flyBV then flyBV:Destroy() end
    if flyBG then flyBG:Destroy() end
    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    flyBV.Velocity = Vector3.zero
    flyBV.P = 10000
    flyBV.Parent = hrp
    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
    flyBG.P = 10000
    flyBG.D = 500
    flyBG.Parent = hrp
    return flyBV.Parent == hrp and flyBG.Parent == hrp
end
local function startFly()
    if is_connection_hooked(RunService, "DVN_Fly") then return end
    Config.Fly = true
    hook_connection(RunService, "DVN_Fly", RunService.Heartbeat, function()
        if not Config.Fly then return end
        local character = getCharacter()
        local hrp = getHRP(character)
        local humanoid = getHumanoidOf(character)
        local camera = Workspace.CurrentCamera
        if not hrp or not humanoid or not camera then return end
        if not createFlyObjects(hrp) then return end
        if isMobile then
            if humanoid.PlatformStand then
                humanoid.PlatformStand = false
            end
        elseif not humanoid.PlatformStand then
            humanoid.PlatformStand = true
        end
        local dir = getFlyDirection()
        if flyBV then
            local magnitude = math.min(dir.Magnitude, 1)
            flyBV.Velocity = magnitude > 0.001 and (dir.Unit * Config.FlySpeed * magnitude) or Vector3.zero
        end
        if flyBG then
            flyBG.CFrame = camera.CFrame
        end
    end)
end
local function stopFly()
    Config.Fly = false
    safeDisconnect(RunService, "DVN_Fly")
    local humanoid = getHumanoidOf()
    if humanoid and humanoid.PlatformStand then
        humanoid.PlatformStand = false
    end
    if flyBV then
        flyBV:Destroy()
        flyBV = nil
    end
    if flyBG then
        flyBG:Destroy()
        flyBG = nil
    end
end
local function startInfJump()
    if is_connection_hooked(UserInputService, "DVN_InfJump") then return end
    Config.InfJump = true
    hook_connection(UserInputService, "DVN_InfJump", UserInputService.JumpRequest, function()
        if not Config.InfJump then return end
        local humanoid = getHumanoidOf()
        if humanoid then
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
end
local function stopInfJump()
    Config.InfJump = false
    safeDisconnect(UserInputService, "DVN_InfJump")
end
local lastSpeedLockValue = 16
local speedLockThread
local function applySpeed()
    local humanoid = getHumanoidOf()
    if not humanoid then return end
    lastSpeedLockValue = Config.SpeedEnabled and (16 * Config.SpeedBoost) or 16
    humanoid.WalkSpeed = lastSpeedLockValue
end
local function startSpeedLock()
    Config.SpeedLock = true
    if speedLockThread then return end
    speedLockThread = task.spawn(function()
        while Config.SpeedLock do
            local humanoid = getHumanoidOf()
            if humanoid then
                humanoid.WalkSpeed = lastSpeedLockValue
            end
            task.wait(0.1)
        end
        speedLockThread = nil
    end)
end
local function stopSpeedLock()
    Config.SpeedLock = false
    local humanoid = getHumanoidOf()
    if humanoid then
        humanoid.WalkSpeed = 16
    end
end
local function startTPWalk()
    if is_connection_hooked(RunService, "DVN_TPWalk") then return end
    hook_connection(RunService, "DVN_TPWalk", RunService.Heartbeat, function()
        if not Config.TPWalk then return end
        local character = getCharacter()
        local humanoid = getHumanoidOf(character)
        local hrp = getHRP(character)
        if not humanoid or not hrp or humanoid.Health <= 0 then return end
        local moveDir = humanoid.MoveDirection
        if moveDir.Magnitude > 0 then
            hrp.CFrame = hrp.CFrame + (moveDir * Config.TPWalkSpeed)
        end
    end)
end
local function stopTPWalk()
    safeDisconnect(RunService, "DVN_TPWalk")
end
local jumpPowerLockThread
local function applyJumpPower()
    local humanoid = getHumanoidOf()
    if not humanoid then return end
    humanoid.UseJumpPower = true
    humanoid.JumpPower = Config.JumpPowerEnabled and Config.JumpPower or 50
end
local function startJumpPowerLock()
    Config.JumpPowerLock = true
    if jumpPowerLockThread then return end
    jumpPowerLockThread = task.spawn(function()
        while Config.JumpPowerLock do
            local humanoid = getHumanoidOf()
            if humanoid then
                humanoid.UseJumpPower = true
                if Config.JumpPowerEnabled then
                    humanoid.JumpPower = Config.JumpPower
                end
            end
            task.wait(0.1)
        end
        jumpPowerLockThread = nil
    end)
end
local function stopJumpPowerLock()
    Config.JumpPowerLock = false
    local humanoid = getHumanoidOf()
    if humanoid then
        humanoid.JumpPower = 50
    end
end
hook_connection(LocalPlayer, "DVN_CharacterAdded", LocalPlayer.CharacterAdded, function(character)
    task.wait(0.1)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.WalkSpeed = Config.SpeedEnabled and (16 * Config.SpeedBoost) or 16
        if Config.JumpPowerEnabled then
            humanoid.UseJumpPower = true
            humanoid.JumpPower = Config.JumpPower
        end
    end
    if Config.TPWalk then startTPWalk() end
    if Config.Fly then
        task.wait(0.05)
        startFly()
    end
end)
local function findReplicateBullet()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if not remotes then return nil end
    local replication = remotes:FindFirstChild("Replication")
    if not replication then return nil end
    return replication:FindFirstChild("ReplicateBullet")
end
local function fireReplicateBullet(hitbox)
    local remote = findReplicateBullet()
    local myHRP = getHRP()
    if not remote or not hitbox or not myHRP then return end
    local origin = myHRP.Position
    local direction = hitbox.Position - origin
    if direction.Magnitude < 0.001 then return end
    direction = direction.Unit
    local fx = ReplicatedStorage:FindFirstChild("FX")
    local tracer = fx and fx:FindFirstChild("SmallerTracer")
    local tracers = Workspace:FindFirstChild("Tracers")
    pcall(function()
        local filter = {}
        local character = getCharacter()
        if character then table.insert(filter, character) end
        if tracers then table.insert(filter, tracers) end
        local raycastParams = RaycastParams.new()
        raycastParams.RespectCanCollide = false
        raycastParams.IgnoreWater = false
        raycastParams.FilterType = Enum.RaycastFilterType.Exclude
        raycastParams.FilterDescendantsInstances = filter
        remote:FireServer(origin, direction, 3000, {
            HighFidelitySegmentSize = 0.5,
            HighFidelityBehavior = 3,
            LifeTime = 30,
            MaxDistance = 3000,
            ProjectileColor = BrickColor.new(1003),
            Velocity = direction * 3000,
            InitialPosition = origin,
            Acceleration = Vector3.zero,
            Position = origin,
            CanPierce = true,
            Size = Vector3.new(0.05, 0.05, 0.05),
            VisualSize = Vector3.new(0.05, 0.05, 0.05),
            Material = Enum.Material.Neon,
            CosmeticBulletTemplate = tracer,
            CosmeticBulletContainer = tracers or Workspace,
            AutoIgnoreContainer = true,
            RaycastParams = raycastParams,
        }, tracer)
    end)
end
local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude
raycastParams.IgnoreWater = true
local function isVisible(part, model)
    if not part then return false end
    local camera = Workspace.CurrentCamera
    if not camera then return true end
    local origin = camera.CFrame.Position
    local direction = part.Position - origin
    if direction.Magnitude < 0.1 then return true end
    local filter = {}
    local character = getCharacter()
    if character then table.insert(filter, character) end
    local tracers = Workspace:FindFirstChild("Tracers")
    if tracers then table.insert(filter, tracers) end
    local fx = Workspace:FindFirstChild("FX")
    if fx then table.insert(filter, fx) end
    raycastParams.FilterDescendantsInstances = filter
    local result = Workspace:Raycast(origin, direction, raycastParams)
    if not result then return true end
    local hit = result.Instance
    if not hit then return false end
    if hit:IsDescendantOf(model) then return true end
    if character and hit:IsDescendantOf(character) then return true end
    return false
end
local function getAimPoint(camera)
    local mode = Config.AimbotTarget or "Auto"
    if camera then
        if mode == "Center" then
            return Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
        end
        if mode == "Cursor" then
            return UserInputService:GetMouseLocation()
        end
        if isMobile then
            return Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
        end
    end
    return UserInputService:GetMouseLocation()
end
local function getBestScreenTarget(maxDistance)
    local camera = Workspace.CurrentCamera
    if not camera then return nil, nil, nil end
    local aimPoint = getAimPoint(camera)
    local bestEnemy, bestPart, bestDist = nil, nil, maxDistance or 150
    for _, enemy in pairs(getAliveEnemies()) do
        local humanoid = getBestHumanoid(enemy)
        if humanoid and humanoid.Health > 0 then
            for _, hitbox in pairs(getHitboxes(enemy)) do
                local screenPos, onScreen = camera:WorldToViewportPoint(hitbox.Position)
                if onScreen and screenPos.Z > 0 then
                    local dx, dy = screenPos.X - aimPoint.X, screenPos.Y - aimPoint.Y
                    local dist = math.sqrt(dx * dx + dy * dy)
                    if dist < bestDist then
                        if not Config.AimbotWallCheck or isVisible(hitbox, enemy) then
                            bestDist = dist
                            bestPart = hitbox
                            bestEnemy = enemy
                        end
                    end
                end
            end
        end
    end
    return bestEnemy, bestPart, bestDist
end
local espObjects = {}
local espAccum = 0
local ESP_INTERVAL = 0.1
local drawingAvailable = false
pcall(function()
    if Drawing and Drawing.new then
        local test = Drawing.new("Line")
        if test then
            test:Remove()
            drawingAvailable = true
        end
    end
end)
local fovCircle
local function stopFovLoop()
    if fovCircle then
        fovCircle.Visible = false
    end
end
local function updateFovCircle()
    if not drawingAvailable then return end
    local active = (Config.Aimbot or Config.AutoShot) and Config.AimbotShowFOV
    if not active then
        if fovCircle then
            fovCircle.Visible = false
        end
        return
    end
    if not fovCircle then
        local gl, circle = pcall(function()
            return Drawing.new("Circle")
        end)
        if gl and circle then
            circle.Thickness = 1.5
            circle.NumSides = 60
            circle.Filled = false
            circle.Transparency = 0.6
            fovCircle = circle
            genv.DVN_FovCircle = circle
        end
    end
    if not fovCircle then return end
    fovCircle.Position = getAimPoint(Workspace.CurrentCamera)
    fovCircle.Radius = Config.AimbotFOV
    fovCircle.Color = Config.AimbotFOVColor or Color3.fromRGB(255, 255, 255)
    fovCircle.Visible = true
end
local oldFovCircle = genv.DVN_FovCircle
if oldFovCircle then
    pcall(function()
        oldFovCircle:Remove()
    end)
    genv.DVN_FovCircle = nil
end
hook_connection(RunService, "DVN_Fov", RunService.Heartbeat, updateFovCircle)
local function createESP(model)
    local existing = espObjects[model]
    if existing then return existing end
    local hrp = model:FindFirstChild("HumanoidRootPart") or getHitbox(model)
    if not hrp then return end
    local machine = isMachineEnemy(model)
    local color = Config.ESP_Color
    local obj = {}
    if Config.ESP_Chams then
        local highlight = Instance.new("Highlight")
        highlight.Name = "DVN_ESP"
        highlight.FillColor = machine and Color3.fromRGB(255, 100, 0) or color
        highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlight.FillTransparency = 0.4
        highlight.OutlineTransparency = 0
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Adornee = model
        highlight.Parent = model
        obj.highlight = highlight
    end
    if Config.ESP_Names or Config.ESP_Health or Config.ESP_Distance then
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "DVN_ESP_Info"
        billboard.Size = UDim2.new(0, 180, 0, 50)
        billboard.StudsOffset = Vector3.new(0, 3, 0)
        billboard.AlwaysOnTop = true
        billboard.Adornee = hrp
        billboard.Parent = model
        if Config.ESP_Names then
            local nameLabel = Instance.new("TextLabel")
            nameLabel.Name = "NameLabel"
            nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
            nameLabel.BackgroundTransparency = 1
            nameLabel.Text = (machine and "[MACHINE] " or "") .. model.Name
            nameLabel.TextColor3 = machine and Color3.fromRGB(255, 150, 0) or color
            nameLabel.TextSize = 14
            nameLabel.Font = Enum.Font.GothamBold
            nameLabel.TextStrokeTransparency = 0.5
            nameLabel.Parent = billboard
            obj.nameLabel = nameLabel
        end
        if Config.ESP_Health or Config.ESP_Distance then
            local infoLabel = Instance.new("TextLabel")
            infoLabel.Name = "InfoLabel"
            infoLabel.Size = UDim2.new(1, 0, 0.5, 0)
            infoLabel.Position = UDim2.new(0, 0, 0.5, 0)
            infoLabel.BackgroundTransparency = 1
            infoLabel.Text = ""
            infoLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            infoLabel.TextSize = 12
            infoLabel.Font = Enum.Font.Gotham
            infoLabel.TextStrokeTransparency = 0.5
            infoLabel.Parent = billboard
            obj.infoLabel = infoLabel
        end
        obj.billboard = billboard
        obj.adornee = hrp
    end
    if Config.ESP_Tracer and drawingAvailable then
        local gl, line = pcall(function()
            return Drawing.new("Line")
        end)
        if gl and line then
            line.Color = color
            line.Thickness = 1.5
            line.Transparency = 0.7
            line.Visible = false
            obj.tracer = line
        end
    end
    espObjects[model] = obj
    return obj
end
local function destroyESP(model)
    local obj = espObjects[model]
    if not obj then return end
    if obj.highlight then obj.highlight:Destroy() end
    if obj.billboard then obj.billboard:Destroy() end
    if obj.tracer then
        pcall(function()
            obj.tracer:Remove()
        end)
    end
    espObjects[model] = nil
end
local function getTracerOrigin(camera)
    if not camera then return Vector2.zero end
    local size = camera.ViewportSize
    local mode = Config.ESP_TracerOrigin or "Bottom Center"
    local x, y = size.X / 2, size.Y
    if mode == "Bottom Center" then
        x, y = size.X / 2, size.Y
    elseif mode == "Top Center" then
        x, y = size.X / 2, 0
    elseif mode == "Left Center" then
        x, y = 0, size.Y / 2
    elseif mode == "Right Center" then
        x, y = size.X, size.Y / 2
    elseif mode == "Bottom Left" then
        x, y = 0, size.Y
    elseif mode == "Bottom Right" then
        x, y = size.X, size.Y
    elseif mode == "Top Left" then
        x, y = 0, 0
    elseif mode == "Top Right" then
        x, y = size.X, 0
    elseif mode == "Center" then
        x, y = size.X / 2, size.Y / 2
    elseif mode == "Custom" then
        x = size.X * (Config.ESP_TracerX or 50) / 100
        y = size.Y * (Config.ESP_TracerY or 100) / 100
    end
    return Vector2.new(x, y)
end
local function updateESP(model, obj, myHRP, camera)
    local humanoid = getBestHumanoid(model)
    local hitbox = getHitbox(model)
    local health = humanoid and math.max(0, math.floor(humanoid.Health)) or 0
    local maxHealth = humanoid and math.floor(humanoid.MaxHealth) or 0
    local distance = (myHRP and hitbox) and math.floor((hitbox.Position - myHRP.Position).Magnitude) or 0
    if obj.billboard then
        local adornee = obj.billboard.Adornee
        if (not adornee or not adornee.Parent) and hitbox then
            obj.billboard.Adornee = hitbox
            obj.adornee = hitbox
        end
    end
    if obj.infoLabel then
        local text
        if Config.ESP_Health and Config.ESP_Distance then
            text = health .. " / " .. maxHealth .. "  |  " .. distance .. " studs"
        elseif Config.ESP_Health then
            text = health .. " / " .. maxHealth
        else
            text = distance .. " studs"
        end
        if obj.infoLabel.Text ~= text then
            obj.infoLabel.Text = text
        end
    end
    if obj.tracer then
        local visible = false
        if camera and hitbox then
            local screenPos, onScreen = camera:WorldToViewportPoint(hitbox.Position)
            if onScreen and screenPos.Z > 0 then
                obj.tracer.From = getTracerOrigin(camera)
                obj.tracer.To = Vector2.new(screenPos.X, screenPos.Y)
                obj.tracer.Visible = true
                visible = true
            end
        end
        if not visible then
            obj.tracer.Visible = false
        end
    end
end
local function espStep()
    local myHRP = getHRP()
    local camera = Workspace.CurrentCamera
    local enemies = getAliveEnemies()
    local alive = {}
    for _, enemy in pairs(enemies) do
        alive[enemy] = true
    end
    for model in pairs(espObjects) do
        if not alive[model] or not model.Parent then
            destroyESP(model)
        end
    end
    for _, enemy in pairs(enemies) do
        local obj = espObjects[enemy] or createESP(enemy)
        if obj then
            updateESP(enemy, obj, myHRP, camera)
        end
    end
end
local function toggleESP(enabled)
    Config.ESP_Enabled = enabled
    if enabled then
        if not is_connection_hooked(RunService, "DVN_ESP") then
            espAccum = 0
            hook_connection(RunService, "DVN_ESP", RunService.Heartbeat, function(dt)
                espAccum = espAccum + dt
                if espAccum < ESP_INTERVAL then return end
                espAccum = 0
                if not Config.ESP_Enabled then return end
                pcall(espStep)
            end)
        end
        pcall(espStep)
    else
        safeDisconnect(RunService, "DVN_ESP")
        local models = {}
        for model in pairs(espObjects) do
            table.insert(models, model)
        end
        for _, model in pairs(models) do
            destroyESP(model)
        end
    end
end
local function refreshESP()
    local models = {}
    for model in pairs(espObjects) do
        table.insert(models, model)
    end
    for _, model in pairs(models) do
        destroyESP(model)
    end
    if Config.ESP_Enabled then
        pcall(espStep)
    end
end
local killAuraAccum = 0
local function killAuraStep()
    local character = getCharacter()
    local humanoid = getHumanoidOf(character)
    local myHRP = getHRP(character)
    if not humanoid or not myHRP or humanoid.Health <= 0 then return end
    local closest = getClosestEnemy(Config.KillAuraRange)
    if not closest then return end
    local tool = findTool()
    if not tool then return end
    local target = getBestHumanoid(closest)
    if not target or target.Health <= 0 then return end
    if Config.BulletAssist and isMachineEnemy(closest) then
        local hitbox = getHitbox(closest)
        if hitbox then
            pcall(fireReplicateBullet, hitbox)
        end
    end
    for _, hitbox in pairs(getHitboxes(closest)) do
        pcall(fireVerifyHit, tool, target, hitbox, myHRP)
    end
end
local function toggleKillAura(enabled)
    Config.KillAura = enabled
    if enabled then
        if not is_connection_hooked(RunService, "DVN_KillAura") then
            killAuraAccum = 0
            hook_connection(RunService, "DVN_KillAura", RunService.Heartbeat, function(dt)
                killAuraAccum = killAuraAccum + dt
                local interval = math.max(0.05, Config.KillAuraDelay or 0.1)
                if killAuraAccum < interval then return end
                killAuraAccum = 0
                if not Config.KillAura then return end
                pcall(killAuraStep)
            end)
        end
    else
        safeDisconnect(RunService, "DVN_KillAura")
    end
end
local killAllRunning = false
local function toggleKillAll(enabled)
    Config.KillAll = enabled
    if enabled then
        if killAllRunning then return end
        killAllRunning = true
        task.spawn(function()
            while killAllRunning and Config.KillAll do
                pcall(function()
                    local character = getCharacter()
                    local humanoid = getHumanoidOf(character)
                    local myHRP = getHRP(character)
                    if not humanoid or not myHRP or humanoid.Health <= 0 then return end
                    local tool = findTool()
                    if not tool then return end
                    for _, enemy in pairs(getAliveEnemies()) do
                        if not killAllRunning then break end
                        local hitboxes = getHitboxes(enemy)
                        local humanoids = getAllHumanoids(enemy)
                        if #hitboxes > 0 and #humanoids > 0 then
                            for _, hitbox in pairs(hitboxes) do
                                if not killAllRunning then break end
                                for _, hum in pairs(humanoids) do
                                    if not killAllRunning then break end
                                    local realHum = getRealHumanoid(hum)
                                    if realHum and realHum.Health > 0 then
                                        local oldHealth = realHum.Health
                                        fireVerifyHit(tool, realHum, hitbox, myHRP)
                                        task.wait(0.05)
                                        if realHum.Health < oldHealth then
                                            break
                                        end
                                    end
                                end
                            end
                        end
                        task.wait(math.clamp(Config.KillAllInterval or 0.3, 0.05, 5))
                    end
                end)
                task.wait(0.1)
            end
            killAllRunning = false
        end)
    else
        killAllRunning = false
    end
end
local lastAimFire = 0
local silentAimHooked = false
local canCheckCaller = type(checkcaller) == "function"
local function installSilentAimHook()
    if silentAimHooked then return end
    if genv.DVN_SilentHooked then
        silentAimHooked = true
        return
    end
    local remote = findReplicateBullet()
    if not remote then
        task.delay(2, function()
            if not silentAimHooked and Config.Aimbot and Config.AimbotMode == "Silent" then
                installSilentAimHook()
            end
        end)
        return
    end
    local mtSilent = getrawmetatable(ugc)
    local oldReadonlySilent = isreadonly(mtSilent)
    setreadonly(mtSilent, false)
    local oldNamecallSilent = mtSilent.__namecall
    mtSilent.__namecall = newcclosure(function(self, ...)
        if self == remote
            and getnamecallmethod() == "FireServer"
            and (not canCheckCaller or not checkcaller())
            and Config.Aimbot
            and Config.AimbotMode == "Silent" then
            local args = {...}
            local origin = args[1]
            if typeof(origin) == "Vector3" then
                local _, targetPart = getBestScreenTarget(Config.AimbotFOV)
                if targetPart then
                    local direction = targetPart.Position - origin
                    if direction.Magnitude > 0.001 then
                        args[2] = direction.Unit
                        return oldNamecallSilent(self, table.unpack(args))
                    end
                end
            end
        end
        return oldNamecallSilent(self, ...)
    end)
    setreadonly(mtSilent, oldReadonlySilent)
    silentAimHooked = true
    genv.DVN_SilentHooked = true
end
local function startAimbot()
    if is_connection_hooked(RunService, "DVN_Aimbot") then return end
    Config.Aimbot = true
    if Config.AimbotMode == "Silent" then
        installSilentAimHook()
    end
    hook_connection(RunService, "DVN_Aimbot", RunService.Heartbeat, function()
        if not Config.Aimbot then return end
        if Config.AimbotMode ~= "VerifyHit" then return end
        if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then return end
        local now = os.clock()
        if now - lastAimFire < Config.AimbotFireRate then return end
        lastAimFire = now
        local character = getCharacter()
        local humanoid = getHumanoidOf(character)
        local myHRP = getHRP(character)
        if not humanoid or not myHRP or humanoid.Health <= 0 then return end
        local tool = findTool()
        if not tool or not isGunTool(tool) then return end
        local bestEnemy = getBestScreenTarget(Config.AimbotFOV)
        if not bestEnemy then return end
        local realHumanoid = getBestHumanoid(bestEnemy)
        if not realHumanoid or realHumanoid.Health <= 0 then return end
        for _, hitbox in pairs(getHitboxes(bestEnemy)) do
            pcall(fireVerifyHit, tool, realHumanoid, hitbox, myHRP)
        end
    end)
end
local function stopAimbot()
    Config.Aimbot = false
    safeDisconnect(RunService, "DVN_Aimbot")
    stopFovLoop()
end
local autoAccum = 0
local function autoCombatStep()
    local character = getCharacter()
    local humanoid = getHumanoidOf(character)
    local myHRP = getHRP(character)
    if not humanoid or not myHRP or humanoid.Health <= 0 then return end
    local tool = findTool()
    if not tool or not tool:FindFirstChild("VerifyHit") then return end
    if Config.AutoMelee and not isGunTool(tool) then
        local closest, distance = getClosestEnemy(Config.AutoMeleeRange)
        if not closest or not distance or distance > Config.AutoMeleeRange then return end
        local target = getBestHumanoid(closest)
        if not target or target.Health <= 0 then return end
        for _, hitbox in pairs(getHitboxes(closest)) do
            pcall(fireVerifyHit, tool, target, hitbox, myHRP)
        end
        return
    end
    if Config.AutoShot and isGunTool(tool) then
        if Config.AutoShotMode == "While Aiming" and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
            return
        end
        local enemy = getBestScreenTarget(Config.AimbotFOV)
        if not enemy then return end
        local target = getBestHumanoid(enemy)
        if not target or target.Health <= 0 then return end
        for _, hitbox in pairs(getHitboxes(enemy)) do
            pcall(fireVerifyHit, tool, target, hitbox, myHRP)
        end
    end
end
local function refreshAutoCombat()
    if not Config.AutoShot and not Config.AutoMelee then
        safeDisconnect(RunService, "DVN_AutoCombat")
        autoAccum = 0
        return
    end
    if not is_connection_hooked(RunService, "DVN_AutoCombat") then
        autoAccum = 0
        hook_connection(RunService, "DVN_AutoCombat", RunService.Heartbeat, function(dt)
            autoAccum = autoAccum + dt
            local delay = math.max(0.05, Config.AutoDelay or 0.1)
            if autoAccum < delay then return end
            autoAccum = 0
            if not Config.AutoShot and not Config.AutoMelee then return end
            pcall(autoCombatStep)
        end)
    end
end
local Window = WindUI:CreateWindow{
    Title = GameName..": "..this.version,
    Icon = "moon",
    Author = "artsynia, fxengif",
    Folder = "DummiesVsNoobs-Yuri",
    Size = UDim2.fromOffset(520, 420),
    Theme = "Dark",
    ToggleKey = Enum.KeyCode.RightShift,
    Transparency = true,
    Resizable = true,
    SideBarWidth = 180,
    OpenButton = {
        Title = "Open UI",
        Icon = "monitor",
        CornerRadius = UDim.new(0, 15),
        StrokeThickness = 2,
        Color = ColorSequence.new(
            Color3.fromHex("#ffffff"),
            Color3.fromHex("#a2a0a0")
        ),
        OnlyMobile = false,
        Enabled = true,
        Draggable = true,
    },
}
local Tabs = {
    Combat = Window:Tab{
        Title = "Combat",
        Icon = "crosshair",
    },
    ESP = Window:Tab{
        Title = "ESP & Kills",
        Icon = "eye",
    },
    Misc = Window:Tab{
        Title = "Misc",
        Icon = "settings",
    },
    Overview = Window:Tab{
        Title = "Overview",
        Icon = "info",
    },
}
Tabs.Combat:Select()
Tabs.Combat:Section({Title = "Damage"})
Tabs.Combat:Toggle({
    Title = "Damage Multiplier",
    Desc = "Re-fires VerifyHit extra times per hit",
    Value = Config.DamageEnabled,
    Callback = function(state)
        Config.DamageEnabled = state
        genv.multiplier = state
    end,
})
Tabs.Combat:Slider({
    Title = "Multiplier Amount",
    Desc = "How many extra times to fire per hit",
    Step = 1,
    Value = {
        Min = 2,
        Max = 20,
        Default = Config.DamageMultiplier,
    },
    Callback = function(value)
        Config.DamageMultiplier = value
        genv.multiplytimes = value
    end,
})
Tabs.Combat:Section({Title = "Aimbot"})
Tabs.Combat:Toggle({
    Title = "Aimbot",
    Desc = "Fires VerifyHit when an enemy is near your cursor (works in third person)",
    Value = Config.Aimbot,
    Callback = function(state)
        Config.Aimbot = state
        if state then
            startAimbot()
        else
            stopAimbot()
        end
    end,
})
Tabs.Combat:Dropdown({
    Title = "Aimbot Mode",
    Desc = "VerifyHit = remote hits (safe), Silent = redirects your real bullets",
    Value = Config.AimbotMode,
    Values = {"VerifyHit", "Silent"},
    Callback = function(value)
        Config.AimbotMode = value
        if value == "Silent" and Config.Aimbot then
            installSilentAimHook()
        end
    end,
})
Tabs.Combat:Dropdown({
    Title = "Aim Target",
    Desc = "Auto = center on mobile, cursor on PC. Center = screen center (first person). Cursor = follows your mouse (third person)",
    Value = Config.AimbotTarget,
    Values = {"Auto", "Center", "Cursor"},
    Callback = function(value)
        Config.AimbotTarget = value
    end,
})
Tabs.Combat:Slider({
    Title = "FOV (pixels)",
    Desc = "Radius of the circle around your cursor",
    Step = 10,
    Value = {
        Min = 50,
        Max = 500,
        Default = Config.AimbotFOV,
    },
    Callback = function(value)
        Config.AimbotFOV = value
    end,
})
Tabs.Combat:Slider({
    Title = "Fire Rate Limit",
    Desc = "Minimum seconds between aimbot shots",
    Step = 0.05,
    Value = {
        Min = 0.05,
        Max = 1,
        Default = Config.AimbotFireRate,
    },
    Callback = function(value)
        Config.AimbotFireRate = value
    end,
})
Tabs.Combat:Toggle({
    Title = "Wall Check",
    Desc = "Only target enemies you can actually see (slower)",
    Value = Config.AimbotWallCheck,
    Callback = function(state)
        Config.AimbotWallCheck = state
    end,
})
Tabs.Combat:Toggle({
    Title = "Show FOV Circle",
    Desc = "Draws the FOV radius around your cursor",
    Value = Config.AimbotShowFOV,
    Callback = function(state)
        Config.AimbotShowFOV = state
    end,
})
pcall(function()
    Tabs.Combat:Colorpicker({
        Title = "FOV Circle Color",
        Default = Config.AimbotFOVColor,
        Callback = function(color)
            Config.AimbotFOVColor = color
        end,
    })
end)
Tabs.Combat:Section({Title = "Auto Shot & Melee"})
Tabs.Combat:Toggle({
    Title = "Auto Shot",
    Desc = "Fires your gun automatically when an enemy is in the FOV",
    Value = Config.AutoShot,
    Callback = function(state)
        Config.AutoShot = state
        refreshAutoCombat()
    end,
})
Tabs.Combat:Dropdown({
    Title = "Auto Shot When",
    Desc = "In FOV = always, While Aiming = only when holding right mouse",
    Value = Config.AutoShotMode,
    Values = {"In FOV", "While Aiming"},
    Callback = function(value)
        Config.AutoShotMode = value
    end,
})
Tabs.Combat:Toggle({
    Title = "Auto Melee",
    Desc = "Swings your melee tool automatically when an enemy is close",
    Value = Config.AutoMelee,
    Callback = function(state)
        Config.AutoMelee = state
        refreshAutoCombat()
    end,
})
Tabs.Combat:Slider({
    Title = "Melee Range",
    Desc = "How close an enemy must be before auto melee swings",
    Step = 1,
    Value = {
        Min = 5,
        Max = 15,
        Default = Config.AutoMeleeRange,
    },
    Callback = function(value)
        Config.AutoMeleeRange = value
    end,
})
Tabs.Combat:Slider({
    Title = "Auto Delay",
    Desc = "Seconds between automatic gun shots or melee swings",
    Step = 0.05,
    Value = {
        Min = 0.05,
        Max = 1,
        Default = Config.AutoDelay,
    },
    Callback = function(value)
        Config.AutoDelay = value
    end,
})
Tabs.Combat:Toggle({
    Title = "Bullet Remote Assist",
    Desc = "Kill Aura also fires ReplicateBullet at machines (useful vs high HP)",
    Value = Config.BulletAssist,
    Callback = function(state)
        Config.BulletAssist = state
    end,
})
Tabs.Combat:Section({Title = "Enemy Detection"})
Tabs.Combat:Dropdown({
    Title = "Search Mode",
    Desc = "Fast/Smart = GetChildren, Deep = GetDescendants (slower)",
    Value = Config.DeepFind and "Deep" or "Fast/Smart",
    Values = {"Fast/Smart", "Deep"},
    Callback = function(value)
        Config.DeepFind = (value == "Deep")
    end,
})
Tabs.Combat:Section({Title = "Gun Mods"})
Tabs.Combat:Dropdown({
    Title = "Gun Mod Mode",
    Desc = "Attr = set attributes, Hook = block VerifyFire/VerifyReload",
    Value = Config.GunModMode,
    Values = {"Attr", "Hook"},
    Callback = function(value)
        Config.GunModMode = value
        refreshGunMods()
    end,
})
local function gunModToggleCallback(key)
    return function(state)
        Config[key] = state
        refreshGunMods()
    end
end
Tabs.Combat:Toggle({
    Title = "Infinite Ammo",
    Desc = "Keeps ammo and mags full",
    Value = Config.InfiniteAmmo,
    Callback = gunModToggleCallback("InfiniteAmmo"),
})
Tabs.Combat:Slider({
    Title = "Ammo Amount",
    Desc = "1 = normal clip size, 10 = ten times the clip size and mags",
    Step = 1,
    Value = {
        Min = 1,
        Max = 10,
        Default = Config.InfiniteAmmoValue,
    },
    Callback = function(value)
        Config.InfiniteAmmoValue = value
        refreshGunMods()
    end,
})
Tabs.Combat:Toggle({
    Title = "No Reload",
    Desc = "Instant reload speed",
    Value = Config.NoReload,
    Callback = function(state)
        Config.NoReload = state
        if not state then
            pcall(function()
                local character = getCharacter()
                if character then
                    character:SetAttribute("ReloadSpeedPercent", 1)
                end
            end)
        end
        refreshGunMods()
    end,
})
Tabs.Combat:Slider({
    Title = "Reload Speed",
    Desc = "10 = very slow, 100 = instant reload",
    Step = 1,
    Value = {
        Min = 10,
        Max = 100,
        Default = Config.ReloadSpeedValue,
    },
    Callback = function(value)
        Config.ReloadSpeedValue = value
        refreshGunMods()
    end,
})
Tabs.Combat:Toggle({
    Title = "Rapid Fire",
    Desc = "Raises weapon fire rate",
    Value = Config.RapidFire,
    Callback = function(state)
        Config.RapidFire = state
        if not state then
            restoreAttributes({"Firerate", "Cooldown", "ShotCooldown"})
        end
        refreshGunMods()
    end,
})
Tabs.Combat:Slider({
    Title = "Fire Rate",
    Desc = "1 = very slow, 999 = maximum fire rate",
    Step = 1,
    Value = {
        Min = 1,
        Max = 999,
        Default = Config.RapidFireValue,
    },
    Callback = function(value)
        Config.RapidFireValue = value
        refreshGunMods()
    end,
})
Tabs.Combat:Toggle({
    Title = "No Spread",
    Desc = "Reduces weapon spread",
    Value = Config.GunNoSpread,
    Callback = function(state)
        Config.GunNoSpread = state
        if not state then
            restoreAttributes({"Spread", "MaxSpread", "MinSpread"})
        end
        refreshGunMods()
    end,
})
Tabs.Combat:Slider({
    Title = "Spread Removal",
    Desc = "0 = normal spread, 100 = zero spread",
    Step = 5,
    Value = {
        Min = 0,
        Max = 100,
        Default = Config.GunNoSpreadValue,
    },
    Callback = function(value)
        Config.GunNoSpreadValue = value
        refreshGunMods()
    end,
})
Tabs.Combat:Toggle({
    Title = "No Recoil",
    Desc = "Reduces weapon recoil",
    Value = Config.GunNoRecoil,
    Callback = function(state)
        Config.GunNoRecoil = state
        if not state then
            restoreAttributes({"Recoil", "RecoilMult", "CamRecoil"})
        end
        refreshGunMods()
    end,
})
Tabs.Combat:Slider({
    Title = "Recoil Removal",
    Desc = "0 = normal recoil, 100 = zero recoil",
    Step = 5,
    Value = {
        Min = 0,
        Max = 100,
        Default = Config.GunNoRecoilValue,
    },
    Callback = function(value)
        Config.GunNoRecoilValue = value
        refreshGunMods()
    end,
})
Tabs.Combat:Section({Title = "Movement"})
Tabs.Combat:Toggle({
    Title = "Speed Boost",
    Desc = "Increases walk speed",
    Value = Config.SpeedEnabled,
    Callback = function(state)
        Config.SpeedEnabled = state
        applySpeed()
    end,
})
Tabs.Combat:Slider({
    Title = "Speed Multiplier",
    Step = 0.1,
    Value = {
        Min = 1,
        Max = 5,
        Default = Config.SpeedBoost,
    },
    Callback = function(value)
        Config.SpeedBoost = value
        if Config.SpeedEnabled then
            applySpeed()
        end
    end,
})
Tabs.Combat:Toggle({
    Title = "Lock WalkSpeed",
    Desc = "Prevents the game from resetting your speed",
    Value = Config.SpeedLock,
    Callback = function(state)
        if state then
            startSpeedLock()
        else
            stopSpeedLock()
        end
    end,
})
Tabs.Combat:Toggle({
    Title = "TP Walk",
    Desc = "Teleport-based movement (bypasses speed checks)",
    Value = Config.TPWalk,
    Callback = function(state)
        Config.TPWalk = state
        if state then
            startTPWalk()
        else
            stopTPWalk()
        end
    end,
})
Tabs.Combat:Slider({
    Title = "TP Walk Speed",
    Step = 1,
    Value = {
        Min = 1,
        Max = 20,
        Default = Config.TPWalkSpeed,
    },
    Callback = function(value)
        Config.TPWalkSpeed = value
    end,
})
Tabs.Combat:Section({Title = "Jump"})
Tabs.Combat:Toggle({
    Title = "Jump Power",
    Desc = "Increases jump height",
    Value = Config.JumpPowerEnabled,
    Callback = function(state)
        Config.JumpPowerEnabled = state
        applyJumpPower()
    end,
})
Tabs.Combat:Slider({
    Title = "Jump Power Value",
    Step = 10,
    Value = {
        Min = 50,
        Max = 300,
        Default = Config.JumpPower,
    },
    Callback = function(value)
        Config.JumpPower = value
        if Config.JumpPowerEnabled then
            applyJumpPower()
        end
    end,
})
Tabs.Combat:Toggle({
    Title = "Lock Jump Power",
    Desc = "Keeps your JumpPower set when the game changes it",
    Value = Config.JumpPowerLock,
    Callback = function(state)
        if state then
            startJumpPowerLock()
        else
            stopJumpPowerLock()
        end
    end,
})
Tabs.Combat:Section({Title = "Fly"})
Tabs.Combat:Toggle({
    Title = "Fly",
    Desc = isMobile and "Move with your joystick, tilt the camera up/down to change altitude" or "WASD + Space/Ctrl to fly, camera-relative",
    Value = Config.Fly,
    Callback = function(state)
        if state then
            startFly()
        else
            stopFly()
        end
    end,
})
Tabs.Combat:Slider({
    Title = "Fly Speed",
    Step = 5,
    Value = {
        Min = 20,
        Max = 200,
        Default = Config.FlySpeed,
    },
    Callback = function(value)
        Config.FlySpeed = value
    end,
})
if isMobile then
    Tabs.Combat:Paragraph({
        Title = "Mobile Fly",
        Desc = "Fly uses your normal joystick. Move the joystick to fly, and tilt the camera up or down to change altitude.",
    })
end
Tabs.Combat:Section({Title = "Misc"})
Tabs.Combat:Toggle({
    Title = "Infinite Jump",
    Desc = "Jump in mid-air at any time",
    Value = Config.InfJump,
    Callback = function(state)
        if state then
            startInfJump()
        else
            stopInfJump()
        end
    end,
})
Tabs.Combat:Section({Title = "Settings"})
Tabs.Combat:Keybind({
    Title = "Toggle UI Key",
    Desc = "Press to open/close the menu",
    Value = "RightShift",
    Callback = function(value)
        local gl, code = pcall(function()
            return Enum.KeyCode[value]
        end)
        if gl and code then
            Window:SetToggleKey(code)
        end
    end,
})
Tabs.ESP:Section({Title = "Enemy ESP"})
Tabs.ESP:Toggle({
    Title = "Enable ESP",
    Desc = "Name + health + distance for all enemies",
    Value = Config.ESP_Enabled,
    Callback = function(state)
        toggleESP(state)
    end,
})
pcall(function()
    Tabs.ESP:Colorpicker({
        Title = "ESP Color",
        Default = Config.ESP_Color,
        Callback = function(color)
            Config.ESP_Color = color
            refreshESP()
        end,
    })
end)
Tabs.ESP:Toggle({
    Title = "Show Names",
    Desc = "Enemy name above their head",
    Value = Config.ESP_Names,
    Callback = function(state)
        Config.ESP_Names = state
        refreshESP()
    end,
})
Tabs.ESP:Toggle({
    Title = "Show Health",
    Desc = "Current / max health",
    Value = Config.ESP_Health,
    Callback = function(state)
        Config.ESP_Health = state
        refreshESP()
    end,
})
Tabs.ESP:Toggle({
    Title = "Show Distance",
    Desc = "Distance from you in studs",
    Value = Config.ESP_Distance,
    Callback = function(state)
        Config.ESP_Distance = state
        refreshESP()
    end,
})
Tabs.ESP:Toggle({
    Title = "Chams",
    Desc = "Highlight box through walls",
    Value = Config.ESP_Chams,
    Callback = function(state)
        Config.ESP_Chams = state
        refreshESP()
    end,
})
Tabs.ESP:Toggle({
    Title = "Tracers",
    Desc = "Line from a screen origin to each enemy",
    Value = Config.ESP_Tracer,
    Callback = function(state)
        Config.ESP_Tracer = state
        refreshESP()
    end,
})
Tabs.ESP:Dropdown({
    Title = "Tracer Origin",
    Desc = "Where tracer lines start on screen",
    Value = Config.ESP_TracerOrigin,
    Values = {
        "Bottom Center",
        "Top Center",
        "Left Center",
        "Right Center",
        "Bottom Left",
        "Bottom Right",
        "Top Left",
        "Top Right",
        "Center",
        "Custom",
    },
    Callback = function(value)
        Config.ESP_TracerOrigin = value
        refreshESP()
    end,
})
Tabs.ESP:Slider({
    Title = "Custom Origin X (%)",
    Desc = "Percent of screen width for the Custom origin",
    Step = 1,
    Value = {
        Min = 0,
        Max = 100,
        Default = Config.ESP_TracerX,
    },
    Callback = function(value)
        Config.ESP_TracerX = value
        refreshESP()
    end,
})
Tabs.ESP:Slider({
    Title = "Custom Origin Y (%)",
    Desc = "Percent of screen height for the Custom origin",
    Step = 1,
    Value = {
        Min = 0,
        Max = 100,
        Default = Config.ESP_TracerY,
    },
    Callback = function(value)
        Config.ESP_TracerY = value
        refreshESP()
    end,
})
Tabs.ESP:Section({Title = "Kill Aura"})
Tabs.ESP:Toggle({
    Title = "Kill Aura",
    Desc = "Auto-hits the closest enemy in range",
    Value = Config.KillAura,
    Callback = function(state)
        toggleKillAura(state)
    end,
})
Tabs.ESP:Slider({
    Title = "Aura Range (studs)",
    Step = 5,
    Value = {
        Min = 10,
        Max = 500,
        Default = Config.KillAuraRange,
    },
    Callback = function(value)
        Config.KillAuraRange = value
    end,
})
Tabs.ESP:Slider({
    Title = "Hit Interval (seconds)",
    Desc = "Lower = faster hits, higher = fewer remote calls",
    Step = 0.05,
    Value = {
        Min = 0.05,
        Max = 1,
        Default = Config.KillAuraDelay,
    },
    Callback = function(value)
        Config.KillAuraDelay = value
    end,
})
Tabs.ESP:Section({Title = "Kill All"})
Tabs.ESP:Toggle({
    Title = "Kill All (Loop)",
    Desc = "Fires VerifyHit at every enemy",
    Value = Config.KillAll,
    Callback = function(state)
        toggleKillAll(state)
    end,
})
Tabs.ESP:Input({
    Title = "Kill All Delay",
    Desc = "Seconds between each enemy",
    Value = tostring(Config.KillAllInterval),
    Type = "Input",
    Placeholder = "0.3",
    Callback = function(input)
        local num = tonumber(input)
        if num then
            Config.KillAllInterval = math.clamp(num, 0.05, 5)
        end
    end,
})
Tabs.ESP:Button({
    Title = "Kill All (Once)",
    Desc = "One-shot clear, then restores your previous Kill All state",
    Callback = function()
        task.spawn(function()
            local wasEnabled = Config.KillAll
            toggleKillAll(true)
            task.wait(5)
            if not wasEnabled then
                toggleKillAll(false)
            end
        end)
    end,
})
Tabs.Misc:Section({Title = "World"})
Tabs.Misc:Toggle({
    Title = "Fullbright",
    Desc = "Max brightness, no shadows",
    Value = Config.Fullbright,
    Callback = function(state)
        toggleFullbright(state)
    end,
})
Tabs.Misc:Toggle({
    Title = "No Fog",
    Desc = "Removes all fog and atmospheric density",
    Value = Config.NoFog,
    Callback = function(state)
        toggleNoFog(state)
    end,
})
Tabs.Misc:Section({Title = "Interaction"})
Tabs.Misc:Toggle({
    Title = "Instant Prompts",
    Desc = "All proximity prompts activate instantly",
    Value = Config.InstantPrompts,
    Callback = function(state)
        toggleInstantPrompts(state)
    end,
})
Tabs.Misc:Toggle({
    Title = "Auto Pickup",
    Desc = "Automatically fires nearby proximity prompts",
    Value = Config.AutoPickup,
    Callback = function(state)
        toggleAutoPickup(state)
    end,
})
Tabs.Misc:Section({Title = "Movement"})
Tabs.Misc:Toggle({
    Title = "NoClip",
    Desc = "Walk through walls and objects",
    Value = Config.NoClip,
    Callback = function(state)
        toggleNoClip(state)
    end,
})
Tabs.Misc:Toggle({
    Title = "Spin Bot",
    Desc = "Spins your character automatically",
    Value = Config.SpinBot,
    Callback = function(state)
        toggleSpinBot(state)
    end,
})
Tabs.Misc:Slider({
    Title = "Spin Speed",
    Step = 5,
    Value = {
        Min = 5,
        Max = 100,
        Default = Config.SpinSpeed,
    },
    Callback = function(value)
        Config.SpinSpeed = value
    end,
})
Tabs.Overview:Section({Title = "Executor Info"})
local function getExecutorName()
    local env = getgenv()
    for _, name in ipairs({"identifyexecutor", "getexecutorname", "getexecutor"}) do
        local fn = env[name]
        if type(fn) == "function" then
            local gl, result = pcall(fn)
            if gl and type(result) == "string" and result ~= "" then
                return result
            end
        end
    end
    return "Unknown"
end
local function getIdentityLevel()
    local env = getgenv()
    for _, name in ipairs({"getidentity", "getthreadidentity", "getidentitylevel"}) do
        local fn = env[name]
        if type(fn) == "function" then
            local gl, value = pcall(fn)
            if gl and value ~= nil then
                return tostring(value)
            end
        end
    end
    if env.syn and type(env.syn.get_identity) == "function" then
        local gl, value = pcall(env.syn.get_identity)
        if gl and value ~= nil then
            return tostring(value)
        end
    end
    return "Unknown"
end
local function hasFunction(name)
    local env = getgenv()
    if type(env[name]) == "function" then return "Yes" end
    if env.syn and type(env.syn[name]) == "function" then return "Yes" end
    return "No"
end
local function buildOverviewText()
    local platformName = "Unknown"
    pcall(function()
        platformName = tostring(UserInputService:GetPlatform()):gsub("Enum.Platform.", "")
    end)
    local lines = {
        "Executor: " .. getExecutorName(),
        "Identity: " .. getIdentityLevel(),
        "Platform: " .. platformName,
        "Mobile: " .. (isMobile and "Yes" or "No"),
        "Game: " .. GameName .. ": " .. tostring(ugc.GameId) .. " / " .. tostring(ugc.PlaceId),
        "Namecall: " .. hasFunction("getrawmetatable"),
        "Fully Support: " .. tostring(drawingAvailable),
    }
    return table.concat(lines, "\n")
end
local overviewParagraph = Tabs.Overview:Paragraph({
    Title = "Current Session", Desc = buildOverviewText()
})
Tabs.Overview:Button({
    Title = "Refresh",
    Desc = "Re-check executor and identity",
    Callback = function()
        overviewParagraph:SetDesc(buildOverviewText())
    end,
})
Tabs.Overview:Section({Title = "Credits"})
Tabs.Overview:Paragraph({Title = "Project", Desc = "Script: " .. this.version .. "\nAnthor: " .. table.concat(this.author, ", ") .. "\nWindUI: " .. tostring(WindUI.Version)})
task.spawn(function()
    if Config.SpeedEnabled then applySpeed() end
    if Config.JumpPowerEnabled then applyJumpPower() end
    if Config.NoClip then toggleNoClip(true) end
    if Config.InstantPrompts then toggleInstantPrompts(true) end
    if Config.AutoPickup then toggleAutoPickup(true) end
    if Config.Fullbright or Config.NoFog then refreshLightingState() end
    if Config.SpinBot then toggleSpinBot(true) end
    if Config.SpeedLock then startSpeedLock() end
    if Config.TPWalk then startTPWalk() end
    if Config.JumpPowerLock then startJumpPowerLock() end
    if Config.Fly then startFly() end
    if Config.InfJump then startInfJump() end
    if Config.Aimbot then startAimbot() end
    if Config.AutoShot or Config.AutoMelee then refreshAutoCombat() end
    if Config.KillAura then toggleKillAura(true) end
    if Config.KillAll then toggleKillAll(true) end
    if Config.ESP_Enabled then toggleESP(true) end
    if anyGunModEnabled() then refreshGunMods() end
end)
