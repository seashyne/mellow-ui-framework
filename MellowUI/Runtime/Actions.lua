local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debug = require(script.Parent.Debug)

local Actions = {}

local function resolveRemote(remote)
    if typeof(remote) == "Instance" then
        return remote
    end

    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes then
        local found = remotes:FindFirstChild(tostring(remote))
        if found then return found end
    end

    return ReplicatedStorage:FindFirstChild(tostring(remote))
end

function Actions.action(remote, ...)
    local boundArgs = table.pack(...)

    return function(...)
        local instance = resolveRemote(remote)
        if not instance then
            Debug.warn("Remote not found: " .. tostring(remote))
            return nil
        end

        local callArgs = table.pack(...)
        local args = {}
        for i = 1, boundArgs.n do
            table.insert(args, boundArgs[i])
        end
        for i = 1, callArgs.n do
            table.insert(args, callArgs[i])
        end

        if instance:IsA("RemoteEvent") then
            instance:FireServer(table.unpack(args))
            return nil
        end

        if instance:IsA("RemoteFunction") then
            return instance:InvokeServer(table.unpack(args))
        end

        Debug.warn("Instance is not RemoteEvent/RemoteFunction: " .. instance:GetFullName())
        return nil
    end
end

return Actions
