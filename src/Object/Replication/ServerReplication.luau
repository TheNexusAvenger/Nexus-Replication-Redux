--Handles object replication on the server.
--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ReplicationInstances = require(script.Parent.ReplicationInstances)
local Serializers = require(script.Parent.Serializers)
local ReplicatedObject = require(script.Parent.Parent.ReplicatedObject)

local ServerReplication = {}
ServerReplication.__index = ServerReplication

export type ServerReplication = {
    _PropertyChanges: {[ReplicatedObject.ReplicatedObject<any>]: {[any]: boolean}},
    _Events: {[ReplicatedObject.ReplicatedObject<any>]: {{Name: string, Arguments: {any}}}},
    _ConnectedPlayers: {[Player]: boolean},
    _EventConnections: {RBXScriptConnection},
} & typeof(setmetatable({}, ServerReplication))



--[[
Creates a server replication instance.
--]]
function ServerReplication.new(): ServerReplication
    --Create the object.
    local self = setmetatable({
        _PropertyChanges = {},
        _Events = {},
        _ConnectedPlayers = {},
        _EventConnections = {},
    }, ServerReplication) :: ServerReplication

    --Set up getting objects.
    ReplicationInstances.GetObjectsFunction.OnServerInvoke = function(Player: Player): ReplicationInstances.ObjectReplicationData
        return self:_SerializeObjects(Player)
    end

    --Clear players on leave.
    table.insert(self._EventConnections, Players.PlayerRemoving:Connect(function(Player)
        self._ConnectedPlayers[Player] = nil
    end))

    --Listen for changes to properties.
    ReplicatedObject._PropertyChanged = function(Object: ReplicatedObject.ReplicatedObject<any>, Key: any): ()
        if not self._PropertyChanges[Object] then
            self._PropertyChanges[Object] = {}
        end
        self._PropertyChanges[Object][Key] = true
    end

    --Listen for events.
    ReplicatedObject._EventFired = function(Object: ReplicatedObject.ReplicatedObject<any>, Name: string, Arguments: {any}): ()
        if not self._Events[Object] then
            self._Events[Object] = {}
        end
        table.insert(self._Events[Object], {
            Name = Name,
            Arguments = Arguments,
        })
    end

    --Send the changes in bulk.
    if RunService:IsRunning() then
        table.insert(self._EventConnections, RunService.Heartbeat:Connect(function()
            for Player, Data in self:_SerializeChanges() do
                if not next(Data.Objects) and not next(Data.Events) then continue end
                ReplicationInstances.ObjectsChangedEvent:FireClient(Player, Data)
            end
        end))
    end

    --Return the object.
    return self
end

--[[
Serializes the current objects for replication to a new player.
--]]
function ServerReplication._SerializeObjects(self: ServerReplication, Player: Player): ReplicationInstances.ObjectReplicationData
    --Serialize the objects.
    local ReplicationData = {
        Objects = {},
        Events = {},
    }
    for _, Object in ReplicatedObject._ObjectsById do
        if not Object:CanReplicateTo(Player) then continue end
        local ObjectData = {} :: {{Key: any, Value: any}}
        for Key, Value in Object._BaseObject :: any do
            table.insert(ObjectData, {
                Key = Key,
                Value = Serializers.EncodeIds(Value, Player),
            })
        end
        ReplicationData.Objects[Object.Id] = ObjectData
    end

    --Store the player as listening for changes.
    self._ConnectedPlayers[Player] = true

    --Return the replication data.
    return ReplicationData
end

--[[
Serializes the changes.
--]]
function ServerReplication._SerializeChanges(self: ServerReplication): {[Player]: ReplicationInstances.ObjectReplicationData}
    --Prepare the per-player replication.
    local PlayerReplicationData = {}
    for Player, _ in self._ConnectedPlayers do
        PlayerReplicationData[Player] = {
            Objects = {},
            Events = {},
        }
    end

    --Serialize the property changes.
    for Object, PropertyChanges in self._PropertyChanges do
        for Player, ReplicationData in PlayerReplicationData do
            --Create the property changes.
            local ObjectData = {} :: {{Key: any, Value: any}}
            for Key, _ in PropertyChanges do
                table.insert(ObjectData, {
                    Key = Key, 
                    Value = Serializers.EncodeIds((Object :: any)[Key], Player),
                })
            end

            --Store the changes.
            if not Object:CanReplicateTo(Player) then continue end
            ReplicationData.Objects[Object.Id] = ObjectData
        end
    end
    table.clear(self._PropertyChanges)

    --Serialize the events.
    for Object, Events in self._Events do
        for Player, ReplicationData in PlayerReplicationData do
            if not Object:CanReplicateTo(Player) then continue end
            local EncodedEvents = {}
            for _, Event in Events do
                table.insert(EncodedEvents, {
                    Name = Event.Name,
                    Arguments = Serializers.EncodeIds(Event.Arguments, Player),
                })
            end
            ReplicationData.Events[Object.Id] = EncodedEvents
        end
    end
    table.clear(self._Events)

    --Return the replication data.
    return PlayerReplicationData
end

--[[
Destroys the server replication.
--]]
function ServerReplication.Destroy(self: ServerReplication): ()
    for _, EventConnection in self._EventConnections do
        EventConnection:Disconnect()
    end
    table.clear(self._EventConnections)
end



return ServerReplication