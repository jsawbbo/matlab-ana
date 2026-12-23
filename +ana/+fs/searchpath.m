classdef searchpath < ana.concept.paren
    %ana.fs.searchpath      Ordered collection of file-system search locations.
    %
    %   Construct a search path from individual locations, cell arrays of
    %   locations or a mixture of both. Each location must be a nonempty
    %   path, path text or a file-system URL. Locations need not exist.
    %
    %   Use one subscript. A selection of one entry returns an ana.fs.path.
    %   Empty and multiple selections return a row-shaped search path in
    %   selection order. Brace indexing and concatenation are unsupported.
    %
    %   Assign a location or another search path to replace entries.
    %   Append without leaving gaps and use [] to delete entries.
    %   Changes to a copy do not affect the original search path.
    %
    %   sp = ana.fs.searchpath("data", {"archive", "backup"});
    %   sp(end+1) = "scratch";
    %   sp(2:3) = sp([3 2]);
    %   first = sp(1);
    %   sp(2) = [];
    %   file = sp.find("notes.txt");
    %
    %   See also ana.fs.path, ana.fs.find, ana.concept.paren.

    properties (SetAccess=protected)
        Paths = cell(1, 0)    % Locations in search order.
    end

    methods (Static)
        function out = empty()
            %EMPTY Return a search path with no locations.
            out = ana.fs.searchpath();
        end
    end

    methods
        function varargout = size(obj, varargin)
            %SIZE Return the dimensions of the row of search locations.
            [varargout{1:nargout}] = size(obj.Paths, varargin{:});
        end
    end

    methods (Access=protected)
        function value = doParenGet(obj, indices)
            %DOPARENGET Return one path or a search path in selection order.
            index = subscript(indices);
            paths = obj.Paths(index);
            if isscalar(paths)
                value = paths{1};
            else
                value = obj;
                value.Paths = reshape(paths, 1, []);
            end
        end

        function obj = doParenSet(obj, indices, value)
            %DOPARENSET Replace or append locations, including chained edits.
            index = subscript(indices);
            if isa(value, 'ana.fs.searchpath')
                paths = value.Paths;
            else
                paths = {location(value)};
            end

            % Every new position must be assigned, even for reordered indices.
            n = numel(obj.Paths);
            if isnumeric(index)
                added = unique(index(index > n));
                if ~isempty(added) && double(added(end)) - n ~= numel(added)
                    error("ANA:SearchPath:Gap", "Cannot skip search locations.");
                end
            end

            if isempty(paths)
                if ~isempty(obj.Paths(index))
                    error("ANA:SearchPath:EmptyAssignment", ...
                        "Use [] to delete search locations.");
                end
                return
            end
            obj.Paths(index) = paths;
            obj.Paths = reshape(obj.Paths, 1, []);
        end

        function obj = doParenDelete(obj, indices)
            %DOPARENDELETE Remove selected entries and retain a row when empty.
            index = subscript(indices);
            obj.Paths(index) = [];
            obj.Paths = reshape(obj.Paths, 1, []);
        end
    end

    methods
        function obj = searchpath(varargin)
            %SEARCHPATH Append arguments in order, reading cells in linear order.
            for k = 1:nargin
                entries = varargin{k};
                if ~iscell(entries)
                    entries = {entries};
                end
                for j = 1:numel(entries)
                    obj.Paths{end+1} = location(entries{j});
                end
            end
        end

        function res = find(obj,path)
            %FIND       Return the first existing file or directory.
            %
            % Supply a relative path to append to each search location.
            % Returns an ana.fs.path instance, or [] if no match exists.
            % A cell array of queries returns a cell array of the same size
            % with an independent result for each query.
            %
            arguments
                obj ana.fs.searchpath
                path
            end

            if iscell(path)
                res = cell(size(path));
                for i = 1:numel(path)
                    res{i} = obj.find(path{i});
                end
            else
                path = ana.fs.path(path);

                for i = 1:numel(obj.Paths)
                    p = obj.Paths{i} / path;
                    if isfile(p) || isfolder(p)
                        res = p;
                        return;
                    end
                end

                res = [];
            end
        end
    end
end

function index = subscript(indices)
    %SUBSCRIPT Require one subscript and express logical masks as positions.
    if numel(indices) ~= 1
        error("ANA:SearchPath:InvalidIndex", "Use one search path subscript.");
    end
    index = indices{1};
    if islogical(index)
        index = find(index);
    elseif ~isnumeric(index) && ~isequal(index, ':')
        error("ANA:SearchPath:InvalidIndex", "Expected numeric or logical indices or a colon.");
    end
end

function p = location(value)
    %LOCATION Convert one search location without discarding path metadata.
    if isa(value, 'ana.fs.path')
        p = value;
    elseif (isstring(value) && isscalar(value)) || (ischar(value) && isrow(value)) || ...
            isa(value, 'ana.type.url') && isscalar(value)
        p = ana.fs.path(value);
    else
        error("ANA:SearchPath:InvalidLocation", "Expected a single search location.");
    end
    if isempty(p) || any(ismissing(p.Parts))
        error("ANA:SearchPath:InvalidLocation", "Expected a nonempty path.");
    end
end

% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
