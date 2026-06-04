--[[
    Example: HelloUI
    วางไฟล์นี้เป็น LocalScript ใน StarterPlayerScripts หรือ StarterGui

    แสดงหน้าจอง่ายๆ ด้วย TextLabel และ Button
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UI = require(ReplicatedStorage.MellowUI)

-- ── Component ────────────────────────────────────────────────────────────────

local function App(props)
    return UI.Screen({
        Name = "HelloScreen",
        Children = {
            -- พื้นหลังสีดำกึ่งโปร่งใส
            UI.Frame({
                Size             = {"100%", "100%"},
                BackgroundColor  = "#08080c",
                BackgroundTransparency = 0,
                Children = {
                    -- ชื่อ
                    UI.TextLabel("Hello Mellow UI!", {
                        Size      = {400, 60},
                        Position  = {"50%", "45%"},
                        AnchorPoint = {0.5, 0.5},
                        TextColor = "#f0f0ff",
                        TextSize  = 36,
                        Font      = "GothamBold",
                    }),
                    -- ปุ่ม Play
                    UI.Button("▶  Play", {
                        Size      = {220, 54},
                        Position  = {"50%", "58%"},
                        AnchorPoint = {0.5, 0.5},
                        BackgroundColor = "#8050ff",
                        TextColor = "#ffffff",
                        TextSize  = 20,
                        Font      = "GothamMedium",
                        Children  = { UI.Corner(12) },
                        OnClick   = function()
                            print("[MellowUI] Play clicked!")
                        end,
                    }),
                }
            })
        }
    })
end

-- ── Mount ────────────────────────────────────────────────────────────────────

local root = UI.createRoot("HelloApp")
root:render(UI.createElement(App, {}))
