classdef dict < ana.config.node.base & ana.concept.dot & matlab.mixin.Scalar
    %ana.config.node.dict       Representation of a key-value mapping.
    %
    %   A dictionary is a container node in the configuration hierarchy.
    %   It contains subordinate configuration nodes identified by unique
    %   string keys. The subordinate nodes may be of different node types.
    %
    %   Individual nodes are accessed through dot indexing, whereas get()
    %   returns their contents as a scalar structure or an ana.type.dict
    %   instance, depending on the compatibility of the keys with MATLAB
    %   structure field names.
    %
    %   Dictionaries may be constructed and manipulated independently
    %   of a scheme. An associated scheme defines the admissible keys,
    %   the structure and constraints of subordinate nodes, their default
    %   contents and documentation.
    %
    % See also: ana.config.node.base, ana.config.node.leaf, ana.type.dict

    %% INTERNAL
    methods (Access=protected)
        function serialize_(obj,wr,options)
            arguments
                obj ana.config.node.dict
                wr (1,1) ana.io.writer
                options.Comment (1,1) {mustBeNumericOrLogical} = true
            end

            keys = fieldnames(obj.PrivateData_);

            if isempty(keys)
                wr.put("{}");
                return
            end

            for k = 1:numel(keys)
                wr.ensureln();

                node = obj.PrivateData_.(keys{k});

                % comment
                if options.Comment && node.hasscheme()
                    follow_comments = node.PrivateScheme_.comment(wr,Column=wr.Level);
                else
                    follow_comments = options.Comment;
                end

                % key
                wr.put("%s: ", ana.file.yaml.key2str(keys{k}));

                % value
                wr.indent(+1);
                serialize_(node,wr,Comment=follow_comments);
                wr.indent(-1);
            end
        end

        function node = build_(obj,sch)
            switch type(sch)
                case "dict"
                    node = ana.config.node.dict(Parent=obj, Scheme=sch);
                case "table"
                    node = ana.config.node.table(Parent=obj, Scheme=sch);
                case "list"
                    node = ana.config.node.list(Parent=obj, Scheme=sch);
                otherwise
                    node = ana.config.node.leaf(Parent=obj, Scheme=sch);
            end
        end
    end
    
    methods 
        function [valid,reason] = validate(obj,key)
            %VALIDATE   Validate a prospective key assignment.
            %
            %   Checks whether the supplied key is admissible according
            %   to the associated scheme. Without a scheme, no
            %   scheme-defined restrictions are imposed.
            %
            %   Validation of the value to be assigned is the
            %   responsibility of the subordinate configuration node.
            %
            %   If validation fails, the method also returns a string
            %   describing the reason for failure.
            %
             
            reason = [];

            if obj.hasscheme()
                valid = ~isempty(obj.PrivateScheme_.get(key));
                if ~valid
                    reason = sprintf("Key '%s' is not in scheme.", key);
                end
            else
                valid = true;
            end
        end        

        function [complete,missing] = iscomplete(obj,missing,key)
            arguments
                obj ana.config.node.dict
                missing = {}
                key = {}
            end

            complete = true;

            %TODO: needs to be in the documentation, that "required" has no meaning for dict itself
            % required = ana.util.getfield(obj.PrivateScheme_.meta(), ["rules","required"]);

            % assemble list of keys
            nodes = obj.PrivateData_;
            names = fieldnames(nodes);

            if obj.hasscheme()
                %TODO: add keys to names, that are required in the scheme
            end

            % check existing
            for k = 1:numel(names)
                name = names{k};
                node = nodes.(name);
                [tmp,missing] = node.iscomplete(missing,[key;{name}]);
                complete = complete && tmp;
            end
        end
    end
    
    %% PUBLIC
    methods
        function obj = dict(options)
            %DICT           Construct an instance of this class
            arguments
                options.Parent = [];
                options.Scheme = [];
            end

            obj@ana.config.node.base(Parent=options.Parent,Scheme=options.Scheme);
            obj.reset();
        end
    end

    methods
        function res = get(obj)
            %GET Get the values of the nodes under their canonical keys.
            %
            arguments
                obj ana.config.node.dict
            end

            names = fieldnames(obj.PrivateData_);
            values = cell(size(names));
            for k = 1:numel(names)
                values{k} = get(doGet(obj, names{k}));
            end
            if isempty(names)
                res = struct();
            elseif all(cellfun(@isvarname, names))
                res = cell2struct(values, names, 1);
            else
                res = ana.type.dict(names, values);
            end
        end

        function set(obj,varargin)
            %SET    Assign key-value pairs.
            %
            % Syntax:
            %   obj.set(key,value,...)
            %   obj.set(key=value,...)
            %
            %   Assigns individual key-value pairs without modifying
            %   other entries.
            %
            %   obj.set(struct)
            %   obj.set(dict)
            %   obj.set({key,value,...})
            %
            %   Replaces the dictionary contents with the supplied
            %   key-value mapping.
            %
            %   Empty values are treated as values, not as instructions
            %   to remove entries. Use clear() to remove entries and
            %   reset() to restore scheme-defined default contents.
            %
            %   An empty numeric array ([]) is interpreted as the absence
            %   of a mapping and leaves the dictionary contents unchanged.
            %
            %   Assignment to an existing key does not change the kind
            %   of the associated node. The assigned value must be
            %   compatible with that node.
            %
            %   To associate a different kind of node with an existing
            %   key, remove the entry first.
            %
            %   Existing configuration nodes without a parent may be
            %   associated with new keys. The dictionary becomes the
            %   parent of such nodes.
            %
            % See also: get, clear, reset
            arguments
                obj ana.config.node.dict
            end
            arguments(Repeating)
                varargin
            end

            % ignoring []
            if isscalar(varargin) && isequal(varargin{1},[])
                return
            end

            % validate and assign
            if isscalar(varargin)
                s = varargin{1};
                if ana.type.dict.iscompatible(s)
                    obj.clear();

                    fn = fieldnames(s);
                    for k = 1:numel(fn)
                        obj.set(fn{k},s.(fn{k}));
                    end
                elseif iscell(s)
                    obj.clear();
                    
                    obj.set(s{:});
                else
                    error("ANA:Config:InvalidArgument", "Argument not recognized.")
                end
            elseif bitand(numel(varargin),1) == 0
                for k = 1:2:numel(varargin)
                    key = varargin{k};
                    value = varargin{k+1};

                    if isfield(obj.PrivateData_, key)
                        node = obj.PrivateData_.(key);
                        node.set(value);
                    else
                        [valid,msg] = obj.validate(key);
                        if ~valid
                            error("ANA:Config:ValidationFailed", "%s", msg)
                        end

                        if obj.hasscheme()
                            sch = obj.PrivateScheme_.get(key);
                        else
                            sch = [];
                        end
                        
                        if ~isempty(sch)
                            node = obj.build_(sch);
                            node.set(value);
                            obj.PrivateData_.(key) = node;
                        elseif isempty(ana.config.typeid(value))
                            if ana.type.dict.iscompatible(value)
                                node = ana.config.node.dict(Parent=obj,Scheme=sch);
                                node.set(value);            %VALIDATE   Validate a prospective key assignment.
                                %
                                %   Checks whether the supplied key is admissible according
                                %   to the associated scheme. Without a scheme, no
                                %   scheme-defined restrictions are imposed.
                                %
                                %   Validation of the value to be assigned is the
                                %   responsibility of the subordinate configuration node.
                                %
                                %   If validation fails, the method also returns a string
                                %   describing the reason for failure.
                                %

                                obj.PrivateData_.(key) = node;
                            elseif iscell(value)
                                node = ana.config.node.list(Parent=obj,Scheme=sch);
                                node.set(value);

                                obj.PrivateData_.(key) = node;
                            elseif isa(value, 'ana.config.node.base') % FIXME should only accept derived classes...
                                if ~isempty(value.PrivateParent_)
                                    error("ANA:Config:AlreadyAssociated", "Value to be assigned already has a parent.")
                                end
                                value.PrivateParent_ = obj;
                                obj.PrivateData_.(key) = value;
                            else
                                error("ANA:Config:InvalidType", "Trying to assign invalid type for key '%s'.", key)
                            end
                        else
                            obj.PrivateData_.(key) = ana.config.node.leaf(value,Parent=obj,Scheme=sch);
                        end
                    end
                end
            else
                error("ANA:Config:InvalidArgument", "Invalid argument count.")
            end
        end

        function clear(obj,key)
            arguments
                obj ana.config.node.dict
                key = []
            end

            if isempty(obj.PrivateData_)
                obj.PrivateData_ = ana.type.dict();
            end
        
            if nargin == 1
                fields = fieldnames(obj.PrivateData_);
                for k = 1:numel(fields)
                    obj.PrivateData_.(fields{k}).unlink();
                end
                obj.PrivateData_ = ana.type.dict();
            elseif isfield(obj.PrivateData_,key)
                obj.PrivateData_.unlink();
                obj.PrivateData_ = rmfield(obj.PrivateData_,key);
            end
        end

        function reset(obj)
            obj.clear();

            if obj.hasscheme()
                content = obj.PrivateScheme_.content();
                for k = 1:numel(content)
                    child = content{k};
                    obj.PrivateData_.(child.key()) = obj.build_(child);
                end
            end
        end
    end

    %% DOT ACCESS
    methods(Access=protected)
        function value = doGet(obj, name)
            value = obj.PrivateData_.(name);
        end

        function tf = doHas(obj, name)
            tf = isfield(obj.PrivateData_, name);
        end

        function obj = doSet(obj, name, value)
            % chained dot assignment has already updated the child handle
            if isa(value, 'ana.config.node.base') && doHas(obj, name) && ...
                    isequal(doGet(obj, name) == value, true)
                return
            end
            set(obj, name, value);
        end
    end

    methods
        function fields = fieldnames(obj)
            fields = fieldnames(obj.PrivateData_);
        end
        
        function obj = rmfield(obj, field)
            if isfield(obj.PrivateData_, field)
                obj.PrivateData_.unlink();
                obj.PrivateData_ = rmfield(obj.PrivateData_, field);
            end
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
