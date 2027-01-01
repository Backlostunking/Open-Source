-- version 1.6.8 (I)
--[[
-- comment from fxengif: Quick Example:
hook_connection, restore_connection, is_connection_hooked, get_hook_connections, restore_all_connections = loadstring(game:HttpGet("https://github.com/Backlostunking/Open-Source/raw/refs/heads/main/Function/RBXSignal.luau"))()
for i, r in pairs(game:GetDescendants()) do
    if r:IsA('RemoteEvent') then
        local TargetSignal, key = r.OnClientEvent, 'OnClientEvent'
        local already_hook = is_connection_hooked(r, key)
        print("Found:", i, r:GetFullName(), "Already Hook:", already_hook)
        if not already_hook then
            local hookKey, success = hook_connection(r, key, TargetSignal, function(...)
                print(r.Name, "Was Called with arg Passed:", ...)
            end)
            print(`Hook: {hookKey}, Success: {success}`)
            -- local restored = restore_connection(r, hookKey)
            -- local restored = restore_connection(r, hookKey, .8000) -- delayed
            -- print("Restore:", hookKey, restored)
        end
    end
end
]]
-- comment from artsynia: wait can i have the wacom ptk 470?
-- comment from fxengif: maybe i will, but can you keep the wacom ctl 472 :idk_noa:
local t, f = true, false
local typeofValue = (type(typeof) == "function" and typeof) or type
local genv = (type(getgenv) == "function" and getgenv()) or _G
if type(genv) ~= "table" then genv = _G end
local customEnv: { [any]: any }? = nil
local function yIndex(value: any, index: any): any
    if value == nil then return nil end
    local reply, result = pcall(function()
        return value[index]
    end)
    if reply then return result end
    return nil
end
local function getHooks(): { [any]: any }
    local env = customEnv or genv
    local hooks = yIndex(env, "_connection_hooks")
    if type(hooks) ~= "table" then
        hooks = {}
        env._connection_hooks = hooks
        pcall(setmetatable, hooks, {__mode = "k"})
    end
    return hooks
end
function set_connection_env(env: any?): boolean
    if env == nil then
        customEnv = nil
        return t
    end
    if type(env) == "string" then
        local target = yIndex(genv, env)
        if type(target) ~= "table" then
            target = {}
            genv[env] = target
        end
        env = target
    end
    if type(env) ~= "table" then return f end
    customEnv = env
    return t
end
local function isInstance(value: any): boolean
    if typeofValue(value) == "Instance" then return t end
    if typeofValue ~= typeof then return type(value) == "userdata" end
    return f
end
local function isSignal(value: any): boolean
    if typeofValue(value) == "RBXScriptSignal" then return t end
    local valueType = type(value)
    if valueType ~= "userdata" and valueType ~= "table" then return f end
    return type(yIndex(value, "Connect")) == "function" or type(yIndex(value, "connect")) == "function" or type(yIndex(value, "Once")) == "function" or type(yIndex(value, "once")) == "function"
end
local function isValidConnection(connection: any): boolean
    local connectionType = type(connection)
    if connectionType ~= "userdata" and connectionType ~= "table" then return f end
    return type(yIndex(connection, "Disconnect")) == "function" or type(yIndex(connection, "disconnect")) == "function"
end
local function yDisconnect(connection: any): boolean
    if not isValidConnection(connection) then return f end
    local disconnect = yIndex(connection, "Disconnect")
    if type(disconnect) ~= "function" then disconnect = yIndex(connection, "disconnect") end
    if type(disconnect) ~= "function" then return f end
    return pcall(disconnect, connection)
end
local function yConnect(signal: any, callback: (...any) -> (), usingOnce: boolean?): any
    local names = usingOnce and {"Once", "once", "Connect", "connect"} or {"Connect", "connect"}
    for _, name in ipairs(names) do
        local method = yIndex(signal, name)
        if type(method) == "function" then
            local reply, connection = pcall(method, signal, callback)
            if reply and isValidConnection(connection) then
                return connection
            end
        end
    end
    return nil
end
local function ySchedule(callback: () -> boolean, delayTime: number): boolean
    local taskLib = type(task) == "table" and task or yIndex(genv, "task")
    local taskDelay = taskLib and yIndex(taskLib, "delay")
    if type(taskDelay) == "function" then
        local reply = pcall(taskDelay, delayTime, callback)
        if reply then return t end
    end
    local delayFunction = type(delay) == "function" and delay or nil
    if type(delayFunction) == "function" then
        local reply = pcall(delayFunction, delayTime, callback)
        if reply then return t end
    end
    local taskSpawn = taskLib and yIndex(taskLib, "spawn")
    local taskWait = taskLib and yIndex(taskLib, "wait")
    if type(taskSpawn) == "function" and type(taskWait) == "function" then
        local reply = pcall(taskSpawn, function()
            pcall(taskWait, delayTime)
            callback()
        end)
        if reply then return t end
    end
    local spawnFunction = type(spawn) == "function" and spawn or nil
    local waitFunction = type(wait) == "function" and wait or nil
    if type(spawnFunction) == "function" and type(waitFunction) == "function" then
        local reply = pcall(spawnFunction, function()
            pcall(waitFunction, delayTime)
            callback()
        end)
        if reply then return t end
    end
    return callback()
end
local function yRestoreNow(obj: any, key: string): boolean
    local hooks = getHooks()
    local objectHooks = yIndex(hooks, obj)
    if type(objectHooks) ~= "table" then return f end
    local signalHooks = yIndex(objectHooks, key)
    if type(signalHooks) ~= "table" then return f end
    local success = t
    local connections = yIndex(signalHooks, "connections")
    if type(connections) == "table" then
        for index = #connections, 1, -1 do
            local connection = connections[index]
            if isValidConnection(connection) and not yDisconnect(connection) then
                success = f
            end
            connections[index] = nil
        end
    end
    objectHooks[key] = nil
    if next(objectHooks) == nil then
        hooks[obj] = nil
    end
    return success
end
function get_hook_connections(): { [any]: any }
    return getHooks()
end
function is_connection_hooked(obj: Instance?, key: string?): boolean
    if not isInstance(obj) or type(key) ~= "string" then return f end
    local objectHooks = yIndex(getHooks(), obj)
    if type(objectHooks) ~= "table" then return f end
    local signalHooks = yIndex(objectHooks, key)
    if type(signalHooks) ~= "table" then return f end
    local connections = yIndex(signalHooks, "connections")
    if type(connections) ~= "table" then return f end
    return #connections > 0
end
function get_connection_by_key(key: string): (RBXScriptSignal?, boolean)
    if type(key) ~= "string" then return nil, f end
    for _, objectHooks in pairs(getHooks()) do
        if type(objectHooks) == "table" then
            local signalHooks = yIndex(objectHooks, key)
            if type(signalHooks) == "table" then
                local signal = yIndex(signalHooks, "signal")
                if isSignal(signal) then
                    return signal, t
                end
            end
        end
    end
    return nil, f
end
function restore_connection(obj: Instance?, key: string?, delayTime: number?): boolean
    if not isInstance(obj) or type(key) ~= "string" then return f end
    local signalHooks = yIndex(yIndex(getHooks(), obj), key)
    if type(signalHooks) ~= "table" then return f end
    if type(delayTime) == "number" and delayTime > 0 then
        return ySchedule(function(): boolean
            local objectHooks = yIndex(getHooks(), obj)
            if type(objectHooks) ~= "table" then return f end
            if yIndex(objectHooks, key) ~= signalHooks then return f end
            return yRestoreNow(obj, key)
        end, delayTime)
    end
    return yRestoreNow(obj, key)
end
function restore_all_connections(delayTime: number?): boolean
    local entries = {}
    local hooks = getHooks()
    for obj, objectHooks in pairs(hooks) do
        if type(objectHooks) == "table" then
            for key, signalHooks in pairs(objectHooks) do
                if type(signalHooks) == "table" then
                    table.insert(entries, {object = obj, key = key, signalHooks = signalHooks})
                end
            end
        end
    end
    if #entries == 0 then return t end
    local function restoreEntries(): boolean
        local success = t
        for _, entry in ipairs(entries) do
            local objectHooks = yIndex(getHooks(), entry.object)
            if type(objectHooks) == "table" and yIndex(objectHooks, entry.key) == entry.signalHooks then
                if not yRestoreNow(entry.object, entry.key) then
                    success = f
                end
            end
        end
        return success
    end
    if type(delayTime) == "number" and delayTime > 0 then
        return ySchedule(restoreEntries, delayTime)
    end
    return restoreEntries()
end
function hook_connection(obj: Instance?, key: string?, signal: RBXScriptSignal?, func: ((...any) -> ())?, usingOnce: boolean?, autoRestore: boolean?): (string?, boolean)
    if not isInstance(obj) or type(key) ~= "string" or not isSignal(signal) or type(func) ~= "function" then
        return nil, f
    end
    if autoRestore then restore_connection(obj, key) end
    local hooks = getHooks()
    local objectHooks = yIndex(hooks, obj)
    if type(objectHooks) ~= "table" then
        objectHooks = {}
        hooks[obj] = objectHooks
    end
    local signalHooks = yIndex(objectHooks, key)
    if type(signalHooks) ~= "table" then
        signalHooks = {connections = {}}
        objectHooks[key] = signalHooks
    end
    local connections = yIndex(signalHooks, "connections")
    if type(connections) ~= "table" then
        connections = {}
        signalHooks.connections = connections
    end
    if #connections > 0 then
        if yIndex(signalHooks, "signal") == nil then
            signalHooks.signal = signal
        end
        return nil, f
    end
    local once = usingOnce == true
    local callback = function(...)
        pcall(func, ...)
        if once then
            restore_connection(obj, key)
        end
    end
    local connection = yConnect(signal, callback, once)
    if not connection then
        objectHooks[key] = nil
        if next(objectHooks) == nil then
            hooks[obj] = nil
        end
        return nil, f
    end
    signalHooks.signal = signal
    table.insert(connections, connection)
    return key, t
end
return hook_connection, restore_connection, is_connection_hooked, get_hook_connections, restore_all_connections, get_connection_by_key, set_connection_env
