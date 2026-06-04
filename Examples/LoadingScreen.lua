--[[
    Example: LoadingScreen
    Loading screen เต็มจอพร้อม progress bar ที่ animate ได้

    วางเป็น LocalScript ใน StarterGui > ScreenGui
    หรือ StarterPlayerScripts
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local UI                = require(ReplicatedStorage.MellowUI)

-- ── State ────────────────────────────────────────────────────────────────────

local progress = UI.useState(0)   -- 0–100
local statusText = UI.useState("Initialising...")

local root = UI.createRoot("LoadingApp")

-- ── Component ────────────────────────────────────────────────────────────────

local function LoadingScreen(props)
    return UI.Screen({
        Name           = "LoadingScreen",
        IgnoreGuiInset = true,
        Children = {
            -- Full-screen dark background
            UI.Frame({
                Size            = {"100%", "100%"},
                BackgroundColor = "#08080c",
                Children = {

                    -- Game title
                    UI.TextLabel("MELLOW ZERO", {
                        Size        = {500, 70},
                        Position    = {"50%", "42%"},
                        AnchorPoint = {0.5, 1},
                        TextColor   = "#f0f0ff",
                        TextSize    = 48,
                        Font        = "GothamBlack",
                    }),

                    -- Subtitle / version
                    UI.TextLabel("v2.0", {
                        Size        = {200, 28},
                        Position    = {"50%", "42%"},
                        AnchorPoint = {0.5, 0},
                        TextColor   = "#6060a0",
                        TextSize    = 16,
                        Font        = "Gotham",
                    }),

                    -- Status text
                    UI.TextLabel(statusText.value, {
                        Size        = {400, 32},
                        Position    = {"50%", "57%"},
                        AnchorPoint = {0.5, 1},
                        TextColor   = "#9090c0",
                        TextSize    = 16,
                        Font        = "Gotham",
                    }),

                    -- Progress bar track
                    UI.ProgressBar(progress.value / 100, {
                        Size        = {420, 8},
                        Position    = {"50%", "58%"},
                        AnchorPoint = {0.5, 0},
                        Color       = "#8050ff",
                        BackgroundColor = "#2a2a40",
                    }),

                    -- Percent label
                    UI.TextLabel(tostring(math.floor(progress.value)) .. "%", {
                        Size        = {100, 24},
                        Position    = {"50%", "62%"},
                        AnchorPoint = {0.5, 0},
                        TextColor   = "#6060a0",
                        TextSize    = 14,
                        Font        = "Gotham",
                    }),
                }
            })
        }
    })
end

-- ── Re-render on state change ─────────────────────────────────────────────────

local function rerender()
    root:render(UI.createElement(LoadingScreen, {}))
end

progress:subscribe(function() rerender() end)
statusText:subscribe(function() rerender() end)

-- ── First render ──────────────────────────────────────────────────────────────

rerender()

-- ── Simulate loading progress ─────────────────────────────────────────────────

local steps = {
    {pct = 20,  text = "Loading assets..."},
    {pct = 45,  text = "Streaming world..."},
    {pct = 70,  text = "Connecting to server..."},
    {pct = 90,  text = "Almost ready..."},
    {pct = 100, text = "Welcome!"},
}

task.spawn(function()
    for _, step in ipairs(steps) do
        task.wait(0.8)
        progress:set(step.pct)
        statusText:set(step.text)
    end
    task.wait(1.2)
    root:unmount()
    print("[MellowUI] Loading complete — screen unmounted")
end)
