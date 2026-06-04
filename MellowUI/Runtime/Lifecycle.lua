local Lifecycle = {}

local currentRoot = nil

function Lifecycle.begin(root)
    currentRoot = root
end

function Lifecycle.finish()
    currentRoot = nil
end

function Lifecycle.cleanup(callback)
    if currentRoot and callback then
        table.insert(currentRoot._pendingCleanups, callback)
    end
end

return Lifecycle
