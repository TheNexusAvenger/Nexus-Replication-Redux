--Loads a command in Nexus Admin to view the dumped objects.
--Must be set up on the client and server.
--!strict

local TEXT_TYPE_TO_COLOR = {
    PRINT = Color3.fromRGB(255, 255, 255),
    WARN = Color3.fromRGB(255, 153, 0),
    IGNORE = Color3.fromRGB(178, 178, 178),
}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local DumpObjects = require(script.Parent.DumpObjects)

local NexusAdminIntegration = {}



--[[
Loads the Nexus Admin helper commands.
--]]
function NexusAdminIntegration.Load(): ()
    task.spawn(function()
        --Get the Nexus Admin module.
        local Service = (RunService:IsClient() and ReplicatedStorage or ServerScriptService)
        local ModuleName = (RunService:IsClient() and "NexusAdminClient" or "NexusAdmin")
        local NexusAdminModule = Service:WaitForChild(ModuleName)

        --Load Nexus Admin.
        local NexusAdmin = require(NexusAdminModule) :: any
        if RunService:IsServer() then
            while not NexusAdmin:GetAdminLoaded() do
                task.wait()
            end
        end

        --Get or create the RemoteFunction.
        local CommandRun = function() end
        if RunService:IsClient() then
            local GetObjectDump = NexusAdmin.EventContainer:WaitForChild("NexusReplicationGetObjectDump")
            CommandRun = function(_: any, _: any, TargetPlayer: {Player}?)
                --Display the text window.
                local Window = NexusAdmin.Window:CreateWindow(`Object Dump - {TargetPlayer and TargetPlayer[1].Name or "Server"}`)
                local TextList = Window:AddTextList()
                TextList:EnableSearching()

                local function UpdateText()
                    local Lines = {}
                    for _, Line in GetObjectDump:InvokeServer(TargetPlayer and (TargetPlayer :: {Player})[1]) :: {DumpObjects.ObjectDumpLine} do
                        table.insert(Lines, {Text = Line.Text, TextColor3 = TEXT_TYPE_TO_COLOR[Line.Type]})
                    end
                    TextList:SetLines(Lines)
                end

                task.spawn(UpdateText)
                Window:EnableRefreshing(UpdateText)
                Window:EnableClosing()
                Window:EnableResizing()
                Window:Show()
            end

            GetObjectDump.OnClientInvoke = function()
                return DumpObjects.BuildObjectDump()
            end
        else
            local GetObjectDump = Instance.new("RemoteFunction")
            GetObjectDump.Name = "NexusReplicationGetObjectDump"
            GetObjectDump.Parent = NexusAdmin.EventContainer

            GetObjectDump.OnServerInvoke = function(Player: Player, TargetPlayer: Player?): {DumpObjects.ObjectDumpLine}
                if not NexusAdmin.Authorization:IsPlayerAuthorized(Player, 0) then
                    return {{Text = "Unauthorized", Type = "WARN"}}
                end
                if TargetPlayer then
                    return GetObjectDump:InvokeClient(TargetPlayer)
                else
                    return DumpObjects.BuildObjectDump()
                end
            end
        end

        --Add the command to the registry.
        NexusAdmin.Registry:LoadCommand({
            Keyword = "dumpobjects",
            Prefix = NexusAdmin.Configuration.CommandPrefix,
            Category = "NexusReplicationReduxDebug",
            Description = "Dumps the replicated objects of Nexus Replication Redux.",
            AdminLevel = 0,
            Arguments = {
                {
                    Type = "nexusAdminPlayers",
                    Name = "Player",
                    Description = "Optional players to view the object dump of. The server is shown if no player is specified.",
                    Optional = true,
                },
            },
            Run = CommandRun,
        } :: any)
    end)
end



return NexusAdminIntegration