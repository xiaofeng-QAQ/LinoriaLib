local cloneref = cloneref or clonereference or function(Instance) return Instance end

local Players = cloneref(game:GetService("Players"))
local RunService = cloneref(game:GetService("RunService"))
local TweenService = cloneref(game:GetService("TweenService"))
local InputService = cloneref(game:GetService("UserInputService"))
local TextService = cloneref(game:GetService("TextService"))
local CoreGui = cloneref(game:GetService("CoreGui"))
local Teams = cloneref(game:GetService("Teams"))
local HttpService = cloneref(game:GetService("HttpService"))

local getgenv = getgenv or function() return shared end
local ProtectGui = protectgui or (syn and syn.protect_gui) or function() end
local GetHUI = gethui or function() return CoreGui end
local setclipboard = setclipboard or nil

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local Mouse = cloneref(LocalPlayer:GetMouse())

local IsMobile = false
local DevicePlatform = Enum.Platform.None

if RunService:IsStudio() then
    IsMobile = InputService.TouchEnabled and not InputService.MouseEnabled
else
    pcall(function() DevicePlatform = InputService:GetPlatform() end)
    IsMobile = (DevicePlatform == Enum.Platform.Android) or (DevicePlatform == Enum.Platform.IOS)
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ReworkedLinoria"
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
ScreenGui.DisplayOrder = 999
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true

local function SafeParent(Instance, Parent)
    local Ok = pcall(function()
        local Destination = typeof(Parent) == "function" and Parent() or Parent
        Instance.Parent = Destination or CoreGui
    end)

    if not (Ok and Instance.Parent) then
        Instance.Parent = LocalPlayer:WaitForChild("PlayerGui", math.huge)
    end
end

pcall(ProtectGui, ScreenGui)
SafeParent(ScreenGui, GetHUI)

local Toggles = {}
local Options = {}
local Labels = {}
local Buttons = {}
local Dialogues = {}

local RowHeight = IsMobile and 28 or 20
local ElementGap = 5
local KeyPickers = {}

local Library = {
    Registry = {},
    RegistryMap = {},
    HudRegistry = {},

    FontColor = Color3.fromRGB(255, 255, 255),
    MainColor = Color3.fromRGB(28, 28, 28),
    BackgroundColor = Color3.fromRGB(20, 20, 20),
    AccentColor = Color3.fromRGB(0, 85, 255),
    AccentColorDark = Color3.fromRGB(0, 51, 153),
    DisabledAccentColor = Color3.fromRGB(142, 142, 142),
    OutlineColor = Color3.fromRGB(50, 50, 50),
    DisabledOutlineColor = Color3.fromRGB(70, 70, 70),
    DisabledTextColor = Color3.fromRGB(142, 142, 142),
    RiskColor = Color3.fromRGB(255, 50, 50),
    Black = Color3.new(0, 0, 0),
    Font = Enum.Font.Code,

    OpenedFrames = {},
    OpenDropdowns = {},
    DependencyBoxes = {},
    DependencyGroupboxes = {},
    Signals = {},
    UnloadSignals = {},
    Unloaded = false,

    ActiveTab = nil,
    TotalTabs = 0,
    ScreenGui = ScreenGui,
    KeybindFrame = nil,
    KeybindContainer = nil,
    Window = { Outer = nil, Inner = nil, Tabs = {} },

    VideoLink = "",
    Toggled = false,
    ToggleKeybind = Enum.KeyCode.RightShift,

    IsMobile = IsMobile,
    DevicePlatform = DevicePlatform,
    CanDrag = true,
    CantDragForced = false,

    NotifySide = "Left",
    ShowCustomCursor = false,
    NotifyOnError = false,

    Scale = 1,
    DPIScale = 1,

    Toggles = Toggles,
    Options = Options,
    Labels = Labels,
    Buttons = Buttons,
    Dialogues = Dialogues,
    KeyPickers = KeyPickers,

    SaveManager = nil,
    ThemeManager = nil,
}

local function ResolveColor(ColorIdx)
    if typeof(ColorIdx) == "string" then
        return Library[ColorIdx]
    end

    return ColorIdx
end

local function GetPlayers(ExcludeLocalPlayer, ReturnInstances)
    local PlayerList = Players:GetPlayers()

    if ExcludeLocalPlayer then
        local Idx = table.find(PlayerList, LocalPlayer)

        if Idx then
            table.remove(PlayerList, Idx)
        end
    end

    table.sort(PlayerList, function(A, B)
        return A.Name:lower() < B.Name:lower()
    end)

    if ReturnInstances then
        return PlayerList
    end

    local Names = {}

    for _, Player in next, PlayerList do
        Names[#Names + 1] = Player.Name
    end

    return Names
end

local function GetTeams(ReturnInstances)
    local TeamList = Teams:GetTeams()

    table.sort(TeamList, function(A, B)
        return A.Name:lower() < B.Name:lower()
    end)

    if ReturnInstances then
        return TeamList
    end

    local Names = {}

    for _, Team in next, TeamList do
        Names[#Names + 1] = Team.Name
    end

    return Names
end

local function Trim(Text)
    return tostring(Text):match("^%s*(.-)%s*$")
end

local getassetfunc = getcustomasset or getsynasset

function Library:GetCustomAsset(Path)
    if typeof(Path) ~= "string" or Path == "" then
        return Path
    end

    if not (getassetfunc and typeof(isfile) == "function") then
        return Path
    end

    local Success, Exists = pcall(isfile, Path)

    if not Success or Exists ~= true then
        return Path
    end

    local AssetSuccess, Asset = pcall(getassetfunc, Path)

    if not AssetSuccess then
        return Path
    end

    return Asset
end

local LibraryMainOuterFrame = nil
local ScaleTargets = {}

function Library:AddScaleTarget(Target)
    local Scale = Target:FindFirstChildOfClass("UIScale")

    if not Scale then
        Scale = Instance.new("UIScale")
        Scale.Parent = Target
    end

    Scale.Scale = Library.Scale
    ScaleTargets[Target] = Scale

    return Scale
end

function Library:SetScale(Value)
    Library.Scale = math.clamp(Value or 1, 0.5, 2)

    for Instance, Scale in next, ScaleTargets do
        if Instance.Parent then
            Scale.Scale = Library.Scale
        else
            ScaleTargets[Instance] = nil
        end
    end
end

function Library:SetDPIScale(Value)
    self:SetScale(Value)
end

function Library:Create(Class, Properties)
    local Instance = Instance.new(Class)

    for Property, Value in next, Properties do
        if Property ~= "Parent" then
            Instance[Property] = Value
        end
    end

    Instance.Parent = Properties.Parent

    return Instance
end

function Library:CreateLabel(Properties, IsHud)
    local Label = Library:Create("TextLabel", Properties)

    if not Properties.Font then
        Label.Font = Library.Font
    end

    if not Properties.TextSize then
        Label.TextSize = 14
    end

    if not Properties.TextColor3 then
        Label.TextColor3 = Library.FontColor
        Library:AddToRegistry(Label, { TextColor3 = "FontColor" }, IsHud)
    end

    return Label
end

function Library:AddToRegistry(Instance, Properties, IsHud)
    local Existing = Library.RegistryMap[Instance]

    if Existing then
        for Property, ColorIdx in next, Properties do
            Existing.Properties[Property] = ColorIdx
            Instance[Property] = ResolveColor(ColorIdx)
        end

        return
    end

    local Table = {
        Instance = Instance,
        Properties = Properties,
    }

    Library.Registry[Instance] = Table
    Library.RegistryMap[Instance] = Table

    if IsHud then
        Library.HudRegistry[Instance] = Table
    end

    for Property, ColorIdx in next, Properties do
        Instance[Property] = ResolveColor(ColorIdx)
    end
end

function Library:RemoveFromRegistry(Instance)
    Library.Registry[Instance] = nil
    Library.RegistryMap[Instance] = nil
    Library.HudRegistry[Instance] = nil
end

function Library:UpdateColorsUsingRegistry()
    for Instance, Info in next, Library.Registry do
        if Instance.Parent then
            for Property, ColorIdx in next, Info.Properties do
                Instance[Property] = ResolveColor(ColorIdx)
            end
        else
            Library.Registry[Instance] = nil
            Library.RegistryMap[Instance] = nil
            Library.HudRegistry[Instance] = nil
        end
    end
end

function Library:GiveSignal(Signal)
    table.insert(Library.Signals, Signal)
    return Signal
end

function Library:OnUnload(Callback)
    table.insert(Library.UnloadSignals, Callback)
end

function Library:Unload()
    if Library.Unloaded then
        return
    end

    Library.Unloaded = true

    for _, Connection in next, Library.Signals do
        if typeof(Connection) == "RBXScriptConnection" then
            Connection:Disconnect()
        elseif typeof(Connection) == "Instance" then
            Connection:Destroy()
        end
    end

    for _, Callback in next, Library.UnloadSignals do
        task.spawn(Callback)
    end

    Library.Signals = {}
    Library.UnloadSignals = {}

    ScreenGui:Destroy()
end

function Library:SafeCallback(Callback, ...)
    if typeof(Callback) ~= "function" then
        return
    end

    local Success, Error = pcall(Callback, ...)

    if not Success then
        warn("[Linoria] Callback error: " .. tostring(Error))

        if Library.NotifyOnError and Library.Notify then
            Library:Notify(tostring(Error), 4)
        end
    end
end

function Library:AttemptSave()
    if Library.SaveManager then
        return Library.SaveManager:Save()
    end
end

function Library:MapValue(Value, MinA, MaxA, MinB, MaxB)
    return (Value - MinA) / (MaxA - MinA) * (MaxB - MinB) + MinB
end

function Library:GetTextBounds(Text, Font, Size, Resolution)
    local Bounds = TextService:GetTextSize(
        tostring(Text),
        Size,
        Font or Library.Font,
        Resolution or Vector2.new(1920, 1080)
    )

    return Bounds.X, Bounds.Y
end

function Library:GetDarkerColor(Color, Add)
    local H, S, V = Color:ToHSV()
    return Color3.fromHSV(H, S, math.clamp(V - (Add or 0.2), 0, 1))
end

function Library:GetViewportSize()
    local Camera = workspace.CurrentCamera

    if Camera then
        local Success, Size = pcall(function()
            return Camera.ViewportSize
        end)

        if Success and typeof(Size) == "Vector2" and Size.X > 0 and Size.Y > 0 then
            return Size
        end
    end

    return Vector2.new(1280, 720)
end

local function GetMousePosition(Input)
    if Input and Input.UserInputType == Enum.UserInputType.Touch then
        return Input.Position
    end

    return Vector2.new(Mouse.X, Mouse.Y)
end

function Library:MouseIsOverOpenedFrame(Input)
    local Position = GetMousePosition(Input)

    for Frame in next, Library.OpenedFrames do
        if Frame.Parent then
            local AbsPos = Frame.AbsolutePosition
            local AbsSize = Frame.AbsoluteSize

            if Position.X >= AbsPos.X and Position.X <= AbsPos.X + AbsSize.X
                and Position.Y >= AbsPos.Y and Position.Y <= AbsPos.Y + AbsSize.Y then
                return true
            end
        end
    end

    return false
end

function Library:MouseIsOverFrame(Frame, Input)
    local Position = GetMousePosition(Input)
    local AbsPos = Frame.AbsolutePosition
    local AbsSize = Frame.AbsoluteSize

    return Position.X >= AbsPos.X and Position.X <= AbsPos.X + AbsSize.X
        and Position.Y >= AbsPos.Y and Position.Y <= AbsPos.Y + AbsSize.Y
end

function Library:ConnectTap(Instance, Callback, Threshold)
    Threshold = Threshold or (IsMobile and 14 or 8)

    local StartPosition = nil
    local Pending = false

    Instance.InputBegan:Connect(function(Input)
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        if not Instance.Visible then
            return
        end

        StartPosition = Input.Position
        Pending = true
    end)

    Instance.InputChanged:Connect(function(Input)
        if not Pending or not StartPosition then
            return
        end

        if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        if (Input.Position - StartPosition).Magnitude > Threshold then
            Pending = false
        end
    end)

    Instance.InputEnded:Connect(function(Input)
        if not Pending or not StartPosition then
            return
        end

        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        local Distance = (Input.Position - StartPosition).Magnitude

        Pending = false
        StartPosition = nil

        if Distance <= Threshold then
            Callback(Input)
        end
    end)
end

local TooltipState = {
    Active = nil,
    X = 0,
    Y = 0,
}

local function PlaceTooltip()
    local Tooltip = TooltipState.Active

    if not Tooltip or not Tooltip.Frame.Parent then
        return
    end

    local Viewport = Library:GetViewportSize()
    local Width = Tooltip.Frame.AbsoluteSize.X
    local Height = Tooltip.Frame.AbsoluteSize.Y

    local X = math.clamp(TooltipState.X + 14, 0, math.max(Viewport.X - Width - 2, 0))
    local Y = math.clamp(TooltipState.Y + 12, 0, math.max(Viewport.Y - Height - 2, 0))

    Tooltip.Frame.Position = UDim2.fromOffset(X, Y)
end

Library:GiveSignal(InputService.InputChanged:Connect(function(Input)
    if TooltipState.Active and Input.UserInputType == Enum.UserInputType.MouseMovement then
        TooltipState.X = Input.Position.X
        TooltipState.Y = Input.Position.Y
        PlaceTooltip()
    end
end))

function Library:AddToolTip(InfoStr, DisabledInfoStr, HoverInstance)
    local TooltipFrame = Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor,
        BorderColor3 = Library.OutlineColor,
        BorderMode = Enum.BorderMode.Inset,
        Size = UDim2.fromOffset(0, 0),
        Visible = false,
        ZIndex = 2000,
        Parent = ScreenGui,
    })

    Library:AddScaleTarget(TooltipFrame)
    Library:AddToRegistry(TooltipFrame, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })

    local Label = Library:CreateLabel({
        Position = UDim2.fromOffset(4, 2),
        Size = UDim2.new(1, -8, 1, -4),
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = false,
        ZIndex = 2001,
        Parent = TooltipFrame,
    })

    local Tooltip = {
        Frame = TooltipFrame,
        Label = Label,
        Disabled = false,
        Hover = HoverInstance,
        Signals = {},
    }

    local function SetText(Text)
        local X, Y = Library:GetTextBounds(Text, Library.Font, 14)
        Label.Text = Text
        TooltipFrame.Size = UDim2.fromOffset(X + 10, Y + 6)
    end

    function Tooltip:Show(Text, X, Y)
        if not Text or Text == "" then
            return
        end

        SetText(Text)
        TooltipFrame.Visible = true
        TooltipState.Active = Tooltip
        TooltipState.X = X or Mouse.X
        TooltipState.Y = Y or Mouse.Y
        PlaceTooltip()
    end

    function Tooltip:Hide()
        TooltipFrame.Visible = false

        if TooltipState.Active == Tooltip then
            TooltipState.Active = nil
        end
    end

    function Tooltip:Destroy()
        for _, Connection in next, Tooltip.Signals do
            if typeof(Connection) == "RBXScriptConnection" then
                Connection:Disconnect()
            end
        end

        TooltipFrame:Destroy()
    end

    if HoverInstance then
        local TouchTimer = nil

        table.insert(Tooltip.Signals, HoverInstance.MouseEnter:Connect(function()
            if Library.IsMobile then
                return
            end

            local Text = Tooltip.Disabled and DisabledInfoStr or InfoStr
            Tooltip:Show(Text)
        end))

        table.insert(Tooltip.Signals, HoverInstance.MouseLeave:Connect(function()
            Tooltip:Hide()
        end))

        table.insert(Tooltip.Signals, HoverInstance.InputBegan:Connect(function(Input)
            if not Library.IsMobile or Input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end

            TouchTimer = task.delay(0.6, function()
                local Text = Tooltip.Disabled and DisabledInfoStr or InfoStr
                Tooltip:Show(Text, Input.Position.X, Input.Position.Y)
            end)
        end))

        table.insert(Tooltip.Signals, HoverInstance.InputEnded:Connect(function(Input)
            if not Library.IsMobile or Input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end

            if TouchTimer then
                task.cancel(TouchTimer)
                TouchTimer = nil
            end

            Tooltip:Hide()
        end))
    end

    return Tooltip
end

function Library:OnHighlight(HighlightInstance, Instance, Properties, PropertiesDefault, Condition)
    local function UndoHighlight()
        local Reg = Library.RegistryMap[Instance]

        for Property, ColorIdx in next, PropertiesDefault do
            Instance[Property] = ResolveColor(ColorIdx)

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx
            end
        end
    end

    local function DoHighlight()
        if Condition and not Condition() then
            UndoHighlight()
            return
        end

        local Reg = Library.RegistryMap[Instance]

        for Property, ColorIdx in next, Properties do
            Instance[Property] = ResolveColor(ColorIdx)

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx
            end
        end
    end

    HighlightInstance.MouseEnter:Connect(DoHighlight)
    HighlightInstance.MouseMoved:Connect(DoHighlight)
    HighlightInstance.MouseLeave:Connect(UndoHighlight)
end

local DragState = {
    Target = nil,
    StartPos = nil,
    StartInput = nil,
    StartPosition = nil,
}

local function ClampWindowPosition(Target)
    local Instance = Target.Instance
    local Viewport = Library:GetViewportSize()
    local Size = Instance.AbsoluteSize
    local Position = Instance.AbsolutePosition

    if Position.X < 0 then
        Instance.Position = UDim2.fromOffset(0, Position.Y)
    elseif Position.X + Size.X > Viewport.X then
        Instance.Position = UDim2.fromOffset(math.max(Viewport.X - Size.X, 0), Position.Y)
    end

    if Position.Y < 0 then
        Instance.Position = UDim2.fromOffset(Instance.AbsolutePosition.X, 0)
    elseif Position.Y + Size.Y > Viewport.Y then
        Instance.Position = UDim2.fromOffset(Instance.AbsolutePosition.X, math.max(Viewport.Y - Size.Y, 0))
    end
end

Library:GiveSignal(InputService.InputChanged:Connect(function(Input)
    local State = DragState

    if not State.Target then
        return
    end

    if Input ~= State.StartInput then
        return
    end

    if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then
        return
    end

    local Delta = Input.Position - State.StartPosition
    local StartPos = State.StartPos

    State.Target.Instance.Position = UDim2.new(
        StartPos.X.Scale,
        StartPos.X.Offset + Delta.X,
        StartPos.Y.Scale,
        StartPos.Y.Offset + Delta.Y
    )

    if State.Target.Clamp then
        ClampWindowPosition(State.Target)
    end
end))

Library:GiveSignal(InputService.InputEnded:Connect(function(Input)
    if DragState.Target and Input == DragState.StartInput then
        DragState.Target = nil
        DragState.StartInput = nil
    end
end))

function Library:MakeDraggable(Instance, Cutoff, IsMainWindow)
    Instance.Active = true

    local Target = {
        Instance = Instance,
        Cutoff = Cutoff or 0,
        Clamp = IsMainWindow == true,
    }

    Instance.InputBegan:Connect(function(Input)
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        if not Library.CanDrag or Library.CantDragForced then
            return
        end

        if not Instance.Visible then
            return
        end

        local RelativeY = Input.Position.Y - Instance.AbsolutePosition.Y

        if Target.Cutoff > 0 and RelativeY > Target.Cutoff * (Library.Scale or 1) then
            return
        end

        DragState.Target = Target
        DragState.StartPos = Instance.Position
        DragState.StartInput = Input
        DragState.StartPosition = Input.Position
    end)
end

function Library:MakeDraggableUsingParent(Instance, Parent, Cutoff, IsMainWindow)
    Instance.Active = true

    local Target = {
        Instance = Parent,
        Cutoff = Cutoff or 0,
        Clamp = false,
    }

    Instance.InputBegan:Connect(function(Input)
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        if not Library.CanDrag then
            return
        end

        if IsMainWindow == true and Library.CantDragForced then
            return
        end

        if not Parent.Visible then
            return
        end

        local RelativeY = Input.Position.Y - Parent.AbsolutePosition.Y

        if Target.Cutoff > 0 and RelativeY > Target.Cutoff * (Library.Scale or 1) then
            return
        end

        DragState.Target = Target
        DragState.StartPos = Parent.Position
        DragState.StartInput = Input
        DragState.StartPosition = Input.Position
    end)
end

function Library:MakeResizable(Instance, MinSize)
    MinSize = MinSize or Vector2.new(400, 250)

    local Handle = Library:Create("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -14, 1, -14),
        Size = UDim2.fromOffset(14, 14),
        ZIndex = 10,
        Parent = Instance,
    })

    local Resizing = false
    local StartInput = nil
    local StartSize = nil
    local StartPosition = nil

    Handle.InputBegan:Connect(function(Input)
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        Resizing = true
        StartInput = Input
        StartSize = Instance.Size
        StartPosition = Input.Position
    end)

    Handle.InputChanged:Connect(function(Input)
        if not Resizing or Input ~= StartInput then
            return
        end

        if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        local Delta = Input.Position - StartPosition
        local Scale = Library.Scale or 1

        Instance.Size = UDim2.new(
            0,
            math.max(MinSize.X, StartSize.X.Offset + Delta.X / Scale),
            0,
            math.max(MinSize.Y, StartSize.Y.Offset + Delta.Y / Scale)
        )
    end)

    Handle.InputEnded:Connect(function(Input)
        if Input ~= StartInput then
            return
        end

        Resizing = false
        StartInput = nil
    end)
end
local BaseAddons = {}
BaseAddons.__index = BaseAddons

function BaseAddons:AddColorPicker(Idx, Info)
    if not self.AddonHolder then
        return nil
    end

    return Library:CreateColorPicker(Idx, Info, self.AddonHolder)
end

function BaseAddons:AddKeyPicker(Idx, Info)
    if not self.AddonHolder then
        return nil
    end

    return Library:CreateKeyPicker(Idx, Info, self.AddonHolder, self)
end

function BaseAddons:AddToolTip(InfoStr, DisabledInfoStr)
    local Region = self.TooltipRegion or self.DisplayFrame or self.Frame
    return Library:AddToolTip(InfoStr, DisabledInfoStr, Region)
end

local function ConnectDrag(Area, Update, Threshold)
    Threshold = Threshold or 0

    local Dragging = false
    local ActiveInput = nil
    local StartPosition = nil
    local Moved = Threshold <= 0

    Area.InputBegan:Connect(function(Input)
        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        Dragging = true
        ActiveInput = Input
        StartPosition = Input.Position
        Moved = Threshold <= 0

        if Moved then
            Update(Input)
        end
    end)

    Area.InputChanged:Connect(function(Input)
        if not Dragging or Input ~= ActiveInput then
            return
        end

        if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        if not Moved then
            local Delta = Input.Position - StartPosition

            if math.abs(Delta.X) < Threshold and math.abs(Delta.Y) < Threshold then
                return
            end

            if math.abs(Delta.Y) > math.abs(Delta.X) * 2 then
                Dragging = false
                ActiveInput = nil
                return
            end

            Moved = true
        end

        Update(Input)
    end)

    Area.InputEnded:Connect(function(Input)
        if Input ~= ActiveInput then
            return
        end

        if not Moved and Threshold > 0 then
            Update(Input)
        end

        Dragging = false
        ActiveInput = nil
    end)
end

function Library:CreateColorPicker(Idx, Info, Holder)
    Info = Info or {}

    local ColorPicker = {
        Value = Info.Default or Color3.fromRGB(255, 255, 255),
        Transparency = Info.Transparency or 0,
        Type = "ColorPicker",
        Title = typeof(Info.Title) == "string" and Info.Title or "Color picker",
        Callback = Info.Callback or function() end,
        Visible = true,
    }

    if typeof(ColorPicker.Value) ~= "Color3" then
        ColorPicker.Value = Color3.fromRGB(255, 255, 255)
    end

    ColorPicker.Transparency = math.clamp(tonumber(ColorPicker.Transparency) or 0, 0, 1)

    local Outer = Library:Create("Frame", {
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderColor3 = Color3.new(0, 0, 0),
        Size = UDim2.fromOffset(30, 16),
        ZIndex = 6,
        Parent = Holder,
    })

    Library:AddToRegistry(Outer, { BorderColor3 = "Black" })

    local Inner = Library:Create("Frame", {
        BackgroundColor3 = ColorPicker.Value,
        BorderColor3 = Library.OutlineColor,
        BorderMode = Enum.BorderMode.Inset,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 7,
        Parent = Outer,
    })

    Library:AddToRegistry(Inner, { BorderColor3 = "OutlineColor" })

    local H, S, V = ColorPicker.Value:ToHSV()

    local Panel = nil
    local SatVibMap = nil
    local SatVibHandle = nil
    local HueBar = nil
    local HueHandle = nil
    local AlphaBar = nil
    local AlphaHandle = nil
    local HexBox = nil
    local Silent = false

    local function UpdateVisuals()
        ColorPicker.Value = Color3.fromHSV(H, S, V)
        Inner.BackgroundColor3 = ColorPicker.Value

        if not SatVibMap then
            return
        end

        SatVibMap.BackgroundColor3 = Color3.fromHSV(H, 1, 1)
        SatVibHandle.Position = UDim2.fromScale(S, 1 - V)
        HueHandle.Position = UDim2.new(H, 0, 0.5, 0)

        if AlphaHandle then
            AlphaHandle.Position = UDim2.new(ColorPicker.Transparency, 0, 0.5, 0)
        end

        if HexBox and not Silent then
            Silent = true
            HexBox.Text = "#" .. ColorPicker.Value:ToHex()
            Silent = false
        end
    end

    local function Apply()
        UpdateVisuals()
        Library:SafeCallback(ColorPicker.Callback, ColorPicker.Value)

        if ColorPicker.Changed then
            Library:SafeCallback(ColorPicker.Changed, ColorPicker.Value)
        end
    end

    local function UpdatePanelPosition()
        if not Panel then
            return
        end

        local Viewport = Library:GetViewportSize()
        local Width = Panel.AbsoluteSize.X
        local Height = Panel.AbsoluteSize.Y
        local X = Outer.AbsolutePosition.X
        local Y = Outer.AbsolutePosition.Y + Outer.AbsoluteSize.Y + 4

        X = math.clamp(X, 0, math.max(Viewport.X - Width - 2, 0))

        if Y + Height > Viewport.Y then
            Y = math.max(Outer.AbsolutePosition.Y - Height - 4, 0)
        end

        Panel.Position = UDim2.fromOffset(X, Y)
    end

    local function BuildPanel()
        if Panel then
            return
        end

        local PickerIsMobile = Library.IsMobile
        local PanelWidth = PickerIsMobile and 260 or 206
        local MapWidth = PanelWidth - 16
        local MapHeight = PickerIsMobile and 180 or 130
        local BarHeight = PickerIsMobile and 16 or 10
        local HandleSize = PickerIsMobile and 18 or 8
        local HueHandleWidth = PickerIsMobile and 10 or 4
        local HueHandleHeight = PickerIsMobile and 20 or 14
        local MapY = PickerIsMobile and 26 or 22
        local HueY = MapY + MapHeight + 6
        local AlphaY = HueY + BarHeight + 4
        local HexHeight = PickerIsMobile and 26 or 18
        local HexY = HueY + BarHeight + 6

        if Info.Transparency then
            HexY = AlphaY + BarHeight + 6
        end

        local Height = HexY + HexHeight + 8

        Panel = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.fromOffset(PanelWidth, Height),
            Visible = false,
            ZIndex = 500,
            Parent = ScreenGui,
        })

        Library:AddScaleTarget(Panel)
        Library:AddToRegistry(Panel, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })

        ColorPicker.Panel = Panel

        Library:CreateLabel({
            Position = UDim2.fromOffset(8, 4),
            Size = UDim2.new(1, -16, 0, 14),
            TextSize = PickerIsMobile and 16 or 14,
            Text = ColorPicker.Title,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 501,
            Parent = Panel,
        })

        SatVibMap = Library:Create("Frame", {
            BackgroundColor3 = Color3.fromHSV(H, 1, 1),
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(8, MapY),
            Size = UDim2.fromOffset(MapWidth, MapHeight),
            ClipsDescendants = true,
            ZIndex = 501,
            Parent = Panel,
        })

        local WhiteMap = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 502,
            Parent = SatVibMap,
        })

        Library:Create("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Parent = WhiteMap,
        })

        local BlackMap = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 503,
            Parent = SatVibMap,
        })

        Library:Create("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(1, 0),
            }),
            Parent = BlackMap,
        })

        SatVibHandle = Library:Create("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(HandleSize, HandleSize),
            ZIndex = 505,
            Parent = SatVibMap,
        })

        Library:Create("UIStroke", {
            Color = Color3.new(1, 1, 1),
            Thickness = 1,
            Parent = SatVibHandle,
        })

        Library:Create("UICorner", {
            CornerRadius = UDim.new(1, 0),
            Parent = SatVibHandle,
        })

        HueBar = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            Position = UDim2.fromOffset(8, HueY),
            Size = UDim2.fromOffset(MapWidth, BarHeight),
            ZIndex = 501,
            Parent = Panel,
        })

        Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
                ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 255, 0)),
                ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(0, 255, 0)),
                ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(0, 255, 255)),
                ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(0, 0, 255)),
                ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(255, 0, 255)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
            }),
            Parent = HueBar,
        })

        HueHandle = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(HueHandleWidth, HueHandleHeight),
            ZIndex = 503,
            Parent = HueBar,
        })

        if Info.Transparency then
            AlphaBar = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(0, 0, 0),
                Position = UDim2.fromOffset(8, AlphaY),
                Size = UDim2.fromOffset(MapWidth, BarHeight),
                ZIndex = 501,
                Parent = Panel,
            })

            local AlphaGradient = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 1, 0),
                ZIndex = 502,
                Parent = AlphaBar,
            })

            Library:Create("UIGradient", {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(1, 1),
                }),
                Parent = AlphaGradient,
            })

            AlphaHandle = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(1, 1, 1),
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(HueHandleWidth, HueHandleHeight),
                ZIndex = 503,
                Parent = AlphaBar,
            })
        end

        HexBox = Library:Create("TextBox", {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Position = UDim2.fromOffset(8, HexY),
            Size = UDim2.fromOffset(MapWidth, HexHeight),
            Font = Library.Font,
            TextSize = PickerIsMobile and 16 or 14,
            TextColor3 = Library.FontColor,
            PlaceholderText = "#FFFFFF",
            PlaceholderColor3 = Color3.fromRGB(190, 190, 190),
            Text = "#" .. ColorPicker.Value:ToHex(),
            TextXAlignment = Enum.TextXAlignment.Left,
            ClearTextOnFocus = false,
            ZIndex = 501,
            Parent = Panel,
        })

        Library:AddToRegistry(HexBox, { BackgroundColor3 = "MainColor", BorderColor3 = "OutlineColor" })

        Library:Create("UIPadding", {
            PaddingLeft = UDim.new(0, 4),
            Parent = HexBox,
        })

        HexBox.FocusLost:Connect(function()
            if Silent then
                return
            end

            local Success, Color = pcall(Color3.fromHex, HexBox.Text)

            if Success and typeof(Color) == "Color3" then
                H, S, V = Color:ToHSV()
                Apply()
            else
                HexBox.Text = "#" .. ColorPicker.Value:ToHex()
            end
        end)

        ConnectDrag(SatVibMap, function(Input)
            local AbsPos = SatVibMap.AbsolutePosition
            local AbsSize = SatVibMap.AbsoluteSize

            S = math.clamp((Input.Position.X - AbsPos.X) / AbsSize.X, 0, 1)
            V = math.clamp(1 - (Input.Position.Y - AbsPos.Y) / AbsSize.Y, 0, 1)

            Apply()
        end)

        ConnectDrag(HueBar, function(Input)
            local AbsPos = HueBar.AbsolutePosition
            local AbsSize = HueBar.AbsoluteSize

            H = math.clamp((Input.Position.X - AbsPos.X) / AbsSize.X, 0, 1)

            Apply()
        end)

        if AlphaBar then
            ConnectDrag(AlphaBar, function(Input)
                local AbsPos = AlphaBar.AbsolutePosition
                local AbsSize = AlphaBar.AbsoluteSize

                ColorPicker.Transparency = math.clamp((Input.Position.X - AbsPos.X) / AbsSize.X, 0, 1)

                Apply()
            end)
        end

        UpdateVisuals()
    end

    local function ClosePanel()
        if not Panel then
            return
        end

        Panel.Visible = false
        Library.OpenedFrames[Panel] = nil
    end

    local function OpenPanel()
        BuildPanel()
        UpdatePanelPosition()
        Panel.Visible = true
        Library.OpenedFrames[Panel] = true
    end

    Library:ConnectTap(Outer, function()
        if Panel and Panel.Visible then
            ClosePanel()
        else
            OpenPanel()
        end
    end)

    Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
        if not Panel or not Panel.Visible then
            return
        end

        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        local Position = Input.Position
        local InPanel = Position.X >= Panel.AbsolutePosition.X and Position.X <= Panel.AbsolutePosition.X + Panel.AbsoluteSize.X
            and Position.Y >= Panel.AbsolutePosition.Y and Position.Y <= Panel.AbsolutePosition.Y + Panel.AbsoluteSize.Y

        local InOuter = Position.X >= Outer.AbsolutePosition.X and Position.X <= Outer.AbsolutePosition.X + Outer.AbsoluteSize.X
            and Position.Y >= Outer.AbsolutePosition.Y and Position.Y <= Outer.AbsolutePosition.Y + Outer.AbsoluteSize.Y

        if not InPanel and not InOuter then
            ClosePanel()
        end
    end))

    Outer:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
        if Panel and Panel.Visible then
            UpdatePanelPosition()
        end
    end)

    function ColorPicker:SetValue(Value, Transparency)
        local Color

        if typeof(Value) == "table" then
            Color = Color3.fromHSV(Value[1] or 0, Value[2] or 0, Value[3] or 0)
        elseif typeof(Value) == "Color3" then
            Color = Value
        else
            return
        end

        ColorPicker.Transparency = math.clamp(tonumber(Transparency) or ColorPicker.Transparency, 0, 1)
        H, S, V = Color:ToHSV()

        Apply()
    end

    function ColorPicker:SetValueRGB(Color, Transparency)
        ColorPicker:SetValue(Color, Transparency)
    end

    function ColorPicker:OnChanged(Callback)
        ColorPicker.Changed = Callback
        Library:SafeCallback(Callback, ColorPicker.Value)
    end

    function ColorPicker:SetVisible(Visible)
        ColorPicker.Visible = Visible == true
        Outer.Visible = ColorPicker.Visible
    end

    function ColorPicker:SetDisabled(Disabled)
        ColorPicker.Disabled = Disabled == true
        Outer.BackgroundTransparency = ColorPicker.Disabled and 0.5 or 0
    end

    function ColorPicker:Display()
        UpdateVisuals()
    end

    ColorPicker.Outer = Outer

    UpdateVisuals()

    Options[Idx] = ColorPicker

    return ColorPicker
end

function Library:CreateKeyPicker(Idx, Info, Holder, Owner)
    Info = Info or {}

    assert(Info.Default, string.format("AddKeyPicker (IDX: %s): Missing default value.", tostring(Idx)))

    local KeyPicker = {
        Value = Info.Default,
        Toggled = false,
        Mode = Info.Mode or "Toggle",
        Type = "KeyPicker",
        Callback = Info.Callback or function() end,
        ChangedCallback = Info.ChangedCallback or function() end,
        SyncToggleState = Info.SyncToggleState == true,
        NoUI = Info.NoUI == true,
        Text = Info.Text or "",
        Owner = Owner,
        Modes = { "Always", "Toggle", "Hold", "Press" },
    }

    if Owner and Owner.Type == "Toggle" then
        Owner.KeyPickers = Owner.KeyPickers or {}
        table.insert(Owner.KeyPickers, KeyPicker)
    end

    local Outer = Library:Create("Frame", {
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderColor3 = Color3.new(0, 0, 0),
        Size = UDim2.fromOffset(46, 16),
        ZIndex = 6,
        Parent = Holder,
    })

    Library:AddToRegistry(Outer, { BorderColor3 = "Black" })

    local Inner = Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor,
        BorderColor3 = Library.OutlineColor,
        BorderMode = Enum.BorderMode.Inset,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 7,
        Parent = Outer,
    })

    Library:AddToRegistry(Inner, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })

    local Label = Library:CreateLabel({
        Size = UDim2.new(1, 0, 1, 0),
        TextSize = 13,
        Text = tostring(KeyPicker.Value),
        ZIndex = 8,
        Parent = Inner,
    })

    local Menu = nil
    local MenuList = nil
    local Listening = false
    local ListenConnection = nil

    local function UpdateDisplay()
        Label.Text = Listening and "..." or tostring(KeyPicker.Value or "None")
    end

    local function StopListening()
        Listening = false

        if ListenConnection then
            ListenConnection:Disconnect()
            ListenConnection = nil
        end

        UpdateDisplay()

        if Library.RefreshKeybinds then
            Library:RefreshKeybinds()
        end
    end

    local function StartListening()
        if Listening then
            return
        end

        Listening = true
        UpdateDisplay()

        task.delay(8, function()
            if Listening then
                StopListening()
            end
        end)

        ListenConnection = InputService.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.Keyboard then
                KeyPicker.Value = Input.KeyCode.Name
            elseif Input.UserInputType == Enum.UserInputType.MouseButton1 then
                KeyPicker.Value = "MB1"
            elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
                KeyPicker.Value = "MB2"
            elseif Input.UserInputType == Enum.UserInputType.MouseButton3 then
                KeyPicker.Value = "MB3"
            else
                return
            end

            Library:SafeCallback(KeyPicker.ChangedCallback, KeyPicker.Value)
            StopListening()
        end)
    end

    local function CloseMenu()
        if Menu then
            Menu.Visible = false
            Library.OpenedFrames[Menu] = nil
        end
    end

    local function UpdateMenuPosition()
        if not Menu then
            return
        end

        local Viewport = Library:GetViewportSize()
        local Width = Menu.AbsoluteSize.X
        local Height = Menu.AbsoluteSize.Y
        local X = Outer.AbsolutePosition.X
        local Y = Outer.AbsolutePosition.Y + Outer.AbsoluteSize.Y + 4

        X = math.clamp(X, 0, math.max(Viewport.X - Width - 2, 0))

        if Y + Height > Viewport.Y then
            Y = math.max(Outer.AbsolutePosition.Y - Height - 4, 0)
        end

        Menu.Position = UDim2.fromOffset(X, Y)
    end

    local function SetMode(Mode)
        KeyPicker.Mode = Mode
        UpdateDisplay()

        if Library.RefreshKeybinds then
            Library:RefreshKeybinds()
        end
    end

    local function BuildMenu()
        if Menu then
            return
        end

        Menu = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            Size = UDim2.fromOffset(118, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Visible = false,
            ZIndex = 600,
            Parent = ScreenGui,
        })

        Library:AddScaleTarget(Menu)

        MenuList = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Position = UDim2.fromOffset(1, 1),
            Size = UDim2.new(1, -2, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 601,
            Parent = Menu,
        })

        Library:AddToRegistry(MenuList, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 1),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = MenuList,
        })

        Library:Create("UIPadding", {
            PaddingTop = UDim.new(0, 2),
            PaddingBottom = UDim.new(0, 2),
            Parent = MenuList,
        })

        local function AddItem(Text, Callback, LayoutOrder)
            local Item = Library:Create("TextButton", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, -4, 0, 18),
                Position = UDim2.fromOffset(2, 0),
                Font = Library.Font,
                TextSize = 14,
                Text = Text,
                TextColor3 = Library.FontColor,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = LayoutOrder,
                ZIndex = 602,
                Parent = MenuList,
            })

            Library:AddToRegistry(Item, { TextColor3 = "FontColor" })

            Library:OnHighlight(Item, Item, { TextColor3 = "AccentColor" }, { TextColor3 = "FontColor" })

            Item.MouseButton1Click:Connect(function()
                CloseMenu()
                Callback()
            end)
        end

        AddItem("Change key", function()
            StartListening()
        end, 1)

        for Index, Mode in next, KeyPicker.Modes do
            AddItem(Mode, function()
                SetMode(Mode)
            end, 1 + Index)
        end

        AddItem("Clear", function()
            KeyPicker.Value = "None"
            UpdateDisplay()

            if Library.RefreshKeybinds then
                Library:RefreshKeybinds()
            end
        end, 10)
    end

    Library:ConnectTap(Outer, function()
        BuildMenu()
        UpdateMenuPosition()
        Menu.Visible = not Menu.Visible

        if Menu.Visible then
            Library.OpenedFrames[Menu] = true
        else
            Library.OpenedFrames[Menu] = nil
        end
    end)

    Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
        if not Menu or not Menu.Visible then
            return
        end

        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        local Position = Input.Position
        local InMenu = Position.X >= Menu.AbsolutePosition.X and Position.X <= Menu.AbsolutePosition.X + Menu.AbsoluteSize.X
            and Position.Y >= Menu.AbsolutePosition.Y and Position.Y <= Menu.AbsolutePosition.Y + Menu.AbsoluteSize.Y

        local InOuter = Position.X >= Outer.AbsolutePosition.X and Position.X <= Outer.AbsolutePosition.X + Outer.AbsoluteSize.X
            and Position.Y >= Outer.AbsolutePosition.Y and Position.Y <= Outer.AbsolutePosition.Y + Outer.AbsoluteSize.Y

        if not InMenu and not InOuter then
            CloseMenu()
        end
    end))

    function KeyPicker:SetValue(Data)
        if typeof(Data) ~= "table" then
            return
        end

        if Data[1] ~= nil then
            KeyPicker.Value = Data[1]
        end

        if Data[2] ~= nil then
            KeyPicker.Mode = Data[2]
        end

        UpdateDisplay()

        if Library.RefreshKeybinds then
            Library:RefreshKeybinds()
        end
    end

    function KeyPicker:GetState()
        if KeyPicker.Value == nil or KeyPicker.Value == "None" then
            return false
        end

        if KeyPicker.Mode == "Always" or KeyPicker.Mode == "Hold" then
            return Library:IsKeyDown(KeyPicker.Value)
        end

        return KeyPicker.Toggled
    end

    function KeyPicker:SetMode(Mode)
        SetMode(Mode)
    end

    function KeyPicker:Update()
        UpdateDisplay()
    end

    function KeyPicker:SetModePickerVisibility(Visible)
        if Visible then
            BuildMenu()
            Menu.Visible = true
            Library.OpenedFrames[Menu] = true
        else
            CloseMenu()
        end
    end

    UpdateDisplay()

    table.insert(KeyPickers, KeyPicker)
    Options[Idx] = KeyPicker

    if Library.RefreshKeybinds then
        Library:RefreshKeybinds()
    end

    return KeyPicker
end

function Library:IsKeyDown(Key)
    if not Key or Key == "None" then
        return false
    end

    if Key == "MB1" then
        return InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
    elseif Key == "MB2" then
        return InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    elseif Key == "MB3" then
        return InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton3)
    end

    local KeyCode = Enum.KeyCode[Key]

    if not KeyCode then
        return false
    end

    return InputService:IsKeyDown(KeyCode)
end

local function ProcessKeyInput(Input, Pressed)
    if InputService:GetFocusedTextBox() then
        return
    end

    local Name

    if Input.UserInputType == Enum.UserInputType.Keyboard then
        Name = Input.KeyCode.Name
    elseif Input.UserInputType == Enum.UserInputType.MouseButton1 then
        Name = "MB1"
    elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
        Name = "MB2"
    elseif Input.UserInputType == Enum.UserInputType.MouseButton3 then
        Name = "MB3"
    else
        return
    end

    for _, KeyPicker in next, KeyPickers do
        if KeyPicker.Value == Name then
            local Mode = KeyPicker.Mode

            if Pressed then
                if Mode == "Toggle" then
                    KeyPicker.Toggled = not KeyPicker.Toggled

                    if KeyPicker.SyncToggleState and KeyPicker.Owner and KeyPicker.Owner.Type == "Toggle" then
                        KeyPicker.Owner:SetValue(KeyPicker.Toggled)
                    end

                    Library:SafeCallback(KeyPicker.Callback, KeyPicker.Toggled)
                elseif Mode == "Hold" then
                    KeyPicker.Toggled = true

                    if KeyPicker.SyncToggleState and KeyPicker.Owner and KeyPicker.Owner.Type == "Toggle" then
                        KeyPicker.Owner:SetValue(true)
                    end

                    Library:SafeCallback(KeyPicker.Callback, true)
                elseif Mode == "Always" then
                    Library:SafeCallback(KeyPicker.Callback, true)
                elseif Mode == "Press" then
                    Library:SafeCallback(KeyPicker.Callback, true)
                end
            else
                if Mode == "Hold" then
                    KeyPicker.Toggled = false

                    if KeyPicker.SyncToggleState and KeyPicker.Owner and KeyPicker.Owner.Type == "Toggle" then
                        KeyPicker.Owner:SetValue(false)
                    end

                    Library:SafeCallback(KeyPicker.Callback, false)
                elseif Mode == "Always" then
                    Library:SafeCallback(KeyPicker.Callback, false)
                end
            end
        end
    end
end

Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
    ProcessKeyInput(Input, true)
end))

Library:GiveSignal(InputService.InputEnded:Connect(function(Input)
    ProcessKeyInput(Input, false)
end))
local BaseGroupboxFuncs = {}
BaseGroupboxFuncs.__index = BaseGroupboxFuncs

local function CreateElementFrame(Parent, Size, ZIndex)
    local Outer = Library:Create("Frame", {
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderColor3 = Color3.new(0, 0, 0),
        Size = Size,
        ZIndex = ZIndex or 5,
        Parent = Parent,
    })

    Library:AddToRegistry(Outer, { BorderColor3 = "Black" })

    return Outer
end

local function ResizeOwner(Owner)
    if Owner and Owner.Resize then
        Owner:Resize()
    end
end

local function MakeAddonHolder(Parent)
    local Holder = Library:Create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 8,
        Parent = Parent,
    })

    Library:Create("UIListLayout", {
        Padding = UDim.new(0, 4),
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = Holder,
    })

    return Holder
end

function BaseGroupboxFuncs:AddBlank(Size, Visible)
    return Library:Create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, Size or 5),
        Visible = Visible ~= false,
        ZIndex = 1,
        Parent = self.Container,
    })
end

function BaseGroupboxFuncs:AddLabel(...)
    local First, Second, Third = ...
    local Data = {}

    if typeof(Second) == "table" then
        Data.Text = Second.Text or ""
        Data.DoesWrap = Second.DoesWrap == true
        Data.Idx = First
    else
        Data.Text = First or ""
        Data.DoesWrap = Second == true
        Data.Idx = Third
    end

    Data.OriginalText = Data.Text

    local Label = {
        Type = "Label",
        Text = Data.Text,
        OriginalText = Data.Text,
    }

    local TextLabel = Library:CreateLabel({
        Size = Data.DoesWrap and UDim2.new(1, -4, 0, 0) or UDim2.new(1, -4, 0, 15),
        AutomaticSize = Data.DoesWrap and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
        TextSize = 14,
        Text = Data.Text,
        TextWrapped = Data.DoesWrap,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 5,
        Parent = self.Container,
        RichText = true,
    })

    Label.TextLabel = TextLabel
    Label.Container = self.Container
    Label.AddonHolder = MakeAddonHolder(TextLabel)
    Label.TooltipRegion = TextLabel

    setmetatable(Label, BaseAddons)

    function Label:SetText(Text)
        Label.Text = Text
        TextLabel.Text = Text
        ResizeOwner(self)
    end

    if Data.Idx then
        Labels[Data.Idx] = Label
    else
        table.insert(Labels, Label)
    end

    ResizeOwner(self)

    return Label
end

function BaseGroupboxFuncs:AddButton(...)
    local First, Second = ...
    local Data = typeof(First) == "table" and First or { Text = First, Func = Second }

    local Button = {
        Type = "Button",
        Text = Data.Text or "Button",
        OriginalText = Data.Text or "Button",
        Callback = Data.Func or function() end,
        Visible = true,
        Disabled = false,
    }

    local Outer = CreateElementFrame(self.Container, UDim2.new(1, -4, 0, RowHeight), 5)

    local Inner = Library:Create("TextButton", {
        BackgroundColor3 = Library.MainColor,
        BorderColor3 = Library.OutlineColor,
        BorderMode = Enum.BorderMode.Inset,
        Size = UDim2.new(1, 0, 1, 0),
        Font = Library.Font,
        TextSize = 14,
        Text = Button.Text,
        TextColor3 = Library.FontColor,
        AutoButtonColor = false,
        ZIndex = 6,
        Parent = Outer,
    })

    Library:AddToRegistry(Inner, {
        BackgroundColor3 = "MainColor",
        BorderColor3 = "OutlineColor",
        TextColor3 = "FontColor",
    })

    Button.Frame = Outer
    Button.DisplayFrame = Inner
    Button.TooltipRegion = Inner

    Library:ConnectTap(Inner, function()
        if Button.Disabled then
            return
        end

        Library:SafeCallback(Button.Callback)
    end)

    Library:OnHighlight(Inner, Inner, { TextColor3 = "AccentColor" }, { TextColor3 = "FontColor" }, function()
        return not Button.Disabled
    end)

    function Button:SetText(Text)
        Button.Text = Text
        Inner.Text = Text
    end

    function Button:SetVisible(Visible)
        Button.Visible = Visible == true
        Outer.Visible = Button.Visible
        ResizeOwner(self)
    end

    function Button:SetDisabled(Disabled)
        Button.Disabled = Disabled == true
        Inner.TextColor3 = Button.Disabled and Library.DisabledTextColor or Library.FontColor
    end

    function Button:AddToolTip(InfoStr, DisabledInfoStr)
        return Library:AddToolTip(InfoStr, DisabledInfoStr, Inner)
    end

    table.insert(Buttons, Button)

    ResizeOwner(self)

    return Button
end

function BaseGroupboxFuncs:AddDivider()
    local Divider = Library:Create("Frame", {
        BackgroundColor3 = Library.OutlineColor,
        BorderSizePixel = 0,
        Size = UDim2.new(1, -4, 0, 1),
        ZIndex = 5,
        Parent = self.Container,
    })

    Library:AddToRegistry(Divider, { BackgroundColor3 = "OutlineColor" })

    ResizeOwner(self)

    return Divider
end

function BaseGroupboxFuncs:AddInput(Idx, Info)
    assert(Info and Info.Text, string.format("AddInput (IDX: %s): Missing `Text` string.", tostring(Idx)))

    Info.ClearTextOnFocus = Info.ClearTextOnFocus ~= false
    Info.Numeric = Info.Numeric == true
    Info.AllowEmpty = Info.AllowEmpty ~= false
    Info.EmptyReset = Info.EmptyReset or "---"

    local Textbox = {
        Value = Info.Default or "",
        Type = "Input",
        Text = Info.Text,
        OriginalText = Info.Text,
        Visible = Info.Visible ~= false,
        Disabled = Info.Disabled == true,
        Numeric = Info.Numeric,
        Finished = Info.Finished == true,
        AllowEmpty = Info.AllowEmpty,
        EmptyReset = Info.EmptyReset,
        Callback = Info.Callback or function() end,
    }

    local Container = Library:Create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -4, 0, 14 + RowHeight),
        Visible = Textbox.Visible,
        ZIndex = 5,
        Parent = self.Container,
    })

    local Label = Library:CreateLabel({
        Size = UDim2.new(1, 0, 0, 14),
        TextSize = 14,
        Text = Info.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Bottom,
        ZIndex = 5,
        Parent = Container,
        RichText = true,
    })

    local BoxOuter = CreateElementFrame(Container, UDim2.new(1, 0, 0, RowHeight), 5)
    BoxOuter.Position = UDim2.fromOffset(0, 14)

    local Box = Library:Create("TextBox", {
        BackgroundColor3 = Library.MainColor,
        BorderColor3 = Library.OutlineColor,
        BorderMode = Enum.BorderMode.Inset,
        Size = UDim2.new(1, 0, 1, 0),
        Font = Library.Font,
        TextSize = 14,
        TextColor3 = Library.FontColor,
        PlaceholderText = Info.Placeholder or "",
        PlaceholderColor3 = Color3.fromRGB(190, 190, 190),
        Text = "",
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        ZIndex = 6,
        Parent = BoxOuter,
    })

    Library:Create("UIPadding", {
        PaddingLeft = UDim.new(0, 5),
        Parent = Box,
    })

    Library:AddToRegistry(Box, {
        BackgroundColor3 = "MainColor",
        BorderColor3 = "OutlineColor",
        TextColor3 = "FontColor",
    })

    Textbox.Frame = Container
    Textbox.DisplayFrame = Box
    Textbox.TooltipRegion = BoxOuter

    local function SetBoxText(Text)
        Box.Text = tostring(Text or "")
    end

    local function Commit(Value)
        Textbox.Value = tostring(Value or "")

        if not Textbox.Disabled then
            Library:SafeCallback(Textbox.Callback, Textbox.Value)
        end
    end

    SetBoxText(Textbox.Value ~= "" and Textbox.Value or Textbox.EmptyReset)

    Box.Focused:Connect(function()
        if Textbox.Disabled then
            return
        end

        if Info.ClearTextOnFocus and Box.Text == Textbox.EmptyReset then
            Box.Text = ""
        end
    end)

    Box:GetPropertyChangedSignal("Text"):Connect(function()
        if Textbox.Disabled then
            return
        end

        local Text = Box.Text

        if Textbox.Numeric then
            local Filtered = Text:gsub("[^%d%.%-]", "")

            if Filtered ~= Text then
                Box.Text = Filtered
                return
            end
        end

        if Info.MaxLength and #Text > Info.MaxLength then
            Box.Text = Text:sub(1, Info.MaxLength)
        end
    end)

    Box.FocusLost:Connect(function()
        if Textbox.Disabled then
            return
        end

        local Text = Trim(Box.Text)

        if Text == "" or Text == Textbox.EmptyReset then
            if Textbox.AllowEmpty then
                Box.Text = Textbox.EmptyReset
                Commit("")
            else
                Box.Text = Textbox.EmptyReset
                Commit(Textbox.EmptyReset)
            end
        else
            Commit(Text)
        end

        if Textbox.Finished then
            Library:SafeCallback(Textbox.Callback, Textbox.Value)
        end
    end)

    function Textbox:SetValue(Text)
        Textbox.Value = tostring(Text or "")
        SetBoxText(Textbox.Value ~= "" and Textbox.Value or Textbox.EmptyReset)
    end

    function Textbox:SetVisible(Visible)
        Textbox.Visible = Visible == true
        Container.Visible = Textbox.Visible
        ResizeOwner(self)
    end

    function Textbox:SetDisabled(Disabled)
        Textbox.Disabled = Disabled == true
        Box.TextEditable = not Textbox.Disabled
        Box.TextColor3 = Textbox.Disabled and Library.DisabledTextColor or Library.FontColor
    end

    function Textbox:SetText(Text)
        Label.Text = Text
    end

    Options[Idx] = Textbox

    ResizeOwner(self)

    return Textbox
end

function BaseGroupboxFuncs:AddToggle(Idx, Info)
    assert(Info and Info.Text, string.format("AddToggle (IDX: %s): Missing `Text` string.", tostring(Idx)))

    local Toggle = {
        Value = Info.Default == true,
        Type = "Toggle",
        Visible = Info.Visible ~= false,
        Disabled = Info.Disabled == true,
        Risky = Info.Risky == true,
        Text = Info.Text,
        OriginalText = Info.Text,
        Callback = Info.Callback or function() end,
        KeyPickers = {},
    }

    local Container = Library:Create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -4, 0, RowHeight),
        Visible = Toggle.Visible,
        ZIndex = 5,
        Parent = self.Container,
    })

    local Box = CreateElementFrame(Container, UDim2.fromOffset(16, 16), 5)
    Box.Position = UDim2.new(0, 0, 0.5, -8)

    local BoxInner = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor,
        BorderColor3 = Library.OutlineColor,
        BorderMode = Enum.BorderMode.Inset,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 6,
        Parent = Box,
    })

    Library:AddToRegistry(BoxInner, { BackgroundColor3 = "MainColor", BorderColor3 = "OutlineColor" })

    local Check = Library:Create("Frame", {
        BackgroundColor3 = Library.AccentColor,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(3, 3),
        Size = UDim2.new(1, -6, 1, -6),
        Visible = Toggle.Value,
        ZIndex = 7,
        Parent = BoxInner,
    })

    Library:AddToRegistry(Check, { BackgroundColor3 = "AccentColor" })

    local Label = Library:CreateLabel({
        Size = UDim2.new(1, -26, 1, 0),
        Position = UDim2.fromOffset(24, 0),
        TextSize = 14,
        Text = Info.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 6,
        Parent = Container,
        RichText = true,
    })

    local AddonHolder = MakeAddonHolder(Container)

    Toggle.Frame = Container
    Toggle.DisplayFrame = Box
    Toggle.TooltipRegion = Container
    Toggle.AddonHolder = AddonHolder

    setmetatable(Toggle, BaseAddons)

    Library:ConnectTap(Container, function(Input)
        if Toggle.Disabled then
            return
        end

        for _, Addon in next, AddonHolder:GetChildren() do
            if Addon:IsA("GuiObject") and Addon.Visible then
                local AbsPos = Addon.AbsolutePosition
                local AbsSize = Addon.AbsoluteSize

                if Input.Position.X >= AbsPos.X and Input.Position.X <= AbsPos.X + AbsSize.X
                    and Input.Position.Y >= AbsPos.Y and Input.Position.Y <= AbsPos.Y + AbsSize.Y then
                    return
                end
            end
        end

        Toggle:SetValue(not Toggle.Value)
    end)

    Library:OnHighlight(Container, Label, { TextColor3 = "AccentColor" }, { TextColor3 = "FontColor" }, function()
        return not Toggle.Disabled
    end)

    function Toggle:SetValue(Value)
        Value = Value == true
        Toggle.Value = Value
        Check.Visible = Value

        for _, KeyPicker in next, Toggle.KeyPickers do
            KeyPicker.Toggled = Value
        end

        if not Toggle.Disabled then
            Library:SafeCallback(Toggle.Callback, Value)
        end
    end

    function Toggle:SetVisible(Visible)
        Toggle.Visible = Visible == true
        Container.Visible = Toggle.Visible
        ResizeOwner(self)
    end

    function Toggle:SetDisabled(Disabled)
        Toggle.Disabled = Disabled == true
        Label.TextColor3 = Toggle.Disabled and Library.DisabledTextColor or Library.FontColor
    end

    function Toggle:SetText(Text)
        Toggle.Text = Text
        Label.Text = Text
    end

    function Toggle:GetState()
        return Toggle.Value
    end

    Toggles[Idx] = Toggle

    ResizeOwner(self)

    return Toggle
end

function BaseGroupboxFuncs:AddSlider(Idx, Info)
    assert(Info and Info.Text, string.format("AddSlider (IDX: %s): Missing slider text.", tostring(Idx)))
    assert(Info.Default ~= nil, string.format("AddSlider (IDX: %s): Missing default value.", tostring(Idx)))
    assert(Info.Min ~= nil, string.format("AddSlider (IDX: %s): Missing minimum value.", tostring(Idx)))
    assert(Info.Max ~= nil, string.format("AddSlider (IDX: %s): Missing maximum value.", tostring(Idx)))

    local Rounding = tonumber(Info.Rounding) or 1

    if Rounding <= 0 then
        Rounding = 1
    end

    local Slider = {
        Value = tonumber(Info.Default) or Info.Min,
        Min = Info.Min,
        Max = Info.Max,
        Rounding = Rounding,
        Type = "Slider",
        Visible = Info.Visible ~= false,
        Disabled = Info.Disabled == true,
        Text = Info.Text,
        OriginalText = Info.Text,
        Prefix = typeof(Info.Prefix) == "string" and Info.Prefix or "",
        Suffix = typeof(Info.Suffix) == "string" and Info.Suffix or "",
        Callback = Info.Callback or function() end,
        FormatDisplayValue = typeof(Info.FormatDisplayValue) == "function" and Info.FormatDisplayValue or nil,
        HideMax = Info.HideMax == true,
        Compact = Info.Compact == true,
    }

    local LabelHeight = Slider.Compact and 0 or 14
    local Container = Library:Create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -4, 0, LabelHeight + RowHeight),
        Visible = Slider.Visible,
        ZIndex = 5,
        Parent = self.Container,
    })

    local Label = Library:CreateLabel({
        Size = UDim2.new(1, 0, 0, 14),
        TextSize = 14,
        Text = Info.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Bottom,
        Visible = not Slider.Compact,
        ZIndex = 5,
        Parent = Container,
        RichText = true,
    })

    local TrackOuter = CreateElementFrame(Container, UDim2.new(1, 0, 0, RowHeight), 5)
    TrackOuter.Position = UDim2.fromOffset(0, LabelHeight)

    local Track = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor,
        BorderColor3 = Library.OutlineColor,
        BorderMode = Enum.BorderMode.Inset,
        Position = UDim2.new(0, 0, 0.5, -4),
        Size = UDim2.new(1, 0, 0, 8),
        ZIndex = 6,
        Parent = TrackOuter,
    })

    Library:AddToRegistry(Track, { BackgroundColor3 = "MainColor", BorderColor3 = "OutlineColor" })

    local Fill = Library:Create("Frame", {
        BackgroundColor3 = Library.AccentColor,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(0, 1),
        ZIndex = 7,
        Parent = Track,
    })

    Library:AddToRegistry(Fill, { BackgroundColor3 = "AccentColor" })

    local Handle = Library:Create("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(3, 14),
        ZIndex = 8,
        Parent = Track,
    })

    Slider.Frame = Container
    Slider.DisplayFrame = Track
    Slider.TooltipRegion = TrackOuter
    Slider.Label = Label
    Slider.Handle = Handle
    Slider.Fill = Fill

    setmetatable(Slider, BaseAddons)

    local function RoundValue(Value)
        return math.floor(Value / Rounding + 0.5) * Rounding
    end

    local function GetDisplayText()
        if Slider.FormatDisplayValue then
            return tostring(Slider.FormatDisplayValue(Slider, Slider.Value))
        end

        local Text = Slider.Prefix .. tostring(Slider.Value) .. Slider.Suffix

        if not Slider.HideMax then
            Text = Text .. " / " .. Slider.Prefix .. tostring(Slider.Max) .. Slider.Suffix
        end

        return Text
    end

    local function UpdateDisplay()
        local Range = Slider.Max - Slider.Min
        local Alpha = Range > 0 and (Slider.Value - Slider.Min) / Range or 0

        Fill.Size = UDim2.fromScale(Alpha, 1)
        Handle.Position = UDim2.new(Alpha, 0, 0.5, 0)

        if not Slider.Compact then
            Label.Text = Slider.Text .. "  [" .. GetDisplayText() .. "]"
        end
    end

    local function UpdateFromInput(Input)
        local AbsPos = Track.AbsolutePosition
        local AbsSize = Track.AbsoluteSize
        local Alpha = math.clamp((Input.Position.X - AbsPos.X) / AbsSize.X, 0, 1)
        local Value = Slider.Min + (Slider.Max - Slider.Min) * Alpha

        Slider:SetValue(RoundValue(Value))
    end

    ConnectDrag(TrackOuter, UpdateFromInput, Library.IsMobile and 6 or 0)

    function Slider:SetValue(Value)
        Value = tonumber(Value) or Slider.Value
        Value = math.clamp(Value, Slider.Min, Slider.Max)
        Value = math.clamp(RoundValue(Value), Slider.Min, Slider.Max)

        Slider.Value = Value
        UpdateDisplay()

        if not Slider.Disabled then
            Library:SafeCallback(Slider.Callback, Value)
        end
    end

    function Slider:SetMin(Value)
        Slider.Min = tonumber(Value) or Slider.Min
        UpdateDisplay()
    end

    function Slider:SetMax(Value)
        Slider.Max = tonumber(Value) or Slider.Max
        UpdateDisplay()
    end

    function Slider:SetText(Text)
        Slider.Text = Text
        UpdateDisplay()
    end

    function Slider:SetPrefix(Prefix)
        Slider.Prefix = tostring(Prefix or "")
        UpdateDisplay()
    end

    function Slider:SetSuffix(Suffix)
        Slider.Suffix = tostring(Suffix or "")
        UpdateDisplay()
    end

    function Slider:SetVisible(Visible)
        Slider.Visible = Visible == true
        Container.Visible = Slider.Visible
        ResizeOwner(self)
    end

    function Slider:SetDisabled(Disabled)
        Slider.Disabled = Disabled == true
        Label.TextColor3 = Slider.Disabled and Library.DisabledTextColor or Library.FontColor
    end

    Slider.Value = math.clamp(RoundValue(Slider.Value), Slider.Min, Slider.Max)
    UpdateDisplay()

    Options[Idx] = Slider

    ResizeOwner(self)

    return Slider
end

function BaseGroupboxFuncs:AddDropdown(Idx, Info)
    if Info and Info.SpecialType == "Player" then
        Info.ExcludeLocalPlayer = Info.ExcludeLocalPlayer == true
        Info.Values = GetPlayers(Info.ExcludeLocalPlayer, Info.ReturnInstanceInstead == true)
        Info.AllowNull = true
    elseif Info and Info.SpecialType == "Team" then
        Info.Values = GetTeams(Info.ReturnInstanceInstead == true)
        Info.AllowNull = true
    end

    assert(Info and Info.Values, string.format("AddDropdown (IDX: %s): Missing dropdown value list.", tostring(Idx)))

    if not (Info.AllowNull or Info.Default) then
        Info.Default = 1
    end

    Info.Searchable = Info.Searchable == true
    Info.FormatDisplayValue = typeof(Info.FormatDisplayValue) == "function" and Info.FormatDisplayValue or nil
    Info.FormatListValue = typeof(Info.FormatListValue) == "function" and Info.FormatListValue or nil

    if not Info.Text then
        Info.Compact = true
    end

    local Dropdown = {
        Values = Info.Values,
        Value = Info.Multi and {} or nil,
        DisabledValues = Info.DisabledValues or {},
        Multi = Info.Multi == true,
        Type = "Dropdown",
        SpecialType = Info.SpecialType,
        Visible = Info.Visible ~= false,
        Disabled = Info.Disabled == true,
        Callback = Info.Callback or function() end,
        Changed = Info.Changed or function() end,
        Text = Info.Text,
        OriginalText = Info.Text,
        AllowNull = Info.AllowNull,
        ExcludeLocalPlayer = Info.ExcludeLocalPlayer,
        ReturnInstanceInstead = Info.ReturnInstanceInstead,
        MaxItems = math.clamp(tonumber(Info.MaxVisibleDropdownItems) or 8, 4, 16),
        Searchable = Info.Searchable,
        FormatDisplayValue = Info.FormatDisplayValue,
        FormatListValue = Info.FormatListValue,
    }

    local LabelHeight = Info.Compact and 0 or 14
    local Container = Library:Create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -4, 0, LabelHeight + RowHeight),
        Visible = Dropdown.Visible,
        ZIndex = 5,
        Parent = self.Container,
    })

    local Label = Library:CreateLabel({
        Size = UDim2.new(1, 0, 0, 14),
        TextSize = 14,
        Text = Info.Text or "",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Bottom,
        Visible = not Info.Compact,
        ZIndex = 5,
        Parent = Container,
        RichText = true,
    })

    local DropdownOuter = CreateElementFrame(Container, UDim2.new(1, 0, 0, RowHeight), 5)
    DropdownOuter.Position = UDim2.fromOffset(0, LabelHeight)

    local DropdownInner = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor,
        BorderColor3 = Library.OutlineColor,
        BorderMode = Enum.BorderMode.Inset,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 6,
        Parent = DropdownOuter,
    })

    Library:AddToRegistry(DropdownInner, { BackgroundColor3 = "MainColor", BorderColor3 = "OutlineColor" })

    local ItemLabel = Library:CreateLabel({
        Position = UDim2.fromOffset(5, 0),
        Size = UDim2.new(1, -24, 1, 0),
        TextSize = 14,
        Text = "",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 7,
        Parent = DropdownInner,
    })

    local Arrow = Library:CreateLabel({
        Position = UDim2.new(1, -18, 0, 0),
        Size = UDim2.fromOffset(14, RowHeight),
        TextSize = 14,
        Text = "v",
        ZIndex = 7,
        Parent = DropdownInner,
    })

    Dropdown.Frame = Container
    Dropdown.DisplayFrame = DropdownOuter
    Dropdown.TooltipRegion = DropdownOuter
    Dropdown.Label = Label

    local ListOuter = nil
    local ListInner = nil
    local ListFrame = nil
    local ListLayout = nil
    local SearchBox = nil

    local function GetDisplayText()
        if Dropdown.Multi then
            local Parts = {}

            for _, Value in next, Dropdown.Values do
                if Dropdown.Value[Value] then
                    Parts[#Parts + 1] = tostring(Dropdown.FormatDisplayValue and Dropdown.FormatDisplayValue(Value) or Value)
                end
            end

            return table.concat(Parts, ", ")
        end

        if Dropdown.Value == nil then
            return ""
        end

        return tostring(Dropdown.FormatDisplayValue and Dropdown.FormatDisplayValue(Dropdown.Value) or Dropdown.Value)
    end

    local function Display()
        ItemLabel.Text = GetDisplayText()
    end

    local function IsDisabledValue(Value)
        return Dropdown.DisabledValues[Value] == true
    end

    local function BuildList()
        if not ListFrame then
            return
        end

        for _, Child in next, ListFrame:GetChildren() do
            if Child:IsA("TextButton") then
                Child:Destroy()
            end
        end

        local SearchText = SearchBox and SearchBox.Visible and string.lower(SearchBox.Text) or ""

        for _, Value in next, Dropdown.Values do
            local StringValue = tostring(Info.FormatListValue and Info.FormatListValue(Value) or Value)

            if SearchText == "" or string.find(string.lower(StringValue), SearchText, 1, true) then
                local Selected = false

                if Dropdown.Multi then
                    Selected = Dropdown.Value[Value] == true
                else
                    Selected = Dropdown.Value == Value
                end

                local Disabled = IsDisabledValue(Value)

                local Item = Library:Create("TextButton", {
                    BackgroundColor3 = Library.MainColor,
                    BorderColor3 = Library.OutlineColor,
                    BorderMode = Enum.BorderMode.Inset,
                    Size = UDim2.new(1, -2, 0, IsMobile and 26 or 18),
                    Font = Library.Font,
                    TextSize = 14,
                    Text = (Dropdown.Multi and (Selected and "[x] " or "[ ] ") or "") .. StringValue,
                    TextColor3 = Selected and Library.AccentColor or (Disabled and Library.DisabledTextColor or Library.FontColor),
                    TextXAlignment = Enum.TextXAlignment.Left,
                    AutoButtonColor = false,
                    ZIndex = 7,
                    Parent = ListFrame,
                })

                Library:Create("UIPadding", {
                    PaddingLeft = UDim.new(0, 5),
                    Parent = Item,
                })

                Library:AddToRegistry(Item, {
                    BackgroundColor3 = "MainColor",
                    BorderColor3 = "OutlineColor",
                })

                Item.MouseButton1Click:Connect(function()
                    if Disabled then
                        return
                    end

                    if Dropdown.Multi then
                        local New = {}

                        for Key, Bool in next, Dropdown.Value do
                            New[Key] = Bool
                        end

                        New[Value] = (not New[Value]) or nil

                        Dropdown:SetValue(New)
                    else
                        Dropdown:SetValue(Value)
                        Dropdown:CloseDropdown()
                    end
                end)
            end
        end

        local Count = 0

        for _, Child in next, ListFrame:GetChildren() do
            if Child:IsA("TextButton") then
                Count = Count + 1
            end
        end

        local ItemHeight = IsMobile and 26 or 18
        local VisibleItems = math.min(math.max(Count, 1), Dropdown.MaxItems)
        local Height = VisibleItems * ItemHeight + 4 + (SearchBox and SearchBox.Visible and 22 or 0)

        ListOuter.Size = UDim2.fromOffset(DropdownOuter.AbsoluteSize.X / (Library.Scale or 1), Height)
        ListFrame.CanvasSize = UDim2.new(0, 0, 0, Count * ItemHeight + 4)
    end

    local function UpdateListPosition()
        if not ListOuter then
            return
        end

        local Viewport = Library:GetViewportSize()
        local Width = ListOuter.AbsoluteSize.X
        local Height = ListOuter.AbsoluteSize.Y
        local X = DropdownOuter.AbsolutePosition.X
        local Y = DropdownOuter.AbsolutePosition.Y + DropdownOuter.AbsoluteSize.Y + 2

        X = math.clamp(X, 0, math.max(Viewport.X - Width - 2, 0))

        if Y + Height > Viewport.Y then
            Y = math.max(DropdownOuter.AbsolutePosition.Y - Height - 2, 0)
        end

        ListOuter.Position = UDim2.fromOffset(X, Y)
    end

    local function BuildPopup()
        if ListOuter then
            return
        end

        ListOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            Size = UDim2.fromOffset(0, 0),
            Visible = false,
            ZIndex = 400,
            Parent = ScreenGui,
        })

        Library:AddScaleTarget(ListOuter)

        ListInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Position = UDim2.fromOffset(1, 1),
            Size = UDim2.new(1, -2, 1, -2),
            ZIndex = 401,
            Parent = ListOuter,
        })

        Library:AddToRegistry(ListInner, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })

        if Dropdown.Searchable then
            SearchBox = Library:Create("TextBox", {
                BackgroundColor3 = Library.MainColor,
                BorderColor3 = Library.OutlineColor,
                BorderMode = Enum.BorderMode.Inset,
                Position = UDim2.fromOffset(1, 1),
                Size = UDim2.new(1, -2, 0, 20),
                Font = Library.Font,
                TextSize = 14,
                TextColor3 = Library.FontColor,
                PlaceholderText = "Search...",
                PlaceholderColor3 = Color3.fromRGB(190, 190, 190),
                Text = "",
                ClearTextOnFocus = false,
                ZIndex = 402,
                Parent = ListInner,
            })

            Library:AddToRegistry(SearchBox, {
                BackgroundColor3 = "MainColor",
                BorderColor3 = "OutlineColor",
                TextColor3 = "FontColor",
            })

            Library:Create("UIPadding", {
                PaddingLeft = UDim.new(0, 4),
                Parent = SearchBox,
            })

            SearchBox:GetPropertyChangedSignal("Text"):Connect(BuildList)
        end

        ListFrame = Library:Create("ScrollingFrame", {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(1, Dropdown.Searchable and 21 or 1),
            Size = UDim2.new(1, -2, 1, Dropdown.Searchable and -22 or -2),
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ScrollBarThickness = IsMobile and 4 or 3,
            ScrollBarImageColor3 = Library.OutlineColor,
            ZIndex = 402,
            Parent = ListInner,
        })

        ListLayout = Library:Create("UIListLayout", {
            Padding = UDim.new(0, 1),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = ListFrame,
        })
    end

    local function CloseDropdown()
        if not ListOuter then
            return
        end

        ListOuter.Visible = false
        Arrow.Text = "v"
        Library.OpenedFrames[ListOuter] = nil
        Library.OpenDropdowns[Dropdown] = nil
        Dropdown.Open = false
    end

    local function OpenDropdown()
        if Dropdown.Disabled then
            return
        end

        Library:CloseAllDropdowns(Dropdown)
        BuildPopup()

        if Dropdown.Searchable then
            SearchBox.Text = ""
        end

        BuildList()
        ListOuter.Visible = true
        Arrow.Text = "^"
        Library.OpenedFrames[ListOuter] = true
        Library.OpenDropdowns[Dropdown] = true
        Dropdown.Open = true
        UpdateListPosition()
    end

    function Dropdown:OpenDropdown()
        OpenDropdown()
    end

    function Dropdown:CloseDropdown()
        CloseDropdown()
    end

    function Dropdown:Display()
        Display()
    end

    function Dropdown:GetActiveValues()
        if Dropdown.Multi then
            local Count = 0

            for _, Bool in next, Dropdown.Value do
                if Bool then
                    Count = Count + 1
                end
            end

            return Count
        end

        return Dropdown.Value ~= nil and 1 or 0
    end

    function Dropdown:SetValue(Value)
        if Dropdown.Multi then
            local New = {}

            if typeof(Value) == "table" then
                for Item, Bool in next, Value do
                    if Bool and table.find(Dropdown.Values, Item) then
                        New[Item] = true
                    end
                end
            elseif Value ~= nil and table.find(Dropdown.Values, Value) then
                New[Value] = true
            end

            Dropdown.Value = New
        else
            if Value == nil then
                Dropdown.Value = nil
            elseif typeof(Value) == "number" then
                if Dropdown.Values[Value] ~= nil then
                    Dropdown.Value = Dropdown.Values[Value]
                end
            elseif table.find(Dropdown.Values, Value) then
                Dropdown.Value = Value
            end
        end

        if Dropdown.Open then
            BuildList()
        end

        Display()

        if not Dropdown.Disabled then
            Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
            Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
        end
    end

    function Dropdown:SetValues(NewValues)
        Dropdown.Values = NewValues or {}
        Dropdown.Value = Dropdown.Multi and {} or nil

        if Dropdown.Open then
            BuildList()
            UpdateListPosition()
        end

        Display()
    end

    function Dropdown:AddValues(NewValues)
        for _, Value in next, NewValues or {} do
            if not table.find(Dropdown.Values, Value) then
                table.insert(Dropdown.Values, Value)
            end
        end

        if Dropdown.Open then
            BuildList()
        end
    end

    function Dropdown:SetDisabledValues(NewValues)
        Dropdown.DisabledValues = {}

        for _, Value in next, NewValues or {} do
            Dropdown.DisabledValues[Value] = true
        end

        if Dropdown.Open then
            BuildList()
        end
    end

    function Dropdown:AddDisabledValues(NewValues)
        for _, Value in next, NewValues or {} do
            Dropdown.DisabledValues[Value] = true
        end

        if Dropdown.Open then
            BuildList()
        end
    end

    function Dropdown:OnChanged(Callback)
        Dropdown.Changed = Callback
        Library:SafeCallback(Callback, Dropdown.Value)
    end

    function Dropdown:SetVisible(Visible)
        Dropdown.Visible = Visible == true
        Container.Visible = Dropdown.Visible

        if not Dropdown.Visible then
            CloseDropdown()
        end

        ResizeOwner(self)
    end

    function Dropdown:SetDisabled(Disabled)
        Dropdown.Disabled = Disabled == true
        ItemLabel.TextColor3 = Dropdown.Disabled and Library.DisabledTextColor or Library.FontColor

        if Dropdown.Disabled then
            CloseDropdown()
        end
    end

    function Dropdown:SetText(Text)
        Dropdown.Text = Text
        Label.Text = Text
    end

    function Dropdown:GetValue()
        return Dropdown.Value
    end

    Library:ConnectTap(DropdownOuter, function()
        if Dropdown.Disabled then
            return
        end

        if Dropdown.Open then
            CloseDropdown()
        else
            OpenDropdown()
        end
    end)

    Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
        if not Dropdown.Open then
            return
        end

        if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        local Position = Input.Position
        local InList = ListOuter.Visible
            and Position.X >= ListOuter.AbsolutePosition.X and Position.X <= ListOuter.AbsolutePosition.X + ListOuter.AbsoluteSize.X
            and Position.Y >= ListOuter.AbsolutePosition.Y and Position.Y <= ListOuter.AbsolutePosition.Y + ListOuter.AbsoluteSize.Y

        local InOuter = Position.X >= DropdownOuter.AbsolutePosition.X and Position.X <= DropdownOuter.AbsolutePosition.X + DropdownOuter.AbsoluteSize.X
            and Position.Y >= DropdownOuter.AbsolutePosition.Y and Position.Y <= DropdownOuter.AbsolutePosition.Y + DropdownOuter.AbsoluteSize.Y

        if not InList and not InOuter then
            CloseDropdown()
        end
    end))

    DropdownOuter:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
        if Dropdown.Open then
            UpdateListPosition()
        end
    end)

    local Default = Info.Default

    if typeof(Default) == "string" then
        local Found = table.find(Dropdown.Values, Default)

        if Found then
            Dropdown:SetValue(Dropdown.Values[Found])
        end
    elseif typeof(Default) == "table" then
        Dropdown:SetValue(Default)
    elseif typeof(Default) == "number" then
        Dropdown:SetValue(Dropdown.Values[Default])
    end

    Display()

    Options[Idx] = Dropdown

    ResizeOwner(self)

    return Dropdown
end

function Library:CloseAllDropdowns(Except)
    for Dropdown in next, Library.OpenDropdowns do
        if Dropdown ~= Except and Dropdown.CloseDropdown then
            Dropdown:CloseDropdown()
        end
    end
end

local function DependencyMatches(Option, Value)
    if not Option then
        return false
    end

    local OptionValue = Option.Value

    if typeof(OptionValue) == "table" then
        if typeof(Value) == "table" then
            for _, Item in next, Value do
                if OptionValue[Item] then
                    return true
                end
            end

            return false
        end

        return OptionValue[Value] == true
    end

    return OptionValue == Value
end

function Library:UpdateDependencyBoxes()
    for _, Box in next, Library.DependencyBoxes do
        local Visible = true

        for _, Dependency in next, Box.Dependencies do
            if not DependencyMatches(Dependency[1], Dependency[2]) then
                Visible = false
                break
            end
        end

        if Box.Outer then
            Box.Outer.Visible = Visible
        end

        if Box.Resize then
            Box:Resize()
        end
    end
end

function Library:UpdateDependencyGroupboxes()
    for _, Box in next, Library.DependencyGroupboxes do
        local Visible = true

        for _, Dependency in next, Box.Dependencies do
            if not DependencyMatches(Dependency[1], Dependency[2]) then
                Visible = false
                break
            end
        end

        if Box.Outer then
            Box.Outer.Visible = Visible
        end

        if Box.Resize then
            Box:Resize()
        end
    end
end

function BaseGroupboxFuncs:AddDependencyBox()
    local Depbox = {
        Type = "DependencyBox",
        Dependencies = {},
    }

    local Outer = Library:Create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        Visible = false,
        ZIndex = 5,
        Parent = self.Container,
    })

    local Container = Library:Create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        ZIndex = 5,
        Parent = Outer,
    })

    local Layout = Library:Create("UIListLayout", {
        Padding = UDim.new(0, ElementGap),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = Container,
    })

    Depbox.Outer = Outer
    Depbox.Container = Container
    Depbox.Layout = Layout

    setmetatable(Depbox, { __index = BaseGroupboxFuncs })

    function Depbox:Resize()
        Outer.Size = UDim2.new(1, 0, 0, Layout.AbsoluteContentSize.Y)
    end

    function Depbox:SetupDependencies(Dependencies)
        Depbox.Dependencies = Dependencies or {}

        if not table.find(Library.DependencyBoxes, Depbox) then
            table.insert(Library.DependencyBoxes, Depbox)
        end

        Library:UpdateDependencyBoxes()
    end

    Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        Depbox:Resize()
    end)

    return Depbox
end

function BaseGroupboxFuncs:AddDependencyGroupbox(Name)
    local Groupbox = {
        Type = "DependencyGroupbox",
        Name = Name or "",
        Dependencies = {},
    }

    local Outer = Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor,
        BorderColor3 = Library.OutlineColor,
        BorderMode = Enum.BorderMode.Inset,
        Size = UDim2.new(1, 0, 0, 0),
        Visible = false,
        ZIndex = 2,
        Parent = self.Container,
    })

    Library:AddToRegistry(Outer, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })

    local Highlight = Library:Create("Frame", {
        BackgroundColor3 = Library.AccentColor,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 2),
        ZIndex = 5,
        Parent = Outer,
    })

    Library:AddToRegistry(Highlight, { BackgroundColor3 = "AccentColor" })

    local Label = Library:CreateLabel({
        Position = UDim2.fromOffset(4, 4),
        Size = UDim2.new(1, -8, 0, 16),
        TextSize = 14,
        Text = Name or "",
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 5,
        Parent = Outer,
    })

    local Container = Library:Create("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(4, 24),
        Size = UDim2.new(1, -8, 0, 0),
        ZIndex = 5,
        Parent = Outer,
    })

    local Layout = Library:Create("UIListLayout", {
        Padding = UDim.new(0, ElementGap),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = Container,
    })

    Groupbox.Outer = Outer
    Groupbox.Container = Container
    Groupbox.Layout = Layout
    Groupbox.Label = Label

    setmetatable(Groupbox, { __index = BaseGroupboxFuncs })

    function Groupbox:Resize()
        Outer.Size = UDim2.new(1, 0, 0, 24 + Layout.AbsoluteContentSize.Y + 4)
    end

    function Groupbox:SetupDependencies(Dependencies)
        Groupbox.Dependencies = Dependencies or {}

        if not table.find(Library.DependencyGroupboxes, Groupbox) then
            table.insert(Library.DependencyGroupboxes, Groupbox)
        end

        Library:UpdateDependencyGroupboxes()
    end

    Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        Groupbox:Resize()
    end)

    return Groupbox
end

function BaseGroupboxFuncs:AddViewport(Idx, Info)
    Info = Info or {}

    local Viewport = {
        Type = "Viewport",
        Object = Info.Object,
        Camera = Info.Camera or Instance.new("Camera"),
        Interactive = Info.Interactive == true,
        Visible = Info.Visible ~= false,
        Height = tonumber(Info.Height) or 200,
    }

    local Outer = CreateElementFrame(self.Container, UDim2.new(1, -4, 0, Viewport.Height), 5)

    local Frame = Library:Create("ViewportFrame", {
        BackgroundColor3 = Library.BackgroundColor,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        Ambient = Color3.fromRGB(255, 255, 255),
        LightColor = Color3.fromRGB(255, 255, 255),
        ZIndex = 6,
        Parent = Outer,
    })

    Library:AddToRegistry(Frame, { BackgroundColor3 = "BackgroundColor" })

    Frame.CurrentCamera = Viewport.Camera

    if Viewport.Object then
        Viewport.Object.Parent = Frame
    end

    Viewport.Frame = Outer
    Viewport.ViewportFrame = Frame
    Viewport.TooltipRegion = Outer

    function Viewport:SetObject(Object, Clone)
        if Clone and Object then
            Object = Object:Clone()
        end

        Viewport.Object = Object

        if Object then
            Object.Parent = Frame
        end
    end

    function Viewport:SetCamera(Camera)
        Viewport.Camera = Camera
        Frame.CurrentCamera = Camera
    end

    function Viewport:SetHeight(Height)
        Viewport.Height = Height
        Outer.Size = UDim2.new(1, -4, 0, Height)
        ResizeOwner(self)
    end

    function Viewport:SetInteractive(Interactive)
        Viewport.Interactive = Interactive == true
    end

    function Viewport:SetVisible(Visible)
        Viewport.Visible = Visible == true
        Outer.Visible = Viewport.Visible
        ResizeOwner(self)
    end

    Options[Idx] = Viewport

    ResizeOwner(self)

    return Viewport
end


function BaseGroupboxFuncs:AddVideo(Idx, Info)
    Info = Info or {}

    local Video = {
        Type = "Video",
        Visible = Info.Visible ~= false,
        Height = tonumber(Info.Height) or 200,
        IsBackground = Info.IsBackground == true,
    }

    local Outer = CreateElementFrame(self.Container, UDim2.new(1, -4, 0, Video.Height), 5)

    local Frame = Library:Create("VideoFrame", {
        BackgroundColor3 = Library.BackgroundColor,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        Video = Info.Video or "",
        Volume = tonumber(Info.Volume) or 0,
        Looped = Info.Looped ~= false,
        Playing = Info.Playing ~= false,
        ZIndex = 6,
        Parent = Outer,
    })

    Library:AddToRegistry(Frame, { BackgroundColor3 = "BackgroundColor" })

    Video.Frame = Outer
    Video.DisplayFrame = Frame
    Video.TooltipRegion = Outer

    function Video:SetVideo(NewVideo)
        Frame.Video = NewVideo
    end

    function Video:SetVolume(Volume)
        Frame.Volume = tonumber(Volume) or 0
    end

    function Video:Play()
        Frame.Playing = true
    end

    function Video:Pause()
        Frame.Playing = false
    end

    function Video:SetHeight(Height)
        Video.Height = Height
        Outer.Size = UDim2.new(1, -4, 0, Height)
        ResizeOwner(self)
    end

    function Video:SetVisible(Visible)
        Video.Visible = Visible == true
        Outer.Visible = Video.Visible
        ResizeOwner(self)
    end

    if Video.IsBackground then
        Library.InnerVideoBackground = Frame
    end

    Options[Idx] = Video

    ResizeOwner(self)

    return Video
end

function BaseGroupboxFuncs:AddImage(Idx, Info)
    Info = Info or {}

    local Image = {
        Type = "Image",
        Visible = Info.Visible ~= false,
        Height = tonumber(Info.Height) or 200,
    }

    local Outer = CreateElementFrame(self.Container, UDim2.new(1, -4, 0, Image.Height), 5)

    local Frame = Library:Create("ImageLabel", {
        BackgroundColor3 = Library.BackgroundColor,
        BackgroundTransparency = tonumber(Info.BackgroundTransparency) or 0,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        Image = Info.Image or "",
        ImageColor3 = Info.Color or Color3.new(1, 1, 1),
        ImageTransparency = tonumber(Info.Transparency) or 0,
        ScaleType = Info.ScaleType or Enum.ScaleType.Fit,
        ZIndex = 6,
        Parent = Outer,
    })

    if Info.RectOffset then
        Frame.ImageRectOffset = Info.RectOffset
    end

    if Info.RectSize then
        Frame.ImageRectSize = Info.RectSize
    end

    Library:AddToRegistry(Frame, { BackgroundColor3 = "BackgroundColor" })

    Image.Frame = Outer
    Image.DisplayFrame = Frame
    Image.TooltipRegion = Outer

    function Image:SetImage(NewImage)
        Frame.Image = NewImage
    end

    function Image:SetColor(Color)
        Frame.ImageColor3 = Color
    end

    function Image:SetTransparency(Transparency)
        Frame.ImageTransparency = Transparency
    end

    function Image:SetRectOffset(RectOffset)
        Frame.ImageRectOffset = RectOffset
    end

    function Image:SetRectSize(RectSize)
        Frame.ImageRectSize = RectSize
    end

    function Image:SetScaleType(ScaleType)
        Frame.ScaleType = ScaleType
    end

    function Image:SetHeight(Height)
        Image.Height = Height
        Outer.Size = UDim2.new(1, -4, 0, Height)
        ResizeOwner(self)
    end

    function Image:SetVisible(Visible)
        Image.Visible = Visible == true
        Outer.Visible = Image.Visible
        ResizeOwner(self)
    end

    Options[Idx] = Image

    ResizeOwner(self)

    return Image
end
local function CreateColumn(Parent, XScale, XOffset, WidthScale, WidthOffset)
    local Scroller = Library:Create("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(XScale, XOffset, 0, 0),
        Size = UDim2.new(WidthScale, WidthOffset, 1, 0),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = IsMobile and 4 or 3,
        ScrollBarImageColor3 = Library.OutlineColor,
        ZIndex = 3,
        Parent = Parent,
    })

    Library:Create("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = Scroller,
    })

    Library:Create("UIPadding", {
        PaddingLeft = UDim.new(0, 4),
        PaddingRight = UDim.new(0, 4),
        PaddingTop = UDim.new(0, 4),
        PaddingBottom = UDim.new(0, 4),
        Parent = Scroller,
    })

    return Scroller
end

local function CreateGroupboxIn(Parent, Name)
    Name = Name or "Groupbox"

    local Groupbox = {
        Type = "Groupbox",
        Name = Name,
        Container = nil,
    }

    local Box = Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor,
        BorderColor3 = Library.OutlineColor,
        BorderMode = Enum.BorderMode.Inset,
        Size = UDim2.new(1, 0, 0, 0),
        ZIndex = 2,
        Parent = Parent,
    })

    Library:AddToRegistry(Box, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })

    local Highlight = Library:Create("Frame", {
        BackgroundColor3 = Library.AccentColor,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 2),
        ZIndex = 5,
        Parent = Box,
    })

    Library:AddToRegistry(Highlight, { BackgroundColor3 = "AccentColor" })

    local Label = Library:CreateLabel({
        Position = UDim2.fromOffset(4, 4),
        Size = UDim2.new(1, -8, 0, 16),
        TextSize = 14,
        Text = Name,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 5,
        Parent = Box,
    })

    local Container = Library:Create("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(4, 24),
        Size = UDim2.new(1, -8, 0, 0),
        ZIndex = 5,
        Parent = Box,
    })

    local Layout = Library:Create("UIListLayout", {
        Padding = UDim.new(0, ElementGap),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = Container,
    })

    Groupbox.Box = Box
    Groupbox.Container = Container
    Groupbox.Layout = Layout
    Groupbox.Label = Label

    setmetatable(Groupbox, { __index = BaseGroupboxFuncs })

    function Groupbox:Resize()
        Box.Size = UDim2.new(1, 0, 0, 24 + Layout.AbsoluteContentSize.Y + 4)
    end

    Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        Groupbox:Resize()
    end)

    Groupbox:AddBlank(2)
    Groupbox:Resize()

    return Groupbox
end

function Library:CreateWindow(...)
    local Arguments = { ... }
    local Config

    if typeof(Arguments[1]) == "table" then
        Config = Arguments[1]
    else
        Config = {
            Title = Arguments[1],
            AutoShow = Arguments[2],
        }
    end

    Library.WindowConfig = Config

    local ViewportSize = Library:GetViewportSize()
    local MobileWidth = math.clamp(ViewportSize.X - 24, 300, 550)
    local MobileHeight = math.clamp(ViewportSize.Y - 96, 220, 600)

    if typeof(Config.Title) ~= "string" then
        Config.Title = "No title"
    end

    if typeof(Config.Size) ~= "UDim2" then
        Config.Size = Library.IsMobile and UDim2.fromOffset(MobileWidth, MobileHeight) or UDim2.fromOffset(550, 600)
    end

    if typeof(Config.Position) ~= "UDim2" then
        if Config.Center then
            Config.Position = UDim2.new(
                0.5,
                -Config.Size.X.Offset / 2,
                0.5,
                -Config.Size.Y.Offset / 2
            )
        elseif Library.IsMobile then
            Config.Position = UDim2.fromOffset(12, 78)
        else
            Config.Position = UDim2.fromOffset(175, 50)
        end
    end

    if typeof(Config.TabPadding) ~= "number" or Config.TabPadding <= 0 then
        Config.TabPadding = 2
    end

    if typeof(Config.NotifySide) == "string" then
        Library.NotifySide = Config.NotifySide
    end

    if typeof(Config.ShowCustomCursor) == "boolean" then
        Library.ShowCustomCursor = Config.ShowCustomCursor
    end

    if Library.IsMobile then
        local FitScale = math.min(
            (ViewportSize.X - 16) / Config.Size.X.Offset,
            (ViewportSize.Y - 16) / Config.Size.Y.Offset,
            1
        )

        Library:SetScale(math.max(FitScale, 0.5))
    end

    local Window = {
        Tabs = {},
        Title = Config.Title,
        OriginalTitle = Config.Title,
    }

    local Outer = Library:Create("Frame", {
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderSizePixel = 0,
        Position = Config.Position,
        Size = Config.Size,
        Visible = false,
        ZIndex = 1,
        Parent = ScreenGui,
        Name = "Window",
    })

    Library:AddScaleTarget(Outer)
    LibraryMainOuterFrame = Outer
    Library:MakeDraggable(Outer, IsMobile and 30 or 25, true)

    if Config.Resizable then
        Library:MakeResizable(Outer, Vector2.new(420, 260))
    end

    local Inner = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor,
        BorderColor3 = Library.AccentColor,
        BorderMode = Enum.BorderMode.Inset,
        Position = UDim2.fromOffset(1, 1),
        Size = UDim2.new(1, -2, 1, -2),
        ZIndex = 1,
        Parent = Outer,
    })

    Library:AddToRegistry(Inner, { BackgroundColor3 = "MainColor", BorderColor3 = "AccentColor" })

    local TitleLabel = Library:CreateLabel({
        Position = UDim2.fromOffset(8, 0),
        Size = UDim2.new(1, -40, 0, 25),
        TextSize = 14,
        Text = Config.Title,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 1,
        Parent = Inner,
    })

    if Library.IsMobile then
        local CloseButton = Library:Create("TextButton", {
            BackgroundTransparency = 1,
            Position = UDim2.new(1, -26, 0, 2),
            Size = UDim2.fromOffset(24, 22),
            Font = Library.Font,
            TextSize = 16,
            Text = "x",
            TextColor3 = Library.DisabledTextColor,
            AutoButtonColor = false,
            ZIndex = 2,
            Parent = Inner,
        })

        CloseButton.MouseButton1Click:Connect(function()
            Library:Toggle(false)
        end)
    end

    local MainSection = Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor,
        BorderColor3 = Library.OutlineColor,
        BorderMode = Enum.BorderMode.Inset,
        Position = UDim2.fromOffset(8, 25),
        Size = UDim2.new(1, -16, 1, -33),
        ZIndex = 1,
        Parent = Inner,
    })

    Library:AddToRegistry(MainSection, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })

    local TabStrip = Library:Create("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(6, 4),
        Size = UDim2.new(1, -12, 0, 24),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.X,
        ScrollingDirection = Enum.ScrollingDirection.X,
        ScrollBarThickness = 0,
        ZIndex = 2,
        Parent = MainSection,
    })

    Library:Create("UIListLayout", {
        Padding = UDim.new(0, Config.TabPadding),
        FillDirection = Enum.FillDirection.Horizontal,
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Parent = TabStrip,
    })

    local TabContainer = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor,
        BorderColor3 = Library.OutlineColor,
        Position = UDim2.fromOffset(6, 30),
        Size = UDim2.new(1, -12, 1, -36),
        ZIndex = 2,
        Parent = MainSection,
    })

    Library:AddToRegistry(TabContainer, { BackgroundColor3 = "MainColor", BorderColor3 = "OutlineColor" })

    function Window:SetWindowTitle(Title)
        if typeof(Title) == "string" then
            Window.Title = Title
            TitleLabel.Text = Title
        end
    end

    function Window:AddTab(Name)
        local Tab = {
            Name = Name,
            Groupboxes = {},
            Tabs = {},
        }

        local Button = Library:Create("TextButton", {
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(0, 22),
            AutomaticSize = Enum.AutomaticSize.X,
            Font = Library.Font,
            TextSize = 14,
            Text = Name,
            TextColor3 = Library.DisabledTextColor,
            AutoButtonColor = false,
            LayoutOrder = Library.TotalTabs,
            ZIndex = 3,
            Parent = TabStrip,
        })

        Library:Create("UIPadding", {
            PaddingLeft = UDim.new(0, 5),
            PaddingRight = UDim.new(0, 5),
            Parent = Button,
        })

        local TabFrame = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 1, 0),
            Visible = false,
            ZIndex = 3,
            Parent = TabContainer,
        })

        local Left = CreateColumn(TabFrame, 0, 0, 0.5, -2)
        local Right = CreateColumn(TabFrame, 0.5, 2, 0.5, -2)

        Tab.Button = Button
        Tab.Frame = TabFrame
        Tab.Left = Left
        Tab.Right = Right
        Tab.Window = Window

        function Tab:ShowTab()
            if Library.ActiveTab == Tab then
                return
            end

            if Library.ActiveTab and Library.ActiveTab.HideTab then
                Library.ActiveTab:HideTab()
            end

            Library.ActiveTab = Tab
            TabFrame.Visible = true
            Button.TextColor3 = Library.AccentColor
        end

        function Tab:HideTab()
            TabFrame.Visible = false
            Button.TextColor3 = Library.DisabledTextColor
        end

        function Tab:GetSides()
            return Tab.Left, Tab.Right
        end

        function Tab:SetLayoutOrder(Order)
            Button.LayoutOrder = Order
        end

        function Tab:SetName(NewName)
            Tab.Name = NewName
            Button.Text = NewName
        end

        function Tab:Resize()
            for _, Groupbox in next, Tab.Groupboxes do
                if Groupbox.Resize then
                    Groupbox:Resize()
                end
            end
        end

        function Tab:UpdateWarningBox()
        end

        function Tab:AddGroupbox(Info)
            Info = Info or {}

            local Parent = (Info.Side or 1) == 1 and Tab.Left or Tab.Right
            local GroupName = Info.Name or "Groupbox"
            local Groupbox = CreateGroupboxIn(Parent, GroupName)
            Groupbox.Tab = Tab

            Tab.Groupboxes[GroupName] = Groupbox

            return Groupbox
        end

        function Tab:AddLeftGroupbox(GroupboxName)
            return Tab:AddGroupbox({ Side = 1, Name = GroupboxName })
        end

        function Tab:AddRightGroupbox(GroupboxName)
            return Tab:AddGroupbox({ Side = 2, Name = GroupboxName })
        end

        function Tab:AddTabbox(Info)
            Info = Info or {}

            local Tabbox = {
                Tabs = {},
                Name = Info.Name,
            }

            local Parent = (Info.Side or 1) == 1 and Tab.Left or Tab.Right

            local Box = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor,
                BorderColor3 = Library.OutlineColor,
                BorderMode = Enum.BorderMode.Inset,
                Size = UDim2.new(1, 0, 0, 0),
                ZIndex = 2,
                Parent = Parent,
            })

            Library:AddToRegistry(Box, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })

            local Highlight = Library:Create("Frame", {
                BackgroundColor3 = Library.AccentColor,
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 2),
                ZIndex = 5,
                Parent = Box,
            })

            Library:AddToRegistry(Highlight, { BackgroundColor3 = "AccentColor" })

            local ButtonBar = Library:Create("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(2, 4),
                Size = UDim2.new(1, -4, 0, 20),
                ZIndex = 5,
                Parent = Box,
            })

            Library:Create("UIListLayout", {
                Padding = UDim.new(0, 2),
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Parent = ButtonBar,
            })

            local ContentArea = Library:Create("Frame", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(4, 28),
                Size = UDim2.new(1, -8, 0, 0),
                ZIndex = 5,
                Parent = Box,
            })

            local ActiveTab = nil

            function Tabbox:Resize()
                local Height = 0

                if ActiveTab then
                    Height = ActiveTab.Container.AbsoluteSize.Y

                    if Height <= 0 then
                        Height = ActiveTab.Layout.AbsoluteContentSize.Y
                    end
                end

                Box.Size = UDim2.new(1, 0, 0, 28 + Height + 4)
            end

            function Tabbox:AddTab(Name)
                local SubTab = {
                    Name = Name,
                    Groupboxes = {},
                }

                setmetatable(SubTab, { __index = BaseGroupboxFuncs })

                local Button = Library:Create("TextButton", {
                    BackgroundTransparency = 1,
                    Size = UDim2.fromOffset(0, 20),
                    AutomaticSize = Enum.AutomaticSize.X,
                    Font = Library.Font,
                    TextSize = 14,
                    Text = Name,
                    TextColor3 = Library.DisabledTextColor,
                    AutoButtonColor = false,
                    LayoutOrder = #Tabbox.Tabs,
                    ZIndex = 5,
                    Parent = ButtonBar,
                })

                Library:Create("UIPadding", {
                    PaddingLeft = UDim.new(0, 4),
                    PaddingRight = UDim.new(0, 4),
                    Parent = Button,
                })

                local Content = Library:Create("Frame", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Visible = false,
                    ZIndex = 5,
                    Parent = ContentArea,
                })

                local Layout = Library:Create("UIListLayout", {
                    Padding = UDim.new(0, ElementGap),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Parent = Content,
                })

                Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                    if ActiveTab == SubTab then
                        Tabbox:Resize()
                    end
                end)

                SubTab.Button = Button
                SubTab.Container = Content
                SubTab.Layout = Layout

                function SubTab:Show()
                    if ActiveTab then
                        ActiveTab.Container.Visible = false
                        ActiveTab.Button.TextColor3 = Library.DisabledTextColor
                    end

                    ActiveTab = SubTab
                    Content.Visible = true
                    Button.TextColor3 = Library.AccentColor

                    Tabbox:Resize()
                end

                function SubTab:AddGroupbox(GroupboxInfo)
                    GroupboxInfo = GroupboxInfo or {}

                    local GroupName = GroupboxInfo.Name or "Groupbox"
                    local Groupbox = CreateGroupboxIn(Content, GroupName)
                    Groupbox.Tab = Tab

                    SubTab.Groupboxes[GroupName] = Groupbox

                    return Groupbox
                end

                function SubTab:AddLeftGroupbox(GroupboxName)
                    return SubTab:AddGroupbox({ Name = GroupboxName })
                end

                function SubTab:AddRightGroupbox(GroupboxName)
                    return SubTab:AddGroupbox({ Name = GroupboxName })
                end

                Button.MouseButton1Click:Connect(function()
                    SubTab:Show()
                end)

                table.insert(Tabbox.Tabs, SubTab)

                if #Tabbox.Tabs == 1 then
                    SubTab:Show()
                end

                return SubTab
            end

            function Tabbox:SetName(NewName)
                Tabbox.Name = NewName
            end

            table.insert(Tab.Tabs, Tabbox)

            return Tabbox
        end

        function Tab:AddLeftTabbox(TabboxName)
            return Tab:AddTabbox({ Side = 1, Name = TabboxName })
        end

        function Tab:AddRightTabbox(TabboxName)
            return Tab:AddTabbox({ Side = 2, Name = TabboxName })
        end

        Button.MouseButton1Click:Connect(function()
            Tab:ShowTab()
        end)

        table.insert(Window.Tabs, Tab)
        Library.TotalTabs = Library.TotalTabs + 1

        if Library.TotalTabs == 1 then
            Tab:ShowTab()
        end

        return Tab
    end

    function Window:AddDialog(Idx, Info)
        Info = Info or {}

        local Dialog = {
            Elements = {},
            FooterButtons = {},
            Visible = false,
        }

        local Overlay = Library:Create("TextButton", {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            Text = "",
            AutoButtonColor = false,
            Visible = false,
            ZIndex = 9000,
            Parent = Outer,
        })

        local Frame = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(300, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 9001,
            Parent = Overlay,
        })

        Library:AddToRegistry(Frame, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })

        Library:Create("UIPadding", {
            PaddingTop = UDim.new(0, 12),
            PaddingBottom = UDim.new(0, 12),
            PaddingLeft = UDim.new(0, 14),
            PaddingRight = UDim.new(0, 14),
            Parent = Frame,
        })

        local Layout = Library:Create("UIListLayout", {
            Padding = UDim.new(0, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = Frame,
        })

        local TitleLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 18),
            TextSize = 16,
            Text = Info.Title or "Dialog",
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 9002,
            Parent = Frame,
        })

        local DescriptionLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextSize = 14,
            Text = Info.Description or "",
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTransparency = 0.2,
            ZIndex = 9002,
            Parent = Frame,
        })

        local ButtonsHolder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 22),
            ZIndex = 9002,
            Parent = Frame,
        })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 6),
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = ButtonsHolder,
        })

        function Dialog:Show()
            Overlay.Visible = true
            Dialog.Visible = true
            Library.ActiveDialog = Dialog

            TweenService:Create(Overlay, TweenInfo.new(0.12), { BackgroundTransparency = 0.5 }):Play()
        end

        function Dialog:Dismiss()
            Overlay.Visible = false
            Dialog.Visible = false

            if Library.ActiveDialog == Dialog then
                Library.ActiveDialog = nil
            end

            if Library.Dialogues then
                Library.Dialogues[Idx] = nil
            end
        end

        function Dialog:SetTitle(Text)
            TitleLabel.Text = Text
        end

        function Dialog:SetDescription(Text)
            DescriptionLabel.Text = Text
        end

        function Dialog:AddFooterButton(ButtonIdx, ButtonInfo)
            ButtonInfo = ButtonInfo or {}

            local Variant = ButtonInfo.Variant or "Primary"
            local InnerColor = Library.MainColor
            local BorderColor = Library.OutlineColor

            if Variant == "Primary" then
                BorderColor = Library.AccentColor
            elseif Variant == "Secondary" then
                InnerColor = Library.BackgroundColor
            elseif Variant == "Destructive" then
                BorderColor = Color3.fromRGB(220, 38, 38)
            elseif Variant == "Ghost" then
                BorderColor = Library.MainColor
            end

            local Text = ButtonInfo.Title or ButtonIdx
            local TextWidth = Library:GetTextBounds(Text, Library.Font, 14)

            local ButtonOuter = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(0, 0, 0),
                BorderColor3 = Color3.new(0, 0, 0),
                Size = UDim2.fromOffset(TextWidth + 24, 22),
                LayoutOrder = ButtonInfo.Order or 0,
                ZIndex = 9003,
                Parent = ButtonsHolder,
            })

            Library:AddToRegistry(ButtonOuter, { BorderColor3 = "Black" })

            local Button = Library:Create("TextButton", {
                BackgroundColor3 = InnerColor,
                BorderColor3 = BorderColor,
                BorderMode = Enum.BorderMode.Inset,
                Size = UDim2.new(1, 0, 1, 0),
                Font = Library.Font,
                TextSize = 14,
                Text = Text,
                TextColor3 = Library.FontColor,
                AutoButtonColor = false,
                ZIndex = 9004,
                Parent = ButtonOuter,
            })

            Library:AddToRegistry(Button, {
                BackgroundColor3 = Variant == "Secondary" and "BackgroundColor" or "MainColor",
                TextColor3 = "FontColor",
            })

            Button.MouseButton1Click:Connect(function()
                if Dialog.DisabledButtons and Dialog.DisabledButtons[ButtonIdx] then
                    return
                end

                if typeof(ButtonInfo.Callback) == "function" then
                    Library:SafeCallback(ButtonInfo.Callback)
                end

                if ButtonInfo.Dismiss ~= false then
                    Dialog:Dismiss()
                end
            end)

            Dialog.FooterButtons[ButtonIdx] = {
                Container = ButtonOuter,
                Button = Button,
                SetDisabled = function(self, Disabled)
                    Dialog.DisabledButtons = Dialog.DisabledButtons or {}
                    Dialog.DisabledButtons[ButtonIdx] = Disabled == true
                    Button.TextColor3 = Disabled and Library.DisabledTextColor or Library.FontColor
                end,
            }

            return Dialog.FooterButtons[ButtonIdx]
        end

        function Dialog:RemoveFooterButton(ButtonIdx)
            if Dialog.FooterButtons[ButtonIdx] then
                Dialog.FooterButtons[ButtonIdx].Container:Destroy()
                Dialog.FooterButtons[ButtonIdx] = nil
            end
        end

        function Dialog:SetButtonDisabled(ButtonIdx, Disabled)
            if Dialog.FooterButtons[ButtonIdx] then
                Dialog.FooterButtons[ButtonIdx]:SetDisabled(Disabled)
            end
        end

        Dialogues[Idx] = Dialog

        return Dialog
    end

    Library.Window = Window
    Library.WindowOuter = Outer
    Library.WindowInner = Inner
    LibraryMainOuterFrame = Outer

    if Library.IsMobile then
        local Camera = workspace.CurrentCamera

        if Camera then
            Library:GiveSignal(Camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
                if not Outer.Parent then
                    return
                end

                local Size = Library:GetViewportSize()
                local Height = math.clamp(Size.Y - 96, 220, 600)
                local FitScale = math.min((Size.X - 16) / Config.Size.X.Offset, (Size.Y - 16) / Height, 1)

                Outer.Size = UDim2.fromOffset(Config.Size.X.Offset, Height)
                Library:SetScale(math.max(FitScale, 0.5))
            end))
        end
    end

    if Config.AutoShow ~= false then
        Library:Toggle(true)
    end

    return Window
end
local NotifyContainers = {}

local function GetNotifyContainer(Side)
    if NotifyContainers[Side] then
        return NotifyContainers[Side]
    end

    local Container = Library:Create("Frame", {
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(Side == "Right" and 1 or 0, 1),
        Position = Side == "Right" and UDim2.new(1, -12, 1, -12) or UDim2.new(0, 12, 1, -12),
        Size = UDim2.fromOffset(230, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 1000,
        Parent = ScreenGui,
    })

    Library:AddScaleTarget(Container)

    Library:Create("UIListLayout", {
        Padding = UDim.new(0, 4),
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = Container,
    })

    NotifyContainers[Side] = Container

    return Container
end

function Library:Notify(...)
    local Data = {}
    local First = select(1, ...)

    if typeof(First) == "table" then
        Data.Title = First.Title and tostring(First.Title) or ""
        Data.Description = tostring(First.Description or "")
        Data.Time = tonumber(First.Time) or 5
        Data.SoundId = First.SoundId
    else
        Data.Title = ""
        Data.Description = tostring(First or "")

        local Second = select(2, ...)
        Data.Time = tonumber(Second) or 5
    end

    local Side = string.lower(Library.NotifySide) == "right" and "Right" or "Left"
    local Container = GetNotifyContainer(Side)

    local Width = 220
    local TextWidth = Width - 14
    local _, DescriptionHeight = Library:GetTextBounds(Data.Description, Library.Font, 14, Vector2.new(TextWidth, 1000))

    local HasTitle = Data.Title ~= ""
    local Height = DescriptionHeight + 10 + (HasTitle and 16 or 0)

    local Outer = Library:Create("Frame", {
        BackgroundColor3 = Color3.new(0, 0, 0),
        BorderColor3 = Color3.new(0, 0, 0),
        Size = UDim2.fromOffset(Width, Height),
        ZIndex = 1001,
        Parent = Container,
    })

    Library:AddToRegistry(Outer, { BorderColor3 = "Black" })

    local Inner = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor,
        BorderColor3 = Library.OutlineColor,
        BorderMode = Enum.BorderMode.Inset,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 1002,
        Parent = Outer,
    })

    Library:AddToRegistry(Inner, { BackgroundColor3 = "MainColor", BorderColor3 = "OutlineColor" })

    local Accent = Library:Create("Frame", {
        BackgroundColor3 = Library.AccentColor,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 2, 1, 0),
        ZIndex = 1003,
        Parent = Inner,
    })

    Library:AddToRegistry(Accent, { BackgroundColor3 = "AccentColor" })

    if HasTitle then
        Library:CreateLabel({
            Position = UDim2.fromOffset(8, 4),
            Size = UDim2.new(1, -16, 0, 14),
            TextSize = 14,
            Text = Data.Title,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 1003,
            Parent = Inner,
        })
    end

    local Description = Library:CreateLabel({
        Position = UDim2.fromOffset(8, HasTitle and 18 or 4),
        Size = UDim2.new(1, -16, 0, DescriptionHeight),
        TextSize = 14,
        Text = Data.Description,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextTransparency = 0.15,
        ZIndex = 1003,
        Parent = Inner,
    })

    Description.RichText = false

    if Data.SoundId then
        local Sound = Instance.new("Sound")
        Sound.SoundId = tostring(Data.SoundId)
        Sound.Volume = 1
        Sound.Parent = Inner
        Sound:Play()
    end

    task.delay(math.max(Data.Time, 1), function()
        if not Outer.Parent then
            return
        end

        local Fade = TweenService:Create(Outer, TweenInfo.new(0.2), { BackgroundTransparency = 1 })
        Fade.Completed:Connect(function()
            Outer:Destroy()
        end)
        Fade:Play()

        TweenService:Create(Inner, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
        TweenService:Create(Description, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
        TweenService:Create(Accent, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
    end)

    return Outer
end

function Library:SetNotifySide(Side)
    if typeof(Side) == "string" then
        Library.NotifySide = Side
    end
end

function Library:SetWatermarkVisibility(Visible)
    if Library.Watermark then
        Library.Watermark.Visible = Visible == true
    end
end

function Library:SetWatermark(Text)
    Text = tostring(Text or "")

    if not Library.Watermark then
        local Frame = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderMode = Enum.BorderMode.Inset,
            Position = UDim2.fromOffset(10, 10),
            Size = UDim2.fromOffset(0, 0),
            Visible = true,
            ZIndex = 900,
            Parent = ScreenGui,
        })

        Library:AddScaleTarget(Frame)
        Library:AddToRegistry(Frame, { BackgroundColor3 = "MainColor", BorderColor3 = "OutlineColor" })

        local Accent = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 2),
            ZIndex = 901,
            Parent = Frame,
        })

        Library:AddToRegistry(Accent, { BackgroundColor3 = "AccentColor" })

        local Label = Library:CreateLabel({
            Position = UDim2.fromOffset(5, 2),
            Size = UDim2.new(1, -10, 1, -4),
            TextSize = 14,
            Text = Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 901,
            Parent = Frame,
        })

        Library.Watermark = Frame
        Library.WatermarkText = Label
        Library:MakeDraggable(Frame)
    end

    local X, Y = Library:GetTextBounds(Text, Library.Font, 14)

    Library.Watermark.Size = UDim2.fromOffset(X + 15, Y + 10)
    Library.WatermarkText.Text = Text
    Library.Watermark.Visible = true
end

local function CreateKeybindFrame()
    if Library.KeybindFrame then
        return Library.KeybindFrame
    end

    local Frame = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor,
        BorderColor3 = Library.OutlineColor,
        BorderMode = Enum.BorderMode.Inset,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 10, 0.5, 0),
        Size = UDim2.fromOffset(210, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Visible = false,
        ZIndex = 910,
        Parent = ScreenGui,
    })

    Library:AddScaleTarget(Frame)
    Library:AddToRegistry(Frame, { BackgroundColor3 = "MainColor", BorderColor3 = "OutlineColor" })

    local Accent = Library:Create("Frame", {
        BackgroundColor3 = Library.AccentColor,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 2),
        ZIndex = 911,
        Parent = Frame,
    })

    Library:AddToRegistry(Accent, { BackgroundColor3 = "AccentColor" })

    local Header = Library:CreateLabel({
        Position = UDim2.fromOffset(5, 4),
        Size = UDim2.new(1, -10, 0, 16),
        TextSize = 14,
        Text = "Keybinds",
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 912,
        Parent = Frame,
    })

    local Container = Library:Create("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(5, 22),
        Size = UDim2.new(1, -10, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 912,
        Parent = Frame,
    })

    Library:Create("UIListLayout", {
        Padding = UDim.new(0, 2),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = Container,
    })

    Library:Create("UIPadding", {
        PaddingBottom = UDim.new(0, 4),
        Parent = Container,
    })

    Library.KeybindFrame = Frame
    Library.KeybindContainer = Container
    Library.KeybindRows = {}

    Library:MakeDraggable(Frame)

    return Frame
end

function Library:RefreshKeybinds()
    if Library.Unloaded then
        return
    end

    CreateKeybindFrame()

    for _, Row in next, Library.KeybindRows do
        Row:Destroy()
    end

    Library.KeybindRows = {}

    local Any = false

    for _, KeyPicker in next, KeyPickers do
        if not KeyPicker.NoUI and KeyPicker.Value and KeyPicker.Value ~= "None" then
            Any = true

            local Row = Library:Create("TextButton", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, IsMobile and 20 or 16),
                Font = Library.Font,
                TextSize = 14,
                Text = string.format("[%s] %s (%s)", tostring(KeyPicker.Value), tostring(KeyPicker.Text), tostring(KeyPicker.Mode)),
                TextColor3 = Library.FontColor,
                TextXAlignment = Enum.TextXAlignment.Left,
                AutoButtonColor = false,
                ZIndex = 913,
                Parent = Library.KeybindContainer,
            })

            Library:AddToRegistry(Row, { TextColor3 = "FontColor" })

            if KeyPicker.Owner and KeyPicker.Owner.Type == "Toggle" then
                Row.MouseButton1Click:Connect(function()
                    KeyPicker.Owner:SetValue(not KeyPicker.Owner.Value)
                    KeyPicker.Toggled = KeyPicker.Owner.Value
                    Library:RefreshKeybinds()
                end)
            end

            table.insert(Library.KeybindRows, Row)
        end
    end

    Library.KeybindFrame.Visible = Any and Library.Toggled
end

function Library:Toggle(Toggling)
    local Value

    if Toggling == nil then
        Value = not Library.Toggled
    else
        Value = Toggling == true
    end

    if not Library.WindowOuter then
        if Library.WindowConfig and not Library.WindowRetried then
            Library.WindowRetried = true
            pcall(Library.CreateWindow, Library, Library.WindowConfig)
        end

        if not Library.WindowOuter then
            Library.Toggled = false

            warn("[ReworkedLinoria] The UI could not be created. Check the console for the original error.")

            return
        end
    end

    Library.Toggled = Value
    Library.WindowOuter.Visible = Value

    if Library.KeybindFrame then
        Library.KeybindFrame.Visible = Value and #(Library.KeybindRows or {}) > 0
    end

    if not Value then
        Library:CloseAllDropdowns()
    end
end

if Library.IsMobile then
    local function CreateMobileButton(Text, YOffset)
        local Outer = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderColor3 = Color3.new(0, 0, 0),
            Position = UDim2.new(0, 10, 0, 10 + YOffset),
            Size = UDim2.new(0, 92, 0, 30),
            ZIndex = 200,
            Parent = ScreenGui,
        })

        local Inner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.AccentColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 201,
            Parent = Outer,
        })

        Library:AddToRegistry(Inner, {
            BackgroundColor3 = "MainColor",
            BorderColor3 = "AccentColor",
        })

        local Button = Library:Create("TextButton", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 1, 0),
            Font = Library.Font,
            Text = Text,
            TextSize = 14,
            TextColor3 = Library.FontColor,
            TextXAlignment = Enum.TextXAlignment.Center,
            AutoButtonColor = false,
            ZIndex = 202,
            Parent = Inner,
        })

        Library:AddToRegistry(Button, { TextColor3 = "FontColor" })

        Library:MakeDraggableUsingParent(Button, Outer, 0, false)

        return Outer, Button
    end

    local ToggleOuter, ToggleButton = CreateMobileButton("Toggle UI", 0)
    local LockOuter, LockButton = CreateMobileButton("Lock UI", 34)

    Library.MobileButton = ToggleButton
    Library.MobileButtonFrame = ToggleOuter
    Library.LockButton = LockButton
    Library.LockButtonFrame = LockOuter

    Library:ConnectTap(ToggleButton, function()
        Library:Toggle()
    end)

    Library:ConnectTap(LockButton, function()
        Library.CantDragForced = not Library.CantDragForced
        LockButton.Text = Library.CantDragForced and "Unlock UI" or "Lock UI"
    end)
end

Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
    if Input.UserInputType ~= Enum.UserInputType.Keyboard then
        return
    end

    if Input.KeyCode == Library.ToggleKeybind or Input.KeyCode == Enum.KeyCode.RightControl then
        Library:Toggle()
    end
end))

local RainbowStep = 0
local Hue = 0

Library.CurrentRainbowHue = 0
Library.CurrentRainbowColor = Color3.fromHSV(0, 0.8, 1)

Library:GiveSignal(RunService.Heartbeat:Connect(function(Delta)
    if Library.Unloaded then
        return
    end

    RainbowStep = RainbowStep + Delta

    if RainbowStep >= (1 / 30) then
        RainbowStep = 0
        Hue = Hue + (1 / 400)

        if Hue > 1 then
            Hue = 0
        end

        Library.CurrentRainbowHue = Hue
        Library.CurrentRainbowColor = Color3.fromHSV(Hue, 0.8, 1)
    end
end))

local function RefreshPlayerDropdowns()
    for _, Dropdown in next, Options do
        if Dropdown.Type == "Dropdown" and Dropdown.SpecialType == "Player" then
            Dropdown:SetValues(GetPlayers(Dropdown.ExcludeLocalPlayer, Dropdown.ReturnInstanceInstead == true))
        end
    end
end

local function RefreshTeamDropdowns()
    for _, Dropdown in next, Options do
        if Dropdown.Type == "Dropdown" and Dropdown.SpecialType == "Team" then
            Dropdown:SetValues(GetTeams(Dropdown.ReturnInstanceInstead == true))
        end
    end
end

Library:GiveSignal(Players.PlayerAdded:Connect(RefreshPlayerDropdowns))
Library:GiveSignal(Players.PlayerRemoving:Connect(RefreshPlayerDropdowns))

Library:GiveSignal(Teams.ChildAdded:Connect(RefreshTeamDropdowns))
Library:GiveSignal(Teams.ChildRemoved:Connect(RefreshTeamDropdowns))

getgenv().ReworkedLinoria = Library
getgenv().Linoria = Library

if getgenv().skip_getgenv_linoria ~= true then
    getgenv().Library = Library
end

return Library
