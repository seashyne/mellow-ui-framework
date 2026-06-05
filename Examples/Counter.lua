--[[
    Example: Counter
    Syntax sugar version: no UI prefix spam, inline children, callable state,
    short layout helpers, and App for auto re-render.

    วางเป็น LocalScript ใน StarterPlayerScripts
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Mellow = require(ReplicatedStorage.MellowUI)

local Mount, Screen, CenterCard, Column, Row, Title,
    PrimaryButton, SecondaryButton, state, color, Theme, tween, animation =
    Mellow.pick(
        "App",
        "Screen",
        "CenterCard",
        "Column",
        "Row",
        "Title",
        "PrimaryButton",
        "SecondaryButton",
        "state",
        "color",
        "Theme",
        "tween",
        "animation"
    )

Theme({
    Primary = "#8050ff",
    Secondary = "#2a2a3a",
    Surface = "#1a1a2e",
    Stroke = "#3a3a5a",
    Text = "#f0f0ff",
    TextMuted = "#aaaacc",
})

local count = state(0)

local function Counter()
    return Screen({
        Name = "CounterScreen",

        CenterCard({
            Name = "Card",
            Size = {320, 220},
            Animate = animation({
                Enter = tween({
                    BackgroundTransparency = 0,
                    Scale = 1,
                }, {
                    From = {
                        BackgroundTransparency = 1,
                        Scale = 0.94,
                    },
                    Time = 0.18,
                    Easing = "Quad",
                    Direction = "Out",
                }),
            }),

            Column({
                Size = {"100%", "100%"},
                Gap = 14,
                Align = "Center",
                Justify = "Center",

                Title("Count: " .. tostring(count())),

                Row({
                    Size = {"100%", 44},
                    Gap = 10,
                    Align = "Center",
                    Justify = "Center",

                    SecondaryButton("-", {
                        Size = {70, 44},
                        TextSize = 24,
                        Animate = animation({
                            Hover = tween({ Scale = 1.06 }, { Time = 0.12 }),
                            Press = tween({ Scale = 0.94 }, { Time = 0.08 }),
                            Rest = tween({ Scale = 1 }, { Time = 0.12 }),
                        }),
                    }, function()
                        count(count() - 1)
                    end),

                    SecondaryButton("0", {
                        Size = {70, 44},
                        TextColor = color("TextMuted"),
                        Animate = animation({
                            Hover = tween({ Scale = 1.06 }, { Time = 0.12 }),
                            Press = tween({ Scale = 0.94 }, { Time = 0.08 }),
                            Rest = tween({ Scale = 1 }, { Time = 0.12 }),
                        }),
                    }, function()
                        count(0)
                    end),

                    PrimaryButton("+", {
                        Size = {70, 44},
                        TextSize = 24,
                        Animate = animation({
                            Hover = tween({ Scale = 1.06 }, { Time = 0.12 }),
                            Press = tween({ Scale = 0.94 }, { Time = 0.08 }),
                            Rest = tween({ Scale = 1 }, { Time = 0.12 }),
                        }),
                    }, function()
                        count(count() + 1)
                    end),
                }),
            }),
        }),
    })
end

Mount("CounterApp", Counter)
