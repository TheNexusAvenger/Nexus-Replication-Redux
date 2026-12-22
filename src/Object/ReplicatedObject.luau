--Replicated object on the client or server.
--!strict

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local EventQueue = require(script.Parent.Parent.Event.EventQueue)
local QueuedEvent = require(script.Parent.Parent.Event.QueuedEvent)

local ReplicatedObject = {}
ReplicatedObject._IsClient = RunService:IsClient()
ReplicatedObject._EventQueue = EventQueue.new()
ReplicatedObject._PropertyChanged = function(Object: ReplicatedObject<any>, Key: any) end
ReplicatedObject._EventFired = function(Object: ReplicatedObject<any>, Name: string, Arguments: {any}) end
ReplicatedObject._ObjectsById = {} :: {[string]: ReplicatedObject<any>}
ReplicatedObject._DisposedObjectsById = {} :: {[string]: ReplicatedObject<any>}
ReplicatedObject._TagsToClasses = {} :: {[string]: {any}}
ReplicatedObject.__index = ReplicatedObject
setmetatable(ReplicatedObject._DisposedObjectsById, {__mode="v"})

export type ReplicatedObject<T> = {
    Id: string,
    Tags: {string},
    Changed: QueuedEvent.QueuedEvent<any>,
    _Context: ReplicatedObjectContext?,
    _Destroyed: boolean,
    _BaseObject: T,
    _ChangedEvents: {[any]: QueuedEvent.QueuedEvent<>}, --Separate for events to avoid weird non-string keys changing (ex: instances).
    _Events: {[string]: QueuedEvent.QueuedEvent<...any>},
    _InitializedTagClasses: {[any]: boolean},
    _TagClasses: {[any]: any},
} & T & typeof(setmetatable({}, ReplicatedObject))
export type ReplicatedObjectContext = {
    Players: {Player}?,
}
export type TagClass = {
    new: (Object: any) -> (any),
    Destroy: ((self: TagClass) -> ())?,
} & any



--[[
Creates a replicated object.
--]]
function ReplicatedObject.new<T>(BaseObject: T, Context: ReplicatedObjectContext?): ReplicatedObject<T>
    --Set the id and tags.
    local BaseObjectUntyped = BaseObject :: any
    if not BaseObjectUntyped.Id then
        BaseObjectUntyped.Id = HttpService:GenerateGUID(false)
    end
    if not BaseObjectUntyped.Tags then
        BaseObjectUntyped.Tags = {}
    end

    --Create the object.
    --This involves a proxy table to the original to track changes.
    local self = (setmetatable({
        Changed = QueuedEvent.new(ReplicatedObject._EventQueue),
        _Context = Context,
        _Destroyed = false,
        _BaseObject = BaseObject,
        _ChangedEvents = {},
        _Events = {},
        _InitializedTagClasses = {},
        _TagClasses = {},
    }, {
        __index = function(self, Key: any)
            return BaseObjectUntyped[Key] or (ReplicatedObject :: any)[Key]
        end,
        __newindex = function(self, Key: any, Value: any)
            --Store the change.
            BaseObjectUntyped[Key] = Value

            --Invoke changed events.
            self:SerializeChange(Key)
        end,
    }) :: any) :: ReplicatedObject<T>
    ReplicatedObject._ObjectsById[self.Id] = self

    --Serialize the changes.
    for Key, _ in BaseObject :: any do
        ReplicatedObject._PropertyChanged(self, Key)
    end

    --Connect destroying the object on the client.
    if ReplicatedObject._IsClient then
        self:GetEvent("Destroyed"):Connect(function()
            self:Destroy()
        end)
    end

    --Update the tag classes when the tags change.
    self:GetPropertyChangedSignal("Tags"):Connect(function()
        self:_UpdateBoundTags()
    end)
    self:_UpdateBoundTags()

    --Return the object.
    return self
end

--[[
Returns the replicated object for a id if it exists.
--]]
function ReplicatedObject.GetById<T>(Id: string): ReplicatedObject<T>?
    return (ReplicatedObject._ObjectsById[Id] or ReplicatedObject._DisposedObjectsById[Id])
end

--[[
Binds a class to a tag.
--]]
function ReplicatedObject.BindToTag(Tag: string, Class: TagClass): ()
    --Store the tag.
    if not ReplicatedObject._TagsToClasses[Tag] then
        ReplicatedObject._TagsToClasses[Tag] = {}
    end
    table.insert(ReplicatedObject._TagsToClasses[Tag], Class)

    --Refresh the bound tags.
    for _, Object in ReplicatedObject._ObjectsById do
        Object:_UpdateBoundTags()
    end
end

--[[
Updates the bound class instances for the tags.
--]]
function ReplicatedObject._UpdateBoundTags<T>(self: ReplicatedObject<T>): ()
    for _, Tag in self.Tags do
        local TagClasses = self._TagsToClasses[Tag]
        if not TagClasses then continue end
        for _, TagClass in TagClasses do
            if self._InitializedTagClasses[TagClass] then continue end
            self._InitializedTagClasses[TagClass] = true
            task.spawn(function()
                self._TagClasses[TagClass] = TagClass.new(self)
            end)
        end
    end
end

--[[
Adds a tag to the object if it doesn't exist.
--]]
function ReplicatedObject.AddTag<T>(self: ReplicatedObject<T>, Tag: string): ()
    if table.find(self.Tags, Tag) then return end
    table.insert(self.Tags, Tag)
    self:SerializeChange("Tags")
end

--[[
Returns the tag class instance if it exists.
--]]
function ReplicatedObject.GetTagClassInstance<T, U>(self: ReplicatedObject<T>, Class: any): U?
    return self._TagClasses[Class] :: U
end

--[[
Waits for a tag class instance to be created.
This will infinitely yield if the tag isn't set, the class isn't loaded, or there is a cyclic dependency.
--]]
function ReplicatedObject.WaitForTagClassInstance<T, U>(self: ReplicatedObject<T>, Class: any): U
    while true do
        local TagClassInstance = self._TagClasses[Class] :: U
        if TagClassInstance then
            return TagClassInstance :: any
        end
        task.wait()
    end
end

--[[
Returns if the replicated object can be replicated to a given player.
--]]
function ReplicatedObject.CanReplicateTo<T>(self: ReplicatedObject<T>, Player: Player): boolean
    if not self._Context then return true end
    if not self._Context.Players then return true end
    return table.find(self._Context.Players, Player) ~= nil
end

--[[
Serializes a change to a property.
This is only needed if directly modifying the contents of the property (such as tables).
Direct sets to the property do not need this.
--]]
function ReplicatedObject.SerializeChange<T>(self: ReplicatedObject<T>, Property: any): ()
    --Fire the changed events.
    self.Changed:Fire(Property)
    if self._ChangedEvents[Property] then
        self._ChangedEvents[Property]:Fire()
    end

    --Queue replicating the change.
    ReplicatedObject._PropertyChanged(self, Property)
end

--[[
Returns a changed signal for a property name.
--]]
function ReplicatedObject.GetPropertyChangedSignal<T>(self: ReplicatedObject<T>, Property: any): QueuedEvent.QueuedEvent<>
    if not self._ChangedEvents[Property] then
        self._ChangedEvents[Property] = QueuedEvent.new(ReplicatedObject._EventQueue)
    end
    return self._ChangedEvents[Property]
end

--[[
Fires an event.
If fired on the server, this is replicated to the client.
--]]
function ReplicatedObject.FireEvent<T>(self: ReplicatedObject<T>, Name: string, ...): ()
    if self._Events[Name] then
        self._Events[Name]:Fire(...)
    end
    ReplicatedObject._EventFired(self, Name, table.pack(...))
end

--[[
Returns a named event for the object.
--]]
function ReplicatedObject.GetEvent<T>(self: ReplicatedObject<T>, Name: string): QueuedEvent.QueuedEvent<...any>
    if not self._Events[Name] then
        self._Events[Name] = QueuedEvent.new(ReplicatedObject._EventQueue)
    end
    return self._Events[Name]
end

--[[
Destroys the replicated object.
--]]
function ReplicatedObject.Destroy<T>(self: ReplicatedObject<T>): ()
    if self._Destroyed then return end
    self._Destroyed = true

    --Fire the destroyed event.
    --This is only needed for the client.
    self:FireEvent("Destroyed")

    --Disconnect the events.
    self.Changed:Destroy()
    for _, Event in self._ChangedEvents do
        (Event :: QueuedEvent.QueuedEvent<>):Destroy()
    end
    table.clear(self._ChangedEvents)
    for _, Event in self._Events do
        (Event :: QueuedEvent.QueuedEvent<...any>):Destroy()
    end
    table.clear(self._Events)

    --Migrate the object to the disposed list.
    --This allows it to be replicated until it can be removed.
    ReplicatedObject._ObjectsById[self.Id] = nil
    ReplicatedObject._DisposedObjectsById[self.Id] = self

    --Clear the tag classes.
    for _, TagClass in self._TagClasses do
        if TagClass.Destroy == nil then continue end
        TagClass:Destroy()
    end
end



return ReplicatedObject