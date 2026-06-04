--[[
    MellowUI / Runtime / Element.lua
    Virtual element model — React-like createElement for Roblox Luau.

    Usage:
        local Element = require(script.Parent.Element)
        local el = Element.create("TextLabel", { Text = "Hello" }, { ... })
]]

local Element = {}
Element.__index = Element

export type ElementType = string | (props: { [string]: any }) -> any

export type ElementInstance = {
    type     : ElementType,
    props    : { [string]: any },
    children : { any },
}

-- Recursively flatten nested child arrays into a flat list
local function flattenChildren(children: any): { any }
    if children == nil then
        return {}
    end
    if type(children) ~= "table" then
        return { children }
    end
    -- Check if it's an Element (has .type field that isn't a plain array index)
    if children.type ~= nil then
        return { children }
    end
    local out = {}
    for _, child in ipairs(children) do
        for _, flat in ipairs(flattenChildren(child)) do
            table.insert(out, flat)
        end
    end
    return out
end

--[[
    createElement(type, props, children?)

    - type      : string (Roblox class name) or function component
    - props     : table of properties; Children key is extracted and merged
    - children  : optional extra children (merged after props.Children)

    Returns an ElementInstance table.
]]
function Element.create(
    elementType : ElementType,
    props       : { [string]: any }?,
    children    : any?
): ElementInstance
    local normalizedProps = {}
    if props then
        for k, v in pairs(props) do
            normalizedProps[k] = v
        end
    end

    -- Extract Children from props (like React's props.children)
    local propChildren = normalizedProps.Children
    normalizedProps.Children = nil

    local normalizedChildren = flattenChildren(propChildren)
    for _, child in ipairs(flattenChildren(children)) do
        table.insert(normalizedChildren, child)
    end

    return {
        type     = elementType,
        props    = normalizedProps,
        children = normalizedChildren,
    }
end

function Element.isElement(value: any): boolean
    return type(value) == "table"
        and value.type ~= nil
        and value.props ~= nil
        and value.children ~= nil
end

return Element
