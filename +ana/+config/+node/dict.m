classdef dict < ana.config.node.base & ana.concept.dot & matlab.mixin.Scalar
    %ana.config.node.dict       A key-value pair mapping.
    %
    %
    % 

    %% HELPER
    methods (Hidden,Access=protected)
        function save_(obj,fd,options)
            arguments
                obj
                fd (1,1) double
                options.Level (1,1) {mustBeInteger,mustBeGreaterThan(options.Level,-1)} = 0
                options.Comment (1,1) {mustBeNumericOrLogical} = true
            end

            parent_list = isa(obj.PrivateParent_, "ana.config.node.list") || isa(obj.PrivateParent_, "ana.config.node.table");
            indent_column =ana.default.YAMLIndentation*options.Level;
            indent_s = pad("", indent_column);
            key = fieldnames(obj.PrivateData_);
            N = length(key);
            for i = 1:N
                if (options.Level > 0) && (i == 1) && ~parent_list
                    fprintf(fd,"\n");
                end
                node = obj.PrivateData_.(key{i});
                noindent = (i == 1) && parent_list;
                
                % comment
                if options.Comment && ~isempty(node.PrivateScheme_)
                    follow_comments = node.PrivateScheme_.comment(fd,Column=indent_column);
                else
                    follow_comments = options.Comment;
                end

                % key
                if ~noindent
                    fprintf(fd, indent_s);
                end
                fprintf(fd, "%s:", ana.file.yaml.key2str(key{i}));

                % value
                try
                    save_(node,fd,Level=options.Level+1,Comment=follow_comments);
                catch me
                    % FIXME what should we do?
                    rethrow(me)
                end
        
                % finalize
                if (i < N) || (options.Level == 0)
                    fprintf(fd, "\n");
                end
            end
        end        
    end
    
    %% SCHEME
    methods (Access = protected)
        function initialize(obj)
            obj.PrivateData_ = ana.type.dict;
            if ~isempty(obj.PrivateScheme_)
                content = obj.PrivateScheme_.content();
                for k = 1:numel(content)
                    child = content{k};
                    obj.PrivateData_.(child.key()) = createChild(obj, child);
                end
            end
        end

        function [valid,reason] = validate(obj,key)
            reason = [];
            sch = obj.PrivateScheme_;
            if isempty(sch)
                valid = true;
            else
                valid = ~isempty(sch.get(key));
                if ~valid
                    reason = sprintf("key '%s' is not in scheme", key);
                end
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
            obj.initialize();
        end

        function res = get(obj)
            %GET Get the values of the nodes under their canonical keys.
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

        function obj = set(obj,varargin)
            %SET    Set key-value pairs.
            %
            % Usage:
            %
            %     node.set(key=value,...)
            %
            %   sets individual key-value pairs in the table.
            %
            %     node.set(struct)
            %     node.set(ana.type.dict)
            %     node.set({key=value,...})
            %
            %   resets the map and stores the key-value pairs in the table.
            %
            %See also: ana.config.node.dict.clear

            persistent scope
            if isempty(scope)
                scope = 0;
            else
                scope = scope + 1;
            end

            % clear
            if isscalar(varargin) && isequal(varargin{1},[])
                obj.initialize();
                return
            end

            % validate and assign
            try
                if isscalar(varargin)
                    s = varargin{1};
                    if (isstruct(s) && isscalar(s)) || isa(s, 'ana.type.dict')
                        obj.initialize();

                        fn = fieldnames(s);
                        for k = 1:numel(fn)
                            obj.set(fn{k},s.(fn{k}));
                        end
                    elseif iscell(s)
                        obj.initialize();
                        
                        obj.set(s{:});
                    else
                        error("ANA:logic:invalidArgument", "argument not recognized")
                    end
                elseif bitand(numel(varargin),1) == 0
                    for k = 1:2:nargin-1
                        key = canonicalNames(obj, varargin{k});
                        value = varargin{k+1};
    
                        if isfield(obj.PrivateData_, key)
                            node = obj.PrivateData_.(key);
                            node.set(value);
                        else
                            [valid,msg] = obj.validate(key);
                            if ~valid
                                error("ANA:runtime:validationFailed", msg)
                            end

                            if isempty(obj.PrivateScheme_)
                                sch = [];
                            else
                                sch = obj.PrivateScheme_.get(key);
                            end
                            
                            if ~isempty(sch)
                                node = createChild(obj, sch);
                                node.set(value);
                                obj.PrivateData_.(key) = node;
                            elseif isempty(ana.config.scheme.typeid(value))
                                if isstruct(value) || isa(value, 'ana.type.dict')
                                    node = ana.config.node.dict(Parent=obj,Scheme=sch);
                                    node.set(value);
    
                                    obj.PrivateData_.(key) = node;
                                elseif iscell(value)
                                    node = ana.config.node.list(Parent=obj,Scheme=sch);
                                    node.set(value);
    
                                    obj.PrivateData_.(key) = node;
                                elseif isa(value, 'ana.config.node.base') % FIXME should only accept derived classes...
                                    obj.PrivateData_.(key) = value;
                                else
                                    error("ANA:runtime:invalidType", "trying to assign invalid type for key '%s'", key)
                                end
                            else
                                obj.PrivateData_.(key) = ana.config.node.leaf(value,Parent=obj,Scheme=sch);
                            end
                        end
                    end
                else
                    error("ANA:runtime:invalidArgument", "invalid arguments")
                end
    
                if scope == 0
                    % nothing to be done
                else
                    scope = scope - 1;
                end
            catch me
                scope = 0;
                rethrow(me);
            end
        end

        function [res,missing] = ispartial(obj,missing,key)
            arguments
                obj ana.config.node.base
                missing = {}
                key = {}
            end

            %TODO: needs to be in the documentation, that "required" has no meaning for dict itself
            % required = ana.util.getfield(obj.PrivateScheme_.meta(), ["rules","required"]);

            % check
            res = false;
            nodes = obj.PrivateData_;
            names = fieldnames(nodes);

            for k = 1:numel(names)
                name = names{k};
                node = nodes.(name);
                [partial,missing] = node.ispartial(missing,[key;{name}]);
                res = res || partial;
            end

            % book keeping
            % nothing to do, reports are generated by children
        end
    end

    %% DOT ACCESS
    methods(Access=protected)
        function value = doGet(obj, name)
            value = obj.PrivateData_.(canonicalNames(obj, name));
        end

        function tf = doHas(obj, name)
            tf = isfield(obj.PrivateData_, canonicalNames(obj, name));
        end

        function obj = doSet(obj, name, value)
            % Chained dot assignment has already updated the child handle.
            if isa(value, 'ana.config.node.base') && doHas(obj, name) && ...
                    isequal(doGet(obj, name) == value, true)
                return
            end
            set(obj, name, value);
        end
    end

    methods (Access=private)
        function names = canonicalNames(obj, names)
            sch = obj.PrivateScheme_;
            names = string(names);
            if isempty(sch) || all(isfield(obj.PrivateData_, names), 'all') || ~isfield(sch.Scheme, 'content')
                return
            end

            children = sch.Scheme.content;
            for k = 1:numel(children)
                child = children{k};
                if isfield(child, 'aliases')
                    names(ismember(names, string(child.aliases))) = string(child.key);
                end
            end
        end

        function node = createChild(obj, sch)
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
        function fields = fieldnames(obj)
            fields = fieldnames(obj.PrivateData_);
        end
        
        function obj = rmfield(obj, field)
            field = canonicalNames(obj, field);
            if isfield(obj.PrivateData_, field)
                obj.PrivateData_ = rmfield(obj.PrivateData_, field);
            end
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
