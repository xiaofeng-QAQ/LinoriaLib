local cloneref = cloneref or clonereference or function(Instance) return Instance end

local HttpService = cloneref(game:GetService("HttpService"))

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

local SaveManager = {}
SaveManager.Folder = "ReworkedLinoria"
SaveManager.SubFolder = ""
SaveManager.Library = nil
SaveManager.Ignore = {}
SaveManager.UseLoadingOrder = false
SaveManager.LoadingOrder = {}

local function GetLibrary()
    return SaveManager.Library or getgenv().Linoria
end

SaveManager.Parser = {
    Toggle = {
        Save = function(Idx, Object)
            return { type = "Toggle", idx = Idx, value = Object.Value }
        end,
        Load = function(Idx, Data)
            local Library = GetLibrary()
            local Object = Library and Library.Toggles[Idx]

            if Object and Object.Value ~= Data.value then
                Object:SetValue(Data.value)
            end
        end,
    },

    Slider = {
        Save = function(Idx, Object)
            return { type = "Slider", idx = Idx, value = tostring(Object.Value) }
        end,
        Load = function(Idx, Data)
            local Library = GetLibrary()
            local Object = Library and Library.Options[Idx]

            if Object and tostring(Object.Value) ~= tostring(Data.value) then
                Object:SetValue(Data.value)
            end
        end,
    },

    Dropdown = {
        Save = function(Idx, Object)
            return { type = "Dropdown", idx = Idx, value = Object.Value, multi = Object.Multi }
        end,
        Load = function(Idx, Data)
            local Library = GetLibrary()
            local Object = Library and Library.Options[Idx]

            if Object then
                Object:SetValue(Data.value)
            end
        end,
    },

    ColorPicker = {
        Save = function(Idx, Object)
            return {
                type = "ColorPicker",
                idx = Idx,
                value = Object.Value:ToHex(),
                transparency = Object.Transparency,
            }
        end,
        Load = function(Idx, Data)
            local Library = GetLibrary()
            local Object = Library and Library.Options[Idx]

            if Object and typeof(Data.value) == "string" then
                Object:SetValueRGB(Color3.fromHex(Data.value), Data.transparency)
            end
        end,
    },

    KeyPicker = {
        Save = function(Idx, Object)
            return {
                type = "KeyPicker",
                idx = Idx,
                mode = Object.Mode,
                key = Object.Value,
            }
        end,
        Load = function(Idx, Data)
            local Library = GetLibrary()
            local Object = Library and Library.Options[Idx]

            if Object then
                Object:SetValue({ Data.key, Data.mode })
            end
        end,
    },

    Input = {
        Save = function(Idx, Object)
            return { type = "Input", idx = Idx, text = Object.Value }
        end,
        Load = function(Idx, Data)
            local Library = GetLibrary()
            local Object = Library and Library.Options[Idx]

            if Object and typeof(Data.text) == "string" then
                Object:SetValue(Data.text)
            end
        end,
    },
}

function SaveManager:SetLibrary(Library)
    self.Library = Library

    if Library then
        Library.SaveManager = self
    end
end

function SaveManager:SetLoadingOrder(Enabled, Order)
    self.UseLoadingOrder = Enabled == true

    if typeof(Order) == "table" then
        self.LoadingOrder = Order
    end
end

function SaveManager:SetIgnoreIndexes(List)
    for _, Key in next, List or {} do
        self.Ignore[Key] = true
    end
end

function SaveManager:IgnoreThemeSettings()
    self:SetIgnoreIndexes({
        "BackgroundColor",
        "MainColor",
        "AccentColor",
        "OutlineColor",
        "FontColor",
        "VideoLink",
        "ThemeManager_ThemeList",
        "ThemeManager_CustomThemeList",
        "ThemeManager_CustomThemeName",
    })
end

function SaveManager:CheckSubFolder(Create)
    if typeof(self.SubFolder) ~= "string" or self.SubFolder == "" then
        return false
    end

    if Create == true then
        local Path = self.Folder .. "/settings/" .. self.SubFolder

        if not SafeIsFolder(Path) then
            SafeMakeFolder(Path)
        end
    end

    return true
end

function SaveManager:GetPaths()
    local Paths = {}
    local Parts = string.split(self.Folder, "/")
    local Traversed = ""

    for Index = 1, #Parts do
        Traversed = Traversed == "" and Parts[Index] or (Traversed .. "/" .. Parts[Index])

        if not table.find(Paths, Traversed) then
            table.insert(Paths, Traversed)
        end
    end

    if not table.find(Paths, self.Folder .. "/themes") then
        table.insert(Paths, self.Folder .. "/themes")
    end

    if not table.find(Paths, self.Folder .. "/settings") then
        table.insert(Paths, self.Folder .. "/settings")
    end

    if self:CheckSubFolder(false) then
        local SubFolderPath = self.Folder .. "/settings/" .. self.SubFolder
        local SubParts = string.split(SubFolderPath, "/")
        local SubTraversed = ""

        for Index = 1, #SubParts do
            SubTraversed = SubTraversed == "" and SubParts[Index] or (SubTraversed .. "/" .. SubParts[Index])

            if not table.find(Paths, SubTraversed) then
                table.insert(Paths, SubTraversed)
            end
        end
    end

    return Paths
end

function SaveManager:BuildFolderTree()
    for _, Path in next, self:GetPaths() do
        if not SafeIsFolder(Path) then
            SafeMakeFolder(Path)
        end
    end
end

function SaveManager:CheckFolderTree()
    if SafeIsFolder(self.Folder) then
        return
    end

    self:BuildFolderTree()
    task.wait(0.1)
end

function SaveManager:SetFolder(Folder)
    self.Folder = Folder
    self:BuildFolderTree()
end

function SaveManager:SetSubFolder(Folder)
    self.SubFolder = Folder
    self:BuildFolderTree()
end

function SaveManager:GetConfigPath(Name)
    local Path = self.Folder .. "/settings/" .. Name .. ".json"

    if self:CheckSubFolder(true) then
        Path = self.Folder .. "/settings/" .. self.SubFolder .. "/" .. Name .. ".json"
    end

    return Path
end

function SaveManager:GetAutoloadPath()
    local Path = self.Folder .. "/settings/autoload.txt"

    if self:CheckSubFolder(true) then
        Path = self.Folder .. "/settings/" .. self.SubFolder .. "/autoload.txt"
    end

    return Path
end

function SaveManager:Save(Name)
    if not Name or Name == "" then
        return false, "no config file is selected"
    end

    self:CheckFolderTree()

    local Library = GetLibrary()

    if not Library then
        return false, "library is not set"
    end

    local Path = self:GetConfigPath(Name)
    local Data = { objects = {} }

    for Idx, Toggle in next, Library.Toggles do
        if Toggle.Type and self.Parser[Toggle.Type] and not self.Ignore[Idx] then
            table.insert(Data.objects, self.Parser[Toggle.Type].Save(Idx, Toggle))
        end
    end

    for Idx, Option in next, Library.Options do
        if Option.Type and self.Parser[Option.Type] and not self.Ignore[Idx] then
            table.insert(Data.objects, self.Parser[Option.Type].Save(Idx, Option))
        end
    end

    local Success, Encoded = pcall(HttpService.JSONEncode, HttpService, Data)

    if not Success then
        return false, "failed to encode data"
    end

    if not SafeWriteFile(Path, Encoded) then
        return false, "failed to write file"
    end

    return true
end

function SaveManager:Load(Name)
    if not Name or Name == "" then
        return false, "no config file is selected"
    end

    self:CheckFolderTree()

    local Path = self:GetConfigPath(Name)

    if not SafeIsFile(Path) then
        return false, "invalid file"
    end

    local Content = SafeReadFile(Path)

    if not Content then
        return false, "failed to read file"
    end

    local Success, Decoded = pcall(HttpService.JSONDecode, HttpService, Content)

    if not Success or typeof(Decoded) ~= "table" or typeof(Decoded.objects) ~= "table" then
        return false, "decode error"
    end

    if self.UseLoadingOrder and typeof(self.LoadingOrder) == "table" then
        table.sort(Decoded.objects, function(A, B)
            local AIndex = table.find(self.LoadingOrder, A.type) or math.huge
            local BIndex = table.find(self.LoadingOrder, B.type) or math.huge

            return AIndex < BIndex
        end)
    end

    for _, Option in next, Decoded.objects do
        if Option.type and self.Parser[Option.type] and not self.Ignore[Option.idx] then
            task.spawn(self.Parser[Option.type].Load, Option.idx, Option)
        end
    end

    return true
end

function SaveManager:Delete(Name)
    if not Name or Name == "" then
        return false, "no config file is selected"
    end

    local Path = self:GetConfigPath(Name)

    if not SafeIsFile(Path) then
        return false, "invalid file"
    end

    if not SafeDeleteFile(Path) then
        return false, "delete file error"
    end

    return true
end

function SaveManager:RefreshConfigList()
    self:CheckFolderTree()

    local Folder = self:CheckSubFolder(true) and (self.Folder .. "/settings/" .. self.SubFolder) or (self.Folder .. "/settings")
    local Files = SafeListFiles(Folder)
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

function SaveManager:GetAutoloadConfig()
    self:CheckFolderTree()

    local Path = self:GetAutoloadPath()

    if SafeIsFile(Path) then
        local Content = SafeReadFile(Path)

        if not Content then
            return "none"
        end

        Content = tostring(Content)

        if Content == "" then
            return "none"
        end

        return Content
    end

    return "none"
end

function SaveManager:LoadAutoloadConfig()
    self:CheckFolderTree()

    local Path = self:GetAutoloadPath()

    if not SafeIsFile(Path) then
        return false
    end

    local Name = SafeReadFile(Path)

    if not Name then
        if self.Library then
            self.Library:Notify("Failed to load autoload config: read file error")
        end

        return false
    end

    local Success, Error = self:Load(tostring(Name))

    if not Success then
        if self.Library then
            self.Library:Notify("Failed to load autoload config: " .. tostring(Error))
        end

        return false
    end

    if self.Library then
        self.Library:Notify(string.format("Auto loaded config %q", tostring(Name)))
    end

    return true
end

function SaveManager:SaveAutoloadConfig(Name)
    self:CheckFolderTree()

    if not Name or Name == "" then
        return false, "invalid config name"
    end

    if not SafeWriteFile(self:GetAutoloadPath(), Name) then
        return false, "write file error"
    end

    return true
end

function SaveManager:DeleteAutoLoadConfig()
    self:CheckFolderTree()

    if not SafeDeleteFile(self:GetAutoloadPath()) then
        return false, "delete file error"
    end

    return true
end

function SaveManager:BuildConfigSection(Tab)
    assert(self.Library, "SaveManager:BuildConfigSection -> Set SaveManager.Library first")

    local Section = Tab:AddRightGroupbox("Configuration")

    Section:AddInput("SaveManager_ConfigName", { Text = "Config name" })

    Section:AddButton("Create config", function()
        local Name = self.Library.Options.SaveManager_ConfigName.Value

        if string.gsub(Name, " ", "") == "" then
            self.Library:Notify("Invalid config name (empty)", 2)
            return
        end

        local Success, Error = self:Save(Name)

        if not Success then
            self.Library:Notify("Failed to create config: " .. tostring(Error))
            return
        end

        self.Library:Notify(string.format("Created config %q", Name))
        self.Library.Options.SaveManager_ConfigList:SetValues(self:RefreshConfigList())
        self.Library.Options.SaveManager_ConfigList:SetValue(nil)
    end)

    Section:AddDivider()

    Section:AddDropdown("SaveManager_ConfigList", {
        Text = "Config list",
        Values = self:RefreshConfigList(),
        AllowNull = true,
    })

    Section:AddButton("Load config", function()
        local Name = self.Library.Options.SaveManager_ConfigList.Value
        local Success, Error = self:Load(Name)

        if not Success then
            self.Library:Notify("Failed to load config: " .. tostring(Error))
            return
        end

        self.Library:Notify(string.format("Loaded config %q", tostring(Name)))
    end)

    Section:AddButton("Overwrite config", function()
        local Name = self.Library.Options.SaveManager_ConfigList.Value
        local Success, Error = self:Save(Name)

        if not Success then
            self.Library:Notify("Failed to overwrite config: " .. tostring(Error))
            return
        end

        self.Library:Notify(string.format("Overwrote config %q", tostring(Name)))
    end)

    Section:AddButton("Delete config", function()
        local Name = self.Library.Options.SaveManager_ConfigList.Value
        local Success, Error = self:Delete(Name)

        if not Success then
            self.Library:Notify("Failed to delete config: " .. tostring(Error))
            return
        end

        self.Library:Notify(string.format("Deleted config %q", tostring(Name)))
        self.Library.Options.SaveManager_ConfigList:SetValues(self:RefreshConfigList())
        self.Library.Options.SaveManager_ConfigList:SetValue(nil)
    end)

    Section:AddButton("Refresh list", function()
        self.Library.Options.SaveManager_ConfigList:SetValues(self:RefreshConfigList())
        self.Library.Options.SaveManager_ConfigList:SetValue(nil)
    end)

    Section:AddButton("Set as autoload", function()
        local Name = self.Library.Options.SaveManager_ConfigList.Value
        local Success, Error = self:SaveAutoloadConfig(Name)

        if not Success then
            self.Library:Notify("Failed to set autoload config: " .. tostring(Error))
            return
        end

        self.Library:Notify(string.format("Set %q to auto load", tostring(Name)))
        self.AutoloadLabel:SetText("Current autoload config: " .. tostring(Name))
    end)

    Section:AddButton("Reset autoload", function()
        local Success, Error = self:DeleteAutoLoadConfig()

        if not Success then
            self.Library:Notify("Failed to set autoload config: " .. tostring(Error))
            return
        end

        self.Library:Notify("Set autoload to none")
        self.AutoloadLabel:SetText("Current autoload config: none")
    end)

    self.AutoloadLabel = Section:AddLabel("Current autoload config: " .. self:GetAutoloadConfig(), true)

    self:SetIgnoreIndexes({ "SaveManager_ConfigList", "SaveManager_ConfigName" })
end

SaveManager:BuildFolderTree()

getgenv().ReworkedSaveManager = SaveManager

return SaveManager
