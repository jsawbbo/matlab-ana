classdef (HandleCompatible) dot_fixture < ...
        ana.concept.dot & matlab.mixin.Scalar

    properties (Access = private)
        Data_ = struct()
    end

    properties
        PublicValue = 0
    end

    methods (Access = protected)
        function value = doGet(obj, name)
            value = obj.Data_.(name);
        end

        function obj = doSet(obj, name, value)
            obj.Data_.(name) = value;
        end

        function tf = doHas(obj, name)
            tf = isfield(obj.Data_, name);
        end

        function res = restricted(~, ~)
            res = -1;
        end
    end

    methods
        function names = fieldnames(obj)
            names = fieldnames(obj.Data_);
        end
    end

    methods
        function [a,b] = pair(~)
            a = 1;
            b = 2;
        end

        function res = makeStruct(~)
            res = struct('answer', 42);
        end

        function res = fail(~, ~)
            error("MATLAB:UndefinedFunction", "Intentional error.");
        end

        function ping(~)
        end
    end
end
