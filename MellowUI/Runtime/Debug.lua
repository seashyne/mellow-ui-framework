local Debug = {}

local enabled = false
local profiling = false
local counts = {}
local latestRender = nil
local latestState = nil

function Debug.setEnabled(value)
    enabled = value == true
    return enabled
end

function Debug.isEnabled()
    return enabled
end

function Debug.profile(value)
    profiling = value ~= false
    enabled = enabled or profiling
    return profiling
end

function Debug.isProfiling()
    return profiling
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

function Debug.render(stats)
    latestRender = stats
    if not profiling then return end
    warn(string.format(
        "[MellowUI] render %.2fms | mounted=%d patched=%d destroyed=%d memoSkipped=%d propUpdates=%d",
        (stats.elapsed or 0) * 1000,
        stats.mounted or 0,
        stats.patched or 0,
        stats.destroyed or 0,
        stats.memoSkipped or 0,
        stats.propUpdates or 0
    ))
end

function Debug.stateChanged(state, value)
    latestState = {
        state = state,
        value = value,
        time = os.clock(),
    }
end

function Debug.lastRender()
    return latestRender
end

function Debug.lastState()
    return latestState
end

return Debug
