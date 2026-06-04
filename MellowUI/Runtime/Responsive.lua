local State = require(script.Parent.State)

local Responsive = {}

local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local deviceState = State.use(nil)
local started = false

local function getViewport()
    local camera = workspace.CurrentCamera
    if camera then
        return camera.ViewportSize
    end
    return Vector2.new(1280, 720)
end

local function classify(viewport)
    local shortSide = math.min(viewport.X, viewport.Y)
    local longSide = math.max(viewport.X, viewport.Y)
    local touch = UserInputService.TouchEnabled
    local gamepad = UserInputService.GamepadEnabled
    local mouse = UserInputService.MouseEnabled

    local breakpoint = "desktop"
    if touch and shortSide < 700 then
        breakpoint = "phone"
    elseif touch and shortSide < 1050 then
        breakpoint = "tablet"
    elseif longSide < 1000 then
        breakpoint = "phone"
    elseif longSide < 1400 then
        breakpoint = "tablet"
    end

    return {
        breakpoint = breakpoint,
        viewport = viewport,
        shortSide = shortSide,
        longSide = longSide,
        touch = touch,
        mouse = mouse,
        gamepad = gamepad,
        scale = breakpoint == "phone" and 0.86 or breakpoint == "tablet" and 0.94 or 1,
        minButtonSize = touch and 48 or 36,
    }
end

local function refresh()
    deviceState(classify(getViewport()))
end

function Responsive.start()
    if started then return end
    started = true
    refresh()

    local function watchCamera(camera)
        if camera then
            camera:GetPropertyChangedSignal("ViewportSize"):Connect(refresh)
        end
    end

    watchCamera(workspace.CurrentCamera)
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        watchCamera(workspace.CurrentCamera)
        refresh()
    end)
    UserInputService.LastInputTypeChanged:Connect(refresh)
end

function Responsive.info()
    Responsive.start()
    return deviceState()
end

function Responsive.breakpoint()
    return Responsive.info().breakpoint
end

function Responsive.viewport()
    return Responsive.info().viewport
end

function Responsive.scale()
    return Responsive.info().scale
end

function Responsive.minButtonSize()
    return Responsive.info().minButtonSize
end

function Responsive.isPhone()
    return Responsive.breakpoint() == "phone"
end

function Responsive.isTablet()
    return Responsive.breakpoint() == "tablet"
end

function Responsive.isDesktop()
    return Responsive.breakpoint() == "desktop"
end

function Responsive.value(options)
    local info = Responsive.info()
    if options == nil then
        return nil
    end
    return options[info.breakpoint]
        or (info.touch and options.touch)
        or (info.mouse and options.mouse)
        or options.default
        or options.desktop
end

function Responsive.safePadding(extra)
    Responsive.info()
    local topLeft, bottomRight = GuiService:GetGuiInset()
    extra = extra or {}
    local all = extra.All or 0

    return {
        Top = (extra.Top or all) + topLeft.Y,
        Left = (extra.Left or all) + topLeft.X,
        Right = (extra.Right or all) + bottomRight.X,
        Bottom = (extra.Bottom or all) + bottomRight.Y,
    }
end

return Responsive
