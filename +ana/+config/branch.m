classdef branch < ana.config.node.base & ana.type.dict
    %ana.config.branch      Configuration branch.
    %
    %   Branches organize the configuration tree. Each dictionary entry
    %   is an immediate child branch.
    %

    %% PROPERTIES
    properties(SetAccess = protected)
        Index = strings(1,0)            % Branch index (local part only).
    end

    properties (Access = private)
        IndexPrefix_ = strings(1,0)     % Path prefix supplied at construction.
    end

    methods
        function obj = branch(location, options)
            %BRANCH     Construct a branch from an index path or a branch scheme.
            %
            %   A scheme can be supplied as a struct or ana.config.scheme.
            %   Scheme= also accepts a registered scheme index. Parent=
            %   attaches the branch to its parent during construction.
            %
            arguments
                location = []
                options.Parent = []
                options.Scheme = []
            end

            if isstruct(location) || isa(location, 'ana.config.scheme')
                if ~isempty(options.Scheme)
                    error("ANA:Config:InvalidBranchScheme", "Supply the branch scheme only once.")
                end
                options.Scheme = location;
                location = [];
            end

            if ~isempty(options.Scheme)
                sch = ana.config.scheme(options.Scheme);
                kind = sch.kind();
                if ~strcmp(kind, 'branch') && ~(isa(obj, 'ana.config.file') && strcmp(kind, 'config'))
                    error("ANA:Config:InvalidBranchScheme", "Expected a scheme for this kind of branch.")
                end
                obj.PrivateScheme_ = sch;
                if strcmp(kind, 'config')
                    obj.PrivateType_ = sch.type();
                end
                if isempty(location)
                    doc = sch.Scheme;
                    if isfield(doc, 'key')
                        location = doc.key;
                    elseif isfield(doc, 'index')
                        location = doc.index;
                    elseif ischar(options.Scheme) || isstring(options.Scheme)
                        location = options.Scheme;
                    end
                end
            end

            parts = ana.config.branch.indexParts(location);
            if ~isempty(parts)
                obj.Index = parts(end);
                obj.IndexPrefix_ = parts(1:end-1);
            end

            if ~isempty(options.Parent)
                obj.attachTo(options.Parent);
            end
        end

        function disp(obj)
            disp@ana.type.dict(obj);
        end

        function display(obj) %#ok<DISPLAY>
            ana.type.display(obj, inputname(1));
        end

        function data = get(obj)
            %GET Return the values of the branch's immediate children.
            names = obj.fieldnames();
            if all(cellfun(@isvarname, names))
                data = struct();
            else
                data = ana.type.dict();
            end
            for k = 1:numel(names)
                child = doGet(obj, names{k});
                data.(names{k}) = child.get();
            end
        end

        function [partial, missing] = ispartial(obj, missing, key)
            %ISPARTIAL Check the branch's children for missing required values.
            arguments
                obj
                missing = {}
                key = {}
            end
            partial = false;
            names = obj.fieldnames();
            for k = 1:numel(names)
                child = doGet(obj, names{k});
                [childPartial, missing] = child.ispartial(missing, [key; names(k)]);
                partial = partial || childPartial;
            end
        end

        function res = index(obj)
            %INDEX Get the navigation path as a row vector of string segments.
            if isempty(obj.PrivateParent_)
                res = [obj.IndexPrefix_, obj.Index];
            else
                res = [index(obj.PrivateParent_), obj.Index];
            end
        end

        function obj = rmfield(obj, names)
            %RMFIELD Remove child branches and detach them from this parent.
            names = unique(string(names), 'stable');
            names = names(doHas(obj, names));
            for name = reshape(names, 1, [])
                child = doGet(obj, name);
                obj = rmfield@ana.type.dict(obj, name);
                child.PrivateParent_ = [];
            end
        end
    end

    methods (Hidden, Access=protected)
        function save_(obj, fd, options)
            %SAVE_ Emit the child nodes as a YAML mapping.
            arguments
                obj
                fd (1,1) double
                options.Level (1,1) {mustBeInteger,mustBeNonnegative} = 0
                options.Comment (1,1) {mustBeNumericOrLogical} = true
            end
            names = obj.fieldnames();
            if isempty(names)
                if options.Level == 0
                    fprintf(fd, "{}\n");
                else
                    fprintf(fd, " {}");
                end
                return
            end

            for k = 1:numel(names)
                if k > 1 || options.Level > 0
                    fprintf(fd, "\n");
                end
                indent_s = pad("", ana.default.YAMLIndentation*options.Level);
                fprintf(fd, "%s%s:", indent_s, ana.file.yaml.key2str(names{k}));
                child = doGet(obj, names{k});
                save_(child, fd, Level=options.Level+1, Comment=options.Comment);
            end
            if options.Level == 0
                fprintf(fd, "\n");
            end
        end
    end

    methods (Access = protected)
        function attachTo(obj, parent)
            if ~isa(parent, 'ana.config.branch') || ~isscalar(parent) || isempty(obj.Index)
                error("ANA:Config:InvalidBranchParent", "A named branch requires a scalar branch as its parent.")
            end
            doSet(parent, obj.Index, obj);
        end

        function obj = doSet(obj, name, child)
            name = string(name);
            if isa(child, 'double') && isequal(child, [])
                obj = rmfield(obj, name);
                return
            end
            if ~isa(child, 'ana.config.branch') || ~isscalar(child) || ~isvalid(child)
                error("ANA:Config:InvalidChildBranch", "A child must be a scalar configuration branch.")
            end
            if ~isequal(ana.config.branch.indexParts(name), name) || isprop(obj, name)
                error("ANA:Config:InvalidBranchIndex", "Invalid child branch key '%s'.", name)
            end
            if ~isempty(child.Index) && child.Index ~= name
                error("ANA:Config:InvalidBranchIndex", "Child branch '%s' cannot be assigned under key '%s'.", child.Index, name)
            end
            if ~isempty(child.PrivateParent_) && child.PrivateParent_ ~= obj
                error("ANA:Config:InvalidBranchParent", "The child branch already belongs to another parent.")
            end
            if ~isempty(child.IndexPrefix_) && ~isequal(child.IndexPrefix_, index(obj))
                error("ANA:Config:InvalidBranchIndex", "The child branch index does not match the parent path.")
            end

            ancestor = obj;
            while ~isempty(ancestor)
                if ancestor == child
                    error("ANA:Config:BranchCycle", "A branch cannot contain itself or an ancestor.")
                end
                ancestor = ancestor.PrivateParent_;
            end

            if doHas(obj, name)
                previous = doGet(obj, name);
                if previous == child
                    return
                end
            else
                previous = [];
            end
            obj = doSet@ana.type.dict(obj, name, child);
            child.Index = name;
            child.PrivateParent_ = obj;
            if ~isempty(previous)
                previous.PrivateParent_ = [];
            end
        end
    end

    methods (Static, Access = private)
        function parts = indexParts(location)
            parts = strings(1,0);
            if isempty(location)
                return
            end
            if ~(ischar(location) && isrow(location)) && ~(isstring(location) && isrow(location))
                error("ANA:Config:InvalidBranchIndex", "Expected an index path or a row vector of path segments.")
            end
            location = string(location);
            if any(ismissing(location))
                error("ANA:Config:InvalidBranchIndex", "A branch index cannot contain missing segments.")
            end
            if isscalar(location)
                if location == "/"
                    return
                end
                if startsWith(location, "/")
                    location = extractAfter(location, 1);
                end
                location = reshape(split(location, "/"), 1, []);
            end
            if any(location == "" | location == "." | location == ".." | contains(location, "/"))
                error("ANA:Config:InvalidBranchIndex", "A branch index must contain valid path segments.")
            end
            parts = location;
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
