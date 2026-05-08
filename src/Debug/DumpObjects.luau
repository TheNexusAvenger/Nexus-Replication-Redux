--Utility for dumping the current replicated objects.
--!strict

local INDENT = "    "

local Players = game:GetService("Players")

local ReplicatedObject = require(script.Parent.Parent.Object.ReplicatedObject)

local DumpObjects = {}

export type ObjectDumpLineType = "PRINT" | "WARN" | "IGNORE"
export type ObjectDumpLine = {
    Text: string,
    Type: ObjectDumpLineType,
}



--[[
Formats the tags of an object.
--]]
function DumpObjects.FormatTags(Tags: {string}): string
    if #Tags == 0 then return "No tags" end
    return table.concat(Tags, ", ")
end

--[[
Dumps the properties of a table.
--]]
function DumpObjects.DumpTable(Object: any, Indent: string, AddPrint: (string) -> (), AddWarning: (string) -> (), AddIgnore: (string) -> ()): ()
    for PropertyName, Value in Object do
        if typeof(Value) == "table" and Value.Id and Value.Tags then
            --Output the replicated object.
            --Since these can be garbage collected, having an Id and Tags is just assumed to part of this.
            local Id = Value.Id :: string
            local Tags = DumpObjects.FormatTags(Value.Tags :: {string})
            if ReplicatedObject._ObjectsById[Id] then
                AddPrint(`{Indent}{PropertyName}: {Id} ({Tags})`)
            elseif ReplicatedObject._DisposedObjectsById[Id] then
                AddWarning(`{Indent}{PropertyName}: {Id} ({Tags}) (Disposed but not garbage collected)`)
            else
                AddWarning(`{Indent}{PropertyName}: {Id} ({Tags}) (Garbage collected)`)
            end
        else
            if typeof(Value) == "table" then
                --Output the contents of the table.
                AddPrint(`{Indent}{PropertyName} (Table):`)
                DumpObjects.DumpTable(Value, `{INDENT}{Indent}`, AddPrint, AddWarning, AddIgnore)
            else
                --Output the value.
                AddIgnore(`{Indent}{PropertyName}: {Value or "nil"}`)
            end
        end
    end
end

--[[
Dumps a replicated object's information.
--]]
function DumpObjects.DumpReplicatedObject(Object: ReplicatedObject.ReplicatedObject<any>, Indent: string, AddPrint: (string) -> (), AddWarning: (string) -> (), AddIgnore: (string) -> ()): ()
    --Output the type.
    AddPrint(`{Indent}Replicated Object {Object.Id} ({DumpObjects.FormatTags(Object.Tags)}):`)

    --Output the properties.
    DumpObjects.DumpTable(Object._BaseObject, `{INDENT}{Indent}`, AddPrint, AddWarning, AddIgnore)
end

--[[
Builds the output for the object dump.
--]]
function DumpObjects.BuildObjectDump(): {ObjectDumpLine}
    --Dump the objects.
    local Lines = {} :: {ObjectDumpLine}
    local function AddPrint(Line: string): ()
        table.insert(Lines, {Text = Line, Type = "PRINT"} :: ObjectDumpLine)
    end
    local function AddWarning(Line: string): ()
        table.insert(Lines, {Text = Line, Type = "WARN"} :: ObjectDumpLine)
    end
    local function AddIgnore(Line: string): ()
        table.insert(Lines, {Text = Line, Type = "IGNORE"} :: ObjectDumpLine)
    end

    AddPrint(`Object Dump ({Players.LocalPlayer and Players.LocalPlayer.Name or "Server"})`)
    AddPrint(`{INDENT}Objects (kept until manually destroyed):`)
    for _, Object in ReplicatedObject._ObjectsById do
        DumpObjects.DumpReplicatedObject(Object, `{INDENT}{INDENT}`, AddPrint, AddWarning, AddIgnore)
    end

    --Dump the disposed objects.
    if next(ReplicatedObject._DisposedObjectsById) then
        AddWarning(`{INDENT}Disposed Objects (kept until de-referenced):`)
        for _, Object in ReplicatedObject._DisposedObjectsById do
            DumpObjects.DumpReplicatedObject(Object, `{INDENT}{INDENT}`, AddPrint, AddWarning, AddIgnore)
        end
    end
    return Lines
end



return DumpObjects