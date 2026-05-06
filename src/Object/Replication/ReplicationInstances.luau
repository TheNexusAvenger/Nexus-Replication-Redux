--Instances used for replication.
--!strict

local RunService = game:GetService("RunService")

local ReplicationInstances = {}

export type ObjectReplicationData = {
    Objects: {[string]: {{Key: any, Value: any}}},
    Events: {[string]: {{Name: string, Arguments: {any}}}}
}



--Create the changes event.
if RunService:IsStudio() then
    local ObjectsChangedEvent = Instance.new("RemoteEvent")
    ObjectsChangedEvent.Name = "ObjectsChanged"
    if RunService:IsRunning() then
        ObjectsChangedEvent.Parent = script
    end
    ReplicationInstances.ObjectsChangedEvent = ObjectsChangedEvent
else
    ReplicationInstances.ObjectsChangedEvent = script:WaitForChild("ObjectsChanged") :: RemoteEvent
end

--Create the get objects functton.
if RunService:IsStudio() then
    local GetObjectsFunction = Instance.new("RemoteFunction")
    GetObjectsFunction.Name = "GetObjects"
    if RunService:IsRunning() then
        GetObjectsFunction.Parent = script
    end
    ReplicationInstances.GetObjectsFunction = GetObjectsFunction
else
    ReplicationInstances.GetObjectsFunction = script:WaitForChild("GetObjects") :: RemoteFunction
end



return ReplicationInstances