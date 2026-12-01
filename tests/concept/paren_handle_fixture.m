classdef paren_handle_fixture < handle & paren_fixture
    methods
        function obj = paren_handle_fixture(data)
            obj@paren_fixture(data);
        end
    end

    methods (Static)
        function obj = empty(varargin)
            obj = paren_handle_fixture(double.empty(varargin{:}));
        end
    end
end
