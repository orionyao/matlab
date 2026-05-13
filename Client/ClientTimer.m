classdef ClientTimer < handle

    properties ( Access = private)
        timerObj timer
    end

    methods ( Access = public )

        function obj = ClientTimer(length, functOnCompletion, app)
            obj.timerObj = timer("ExecutionMode", "singleShot", "StartDelay", length);
            obj.timerObj.TimerFcn = @(src, event) functOnCompletion(app, src, event);
        end

        function Reset(obj)
            stop(obj.timerObj);
            start(obj.timerObj);
        end
    end
end