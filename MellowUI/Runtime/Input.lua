local UserInputService = game:GetService("UserInputService")
local State = require(script.Parent.State)

local Input = {}

local modeState = State.use("mouse")
local started = false

local function classify(inputType)
    if tostring(inputType):find("Touch") then
        return "touch"
    end
    if tostring(inputType):find("Gamepad") then
        return "gamepad"
    end
    if tostring(inputType):find("Keyboard") then
        return "keyboard"
    end
    return "mouse"
end

function Input.start()
    if started then return end
    started = true
    modeState(classify(UserInputService:GetLastInputType()))
    UserInputService.LastInputTypeChanged:Connect(function(inputType)
        modeState(classify(inputType))
    end)
end

function Input.mode()
    Input.start()
    return modeState()
end

function Input.isTouch()
    return Input.mode() == "touch"
end

function Input.isGamepad()
    return Input.mode() == "gamepad"
end

function Input.isKeyboard()
    return Input.mode() == "keyboard"
end

function Input.isMouse()
    return Input.mode() == "mouse"
end

return Input
