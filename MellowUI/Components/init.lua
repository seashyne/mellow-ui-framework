--[[
    MellowUI / Components / init.lua
    Built-in component helpers — thin wrappers around createElement
    that match the Python API 1-to-1.

    All helpers are callable and return a MellowUI Element.
]]

local Element = require(script.Parent.Parent.Runtime.Element)
local State = require(script.Parent.Parent.Runtime.State)
local Context = require(script.Parent.Parent.Runtime.Context)
local Responsive = require(script.Parent.Parent.Runtime.Responsive)
local Actions = require(script.Parent.Parent.Runtime.Actions)
local Commands = require(script.Parent.Parent.Runtime.Commands)
local Forms = require(script.Parent.Parent.Runtime.Forms)
local Navigation = require(script.Parent.Parent.Runtime.Navigation)
local ThemeRuntime = require(script.Parent.Parent.Runtime.Theme)
local DevToolsRuntime = require(script.Parent.Parent.Runtime.DevTools)
local Input = require(script.Parent.Parent.Runtime.Input)
local Debug = require(script.Parent.Parent.Runtime.Debug)
local create  = Element.create

local Components = {}

local theme = {
    Primary = "#8050ff",
    PrimaryHover = "#9064ff",
    Secondary = "#2a2a3a",
    Surface = "#1a1a2e",
    SurfaceRaised = "#20203a",
    Stroke = "#3a3a5a",
    Text = "#f0f0ff",
    TextMuted = "#aaaacc",
}

local styleRegistry = {}

local function splitArgs(value)
    local args = {}
    for part in string.gmatch(value, "([^,]+)") do
        table.insert(args, string.gsub(part, "^%s*(.-)%s*$", "%1"))
    end
    return args
end

local function isResponsiveMap(value)
    return type(value) == "table"
        and (value.phone ~= nil or value.tablet ~= nil or value.desktop ~= nil
            or value.touch ~= nil or value.mouse ~= nil or value.default ~= nil)
end

local function resolveStyleValue(value, axis)
    if isResponsiveMap(value) then
        return resolveStyleValue(Responsive.value(value), axis)
    end

    if type(value) ~= "string" then
        return value
    end

    local viewport = Responsive.viewport()
    local trimmed = string.gsub(value, "^%s*(.-)%s*$", "%1")

    local inner = string.match(trimmed, "^min%((.*)%)$")
    if inner then
        local args = splitArgs(inner)
        return math.min(resolveStyleValue(args[1], axis) or 0, resolveStyleValue(args[2], axis) or 0)
    end

    inner = string.match(trimmed, "^max%((.*)%)$")
    if inner then
        local args = splitArgs(inner)
        return math.max(resolveStyleValue(args[1], axis) or 0, resolveStyleValue(args[2], axis) or 0)
    end

    inner = string.match(trimmed, "^clamp%((.*)%)$")
    if inner then
        local args = splitArgs(inner)
        local low = resolveStyleValue(args[1], axis) or 0
        local mid = resolveStyleValue(args[2], axis) or 0
        local high = resolveStyleValue(args[3], axis) or mid
        return math.clamp(mid, low, high)
    end

    inner = string.match(trimmed, "^calc%((.*)%)$")
    if inner then
        return resolveStyleValue(inner, axis)
    end

    local left, op, right = string.match(trimmed, "^(.-)%s*([%+%-])%s*(.-)$")
    if left and right and left ~= "" and right ~= "" then
        local a = resolveStyleValue(left, axis) or 0
        local b = resolveStyleValue(right, axis) or 0
        return op == "+" and (a + b) or (a - b)
    end

    if trimmed == "screen" then
        return axis == "x" and viewport.X or viewport.Y
    end

    local number = tonumber(string.match(trimmed, "^([%d%.%-]+)px$"))
    if number then return number end

    number = tonumber(string.match(trimmed, "^([%d%.%-]+)vw$"))
    if number then return viewport.X * number / 100 end

    number = tonumber(string.match(trimmed, "^([%d%.%-]+)vh$"))
    if number then return viewport.Y * number / 100 end

    number = tonumber(string.match(trimmed, "^([%d%.%-]+)%%$"))
    if number then return tostring(number) .. "%" end

    return tonumber(trimmed) or trimmed
end

local function resolveColor(value)
    if type(value) == "string" and string.sub(value, 1, 1) ~= "#" and theme[value] then
        return theme[value]
    end
    return value
end

local function mergeStyle(target, style)
    if not style then return end
    if isResponsiveMap(style) then
        style = Responsive.value(style)
    end
    if type(style) ~= "table" then return end

    local width = style.width or style.w
    local height = style.height or style.h
    if width ~= nil or height ~= nil then
        local base = target.Size or {0, 0}
        target.Size = {
            width ~= nil and resolveStyleValue(width, "x") or base[1],
            height ~= nil and resolveStyleValue(height, "y") or base[2],
        }
    end

    local maxWidth = style.maxWidth
    local maxHeight = style.maxHeight
    local minWidth = style.minWidth
    local minHeight = style.minHeight
    if maxWidth ~= nil or maxHeight ~= nil or minWidth ~= nil or minHeight ~= nil then
        target._StyleChildren = target._StyleChildren or {}
        table.insert(target._StyleChildren, create("SizeConstraint", {
            MaxSize = {
                maxWidth ~= nil and resolveStyleValue(maxWidth, "x") or 100000,
                maxHeight ~= nil and resolveStyleValue(maxHeight, "y") or 100000,
            },
            MinSize = {
                minWidth ~= nil and resolveStyleValue(minWidth, "x") or 0,
                minHeight ~= nil and resolveStyleValue(minHeight, "y") or 0,
            },
        }))
    end

    if style.padding ~= nil then target.Padding = resolveStyleValue(style.padding, "x") end
    if style.gap ~= nil then target.Gap = resolveStyleValue(style.gap, "x") end
    if style.radius ~= nil then target.Radius = resolveStyleValue(style.radius, "x") end
    if style.bg ~= nil then target.BackgroundColor = resolveColor(style.bg) end
    if style.background ~= nil then target.BackgroundColor = resolveColor(style.background) end
    if style.backgroundColor ~= nil then target.BackgroundColor = resolveColor(style.backgroundColor) end
    if style.textColor ~= nil then target.TextColor = resolveColor(style.textColor) end
    if style.color ~= nil then target.TextColor = resolveColor(style.color) end
    if style.font ~= nil then target.Font = style.font end
    if style.textSize ~= nil then target.TextSize = resolveStyleValue(style.textSize, "y") end
    if style.textWrap ~= nil then target.TextWrapped = style.textWrap end
    if style.textScaled ~= nil then target.TextScaled = style.textScaled end
    if style.textTruncate ~= nil then target.TextTruncate = style.textTruncate end
    if style.textFit ~= nil then
        target.TextScaled = true
        target.TextWrapped = true
        target._StyleChildren = target._StyleChildren or {}
        local fit = type(style.textFit) == "table" and style.textFit or {}
        table.insert(target._StyleChildren, create("TextSizeConstraint", {
            MinTextSize = fit.min or fit.Min or fit.MinTextSize or 12,
            MaxTextSize = fit.max or fit.Max or fit.MaxTextSize or target.TextSize or 24,
        }))
    end
    if style.align ~= nil then target.Align = style.align end
    if style.justify ~= nil then target.Justify = style.justify end
    if style.opacity ~= nil then target.BackgroundTransparency = 1 - style.opacity end
    if style.overflow == "clip" or style.overflow == "hidden" or style.overflow == "scroll" then
        target.ClipsDescendants = true
    end

    if style.scale ~= nil then
        target._StyleChildren = target._StyleChildren or {}
        table.insert(target._StyleChildren, create("Scale", {
            Scale = resolveStyleValue(style.scale, "x"),
        }))
    end

    if style.aspect ~= nil or style.aspectRatio ~= nil then
        target._StyleChildren = target._StyleChildren or {}
        table.insert(target._StyleChildren, create("AspectRatio", {
            Ratio = style.aspect or style.aspectRatio,
        }))
    end

    if style.animate ~= nil then target.Animate = style.animate end
    if style.enter ~= nil or style.hover ~= nil or style.press ~= nil or style.rest ~= nil or style.update ~= nil then
        target.Animate = target.Animate or {}
        if style.enter then target.Animate.Enter = style.enter end
        if style.hover then target.Animate.Hover = style.hover end
        if style.press then target.Animate.Press = style.press end
        if style.rest then target.Animate.Rest = style.rest end
        if style.update then target.Animate.Update = style.update end
    end
end

local function applyClassesAndStyle(props, target)
    local class = props and (props.class or props.Class)
    if type(class) == "string" then
        if not styleRegistry[class] then
            Debug.warn("Unknown style class: " .. class)
        end
        mergeStyle(target, styleRegistry[class])
    elseif type(class) == "table" then
        if #class > 0 then
            for _, item in ipairs(class) do
                if type(item) == "string" then
                    if not styleRegistry[item] then
                        Debug.warn("Unknown style class: " .. item)
                    end
                    mergeStyle(target, styleRegistry[item])
                else
                    mergeStyle(target, item)
                end
            end
        else
            mergeStyle(target, class)
        end
    end
    mergeStyle(target, props and (props.style or props.Style))
end

local function copyProps(props)
    local merged = {}
    if props then
        for k, v in pairs(props) do
            if type(k) ~= "number" and k ~= "class" and k ~= "Class" and k ~= "style" and k ~= "Style" then
                merged[k] = v
            end
        end
    end
    applyClassesAndStyle(props, merged)
    return merged
end

local function appendChildren(target, children)
    if children == nil then return end
    if Element.isElement(children) then
        table.insert(target, children)
        return
    end
    if type(children) == "table" then
        for _, child in ipairs(children) do
            appendChildren(target, child)
        end
        return
    end
    table.insert(target, children)
end

local function withChildren(props, firstChildren)
    local merged = copyProps(props)
    local children = {}
    appendChildren(children, firstChildren)
    appendChildren(children, merged._StyleChildren)
    merged._StyleChildren = nil
    appendChildren(children, props)
    appendChildren(children, merged.Children)
    merged.Children = children
    return merged
end

local function normalizeProps(props)
    return withChildren(props)
end

local function normalizeActionProps(props, onClick)
    if type(props) == "function" then
        return { OnClick = props }
    end
    local merged = normalizeProps(props)
    if onClick then
        merged.OnClick = onClick
    end
    return merged
end

function Components.Theme(tokens)
    for k, v in pairs(tokens or {}) do
        theme[k] = v
    end
    return theme
end

function Components.ThemeTokens(tokens)
    return ThemeRuntime.extend(tokens)
end

function Components.variant(path, props)
    local result = ThemeRuntime.variant(path, props)
    if result.BackgroundColor then result.BackgroundColor = resolveColor(result.BackgroundColor) end
    if result.TextColor then result.TextColor = resolveColor(result.TextColor) end
    if result.Color then result.Color = resolveColor(result.Color) end
    return result
end

function Components.StyleSheet(definitions)
    for name, style in pairs(definitions or {}) do
        styleRegistry[name] = style
    end
    return definitions or {}
end

function Components.tween(to, options)
    local spec = {}
    options = options or {}
    for key, value in pairs(options) do
        spec[key] = value
    end
    spec.To = to
    return spec
end

function Components.animation(spec)
    return spec or {}
end

function Components.memo(component, compare)
    return {
        __mellowMemo = true,
        Component = component,
        Compare = compare,
    }
end

function Components.batch(callback)
    return State.batch(callback)
end

function Components.binding(state)
    return state
end

function Components.action(remote, ...)
    return Actions.action(remote, ...)
end

function Components.command(name, ...)
    return Commands.command(name, ...)
end

Components.on = Components.command

function Components.registerCommand(name, handler)
    return Commands.register(name, handler)
end

function Components.runCommand(name, ...)
    return Commands.run(name, ...)
end

function Components.field(initial, rules)
    return Forms.field(initial, rules)
end

function Components.form(fields)
    return Forms.form(fields)
end

function Components.validate(value, rules)
    return Forms.validate(value, rules)
end

function Components.debounce(callback, delaySeconds)
    return Forms.debounce(callback, delaySeconds)
end

Components.validators = Forms.validators

function Components.router(initial)
    return Navigation.router(initial)
end

function Components.modal()
    return Navigation.modal()
end

function Components.toasts()
    return Navigation.toasts()
end

function Components.Debug(value)
    return Debug.setEnabled(value)
end

function Components.Profile(value)
    return Debug.profile(value)
end

function Components.screen(name, component)
    return {
        Name = name,
        Component = component,
    }
end

function Components.Provider(ctx, value, props)
    local children = props
    if type(props) == "function" then
        children = { create(props, {}) }
    end
    return create("Provider", {
        Context = ctx,
        Value = value,
        Children = children,
    })
end

function Components.provide(ctx, value, props)
    return Components.Provider(ctx, value, props)
end

function Components.useContext(ctx)
    return Context.get(ctx)
end

function Components.device()
    return Responsive.info()
end

function Components.inputMode()
    return Input.mode()
end

function Components.isTouchInput()
    return Input.isTouch()
end

function Components.isGamepadInput()
    return Input.isGamepad()
end

function Components.isKeyboardInput()
    return Input.isKeyboard()
end

function Components.isMouseInput()
    return Input.isMouse()
end

function Components.breakpoint()
    return Responsive.breakpoint()
end

function Components.isPhone()
    return Responsive.isPhone()
end

function Components.isTablet()
    return Responsive.isTablet()
end

function Components.isDesktop()
    return Responsive.isDesktop()
end

function Components.responsive(options)
    return Responsive.value(options)
end

function Components.color(name)
    return theme[name] or name
end

Components.styles = {}

function Components.styles.Card(props)
    local merged = normalizeProps(props)
    local existingChildren = merged.Children
    merged.BackgroundColor = merged.BackgroundColor or theme.Surface
    merged.BorderSizePixel = merged.BorderSizePixel or 0
    merged.Children = {
        Components.Corner(merged.Radius or 12),
        Components.Stroke({
            Thickness = merged.StrokeThickness or 1,
            Color = merged.StrokeColor or theme.Stroke,
            Transparency = merged.StrokeTransparency,
        }),
        Components.Padding({ All = merged.Padding or 16 }),
    }
    appendChildren(merged.Children, existingChildren)
    merged.Radius = nil
    merged.Padding = nil
    merged.StrokeColor = nil
    merged.StrokeThickness = nil
    merged.StrokeTransparency = nil
    return merged
end

function Components.styles.PrimaryButton(props)
    local merged = normalizeActionProps(props)
    local existingChildren = merged.Children
    merged.BackgroundColor = merged.BackgroundColor or theme.Primary
    merged.TextColor = merged.TextColor or "#ffffff"
    merged.TextSize = merged.TextSize or 16
    merged.Font = merged.Font or "GothamMedium"
    merged.BorderSizePixel = merged.BorderSizePixel or 0
    local minButtonSize = merged.MinSize or {Responsive.minButtonSize(), Responsive.minButtonSize()}
    merged.Children = {
        Components.Corner(merged.Radius or 10),
        Components.SizeConstraint({ MinSize = minButtonSize }),
    }
    appendChildren(merged.Children, existingChildren)
    merged.Radius = nil
    merged.MinSize = nil
    return merged
end

function Components.styles.SecondaryButton(props)
    local merged = Components.styles.PrimaryButton(props)
    merged.BackgroundColor = (type(props) == "table" and props.BackgroundColor) or theme.Secondary
    merged.TextColor = (type(props) == "table" and props.TextColor) or theme.Text
    return merged
end

-- Screen(props)
-- Maps to a ScreenGui. Use as your root container.
function Components.Screen(props)
    return create("Screen", normalizeProps(props))
end

-- Frame(props)
-- Basic container frame, transparent background by default.
function Components.Frame(props)
    return create("Frame", normalizeProps(props))
end

function Components.Overflow(props)
    local merged = normalizeProps(props)
    local mode = merged.Mode or merged.Overflow or "clip"
    merged.Mode = nil
    merged.Overflow = nil

    if mode == "scroll" or mode == "auto" then
        return Components.AutoScroll(merged)
    end

    merged.ClipsDescendants = merged.ClipsDescendants ~= nil and merged.ClipsDescendants or true
    return create("Frame", merged)
end

function Components.VStack(props)
    local merged = withChildren(props, {
        Components.ListLayout({
            Padding = props and props.Gap or 8,
            FillDirection = "Vertical",
            HorizontalAlignment = props and props.Align or "Center",
            VerticalAlignment = props and props.Justify or "Top",
            SortOrder = "LayoutOrder",
        }),
        props and props.Padding and Components.Padding({ All = props.Padding }) or nil,
    })
    merged.Gap = nil
    merged.Align = nil
    merged.Justify = nil
    merged.Padding = nil
    return create("Frame", merged)
end

function Components.HStack(props)
    local merged = withChildren(props, {
        Components.ListLayout({
            Padding = props and props.Gap or 8,
            FillDirection = "Horizontal",
            HorizontalAlignment = props and props.Justify or "Left",
            VerticalAlignment = props and props.Align or "Center",
            SortOrder = "LayoutOrder",
        }),
        props and props.Padding and Components.Padding({ All = props.Padding }) or nil,
    })
    merged.Gap = nil
    merged.Align = nil
    merged.Justify = nil
    merged.Padding = nil
    return create("Frame", merged)
end

Components.Column = Components.VStack
Components.Row = Components.HStack

function Components.Center(props)
    local merged = normalizeProps(props)
    merged.Size = merged.Size or {"100%", "100%"}
    return Components.VStack({
        Name = merged.Name,
        Size = merged.Size,
        Position = merged.Position,
        AnchorPoint = merged.AnchorPoint,
        BackgroundColor = merged.BackgroundColor,
        BackgroundTransparency = merged.BackgroundTransparency,
        Visible = merged.Visible,
        ZIndex = merged.ZIndex,
        Align = "Center",
        Justify = "Center",
        Children = merged.Children,
    })
end

function Components.Card(props)
    return create("Frame", Components.styles.Card(props))
end

function Components.CenterCard(props)
    return Components.Center({
        Children = {
            Components.Card(props),
        },
    })
end

function Components.SafeArea(props)
    local merged = normalizeProps(props)
    local existingChildren = merged.Children
    merged.Size = merged.Size or {"100%", "100%"}
    merged.Children = {
        Components.Padding(Responsive.safePadding({
            All = merged.Padding or 0,
            Top = merged.Top,
            Bottom = merged.Bottom,
            Left = merged.Left,
            Right = merged.Right,
        })),
    }
    appendChildren(merged.Children, existingChildren)
    merged.Padding = nil
    merged.Top = nil
    merged.Bottom = nil
    merged.Left = nil
    merged.Right = nil
    return create("Frame", merged)
end

function Components.Scale(value)
    if type(value) == "table" then
        return create("Scale", {
            Scale = value.Scale or Responsive.scale(),
        })
    end
    return create("Scale", {
        Scale = value or Responsive.scale(),
    })
end

function Components.AspectRatio(ratio)
    if type(ratio) == "table" then
        return create("AspectRatio", ratio)
    end
    return create("AspectRatio", { Ratio = ratio or 1 })
end

function Components.SizeConstraint(props)
    return create("SizeConstraint", props or {})
end

function Components.TextSizeConstraint(props)
    return create("TextSizeConstraint", props or {})
end

function Components.Title(text: string, props)
    local merged = normalizeProps(props)
    merged.Size = merged.Size or {"100%", 44}
    merged.TextColor = merged.TextColor or theme.Text
    merged.TextSize = merged.TextSize or 24
    merged.Font = merged.Font or "GothamBold"
    return Components.TextLabel(text, merged)
end

function Components.MutedText(text: string, props)
    local merged = normalizeProps(props)
    merged.TextColor = merged.TextColor or theme.TextMuted
    merged.TextSize = merged.TextSize or 14
    merged.Font = merged.Font or "Gotham"
    return Components.TextLabel(text, merged)
end

-- TextLabel(text, props?)
-- Static text. BackgroundTransparency defaults to 1.
function Components.TextLabel(text: string, props)
    local merged = normalizeProps(props)
    if merged.Text == nil then merged.Text = text or "" end
    return create("TextLabel", merged)
end

function Components.TextFit(text: string, props)
    local merged = normalizeProps(props)
    local minTextSize = merged.MinTextSize or 12
    local maxTextSize = merged.MaxTextSize or merged.TextSize or 24
    merged.TextScaled = true
    merged.TextWrapped = merged.TextWrapped ~= nil and merged.TextWrapped or true
    merged.TextTruncate = merged.TextTruncate or "AtEnd"
    merged.Children = merged.Children or {}
    table.insert(merged.Children, Components.TextSizeConstraint({
        MinTextSize = minTextSize,
        MaxTextSize = maxTextSize,
    }))
    merged.MinTextSize = nil
    merged.MaxTextSize = nil
    return Components.TextLabel(text, merged)
end

-- Button(text, props?)
-- Clickable TextButton. Wire clicks with props.OnClick = function() ... end
function Components.Button(text: string, props, onClick)
    local merged = normalizeActionProps(props, onClick)
    if merged.Text == nil then merged.Text = text or "" end
    return create("Button", merged)
end

function Components.PrimaryButton(text: string, props, onClick)
    return Components.Button(text, Components.styles.PrimaryButton(normalizeActionProps(props, onClick)))
end

function Components.SecondaryButton(text: string, props, onClick)
    return Components.Button(text, Components.styles.SecondaryButton(normalizeActionProps(props, onClick)))
end

function Components.DangerButton(text: string, props, onClick)
    return Components.Button(text, Components.styles.PrimaryButton(Components.variant("button.danger", normalizeActionProps(props, onClick))))
end

-- ImageLabel(imageId, props?)
-- Displays a Roblox asset image.
-- imageId should be a full asset URI: "rbxassetid://12345678"
function Components.ImageLabel(imageId: string, props)
    local merged = normalizeProps(props)
    if merged.Image == nil then merged.Image = imageId or "" end
    return create("ImageLabel", merged)
end

-- ImageButton(imageId, props?)
-- Clickable image button. Wire clicks with props.OnClick.
function Components.ImageButton(imageId: string, props, onClick)
    local merged = normalizeActionProps(props, onClick)
    if merged.Image == nil then merged.Image = imageId or "" end
    return create("ImageButton", merged)
end

-- TextBox(placeholder, props?)
-- Input field. Wire changes with props.OnChanged = function(text) ... end
function Components.TextBox(placeholder: string, props)
    local merged = normalizeProps(props)
    if merged.PlaceholderText == nil then merged.PlaceholderText = placeholder or "" end
    return create("TextBox", merged)
end

function Components.FieldBox(field, placeholder, props)
    local merged = field:props(normalizeProps(props))
    local errorText = field.error()
    local children = {}
    appendChildren(children, merged.Children)
    merged.Children = nil

    return Components.Column({
        Size = merged.ContainerSize or {"100%", 70},
        Gap = 4,

        Components.TextBox(placeholder, merged),
        errorText and Components.MutedText(errorText, {
            Size = {"100%", 18},
            TextColor = "#ff6b6b",
        }) or nil,
        children,
    })
end

-- ScrollingFrame(props)
-- Scrollable container. Set CanvasSize for scroll range.
function Components.ScrollingFrame(props)
    return create("ScrollingFrame", normalizeProps(props))
end

function Components.AutoScroll(props)
    local merged = normalizeProps(props)
    merged.AutomaticCanvasSize = merged.AutomaticCanvasSize or "Y"
    merged.CanvasSize = merged.CanvasSize or {0, 0}
    merged.ScrollingDirection = merged.ScrollingDirection or "Y"
    merged.ScrollBarThickness = merged.ScrollBarThickness ~= nil and merged.ScrollBarThickness or 6
    return create("ScrollingFrame", merged)
end

function Components.VirtualList(props)
    local merged = normalizeProps(props)
    local items = merged.Items or {}
    local renderItem = merged.RenderItem
    local itemHeight = merged.ItemHeight or 40
    local gap = merged.Gap or 0
    local overscan = merged.Overscan or 2
    local height = merged.Height
    local scrollState = merged.Scroll
    local scrollOffset = State.isState(scrollState) and scrollState() or (merged.ScrollOffset or 0)
    local viewportHeight = height or (type(merged.Size) == "table" and tonumber(merged.Size[2])) or 240
    local stride = itemHeight + gap
    local total = #items
    local visibleCount = math.max(1, math.ceil(viewportHeight / math.max(1, stride)) + overscan * 2)
    local firstIndex = math.max(1, math.floor(scrollOffset / math.max(1, stride)) + 1 - overscan)
    local lastIndex = math.min(total, firstIndex + visibleCount - 1)
    local children = {}

    if merged.Size == nil then
        merged.Size = {"100%", viewportHeight}
    end

    if State.isState(scrollState) then
        merged.OnScroll = function(canvasPosition)
            scrollState(canvasPosition.Y)
        end
    end

    table.insert(children, Components.Frame({
        Name = "VirtualTopSpacer",
        Size = {"100%", math.max(0, (firstIndex - 1) * stride)},
    }))

    for index = firstIndex, lastIndex do
        if renderItem then
            local child = renderItem(items[index], index)
            if child then
                table.insert(children, child)
            end
        end
    end

    table.insert(children, Components.Frame({
        Name = "VirtualBottomSpacer",
        Size = {"100%", math.max(0, (total - lastIndex) * stride)},
    }))

    merged.Items = nil
    merged.RenderItem = nil
    merged.ItemHeight = nil
    merged.Height = nil
    merged.Scroll = nil
    merged.ScrollOffset = nil
    merged.Overscan = nil
    merged.Gap = nil
    merged.Children = {
        Components.Column({
            Size = {"100%", 0},
            AutomaticSize = "Y",
            Gap = gap,
            Children = children,
        }),
    }

    return Components.AutoScroll(merged)
end

function Components.RouterView(router, screens, props)
    local route = router.route()
    local params = router.params()
    local component = screens and screens[route]
    local merged = normalizeProps(props)

    if not component then
        return Components.Frame(merged)
    end

    if type(component) == "table" and component.Component then
        component = component.Component
    end

    return create(component, {
        Router = router,
        Params = params,
        Children = merged.Children,
    })
end

function Components.ModalLayer(modalState, screens, props)
    local current = modalState.current()
    if not current then
        return nil
    end

    local modalProps = modalState.props()
    local component = screens and screens[current]
    if not component then
        return nil
    end
    if type(component) == "table" and component.Component then
        component = component.Component
    end

    return Components.Frame({
        Size = {"100%", "100%"},
        BackgroundColor = "#000000",
        BackgroundTransparency = 0.35,
        ZIndex = props and props.ZIndex or 100,

        Components.Center({
            create(component, {
                Modal = modalState,
                Props = modalProps,
            }),
        }),
    })
end

function Components.ToastLayer(toastApi, props)
    local list = toastApi.list()
    local children = {}

    for index, toast in ipairs(list) do
        table.insert(children, Components.Card({
            Key = toast.id,
            Size = {280, 42},
            LayoutOrder = index,
            Padding = 10,
            BackgroundColor = toast.kind == "error" and "#4a1d22" or theme.SurfaceRaised,

            Components.MutedText(toast.message, {
                Size = {"100%", 20},
                TextColor = toast.kind == "error" and "#ffb3b8" or theme.Text,
            }),
        }))
    end

    return Components.Frame({
        Size = {"100%", "100%"},
        BackgroundTransparency = 1,
        ZIndex = props and props.ZIndex or 200,

        Components.Column({
            Size = {300, "100%"},
            Position = {"100%", 16},
            AnchorPoint = {1, 0},
            Gap = 8,
            Align = "Right",
            Children = children,
        }),
    })
end

function Components.ConfirmModal(options)
    options = options or {}
    return Components.Card({
        Size = options.Size or {320, 170},
        Padding = 16,

        Components.Column({
            Size = {"100%", "100%"},
            Gap = 12,

            Components.Title(options.Title or "Confirm", {
                Size = {"100%", 34},
            }),
            Components.MutedText(options.Message or "Are you sure?", {
                Size = {"100%", 42},
            }),
            Components.Row({
                Size = {"100%", 44},
                Gap = 8,
                Components.SecondaryButton(options.CancelText or "Cancel", {
                    Size = {"50%", 40},
                }, options.OnCancel),
                Components.PrimaryButton(options.ConfirmText or "OK", {
                    Size = {"50%", 40},
                }, options.OnConfirm),
            }),
        }),
    })
end

function Components.DevTools(props)
    local info = DevToolsRuntime.info()
    local render = info.render or {}
    local state = info.state
    local stateText = state and tostring(state.value) or "none"

    return Components.Frame({
        Size = props and props.Size or {310, 126},
        Position = props and props.Position or {8, 8},
        BackgroundColor = "#111116",
        BackgroundTransparency = 0.12,
        ZIndex = props and props.ZIndex or 1000,
        BorderSizePixel = 0,

        Components.Corner(8),
        Components.Padding({ All = 10 }),
        Components.Column({
            Size = {"100%", "100%"},
            Gap = 4,
            Align = "Left",

            Components.MutedText("Mellow DevTools", { Size = {"100%", 18}, TextColor = "#ffffff" }),
            Components.MutedText("render " .. string.format("%.2f", (render.elapsed or 0) * 1000) .. "ms"
                .. " | patch " .. tostring(render.patched or 0)
                .. " | mount " .. tostring(render.mounted or 0), { Size = {"100%", 18} }),
            Components.MutedText("memo " .. tostring(render.memoSkipped or 0)
                .. " | prop " .. tostring(render.propUpdates or 0)
                .. " | destroy " .. tostring(render.destroyed or 0), { Size = {"100%", 18} }),
            Components.MutedText("input " .. info.input .. " | " .. info.breakpoint, { Size = {"100%", 18} }),
            Components.MutedText("last state: " .. stateText, { Size = {"100%", 18} }),
        }),
    })
end

-- ProgressBar(value, props?)
-- Custom compound component. value is 0–1.
function Components.ProgressBar(value: number, props)
    local merged = normalizeProps(props)
    merged.Value = math.clamp(tonumber(value) or 0, 0, 1)
    return create("ProgressBar", merged)
end

-- ── Layout helpers ────────────────────────────────────────────────────────────

-- ListLayout(props?)
-- UIListLayout. Common props: Padding, FillDirection, HorizontalAlignment.
function Components.ListLayout(props)
    return create("ListLayout", props or {})
end

-- Padding(props)
-- UIPadding. Props: All (number), Top, Bottom, Left, Right.
function Components.Padding(props)
    return create("Padding", props or {})
end

-- Corner(radius?)
-- UICorner. radius is pixels (number) or UDim. Defaults to 8px.
function Components.Corner(radius)
    if type(radius) == "number" or typeof(radius) == "UDim" then
        return create("Corner", { Radius = radius })
    end
    return create("Corner", radius or {})
end

-- Stroke(props?)
-- UIStroke. Props: Thickness, Color (hex string or Color3), Transparency.
function Components.Stroke(props)
    return create("Stroke", props or {})
end

return Components
