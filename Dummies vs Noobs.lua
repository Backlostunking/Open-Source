--[[
    comment by fxengif: テストや改変、ご自由にどうぞ！
    comment by artsynia: feel free to test and modify!
]]
local function c_caller(valueType, value, shouldCall, ...)
    if type(value) == valueType then
        if shouldCall then
            local success, result = pcall(value)
            if success then
                return result
            end
            return
        end
        return value
    end
    return ...
end
local typeofValue = (type(typeof) == "function" and typeof) or type
local function c_type(expectedType, value, useTypeof)
    local checker = useTypeof and typeofValue or type
    return checker(value) == expectedType
end
local function safeIndex(object, key)
    if object == nil then return end
    local success, value = pcall(function()
        return object[key]
    end)
    if success then
        return value
    end
    return nil
end
local getgenvFunction = c_caller("function", getgenv, false, nil)
local Genv = getgenvFunction and c_caller("function", getgenvFunction, true, nil) or nil
if type(Genv) ~= "table" then
    Genv = _G
end
if type(Genv) ~= "table" then
    Genv = {}
end
local function executorFunction(name, fallback)
    local value = safeIndex(Genv, name)
    if type(value) ~= "function" then
        value = safeIndex(_G, name)
    end
    if type(value) == "function" then
        return value
    end
    return fallback
end
local function nestedExecutorFunction(tableName, key)
    local tbl = safeIndex(Genv, tableName)
    if type(tbl) ~= "table" then
        tbl = safeIndex(_G, tableName)
    end
    if type(tbl) ~= "table" then
        return nil
    end
    local fn = safeIndex(tbl, key)
    if type(fn) == "function" then
        return fn
    end
    return nil
end
local loadChunk = executorFunction("loadstring") or executorFunction("load") or loadstring or load
local requestFunction = executorFunction("http_request") or executorFunction("request") or http_request or request
if not requestFunction then requestFunction = nestedExecutorFunction("syn", "request") or nestedExecutorFunction("http", "request") or nestedExecutorFunction("fluxus", "request") end
local realNewcclosure = (type(newcclosure) == "function" and newcclosure) or executorFunction("newcclosure")
local newcclosure = realNewcclosure or function(fn) return fn end
local cloneref = executorFunction("cloneref") or executorFunction("clonereference") or cloneref
local hookRaw = {
    getrawmetatable = (type(getrawmetatable) == "function" and getrawmetatable) or executorFunction("getrawmetatable"),
    isreadonly = (type(isreadonly) == "function" and isreadonly) or executorFunction("isreadonly"),
    setreadonly = (type(setreadonly) == "function" and setreadonly) or executorFunction("setreadonly"),
    getnamecallmethod = (type(getnamecallmethod) == "function" and getnamecallmethod) or executorFunction("getnamecallmethod"),
    checkcaller = (type(checkcaller) == "function" and checkcaller) or executorFunction("checkcaller"),
    newcclosure = realNewcclosure,
}
local ugc = game or Game
if not ugc:IsLoaded() then
    local loadSuccess = pcall(function()
        ugc:Load()
        ugc.Loaded:Wait()
    end)
    if not loadSuccess then
        repeat task.wait() until ugc:IsLoaded()
    end
end
local serviceCache = type(Genv.DVN_Services) == "table" and Genv.DVN_Services or {}
Genv.DVN_Services = serviceCache
local function GetSafeService(serviceName, skipClone)
    if type(serviceName) ~= "string" or serviceName == "" then return end
    local cached = serviceCache[serviceName]
    if cached then
        return cached
    end
    local service
    local success, result = pcall(function() return ugc:GetService(serviceName) end)
    if success and result then
        service = result
    end
    if not service then
        success, result = pcall(function() return ugc.FindService(ugc, serviceName) end)
        if success and result then
            service = result
        end
    end
    if not service then
        success, result = pcall(function() return ugc.service(ugc, serviceName) end)
        if success and result then
            service = result
        end
    end
    if not service then
        success, result = pcall(function() return ugc[serviceName] end)
        if success and result then
            service = result
        end
    end
    if service and not skipClone and type(cloneref) == "function" then
        local cloneSuccess, cloned = pcall(cloneref, service)
        if cloneSuccess and cloned then
            service = cloned
        end
    end
    if service then
        serviceCache[serviceName] = service
    end
    return service
end
local function callValidFunc(object, key, ...)
    if object == nil then
        return false, "invalid object"
    end
    local method = safeIndex(object, key)
    if type(method) ~= "function" then
        return false, "invalid method"
    end
    local args = table.pack(...)
    local success, result = pcall(function()
        return method(object, table.unpack(args, 1, args.n))
    end)
    if success then
        return true, result
    end
    return false, result
end
local function notifyLoadError(url, message)
    local text = tostring(message or "unknown error")
    pcall(function()
        local StarterGui = GetSafeService("StarterGui")
        if StarterGui and type(safeIndex(StarterGui, "SetCore")) == "function" then
            StarterGui:SetCore("SendNotification", {
                Title = "DVN Script Error",
                Text = text,
                Duration = 8,
            })
        end
    end)
    warn("[DVN] " .. tostring(url) .. " -> " .. text)
end
local function fetchRawUrl(url)
    local attempts = {}
    if type(safeIndex(ugc, "HttpGet")) == "function" then
        table.insert(attempts, function()
            return ugc:HttpGet(url)
        end)
    end
    if type(safeIndex(ugc, "HttpGetAsync")) == "function" then
        table.insert(attempts, function()
            return ugc:HttpGetAsync(url)
        end)
    end
    if type(requestFunction) == "function" then
        table.insert(attempts, function()
            local response = requestFunction({Url = url, Method = "GET"})
            if type(response) == "string" then
                return response
            end
            if type(response) == "table" then
                local body = safeIndex(response, "Body") or safeIndex(response, "body")
                if type(body) == "string" then
                    return body
                end
            end
            return nil
        end)
    end
    local lastError = "no HTTP method available"
    for _, attempt in ipairs(attempts) do
        local success, result = pcall(attempt)
        if success and type(result) == "string" and #result > 0 then
            return result
        end
        lastError = success and "empty response" or result
    end
    return nil, lastError
end
local function RequestLoadRawHttp(url, shouldLoad, extraArg, silentNotify)
    local raw, fetchError = fetchRawUrl(url)
    if type(raw) ~= "string" or raw == "" then
        if not silentNotify then
            notifyLoadError(url, fetchError or "failed to fetch")
        end
        return nil
    end
    if not shouldLoad then
        return raw
    end
    if type(loadChunk) ~= "function" then
        if not silentNotify then
            notifyLoadError(url, "loadstring is unavailable")
        end
        return nil
    end
    local compileSuccess, chunk = pcall(loadChunk, raw)
    if not compileSuccess or type(chunk) ~= "function" then
        if not silentNotify then
            notifyLoadError(url, compileSuccess and "loadstring did not return a function" or chunk)
        end
        return nil
    end
    local results = table.pack(pcall(chunk, extraArg))
    if not results[1] then
        if not silentNotify then
            notifyLoadError(url, results[2])
        end
        return nil
    end
    return table.unpack(results, 2, results.n)
end
local oldWindow = Genv.DVN_Window
if oldWindow then
    local destroy = safeIndex(oldWindow, "Destroy")
    if type(destroy) == "function" then
        pcall(destroy, oldWindow)
    end
    Genv.DVN_Window = nil
end
local MarketplaceService = GetSafeService("MarketplaceService")
local GameName = "i don't know"
do
    local success, info = callValidFunc(MarketplaceService, "GetProductInfo", ugc.PlaceId)
    if success and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
        GameName = info.Name
    end
end
local function IsGameValid()
    local targetId = 8657806289
    local success, result = pcall(function()
        local assetService = GetSafeService("AssetService")
        if not assetService then return end
        local placeAsync = assetService:GetGamePlacesAsync()
        if not placeAsync then return end
        local page = placeAsync:GetCurrentPage()
        if type(page) ~= "table" then
            return
        end
        for _, entry in pairs(page) do
            for _, placeId in pairs(entry) do
                if placeId == targetId then
                    return true
                end
            end
        end
        return false
    end)
    if success and result == true then
        return true
    end
    return ugc.PlaceId == targetId
end
if not IsGameValid() then
    return warn("you're run this script on a different game!!\n", GameName)
end
local WindUI = RequestLoadRawHttp("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua", true)
if type(WindUI) ~= "table" then
    return warn("[DVN] Failed to load WindUI.")
end
local this = {version = '1.0.4, testing only', author = {'artsynia', 'fxengif'}}
local Players = GetSafeService("Players")
local RunService = GetSafeService("RunService")
local UserInputService = GetSafeService("UserInputService")
local ReplicatedStorage = GetSafeService("ReplicatedStorage")
local Lighting = GetSafeService("Lighting")
local ProximityPromptService = GetSafeService("ProximityPromptService")
local LocalizationService = GetSafeService("LocalizationService")
local Workspace = GetSafeService("Workspace") or workspace
local LocalPlayer = Players and Players.LocalPlayer
if not LocalPlayer and Players then
    pcall(function()
        LocalPlayer = Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    end)
end
if not LocalPlayer then
    return warn("[DVN] LocalPlayer not found.")
end
local isMobile = (function()
    local IsOnMobile = false
    if not UserInputService then
        return false
    end
    xpcall(function()
        IsOnMobile = table.find({Enum.Platform.Android, Enum.Platform.IOS}, UserInputService:GetPlatform()) ~= nil
    end, function()
        IsOnMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
    end)
    return IsOnMobile == true
end)()
local genv = Genv
if type(genv.DVN) ~= "table" then
    genv.DVN = {}
end
local Config = genv.DVN
Config.LoopVersion = (tonumber(Config.LoopVersion) or 0) + 1
local CURRENT_LOOP_VERSION = Config.LoopVersion
local function isLoopAlive()
    return Config.LoopVersion == CURRENT_LOOP_VERSION
end
local RBXSignalURL = "https://raw.githubusercontent.com/Backlostunking/Open-Source/refs/heads/main/Function/RBXSignal.luau"
local hook_connection, restore_connection, is_connection_hooked, get_hook_connections, restore_all_connections, get_connection_by_key, set_connection_env = RequestLoadRawHttp(RBXSignalURL, true, nil, true)
if type(hook_connection) ~= "function" then
    local fallbackEnv = nil
    local function fallbackGetStorage()
        local env = fallbackEnv or Genv
        local storage = safeIndex(env, "_connection_hooks")
        if type(storage) ~= "table" then
            storage = {}
            env._connection_hooks = storage
            pcall(function()
                setmetatable(storage, {__mode = "k"})
            end)
        end
        return storage
    end
    set_connection_env = function(env)
        if env == nil then
            fallbackEnv = nil
            return true
        end
        if type(env) == "string" then
            local target = safeIndex(Genv, env)
            if type(target) ~= "table" then
                target = {}
                Genv[env] = target
            end
            env = target
        end
        if type(env) ~= "table" then
            return false
        end
        fallbackEnv = env
        return true
    end
    get_hook_connections = function()
        return fallbackGetStorage()
    end
    is_connection_hooked = function(obj, key)
        if obj == nil or type(key) ~= "string" then
            return false
        end
        local objectHooks = safeIndex(fallbackGetStorage(), obj)
        if type(objectHooks) ~= "table" then
            return false
        end
        local signalHooks = safeIndex(objectHooks, key)
        if type(signalHooks) ~= "table" then
            return false
        end
        local connections = safeIndex(signalHooks, "connections")
        return type(connections) == "table" and #connections > 0
    end
    get_connection_by_key = function(key)
        if type(key) ~= "string" then
            return nil, false
        end
        for _, objectHooks in pairs(fallbackGetStorage()) do
            if type(objectHooks) == "table" then
                local signalHooks = safeIndex(objectHooks, key)
                if type(signalHooks) == "table" then
                    local signal = safeIndex(signalHooks, "signal")
                    if signal ~= nil then
                        return signal, true
                    end
                end
            end
        end
        return nil, false
    end
    restore_connection = function(obj, key, delayTime)
        if obj == nil or type(key) ~= "string" then
            return false
        end
        local function doRestore()
            local storage = fallbackGetStorage()
            local objectHooks = safeIndex(storage, obj)
            if type(objectHooks) ~= "table" then
                return false
            end
            local signalHooks = safeIndex(objectHooks, key)
            if type(signalHooks) ~= "table" then
                return false
            end
            local connections = safeIndex(signalHooks, "connections")
            if type(connections) == "table" then
                for index = #connections, 1, -1 do
                    local connection = connections[index]
                    if connection ~= nil then
                        local disconnect = safeIndex(connection, "Disconnect") or safeIndex(connection, "disconnect")
                        if type(disconnect) == "function" then
                            pcall(disconnect, connection)
                        end
                    end
                    connections[index] = nil
                end
            end
            objectHooks[key] = nil
            if next(objectHooks) == nil then
                storage[obj] = nil
            end
            return true
        end
        if type(delayTime) == "number" and delayTime > 0 then
            task.delay(delayTime, doRestore)
            return true
        end
        return doRestore()
    end
    restore_all_connections = function(delayTime)
        local storage = fallbackGetStorage()
        local entries = {}
        for obj, objectHooks in pairs(storage) do
            if type(objectHooks) == "table" then
                for key, signalHooks in pairs(objectHooks) do
                    if type(signalHooks) == "table" then
                        table.insert(entries, {obj = obj, key = key, signalHooks = signalHooks})
                    end
                end
            end
        end
        local function doRestoreAll()
            for _, entry in ipairs(entries) do
                local objectHooks = safeIndex(fallbackGetStorage(), entry.obj)
                if type(objectHooks) == "table" and safeIndex(objectHooks, entry.key) == entry.signalHooks then
                    restore_connection(entry.obj, entry.key)
                end
            end
            return true
        end
        if type(delayTime) == "number" and delayTime > 0 then
            task.delay(delayTime, doRestoreAll)
            return true
        end
        return doRestoreAll()
    end
    hook_connection = function(obj, key, signal, func, usingOnce, autoRestore)
        if obj == nil or type(key) ~= "string" or signal == nil or type(func) ~= "function" then
            return nil, false
        end
        if autoRestore then
            restore_connection(obj, key)
        end
        local storage = fallbackGetStorage()
        local objectHooks = safeIndex(storage, obj)
        if type(objectHooks) ~= "table" then
            objectHooks = {}
            storage[obj] = objectHooks
        end
        local signalHooks = safeIndex(objectHooks, key)
        if type(signalHooks) ~= "table" then
            signalHooks = {connections = {}}
            objectHooks[key] = signalHooks
        end
        local connections = safeIndex(signalHooks, "connections")
        if type(connections) ~= "table" then
            connections = {}
            signalHooks.connections = connections
        end
        if #connections > 0 then
            if safeIndex(signalHooks, "signal") == nil then
                signalHooks.signal = signal
            end
            return nil, false
        end
        local callback = function(...)
            pcall(func, ...)
            if usingOnce == true then
                restore_connection(obj, key)
            end
        end
        local function connectSignal()
            if usingOnce == true then
                local once = safeIndex(signal, "Once") or safeIndex(signal, "once")
                if type(once) == "function" then
                    return once(signal, callback)
                end
            end
            local connectFn = safeIndex(signal, "Connect") or safeIndex(signal, "connect")
            if type(connectFn) == "function" then
                return connectFn(signal, callback)
            end
            return nil
        end
        local success, connection = pcall(connectSignal)
        if not success or connection == nil then
            objectHooks[key] = nil
            if next(objectHooks) == nil then
                storage[obj] = nil
            end
            return nil, false
        end
        signalHooks.signal = signal
        table.insert(connections, connection)
        return key, true
    end
end
local connectionStore = genv.DVN_Connections
if type(connectionStore) ~= "table" then
    connectionStore = {}
    genv.DVN_Connections = connectionStore
end
if type(set_connection_env) == "function" then
    pcall(set_connection_env, nil)
    if type(restore_all_connections) == "function" then
        pcall(restore_all_connections)
    end
    pcall(set_connection_env, connectionStore)
    if type(restore_all_connections) == "function" then
        pcall(restore_all_connections)
    end
elseif type(restore_all_connections) == "function" then
    pcall(restore_all_connections)
end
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
local hookState = type(Genv.DVN_HookState) == "table" and Genv.DVN_HookState or {}
Genv.DVN_HookState = hookState
hookState.generateHitToken = function()
    local httpService = GetSafeService("HttpService")
    if httpService then
        local success, guid = pcall(httpService.GenerateGUID, httpService, false)
        if success and type(guid) == "string" and #guid > 0 then
            return guid
        end
    end
    hookState.hitTokenCounter = (tonumber(hookState.hitTokenCounter) or 0) + 1
    return string.format("YACHIYO-%d-%d-%d", os.time(), hookState.hitTokenCounter, math.random(100000, 999999))
end
if type(hookState.required) ~= "table" then
    hookState.required = {}
end
if type(hookState.missing) ~= "table" then
    hookState.missing = {}
end
if hookState.gunModHookEnabled == nil then
    hookState.gunModHookEnabled = false
end
if Genv.DVN_DamageHooked or Genv.DVN_GunHookInstalled then
    Genv.multiplier = false
    Genv.gunModHookEnabled = false
end
local function probeNamecallHook()
    if hookState.installed ~= true then
        hookState.working = false
        return false
    end
    if type(hookRaw.getnamecallmethod) ~= "function" then
        hookState.working = false
        return false
    end
    local probes = {
        function()
            return ugc:GetService("Players")
        end,
        function()
            return ugc:GetChildren()
        end,
        function()
            return ugc:IsLoaded()
        end,
    }
    for _, probe in ipairs(probes) do
        hookState.probeToken = true
        hookState.probeMethod = nil
        local success, result = pcall(probe)
        hookState.probeToken = nil
        if success and result ~= nil and type(hookState.probeMethod) == "string" then
            hookState.working = true
            hookState.probeMethod = nil
            return true
        end
    end
    hookState.working = false
    hookState.probeMethod = nil
    return false
end
local function installNamecallHookOnce()
    if hookState.attempted == true then
        if hookState.installed == true then
            return probeNamecallHook()
        end
        hookState.working = false
        return false
    end
    hookState.attempted = true
    hookState.installed = false
    hookState.working = false
    hookState.reason = ""
    local missing = {}
    local requiredList = {
        {"getrawmetatable", hookRaw.getrawmetatable},
        {"isreadonly", hookRaw.isreadonly},
        {"setreadonly", hookRaw.setreadonly},
        {"getnamecallmethod", hookRaw.getnamecallmethod},
    }
    for _, entry in ipairs(requiredList) do
        local name, fn = entry[1], entry[2]
        local exists = type(fn) == "function"
        hookState.required[name] = exists
        if not exists then
            table.insert(missing, name)
        end
    end
    hookState.required.newcclosure = type(hookRaw.newcclosure) == "function"
    hookState.missing = missing
    if #missing > 0 then
        hookState.reason = "missing: " .. table.concat(missing, ", ")
        return false
    end
    local metatableOk, mt = pcall(hookRaw.getrawmetatable, ugc)
    if not metatableOk or mt == nil then
        hookState.reason = "getrawmetatable failed"
        return false
    end
    local originalNamecall = safeIndex(mt, "__namecall")
    if type(originalNamecall) ~= "function" then
        hookState.reason = "__namecall missing"
        return false
    end
    local readonlyOk, wasReadonly = pcall(hookRaw.isreadonly, mt)
    if not readonlyOk then
        hookState.reason = "isreadonly failed"
        return false
    end
    local unlockOk = pcall(hookRaw.setreadonly, mt, false)
    if not unlockOk then
        hookState.reason = "setreadonly failed"
        return false
    end
    local wrapper = newcclosure(function(self, ...)
        local method
        if type(hookRaw.getnamecallmethod) == "function" then
            local methodOk, value = pcall(hookRaw.getnamecallmethod)
            if methodOk then
                method = value
            end
        end
        if hookState.probeToken then
            hookState.probeMethod = method
        end
        if method == "FireServer" then
            local args = table.pack(...)
            if Config.Aimbot and Config.AimbotMode == "Silent" then
                local remote = hookState.silentRemote
                if (not remote or remote.Parent == nil) and type(hookState.findSilentRemote) == "function" then
                    local findOk, found = pcall(hookState.findSilentRemote)
                    if findOk and found then
                        remote = found
                        hookState.silentRemote = found
                    end
                end
                if remote and self == remote then
                    local skip = false
                    if type(hookState.checkCaller) == "function" then
                        local callerOk, isCaller = pcall(hookState.checkCaller)
                        if callerOk and isCaller then
                            skip = true
                        end
                    end
                    if not skip and type(hookState.resolveSilentTarget) == "function" then
                        local targetOk, targetPart = pcall(hookState.resolveSilentTarget)
                        if targetOk and targetPart then
                            local origin = args[1]
                            if typeof(origin) == "Vector3" then
                                local direction = targetPart.Position - origin
                                if direction.Magnitude > 0.001 then
                                    args[2] = direction.Unit
                                    return originalNamecall(self, table.unpack(args, 1, args.n))
                                end
                            end
                        end
                    end
                end
            end
            local nameOk, name = pcall(function()
                return self.Name
            end)
            if nameOk and type(name) == "string" then
                if Config.DamageEnabled and (name == "VerifyHit" or name == "VerifyThrowHit") then
                    local times = math.max(1, tonumber(Config.DamageMultiplier) or 1)
                    for _ = 2, times do
                        if name == "VerifyHit" and type(args[2]) == "string" then
                            local hitArgs = table.pack(table.unpack(args, 1, args.n))
                            hitArgs[2] = hookState.generateHitToken()
                            pcall(originalNamecall, self, table.unpack(hitArgs, 1, hitArgs.n))
                        else
                            pcall(originalNamecall, self, table.unpack(args, 1, args.n))
                        end
                    end
                elseif hookState.gunModHookEnabled then
                    if name == "VerifyFire" and Config.RapidFire then
                        return nil
                    end
                    if name == "VerifyReload" and Config.NoReload then
                        return nil
                    end
                end
            end
            return originalNamecall(self, table.unpack(args, 1, args.n))
        end
        return originalNamecall(self, ...)
    end)
    local assignOk = pcall(function()
        mt.__namecall = wrapper
    end)
    pcall(hookRaw.setreadonly, mt, wasReadonly)
    if not assignOk then
        hookState.reason = "assign failed"
        return false
    end
    hookState.installed = true
    if not probeNamecallHook() then
        pcall(hookRaw.setreadonly, mt, false)
        pcall(function()
            mt.__namecall = originalNamecall
        end)
        pcall(hookRaw.setreadonly, mt, wasReadonly)
        hookState.installed = false
        hookState.reason = "probe failed"
        return false
    end
    hookState.installCount = (tonumber(hookState.installCount) or 0) + 1
    hookState.reason = ""
    return true
end
installNamecallHookOnce()
local function detectLanguage()
    local localeId
    pcall(function()
        localeId = LocalPlayer.LocaleId
    end)
    if not localeId or localeId == "" then
        pcall(function()
            localeId = LocalPlayer.localeId
        end)
    end
    if not localeId or localeId == "" then
        pcall(function()
            local translator = LocalizationService:GetTranslatorForPlayerAsync(LocalPlayer)
            if translator then
                localeId = translator.LocaleId
            end
        end)
    end
    if not localeId or localeId == "" then
        pcall(function()
            localeId = LocalizationService.RobloxLocaleId
        end)
    end
    if tostring(localeId or ""):lower():sub(1, 2) == "ja" then
        return "ja-jp"
    end
    return "en-us"
end
Config.Language = Config.Language or detectLanguage()
Config.Theme = Config.Theme or "Midnight"
Config.ToggleKey = Config.ToggleKey or "RightShift"
local jaJP = {
    ["Combat"] = "戦闘",
    ["ESP & Kills"] = "ESP & キル",
    ["Misc"] = "その他",
    ["Settings"] = "設定",
    ["Overview"] = "概要",
    ["Language"] = "言語",
    ["Appearance"] = "外観",
    ["Interface"] = "インターフェース",
    ["Theme"] = "テーマ",
    ["Dark"] = "ダーク",
    ["Light"] = "ライト",
    ["Rose"] = "ローズ",
    ["Plant"] = "プラント",
    ["Red"] = "レッド",
    ["Indigo"] = "インディゴ",
    ["Sky"] = "スカイ",
    ["Violet"] = "バイオレット",
    ["Amber"] = "アンバー",
    ["Emerald"] = "エメラルド",
    ["Midnight"] = "ミッドナイト",
    ["Crimson"] = "クリムゾン",
    ["MonokaiPro"] = "モノカイプロ",
    ["CottonCandy"] = "コットンキャンディ",
    ["Rainbow"] = "レインボー",
    ["Mellowsi"] = "メロウシー",
    ["Select the UI language"] = "UIの言語を選択",
    ["Select the UI theme"] = "UIのテーマを選択",
    ["Open UI"] = "UIを開く",
    ["Damage"] = "ダメージ",
    ["Damage Multiplier"] = "ダメージ倍率",
    ["Re-fires VerifyHit extra times per hit"] = "1ヒットにつきVerifyHitを追加で再発射",
    ["Multiplier Amount"] = "倍率の値",
    ["How many extra times to fire per hit"] = "1ヒットにつき追加で発射する回数",
    ["Aimbot"] = "エイムボット",
    ["Fires VerifyHit when an enemy is near your cursor (works in third person)"] = "カーソル付近の敵にVerifyHitを発射 (三人称でも動作)",
    ["Aimbot Mode"] = "エイムボットモード",
    ["VerifyHit = remote hits (safe), Silent = redirects your real bullets"] = "VerifyHit = リモートヒット (安全)、Silent = 実際の弾を誘導",
    ["Aim Target"] = "エイム対象",
    ["Auto = center on mobile, cursor on PC. Center = screen center (first person). Cursor = follows your mouse (third person)"] = "Auto = モバイルは中央、PCはカーソル。Center = 画面中央 (一人称)。Cursor = マウス追従 (三人称)",
    ["FOV (pixels)"] = "FOV (ピクセル)",
    ["Radius of the circle around your cursor"] = "カーソル周りのサークルの半径",
    ["Fire Rate Limit"] = "発射速度制限",
    ["Minimum seconds between aimbot shots"] = "エイムボットの射撃間隔の最小秒数",
    ["Wall Check"] = "壁チェック",
    ["Only target enemies you can actually see (slower)"] = "実際に見える敵のみを対象 (低速)",
    ["Show FOV Circle"] = "FOVサークル表示",
    ["Draws the FOV radius around your cursor"] = "カーソル周りのFOV半径を描画",
    ["FOV Circle Color"] = "FOVサークルカラー",
    ["Auto Shot & Melee"] = "自動射撃 & 近接",
    ["Auto Shot"] = "自動射撃",
    ["Fires your gun automatically when an enemy is in the FOV"] = "FOV内に敵がいる時に自動で射撃",
    ["Auto Shot When"] = "自動射撃条件",
    ["In FOV = always, While Aiming = only when holding right mouse"] = "In FOV = 常時、While Aiming = 右クリック押下時のみ",
    ["Auto Melee"] = "自動近接",
    ["Swings your melee tool automatically when an enemy is close"] = "敵が近くにいる時に近接ツールを自動で振る",
    ["Melee Range"] = "近接範囲",
    ["How close an enemy must be before auto melee swings"] = "自動近接が発動する敵との距離",
    ["Auto Delay"] = "自動遅延",
    ["Seconds between automatic gun shots or melee swings"] = "自動射撃または近接攻撃の間隔 (秒)",
    ["Bullet Remote Assist"] = "弾丸リモート補助",
    ["Kill Aura also fires ReplicateBullet at machines (useful vs high HP)"] = "キルオーラが機械にもReplicateBulletを発射 (高HPに有効)",
    ["Enemy Detection"] = "敵検出",
    ["Search Mode"] = "検索モード",
    ["Fast/Smart = GetChildren, Deep = GetDescendants (slower)"] = "Fast/Smart = GetChildren、Deep = GetDescendants (低速)",
    ["Gun Mods"] = "銃改造",
    ["Gun Mod Mode"] = "銃改造モード",
    ["Attr = set attributes, Hook = block VerifyFire/VerifyReload"] = "Attr = 属性を設定、Hook = VerifyFire/VerifyReloadをブロック",
    ["Infinite Ammo"] = "無限弾薬",
    ["Keeps ammo and mags full"] = "弾薬とマガジンを満タンに保持",
    ["Ammo Amount"] = "弾薬量",
    ["1 = normal clip size, 10 = ten times the clip size and mags"] = "1 = 通常の弾倉サイズ、10 = 弾倉とマガジンが10倍",
    ["No Reload"] = "リロードなし",
    ["Instant reload speed"] = "即時リロード速度",
    ["Reload Speed"] = "リロード速度",
    ["10 = very slow, 100 = instant reload"] = "10 = 非常に遅い、100 = 即時リロード",
    ["Rapid Fire"] = "高速連射",
    ["Raises weapon fire rate"] = "武器の発射速度を上昇",
    ["Fire Rate"] = "発射速度",
    ["1 = very slow, 999 = maximum fire rate"] = "1 = 非常に遅い、999 = 最大発射速度",
    ["No Spread"] = "拡散なし",
    ["Reduces weapon spread"] = "武器の拡散を軽減",
    ["Spread Removal"] = "拡散除去",
    ["0 = normal spread, 100 = zero spread"] = "0 = 通常の拡散、100 = 拡散なし",
    ["No Recoil"] = "反動なし",
    ["Reduces weapon recoil"] = "武器の反動を軽減",
    ["Recoil Removal"] = "反動除去",
    ["0 = normal recoil, 100 = zero recoil"] = "0 = 通常の反動、100 = 反動なし",
    ["Movement"] = "移動",
    ["Speed Boost"] = "移動速度ブースト",
    ["Increases walk speed"] = "歩行速度を増加",
    ["Speed Multiplier"] = "速度倍率",
    ["Lock WalkSpeed"] = "移動速度固定",
    ["Prevents the game from resetting your speed"] = "ゲームによる速度リセットを防止",
    ["TP Walk"] = "TPウォーク",
    ["Teleport-based movement (bypasses speed checks)"] = "テレポート移動 (速度チェックを回避)",
    ["TP Walk Speed"] = "TPウォーク速度",
    ["Jump"] = "ジャンプ",
    ["Jump Power"] = "ジャンプ力",
    ["Increases jump height"] = "ジャンプの高さを増加",
    ["Jump Power Value"] = "ジャンプ力の値",
    ["Lock Jump Power"] = "ジャンプ力固定",
    ["Keeps your JumpPower set when the game changes it"] = "ゲームに変更されてもジャンプ力を維持",
    ["Fly"] = "飛行",
    ["Move with your joystick, tilt the camera up/down to change altitude"] = "ジョイスティックで移動、カメラを上下に傾けて高度を変更",
    ["WASD + Space/Ctrl to fly, camera-relative"] = "WASD + Space/Ctrlで飛行、カメラ基準",
    ["Fly Speed"] = "飛行速度",
    ["Mobile Fly"] = "モバイル飛行",
    ["Fly uses your normal joystick. Move the joystick to fly, and tilt the camera up or down to change altitude."] = "通常のジョイスティックで飛行。ジョイスティックで移動し、カメラを上下に傾けて高度を変更。",
    ["Infinite Jump"] = "無限ジャンプ",
    ["Jump in mid-air at any time"] = "空中でいつでもジャンプ",
    ["Toggle UI Key"] = "UI切替キー",
    ["Press to open/close the menu"] = "メニューを開閉するキー",
    ["Enemy ESP"] = "敵ESP",
    ["Enable ESP"] = "ESPを有効化",
    ["Name + health + distance for all enemies"] = "全敵の名前 + 体力 + 距離",
    ["ESP Color"] = "ESPカラー",
    ["Show Names"] = "名前表示",
    ["Enemy name above their head"] = "敵の頭上に名前を表示",
    ["Show Health"] = "体力表示",
    ["Current / max health"] = "現在 / 最大体力",
    ["Show Distance"] = "距離表示",
    ["Distance from you in studs"] = "自分からの距離 (スタッド)",
    ["Chams"] = "チャム",
    ["Highlight box through walls"] = "壁越しにハイライト表示",
    ["Tracers"] = "トレーサー",
    ["Line from a screen origin to each enemy"] = "画面の原点から各敵へのライン",
    ["Tracer Origin"] = "トレーサー原点",
    ["Where tracer lines start on screen"] = "トレーサーラインの画面上の開始位置",
    ["Custom Origin X (%)"] = "カスタム原点 X (%)",
    ["Percent of screen width for the Custom origin"] = "カスタム原点の画面の幅に対する割合",
    ["Custom Origin Y (%)"] = "カスタム原点 Y (%)",
    ["Percent of screen height for the Custom origin"] = "カスタム原点の画面の高さに対する割合",
    ["Kill Aura"] = "キルオーラ",
    ["Auto-hits the closest enemy in range"] = "範囲内の最も近い敵を自動で攻撃",
    ["Aura Range (studs)"] = "オーラ範囲 (スタッド)",
    ["Hit Interval (seconds)"] = "ヒット間隔 (秒)",
    ["Lower = faster hits, higher = fewer remote calls"] = "低い = 高速ヒット、高い = リモート呼び出しを削減",
    ["Kill All"] = "全滅",
    ["Kill All (Loop)"] = "全滅 (ループ)",
    ["Fires VerifyHit at every enemy"] = "すべての敵にVerifyHitを発射",
    ["Kill All Delay"] = "全滅遅延",
    ["Seconds between each enemy"] = "各敵への間隔 (秒)",
    ["Kill All (Once)"] = "全滅 (1回)",
    ["One-shot clear, then restores your previous Kill All state"] = "1回で全滅させ、以前の全滅状態に戻す",
    ["World"] = "ワールド",
    ["Fullbright"] = "フルブライト",
    ["Max brightness, no shadows"] = "最大輝度、影なし",
    ["No Fog"] = "霧なし",
    ["Removes all fog and atmospheric density"] = "すべての霧と大気の濃度を削除",
    ["Interaction"] = "インタラクション",
    ["Instant Prompts"] = "即時プロンプト",
    ["All proximity prompts activate instantly"] = "すべての近接プロンプトが即時に作動",
    ["Auto Pickup"] = "自動回収",
    ["Automatically fires nearby proximity prompts"] = "近くの近接プロンプトを自動で発動",
    ["NoClip"] = "ノークリップ",
    ["Walk through walls and objects"] = "壁やオブジェクトをすり抜け",
    ["Spin Bot"] = "スピンボット",
    ["Spins your character automatically"] = "キャラクターを自動で回転",
    ["Spin Speed"] = "回転速度",
    ["Executor Info"] = "エグゼキューター情報",
    ["Current Session"] = "現在のセッション",
    ["Refresh"] = "更新",
    ["Re-check executor and identity"] = "エグゼキューターとIDを再確認",
    ["Credits"] = "クレジット",
    ["Project"] = "プロジェクト",
    ["Executor"] = "エグゼキューター",
    ["Identity"] = "アイデンティティ",
    ["Platform"] = "プラットフォーム",
    ["Mobile"] = "モバイル",
    ["Game"] = "ゲーム",
    ["Namecall"] = "Namecall",
    ["Hook"] = "フック",
    ["Drawing"] = "描画",
    ["Installed"] = "インストール済み",
    ["Not Installed"] = "未インストール",
    ["Pass"] = "合格",
    ["Failed"] = "失敗",
    ["Fully Support"] = "完全対応",
    ["Yes"] = "はい",
    ["No"] = "いいえ",
    ["Unknown"] = "不明",
    ["Script"] = "スクリプト",
    ["Author"] = "作者",
    ["WindUI"] = "WindUI",
    ["testing only"] = "テストのみ",
    ["1.0.4, testing only"] = "1.0.4, テストのみ",
    ["Close Window"] = "ウィンドウを閉じる",
    ["Do you want to close this window? You will not be able to open it again."] = "このウィンドウを閉じますか？再度開くことはできません。",
    ["Cancel"] = "キャンセル",
    ["Apply"] = "適用",
    ["Search..."] = "検索...",
    ["No results found"] = "検索結果なし",
    ["This tab is Empty"] = "このタブは空です",
}
local function loc(text)
    if type(text) ~= "string" then
        return text
    end
    if Config.Language == "ja-jp" then
        return jaJP[text] or text
    end
    return text
end
local function locVersion(versionText)
    local text = tostring(versionText)
    if Config.Language == "ja-jp" then
        local translated = jaJP[text]
        if translated then
            return translated
        end
        local suffix = jaJP["testing only"]
        if suffix then
            return (text:gsub("testing only", suffix))
        end
    end
    return text
end
local windUIBuiltinTexts = {
    "Close Window",
    "Do you want to close this window? You will not be able to open it again.",
    "Cancel",
    "Apply",
    "Search...",
    "No results found",
    "This tab is Empty",
}
local windUIBuiltinLookup = {}
for _, text in ipairs(windUIBuiltinTexts) do
    windUIBuiltinLookup[text] = text
    local translated = jaJP[text]
    if translated then
        windUIBuiltinLookup[translated] = text
    end
end
local function translateWindUIText(text)
    local source = windUIBuiltinLookup[text]
    if source then
        return loc(source)
    end
    return text
end
local function translateWindUIObject(obj)
    if not obj then
        return
    end
    pcall(function()
        if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
            local text = obj.Text
            local translated = translateWindUIText(text)
            if translated ~= text then
                obj.Text = translated
            end
            if obj:IsA("TextBox") then
                local placeholder = obj.PlaceholderText
                local translatedPlaceholder = translateWindUIText(placeholder)
                if translatedPlaceholder ~= placeholder then
                    obj.PlaceholderText = translatedPlaceholder
                end
            end
        end
    end)
end
local function translateWindUIBuiltins(root)
    if not root then
        return
    end
    translateWindUIObject(root)
    for _, descendant in ipairs(root:GetDescendants()) do
        translateWindUIObject(descendant)
    end
end
local windowRoot
local Window
local localizedElements = {}
localizedElements.theme = {}
local refreshOverviewText
local function applyLanguage()
    for _, item in ipairs(localizedElements) do
        if item.setter then
            pcall(item.setter, loc(item.title))
        else
            local element = item.obj
            if element then
                if item.title and element.SetTitle then
                    pcall(element.SetTitle, element, loc(item.title))
                end
                if item.desc and element.SetDesc then
                    pcall(element.SetDesc, element, loc(item.desc))
                end
            end
        end
    end
    if localizedElements.theme.refresh then
        localizedElements.theme.refresh()
    end
    if windowRoot then
        translateWindUIBuiltins(windowRoot)
    end
    if Window and type(Window.SetTitle) == "function" then
        pcall(Window.SetTitle, Window, GameName .. ": " .. locVersion(this.version))
    end
    if refreshOverviewText then
        refreshOverviewText()
    end
end
local function wrapTab(tab)
    local proxy = {}
    setmetatable(proxy, {
        __index = function(_, method)
            local value = tab[method]
            if type(value) ~= "function" then
                return value
            end
            return function(_, options, ...)
                local rawTitle, rawDesc
                if type(options) == "table" then
                    rawTitle = options.Title
                    rawDesc = options.Desc
                    if rawTitle then
                        options.Title = loc(rawTitle)
                    end
                    if rawDesc then
                        options.Desc = loc(rawDesc)
                    end
                end
                local result = value(tab, options, ...)
                if type(options) == "table" and result and (rawTitle or rawDesc) then
                    localizedElements[#localizedElements + 1] = {
                        obj = result,
                        title = rawTitle,
                        desc = rawDesc,
                    }
                end
                return result
            end
        end,
    })
    return proxy
end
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
    if not character then return end
    return character:FindFirstChildOfClass("Tool")
end
local function fireVerifyHit(tool, humanoid, hitbox, myHRP)
    if not tool or not humanoid or not hitbox or not myHRP then return end
    local verifyHit = tool:FindFirstChild("VerifyHit")
    if not verifyHit then return end
    if isGunTool(tool) then
        verifyHit:FireServer(humanoid, hitbox.Position, myHRP.Position, hitbox)
    else
        verifyHit:FireServer(humanoid, hookState.generateHitToken())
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
local function applyGunModHook()
    hookState.gunModHookEnabled = true
end
local function removeGunModHook()
    hookState.gunModHookEnabled = false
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
        while Config.SpeedLock and isLoopAlive() do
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
        while Config.JumpPowerLock and isLoopAlive() do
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
    if not remotes then return end
    local replication = remotes:FindFirstChild("Replication")
    if not replication then return end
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
local guiClosed = false
local drawingAvailable = false
local circleDrawingAvailable = false
local drawingWorking = false
local function testDrawingSupport()
    drawingAvailable = false
    circleDrawingAvailable = false
    drawingWorking = false
    local lib = Drawing
    if lib == nil or type(lib.new) ~= "function" then
        return false
    end
    local lineSuccess = false
    local circleSuccess = false
    pcall(function()
        local line = lib.new("Line")
        if line then
            local setupSuccess = pcall(function()
                line.Color = Color3.fromRGB(255, 255, 255)
                line.Thickness = 1
                line.Transparency = 1
                line.Visible = false
                line.From = Vector2.zero
                line.To = Vector2.new(1, 1)
            end)
            local removeSuccess = pcall(function()
                line:Remove()
            end)
            lineSuccess = setupSuccess and removeSuccess
        end
    end)
    pcall(function()
        local circle = lib.new("Circle")
        if circle then
            local setupSuccess = pcall(function()
                circle.Position = Vector2.new(1, 1)
                circle.Radius = 10
                circle.Thickness = 1
                circle.NumSides = 60
                circle.Filled = false
                circle.Transparency = 1
                circle.Color = Color3.fromRGB(255, 255, 255)
                circle.Visible = false
            end)
            local removeSuccess = pcall(function()
                circle:Remove()
            end)
            circleSuccess = setupSuccess and removeSuccess
        end
    end)
    drawingAvailable = lineSuccess
    circleDrawingAvailable = circleSuccess
    drawingWorking = lineSuccess and circleSuccess
    return drawingWorking
end
testDrawingSupport()
local fovCircle
local function removeFovCircle()
    local circle = fovCircle
    fovCircle = nil
    local shared = genv.DVN_FovCircle
    if circle then
        pcall(function()
            circle:Remove()
        end)
    end
    if shared and shared ~= circle then
        pcall(function()
            shared:Remove()
        end)
    end
    genv.DVN_FovCircle = nil
end
local function stopFovLoop()
    if fovCircle then
        fovCircle.Visible = false
    end
end
local function updateFovCircle()
    if guiClosed then
        if fovCircle then
            removeFovCircle()
        end
        return
    end
    if not circleDrawingAvailable then return end
    local active = (Config.Aimbot or Config.AutoShot) and Config.AimbotShowFOV
    if not active then
        if fovCircle then
            fovCircle.Visible = false
        end
        return
    end
    if not fovCircle then
        local success, circle = pcall(function()
            return Drawing.new("Circle")
        end)
        if success and circle then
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
hookState.resolveSilentTarget = function()
    local _, targetPart = getBestScreenTarget(Config.AimbotFOV)
    return targetPart
end
hookState.findSilentRemote = function()
    local remote = findReplicateBullet()
    if remote then
        hookState.silentRemote = remote
    end
    return remote
end
hookState.checkCaller = hookRaw.checkcaller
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
    if Config.ESP_Tracer and drawingAvailable and not guiClosed then
        local success, line = pcall(function()
            return Drawing.new("Line")
        end)
        if success and line then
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
local function cleanupDrawings()
    removeFovCircle()
    for _, obj in pairs(espObjects) do
        if obj.tracer then
            local tracer = obj.tracer
            obj.tracer = nil
            pcall(function()
                tracer:Remove()
            end)
        end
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
            while killAllRunning and Config.KillAll and isLoopAlive() do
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
local function installSilentAimHook()
    if hookState.installed ~= true then
        return false
    end
    if type(hookState.findSilentRemote) == "function" then
        pcall(hookState.findSilentRemote)
    end
    return hookState.working == true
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
local themeNames = {}
do
    local success, themes = pcall(function()
        return WindUI:GetThemes()
    end)
    if success and type(themes) == "table" then
        for name in pairs(themes) do
            themeNames[#themeNames + 1] = name
        end
    end
    if #themeNames == 0 then
        themeNames = {"Dark", "Light", "Rose", "Plant", "Red", "Indigo", "Sky", "Violet", "Amber", "Emerald", "Midnight", "Crimson", "MonokaiPro", "CottonCandy", "Rainbow", "Mellowsi"}
    end
    table.sort(themeNames)
    local validTheme = false
    for _, name in ipairs(themeNames) do
        if name == Config.Theme then
            validTheme = true
            break
        end
    end
    if not validTheme then
        Config.Theme = "Dark"
    end
end
localizedElements.theme.options = {}
for _, name in ipairs(themeNames) do
    localizedElements.theme.options[#localizedElements.theme.options + 1] = {Title = loc(name), Value = name}
end
localizedElements.theme.find = function(name)
    for _, option in ipairs(localizedElements.theme.options) do
        if option.Value == name then
            return option
        end
    end
    return localizedElements.theme.options[1]
end
localizedElements.theme.refresh = function()
    local dropdown = localizedElements.theme.dropdown
    if not dropdown then
        return
    end
    for _, option in ipairs(localizedElements.theme.options) do
        option.Title = loc(option.Value)
    end
    local selected = localizedElements.theme.find(Config.Theme)
    pcall(function()
        dropdown.Value = selected
        dropdown:Refresh(localizedElements.theme.options)
        dropdown:Display()
    end)
end
local function keyCodeFromName(name)
    local success, code = pcall(function()
        return Enum.KeyCode[name]
    end)
    if success and code then
        return code
    end
    return Enum.KeyCode.RightShift
end
Window = WindUI:CreateWindow{
    Title = GameName .. ": " .. locVersion(this.version),
    Icon = "moon",
    Author = table.concat(this.author, ", "),
    Folder = "DummiesVsNoobs-Yuri",
    Size = UDim2.fromOffset(520, 420),
    Theme = Config.Theme,
    ToggleKey = keyCodeFromName(Config.ToggleKey),
    Transparency = true,
    Resizable = true,
    SideBarWidth = 180,
    OpenButton = {
        Title = loc("Open UI"),
        Icon = "monitor",
        CornerRadius = UDim.new(0, 15),
        StrokeThickness = 2,
        Color = ColorSequence.new(
            Color3.fromHex("#ffffff"),
            Color3.fromHex("#a9bce8")
        ),
        OnlyMobile = false,
        Enabled = true,
        Draggable = true,
    },
}
Genv.DVN_Window = Window
if type(Window.Dialog) == "function" then
    local originalDialog = Window.Dialog
    Window.Dialog = function(self, options, ...)
        if type(options) == "table" then
            if type(options.Title) == "string" then
                options.Title = loc(options.Title)
            end
            if type(options.Content) == "string" then
                options.Content = loc(options.Content)
            end
            if type(options.Buttons) == "table" then
                for _, button in ipairs(options.Buttons) do
                    if type(button) == "table" and type(button.Title) == "string" then
                        button.Title = loc(button.Title)
                    end
                end
            end
        end
        return originalDialog(self, options, ...)
    end
end
local closeEvent = Instance.new("BindableEvent")
closeEvent.Name = "DVN_OnClose"
Genv.DVN_OnClose = closeEvent
local destroyHandled = false
local function fireCloseEvent()
    if closeEvent then
        pcall(function()
            closeEvent:Fire()
        end)
    end
end
local function handleOpen()
    guiClosed = false
    pcall(updateFovCircle)
end
local function handleDestroy()
    if destroyHandled then
        return
    end
    destroyHandled = true
    guiClosed = true
    cleanupDrawings()
    fireCloseEvent()
    local models = {}
    for model in pairs(espObjects) do
        table.insert(models, model)
    end
    for _, model in pairs(models) do
        destroyESP(model)
    end
    if Genv.DVN_Window == Window then
        Config.LoopVersion = (tonumber(Config.LoopVersion) or 0) + 1
        if type(restore_all_connections) == "function" then
            pcall(restore_all_connections)
        end
        Genv.DVN_Window = nil
    end
end
if type(Window.OnOpen) == "function" then
    pcall(function()
        Window:OnOpen(handleOpen)
    end)
end
if type(Window.OnDestroy) == "function" then
    pcall(function()
        Window:OnDestroy(handleDestroy)
    end)
end
local function createTab(title, icon)
    local tab = Window:Tab({Title = loc(title), Icon = icon})
    localizedElements[#localizedElements + 1] = {
        title = title,
        setter = function(text)
            tab.Title = text
            local main = tab.UIElements and tab.UIElements.Main
            if not main then
                return
            end
            local label = main.Frame and main.Frame.TextLabel
            if label then
                label.Text = text
            end
            local canvas = tab.UIElements.ContainerFrameCanvas
            local tabTitle = canvas and canvas:FindFirstChild("TabTitle")
            local titleLabel = tabTitle and tabTitle:FindFirstChild("TextLabel", true)
            if titleLabel then
                titleLabel.Text = text
            end
        end,
    }
    return wrapTab(tab)
end
local Tabs = {
    Combat = createTab("Combat", "crosshair"),
    ESP = createTab("ESP & Kills", "eye"),
    Misc = createTab("Misc", "settings"),
    Overview = createTab("Overview", "info"),
    Settings = createTab("Settings", "sliders-horizontal"),
}
do
    local main = Tabs.Combat.UIElements and Tabs.Combat.UIElements.Main
    if main then
        local guiRoot = main
        while guiRoot.Parent and not guiRoot:IsA("ScreenGui") do
            guiRoot = guiRoot.Parent
        end
        windowRoot = guiRoot
        localizedElements[#localizedElements + 1] = {
            title = "Open UI",
            setter = function(text)
                for _, d in pairs(guiRoot:GetDescendants()) do
                    if d:IsA("TextLabel") and (d.Text == "Open UI" or d.Text == "UIを開く") then
                        d.Text = text
                    end
                end
            end,
        }
    end
end
Tabs.Combat:Select()
Tabs.Combat:Section({Title = "Damage"})
Tabs.Combat:Toggle({
    Title = "Damage Multiplier",
    Desc = "Re-fires VerifyHit extra times per hit",
    Value = Config.DamageEnabled,
    Callback = function(state)
        Config.DamageEnabled = state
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
Tabs.Settings:Section({Title = "Interface"})
Tabs.Settings:Keybind({
    Title = "Toggle UI Key",
    Desc = "Press to open/close the menu",
    Value = Config.ToggleKey,
    Callback = function(value)
        local success, code = pcall(function()
            return Enum.KeyCode[value]
        end)
        if success and code then
            Config.ToggleKey = value
            Window:SetToggleKey(code)
        end
    end,
})
localizedElements.theme.dropdown = Tabs.Settings:Dropdown({
    Title = "Theme",
    Desc = "Select the UI theme",
    Value = localizedElements.theme.find(Config.Theme),
    Values = localizedElements.theme.options,
    Callback = function(option)
        local themeName = type(option) == "table" and (option.Value or option.Title) or option
        if type(themeName) ~= "string" then
            return
        end
        Config.Theme = themeName
        pcall(function()
            WindUI:SetTheme(themeName)
        end)
    end,
})
Tabs.Settings:Section({Title = "Language"})
local languageOptions = {
    {Title = "en-us (US)", Value = "en-us"},
    {Title = "ja-jp (日本)", Value = "ja-jp"},
}
local function languageOptionFor(code)
    for _, option in ipairs(languageOptions) do
        if option.Value == code then
            return option
        end
    end
    return languageOptions[1]
end
Tabs.Settings:Dropdown({
    Title = "Language",
    Desc = "Select the UI language",
    Value = languageOptionFor(Config.Language),
    Values = languageOptions,
    Callback = function(value)
        local code = type(value) == "table" and (value.Value or value.Title) or value
        if code == "en-us" or code == "ja-jp" then
            Config.Language = code
            applyLanguage()
        end
    end,
})
Tabs.Overview:Section({Title = "Executor Info"})
local function getExecutorName()
    local env = getgenv()
    for _, name in ipairs({"identifyexecutor", "getexecutorname", "getexecutor"}) do
        local fn = env[name]
        if type(fn) == "function" then
            local success, result = pcall(fn)
            if success and type(result) == "string" and result ~= "" then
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
            local success, value = pcall(fn)
            if success and value ~= nil then
                return tostring(value)
            end
        end
    end
    if env.syn and type(env.syn.get_identity) == "function" then
        local success, value = pcall(env.syn.get_identity)
        if success and value ~= nil then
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
    xpcall(function()
        platformName = tostring(UserInputService:GetPlatform().Name)
    end, function()
        platformName = tostring(UserInputService:GetPlatform()):gsub("Enum.Platform.", "")
    end)
    local hookInstalled = hookState.installed == true
    local hookWorking = false
    if hookInstalled then
        hookWorking = probeNamecallHook()
    end
    local drawingOk = testDrawingSupport()
    local fullySupported = hookInstalled and hookWorking and drawingOk
    local hookText
    if hookInstalled then
        hookText = loc("Installed") .. " / " .. (hookWorking and loc("Pass") or loc("Failed"))
    else
        hookText = loc("Not Installed") .. " / " .. loc("Failed")
    end
    local lines = {
        loc("Executor") .. ": " .. loc(getExecutorName()),
        loc("Identity") .. ": " .. loc(getIdentityLevel()),
        loc("Platform") .. ": " .. platformName,
        loc("Mobile") .. ": " .. (isMobile and loc("Yes") or loc("No")),
        loc("Game") .. ": " .. GameName .. ": " .. tostring(ugc.GameId) .. " / " .. tostring(ugc.PlaceId),
        loc("Hook") .. ": " .. hookText,
        loc("Drawing") .. ": " .. (drawingOk and loc("Pass") or loc("Failed")),
        loc("Fully Support") .. ": " .. (fullySupported and loc("Yes") or loc("No")),
    }
    return table.concat(lines, "\n")
end
local function buildProjectText()
    return loc("Script") .. ": " .. locVersion(this.version) .. "\n" .. loc("Author") .. ": " .. table.concat(this.author, ", ") .. "\n" .. loc("WindUI") .. ": " .. tostring(WindUI.Version)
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
local projectParagraph = Tabs.Overview:Paragraph({Title = "Project", Desc = buildProjectText()})
refreshOverviewText = function()
    pcall(function()
        overviewParagraph:SetDesc(buildOverviewText())
        projectParagraph:SetDesc(buildProjectText())
    end)
end
if windowRoot then
    applyLanguage()
    hook_connection(windowRoot, "DVN_WindUILocalize", windowRoot.DescendantAdded, function(descendant)
        task.defer(function()
            translateWindUIObject(descendant)
        end)
    end)
end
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
