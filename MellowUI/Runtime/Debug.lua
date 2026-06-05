local Debug = {}

local enabled = false
local counts = {}

function Debug.setEnabled(value)
    enabled = value == true
    return enabled
end

function Debug.isEnabled()
    return enabled
end

function Debug.warn(message)
    if enabled then
        warn("[MellowUI] " .. tostring(message))
    end
end

function Debug.count(name)
    if not enabled then return end
    counts[name] = (counts[name] or 0) + 1
    if counts[name] == 30 or counts[name] % 100 == 0 then
        warn("[MellowUI] " .. name .. " called " .. tostring(counts[name]) .. " times")
    end
end

return Debug
