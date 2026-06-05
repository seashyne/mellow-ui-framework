--[[
    MellowUI / Runtime / Renderer.lua
    Roblox GUI renderer — converts a MellowUI virtual tree into real Roblox
    GuiObject instances parented into PlayerGui (or any ScreenGui).

    Supports:
      - ScreenGui  (MellowUI type: "Screen")
      - Frame
      - TextLabel
      - TextButton  (MellowUI type: "Button")
      - ImageLabel
      - ImageButton
      - ScrollingFrame
      - TextBox
      - UIListLayout  (MellowUI type: "ListLayout")
      - UIPadding     (MellowUI type: "Padding")
      - UICorner      (MellowUI type: "Corner")
      - UIStroke      (MellowUI type: "Stroke")
      - ProgressBar   (custom: Frame + inner Frame)

    Re-render:
      Calling root:render() again tears down the old tree and rebuilds it.
      For state-driven UIs call root:render() inside a State subscriber.
]]

local Element   = require(script.Parent.Element)
local State     = require(script.Parent.State)
local Context   = require(script.Parent.Context)
local Lifecycle = require(script.Parent.Lifecycle)
local Animation = require(script.Parent.Animation)
local Debug     = require(script.Parent.Debug)
local Players   = game:GetService("Players")

-- ─────────────────────────────────────────────────────────────────────────────
-- Helper utilities
-- ─────────────────────────────────────────────────────────────────────────────

-- Convert a hex colour string ("#rrggbb" or "#rgb") to a Color3.
local function hexToColor3(hex: string): Color3
    hex = hex:gsub("^#", "")
    if #hex == 3 then
        hex = hex:sub(1,1):rep(2) .. hex:sub(2,2):rep(2) .. hex:sub(3,3):rep(2)
    end
    local r = (tonumber(hex:sub(1,2), 16) or 255) / 255
    local g = (tonumber(hex:sub(3,4), 16) or 255) / 255
    local b = (tonumber(hex:sub(5,6), 16) or 255) / 255
    return Color3.new(r, g, b)
end

-- Convert a size spec to UDim2.
--   {220, 54}        → UDim2.fromOffset(220, 54)
--   {"100%", "50%"}  → UDim2.fromScale(1, 0.5)
--   mixed            → UDim2.new(0, 220, 0.5, 0)   (scale if "%" else offset)
local function toUDim2(size: any): UDim2
    if typeof(size) == "UDim2" then return size end
    if type(size) == "table" then
        local function dim(v)
            if type(v) == "string" and v:sub(-1) == "%" then
                return UDim.new(tonumber(v:sub(1,-2)) / 100, 0)
            end
            return UDim.new(0, tonumber(v) or 0)
        end
        return UDim2.new(dim(size[1]).Scale, dim(size[1]).Offset,
                         dim(size[2]).Scale, dim(size[2]).Offset)
    end
    return UDim2.fromOffset(0, 0)
end

-- Convert a position spec to UDim2.
--   {0.5, 0.5}       → UDim2.fromScale(0.5, 0.5)
--   {100, 200}        → UDim2.fromOffset(100, 200)
--   {"50%", "30%"}   → UDim2.fromScale(0.5, 0.3)
local function toUDim2Position(pos: any): UDim2
    if typeof(pos) == "UDim2" then return pos end
    if type(pos) == "table" then
        local function dim(v)
            if type(v) == "string" and v:sub(-1) == "%" then
                return UDim.new(tonumber(v:sub(1,-2)) / 100, 0)
            end
            local n = tonumber(v) or 0
            -- treat 0–1 floats as scale; integers > 1 as offset
            if type(v) == "number" and v <= 1 and math.floor(v) ~= v then
                return UDim.new(v, 0)
            end
            return UDim.new(0, n)
        end
        return UDim2.new(dim(pos[1]).Scale, dim(pos[1]).Offset,
                         dim(pos[2]).Scale, dim(pos[2]).Offset)
    end
    return UDim2.fromOffset(0, 0)
end

-- Apply a colour value to an instance property.
local function applyColor(instance: Instance, prop: string, value: any)
    if type(value) == "string" then
        instance[prop] = hexToColor3(value)
    elseif typeof(value) == "Color3" then
        instance[prop] = value
    end
end

local function toVector2(value: any): Vector2
    if typeof(value) == "Vector2" then return value end
    if type(value) == "table" then
        return Vector2.new(tonumber(value[1]) or 0, tonumber(value[2]) or 0)
    end
    return Vector2.zero
end

local function toEnum(enumType: any, value: any, fallback: any)
    if type(value) == "string" then
        return enumType[value] or fallback
    end
    return value or fallback
end

local currentStats = nil

local function bumpStat(name)
    if currentStats then
        currentStats[name] = (currentStats[name] or 0) + 1
    end
end

local function shallowEqual(a, b)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end

    for key, value in pairs(a) do
        if b[key] ~= value then
            return false
        end
    end
    for key in pairs(b) do
        if a[key] == nil then
            return false
        end
    end
    return true
end

local function cloneProps(props)
    local cloned = {}
    for key, value in pairs(props or {}) do
        cloned[key] = value
    end
    return cloned
end

local function propsWithChildren(element)
    local componentProps = cloneProps(element.props)
    if #element.children > 0 then
        componentProps.Children = element.children
    end
    return componentProps
end

local function isMemoType(elementType)
    return type(elementType) == "table" and elementType.__mellowMemo == true
end

local function trackReads(reads)
    for _, state in ipairs(reads or {}) do
        State._trackRead(state)
    end
end

local function snapshotReads(reads)
    local values = {}
    for _, state in ipairs(reads or {}) do
        values[state] = state.value
    end
    return values
end

local function readsUnchanged(reads, values)
    for _, state in ipairs(reads or {}) do
        if not values or values[state] ~= state.value then
            return false
        end
    end
    return true
end

local function valueOf(value)
    if State.isState(value) then
        return value.value
    end
    return value
end

local function resolveProps(props)
    local resolved = {}
    for key, value in pairs(props or {}) do
        resolved[key] = valueOf(value)
    end
    return resolved
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Property applicators — map MellowUI prop names → Roblox properties
-- ─────────────────────────────────────────────────────────────────────────────

-- Common props shared by most GuiObjects
local function applyGuiObjectProps(instance: GuiObject, props: { [string]: any })
    if props.Size            then instance.Size            = toUDim2(props.Size)            end
    if props.Position        then instance.Position        = toUDim2Position(props.Position) end
    if props.AnchorPoint     then
        instance.AnchorPoint = toVector2(props.AnchorPoint)
    end
    if props.BackgroundColor then applyColor(instance, "BackgroundColor3", props.BackgroundColor) end
    if props.BackgroundTransparency ~= nil then instance.BackgroundTransparency = props.BackgroundTransparency end
    if props.Visible         ~= nil then instance.Visible     = props.Visible         end
    if props.ZIndex          then instance.ZIndex             = props.ZIndex           end
    if props.LayoutOrder     then instance.LayoutOrder        = props.LayoutOrder      end
    if props.Name            then instance.Name               = props.Name             end
    if props.ClipsDescendants ~= nil then instance.ClipsDescendants = props.ClipsDescendants end
    if props.Rotation        then instance.Rotation           = props.Rotation         end
    if props.BorderSizePixel ~= nil then instance.BorderSizePixel = props.BorderSizePixel end
    if props.AutomaticSize   then instance.AutomaticSize      = toEnum(Enum.AutomaticSize, props.AutomaticSize, Enum.AutomaticSize.None) end
end

local function applyTextProps(instance: TextLabel | TextButton | TextBox, props)
    if props.Text            then instance.Text               = tostring(props.Text)   end
    if props.TextColor       then applyColor(instance, "TextColor3", props.TextColor)  end
    if props.TextSize        then instance.TextSize           = props.TextSize         end
    if props.Font            then
        -- Accept Enum.Font.Name string or actual Enum
        if type(props.Font) == "string" then
            instance.Font = toEnum(Enum.Font, props.Font, Enum.Font.GothamMedium)
        else
            instance.Font = props.Font
        end
    end
    if props.TextXAlignment  then
        if type(props.TextXAlignment) == "string" then
            instance.TextXAlignment = toEnum(Enum.TextXAlignment, props.TextXAlignment, Enum.TextXAlignment.Center)
        else
            instance.TextXAlignment = props.TextXAlignment
        end
    end
    if props.TextYAlignment  then
        if type(props.TextYAlignment) == "string" then
            instance.TextYAlignment = toEnum(Enum.TextYAlignment, props.TextYAlignment, Enum.TextYAlignment.Center)
        else
            instance.TextYAlignment = props.TextYAlignment
        end
    end
    if props.TextWrapped     ~= nil then instance.TextWrapped = props.TextWrapped      end
    if props.TextScaled      ~= nil then instance.TextScaled  = props.TextScaled       end
    if props.RichText        ~= nil then instance.RichText    = props.RichText         end
    if props.TextTruncate    then instance.TextTruncate = toEnum(Enum.TextTruncate, props.TextTruncate, Enum.TextTruncate.None) end
end

local function disconnectAll(connections)
    for _, conn in ipairs(connections or {}) do
        if conn and conn.Connected then
            conn:Disconnect()
        end
    end
end

local applyInstanceProps

local function bindStateProps(instance: Instance, elType: string, props, node)
    disconnectAll(node.boundPropUnsubs)
    node.boundPropUnsubs = {}

    for key, value in pairs(props or {}) do
        if State.isState(value) then
            local unsub = value:subscribe(function()
                if node.instance then
                    bumpStat("propUpdates")
                    applyInstanceProps(node.instance, elType, resolveProps(props))
                end
            end)
            table.insert(node.boundPropUnsubs, {
                Connected = true,
                Disconnect = function(self)
                    if not self.Connected then return end
                    self.Connected = false
                    unsub()
                end,
            })
        end
    end
end

local function connectEvents(instance: Instance, props, connections)
    if props.OnClick and (instance:IsA("TextButton") or instance:IsA("ImageButton")) then
        table.insert(connections, instance.MouseButton1Click:Connect(props.OnClick))
    end
    if props.OnChanged and instance:IsA("TextBox") then
        table.insert(connections, instance:GetPropertyChangedSignal("Text"):Connect(function()
            props.OnChanged(instance.Text)
        end))
    end
    if props.OnScroll and instance:IsA("ScrollingFrame") then
        table.insert(connections, instance:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
            props.OnScroll(instance.CanvasPosition)
        end))
    end

    local animate = props.Animate or props.animate
    if animate and instance:IsA("GuiObject") then
        local hover = Animation.get(animate, "Hover")
        local press = Animation.get(animate, "Press")
        local rest = Animation.get(animate, "Rest")
        local focus = Animation.get(animate, "Focus")
        if hover then
            table.insert(connections, instance.MouseEnter:Connect(function()
                Animation.play(instance, hover)
            end))
            table.insert(connections, instance.MouseLeave:Connect(function()
                Animation.play(instance, rest or Animation.get(animate, "Leave") or Animation.get(animate, "Idle") or {})
            end))
        end
        if press and (instance:IsA("TextButton") or instance:IsA("ImageButton")) then
            table.insert(connections, instance.MouseButton1Down:Connect(function()
                Animation.play(instance, press)
            end))
            table.insert(connections, instance.MouseButton1Up:Connect(function()
                Animation.play(instance, rest or hover or {})
            end))
        end
        if focus and (instance:IsA("GuiButton") or instance:IsA("TextBox")) then
            table.insert(connections, instance.SelectionGained:Connect(function()
                Animation.play(instance, focus)
            end))
            table.insert(connections, instance.SelectionLost:Connect(function()
                Animation.play(instance, rest or {})
            end))
        end
    end
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Per-type instance factories
-- ─────────────────────────────────────────────────────────────────────────────

local Creators = {}

-- "Screen" → ScreenGui
function Creators.Screen(props)
    local sg = Instance.new("ScreenGui")
    sg.Name = props.Name or "MellowScreen"
    sg.ResetOnSpawn = props.ResetOnSpawn ~= nil and props.ResetOnSpawn or false
    sg.IgnoreGuiInset = props.IgnoreGuiInset ~= nil and props.IgnoreGuiInset or true
    if props.DisplayOrder then sg.DisplayOrder = props.DisplayOrder end
    return sg
end

-- "Frame"
function Creators.Frame(props)
    local f = Instance.new("Frame")
    applyGuiObjectProps(f, props)
    -- default transparent background unless specified
    if not props.BackgroundColor then
        f.BackgroundTransparency = props.BackgroundTransparency ~= nil
            and props.BackgroundTransparency or 1
    end
    return f
end

-- "TextLabel"
function Creators.TextLabel(props)
    local tl = Instance.new("TextLabel")
    applyGuiObjectProps(tl, props)
    applyTextProps(tl, props)
    tl.BackgroundTransparency = props.BackgroundTransparency ~= nil
        and props.BackgroundTransparency or 1
    return tl
end

-- "Button" → TextButton
function Creators.Button(props)
    local tb = Instance.new("TextButton")
    applyGuiObjectProps(tb, props)
    applyTextProps(tb, props)
    tb.BackgroundTransparency = props.BackgroundTransparency ~= nil
        and props.BackgroundTransparency or 0
    if not props.BackgroundColor then tb.BackgroundColor3 = Color3.fromRGB(60, 60, 80) end
    if not props.TextColor then tb.TextColor3 = Color3.new(1, 1, 1) end
    return tb
end

-- "TextBox"
function Creators.TextBox(props)
    local tx = Instance.new("TextBox")
    applyGuiObjectProps(tx, props)
    applyTextProps(tx, props)
    tx.BackgroundTransparency = props.BackgroundTransparency ~= nil
        and props.BackgroundTransparency or 0
    if props.PlaceholderText then tx.PlaceholderText = props.PlaceholderText end
    return tx
end

-- "ImageLabel"
function Creators.ImageLabel(props)
    local il = Instance.new("ImageLabel")
    applyGuiObjectProps(il, props)
    il.BackgroundTransparency = props.BackgroundTransparency ~= nil
        and props.BackgroundTransparency or 1
    if props.Image       then il.Image             = props.Image             end
    if props.ImageColor  then applyColor(il, "ImageColor3", props.ImageColor) end
    if props.ImageTransparency ~= nil then il.ImageTransparency = props.ImageTransparency end
    if props.ScaleType   then
        if type(props.ScaleType) == "string" then
            il.ScaleType = toEnum(Enum.ScaleType, props.ScaleType, Enum.ScaleType.Stretch)
        else
            il.ScaleType = props.ScaleType
        end
    end
    return il
end

-- "ImageButton"
function Creators.ImageButton(props)
    local ib = Instance.new("ImageButton")
    applyGuiObjectProps(ib, props)
    ib.BackgroundTransparency = props.BackgroundTransparency ~= nil
        and props.BackgroundTransparency or 1
    if props.Image       then ib.Image             = props.Image             end
    if props.ImageColor  then applyColor(ib, "ImageColor3", props.ImageColor) end
    if props.ImageTransparency ~= nil then ib.ImageTransparency = props.ImageTransparency end
    if props.ScaleType   then
        if type(props.ScaleType) == "string" then
            ib.ScaleType = toEnum(Enum.ScaleType, props.ScaleType, Enum.ScaleType.Stretch)
        else
            ib.ScaleType = props.ScaleType
        end
    end
    return ib
end

-- "ScrollingFrame"
function Creators.ScrollingFrame(props)
    local sf = Instance.new("ScrollingFrame")
    applyGuiObjectProps(sf, props)
    sf.BackgroundTransparency = props.BackgroundTransparency ~= nil
        and props.BackgroundTransparency or 1
    if props.ScrollBarThickness ~= nil then sf.ScrollBarThickness = props.ScrollBarThickness end
    if props.CanvasSize then sf.CanvasSize = toUDim2(props.CanvasSize) end
    if props.CanvasPosition then sf.CanvasPosition = toVector2(props.CanvasPosition) end
    if props.AutomaticCanvasSize then sf.AutomaticCanvasSize = toEnum(Enum.AutomaticSize, props.AutomaticCanvasSize, Enum.AutomaticSize.None) end
    if props.ScrollingDirection then sf.ScrollingDirection = toEnum(Enum.ScrollingDirection, props.ScrollingDirection, Enum.ScrollingDirection.Y) end
    if props.ElasticBehavior then sf.ElasticBehavior = toEnum(Enum.ElasticBehavior, props.ElasticBehavior, Enum.ElasticBehavior.WhenScrollable) end
    if props.ScrollBarImageColor then applyColor(sf, "ScrollBarImageColor3", props.ScrollBarImageColor) end
    return sf
end

-- "ListLayout" → UIListLayout
function Creators.ListLayout(props)
    local ll = Instance.new("UIListLayout")
    if props.Padding then
        ll.Padding = typeof(props.Padding) == "UDim"
            and props.Padding or UDim.new(0, props.Padding)
    end
    if props.FillDirection then
        if type(props.FillDirection) == "string" then
            ll.FillDirection = toEnum(Enum.FillDirection, props.FillDirection, Enum.FillDirection.Vertical)
        else
            ll.FillDirection = props.FillDirection
        end
    end
    if props.HorizontalAlignment then
        if type(props.HorizontalAlignment) == "string" then
            ll.HorizontalAlignment = toEnum(Enum.HorizontalAlignment, props.HorizontalAlignment, Enum.HorizontalAlignment.Left)
        else
            ll.HorizontalAlignment = props.HorizontalAlignment
        end
    end
    if props.VerticalAlignment then
        if type(props.VerticalAlignment) == "string" then
            ll.VerticalAlignment = toEnum(Enum.VerticalAlignment, props.VerticalAlignment, Enum.VerticalAlignment.Top)
        else
            ll.VerticalAlignment = props.VerticalAlignment
        end
    end
    if props.SortOrder then
        if type(props.SortOrder) == "string" then
            ll.SortOrder = toEnum(Enum.SortOrder, props.SortOrder, Enum.SortOrder.LayoutOrder)
        else
            ll.SortOrder = props.SortOrder
        end
    end
    return ll
end

-- "Padding" → UIPadding
function Creators.Padding(props)
    local p = Instance.new("UIPadding")
    local function udim(v)
        if v == nil then return UDim.new(0, 0) end
        if typeof(v) == "UDim" then return v end
        return UDim.new(0, tonumber(v) or 0)
    end
    p.PaddingTop    = udim(props.Top    or props.All)
    p.PaddingBottom = udim(props.Bottom or props.All)
    p.PaddingLeft   = udim(props.Left   or props.All)
    p.PaddingRight  = udim(props.Right  or props.All)
    return p
end

-- "Corner" → UICorner
function Creators.Corner(props)
    local c = Instance.new("UICorner")
    if props.Radius then
        c.CornerRadius = typeof(props.Radius) == "UDim"
            and props.Radius or UDim.new(0, tonumber(props.Radius) or 8)
    else
        c.CornerRadius = UDim.new(0, 8)
    end
    return c
end

-- "Stroke" → UIStroke
function Creators.Stroke(props)
    local s = Instance.new("UIStroke")
    if props.Thickness then s.Thickness = props.Thickness end
    if props.Color     then applyColor(s, "Color", props.Color) end
    if props.Transparency ~= nil then s.Transparency = props.Transparency end
    return s
end

-- "AspectRatio" → UIAspectRatioConstraint
function Creators.AspectRatio(props)
    local ar = Instance.new("UIAspectRatioConstraint")
    if props.Ratio then ar.AspectRatio = props.Ratio end
    return ar
end

-- "SizeConstraint" → UISizeConstraint
function Creators.SizeConstraint(props)
    local sc = Instance.new("UISizeConstraint")
    if props.MaxSize then sc.MaxSize = Vector2.new(props.MaxSize[1], props.MaxSize[2]) end
    if props.MinSize then sc.MinSize = Vector2.new(props.MinSize[1], props.MinSize[2]) end
    return sc
end

-- "TextSizeConstraint" → UITextSizeConstraint
function Creators.TextSizeConstraint(props)
    local constraint = Instance.new("UITextSizeConstraint")
    if props.MaxTextSize then constraint.MaxTextSize = props.MaxTextSize end
    if props.MinTextSize then constraint.MinTextSize = props.MinTextSize end
    return constraint
end

-- "Scale" → UIScale
function Creators.Scale(props)
    local scale = Instance.new("UIScale")
    scale.Scale = tonumber(props.Scale) or 1
    return scale
end

--[[
    "ProgressBar" — custom compound component:
    Outer Frame (background) + inner Frame (fill).
    Value is 0–1.
]]
function Creators.ProgressBar(props)
    local value = math.clamp(tonumber(props.Value) or 0, 0, 1)

    local bg = Instance.new("Frame")
    applyGuiObjectProps(bg, props)
    bg.BackgroundTransparency = 0
    bg.BackgroundColor3 = Color3.fromRGB(42, 42, 58)
    if props.BackgroundColor then
        applyColor(bg, "BackgroundColor3", props.BackgroundColor)
    end
    bg.ClipsDescendants = true

    -- rounded corners on the track
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = bg

    -- fill bar
    local fill = Instance.new("Frame")
    fill.Name = "Fill"
    fill.Size = UDim2.new(value, 0, 1, 0)
    fill.Position = UDim2.fromOffset(0, 0)
    fill.BackgroundTransparency = 0
    fill.BackgroundColor3 = Color3.fromRGB(128, 80, 255)
    if props.Color then
        applyColor(fill, "BackgroundColor3", props.Color)
    end
    fill.BorderSizePixel = 0

    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = fill

    fill.Parent = bg
    return bg
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Core render function
-- ─────────────────────────────────────────────────────────────────────────────

-- Forward declaration needed for recursion
local renderToInstance

local function resolveElement(element, node)
    if element == nil then return nil end

    if isMemoType(element.type) then
        local memoType = element.type
        local componentProps = propsWithChildren(element)
        local compare = memoType.Compare or shallowEqual

        if node and node._memoProps and compare(node._memoProps, componentProps)
            and readsUnchanged(node._memoReads, node._memoReadValues) then
            node._memoSkipped = true
            trackReads(node._memoReads)
            bumpStat("memoSkipped")
            return node.element
        end

        local rendered, reads = State.trackReads(function()
            return memoType.Component(componentProps)
        end)
        trackReads(reads)

        if node then
            node._memoProps = cloneProps(componentProps)
            node._memoReads = reads
            node._memoReadValues = snapshotReads(reads)
            node._memoSkipped = false
        end

        return resolveElement(rendered, nil)
    end

    -- Function component: call it to get a concrete element
    if type(element.type) == "function" then
        local componentProps = propsWithChildren(element)
        local rendered = element.type(componentProps)
        return resolveElement(rendered, nil)
    end
    return element
end

renderToInstance = function(element: any, parent: Instance?): Instance?
    if element == nil then return nil end

    -- Resolve function components recursively
    local resolved = resolveElement(element, nil)
    if not resolved then return nil end
    local elType   = resolved.type
    local props    = resolved.props
    local children = resolved.children

    -- Look up the creator
    local creator = Creators[elType]
    if not creator then
        Debug.warn("Unknown element type: " .. tostring(elType) .. " - skipping")
        return nil
    end

    local instance = creator(resolveProps(props))
    if not instance then return nil end
    connectEvents(instance, resolveProps(props), {})

    -- Recursively mount children
    for _, child in ipairs(children) do
        if Element.isElement(child) then
            renderToInstance(child, instance)
        end
    end

    if parent then
        instance.Parent = parent
    end

    return instance
end

local function elementKey(element)
    return element and element.props and element.props.Key
end

local function sameElement(a, b)
    return a and b and a.type == b.type and elementKey(a) == elementKey(b)
end

local function applyScreenProps(instance: ScreenGui, props)
    instance.Name = props.Name or instance.Name
    if props.ResetOnSpawn ~= nil then instance.ResetOnSpawn = props.ResetOnSpawn end
    if props.IgnoreGuiInset ~= nil then instance.IgnoreGuiInset = props.IgnoreGuiInset end
    if props.DisplayOrder ~= nil then instance.DisplayOrder = props.DisplayOrder end
end

applyInstanceProps = function(instance: Instance, elType: string, props)
    if elType == "Screen" then
        applyScreenProps(instance, props)
    elseif elType == "Frame" or elType == "Button" or elType == "TextLabel"
        or elType == "TextBox" or elType == "ImageLabel" or elType == "ImageButton"
        or elType == "ScrollingFrame" or elType == "ProgressBar" then
        applyGuiObjectProps(instance, props)
        if elType == "Button" or elType == "TextLabel" or elType == "TextBox" then
            applyTextProps(instance, props)
        end
        if elType == "ImageLabel" or elType == "ImageButton" then
            if props.Image then instance.Image = props.Image end
            if props.ImageColor then applyColor(instance, "ImageColor3", props.ImageColor) end
            if props.ImageTransparency ~= nil then instance.ImageTransparency = props.ImageTransparency end
        end
        if elType == "ScrollingFrame" then
            if props.ScrollBarThickness ~= nil then instance.ScrollBarThickness = props.ScrollBarThickness end
            if props.CanvasSize then instance.CanvasSize = toUDim2(props.CanvasSize) end
            if props.CanvasPosition then instance.CanvasPosition = toVector2(props.CanvasPosition) end
            if props.AutomaticCanvasSize then instance.AutomaticCanvasSize = toEnum(Enum.AutomaticSize, props.AutomaticCanvasSize, Enum.AutomaticSize.None) end
            if props.ScrollingDirection then instance.ScrollingDirection = toEnum(Enum.ScrollingDirection, props.ScrollingDirection, Enum.ScrollingDirection.Y) end
            if props.ElasticBehavior then instance.ElasticBehavior = toEnum(Enum.ElasticBehavior, props.ElasticBehavior, Enum.ElasticBehavior.WhenScrollable) end
            if props.ScrollBarImageColor then applyColor(instance, "ScrollBarImageColor3", props.ScrollBarImageColor) end
        end
        if elType == "ProgressBar" then
            local value = math.clamp(tonumber(props.Value) or 0, 0, 1)
            local fill = instance:FindFirstChild("Fill")
            if fill and fill:IsA("Frame") then
                fill.Size = UDim2.new(value, 0, 1, 0)
                if props.Color then applyColor(fill, "BackgroundColor3", props.Color) end
            end
            if props.BackgroundColor then applyColor(instance, "BackgroundColor3", props.BackgroundColor) end
        end
    elseif elType == "ListLayout" then
        if props.Padding then instance.Padding = typeof(props.Padding) == "UDim" and props.Padding or UDim.new(0, props.Padding) end
        if props.FillDirection then instance.FillDirection = toEnum(Enum.FillDirection, props.FillDirection, Enum.FillDirection.Vertical) end
        if props.HorizontalAlignment then instance.HorizontalAlignment = toEnum(Enum.HorizontalAlignment, props.HorizontalAlignment, Enum.HorizontalAlignment.Left) end
        if props.VerticalAlignment then instance.VerticalAlignment = toEnum(Enum.VerticalAlignment, props.VerticalAlignment, Enum.VerticalAlignment.Top) end
        if props.SortOrder then instance.SortOrder = toEnum(Enum.SortOrder, props.SortOrder, Enum.SortOrder.LayoutOrder) end
    elseif elType == "Padding" then
        local function udim(v)
            if v == nil then return UDim.new(0, 0) end
            if typeof(v) == "UDim" then return v end
            return UDim.new(0, tonumber(v) or 0)
        end
        instance.PaddingTop = udim(props.Top or props.All)
        instance.PaddingBottom = udim(props.Bottom or props.All)
        instance.PaddingLeft = udim(props.Left or props.All)
        instance.PaddingRight = udim(props.Right or props.All)
    elseif elType == "Corner" then
        instance.CornerRadius = typeof(props.Radius) == "UDim" and props.Radius or UDim.new(0, tonumber(props.Radius) or 8)
    elseif elType == "Stroke" then
        if props.Thickness then instance.Thickness = props.Thickness end
        if props.Color then applyColor(instance, "Color", props.Color) end
        if props.Transparency ~= nil then instance.Transparency = props.Transparency end
    elseif elType == "AspectRatio" then
        if props.Ratio then instance.AspectRatio = props.Ratio end
    elseif elType == "SizeConstraint" then
        if props.MaxSize then instance.MaxSize = Vector2.new(props.MaxSize[1], props.MaxSize[2]) end
        if props.MinSize then instance.MinSize = Vector2.new(props.MinSize[1], props.MinSize[2]) end
    elseif elType == "TextSizeConstraint" then
        if props.MaxTextSize then instance.MaxTextSize = props.MaxTextSize end
        if props.MinTextSize then instance.MinTextSize = props.MinTextSize end
    elseif elType == "Scale" then
        instance.Scale = tonumber(props.Scale) or 1
    end
end

local mountNode
local patchNode
local destroyNode

local function renderInProvider(element, callback)
    if element.type == "Provider" then
        return Context.with(element.props.Context, element.props.Value, callback)
    end
    return callback()
end

local function patchChildren(parent: Instance, oldChildren, newChildren)
    local nextChildren = {}
    local used = {}
    local keyed = {}

    for index, childNode in ipairs(oldChildren or {}) do
        local key = elementKey(childNode.element)
        if key ~= nil then
            keyed[key] = childNode
        end
    end

    for index, child in ipairs(newChildren or {}) do
        if Element.isElement(child) then
            local key = elementKey(child)
            local oldNode = key ~= nil and keyed[key] or (oldChildren and oldChildren[index])
            local nextNode
            if oldNode and not used[oldNode] then
                used[oldNode] = true
                nextNode = patchNode(oldNode, child, parent)
            else
                nextNode = mountNode(child, parent)
            end
            if nextNode then
                table.insert(nextChildren, nextNode)
            end
        end
    end

    for _, childNode in ipairs(oldChildren or {}) do
        if not used[childNode] then
            destroyNode(childNode)
        end
    end

    return nextChildren
end

destroyNode = function(node)
    if not node then return end
    disconnectAll(node.connections)
    disconnectAll(node.boundPropUnsubs)
    for _, childNode in ipairs(node.childrenNodes or {}) do
        destroyNode(childNode)
    end
    if node.instance then
        bumpStat("destroyed")
        node.instance:Destroy()
    end
end

mountNode = function(element, parent)
    if element == nil then return nil end

    local node = {
        element = nil,
        instance = nil,
        childrenNodes = {},
        connections = {},
        boundPropUnsubs = {},
        _memoSkipped = false,
    }

    node._memoSkipped = false
    local resolved = resolveElement(element, node)
    if not resolved then return nil end
    node.element = resolved

    if resolved.type == "Provider" then
        renderInProvider(resolved, function()
            node.childrenNodes = patchChildren(parent, {}, resolved.children)
        end)
        return node
    end

    local creator = Creators[resolved.type]
    if not creator then
        Debug.warn("Unknown element type: " .. tostring(resolved.type) .. " - skipping")
        return node
    end

    local props = resolveProps(resolved.props)
    local instance = creator(props)
    node.instance = instance
    bumpStat("mounted")
    bindStateProps(instance, resolved.type, resolved.props, node)
    connectEvents(instance, props, node.connections)
    node.childrenNodes = patchChildren(instance, {}, resolved.children)
    if parent then
        instance.Parent = parent
    end
    local enter = Animation.get(props.Animate or props.animate, "Enter")
    if enter then
        Animation.play(instance, enter)
    end
    return node
end

patchNode = function(node, element, parent)
    if not node then
        return mountNode(element, parent)
    end

    local resolved = resolveElement(element, node)
    if not resolved then
        destroyNode(node)
        return nil
    end

    if node._memoSkipped then
        return node
    end

    if not sameElement(node.element, resolved) then
        destroyNode(node)
        return mountNode(resolved, parent)
    end

    node.element = resolved

    if resolved.type == "Provider" then
        renderInProvider(resolved, function()
            node.childrenNodes = patchChildren(parent, node.childrenNodes, resolved.children)
        end)
        return node
    end

    if node.instance then
        local props = resolveProps(resolved.props)
        bumpStat("patched")
        applyInstanceProps(node.instance, resolved.type, props)
        disconnectAll(node.connections)
        node.connections = {}
        bindStateProps(node.instance, resolved.type, resolved.props, node)
        connectEvents(node.instance, props, node.connections)
        node.childrenNodes = patchChildren(node.instance, node.childrenNodes, resolved.children)
        if parent then
            node.instance.Parent = parent
        end
        local update = Animation.get(props.Animate or props.animate, "Update")
        if update then
            Animation.play(node.instance, update)
        end
    end

    return node
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Root
-- ─────────────────────────────────────────────────────────────────────────────

local Root = {}
Root.__index = Root

--[[
    createRoot(containerName)
    containerName: name for the ScreenGui that goes into PlayerGui,
                   or pass an existing Instance as the second arg to render().
]]
function Root.new(containerName: string)
    local self = setmetatable({}, Root)
    self._containerName = containerName
    self._mountedGui   = nil   -- the live ScreenGui or top Instance
    self._rootNode     = nil
    self._connections  = {}    -- RBXScriptConnection list for cleanup
    self._stateUnsubs  = {}
    self._effectCleanups = {}
    self._pendingCleanups = {}
    self._boundRender  = nil
    self._isRendering  = false
    self._renderQueued = false
    return self
end

function Root:_destroyMounted()
    for _, cleanup in ipairs(self._effectCleanups) do
        cleanup()
    end
    self._effectCleanups = {}
    self._pendingCleanups = {}

    if self._rootNode then
        destroyNode(self._rootNode)
        self._rootNode = nil
    end
    self._mountedGui = nil
    for _, conn in ipairs(self._connections) do
        if conn and conn.Connected then
            conn:Disconnect()
        end
    end
    self._connections = {}
end

--[[
    root:render(element, parentOverride?)
    - element       : top-level MellowUI Element (should be type "Screen")
    - parentOverride: Instance to parent into instead of PlayerGui
                      (useful for testing or in-world UIs)

    Tears down the previous tree, then mounts the new one.
    Returns the newly created top-level Instance.
]]
function Root:render(element: any, parentOverride: Instance?): Instance?
    local previousStats = currentStats
    local stats = {
        mounted = 0,
        patched = 0,
        destroyed = 0,
        memoSkipped = 0,
        propUpdates = 0,
        start = os.clock(),
    }
    currentStats = stats

    -- Resolve destination
    local destination: Instance
    if parentOverride then
        destination = parentOverride
    else
        local localPlayer = Players.LocalPlayer
        if not localPlayer then
            error("[MellowUI] Root:render() must be called from a LocalScript")
        end
        destination = localPlayer:WaitForChild("PlayerGui")
    end

    for _, cleanup in ipairs(self._effectCleanups) do
        cleanup()
    end
    self._effectCleanups = {}
    self._pendingCleanups = {}

    Lifecycle.begin(self)
    local ok, nodeOrError = pcall(function()
        return patchNode(self._rootNode, element, destination)
    end)
    Lifecycle.finish()

    if not ok then
        currentStats = previousStats
        error(nodeOrError, 2)
    end

    self._rootNode = nodeOrError
    self._effectCleanups = self._pendingCleanups
    self._pendingCleanups = {}
    self._mountedGui = self._rootNode and self._rootNode.instance or nil
    stats.elapsed = os.clock() - stats.start
    currentStats = previousStats
    Debug.render(stats)
    return self._mountedGui
end

function Root:bind(component: any, props: { [string]: any }?, parentOverride: Instance?): Instance?
    for _, unsub in ipairs(self._stateUnsubs) do
        unsub()
    end
    self._stateUnsubs = {}

    local function scheduleRender()
        if self._renderQueued then return end
        self._renderQueued = true

        local function run()
            self._renderQueued = false
            if self._boundRender then
                self._boundRender()
            end
        end

        if task and task.defer then
            task.defer(run)
        else
            run()
        end
    end

    self._boundRender = function()
        if self._isRendering then return self._mountedGui end
        self._isRendering = true
        local ok, instance, reads = pcall(function()
            return State.trackReads(function()
                return self:render(Element.create(component, props or {}), parentOverride)
            end)
        end)
        self._isRendering = false

        if not ok then
            error(instance, 2)
        end

        for _, unsub in ipairs(self._stateUnsubs) do
            unsub()
        end
        self._stateUnsubs = {}

        for _, state in ipairs(reads) do
            table.insert(self._stateUnsubs, state:subscribe(function()
                scheduleRender()
            end))
        end

        return instance
    end

    return self._boundRender()
end

--[[
    root:unmount()
    Destroys the mounted GUI tree and clears all stored connections.
]]
function Root:unmount()
    self:_destroyMounted()
    for _, unsub in ipairs(self._stateUnsubs) do
        unsub()
    end
    self._stateUnsubs = {}
    self._boundRender = nil
    self._renderQueued = false
end

-- ─────────────────────────────────────────────────────────────────────────────
-- Public API
-- ─────────────────────────────────────────────────────────────────────────────

local Renderer = {}

function Renderer.createRoot(containerName: string): typeof(Root.new(""))
    return Root.new(containerName)
end

-- Exposed for testing / tools
Renderer.renderToInstance = renderToInstance

return Renderer
