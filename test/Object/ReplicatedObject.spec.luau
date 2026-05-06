--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ReplicatedObject = require(ReplicatedStorage.Packages.NexusReplicationRedux.Object.ReplicatedObject)

return function()
    describe("A ReplicatedObject", function()
        local OriginalPropertyChanged = ReplicatedObject._PropertyChanged
        local TestReplicatedObject = nil
        local QueuedReplicationKeys = {}
        beforeEach(function()
            ReplicatedObject._PropertyChanged = function(_, Key: any)
                table.insert(QueuedReplicationKeys, Key)
            end
            TestReplicatedObject = ReplicatedObject.new({
                Tags = {"Tag1", "Tag2"},
                TestKey = "TestValue",
            })
        end)

        afterEach(function()
            ReplicatedObject._PropertyChanged = OriginalPropertyChanged
            table.clear(QueuedReplicationKeys)
            TestReplicatedObject:Destroy()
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

        it("should dispose the object.", function()
            TestReplicatedObject:Destroy()
            expect(ReplicatedObject._ObjectsById[TestReplicatedObject.Id]).to.equal(nil)
            expect(ReplicatedObject._DisposedObjectsById[TestReplicatedObject.Id]).to.equal(TestReplicatedObject)
        end)
    end)
end