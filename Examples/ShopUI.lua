--[[
    Example: ShopUI
    ตัวอย่าง UI ร้านค้าที่ซับซ้อนขึ้น — ScrollingFrame + ListLayout +
    dynamic item list จาก component function

    วางเป็น LocalScript ใน StarterPlayerScripts
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UI = require(ReplicatedStorage.MellowUI)

-- ── Mock data ─────────────────────────────────────────────────────────────────

local ITEMS = {
    { name = "Speed Potion",  price = 50,   color = "#4080ff" },
    { name = "Shield",        price = 120,  color = "#60c060" },
    { name = "Bomb",          price = 80,   color = "#ff6040" },
    { name = "Grapple Hook",  price = 200,  color = "#c060ff" },
    { name = "Jetpack",       price = 350,  color = "#ffb040" },
    { name = "Stealth Cloak", price = 180,  color = "#40c0c0" },
}

-- ── State ─────────────────────────────────────────────────────────────────────

local coins      = UI.useState(500)
local lastBought = UI.useState("")
local isOpen     = UI.useState(true)
local root       = UI.createRoot("ShopApp")

-- ── Sub-components ────────────────────────────────────────────────────────────

local function ItemRow(props)
    local item  = props.item
    local onBuy = props.onBuy

    return UI.Frame({
        Size            = {"100%", 44},
        BackgroundColor = "#1e1e30",
        Children = {
            UI.Corner(8),
            UI.Padding({ All = 8 }),

            -- Colour dot
            UI.Frame({
                Size        = {28, 28},
                Position    = {0, "50%"},
                AnchorPoint = {0, 0.5},
                BackgroundColor = item.color,
                Children    = { UI.Corner(14) },
            }),

            -- Item name
            UI.TextLabel(item.name, {
                Size        = {180, 28},
                Position    = {40, "50%"},
                AnchorPoint = {0, 0.5},
                TextColor   = "#e0e0f0",
                TextSize    = 16,
                Font        = "GothamMedium",
            }),

            -- Price
            UI.TextLabel("🪙 " .. tostring(item.price), {
                Size        = {80, 28},
                Position    = {230, "50%"},
                AnchorPoint = {0, 0.5},
                TextColor   = "#ffd060",
                TextSize    = 15,
            }),

            -- Buy button
            UI.Button("Buy", {
                Size        = {70, 30},
                Position    = {320, "50%"},
                AnchorPoint = {0, 0.5},
                BackgroundColor = coins.value >= item.price and "#8050ff" or "#383850",
                TextColor   = coins.value >= item.price and "#ffffff" or "#606080",
                TextSize    = 14,
                Font        = "GothamMedium",
                Children    = { UI.Corner(8) },
                OnClick     = function()
                    if coins.value >= item.price then
                        onBuy(item)
                    end
                end,
            }),
        }
    })
end

local function ShopPanel(props)
    if not isOpen.value then return UI.Screen({ Name = "ShopScreen" }) end

    -- Build item rows
    local rows = {}
    for _, item in ipairs(ITEMS) do
        table.insert(rows, ItemRow({
            item  = item,
            onBuy = props.onBuy,
        }))
    end

    return UI.Screen({
        Name = "ShopScreen",
        Children = {
            -- Backdrop
            UI.Frame({
                Size            = {"100%", "100%"},
                BackgroundColor = "#000000",
                BackgroundTransparency = 0.5,

                Children = {
                    -- Panel card
                    UI.Frame({
                        Size        = {420, 460},
                        Position    = {"50%", "50%"},
                        AnchorPoint = {0.5, 0.5},
                        BackgroundColor = "#12121e",
                        Children = {
                            UI.Corner(16),
                            UI.Stroke({ Thickness = 1, Color = "#3a3a5a" }),
                            UI.Padding({ All = 16 }),

                            -- Header
                            UI.TextLabel("🛒  Shop", {
                                Size      = {260, 36},
                                Position  = {0, 0},
                                TextColor = "#f0f0ff",
                                TextSize  = 22,
                                Font      = "GothamBlack",
                            }),

                            -- Coin balance
                            UI.TextLabel("🪙 " .. tostring(coins.value), {
                                Size        = {120, 36},
                                Position    = {"100%", 0},
                                AnchorPoint = {1, 0},
                                TextColor   = "#ffd060",
                                TextSize    = 18,
                                Font        = "GothamBold",
                            }),

                            -- Last bought message
                            UI.TextLabel(lastBought.value ~= "" and ("✔ Bought: " .. lastBought.value) or "", {
                                Size      = {380, 24},
                                Position  = {0, 42},
                                TextColor = "#80ff80",
                                TextSize  = 13,
                            }),

                            -- Scrollable item list
                            UI.ScrollingFrame({
                                Size                = {388, 310},
                                Position            = {0, 72},
                                BackgroundTransparency = 1,
                                CanvasSize          = {0, #ITEMS * 52},
                                ScrollBarThickness  = 4,
                                ScrollBarImageColor = "#4040a0",
                                Children = {
                                    UI.ListLayout({
                                        Padding          = 8,
                                        FillDirection    = "Vertical",
                                        HorizontalAlignment = "Center",
                                        SortOrder        = "LayoutOrder",
                                    }),
                                    table.unpack(rows),
                                }
                            }),

                            -- Close button
                            UI.Button("✕", {
                                Size        = {36, 36},
                                Position    = {"100%", 0},
                                AnchorPoint = {1, 0},
                                BackgroundTransparency = 1,
                                TextColor   = "#8080a0",
                                TextSize    = 20,
                                OnClick     = function()
                                    isOpen:set(false)
                                end,
                            }),
                        }
                    })
                }
            })
        }
    })
end

-- ── Wiring ────────────────────────────────────────────────────────────────────

local function rerender()
    root:render(UI.createElement(ShopPanel, {
        onBuy = function(item)
            coins:set(coins.value - item.price)
            lastBought:set(item.name)
        end,
    }))
end

coins:subscribe(function() rerender() end)
lastBought:subscribe(function() rerender() end)
isOpen:subscribe(function() rerender() end)

rerender()
