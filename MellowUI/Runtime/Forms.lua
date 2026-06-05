local State = require(script.Parent.State)

local Forms = {}

local validators = {}

function validators.required(message)
    return function(value)
        if value == nil or tostring(value) == "" then
            return message or "Required"
        end
        return nil
    end
end

function validators.min(length, message)
    return function(value)
        if #tostring(value or "") < length then
            return message or ("Min " .. tostring(length) .. " characters")
        end
        return nil
    end
end

function validators.pattern(pattern, message)
    return function(value)
        if not string.match(tostring(value or ""), pattern) then
            return message or "Invalid format"
        end
        return nil
    end
end

function Forms.validate(value, rules)
    for _, rule in ipairs(rules or {}) do
        local result = rule(value)
        if result then
            return false, result
        end
    end
    return true, nil
end

function Forms.field(initial, rules)
    local value = State.use(initial or "")
    local errorState = State.use(nil)
    local touched = State.use(false)

    local field = {
        value = value,
        error = errorState,
        touched = touched,
        rules = rules or {},
    }

    function field:set(nextValue)
        value(nextValue)
        if touched() then
            field:validate()
        end
        return nextValue
    end

    function field:validate()
        touched(true)
        local ok, message = Forms.validate(value(), field.rules)
        errorState(message)
        return ok, message
    end

    function field:props(extra)
        local props = extra or {}
        props.Text = value
        props.OnChanged = function(text)
            field:set(text)
            if extra and extra.OnChanged then
                extra.OnChanged(text)
            end
        end
        return props
    end

    return field
end

function Forms.form(fields)
    local form = {
        fields = fields or {},
    }

    function form:values()
        local values = {}
        for name, field in pairs(self.fields) do
            values[name] = field.value()
        end
        return values
    end

    function form:validate()
        local ok = true
        for _, field in pairs(self.fields) do
            local fieldOk = field:validate()
            ok = ok and fieldOk
        end
        return ok
    end

    function form:submit(callback)
        return function()
            if form:validate() then
                callback(form:values())
            end
        end
    end

    return form
end

function Forms.debounce(callback, delaySeconds)
    local token = 0
    return function(...)
        token += 1
        local current = token
        local args = table.pack(...)
        task.delay(delaySeconds or 0.25, function()
            if current == token then
                callback(table.unpack(args, 1, args.n))
            end
        end)
    end
end

Forms.validators = validators

return Forms
