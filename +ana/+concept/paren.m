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
    %   doParenSet with the same subscripts. The two hooks must use compatible
    %   representations. For example, obj(i).name = value reads the selection
    %   at i, changes its name, and passes the updated selection to doParenSet.
    %
    %   Derived classes also implement size, cat, and static empty, as
    %   required by matlab.mixin.indexing.RedefinesParen. The size method
    %   defines the dimensions used by end. Both handle and value classes
    %   are supported, and the mixin can be combined with ana.concept.dot.
    %
    %   See also ana.concept.dot, matlab.mixin.indexing.RedefinesParen.

    methods (Abstract, Access=protected)
        %DOPARENGET Return the selected value for the supplied subscripts.
        %
        %   Return a single value representing the whole selection, even
        %   when multiple elements are selected. Its type and shape determine
        %   how subsequent indexing behaves. The mixin can call this hook
        %   while determining comma-separated list length, so reading a
        %   selection should have no side effects.
        %
        value = doParenGet(obj, indices)

        %DOPARENSET Assign a value to the supplied subscripts.
        %
        %   A direct assignment passes the right-hand side. A chained
        %   assignment passes the modified selection returned by doParenGet.
        %   Accept that representation for the same subscripts. For example,
        %   if the getter returns a wrapper but storage uses a plain array,
        %   unwrap the selection here before writing it. If the selection is
        %   an existing child handle, the chained operation may already have
        %   updated it in place. Preserve its identity when writing it back.
        %   Return the updated container so changes persist for value classes.
        %
        obj = doParenSet(obj, indices, value)

        %DOPARENDELETE Remove the elements at the supplied subscripts.
        %
        %   This hook handles direct deletion, such as obj(i) = []. The
        %   subclass defines which selections can be removed and how removal
        %   changes the container's shape. A deletion within a selection,
        %   such as obj(i).items(j) = [], instead writes the modified
        %   selection back through doParenSet. Return the updated container.
        %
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

    methods
        function [varargout] = cat(varargin)
            error("ANA:Concept:UnsupportedOperation", ...
                "Concatenation is not supported for objects of this class.")
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
