classdef (HandleCompatible) paren_fixture < ana.concept.paren
    properties (Access=private)
        Data_
    end

    methods
        function obj = paren_fixture(data)
            obj.Data_ = data;
        end

        function varargout = size(obj, varargin)
            [varargout{1:nargout}] = size(obj.Data_, varargin{:});
        end

        function result = cat(dim, varargin)
            data = cellfun(@(obj) obj.Data_, varargin, 'UniformOutput', false);
            result = feval(class(varargin{1}), cat(dim, data{:}));
        end
    end

    methods (Static)
        function obj = empty(varargin)
            obj = paren_fixture(double.empty(varargin{:}));
        end
    end

    methods (Access=protected)
        function value = doParenGet(obj, indices)
            value = obj.Data_(indices{:});
        end

        function obj = doParenSet(obj, indices, value)
            obj.Data_(indices{:}) = value;
        end

        function obj = doParenDelete(obj, indices)
            obj.Data_(indices{:}) = [];
        end
    end
end
