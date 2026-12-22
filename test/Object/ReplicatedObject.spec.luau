--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ReplicatedObject = require(ReplicatedStorage.Packages.NexusReplicationRedux.Object.ReplicatedObject)

return function()
    describe("A ReplicatedObject", function()
        local MockPlayer1, MockPlayer2 = {} :: any, {} :: any
        local OriginalPropertyChanged = ReplicatedObject._PropertyChanged
        local TestReplicatedObject = nil
        local QueuedReplicationKeys = {}
        local QueuedEvents = {}
        beforeEach(function()
            ReplicatedObject._IsClient = true
            ReplicatedObject._PropertyChanged = function(_, Key: any)
                table.insert(QueuedReplicationKeys, Key)
            end
            ReplicatedObject._EventFired = function(_, Name: string, Arguments: {any})
                table.insert(QueuedEvents, {
                    Name = Name,
                    Arguments = Arguments,
                })
            end
            TestReplicatedObject = ReplicatedObject.new({
                Tags = {"Tag1", "Tag2"},
                TestKey = "TestValue",
            })
        end)

        afterEach(function()
            ReplicatedObject._PropertyChanged = OriginalPropertyChanged
            table.clear(ReplicatedObject._TagsToClasses)
            table.clear(QueuedReplicationKeys)
            TestReplicatedObject:Destroy()
            table.clear(QueuedReplicationKeys)
            table.clear(QueuedEvents)
        end)

        it("should set values on creation.", function()
            expect(TestReplicatedObject.Tags[1]).to.equal("Tag1")
            expect(TestReplicatedObject.Tags[2]).to.equal("Tag2")
            expect(TestReplicatedObject.TestKey).to.equal("TestValue")
            expect(TestReplicatedObject.Id).to.never.equal(nil)
            expect(ReplicatedObject._ObjectsById[TestReplicatedObject.Id]).to.equal(TestReplicatedObject)
        end)

        it("should queue replication of the created object.", function()
            table.sort(QueuedReplicationKeys)
            expect(#QueuedReplicationKeys).to.equal(3)
            expect(QueuedReplicationKeys[1]).to.equal("Id")
            expect(QueuedReplicationKeys[2]).to.equal("Tags")
            expect(QueuedReplicationKeys[3]).to.equal("TestKey")
        end)

        it("should queue changes on property change.", function()
            table.clear(QueuedReplicationKeys)
            TestReplicatedObject.TestKey = "NewValue"

            expect(#QueuedReplicationKeys).to.equal(1)
            expect(QueuedReplicationKeys[1]).to.equal("TestKey")
        end)

        it("should replicate with no context.", function()
            expect(TestReplicatedObject:CanReplicateTo(MockPlayer1)).to.equal(true)
            expect(TestReplicatedObject:CanReplicateTo(MockPlayer2)).to.equal(true)
        end)

        it("should replicate with no players in context.", function()
            TestReplicatedObject._Context = {}

            expect(TestReplicatedObject:CanReplicateTo(MockPlayer1)).to.equal(true)
            expect(TestReplicatedObject:CanReplicateTo(MockPlayer2)).to.equal(true)
        end)

        it("should replicate only to whitelisted players.", function()
            TestReplicatedObject._Context = {
                Players = {MockPlayer1},
            }

            expect(TestReplicatedObject:CanReplicateTo(MockPlayer1)).to.equal(true)
            expect(TestReplicatedObject:CanReplicateTo(MockPlayer2)).to.equal(false)
        end)

        it("should queue manual property changes.", function()
            table.clear(QueuedReplicationKeys)
            TestReplicatedObject:SerializeChange("TestKey")

            expect(#QueuedReplicationKeys).to.equal(1)
            expect(QueuedReplicationKeys[1]).to.equal("TestKey")
        end)

        it("should fire changed events.", function()
            local ChangeEventCalls = {}
            local TotalPropertyChanges = 0
            TestReplicatedObject.Changed:Connect(function(Key)
                table.insert(ChangeEventCalls, Key)
            end)
            TestReplicatedObject:GetPropertyChangedSignal("TestKey"):Connect(function()
                TotalPropertyChanges += 1
            end)

            TestReplicatedObject.TestKey = "NewValue"
            task.wait()
            expect(#ChangeEventCalls).to.equal(1)
            expect(ChangeEventCalls[1]).to.equal("TestKey")
            expect(TotalPropertyChanges).to.equal(1)

            TestReplicatedObject:SerializeChange("TestKey")
            task.wait()
            expect(#ChangeEventCalls).to.equal(2)
            expect(ChangeEventCalls[1]).to.equal("TestKey")
            expect(ChangeEventCalls[2]).to.equal("TestKey")
            expect(TotalPropertyChanges).to.equal(2)
        end)

        it("should fire events without connections.", function()
            TestReplicatedObject:FireEvent("TestEvent1")
            TestReplicatedObject:FireEvent("TestEvent2", 1, nil, 3)
            
            expect(#QueuedEvents).to.equal(2)
            expect(QueuedEvents[1].Name).to.equal("TestEvent1")
            expect(#QueuedEvents[1].Arguments).to.equal(0)
            expect(QueuedEvents[2].Name).to.equal("TestEvent2")
            expect(#QueuedEvents[2].Arguments).to.equal(3)
            expect(QueuedEvents[2].Arguments[1]).to.equal(1)
            expect(QueuedEvents[2].Arguments[2]).to.equal(nil)
            expect(QueuedEvents[2].Arguments[3]).to.equal(3)
        end)

        it("should add tags.", function()
            local TotalTagChanges = 0
            TestReplicatedObject:GetPropertyChangedSignal("Tags"):Connect(function()
                TotalTagChanges += 1
            end)

            TestReplicatedObject:AddTag("Tag3")
            expect(#TestReplicatedObject.Tags).to.equal(3)
            expect(TestReplicatedObject.Tags[1]).to.equal("Tag1")
            expect(TestReplicatedObject.Tags[2]).to.equal("Tag2")
            expect(TestReplicatedObject.Tags[3]).to.equal("Tag3")
            task.wait()
            expect(TotalTagChanges).to.equal(1)

            TestReplicatedObject:AddTag("Tag1")
            expect(#TestReplicatedObject.Tags).to.equal(3) --Tag is NOT added since it is a duplicate.
            expect(TestReplicatedObject.Tags[1]).to.equal("Tag1")
            expect(TestReplicatedObject.Tags[2]).to.equal("Tag2")
            expect(TestReplicatedObject.Tags[3]).to.equal("Tag3")
            task.wait()
            expect(TotalTagChanges).to.equal(1)
        end)

        it("should not add duplicate tags.", function()
            local TotalTagChanges = 0
            TestReplicatedObject:GetPropertyChangedSignal("Tags"):Connect(function()
                TotalTagChanges += 1
            end)

            TestReplicatedObject:AddTag("Tag1")
            expect(#TestReplicatedObject.Tags).to.equal(2) --Tag is NOT added since it is a duplicate.
            expect(TestReplicatedObject.Tags[1]).to.equal("Tag1")
            expect(TestReplicatedObject.Tags[2]).to.equal("Tag2")
            task.wait()
            expect(TotalTagChanges).to.equal(0)
        end)

        it("should fire events.", function()
            local Event1Call, Event2Call = nil, nil
            TestReplicatedObject:GetEvent("TestEvent1"):Connect(function(...)
                Event1Call = {...}
            end)
            TestReplicatedObject:GetEvent("TestEvent2"):Connect(function(...)
                Event2Call = {...}
            end)

            TestReplicatedObject:FireEvent("TestEvent1")
            TestReplicatedObject:FireEvent("TestEvent2", 1, nil, 3)
            
            expect(#QueuedEvents).to.equal(2)
            expect(QueuedEvents[1].Name).to.equal("TestEvent1")
            expect(#QueuedEvents[1].Arguments).to.equal(0)
            expect(QueuedEvents[2].Name).to.equal("TestEvent2")
            expect(#QueuedEvents[2].Arguments).to.equal(3)
            expect(QueuedEvents[2].Arguments[1]).to.equal(1)
            expect(QueuedEvents[2].Arguments[2]).to.equal(nil)
            expect(QueuedEvents[2].Arguments[3]).to.equal(3)

            task.wait()
            expect(#Event1Call).to.equal(0)
            expect(#Event2Call).to.equal(3)
            expect(Event2Call[1]).to.equal(1)
            expect(Event2Call[2]).to.equal(nil)
            expect(Event2Call[3]).to.equal(3)
        end)

        it("should dispose the object.", function()
            TestReplicatedObject:Destroy()
            expect(TestReplicatedObject._Destroyed).to.equal(true)
            expect(ReplicatedObject._ObjectsById[TestReplicatedObject.Id]).to.equal(nil)
            expect(ReplicatedObject._DisposedObjectsById[TestReplicatedObject.Id]).to.equal(TestReplicatedObject)
        end)

        it("should dispose the object with the event.", function()
            TestReplicatedObject:FireEvent("Destroyed")
            task.wait()
            expect(TestReplicatedObject._Destroyed).to.equal(true)
            expect(ReplicatedObject._ObjectsById[TestReplicatedObject.Id]).to.equal(nil)
            expect(ReplicatedObject._DisposedObjectsById[TestReplicatedObject.Id]).to.equal(TestReplicatedObject)
        end)

        it("should bind to tags before tags are set.", function()
            local IdBound = nil
            ReplicatedObject.BindToTag("TestTag", {
                new = function(Object)
                    IdBound = Object.Id
                    return {}
                end,
            })

            TestReplicatedObject.Tags = {"TestTag"}
            task.wait()
            expect(IdBound).to.equal(TestReplicatedObject.Id)
        end)

        it("should bind to tags after tags are set.", function()
            TestReplicatedObject.Tags = {"TestTag"}

            local IdBound = nil
            ReplicatedObject.BindToTag("TestTag", {
                new = function(Object)
                    IdBound = Object.Id
                    return {}
                end,
            })

            expect(IdBound).to.equal(TestReplicatedObject.Id)
        end)
        
        it("should return tag class instances.", function()
            local InitializeTagClass = Instance.new("BindableEvent")
            TestReplicatedObject.Tags = {"TestTag"}

            local TagClass = {
                new = function(Object)
                    InitializeTagClass.Event:Wait()
                    return {
                        Test = true,
                    }
                end,
            }
            ReplicatedObject.BindToTag("TestTag", TagClass)

            expect(TestReplicatedObject:GetTagClassInstance(TagClass)).to.equal(nil)
            task.defer(function()
                InitializeTagClass:Fire()
            end)
            expect(TestReplicatedObject:WaitForTagClassInstance(TagClass).Test).to.equal(true)
            expect(TestReplicatedObject:GetTagClassInstance(TagClass).Test).to.equal(true)
        end)
    end)
end