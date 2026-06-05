local State = require(script.Parent.State)

local Navigation = {}

function Navigation.router(initial)
    local route = State.use(initial or "home")
    local params = State.use({})
    local stack = { initial or "home" }

    local router = {
        route = route,
        params = params,
        stack = stack,
    }

    function router:push(name, nextParams)
        table.insert(stack, name)
        params(nextParams or {})
        route(name)
    end

    function router:replace(name, nextParams)
        stack[#stack] = name
        params(nextParams or {})
        route(name)
    end

    function router:back()
        if #stack > 1 then
            table.remove(stack)
        end
        route(stack[#stack])
    end

    return router
end

function Navigation.modal()
    local current = State.use(nil)
    local props = State.use({})
    return {
        current = current,
        props = props,
        open = function(_, name, nextProps)
            props(nextProps or {})
            current(name)
        end,
        close = function()
            current(nil)
            props({})
        end,
    }
end

function Navigation.toasts()
    local list = State.use({})
    local api = { list = list }

    function api:push(message, options)
        local nextList = table.clone(list())
        table.insert(nextList, {
            id = tostring(os.clock()) .. tostring(math.random(1, 9999)),
            message = message,
            kind = options and options.kind or "info",
        })
        list(nextList)
        task.delay(options and options.duration or 2.5, function()
            api:remove(nextList[#nextList].id)
        end)
    end

    function api:remove(id)
        local nextList = {}
        for _, toast in ipairs(list()) do
            if toast.id ~= id then
                table.insert(nextList, toast)
            end
        end
        list(nextList)
    end

    return api
end

return Navigation
