--[[
    MellowUI / Runtime / State.lua
    Reactive state primitive — like React's useState but as an object.

    Usage:
        local State = require(script.Parent.State)
        local count = State.use(0)

        count:set(5)
        print(count.value)  --> 5

        local unsub = count:subscribe(function(newVal)
            print("changed to", newVal)
        end)
        unsub()  -- stop listening
]]

local State = {}
State.__index = State
State.__call = function(self, ...)
    if select("#", ...) == 0 then
        State._trackRead(self)
        return self.value
    end
    return self:set(...)
end

local globalListeners = {}
local currentCollector = nil
local batchDepth = 0
local pendingStates = {}
local pendingOrder = {}

local function queueState(state)
    if not pendingStates[state] then
        pendingStates[state] = true
        table.insert(pendingOrder, state)
    end
end

local function notifyState(state)
    local Debug = require(script.Parent.Debug)
    local newValue = state.value
    Debug.stateChanged(state, newValue)
    local snapshot = table.clone(state._listeners)
    for _, listener in ipairs(snapshot) do
        listener(newValue)
    end
    for _, listener in ipairs(table.clone(globalListeners)) do
        listener(state, newValue)
    end
end

local function flushBatch()
    local order = pendingOrder
    pendingStates = {}
    pendingOrder = {}

    for _, state in ipairs(order) do
        notifyState(state)
    end
end

export type StateInstance = {
    value      : any,
    __call     : (self: StateInstance, newValue: any?) -> any,
    set        : (self: StateInstance, newValue: any) -> any,
    subscribe  : (self: StateInstance, listener: (any) -> ()) -> () -> (),
}

function State.new(initial: any): StateInstance
    local self = setmetatable({}, State)
    self.value = initial
    self._listeners = {}
    return self
end

function State:set(newValue: any): any
    if self.value == newValue then
        return newValue
    end
    self.value = newValue

    if batchDepth > 0 then
        queueState(self)
        return newValue
    end

    notifyState(self)
    return newValue
end

function State:get(): any
    State._trackRead(self)
    return self.value
end

function State:subscribe(listener: (any) -> ()): () -> ()
    table.insert(self._listeners, listener)
    return function()
        local idx = table.find(self._listeners, listener)
        if idx then
            table.remove(self._listeners, idx)
        end
    end
end

-- Convenience alias: State.use(initial) mirrors Python useState(initial)
function State.use(initial: any): StateInstance
    return State.new(initial)
end

function State.isState(value: any): boolean
    return type(value) == "table"
        and getmetatable(value) == State
        and type(value.subscribe) == "function"
end

function State.batch(callback: () -> any): any
    batchDepth += 1
    local ok, result = pcall(callback)
    batchDepth -= 1

    if batchDepth == 0 then
        flushBatch()
    end

    if not ok then
        error(result, 2)
    end

    return result
end

function State._trackRead(state: StateInstance)
    if currentCollector then
        currentCollector(state)
    end
end

function State.trackReads(callback: () -> any): (any, { StateInstance })
    local previousCollector = currentCollector
    local seen = {}
    local reads = {}

    currentCollector = function(state)
        if not seen[state] then
            seen[state] = true
            table.insert(reads, state)
        end
    end

    local ok, result = pcall(callback)
    currentCollector = previousCollector

    if not ok then
        error(result, 2)
    end

    return result, reads
end

function State.onAnyChanged(listener: (StateInstance, any) -> ()): () -> ()
    table.insert(globalListeners, listener)
    return function()
        local idx = table.find(globalListeners, listener)
        if idx then
            table.remove(globalListeners, idx)
        end
    end
end

function State.store(initial: { [string]: any })
    local fields = {}
    local store = {}

    for key, value in pairs(initial or {}) do
        fields[key] = State.use(value)
    end

    function store:get(key)
        local field = fields[key]
        return field and field() or nil
    end

    function store:set(key, value)
        if not fields[key] then
            fields[key] = State.use(value)
            return value
        end
        return fields[key](value)
    end

    function store:update(key, updater)
        local current = store:get(key)
        return store:set(key, updater(current))
    end

    function store:state(key)
        return fields[key]
    end

    function store:subscribe(key, listener)
        local field = fields[key]
        if not field then
            fields[key] = State.use(nil)
            field = fields[key]
        end
        return field:subscribe(listener)
    end

    return setmetatable(store, {
        __index = function(_, key)
            return fields[key]
        end,
        __newindex = function(_, key, value)
            store:set(key, value)
        end,
    })
end

function State.computed(compute: () -> any): StateInstance
    local computedState = State.use(nil)
    local depUnsubs = {}
    local updating = false

    local function clearDeps()
        for _, unsub in ipairs(depUnsubs) do
            unsub()
        end
        depUnsubs = {}
    end

    local function update()
        if updating then return end
        updating = true

        local value, deps = State.trackReads(compute)
        computedState:set(value)

        clearDeps()
        for _, dep in ipairs(deps) do
            if dep ~= computedState then
                table.insert(depUnsubs, dep:subscribe(update))
            end
        end

        updating = false
    end

    function computedState:destroy()
        clearDeps()
    end

    update()
    return computedState
end

return State
