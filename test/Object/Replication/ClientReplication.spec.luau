--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientReplication = require(ReplicatedStorage.Packages.NexusReplicationRedux.Object.Replication.ClientReplication)
local Serializers = require(ReplicatedStorage.Packages.NexusReplicationRedux.Object.Replication.Serializers)
local ReplicatedObject = require(ReplicatedStorage.Packages.NexusReplicationRedux.Object.ReplicatedObject)

return function()
    describe("A ClientReplication", function()
        local TestClientReplication = nil
        local TestInstances: {Instance} = {}
        beforeEach(function()
            TestClientReplication = ClientReplication.new()
            Serializers._InitializeStreaming()
        end)

        afterEach(function()
            TestClientReplication:Destroy()
            for _, Object in ReplicatedObject._ObjectsById do
                Object:Destroy()
            end
            table.clear(ReplicatedObject._DisposedObjectsById)

            for _, TestInstance in TestInstances do
                TestInstance:Destroy()
            end
            table.clear(TestInstances)
        end)

        it("should create new objects from replication.", function()
            TestClientReplication:_HandleReplicationData({
                Objects = {
                    TestId = {
                        {
                            Key = "Id",
                            Value = "TestId",
                        } :: any,
                        {
                            Key = "Tags",
                            Value = {"TestTag1", "TestTag2"},
                        },
                        {
                            Key = "TestKey",
                            Value = {__ObjectId = "TestId"}, --Object reference.
                        },
                    },
                },
                Events = {},
            })

            local TestObject = ReplicatedObject._ObjectsById["TestId"]
            expect(TestObject.Id).to.equal("TestId")
            expect(#TestObject.Tags).to.equal(2)
            expect(TestObject.Tags[1]).to.equal("TestTag1")
            expect(TestObject.Tags[2]).to.equal("TestTag2")
            expect(TestObject.TestKey).to.equal(TestObject)
        end)

        it("should update objects from replication.", function()
            local TestObject = ReplicatedObject.new({
                Id = "TestId",
                TestKey1 = "TestValue1",
            })

            local ChangedTestKey1, ChangedTestKey2, ChangedTestKey3 = "TestValue1", nil, nil
            local Sub1ChangedTestKey1, Sub1ChangedTestKey2, Sub1ChangedTestKey3 = "TestValue1", nil, nil
            local Sub2ChangedTestKey1, Sub2ChangedTestKey2, Sub2ChangedTestKey3 = "TestValue1", nil, nil
            TestObject.Changed:Connect(function()
                ChangedTestKey1 = TestObject.TestKey1
                ChangedTestKey2 = TestObject.TestKey2
                ChangedTestKey3 = TestObject.TestKey3
            end)
            TestObject:GetPropertyChangedSignal("TestKey1"):Connect(function()
                Sub1ChangedTestKey1 = TestObject.TestKey1
                Sub1ChangedTestKey2 = TestObject.TestKey2
                Sub1ChangedTestKey3 = TestObject.TestKey3
            end)
            TestObject:GetPropertyChangedSignal("TestKey2"):Connect(function()
                Sub2ChangedTestKey1 = TestObject.TestKey1
                Sub2ChangedTestKey2 = TestObject.TestKey2
                Sub2ChangedTestKey3 = TestObject.TestKey3
            end)

            TestClientReplication:_HandleReplicationData({
                Objects = {
                    TestId = {
                        {
                            Key = "TestKey1",
                            --Value is unset.
                        } :: any,
                        {
                            Key = "TestKey2",
                            Value = "TestValue2",
                        },
                        {
                            Key = "TestKey3",
                            Value = {__ObjectId = "TestId"}, --Object reference.
                        },
                    },
                },
                Events = {},
            })

            expect(TestObject.TestKey1).to.equal(nil)
            expect(TestObject.TestKey2).to.equal("TestValue2")
            expect(TestObject.TestKey3).to.equal(TestObject)
            task.wait()

            --Tests that events are held until all updates are complete.
            --This test might only fail in Immediate event mode, if it will fail.
            expect(ChangedTestKey1).to.equal(nil)
            expect(ChangedTestKey2).to.equal("TestValue2")
            expect(ChangedTestKey3).to.equal(TestObject)
            expect(Sub1ChangedTestKey1).to.equal(nil)
            expect(Sub1ChangedTestKey2).to.equal("TestValue2")
            expect(Sub1ChangedTestKey3).to.equal(TestObject)
            expect(Sub2ChangedTestKey1).to.equal(nil)
            expect(Sub2ChangedTestKey2).to.equal("TestValue2")
            expect(Sub2ChangedTestKey3).to.equal(TestObject)
        end)

        it("should update streamed instances.", function()
            local TestObject = ReplicatedObject.new({
                Id = "TestId",
            })

            local Instance1 = Instance.new("Part")
            Instance1:AddTag("NexusReplicationReferencedInstance")
            Instance1:SetAttribute("NexusReplicationInstanceId", "TestIntanceId1")
            table.insert(TestInstances, Instance1)

            local Instance2 = Instance.new("Part")
            Instance2:AddTag("NexusReplicationReferencedInstance")
            Instance2:SetAttribute("NexusReplicationInstanceId", "TestIntanceId2")
            table.insert(TestInstances, Instance2)

            local Instance3 = Instance.new("Part")
            Instance3:AddTag("NexusReplicationReferencedInstance")
            Instance3:SetAttribute("NexusReplicationInstanceId", "TestIntanceId3")
            table.insert(TestInstances, Instance3)

            TestClientReplication:_HandleReplicationData({
                Objects = {
                    TestId = {
                        {
                            Key = "TestKey1",
                            Value = {__InstanceId = "TestIntanceId1"},
                        } :: any,
                        {
                            Key = "TestKey2",
                            Value = {{__InstanceId = "TestIntanceId2"}, {__InstanceId = "TestIntanceId3"}},
                        },
                    },
                },
                Events = {},
            })

            expect(TestObject.TestKey1).to.equal(nil)
            expect(#TestObject.TestKey2).to.equal(0)

            Instance1.Parent = ReplicatedStorage
            Instance2.Parent = ReplicatedStorage
            Instance3.Parent = ReplicatedStorage
            task.wait()

            expect(TestObject.TestKey1).to.equal(Instance1)
            expect(TestObject.TestKey2[1]).to.equal(Instance2)
            expect(TestObject.TestKey2[2]).to.equal(Instance3)
        end)

        it("should not fire events for unknown objects.", function()
            TestClientReplication:_HandleReplicationData({
                Objects = {},
                Events = {
                    TestId = {
                        {
                            Name = "TestEvent",
                            Arguments = {},
                        },
                    },
                },
            })
        end)

        it("should fire events.", function()
            local TestObject = ReplicatedObject.new({
                Id = "TestId",
            })
            local Event1Call, Event2Call = nil, nil
            TestObject:GetEvent("TestEvent1"):Connect(function(...)
                Event1Call = {...}
            end)
            TestObject:GetEvent("TestEvent2"):Connect(function(...)
                Event2Call = {...}
            end)

            TestClientReplication:_HandleReplicationData({
                Objects = {},
                Events = {
                    TestId = {
                        {
                            Name = "TestEvent1",
                            Arguments = {},
                        },
                        {
                            Name = "TestEvent2",
                            Arguments = {1 :: any, nil, 3},
                        },
                    },
                },
            })
        
            task.wait()
            expect(#Event1Call).to.equal(0)
            expect(Event2Call[1]).to.equal(1)
            expect(Event2Call[2]).to.equal(nil)
            expect(Event2Call[3]).to.equal(3)
        end)
    end)
end