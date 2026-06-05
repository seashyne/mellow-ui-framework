--[[
    MellowUI / init.lua
    Public API for the Mellow UI Framework — Roblox Luau edition.

    Drop the MellowUI folder into ReplicatedStorage (or ServerScriptService
    for server GUIs), then in a LocalScript:

        local UI = require(game.ReplicatedStorage.MellowUI)

        local function App(props)
            return UI.Screen({
                Name = "MyScreen",
                Children = {
                    UI.TextLabel("Hello Mellow!", {
                        Size     = {300, 50},
                        Position = {"50%", "50%"},
                        TextColor = "#ffffff",
                        TextSize  = 24,
                    }),
                    UI.Button("Play", {
                        Size      = {200, 50},
                        Position  = {"50%", "60%"},
                        OnClick   = function()
                            print("Play clicked!")
                        end,
                    }),
                }
            })
        end

        local root = UI.createRoot("MyApp")
        root:render(UI.createElement(App, {}))

    API surface mirrors the Python v1 framework:
        UI.createElement(type, props, children?)
        UI.createRoot(name) → root
        root:render(element)
        root:bind(component, props?)
        root:unmount()
        UI.useState(initial)  → State
        UI.state(initial)     → callable State
        UI.computed(fn)       → derived callable State
        UI.store(table)       → table of callable States
        UI.batch(fn)          → batch many state writes into one notify pass
        UI.memo(Component)    → skip component render when props are unchanged
        UI.responsive(map)    → value for phone/tablet/desktop
        UI.inputMode()        → "mouse" | "keyboard" | "touch" | "gamepad"
        UI.StyleSheet(table)  → CSS-like class definitions
        UI.tween(to, options?) → animation tween spec
        UI.animation(spec)    → animation state table
        UI.action(remote, ...boundArgs) → RemoteEvent/RemoteFunction callback
        UI.command(name, ...boundArgs) → command/local-or-remote callback
        UI.field/form/validators       → form helpers
        UI.router/modal/toasts         → navigation helpers
        UI.Debug(true/false)  → enable dev warnings
        UI.Profile(true/false) → render timing + node counters
        UI.device()           → current device info
        UI.breakpoint()       → "phone" | "tablet" | "desktop"
        UI.isPhone/tablet/desktop()
        UI.context(default)   → context object
        UI.useContext(ctx)    → current context value
        UI.provide(ctx, value, children) → context provider element
        UI.cleanup(fn)        → run before next render/unmount
        state:set(value)
        state()               → get value
        state(value)          → set value
        state:subscribe(fn)   → unsub fn

    Built-in components (all return Elements):
        UI.Screen(props)
        UI.Frame(props)
        UI.Overflow(props)
        UI.VStack(props)
        UI.HStack(props)
        UI.Column(props)
        UI.Row(props)
        UI.Center(props)
        UI.Card(props)
        UI.CenterCard(props)
        UI.SafeArea(props)
        UI.Scale(value?)
        UI.AspectRatio(ratio?)
        UI.SizeConstraint(props)
        UI.TextSizeConstraint(props)
        UI.Title(text, props?)
        UI.MutedText(text, props?)
        UI.TextFit(text, props?)
        UI.Provider(ctx, value, props)
        UI.TextLabel(text, props?)
        UI.Button(text, props?)
        UI.PrimaryButton(text, props?)
        UI.SecondaryButton(text, props?)
        UI.DangerButton(text, props?)
        UI.ImageLabel(imageId, props?)
        UI.ImageButton(imageId, props?)
        UI.TextBox(placeholder, props?)
        UI.FieldBox(field, placeholder, props?)
        UI.ScrollingFrame(props)
        UI.AutoScroll(props)
        UI.VirtualList(props)
        UI.RouterView(router, screens, props?)
        UI.ModalLayer(modal, screens, props?)
        UI.ToastLayer(toasts, props?)
        UI.DevTools(props?)
        UI.ProgressBar(value, props?)
        UI.ListLayout(props?)
        UI.Padding(props)
        UI.Corner(radius?)
        UI.Stroke(props?)
]]

local Element    = require(script.Runtime.Element)
local Renderer   = require(script.Runtime.Renderer)
local State      = require(script.Runtime.State)
local Context    = require(script.Runtime.Context)
local Lifecycle  = require(script.Runtime.Lifecycle)
local Responsive = require(script.Runtime.Responsive)
local Components = require(script.Components)

-- ─── Core ────────────────────────────────────────────────────────────────────

local MellowUI = {}
MellowUI.Version = "1.3"

-- createElement(type, props, children?) — main factory
MellowUI.createElement = Element.create

-- createRoot(containerName) → Root
MellowUI.createRoot = Renderer.createRoot

function MellowUI.pick(...)
    local picked = {}
    for i = 1, select("#", ...) do
        local name = select(i, ...)
        picked[i] = MellowUI[name]
    end
    return table.unpack(picked)
end

function MellowUI.use(callback)
    return callback(MellowUI)
end

function MellowUI.App(name: any, component: any?, props: { [string]: any }?, parentOverride: Instance?)
    if type(name) == "function" then
        parentOverride = props
        props = component
        component = name
        name = "MellowApp"
    end
    local root = Renderer.createRoot(name or "MellowApp")
    root:bind(component, props, parentOverride)
    return root
end

-- useState(initial) → State
MellowUI.useState = State.use
MellowUI.state = State.use
MellowUI.store = State.store
MellowUI.computed = State.computed
MellowUI.batch = Components.batch
MellowUI.memo = Components.memo
MellowUI.binding = Components.binding
MellowUI.responsive = Components.responsive
MellowUI.device = Components.device
MellowUI.inputMode = Components.inputMode
MellowUI.breakpoint = Components.breakpoint
MellowUI.isPhone = Components.isPhone
MellowUI.isTablet = Components.isTablet
MellowUI.isDesktop = Components.isDesktop
MellowUI.isTouchInput = Components.isTouchInput
MellowUI.isGamepadInput = Components.isGamepadInput
MellowUI.isKeyboardInput = Components.isKeyboardInput
MellowUI.isMouseInput = Components.isMouseInput

MellowUI.context = Context.create
MellowUI.useContext = Components.useContext
MellowUI.Provider = Components.Provider
MellowUI.provide = Components.provide
MellowUI.cleanup = Lifecycle.cleanup

-- isElement(value) → boolean
MellowUI.isElement = Element.isElement

-- Theme helpers
MellowUI.Theme = Components.Theme
MellowUI.ThemeTokens = Components.ThemeTokens
MellowUI.StyleSheet = Components.StyleSheet
MellowUI.variant = Components.variant
MellowUI.tween = Components.tween
MellowUI.animation = Components.animation
MellowUI.action = Components.action
MellowUI.command = Components.command
MellowUI.on = Components.on
MellowUI.registerCommand = Components.registerCommand
MellowUI.runCommand = Components.runCommand
MellowUI.field = Components.field
MellowUI.form = Components.form
MellowUI.validate = Components.validate
MellowUI.debounce = Components.debounce
MellowUI.validators = Components.validators
MellowUI.router = Components.router
MellowUI.screen = Components.screen
MellowUI.modal = Components.modal
MellowUI.toasts = Components.toasts
MellowUI.Debug = Components.Debug
MellowUI.Profile = Components.Profile
MellowUI.color = Components.color
MellowUI.styles = Components.styles

-- ─── Built-in components ─────────────────────────────────────────────────────

MellowUI.Screen        = Components.Screen
MellowUI.Frame         = Components.Frame
MellowUI.Overflow      = Components.Overflow
MellowUI.VStack        = Components.VStack
MellowUI.HStack        = Components.HStack
MellowUI.Column        = Components.Column
MellowUI.Row           = Components.Row
MellowUI.Center        = Components.Center
MellowUI.Card          = Components.Card
MellowUI.CenterCard    = Components.CenterCard
MellowUI.SafeArea      = Components.SafeArea
MellowUI.Scale         = Components.Scale
MellowUI.AspectRatio   = Components.AspectRatio
MellowUI.SizeConstraint= Components.SizeConstraint
MellowUI.TextSizeConstraint= Components.TextSizeConstraint
MellowUI.Title         = Components.Title
MellowUI.MutedText     = Components.MutedText
MellowUI.TextLabel     = Components.TextLabel
MellowUI.TextFit       = Components.TextFit
MellowUI.Button        = Components.Button
MellowUI.PrimaryButton = Components.PrimaryButton
MellowUI.SecondaryButton= Components.SecondaryButton
MellowUI.DangerButton  = Components.DangerButton
MellowUI.ImageLabel    = Components.ImageLabel
MellowUI.ImageButton   = Components.ImageButton
MellowUI.TextBox       = Components.TextBox
MellowUI.FieldBox      = Components.FieldBox
MellowUI.ScrollingFrame= Components.ScrollingFrame
MellowUI.AutoScroll    = Components.AutoScroll
MellowUI.VirtualList   = Components.VirtualList
MellowUI.RouterView    = Components.RouterView
MellowUI.ModalLayer    = Components.ModalLayer
MellowUI.ToastLayer    = Components.ToastLayer
MellowUI.ConfirmModal  = Components.ConfirmModal
MellowUI.DevTools      = Components.DevTools
MellowUI.ProgressBar   = Components.ProgressBar
MellowUI.ListLayout    = Components.ListLayout
MellowUI.Padding       = Components.Padding
MellowUI.Corner        = Components.Corner
MellowUI.Stroke        = Components.Stroke

return MellowUI
