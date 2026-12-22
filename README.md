# Nexus Replication Redux
Nexus Replication Redux is a custom object replication system. It is a successor for
[Nexus Replication](https://github.com/TheNexusAvenger/Nexus-Replication).

## Compared to Nexus Replication
Nexus Replication was originally intended to replicate custom classes. This design
could be simpler to use, but introduced a lot of edge cases with object construction
(especially for dependent objects) and updating values. Classes also had to be
registered on the client and server.
- Nexus Instance is no longer used as a dependency.
- All replicated objects use [`ReplicatedObject<T>`](./src/Object/ReplicatedObject.luau),
  where `T` is the replicated table.
  - `ReplicatedTable<T>` no longer exists.
  - `ReplicatedObject<T>` can *not* be extended for custom functionality.
  - `Parent` and `Children` are no longer built-in.
  - Properties can be set on creation instead of after creation.
- Property changes are replicated and applied in bulk. Events are delayed until
  all changes are complete.
- Functionality is added to objects with tags instead of the replicated objects being
  classes.
  - A replicated object can have multiple tags applied for multiple classes.
- Ids are UUIDs instead of incremented numbers.

## Usage
### Setup
The main module contains up setup functions. They should be set up on the client and
server.

```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NexusReplicationRedux = require(ReplicatedStorage.Packages.NexusReplicationRedux)

--Sets up object replication.
NexusReplicationRedux.SetUpReplication()

--Sets up included tag classes.
--Required only if relying on the included tag classes (ex: Timer).
NexusReplicationRedux.SetUpIncludedTagClasses()

--Adds Nexus Admin debug commands.
--Requires Nexus Admin to be used.
NexusReplicationRedux:SetUpNexusAdmin()
```

### Creating Objects
Replicated objects can be created on both the client and server, although they must be
on the server to be replicated.

```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NexusReplicationRedux = require(ReplicatedStorage.Packages.NexusReplicationRedux)

local ReplicatedObject = NexusReplicationRedux.ReplicatedObject

--Creates an object with a source table for properties.
local MyReplicatedObject = ReplicatedObject.new({
    MyKey = "MyValue",
    SomeTable = {1, 2, 3}, --Can store tables.
    SomeObject = ReplicatedObject.new({}), --Can reference other replicated objects.
    SomeInstance = game:GetService("Workspace"), --Can reference instances, even if they get streamed in later.
})

--Values can be read directly.
local MyValue = MyReplicatedObject.MyKey

--Values can be set directly.
MyReplicatedObject.MyKey = "MyOtherValue"

--Tables with child value changes can be changed directly, but needs SerializeChange.
MyReplicatedObject.SomeTable[2] = 4
MyReplicatedObject:SerializeChange("SomeTable")

--Changes to property can be listened to with a general Changed event or just the property with GetPropertyChangedSignal.
MyReplicatedObject.Changed:Connect(function(Property: any)

end)
MyReplicatedObject:GetPropertyChangedSignal("MyKey"):Connect(function()

end)

--Custom event be fired and listened to.
--Events are replicated to the client.
MyReplicatedObject:GetEvent("MyEvent"):Connect(function(Argument1, Argument2, Argument3, ...)

end)
MyReplicatedObject:FireEvent("MyEvent", "SomeArgument1", "SomeArgument2", "SomeArgument3")

--Objects can (and should) be destroyed when unused.
MyReplicatedObject:Destroy()
```

### Controlling Object Replication
`ReplicatedObject`s can be configured with optional "contexts" to control additional settings.
To whitelist which players an object can replicate to, you can specify the `Players` entry.

```luau
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NexusReplicationRedux = require(ReplicatedStorage.Packages.NexusReplicationRedux)

local ReplicatedObject = NexusReplicationRedux.ReplicatedObject

--Creates an object with a source table for properties.
local MyReplicatedObject = ReplicatedObject.new({
    MyKey = "MyValue",
}, {
    Players = {Players.Player1, Players.Player2}, --Only Player1 and Player2 will see this object.
})
```

References to the object in other object properties or events will appear as `nil` on clients
that can't see the object.

### Tags
Functionality is intended to be added with replicated object using tags. This can be thought
of as components.

The first step is to add the tag to the replicated objects.
```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NexusReplicationRedux = require(ReplicatedStorage.Packages.NexusReplicationRedux)

local ReplicatedObject = NexusReplicationRedux.ReplicatedObject

--Option 1: Pass tags directly in with the construction.
local MyReplicatedObject = ReplicatedObject.new({
    Tags = {"MyTag1", "MyTag2"},
    MyKey = "MyValue",
})

--Option 2: Add the tag after creation.
--This can be done manually with direct setting or SerializeChange, but this is simpler.
MyReplicatedObject:AddTag("MyTag")
```

In addition, the tag class needs to be registered. This can be done before or after the replicated
object is created, but removing isn't supported. The class must be a table with a `new` function
that takes in only the replicated object, and optionally `Destroy`.
```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NexusReplicationRedux = require(ReplicatedStorage.Packages.NexusReplicationRedux)

local ReplicatedObject = NexusReplicationRedux.ReplicatedObject

local MyTagClass = {}
MyTagClass.__index = MyTagClass

--new method that can take a ReplicatedObject.
function MyTagClass.new()
    return setmetatable({}, MyTagClass)
end

--Optional destroy method.
function MyTagClass:Destroy()

end

--Set up MyTagClass to be created.
ReplicatedObject.BindToTag("MyTag", MyTagClass)
```

It is recommended for these classes to be the entry point into replicated objects. However,
if the replicated object is the reference (such as a timer being used by the object),
`GetTagClassInstance` and `WaitForTagClassInstance` can be used.

```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NexusReplicationRedux = require(ReplicatedStorage.Packages.NexusReplicationRedux)

local ReplicatedObject = NexusReplicationRedux.ReplicatedObject

--Returns the tag class instance only if it exists.
--Since multiple classes can exist for a tag, this has to be fetched by the class.
local MyTagClassInstance = MyReplicatedObject:GetTagClassInstance(MyTagClass)

--Waits for the tag class instance to exist.
--This can infinitely yield, and can lead to an cyclic dependency is 2  or more tag classes depend on each other.
local MyTagClassInstance = MyReplicatedObject:WaitForTagClassInstance(MyTagClass)
```

## License
Nexus Replication Redux is available under the terms of the MIT Licence.
See [LICENSE](LICENSE) for details.