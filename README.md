# Mellow UI Framework — Roblox Luau Edition

React-like declarative UI framework สำหรับ Roblox Studio
แปลงมาจาก Python v1 prototype ให้ทำงานกับ Roblox GUI จริง

Current version: **v1.3**

---

## Release Notes

### v1.3
- เพิ่ม command system ผ่าน `command`, `on`, `registerCommand` และ `runCommand` สำหรับ bind local handler หรือ fallback ไป remote action
- เพิ่ม form helpers: `field`, `form`, `validate`, `debounce` และ `validators` สำหรับ input validation
- เพิ่ม navigation helpers: `router`, `screen`, `modal`, `toasts`, `RouterView`, `ModalLayer`, `ToastLayer` และ `ConfirmModal`
- เพิ่ม theme tokens/variants ผ่าน `ThemeTokens` และ `variant(...)` พร้อม `DangerButton`
- เพิ่ม DevTools overlay และ `DevTools.info()` สำหรับดู render, state, input mode และ breakpoint ระหว่างพัฒนา
- เพิ่ม `Examples/SystemsApp.lua` เป็นตัวอย่างรวม command, form, router, modal, toast และ DevTools

### v1.2
- เพิ่ม `memo(...)` สำหรับ cache component render เมื่อ props ไม่เปลี่ยน
- เพิ่ม `batch(...)` เพื่อรวม state updates หลายครั้งให้ notify รอบเดียว
- เพิ่ม fine-grained state prop binding ช่วย patch GUI props จาก state โดยไม่ต้อง rebuild ทั้ง tree
- เพิ่ม `VirtualList` สำหรับ list ยาวและ render เฉพาะช่วงที่เห็น
- เพิ่ม render profiler ผ่าน `Profile(true/false)` สำหรับ timing และ node counters

### v1.1
- เพิ่ม animation/tween helpers, remote action binding, input mode tracking และ debug warnings
- เพิ่ม responsive style helpers, overflow/auto-scroll/text-fit และ public API สำหรับงาน GUI ที่ซับซ้อนขึ้น

---

## โครงสร้างไฟล์

```
MellowUI/
├── init.lua                  ← public API (require ตรงนี้)
├── Runtime/
│   ├── Element.lua           ← virtual element model (createElement)
│   ├── State.lua             ← reactive state/store/computed
│   ├── Renderer.lua          ← Roblox GUI renderer + diff/patch
│   ├── Animation.lua         ← TweenService helpers
│   ├── Actions.lua           ← Remote action binding
│   ├── Commands.lua          ← command/local-or-remote actions
│   ├── Forms.lua             ← fields, forms, validators, debounce
│   ├── Navigation.lua        ← router, modal, toast state helpers
│   ├── Theme.lua             ← theme tokens and variants
│   ├── Input.lua             ← mouse/keyboard/touch/gamepad mode
│   ├── Debug.lua             ← dev warnings and profiling
│   └── DevTools.lua          ← runtime debug snapshots
└── Components/
    └── init.lua              ← built-in component helpers
```

---

## ติดตั้ง

1. วางโฟลเดอร์ `MellowUI` ทั้งหมดลงใน **ReplicatedStorage** ใน Roblox Studio
2. ใน LocalScript ของคุณ:

```lua
local Mellow = require(game.ReplicatedStorage.MellowUI)
```

> สำหรับ Server-side GUI ให้วางใน **ServerScriptService** แทน และใช้จาก Script

---

## Quick Start

```lua
local Mellow = require(game.ReplicatedStorage.MellowUI)
local Mount, Screen, CenterCard, Column, Title, PrimaryButton, state =
    Mellow.pick("App", "Screen", "CenterCard", "Column", "Title", "PrimaryButton", "state")

local count = state(0)

local function Counter()
    return Screen({
        CenterCard({
            Size = {320, 180},

            Column({
                Gap = 12,
                Title("Count: " .. count()),
                PrimaryButton("+1", function()
                    count(count() + 1)
                end),
            }),
        }),
    })
end

Mount("Counter", Counter)
```

### Large App Pattern

```lua
local Mellow = require(game.ReplicatedStorage.MellowUI)
local App, Screen, CenterCard, Column, Row, Title, PrimaryButton, store =
    Mellow.pick("App", "Screen", "CenterCard", "Column", "Row", "Title", "PrimaryButton", "store")

local data = store({
    coins = 500,
    tab = "Shop",
})

local function Header()
    return Title("Coins: " .. data.coins())
end

local function Tabs()
    return Row({
        PrimaryButton("Shop", function()
            data.tab("Shop")
        end),
        PrimaryButton("Stats", function()
            data.tab("Stats")
        end),
    })
end

local function Main()
    return Screen({
        CenterCard({
            Size = {420, 300},
            Column({
                Header(),
                Tabs(),
                Title("Current tab: " .. data.tab()),
            }),
        }),
    })
end

App("MainHud", Main)
```

Mellow จะ track state ที่ component อ่านเอง จอที่ไม่ได้อ่าน state ตัวนั้นจะไม่ re-render ตามไปด้วย เหมาะกับการแยกหลายหน้าหรือหลายระบบ

### PC / iPad / Phone Responsive

Mellow มี breakpoint จาก viewport และ input mode:

- `phone`
- `tablet`
- `desktop`

ใช้ `responsive(...)` เพื่อเลือกค่าให้เหมาะกับอุปกรณ์:

```lua
local Mount, Screen, SafeArea, CenterCard, Column, Title, PrimaryButton, responsive, Scale =
    Mellow.pick("App", "Screen", "SafeArea", "CenterCard", "Column", "Title", "PrimaryButton", "responsive", "Scale")

local function Shop()
    return Screen({
        IgnoreGuiInset = true,

        SafeArea({
            Padding = responsive({ phone = 10, tablet = 18, desktop = 0 }),

            CenterCard({
                Size = responsive({
                    phone = {"94%", 360},
                    tablet = {520, 340},
                    desktop = {420, 310},
                }),

                Scale(responsive({
                    phone = 0.94,
                    tablet = 1,
                    desktop = 1,
                })),

                Column({
                    Gap = responsive({ phone = 10, tablet = 14, desktop = 14 }),
                    Title("Shop"),
                    PrimaryButton("Buy", {
                        Size = responsive({
                            phone = {"100%", 48},
                            tablet = {180, 44},
                            desktop = {160, 40},
                        }),
                    }, buyItem),
                }),
            }),
        }),
    })
end

Mount("Shop", Shop)
```

`SafeArea` ช่วยกัน notch/topbar/mobile inset, `Scale` ใช้ `UIScale`, และปุ่ม preset จะใส่ `UISizeConstraint` ขั้นต่ำให้เหมาะกับ touch โดยอัตโนมัติ

### Mellow StyleSheet

ใช้ `StyleSheet` เพื่อทำ design system แบบ CSS-inspired โดยไม่ต้องเขียน Roblox props ซ้ำทุก component:

```lua
local StyleSheet, CenterCard, Column, PrimaryButton =
    Mellow.pick("StyleSheet", "CenterCard", "Column", "PrimaryButton")

local styles = StyleSheet({
    panel = {
        width = { phone = "94vw", tablet = "520px", desktop = "420px" },
        height = "min(360px, 82vh)",
        maxHeight = "calc(100vh - 32px)",
        padding = 16,
        gap = 12,
        radius = 12,
        bg = "Surface",
        overflow = "clip",
    },

    button = {
        width = "100%",
        height = "clamp(44px, 8vh, 52px)",
    },
})

CenterCard({
    class = styles.panel,

    Column({
        Gap = 12,
        PrimaryButton("Buy", {
            class = styles.button,
        }, buyItem),
    }),
})
```

รองรับ `class = styles.name`, `style = { ... }`, responsive map, และหน่วย `px`, `%`, `vw`, `vh`, `min()`, `max()`, `clamp()`, `calc()`

### Animation / Tween

ใช้ `tween(...)` กับ `Animate` เพื่อเล่น animation ตอนเข้า, hover, press หรือ update:

```lua
local tween, animation, PrimaryButton =
    Mellow.pick("tween", "animation", "PrimaryButton")

PrimaryButton("Play", {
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

        Hover = tween({ Scale = 1.06 }, { Time = 0.12 }),
        Press = tween({ Scale = 0.94 }, { Time = 0.08 }),
        Rest = tween({ Scale = 1 }, { Time = 0.12 }),
    }),
}, playGame)
```

รองรับ properties ที่ใช้บ่อย: `Size`, `Position`, `BackgroundTransparency`, `TextTransparency`, `ImageTransparency`, `Rotation`, `BackgroundColor`, `TextColor`, `ImageColor`, `Scale`

### Overflow / AutoScroll / TextFit

ใช้ `Overflow` เมื่อต้องการ clip ลูกไม่ให้หลุดกรอบ และใช้ `AutoScroll` เมื่อ content ยาวเกินกล่อง:

```lua
local AutoScroll, Column, MutedText = Mellow.pick("AutoScroll", "Column", "MutedText")

AutoScroll({
    Size = {"100%", 180},
    ScrollBarThickness = 6,

    Column({
        Size = {"100%", 0},
        AutomaticSize = "Y",
        Gap = 8,

        MutedText("Quest 1"),
        MutedText("Quest 2"),
        MutedText("Quest 3"),
    }),
})
```

ใช้ `TextFit` เมื่อตัวอักษรยาวและไม่อยากให้ล้น container:

```lua
local TextFit = Mellow.pick("TextFit")

TextFit("Very long player name", {
    Size = {"100%", 42},
    MinTextSize = 12,
    MaxTextSize = 24,
})
```

ใน `StyleSheet` ใช้ `overflow = "clip"` เพื่อเปิด `ClipsDescendants` และใช้ `textFit = { min = 12, max = 22 }` เพื่อใส่ `UITextSizeConstraint` ให้อัตโนมัติ

### Remote Action Binding

`action(...)` ทำให้ปุ่มยิง RemoteEvent/RemoteFunction ได้สั้นขึ้น โดยหา remote จาก `ReplicatedStorage.Remotes` ก่อน แล้วค่อยหาใน `ReplicatedStorage`:

```lua
local PrimaryButton, action = Mellow.pick("PrimaryButton", "action")

PrimaryButton("Buy", action("BuyItem", "Potion", 50))
```

ถ้าส่ง `RemoteEvent` หรือ `RemoteFunction` instance เข้ามาตรง ๆ ก็ใช้ได้:

```lua
PrimaryButton("Ready", action(ReplicatedStorage.Remotes.Ready))
```

### Event Sugar / Command System

ใช้ `command(...)` หรือ alias `on(...)` เพื่อแยก action ออกจาก component:

```lua
local PrimaryButton, command, registerCommand =
    Mellow.pick("PrimaryButton", "command", "registerCommand")

registerCommand("inventory.sort", function()
    print("sort inventory locally")
end)

PrimaryButton("Sort", command("inventory.sort"))
PrimaryButton("Buy", command("BuyItem", "Potion", 50)) -- fallback ไป remote ถ้าไม่มี local handler
```

เหมาะกับเกมใหญ่ เพราะปุ่มไม่ต้องมี `OnClick = function() ... end` กระจายทุกไฟล์

### Form / Input Validation

ใช้ `field`, `form`, `validators`, `debounce` สำหรับ settings, redeem code, search, username:

```lua
local field, form, validators, TextBox, PrimaryButton =
    Mellow.pick("field", "form", "validators", "TextBox", "PrimaryButton")

local code = field("", {
    validators.required("Code required"),
    validators.min(4, "Code is too short"),
})

local redeemForm = form({ code = code })

TextBox("Redeem code", code:props({
    Size = {"100%", 42},
}))

PrimaryButton("Redeem", redeemForm:submit(function(values)
    print(values.code)
end))
```

### Navigation / Modal / Toast

ใช้ `router`, `RouterView`, `modal`, `ModalLayer`, `toasts`, `ToastLayer` เพื่อไม่ให้ screen state กระจาย:

```lua
local router, RouterView, modal, ModalLayer, toasts, ToastLayer =
    Mellow.pick("router", "RouterView", "modal", "ModalLayer", "toasts", "ToastLayer")

local appRouter = router("shop")
local appModal = modal()
local toast = toasts()

local screens = {
    shop = ShopScreen,
    inventory = InventoryScreen,
}

Screen({
    RouterView(appRouter, screens),
    ModalLayer(appModal, {
        confirmBuy = ConfirmBuyModal,
    }),
    ToastLayer(toast),
})
```

เปิดหน้า:

```lua
appRouter:push("inventory")
appRouter:back()
appModal:open("confirmBuy", { itemId = "Potion" })
toast:push("Bought Potion")
```

### Theme Tokens / Variants

ใช้ `ThemeTokens` เพิ่ม spacing, typography, shadow/elevation และ component variants:

```lua
local ThemeTokens, variant, PrimaryButton =
    Mellow.pick("ThemeTokens", "variant", "PrimaryButton")

ThemeTokens({
    spacing = { sm = 8, md = 12, lg = 16 },
    variants = {
        button = {
            danger = { BackgroundColor = "#e5484d", TextColor = "#ffffff" },
        },
        panel = {
            compact = { Padding = 10, Radius = 8 },
        },
    },
})

PrimaryButton("Delete", variant("button.danger", {
    Size = {120, 40},
}))
```

### Input Mode / Focus

Mellow track input ล่าสุดให้ UI ปรับตัวตาม PC/iPad/phone หรือ gamepad ได้:

```lua
local inputMode, isTouchInput, responsive = Mellow.pick("inputMode", "isTouchInput", "responsive")

local mode = inputMode() -- "mouse" | "keyboard" | "touch" | "gamepad"
local buttonHeight = isTouchInput() and 52 or 40
local panelWidth = responsive({ phone = "94vw", tablet = "520px", desktop = "420px" })
```

Animation รองรับ `Focus` สำหรับ keyboard/gamepad selection:

```lua
PrimaryButton("Start", {
    Animate = animation({
        Focus = tween({ Scale = 1.06 }, { Time = 0.12 }),
        Rest = tween({ Scale = 1 }, { Time = 0.12 }),
    }),
}, startGame)
```

### Dev Warnings / Debug Mode

เปิด debug เฉพาะตอนพัฒนาเพื่อให้ Mellow เตือนเรื่อง class ที่หาไม่เจอ, element type ผิด, remote ไม่เจอ หรือ remote type ไม่ถูก:

```lua
local Debug = Mellow.pick("Debug")

Debug(true)
```

ปิดไว้ใน production ได้ด้วย `Debug(false)` เพื่อลด noise ใน output

### DevTools Overlay

ใช้ `DevTools()` เพื่อแสดงข้อมูลในเกมตอนทดสอบ: render ms, mount/patch/destroy, memo skip, prop binding, input mode, breakpoint และ state ล่าสุด:

```lua
local DevTools, Profile = Mellow.pick("DevTools", "Profile")

Profile(true)

Screen({
    AppContent(),
    DevTools(),
})
```

### React-like Runtime Features

Mellow ไม่ rebuild ทั้ง tree ทุกครั้งแล้ว: root จะ patch instance เดิมเมื่อ `type`/`Key` ตรงกัน, update props, reconnect events และ patch children ตามลำดับหรือ `Key`

```lua
local item = Row({
    Key = itemId,
    Title(itemName),
})
```

ใช้ `computed` สำหรับค่าที่ derive จาก state หลายตัว:

```lua
local coins = state(500)
local bonus = state(25)
local total = computed(function()
    return coins() + bonus()
end)
```

ใช้ `context` เพื่อแชร์ dependency ข้าม component โดยไม่ต้องส่ง props ยาว ๆ:

```lua
local PlayerContext = context({ name = "Guest" })

local function Header()
    local player = useContext(PlayerContext)
    return Title(player.name)
end

local function Main()
    return Screen({
        provide(PlayerContext, { name = "Witch" }, function()
            return Header()
        end),
    })
end
```

ใช้ `cleanup` สำหรับ connection หรือ resource ที่ต้องปิดตอน re-render/unmount:

```lua
local function Panel()
    cleanup(function()
        print("Panel cleaned")
    end)

    return Title("Open")
end
```

### Performance Toolkit

ใช้ `memo(Component)` กัน component ย่อย render ซ้ำเมื่อ props เท่าเดิม:

```lua
local memo, TextLabel = Mellow.pick("memo", "TextLabel")

local PlayerName = memo(function(props)
    return TextLabel(props.name, {
        Size = {"100%", 28},
    })
end)
```

ใช้ `batch(...)` เมื่อเปลี่ยนหลาย state พร้อมกัน เพื่อ notify subscribers รอบเดียว:

```lua
local batch = Mellow.pick("batch")

batch(function()
    coins(coins() - 50)
    xp(xp() + 0.08)
    selectedTab("Inventory")
end)
```

ส่ง state object เป็น prop ได้โดยตรงเพื่อให้ Mellow update property นั้นกับ Instance จริง ไม่ต้อง render component ใหม่:

```lua
local title = Mellow.state("Shop")

Mellow.TextLabel(title, {
    Size = {"100%", 32},
})

title("Inventory") -- update Text property directly
```

ใช้ `VirtualList` สำหรับ inventory/shop ที่มี item จำนวนมาก โดย render เฉพาะช่วงที่เห็น:

```lua
local VirtualList, state, MutedText = Mellow.pick("VirtualList", "state", "MutedText")

local scroll = state(0)
local items = { "Potion", "Charm", "Rune" }

VirtualList({
    Size = {"100%", 260},
    Items = items,
    ItemHeight = 36,
    Gap = 6,
    Overscan = 3,
    Scroll = scroll,
    RenderItem = function(item, index)
        return MutedText(tostring(index) .. ". " .. item, {
            Key = index,
            Size = {"100%", 36},
        })
    end,
})
```

เปิด profiler เพื่อดูเวลา render และจำนวน node ที่ mount/patch/destroy:

```lua
local Profile = Mellow.pick("Profile")

Profile(true)
```

ตัวอย่าง output:

```text
[MellowUI] render 1.24ms | mounted=4 patched=18 destroyed=0 memoSkipped=6 propUpdates=0
```

### Full API Style

```lua
local UI = require(game.ReplicatedStorage.MellowUI)

local function App(props)
    return UI.Screen({
        Name = "MyScreen",
        Children = {
            UI.TextLabel("Hello Mellow UI!", {
                Size      = {400, 60},
                Position  = {"50%", "50%"},
                AnchorPoint = {0.5, 0.5},
                TextColor = "#f0f0ff",
                TextSize  = 32,
            }),
            UI.Button("Play", {
                Size      = {200, 50},
                Position  = {"50%", "62%"},
                AnchorPoint = {0.5, 0.5},
                BackgroundColor = "#8050ff",
                TextColor = "#ffffff",
                Children  = { UI.Corner(12) },
                OnClick   = function()
                    print("Play!")
                end,
            }),
        }
    })
end

local root = UI.createRoot("MyApp")
root:render(UI.createElement(App, {}))
```

### Syntax Sugar Style

```lua
local Mellow = require(game.ReplicatedStorage.MellowUI)
local Mount, Screen, CenterCard, Column, Title, PrimaryButton, state, Theme =
    Mellow.pick("App", "Screen", "CenterCard", "Column", "Title", "PrimaryButton", "state", "Theme")

Theme({
    Primary = "#8050ff",
    Surface = "#1a1a2e",
    Text = "#f0f0ff",
})

local count = state(0)

local function Counter()
    return Screen({
        CenterCard({
            Size = {320, 180},

            Column({
                Size = {"100%", "100%"},
                Gap = 12,

                Title("Count: " .. count()),
                PrimaryButton("+1", function()
                    count(count() + 1)
                end),
            }),
        }),
    })
end

Mount("Counter", Counter) -- auto re-render when state changes
```

---

## API Reference

### createElement / component helpers

```lua
UI.createElement(type, props, children?)
-- type: string (Roblox class) หรือ function component
-- props: table; key Children จะถูก extract เป็น children อัตโนมัติ
-- children: array of Elements หรือ nested arrays
```

### createRoot + render

```lua
local root = UI.createRoot("MyApp")  -- ชื่อสำหรับ debug
root:render(element)      -- mount ลง PlayerGui (LocalScript เท่านั้น)
root:render(element, parentInstance)  -- mount ลง instance ที่กำหนด
root:bind(component, props?) -- render function component และ re-render เมื่อ state เปลี่ยน
root:unmount()            -- destroy GUI tree ทั้งหมด

UI.App("MyApp", App)      -- shorthand: createRoot + bind + return root
```

### pick / store สำหรับระบบใหญ่

```lua
local Mellow = require(game.ReplicatedStorage.MellowUI)
local Mount, Screen, Row, Column, PrimaryButton, store =
    Mellow.pick("App", "Screen", "Row", "Column", "PrimaryButton", "store")

local data = store({
    coins = 500,
    tab = "Shop",
})

data.coins()        -- get
data.coins(450)     -- set
data:update("coins", function(coins)
    return coins + 50
end)
```

### responsive helpers

```lua
responsive({
    phone = {"94%", 360},
    tablet = {520, 340},
    desktop = {420, 310},
})

device().breakpoint -- "phone" | "tablet" | "desktop"
breakpoint()
isPhone()
isTablet()
isDesktop()
```

### useState

```lua
local count = UI.state(0)
count()             -- อ่านค่าปัจจุบัน
count(5)            -- อัพเดทค่า + แจ้ง subscribers
count.value         -- API เดิมยังใช้ได้
count:set(5)        -- API เดิมยังใช้ได้
local unsub = count:subscribe(function(newVal) ... end)
unsub()             -- หยุด subscribe
```

### Re-render pattern

```lua
local myState = UI.useState("hello")
local root    = UI.createRoot("App")

local function MyComponent(props)
    return UI.Frame({
        Children = {
            UI.TextLabel(myState.value, { ... }),
        }
    })
end

local function rerender()
    root:render(UI.createElement(MyComponent, {}))
end

myState:subscribe(function() rerender() end)
rerender()  -- first render
```

---

## Built-in Components

| Component | Roblox Instance | Notes |
|---|---|---|
| `UI.Screen(props)` | ScreenGui | Root container |
| `UI.Frame(props)` | Frame | Container, transparent bg default |
| `UI.Overflow(props)` | Frame หรือ ScrollingFrame | `Mode = "clip"` หรือ `"scroll"` |
| `UI.VStack(props)` | Frame + UIListLayout | Vertical layout, ใช้ `Gap`, `Align`, `Justify`, `Padding` |
| `UI.HStack(props)` | Frame + UIListLayout | Horizontal layout, ใช้ `Gap`, `Align`, `Justify`, `Padding` |
| `UI.Column(props)` | Frame + UIListLayout | Alias ของ `VStack` |
| `UI.Row(props)` | Frame + UIListLayout | Alias ของ `HStack` |
| `UI.Center(props)` | Frame + UIListLayout | Center children ในพื้นที่ |
| `UI.Card(props)` | Frame compound | Surface + corner + stroke + padding |
| `UI.CenterCard(props)` | Center + Card | Pattern ยอดนิยมสำหรับ popup/card กลางจอ |
| `UI.SafeArea(props)` | Frame + UIPadding | Padding ตาม notch/topbar/mobile inset |
| `UI.Scale(value?)` | UIScale | Scale UI ตาม device |
| `UI.AspectRatio(ratio?)` | UIAspectRatioConstraint | ล็อคอัตราส่วนรูป/การ์ด |
| `UI.SizeConstraint(props)` | UISizeConstraint | MinSize/MaxSize สำหรับ responsive |
| `UI.TextSizeConstraint(props)` | UITextSizeConstraint | MinTextSize/MaxTextSize |
| `UI.Title(text, props?)` | TextLabel preset | Title text พร้อม default font/size |
| `UI.MutedText(text, props?)` | TextLabel preset | ข้อความรอง สี muted |
| `UI.TextLabel(text, props?)` | TextLabel | Static text |
| `UI.TextFit(text, props?)` | TextLabel + UITextSizeConstraint | กัน text ล้นกรอบ |
| `UI.Button(text, props?)` | TextButton | ใช้ `OnClick` property |
| `UI.PrimaryButton(text, props?)` | TextButton compound | ปุ่ม primary พร้อม corner default |
| `UI.SecondaryButton(text, props?)` | TextButton compound | ปุ่ม secondary พร้อม corner default |
| `UI.DangerButton(text, props?)` | TextButton compound | ปุ่ม danger variant |
| `UI.ImageLabel(id, props?)` | ImageLabel | `id` = "rbxassetid://..." |
| `UI.ImageButton(id, props?)` | ImageButton | ใช้ `OnClick` property |
| `UI.TextBox(placeholder, props?)` | TextBox | ใช้ `OnChanged` property |
| `UI.ScrollingFrame(props)` | ScrollingFrame | ใช้ `CanvasSize` |
| `UI.AutoScroll(props)` | ScrollingFrame | ตั้ง `AutomaticCanvasSize` ให้เอง |
| `UI.VirtualList(props)` | ScrollingFrame compound | Render เฉพาะ item ที่เห็น |
| `UI.RouterView(router, screens)` | Function component | แสดง screen ปัจจุบัน |
| `UI.ModalLayer(modal, screens)` | Overlay compound | แสดง modal ปัจจุบัน |
| `UI.ToastLayer(toasts)` | Overlay compound | แสดง toast stack |
| `UI.ConfirmModal(props)` | Card compound | confirm dialog |
| `UI.DevTools(props?)` | Overlay panel | render/input/debug info |
| `UI.ProgressBar(value, props?)` | Frame compound | `value` = 0–1 |
| `UI.ListLayout(props?)` | UIListLayout | |
| `UI.Padding(props)` | UIPadding | ใช้ `All`, `Top`, `Bottom`, `Left`, `Right` |
| `UI.Corner(radius?)` | UICorner | `radius` = number (px) |
| `UI.Stroke(props?)` | UIStroke | `Thickness`, `Color` |

---

## Props Reference

### ขนาดและตำแหน่ง

```lua
Size     = {220, 54}          -- UDim2.fromOffset(220, 54)
Size     = {"100%", "50%"}    -- UDim2.fromScale(1, 0.5)
Position = {"50%", "50%"}     -- UDim2.fromScale(0.5, 0.5)
Position = {100, 200}          -- UDim2.fromOffset(100, 200)
AnchorPoint = {0.5, 0.5}      -- กึ่งกลาง
```

### สี

```lua
BackgroundColor = "#1a1a2e"   -- hex string
TextColor       = "#f0f0ff"
BackgroundColor = Color3.fromRGB(26, 26, 46)  -- หรือ Color3 โดยตรง
```

### Events

```lua
OnClick   = function() ... end   -- Button, ImageButton
OnChanged = function(text) end   -- TextBox
```

Remote binding แบบสั้น:

```lua
UI.PrimaryButton("Buy", UI.action("BuyItem", itemId, price))
```

### Performance APIs

```lua
UI.memo(Component, compare?)
UI.batch(function() ... end)
UI.Profile(true)
UI.VirtualList({
    Items = items,
    ItemHeight = 40,
    Scroll = scrollState,
    RenderItem = function(item, index) ... end,
})
```

### Children

```lua
-- วิธีที่ 1: ผ่าน Children prop
UI.Frame({ Children = { UI.TextLabel("Hi"), UI.Button("OK") } })

-- วิธีที่ 2: ใส่ children ตรงใน table ได้เลย
UI.Frame({
    Size = {240, 80},
    UI.TextLabel("Hi"),
    UI.PrimaryButton("OK", function()
        print("clicked")
    end),
})

-- วิธีที่ 3: ผ่าน argument ที่ 3 ของ createElement
UI.createElement("Frame", {}, { UI.TextLabel("Hi") })
```

### Syntax sugar

```lua
local count = UI.state(0)

count()                 -- get
count(count() + 1)      -- set

UI.PrimaryButton("Buy", buyItem) -- shorthand for OnClick
UI.PrimaryButton("Buy", { Size = {120, 40} }, buyItem)

UI.Row({
    Gap = 8,
    UI.SecondaryButton("Cancel", close),
    UI.PrimaryButton("Buy", buyItem),
})
```

### Theme และ style presets

```lua
UI.Theme({
    Primary = "#8050ff",
    Surface = "#1a1a2e",
    Text = "#f0f0ff",
})

BackgroundColor = UI.color("Surface")
TextColor = UI.color("Text")

UI.Button("Buy", UI.styles.PrimaryButton({
    Size = {120, 40},
    OnClick = buy,
}))
```

---

## ตัวอย่าง

| ไฟล์ | คำอธิบาย |
|---|---|
| `Examples/HelloUI.lua` | Hello World + ปุ่ม Play |
| `Examples/Counter.lua` | Counter reactive ด้วย useState |
| `Examples/LoadingScreen.lua` | Loading bar animate พร้อม unmount |
| `Examples/ShopUI.lua` | Shop UI เต็มรูปแบบ: ScrollingFrame, dynamic list |
| `Examples/SystemsApp.lua` | Commands, form validation, router, modal, toast, DevTools |

---

## Roadmap

### v1.3 (ปัจจุบัน)
- Virtual element core (Luau)
- Function components
- Roblox GUI renderer จริง
- Built-in components ครบชุด
- Reactive useState + subscribe → re-render
- Diff/patch — re-render เฉพาะส่วนที่เปลี่ยน
- Animation helpers (TweenService integration)
- Context API
- CSS-like StyleSheet
- PC/iPad/phone responsive helpers
- Overflow / AutoScroll / TextFit
- Remote action binding
- Input mode support
- Dev warnings / Debug mode
- memo/component cache
- batched state updates
- fine-grained state prop binding
- VirtualList
- render profiler timing
- command system
- form/input validation
- router/modal/toast
- theme tokens/variants
- DevTools overlay

### ถัดไป
- Rojo template สำหรับ project structure
- UI preview tool ใน plugin
- Luau strict mode types ครบ
