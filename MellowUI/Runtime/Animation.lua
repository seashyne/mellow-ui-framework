local TweenService = game:GetService("TweenService")

local Animation = {}

local function hexToColor3(hex)
    hex = string.gsub(hex, "^#", "")
    if #hex == 3 then
        hex = hex:sub(1, 1):rep(2) .. hex:sub(2, 2):rep(2) .. hex:sub(3, 3):rep(2)
    end
    return Color3.new(
        (tonumber(hex:sub(1, 2), 16) or 255) / 255,
        (tonumber(hex:sub(3, 4), 16) or 255) / 255,
        (tonumber(hex:sub(5, 6), 16) or 255) / 255
    )
end

local function toUDim2(value, positionMode)
    if typeof(value) == "UDim2" then return value end
    if type(value) ~= "table" then return UDim2.fromOffset(0, 0) end

    local function dim(v)
        if type(v) == "string" and v:sub(-1) == "%" then
            return UDim.new((tonumber(v:sub(1, -2)) or 0) / 100, 0)
        end
        if positionMode and type(v) == "number" and v <= 1 and math.floor(v) ~= v then
            return UDim.new(v, 0)
        end
        return UDim.new(0, tonumber(v) or 0)
    end

    return UDim2.new(dim(value[1]).Scale, dim(value[1]).Offset, dim(value[2]).Scale, dim(value[2]).Offset)
end

local propMap = {
    Size = function(value) return "Size", toUDim2(value, false) end,
    Position = function(value) return "Position", toUDim2(value, true) end,
    BackgroundTransparency = function(value) return "BackgroundTransparency", value end,
    TextTransparency = function(value) return "TextTransparency", value end,
    ImageTransparency = function(value) return "ImageTransparency", value end,
    Rotation = function(value) return "Rotation", value end,
    BackgroundColor = function(value)
        return "BackgroundColor3", type(value) == "string" and hexToColor3(value) or value
    end,
    TextColor = function(value)
        return "TextColor3", type(value) == "string" and hexToColor3(value) or value
    end,
    ImageColor = function(value)
        return "ImageColor3", type(value) == "string" and hexToColor3(value) or value
    end,
    Scale = function(value) return "Scale", value end,
}

local function resolveTarget(instance, propName)
    if propName == "Scale" and not instance:IsA("UIScale") then
        local scale = instance:FindFirstChildOfClass("UIScale")
        if not scale then
            scale = Instance.new("UIScale")
            scale.Parent = instance
        end
        return scale
    end
    return instance
end

function Animation.toTweenGoal(instance, props)
    local grouped = {}
    for key, value in pairs(props or {}) do
        local mapper = propMap[key]
        if mapper then
            local propName, propValue = mapper(value)
            local target = resolveTarget(instance, key)
            grouped[target] = grouped[target] or {}
            grouped[target][propName] = propValue
        end
    end
    return grouped
end

function Animation.apply(instance, props)
    for target, goal in pairs(Animation.toTweenGoal(instance, props)) do
        for prop, value in pairs(goal) do
            target[prop] = value
        end
    end
end

local function tweenInfo(spec)
    local easingStyle = spec.Easing or spec.EasingStyle or "Quad"
    local easingDirection = spec.Direction or spec.EasingDirection or "Out"

    return TweenInfo.new(
        spec.Time or spec.Duration or 0.18,
        Enum.EasingStyle[easingStyle] or Enum.EasingStyle.Quad,
        Enum.EasingDirection[easingDirection] or Enum.EasingDirection.Out,
        spec.RepeatCount or 0,
        spec.Reverses or false,
        spec.Delay or 0
    )
end

function Animation.play(instance, spec)
    if not instance or type(spec) ~= "table" then return {} end

    if spec.From then
        Animation.apply(instance, spec.From)
    end

    local to = spec.To or spec.to or spec
    local reserved = {
        From = true,
        To = true,
        from = true,
        to = true,
        Time = true,
        Duration = true,
        Easing = true,
        EasingStyle = true,
        Direction = true,
        EasingDirection = true,
        RepeatCount = true,
        Reverses = true,
        Delay = true,
    }

    if to == spec then
        to = {}
        for key, value in pairs(spec) do
            if not reserved[key] then
                to[key] = value
            end
        end
    end

    local tweens = {}
    for target, goal in pairs(Animation.toTweenGoal(instance, to)) do
        local tween = TweenService:Create(target, tweenInfo(spec), goal)
        table.insert(tweens, tween)
        tween:Play()
    end
    return tweens
end

function Animation.get(spec, key)
    if type(spec) ~= "table" then return nil end
    return spec[key] or spec[string.lower(key)]
end

return Animation
