classdef (Abstract, HandleCompatible) paren < matlab.mixin.indexing.RedefinesParen
    %ana.concept.paren     Parentheses indexing for container objects.
    %
    %   Derived classes implement three protected storage hooks:
    %
    %       value = doParenGet(obj, indices)
    %       obj   = doParenSet(obj, indices, value)
    %       obj   = doParenDelete(obj, indices)
    %
    %   Indices is the cell array of subscripts from the first parentheses
    %   operation, in the order supplied. A selection is one MATLAB value,
    %   which may itself be an array, a child node, or a container. The hooks
    %   determine index validity, selection shape, and assignment semantics.
    %
    %   obj(i,j,...) reads a selection. obj(i,j,...) = value writes one.
    %   MATLAB routes obj(i,j,...) = [] to the deletion hook. Chained indexing
    %   operates on the selection. Chained assignment reads the selection,
    %   applies the remaining operations, and writes the result back through
    %   doParenSet. Handle containers can use that hook to recognize an
    %   existing child handle that was modified in place.
    %
    %   Derived classes also implement size, cat, and static empty, as
    %   required by matlab.mixin.indexing.RedefinesParen. The size method
    %   defines the dimensions used by end. Both handle and value classes
    %   are supported, and the mixin can be combined with ana.concept.dot.
    %
    %   See also ana.concept.dot, matlab.mixin.indexing.RedefinesParen.

    methods (Abstract, Access=protected)
        %DOPARENGET Return the selected value for the supplied subscripts.
        value = doParenGet(obj, indices)

        %DOPARENSET Assign a value to the supplied subscripts.
        obj = doParenSet(obj, indices, value)

        %DOPARENDELETE Remove the elements at the supplied subscripts.
        obj = doParenDelete(obj, indices)
    end

    methods (Access=protected)
        function varargout = parenReference(obj, indexOp)
            value = obj.doParenGet(indexOp(1).Indices);
            if isscalar(indexOp)
                varargout{1} = value;
            else
                [varargout{1:nargout}] = value.(indexOp(2:end));
            end
        end

        function obj = parenAssign(obj, indexOp, varargin)
            indices = indexOp(1).Indices;
            if isscalar(indexOp)
                value = varargin{1};
            else
                value = obj.doParenGet(indices);
                [value.(indexOp(2:end))] = varargin{:};
            end
            obj = obj.doParenSet(indices, value);
        end

        function obj = parenDelete(obj, indexOp)
            obj = obj.doParenDelete(indexOp(1).Indices);
        end

        function n = parenListLength(obj, indexOp, indexContext)
            if isscalar(indexOp)
                n = 1;
            else
                value = obj.doParenGet(indexOp(1).Indices);
                n = listLength(value, indexOp(2:end), indexContext);
            end
        end
    end
end
