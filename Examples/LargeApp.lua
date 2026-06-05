--[[
    Example: LargeApp
    ตัวอย่างแนวระบบใหญ่ขึ้น: ใช้ store กลาง, component ย่อย,
    dependency-tracked re-render และลด prefix ซ้ำด้วย Mellow.pick(...)

    วางเป็น LocalScript ใน StarterPlayerScripts
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Mellow = require(ReplicatedStorage.MellowUI)

local App, Screen, SafeArea, CenterCard, Column, Row, Title, TextFit, MutedText,
    PrimaryButton, SecondaryButton, ProgressBar, store, computed, context,
    useContext, provide, cleanup, responsive, inputMode, VirtualList, StyleSheet, color, Theme, Debug, Profile, batch, state =
    Mellow.pick(
        "App",
        "Screen",
        "SafeArea",
        "CenterCard",
        "Column",
        "Row",
        "Title",
        "TextFit",
        "MutedText",
        "PrimaryButton",
        "SecondaryButton",
        "ProgressBar",
        "store",
        "computed",
        "context",
        "useContext",
        "provide",
        "cleanup",
        "responsive",
        "inputMode",
        "VirtualList",
        "StyleSheet",
        "color",
        "Theme",
        "Debug",
        "Profile",
        "batch",
        "state"
    )

Debug(true)
Profile(true)

Theme({
    Primary = "#8050ff",
    Secondary = "#2a2a3a",
    Surface = "#161627",
    Stroke = "#36365a",
    Text = "#f0f0ff",
    TextMuted = "#aaaacc",
})

local styles = StyleSheet({
    shell = {
        padding = { phone = 10, tablet = 18, desktop = 0 },
    },

    panel = {
        width = { phone = "94vw", tablet = "520px", desktop = "420px" },
        height = { phone = "min(360px, 82vh)", tablet = "340px", desktop = "310px" },
        scale = { phone = 0.94, tablet = 1, desktop = 1 },
        gap = { phone = 10, tablet = 14, desktop = 14 },
        bg = "Surface",
        radius = 12,
        overflow = "clip",
    },

    tabRow = {
        height = { phone = 92, tablet = 48, desktop = 42 },
        gap = { phone = 6, tablet = 8, desktop = 8 },
    },

    tabButton = {
        width = { phone = 92, tablet = 104, desktop = 96 },
        height = { phone = 44, tablet = 42, desktop = 38 },
    },
})

local gameState = store({
    coins = 500,
    level = 1,
    xp = 0.35,
    selectedTab = "Shop",
})

local inventoryScroll = state(0)
local inventoryItems = {
    "Potion", "Charm", "Rune", "Lantern", "Witch Thread", "Moon Dust",
    "Silver Pin", "Arc Crystal", "Old Key", "Match Token", "Focus Tea",
    "Empty Slot", "Empty Slot", "Empty Slot", "Empty Slot",
}

local PlayerContext = context({
    name = "Arc Witch",
})

local levelLine = computed(function()
    return "Coins: " .. gameState.coins() .. "  |  Level " .. gameState.level()
end)

local function Header()
    local player = useContext(PlayerContext)

    return Column({
        Size = {"100%", 88},
        Gap = 6,

        TextFit(player.name .. " Loadout", {
            Size = {"100%", 38},
            MinTextSize = 16,
            MaxTextSize = 24,
        }),

        MutedText(levelLine(), {
            Size = {"100%", 22},
        }),

        ProgressBar(gameState.xp(), {
            Size = {"100%", 8},
            Color = color("Primary"),
            BackgroundColor = color("Secondary"),
        }),
    })
end

local function Tabs()
    local function tabButton(name)
        local selected = gameState.selectedTab() == name
        local Button = selected and PrimaryButton or SecondaryButton

        return Button(name, {
            class = styles.tabButton,
        }, function()
            gameState.selectedTab(name)
        end)
    end

    return Row({
        class = styles.tabRow,
        Size = {"100%", 42},
        Justify = "Center",

        tabButton("Shop"),
        tabButton("Inventory"),
        tabButton("Stats"),
    })
end

local function Body()
    local tab = gameState.selectedTab()

    if tab == "Shop" then
        return Column({
            Size = {"100%", 96},
            Gap = 8,

            MutedText("Buy training supplies for your next match."),
            PrimaryButton("Buy Potion - 50", function()
                if gameState.coins() >= 50 then
                    batch(function()
                        gameState.coins(gameState.coins() - 50)
                        gameState.xp(math.clamp(gameState.xp() + 0.08, 0, 1))
                    end)
                end
            end),
        })
    end

    if tab == "Inventory" then
        return VirtualList({
            Size = {"100%", 96},
            Items = inventoryItems,
            ItemHeight = 26,
            Gap = 6,
            Overscan = 2,
            Scroll = inventoryScroll,
            ScrollBarImageColor = color("Primary"),
            RenderItem = function(item, index)
                return MutedText(tostring(index) .. ". " .. item .. "  |  " .. inputMode(), {
                    Key = index,
                    Size = {"100%", 26},
                })
            end,
        })
    end

    return Column({
        Size = {"100%", 96},
        Gap = 8,

        MutedText("XP: " .. tostring(math.floor(gameState.xp() * 100)) .. "%"),
        PrimaryButton("Level Up", function()
            gameState.level(gameState.level() + 1)
            gameState.xp(0)
        end),
    })
end

local function LargeApp()
    cleanup(function()
        print("[Mellow] LargeApp cleanup")
    end)

    return Screen({
        Name = "LargeMellowApp",
        IgnoreGuiInset = true,

        SafeArea({
            class = styles.shell,

            provide(PlayerContext, {
                name = "Mellow Witch",
            }, function()
                return CenterCard({
                    class = styles.panel,

                    Column({
                        Size = {"100%", "100%"},
                        Gap = responsive({ phone = 10, tablet = 14, desktop = 14 }),

                        Header(),
                        Tabs(),
                        Body(),
                    }),
                })
            end),
        }),
    })
end

App("LargeMellowApp", LargeApp)
