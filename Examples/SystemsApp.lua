--[[
    Example: SystemsApp
    Commands, forms, modal/navigation, theme variants, and DevTools.

    วางเป็น LocalScript ใน StarterPlayerScripts
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Mellow = require(ReplicatedStorage.MellowUI)

local App, Screen, SafeArea, CenterCard, Column, Row, Title, MutedText, TextBox,
    PrimaryButton, SecondaryButton, DangerButton, RouterView, ModalLayer, ToastLayer,
    ConfirmModal, DevTools, router, modal, toasts, field, form, validators,
    registerCommand, command, ThemeTokens, variant =
    Mellow.pick(
        "App", "Screen", "SafeArea", "CenterCard", "Column", "Row", "Title", "MutedText", "TextBox",
        "PrimaryButton", "SecondaryButton", "DangerButton", "RouterView", "ModalLayer", "ToastLayer",
        "ConfirmModal", "DevTools", "router", "modal", "toasts", "field", "form", "validators",
        "registerCommand", "command", "ThemeTokens", "variant"
    )

ThemeTokens({
    variants = {
        button = {
            danger = { BackgroundColor = "#e5484d", TextColor = "#ffffff" },
        },
    },
})

local appRouter = router("settings")
local appModal = modal()
local toast = toasts()

local redeemField = field("", {
    validators.required("Code required"),
    validators.min(4, "Code is too short"),
})

local settingsForm = form({
    redeem = redeemField,
})

registerCommand("inventory.sort", function()
    toast:push("Inventory sorted")
end)

registerCommand("redeem.submit", settingsForm:submit(function(values)
    toast:push("Redeemed: " .. values.redeem)
end))

local function Settings()
    return CenterCard({
        Size = {380, 260},
        Padding = 16,

        Column({
            Size = {"100%", "100%"},
            Gap = 10,

            Title("Settings"),
            TextBox("Redeem code", redeemField:props({
                Size = {"100%", 42},
            })),
            redeemField.error() and MutedText(redeemField.error(), {
                Size = {"100%", 18},
                TextColor = "#ff6b6b",
            }) or nil,

            Row({
                Size = {"100%", 44},
                Gap = 8,
                PrimaryButton("Redeem", {
                    Size = {"50%", 40},
                    OnClick = command("redeem.submit"),
                }),
                SecondaryButton("Inventory", {
                    Size = {"50%", 40},
                    OnClick = function()
                        appRouter:push("inventory")
                    end,
                }),
            }),

            DangerButton("Reset Data", {
                Size = {"100%", 40},
                style = variant("button.danger"),
            }, function()
                appModal:open("confirmReset")
            end),
        }),
    })
end

local function Inventory()
    return CenterCard({
        Size = {380, 220},
        Padding = 16,

        Column({
            Size = {"100%", "100%"},
            Gap = 10,

            Title("Inventory"),
            MutedText("Command buttons keep actions out of UI components."),
            PrimaryButton("Sort", {
                Size = {"100%", 40},
                OnClick = command("inventory.sort"),
            }),
            SecondaryButton("Back", {
                Size = {"100%", 40},
                OnClick = function()
                    appRouter:back()
                end,
            }),
        }),
    })
end

local screens = {
    settings = Settings,
    inventory = Inventory,
}

local modals = {
    confirmReset = function(props)
        return ConfirmModal({
            Title = "Reset data?",
            Message = "This is only a UI example.",
            ConfirmText = "Reset",
            OnConfirm = function()
                props.Modal:close()
                toast:push("Reset confirmed", { kind = "error" })
            end,
            OnCancel = function()
                props.Modal:close()
            end,
        })
    end,
}

local function SystemsApp()
    return Screen({
        Name = "MellowSystemsApp",
        IgnoreGuiInset = true,

        SafeArea({
            RouterView(appRouter, screens),
            ModalLayer(appModal, modals),
            ToastLayer(toast),
            DevTools(),
        }),
    })
end

App("MellowSystemsApp", SystemsApp)
