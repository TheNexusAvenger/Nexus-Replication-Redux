--Handles serializing and deserializing replication data.
--!strict

local COLLECTION_SERVICE_TAG = "NexusReplicationReferencedInstance"
local ID_ATTRIBUTE_NAME = "NexusReplicationInstanceId"

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local ReplicatedObject = require(script.Parent.Parent.ReplicatedObject)

local Serializers = {}
Serializers._InstancesToUpdate = setmetatable({} :: {[any]: {ObjectId: string, ParentPropertyKey: any, Keys: {[any]: string}}}, {__mode = "k"})



--[[
Encodes a table's ids for serialization.
--]]
function Serializers.EncodeIds(Table: any, Player: Player?, CheckedValues: any): any
    CheckedValues = CheckedValues or {}
    if Table == nil then return nil end

    --Return the instance with a tag if it is an instance.
    if typeof(Table) == "Instance" then
        local Ins = Table :: Instance
        if not Ins:HasTag(COLLECTION_SERVICE_TAG) then
            Ins:AddTag(COLLECTION_SERVICE_TAG)
            Ins:SetAttribute(ID_ATTRIBUTE_NAME, HttpService:GenerateGUID(false))
        end
        return {__Instance = Table, __InstanceId = Ins:GetAttribute(ID_ATTRIBUTE_NAME)}
    end

    --Return if the table is not a table or is recursive.
    if type(Table) ~= "table" then return Table end
    if CheckedValues[Table] then return CheckedValues[Table] end

    --Return if the item is a replicated container.
    if Table.Id then
        local Object = ReplicatedObject.GetById(Table.Id :: string)
        if Object then
            if Player and not Object:CanReplicateTo(Player) then return nil end
            return {__ObjectId = Table.Id}
        end
    end

    --Encode the values of the table.
    local NewTable = {}
    CheckedValues[Table] = NewTable
    for Key, Value in Table do
        NewTable[Key] = Serializers.EncodeIds(Value, Player, CheckedValues)
    end
    return NewTable
end

--[[
Decodes a table's ids from serialization.
--]]
function Serializers.DecodeIds(Table: any, ParentTable: any?, ParentTableKey: any?, ParentObjectId: string?, ParentPropertyKey: any?, CheckedValues: any): any
    CheckedValues = CheckedValues or {}

    --Return if the table is not a table.
    if type(Table) ~= "table" then
        return Table
    end

    --Return if the table was checked.
    if CheckedValues[Table] then return CheckedValues[Table] end

    --Return the object if there is an id.
    if Table.__ObjectId then
        return ReplicatedObject.GetById(Table.__ObjectId :: string)
    end

    --Handle the object being an instance.
    --It might need to be queued later if the instance isn't streamed in yet.
    if Table.__InstanceId then
        if Table.__Instance then
            if ParentTable and ParentTableKey and Serializers._InstancesToUpdate[ParentTable] then
                Serializers._InstancesToUpdate[ParentTable].Keys[ParentTableKey] = nil
            end
            return Table.__Instance
        elseif ParentTable and ParentTableKey and ParentObjectId and ParentPropertyKey then
            if not Serializers._InstancesToUpdate[ParentTable] then
                Serializers._InstancesToUpdate[ParentTable] = {
                    ObjectId = ParentObjectId,
                    ParentPropertyKey = ParentPropertyKey,
                    Keys = {},
                }
            end
            Serializers._InstancesToUpdate[ParentTable].Keys[ParentTableKey] = Table.__InstanceId :: string
        end
        return nil
    end

    --Decode the table.
    local NewTable = {}
    CheckedValues[Table] = NewTable
    for Key, Value in Table do
        NewTable[Key] = Serializers.DecodeIds(Value, NewTable, Key, ParentObjectId, ParentPropertyKey, CheckedValues)
    end
    return NewTable
end

--[[
Initializes property updates for streamed instances.
--]]
function Serializers._InitializeStreaming(): ()
    --Listen for instances being referenced.
    local InstancesToUpdate = Serializers._InstancesToUpdate
    CollectionService:GetInstanceAddedSignal(COLLECTION_SERVICE_TAG):Connect(function(AddedInstance)
        --Return if there no instance id.
        local InstanceId = AddedInstance:GetAttribute(ID_ATTRIBUTE_NAME)
        if not InstanceId then return end

        --Update the references.
        for Table, TableData in InstancesToUpdate do
            local KeysToClear = {}
            for Key, TargetInstanceId in TableData.Keys do
                if TargetInstanceId ~= InstanceId then continue end
                table.insert(KeysToClear, Key)
                local Object = ReplicatedObject.GetById(TableData.ObjectId)
                if not Object then continue end
                Table[Key] = AddedInstance
                if Table ~= Object then
                    Object:SerializeChange(TableData.ParentPropertyKey)
                end
            end
            for _, Key in KeysToClear do
                TableData.Keys[Key] = nil
            end
        end
    end)
end



--Start the streaming handling.
if RunService:IsRunning() and RunService:IsClient() then
    Serializers._InitializeStreaming()
end



return Serializers