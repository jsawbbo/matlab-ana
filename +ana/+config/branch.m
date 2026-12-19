classdef branch < ana.config.hierarchy & ...
                  ana.concept.dot & matlab.mixin.Scalar
    %ana.config.branch      Organizational branch of a configuration tree.
    %
    %   Configurations in ANA are organized hierarchically. Branches
    %   provide the organizational structure of configurations, whereas
    %   nodes represent configuration data.
    %
    %   A branch associates unique navigation keys with subordinate
    %   branches or configuration files. Both are instances of
    %   ana.config.hierarchy and are identified by their navigation paths.
    %
    %   Individual children are accessed through dot indexing. Unlike
    %   assignment to configuration nodes, assignment to a branch
    %   associates an object rather than assigning configuration data.
    %
    %   Branches manage the association of their children, including
    %   their parent references. Removing a child from a branch does
    %   not modify the child's contents.
    %
    %   Branches may be constructed and manipulated independently of
    %   a scheme. Relative navigation paths allow independently
    %   organized configuration hierarchies, whereas absolute paths
    %   identify locations in the global configuration hierarchy.
    %
    %   The global configuration hierarchy is accessible through the
    %   Config property of ana.session.
    %
    %   Registered schemes extend the navigation interface by
    %   describing available branches and configuration files.
    %   Subordinate objects are instantiated on demand when accessed.
    %   Enumerating available children does not instantiate them.
    %
    % See also: ana.config.hierarchy, ana.config.file, ana.config.scheme,
    %           ana.config.node, ana.session

    %% PROPERTIES
    properties(SetAccess = protected)
        PrivateData_ = [];              % Representation of encapsulated data.
    end

    %% INTERNAL
    methods (Hidden, Access=protected)
        function serialize_(obj, wr, options)
            %SAVE_ Emit the child nodes as a YAML mapping.
            arguments
                obj
                wr (1,1) ana.io.writer
                options.Comment (1,1) {mustBeNumericOrLogical} = true
            end

            names = obj.fieldnames();
            for k = 1:numel(names)
                name = names{k};
                if doHas(obj, name)
                    wr.ensureln();
                    wr.putln("%s:", name);
                    child = doGet(obj, name);
                    wr.indent(+1);
                    serialize_(child, wr, Comment=options.Comment);
                    wr.indent(-1);
                end
            end
        end
    end

    %% PUBLIC
    methods
        function obj = branch(index, options)
            %BRANCH     Construct a branch from an index path or a branch scheme.
            %
            %   A scheme can be supplied as a struct or ana.config.scheme.
            %   Scheme= also accepts a registered scheme identity. Parent=
            %   establishes a parent reference.
            %
            arguments
                index = []
                options.Parent = []
                options.Scheme = []
                options.Hierarchy = true
            end

            sch = options.Scheme;
            if isempty(sch) && ~isempty(index)
                [tf,identity] = ana.config.scheme.has(index);
                if tf
                    sch = ana.config.scheme.load(identity);
                end
            end
            obj@ana.config.hierarchy(index,Parent=options.Parent,Scheme=sch,Hierarchy=options.Hierarchy);
            [obj,foreign] = instance(obj, options.Hierarchy);
            if foreign
                return
            end

            obj.PrivateData_ = ana.type.dict();
        end

        function clear(obj,key)
            %CLEAR   Remove instantiated children from the branch.
            %
            %   Without an argument, removes all instantiated children
            %   (but does not handle their life time). Registered schemes 
            %   remain unaffected and their associated objects may be 
            %   instantiated again upon subsequent access.
            %
            arguments
                obj ana.config.branch
                key = []
            end
        
            if nargin == 1
                fields = fieldnames(obj.PrivateData_);
                for k = 1:numel(fields)
                    unlink(obj.PrivateData_.(fields{k}));
                end
                obj.PrivateData_ = ana.type.dict();
            elseif isfield(obj.PrivateData_,key)
                unlink(obj.PrivateData_.(key));
                obj.PrivateData_ = rmfield(obj.PrivateData_,key);
            end
        end
    end

    %% DOT ACCESS
    methods(Access=protected)
        function value = doGet(obj, name)
            if ~isfield(obj.PrivateData_, name)
                % auto-load from scheme
                [tf,identity] = ana.config.scheme.has(obj.PrivateIndex_ / name);
                if ~tf
                    error("ANA:Config:NoSuchKey", "Unknown index '%s'.", string(obj.PrivateIndex_ / name))
                end
                sch = ana.config.scheme.load(identity);
                [avail,alt] = sch.available();
                if ~avail
                    error("ANA:Config:Unavailable", "%s", alt)
                end
                switch (sch.kind())
                    case 'branch'
                        obj.PrivateData_.(name) = ana.config.branch(obj.PrivateIndex_ / name, ...
                            Parent=obj, Scheme=sch, ...
                            Hierarchy=false);
                    case 'config'
                        obj.PrivateData_.(name) = ana.config.file( ...
                            Parent=obj, Scheme=sch, ...
                            Hierarchy=false);
                    otherwise
                        error("ANA:Config:NoSuchKey", "Index '%s' is not valid.", string(obj.PrivateIndex_ / name))
                end
            end

            value = obj.PrivateData_.(name);
        end

        function [tf,sch] = doHas_(obj,name)
            tf = isfield(obj.PrivateData_, name);
            sch = [];

            % if not populated, check if can be 
            if ~tf && obj.PrivateIndex_.isabsolute()
                [tf,identity] = ana.config.scheme.has(obj.PrivateIndex_ / name);
                if tf
                    sch = ana.config.scheme.load(obj.PrivateIndex_ / name);
                end
            end
        end

        function tf = doHas(obj, name)
            [tf,sch] = doHas_(obj,name);
            if tf && ~isempty(sch)
                tf = sch.available();
            end
        end

        function obj = doSet(obj, name, child)
            % Establish an association with a subordinate hierarchy object.
        
            if ~isa(child, 'ana.config.hierarchy')
                error("ANA:Config:InvalidChild", ...
                    "A branch may only contain hierarchy objects.")
            end
        
            % Check navigation identity.
            index = obj.PrivateIndex_ / name;
            if ~(child.index() == index)
                error("ANA:Config:InvalidIndex", ...
                    "The child's index does not match its intended location.")
            end
            
            % Check availability within the global hierarchy.
            if index.isabsolute()
                [tf,identity] = ana.config.scheme.has(index);
                if ~tf
                    error("ANA:Config:NoSuchKey", "Unknown index '%s'.", string(index))
                end
                sch = ana.config.scheme.load(identity);
                [avail,alt] = sch.available();
            
                if ~avail
                    error("ANA:Config:Unavailable", "%s", alt)
                end
            end
        
            % Check existing association.
            parent = child.parent();
        
            if ~isempty(parent) && ~isequal(parent, obj)
                error("ANA:Config:AlreadyAssociated", ...
                    "The child already belongs to another parent.")
            end
        
            % Check for replacement.
            if isfield(obj.PrivateData_, name)
                previous = obj.PrivateData_.(name);
        
                % Chained assignment may have modified the existing child.
                if strcmp(class(previous), class(child)) && previous == child
                    return
                end
        
                unlink(previous);
            end
        
            % Establish the association.
            child.PrivateParent_ = obj;
            obj.PrivateData_.(name) = child;
        end
    end

    methods
        function fields = fieldnames(obj)
            fields = ana.config.scheme.fields(obj.PrivateIndex_);
            if isempty(fields)
                fields = fieldnames(obj.PrivateData_);
            end
        end

        function obj = rmfield(obj, field)
            clear(obj,field);
        end
    end

end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
