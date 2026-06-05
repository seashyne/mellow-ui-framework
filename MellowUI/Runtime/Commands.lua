local Actions = require(script.Parent.Actions)
local Commands = {}

local handlers = {}

local function packedCall(handler, args)
    return handler(table.unpack(args, 1, args.n))
end

function Commands.register(name, handler)
    handlers[name] = handler
    return function()
        if handlers[name] == handler then
            handlers[name] = nil
        end
    end
end

function Commands.run(name, ...)
    local handler = handlers[name]
    if handler then
        return packedCall(handler, table.pack(...))
    end

    return Actions.action(name, ... )()
end

function Commands.command(name, ...)
    local boundArgs = table.pack(...)
    return function(...)
        local callArgs = table.pack(...)
        local args = {}
        for i = 1, boundArgs.n do
            table.insert(args, boundArgs[i])
        end
        for i = 1, callArgs.n do
            table.insert(args, callArgs[i])
        end
        return Commands.run(name, table.unpack(args))
    end
end

Commands.on = Commands.command

return Commands
