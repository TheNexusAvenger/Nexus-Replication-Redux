--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventQueue = require(ReplicatedStorage.Packages.NexusReplicationRedux.Event.EventQueue)

return function()
    describe("An EventQueue", function()
        local TestEventQueue, TestBindableEvent = nil, nil
        local TestEventCalls = {}
        beforeEach(function()
            TestEventQueue = EventQueue.new()
            TestBindableEvent = Instance.new("BindableEvent")

            local CurrentTestEventCalls = TestEventCalls
            TestBindableEvent.Event:Connect(function(...)
                table.insert(CurrentTestEventCalls, table.pack(...))
            end)
        end)

        afterEach(function()
            TestEventCalls = {}
        end)

        it("should fire events when the queue isn't paused.", function()
            TestEventQueue:Fire(TestBindableEvent, {})
            TestEventQueue:Fire(TestBindableEvent, {"1"})
            TestEventQueue:Fire(TestBindableEvent, {"1", nil :: any, "3"})

            task.wait()
            expect(#TestEventCalls).to.equal(3)
            expect(#TestEventCalls[1]).to.equal(0)
            expect(#TestEventCalls[2]).to.equal(1)
            expect(TestEventCalls[2][1]).to.equal("1")
            expect(TestEventCalls[3][1]).to.equal("1")
            expect(TestEventCalls[3][2]).to.equal(nil)
            expect(TestEventCalls[3][3]).to.equal("3")
        end)

        it("should not fire events when the queue is paused.", function()
            TestEventQueue:Pause()
            TestEventQueue:Fire(TestBindableEvent, {"1"})

            task.wait()
            expect(#TestEventCalls).to.equal(0)
        end)

        it("should fire events in the queue after being unpaused.", function()
            TestEventQueue:Pause()
            TestEventQueue:Fire(TestBindableEvent, {"1"})

            task.wait()
            expect(#TestEventQueue).to.equal(0)

            TestEventQueue:Resume()
            task.wait()
            expect(#TestEventCalls).to.equal(1)
            expect(#TestEventCalls[1]).to.equal(1)
            expect(TestEventCalls[1][1]).to.equal("1")
        end)
    end)
end