local Debug = require(script.Parent.Debug)
local Input = require(script.Parent.Input)
local Responsive = require(script.Parent.Responsive)

local DevTools = {}

function DevTools.info()
    return {
        render = Debug.lastRender(),
        state = Debug.lastState(),
        input = Input.mode(),
        breakpoint = Responsive.breakpoint(),
    }
end

return DevTools
