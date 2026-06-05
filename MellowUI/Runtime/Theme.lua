local Theme = {}

local tokens = {
    spacing = { xs = 4, sm = 8, md = 12, lg = 16, xl = 24 },
    radius = { sm = 6, md = 10, lg = 14 },
    typography = {
        title = { font = "GothamBold", size = 24 },
        body = { font = "Gotham", size = 14 },
        button = { font = "GothamMedium", size = 16 },
    },
    shadow = {
        panel = { transparency = 0.35, thickness = 1 },
    },
    variants = {
        button = {
            primary = { BackgroundColor = "Primary", TextColor = "#ffffff" },
            secondary = { BackgroundColor = "Secondary", TextColor = "Text" },
            danger = { BackgroundColor = "#e5484d", TextColor = "#ffffff" },
        },
        panel = {
            compact = { Padding = 10, Radius = 8 },
            comfortable = { Padding = 16, Radius = 12 },
        },
        text = {
            title = { Font = "GothamBold", TextSize = 24, TextColor = "Text" },
            muted = { Font = "Gotham", TextSize = 14, TextColor = "TextMuted" },
        },
    },
}

local function merge(target, source)
    for key, value in pairs(source or {}) do
        if type(value) == "table" and type(target[key]) == "table" then
            merge(target[key], value)
        else
            target[key] = value
        end
    end
end

function Theme.extend(nextTokens)
    merge(tokens, nextTokens or {})
    return tokens
end

function Theme.get(path)
    local current = tokens
    for part in string.gmatch(path, "[^%.]+") do
        current = current and current[part]
    end
    return current
end

function Theme.variant(path, props)
    local base = Theme.get("variants." .. path) or {}
    local merged = {}
    merge(merged, base)
    merge(merged, props or {})
    return merged
end

return Theme
