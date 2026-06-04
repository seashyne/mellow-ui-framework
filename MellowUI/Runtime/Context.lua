local Context = {}
Context.__index = Context

local currentValues = {}

function Context.create(defaultValue: any)
    return setmetatable({
        defaultValue = defaultValue,
    }, Context)
end

function Context.get(ctx)
    local stack = currentValues[ctx]
    if stack and #stack > 0 then
        return stack[#stack]
    end
    return ctx.defaultValue
end

function Context.with(ctx, value, callback)
    local stack = currentValues[ctx]
    if not stack then
        stack = {}
        currentValues[ctx] = stack
    end

    table.insert(stack, value)
    local ok, result = pcall(callback)
    table.remove(stack)

    if not ok then
        error(result, 2)
    end

    return result
end

return Context
