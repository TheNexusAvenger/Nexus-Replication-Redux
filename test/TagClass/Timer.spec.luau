--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ReplicatedObject = require(ReplicatedStorage.Packages.NexusReplicationRedux.Object.ReplicatedObject)
local Timer = require(ReplicatedStorage.Packages.NexusReplicationRedux.TagClass.Timer)


return function()
    describe("A Timer", function()
        local TestTimerObject, TestTimer = nil, nil
        local MockTime = 5
        local DelayCallbacks = {}
        beforeEach(function()
            ReplicatedObject.BindToTag("Timer", Timer)
            TestTimerObject, TestTimer = Timer.Create()

            TestTimer._GetServerTime = function()
                return MockTime
            end
            TestTimer._Delay = function(_, DelaySeconds: number, Callback: () -> ()): ()
                table.insert(DelayCallbacks, {
                    Time = MockTime + DelaySeconds,
                    Callback = Callback,
                })
            end
        end)
        
        afterEach(function()
            TestTimerObject:Destroy()
            table.clear(ReplicatedObject._TagsToClasses)
            table.clear(DelayCallbacks)
        end)

        local function AdvanceTime(Time: number): ()
            MockTime += Time

            for i = #DelayCallbacks, 1, -1 do
                local DelayCallback = DelayCallbacks[i]
                if MockTime < DelayCallback.Time then continue end
                DelayCallback.Callback()
                table.remove(DelayCallbacks, i)
            end
        end

        it("should start.", function()
            TestTimer:SetDuration(0.2)
            expect(TestTimerObject.State).to.equal("STOPPED")
            expect(TestTimer.State).to.equal("STOPPED")
            expect(TestTimer:GetRemainingTime()).to.be.equal(0.2, 0.025)
            TestTimer:Start()
            expect(TestTimerObject.State).to.equal("ACTIVE")
            expect(TestTimer.State).to.equal("ACTIVE")
            expect(TestTimer:GetRemainingTime()).to.be.equal(0.2, 0.025)

            AdvanceTime(0.1)
            expect(TestTimerObject.State).to.equal("ACTIVE")
            expect(TestTimer.State).to.equal("ACTIVE")
            expect(TestTimer:GetRemainingTime()).to.be.near(0.1, 0.025)
            TestTimer:Start()

            AdvanceTime(0.15)
            expect(TestTimerObject.State).to.equal("COMPLETE")
            expect(TestTimer.State).to.equal("COMPLETE")
            expect(TestTimer:GetRemainingTime()).to.be.equal(0)
            TestTimer:Start()
            expect(TestTimerObject.State).to.equal("COMPLETE")
            expect(TestTimer.State).to.equal("COMPLETE")
        end)

        it("should stop.", function()
            TestTimer:SetDuration(0.2)
            expect(TestTimer.State).to.equal("STOPPED")
            expect(TestTimer:GetRemainingTime()).to.be.near(0.2, 0.025)
            TestTimer:Start()
            expect(TestTimer.State).to.equal("ACTIVE")
            expect(TestTimer:GetRemainingTime()).to.be.near(0.2, 0.025)

            AdvanceTime(0.1)
            TestTimer:Stop()
            expect(TestTimer.State).to.equal("STOPPED")
            expect(TestTimer:GetRemainingTime()).to.be.near(0.1, 0.025)
            
            AdvanceTime(0.1)
            TestTimer:Start()
            expect(TestTimer.State).to.equal("ACTIVE")
            expect(TestTimer:GetRemainingTime()).to.be.near(0.1, 0.025)

            AdvanceTime(0.05)
            expect(TestTimer.State).to.equal("ACTIVE")
            expect(TestTimer:GetRemainingTime()).to.be.near(0.05, 0.025)

            AdvanceTime(0.1)
            expect(TestTimer.State).to.equal("COMPLETE")
            expect(TestTimer:GetRemainingTime()).to.be.near(0, 0.025)
            TestTimer:Start()
            expect(TestTimer.State).to.equal("COMPLETE")
            TestTimer:Stop()
            expect(TestTimer.State).to.equal("COMPLETE")
            expect(TestTimer:GetRemainingTime()).to.be.near(0, 0.025)
        end)

        it("should complete.", function()
            TestTimer:SetDuration(0.2)
            expect(TestTimer.State).to.equal("STOPPED")
            TestTimer:Start()
            
            AdvanceTime(0.1)
            TestTimer:Complete()
            expect(TestTimer.State).to.equal("COMPLETE")
            expect(TestTimer:GetRemainingTime()).to.be.near(0, 0.025)
            
            AdvanceTime(0.15)
            expect(TestTimer.State).to.equal("COMPLETE")
            expect(TestTimer:GetRemainingTime()).to.be.near(0, 0.025)
        end)
    end)
end