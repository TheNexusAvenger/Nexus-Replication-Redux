--Handles serializing and deserializing replication data.
--TODO: This does not support instance references being streamed in.
--!strict

local ReplicatedObject = require(script.Parent.Parent.ReplicatedObject)

local Serializers = {}



--[[
Encodes a table's ids for serialization.
--]]
function Serializers.EncodeIds(Table: any, CheckedValues: any): any
    CheckedValues = CheckedValues or {}

    --Return if the table is not a table or is recursive.
    if Table == nil then return nil end
    if type(Table) ~= "table" then return Table end
    if CheckedValues[Table] then return CheckedValues[Table] end

    --Return if the item is a replicated container.
    if Table.Id and ReplicatedObject.GetById(Table.Id :: string) then
        return {__ObjectId = Table.Id}
    end

    --Encode the values of the table.
    local NewTable = {}
    CheckedValues[Table] = NewTable
    for Key, Value in Table do
        NewTable[Key] = Serializers.EncodeIds(Value, CheckedValues)
    end
    return NewTable
end

--[[
Decodes a table's ids from serialization.
--]]
function Serializers.DecodeIds(Table: any, CheckedValues: any): any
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

    --Decode the table.
    local NewTable = {}
    CheckedValues[Table] = NewTable
    for Key, Value in Table do
        NewTable[Key] = Serializers.DecodeIds(Value, CheckedValues)
    end
    return NewTable
end



return Serializers