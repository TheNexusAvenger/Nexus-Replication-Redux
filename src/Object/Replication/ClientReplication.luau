--Handles object replication on the client.
--!strict

local RunService = game:GetService("RunService")

local ReplicationInstances = require(script.Parent.ReplicationInstances)
local Serializers = require(script.Parent.Serializers)
local ReplicatedObject = require(script.Parent.Parent.ReplicatedObject)

local ClientReplication = {}
ClientReplication.__index = ClientReplication

export type ClientReplication = {
    _EventConnections: {RBXScriptConnection},
} & typeof(setmetatable({}, ClientReplication))



--[[
Creates a client replication instance.
--]]
function ClientReplication.new(): ClientReplication
    --Create the object.
    local self = setmetatable({
        _EventConnections = {},
    }, ClientReplication) :: ClientReplication

    if RunService:IsRunning() then
        --Listen for changes to objects.
        ReplicationInstances.ObjectsChangedEvent.OnClientEvent:Connect(function(Data: ReplicationInstances.ObjectReplicationData)
            self:_HandleReplicationData(Data)
        end)

        --Request the initial objects.
        task.spawn(function()
            self:_HandleReplicationData(ReplicationInstances.GetObjectsFunction:InvokeServer() :: ReplicationInstances.ObjectReplicationData)
        end)
    end

    --Return the object.
    return self
end

--[[
Handles changes to replicated objects.
--]]
function ClientReplication._HandleReplicationData(self: ClientReplication, Data: ReplicationInstances.ObjectReplicationData): ()
    --Pause changed events so they don't happen before the changes are complete.
    ReplicatedObject._EventQueue:Pause()

    --Create the objects that don't exist.
    for ObjectId, _ in Data.Objects do
        if ReplicatedObject.GetById(ObjectId) then continue end
        ReplicatedObject.new({
            Id = ObjectId,
        })
    end

    --Set property changes.
    for ObjectId, Properties in Data.Objects do
        local Object = ReplicatedObject.GetById(ObjectId)
        if not Object then continue end
        for _, Property in Properties do
            (Object :: any)[Property.Key] = Serializers.DecodeIds(Property.Value, Object, Property.Key, Object.Id, Property.Key)
        end
    end

    --Queue firing events.
    for ObjectId, Events in Data.Events do
        local Object = ReplicatedObject.GetById(ObjectId)
        if not Object then continue end
        for _, Event in Events do
            local CurrentEvent = Object._Events[Event.Name]
            if not CurrentEvent then continue end
            CurrentEvent:Fire(table.unpack(Serializers.DecodeIds(Event.Arguments), 1, #Event.Arguments))
        end
    end

    --Resume the events with all changes applied.
    ReplicatedObject._EventQueue:Resume()
end

--[[
Destroys the client replication.
--]]
function ClientReplication.Destroy(self: ClientReplication): ()
    for _, EventConnection in self._EventConnections do
        EventConnection:Disconnect()
    end
    table.clear(self._EventConnections)
end



return ClientReplication