local cloneref = cloneref or clonereference or function(Instance) return Instance end

local HttpService = cloneref(game:GetService("HttpService"))
local getassetfunc = getcustomasset or getsynasset

local function SafeIsFolder(Path)
    if typeof(isfolder) ~= "function" then
        return false
    end

    local Success, Result = pcall(isfolder, Path)
    return Success and Result == true
end

local function SafeIsFile(Path)
    if typeof(isfile) ~= "function" then
        return false
    end

    local Success, Result = pcall(isfile, Path)
    return Success and Result == true
end

local function SafeMakeFolder(Path)
    if typeof(makefolder) ~= "function" then
        return false
    end

    local Success = pcall(makefolder, Path)
    return Success
end

local function SafeWriteFile(Path, Content)
    if typeof(writefile) ~= "function" then
        return false
    end

    local Success = pcall(writefile, Path, Content)
    return Success
end

local function SafeReadFile(Path)
    if typeof(readfile) ~= "function" then
        return nil
    end

    local Success, Content = pcall(readfile, Path)

    if not Success then
        return nil
    end

    return Content
end

local function SafeDeleteFile(Path)
    if typeof(delfile) ~= "function" then
        return false
    end

    local Success = pcall(delfile, Path)
    return Success
end

local function SafeListFiles(Path)
    if typeof(listfiles) ~= "function" then
        return {}
    end

    local Success, Result = pcall(listfiles, Path)

    if not Success or typeof(Result) ~= "table" then
        return {}
    end

    return Result
end

local function GetFileName(Path)
    local Position = string.find(Path, ".json", 1, true)

    if not Position then
        return nil
    end

    local Start = Position
    local Character = string.sub(Path, Position, Position)

    while Character ~= "/" and Character ~= "\\" and Character ~= "" do
        Position = Position - 1
        Character = string.sub(Path, Position, Position)
    end

    if Character == "/" or Character == "\\" then
        return string.sub(Path, Position + 1, Start - 1)
    end

    return nil
end

local ThemeManager = {}
ThemeManager.Folder = "ReworkedLinoria"
ThemeManager.Library = nil
ThemeManager.DefaultTheme = "Default"
ThemeManager.ThemeFields = { "FontColor", "MainColor", "AccentColor", "BackgroundColor", "OutlineColor", "VideoLink" }

ThemeManager.BuiltInThemes = {
    ["Default"] = { 1, { FontColor = "ffffff", MainColor = "1c1c1c", AccentColor = "0055ff", BackgroundColor = "141414", OutlineColor = "323232" } },
    ["BBot"] = { 2, { FontColor = "ffffff", MainColor = "1e1e1e", AccentColor = "7e48a3", BackgroundColor = "232323", OutlineColor = "141414" } },
    ["Fatality"] = { 3, { FontColor = "ffffff", MainColor = "1e1842", AccentColor = "c50754", BackgroundColor = "191335", OutlineColor = "3c355d" } },
    ["Jester"] = { 4, { FontColor = "ffffff", MainColor = "242424", AccentColor = "db4467", BackgroundColor = "1c1c1c", OutlineColor = "373737" } },
    ["Mint"] = { 5, { FontColor = "ffffff", MainColor = "242424", AccentColor = "3db488", BackgroundColor = "1c1c1c", OutlineColor = "373737" } },
    ["Tokyo Night"] = { 6, { FontColor = "ffffff", MainColor = "191925", AccentColor = "6759b3", BackgroundColor = "16161f", OutlineColor = "323232" } },
    ["Ubuntu"] = { 7, { FontColor = "ffffff", MainColor = "3e3e3e", AccentColor = "e2581e", BackgroundColor = "323232", OutlineColor = "191919" } },
    ["Quartz"] = { 8, { FontColor = "ffffff", MainColor = "232330", AccentColor = "426e87", BackgroundColor = "1d1b26", OutlineColor = "27232f" } },
    ["Nord"] = { 9, { FontColor = "eceff4", MainColor = "3b4252", AccentColor = "88c0d0", BackgroundColor = "2e3440", OutlineColor = "4c566a" } },
    ["Dracula"] = { 10, { FontColor = "f8f8f2", MainColor = "44475a", AccentColor = "ff79c6", BackgroundColor = "282a36", OutlineColor = "6272a4" } },
    ["Monokai"] = { 11, { FontColor = "f8f8f2", MainColor = "272822", AccentColor = "f92672", BackgroundColor = "1e1f1c", OutlineColor = "49483e" } },
    ["Gruvbox"] = { 12, { FontColor = "ebdbb2", MainColor = "3c3836", AccentColor = "fabd2f", BackgroundColor = "282828", OutlineColor = "504945" } },
    ["Catppuccin"] = { 13, { FontColor = "cdd6f4", MainColor = "1e1e2e", AccentColor = "cba6f7", BackgroundColor = "181825", OutlineColor = "313244" } },
    ["Rose Pine"] = { 14, { FontColor = "e0def4", MainColor = "26233a", AccentColor = "eb6f92", BackgroundColor = "191724", OutlineColor = "403d52" } },
}

function ThemeManager:SetLibrary(Library)
    self.Library = Library

    if Library then
        Library.ThemeManager = self
    end
end

function ThemeManager:GetPaths()
    local Paths = {}
    local Parts = string.split(self.Folder, "/")
    local Traversed = ""

    for Index = 1, #Parts do
        Traversed = Traversed == "" and Parts[Index] or (Traversed .. "/" .. Parts[Index])

        if not table.find(Paths, Traversed) then
            table.insert(Paths, Traversed)
        end
    end

    local ThemesPath = self.Folder .. "/themes"

    if not table.find(Paths, ThemesPath) then
        table.insert(Paths, ThemesPath)
    end

    return Paths
end

function ThemeManager:BuildFolderTree()
    for _, Path in next, self:GetPaths() do
        if not SafeIsFolder(Path) then
            SafeMakeFolder(Path)
        end
    end
end

function ThemeManager:CheckFolderTree()
    if SafeIsFolder(self.Folder) then
        return
    end

    self:BuildFolderTree()
    task.wait(0.1)
end

function ThemeManager:SetFolder(Folder)
    self.Folder = Folder
    self:BuildFolderTree()
end

function ThemeManager:ApplyBackgroundVideo(VideoLink)
    if typeof(VideoLink) ~= "string" then
        return
    end

    if not (getassetfunc and typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function") then
        return
    end

    local Library = self.Library

    if not Library or not Library.InnerVideoBackground then
        return
    end

    local VideoInstance = Library.InnerVideoBackground

    if VideoLink == "" then
        VideoInstance.Video = ""
        VideoInstance.Visible = false
        return
    end

    local Extension = string.match(VideoLink, ".*/(.-)$")

    if not Extension or #Extension <= 5 or string.sub(Extension, -5) ~= ".webm" then
        return
    end

    local Domain = string.match(VideoLink, "^https?://([^/]+)") or "video"
    local FileName = string.gsub(Domain .. string.sub(Extension, 1, -6), "[^%w%-%._]", "_")
    local VideoFile = self.Folder .. "/themes/" .. FileName .. ".webm"

    if not SafeIsFile(VideoFile) then
        return
    end

    local Asset = getassetfunc(VideoFile)

    if not Asset then
        return
    end

    VideoInstance.Video = Asset
    VideoInstance.Visible = true
    VideoInstance:Play()
end

function ThemeManager:ApplyTheme(ThemeName)
    local CustomTheme = self:GetCustomTheme(ThemeName)
    local BuiltIn = self.BuiltInThemes[ThemeName]
    local Data = CustomTheme or BuiltIn

    if not Data then
        return
    end

    local Library = self.Library

    if not Library then
        return
    end

    if Library.InnerVideoBackground then
        Library.InnerVideoBackground.Visible = false
    end

    local Scheme = CustomTheme or Data[2]

    for Field, Color in next, Scheme do
        if Field == "VideoLink" then
            Library[Field] = Color

            if Library.Options[Field] then
                Library.Options[Field]:SetValue(Color)
            end

            self:ApplyBackgroundVideo(Color)
        else
            Library[Field] = Color3.fromHex(Color)

            if Library.Options[Field] then
                Library.Options[Field]:SetValueRGB(Color3.fromHex(Color))
            end
        end
    end

    self:ThemeUpdate()
end

function ThemeManager:ThemeUpdate()
    local Library = self.Library

    if not Library then
        return
    end

    if Library.InnerVideoBackground then
        Library.InnerVideoBackground.Visible = false
    end

    for _, Field in next, self.ThemeFields do
        if Library.Options[Field] then
            Library[Field] = Library.Options[Field].Value

            if Field == "VideoLink" then
                self:ApplyBackgroundVideo(Library.Options[Field].Value)
            end
        end
    end

    Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)
    Library:UpdateColorsUsingRegistry()
end

function ThemeManager:GetCustomTheme(Name)
    if not Name or Name == "" then
        return nil
    end

    local Path = self.Folder .. "/themes/" .. Name .. ".json"

    if not SafeIsFile(Path) then
        return nil
    end

    local Content = SafeReadFile(Path)

    if not Content then
        return nil
    end

    local Success, Decoded = pcall(HttpService.JSONDecode, HttpService, Content)

    if not Success or typeof(Decoded) ~= "table" then
        return nil
    end

    return Decoded
end

function ThemeManager:LoadDefault()
    local Theme = self.DefaultTheme
    local Path = self.Folder .. "/themes/default.txt"

    if SafeIsFile(Path) then
        local Content = SafeReadFile(Path)

        if Content then
            Content = tostring(Content)

            if self.BuiltInThemes[Content] or self:GetCustomTheme(Content) then
                Theme = Content
            end
        end
    end

    if self.Library and self.Library.Options.ThemeManager_ThemeList then
        if self.BuiltInThemes[Theme] then
            self.Library.Options.ThemeManager_ThemeList:SetValue(Theme)
        else
            self:ApplyTheme(Theme)
        end
    else
        self:ApplyTheme(Theme)
    end
end

function ThemeManager:SaveDefault(Theme)
    self:CheckFolderTree()

    if not Theme or Theme == "" then
        return false
    end

    return SafeWriteFile(self.Folder .. "/themes/default.txt", Theme)
end

function ThemeManager:SaveCustomTheme(Name)
    if not Name or string.gsub(Name, " ", "") == "" then
        if self.Library then
            self.Library:Notify("Invalid file name for theme (empty)", 3)
        end

        return false
    end

    local Theme = {}

    for _, Field in next, self.ThemeFields do
        if Field == "VideoLink" then
            Theme[Field] = self.Library.Options[Field] and self.Library.Options[Field].Value or ""
        else
            Theme[Field] = self.Library.Options[Field].Value:ToHex()
        end
    end

    local Success, Encoded = pcall(HttpService.JSONEncode, HttpService, Theme)

    if not Success then
        return false
    end

    return SafeWriteFile(self.Folder .. "/themes/" .. Name .. ".json", Encoded)
end

function ThemeManager:Delete(Name)
    if not Name or Name == "" then
        return false, "no theme file is selected"
    end

    local Path = self.Folder .. "/themes/" .. Name .. ".json"

    if not SafeIsFile(Path) then
        return false, "invalid file"
    end

    if not SafeDeleteFile(Path) then
        return false, "delete file error"
    end

    return true
end

function ThemeManager:ReloadCustomThemes()
    self:CheckFolderTree()

    local Files = SafeListFiles(self.Folder .. "/themes")
    local Out = {}

    for _, Path in next, Files do
        if string.sub(Path, -5) == ".json" then
            local Name = GetFileName(Path)

            if Name then
                table.insert(Out, Name)
            end
        end
    end

    table.sort(Out)

    return Out
end

function ThemeManager:CreateThemeManager(Groupbox)
    assert(self.Library, "ThemeManager:CreateThemeManager -> Set ThemeManager.Library first")

    local Library = self.Library

    Groupbox:AddLabel("Background color"):AddColorPicker("BackgroundColor", { Default = Library.BackgroundColor })
    Groupbox:AddLabel("Main color"):AddColorPicker("MainColor", { Default = Library.MainColor })
    Groupbox:AddLabel("Accent color"):AddColorPicker("AccentColor", { Default = Library.AccentColor })
    Groupbox:AddLabel("Outline color"):AddColorPicker("OutlineColor", { Default = Library.OutlineColor })
    Groupbox:AddLabel("Font color"):AddColorPicker("FontColor", { Default = Library.FontColor })
    Groupbox:AddInput("VideoLink", { Text = ".webm Video Background (Link)", Default = Library.VideoLink })

    local ThemesArray = {}

    for Name in next, self.BuiltInThemes do
        table.insert(ThemesArray, Name)
    end

    table.sort(ThemesArray, function(A, B)
        return self.BuiltInThemes[A][1] < self.BuiltInThemes[B][1]
    end)

    Groupbox:AddDivider()

    Groupbox:AddDropdown("ThemeManager_ThemeList", { Text = "Theme list", Values = ThemesArray, Default = 1 })
    Groupbox:AddButton("Set as default", function()
        local Theme = Library.Options.ThemeManager_ThemeList.Value
        self:SaveDefault(Theme)
        Library:Notify(string.format("Set default theme to %q", tostring(Theme)))
    end)

    Library.Options.ThemeManager_ThemeList:OnChanged(function()
        self:ApplyTheme(Library.Options.ThemeManager_ThemeList.Value)
    end)

    Groupbox:AddDivider()

    Groupbox:AddInput("ThemeManager_CustomThemeName", { Text = "Custom theme name" })
    Groupbox:AddButton("Create theme", function()
        local Name = Library.Options.ThemeManager_CustomThemeName.Value

        if string.gsub(Name, " ", "") == "" then
            Library:Notify("Invalid theme name (empty)", 2)
            return
        end

        if not self:SaveCustomTheme(Name) then
            Library:Notify("Failed to create theme: write file error")
            return
        end

        Library:Notify(string.format("Created theme %q", Name))
        Library.Options.ThemeManager_CustomThemeList:SetValues(self:ReloadCustomThemes())
        Library.Options.ThemeManager_CustomThemeList:SetValue(nil)
    end)

    Groupbox:AddDivider()

    Groupbox:AddDropdown("ThemeManager_CustomThemeList", {
        Text = "Custom themes",
        Values = self:ReloadCustomThemes(),
        AllowNull = true,
        Default = 1,
    })

    Groupbox:AddButton("Load theme", function()
        local Name = Library.Options.ThemeManager_CustomThemeList.Value
        self:ApplyTheme(Name)
        Library:Notify(string.format("Loaded theme %q", tostring(Name)))
    end)

    Groupbox:AddButton("Overwrite theme", function()
        local Name = Library.Options.ThemeManager_CustomThemeList.Value

        if not self:SaveCustomTheme(Name) then
            Library:Notify("Failed to overwrite theme: write file error")
            return
        end

        Library:Notify(string.format("Overwrote theme %q", tostring(Name)))
    end)

    Groupbox:AddButton("Delete theme", function()
        local Name = Library.Options.ThemeManager_CustomThemeList.Value
        local Success, Error = self:Delete(Name)

        if not Success then
            Library:Notify("Failed to delete theme: " .. tostring(Error))
            return
        end

        Library:Notify(string.format("Deleted theme %q", tostring(Name)))
        Library.Options.ThemeManager_CustomThemeList:SetValues(self:ReloadCustomThemes())
        Library.Options.ThemeManager_CustomThemeList:SetValue(nil)
    end)

    Groupbox:AddButton("Refresh list", function()
        Library.Options.ThemeManager_CustomThemeList:SetValues(self:ReloadCustomThemes())
        Library.Options.ThemeManager_CustomThemeList:SetValue(nil)
    end)

    Groupbox:AddButton("Set as default", function()
        local Name = Library.Options.ThemeManager_CustomThemeList.Value

        if Name and Name ~= "" then
            self:SaveDefault(Name)
            Library:Notify(string.format("Set default theme to %q", tostring(Name)))
        end
    end)

    Groupbox:AddButton("Reset default", function()
        if not SafeDeleteFile(self.Folder .. "/themes/default.txt") then
            Library:Notify("Failed to reset default: delete file error")
            return
        end

        Library:Notify("Set default theme to nothing")
        Library.Options.ThemeManager_CustomThemeList:SetValues(self:ReloadCustomThemes())
        Library.Options.ThemeManager_CustomThemeList:SetValue(nil)
    end)

    self:LoadDefault()

    local function UpdateTheme()
        self:ThemeUpdate()
    end

    for _, Field in next, self.ThemeFields do
        if Field ~= "VideoLink" and Library.Options[Field] and Library.Options[Field].OnChanged then
            Library.Options[Field]:OnChanged(UpdateTheme)
        end
    end
end

function ThemeManager:CreateGroupBox(Tab)
    assert(self.Library, "ThemeManager:CreateGroupBox -> Set ThemeManager.Library first")

    return Tab:AddLeftGroupbox("Themes")
end

function ThemeManager:ApplyToTab(Tab)
    local Groupbox = self:CreateGroupBox(Tab)
    self:CreateThemeManager(Groupbox)
end

function ThemeManager:ApplyToGroupbox(Groupbox)
    self:CreateThemeManager(Groupbox)
end

ThemeManager:BuildFolderTree()

getgenv().ReworkedThemeManager = ThemeManager

return ThemeManager
