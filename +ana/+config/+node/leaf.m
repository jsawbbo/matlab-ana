classdef leaf < ana.config.node.base
    %ana.config.node.leaf      Representation of a configuration value.
    %
    %   A leaf is a terminal node in the configuration hierarchy.
    %   Unlike container nodes, it does not contain subordinate
    %   configuration nodes.
    %
    %   A leaf encapsulates a value of a supported configuration type.
    %   The value may be scalar or array-valued. Supported types are
    %   identified by ana.config.typeid.
    %
    %   Leaves may be constructed and manipulated independently of a
    %   scheme. Without a scheme, a leaf may hold any supported
    %   configuration value, and its type may change upon assignment.
    %
    %   An associated scheme may constrain the type and contents of
    %   the value, specify a default value, require the presence of
    %   a value and provide documentation.
    %
    % See also: ana.config.node.base, ana.config.typeid

    %% INTERNAL
    methods (Access=protected)
        function serialize_(obj,wr,options)
            arguments
                obj ana.config.node.leaf
                wr (1,1) ana.io.writer
                options.Comment (1,1) {mustBeNumericOrLogical} = true %#ok<INUSA>
            end
            assert(~isa(obj.PrivateData_, 'ana.config.node.base'));

            if isobject(obj.PrivateData_)
                value = string(obj.PrivateData_);
            else
                value = obj.PrivateData_;
            end

            %TODO: this needs some rigorous testing for how YAML is interpreted in block context

            s = strtrim(ana.file.yaml.dump(value));
            lines = strsplit(s,"\n",CollapseDelimiters=false);
            if length(lines) > 1
                N = length(lines);
                switch (extract(s,1))
                    case "-"
                        wr.indent(-1);
                        wr.putln();
                        for i = 1:N
                            wr.put("%s",lines(i));
                            if i < N
                                wr.putln();
                            end
                        end
                        wr.indent(+1);
                    case {"|",">"}
                        wr.putln("%s", lines(1));
                        wr.indent(1);
                        for i = 2:N
                            wr.put("%s",strtrim(lines(i)));
                            if i < N
                                wr.putln();
                            end
                        end
                        wr.indent(-1);
                    otherwise
                        error("ANA:logic:requiresImplementation", "internal error: unexpected YAML format")
                end
            else
                wr.put("%s", s);
            end
        end
    end

    methods(Static)
        function [valid,reason,value] = normalize(obj, value)
            %NORMALIZE      Normalize value.
            %
            if isa(value,"ana.config.node.base")
                value = value.get();
            end

            if ~isempty(obj.PrivateType_) && ~isequal(value,[])
                try
                    switch (obj.PrivateType_)
                        case "datetime"
                            value = ana.type.datetime(value);
                        case "path"
                            value = ana.fs.path(value);
                        case "url"
                            value = ana.type.url(value);
                        case "uuid"
                            if isempty(value)
                                valid = false;
                                reason = "UUID must be none-empty.";
                                return
                            end

                            value = ana.type.uuid(value);
                    end
                catch me
                    valid = false;
                    reason = string(me.message);
                    return
                end
            end

            reason = [];
            valid = true;
        end
    end

    methods
        function [valid,reason,value] = validate(obj,value)
            %VALIDATE   Validate a prospective assignment.
            %
            %   Checks whether the supplied value is of a supported
            %   configuration type and compatible with the type
            %   constraints of the leaf.
            %
            %   If a scheme is associated with the leaf, additional
            %   scheme-defined constraints are evaluated.
            %
            %   The contents of the leaf remain unchanged.
            %
            %   If validation fails, the method also returns a string
            %   describing the reason for failure.
            %
            %   The optional third output argument returns the normalized
            %   value, i.e. the representation that would be stored by
            %   set() upon successful validation.
            %
            arguments
                obj ana.config.node.leaf
                value
            end

            % normalize value
            [valid,reason,value] = ana.config.node.leaf.normalize(obj,value);
            if ~valid
                return
            end

            % check, if 'value' is an acceptable type
            T = ana.config.typeid(value);
            if isempty(T)
                valid = false;
                reason = "Invalid value type.";
                return;
            end

            % check dimensionality
            switch T
                case "string"
                    valid = isscalar(value) || ...
                        (ischar(value) && (isrow(value) || isempty(value)));
                case {"url","datetime","uuid"}
                    valid = isscalar(value);
                otherwise
                    valid = true;
            end

            if ~valid
                reason = "Array-valued contents are not permitted for this type.";
                return
            end

            % check, what can be assigned
            reason = [];
            if isempty(obj.PrivateType_) || strcmp(obj.PrivateType_, "*") || strcmp(T, "*")
                valid = true;
            else
                switch (obj.PrivateType_)
                    case "path"
                        valid = strcmp(T,"path") || strcmp(T,"string");
                    case "url"
                        valid = strcmp(T,"url") || strcmp(T,"string");
                    case "uuid"
                        valid = strcmp(T,"uuid") || strcmp(T,"string");
                    case "category"
                        valid = strcmp(T,"string");
                    otherwise
                        valid = strcmp(T,"*") || strcmp(T,obj.PrivateType_);
                end
                
                if ~valid
                    reason = "Data type cannot be changed.";
                    return
                end
            end

            % additional checks in the scheme's meta struct
            %TODO: 
            % - this could be
            %    if obj.hasscheme()
            %        [valid,reason] = obj.PrivateScheme_.validate(value);
            %    end
            % - maybe also have obj.PrivateScheme_.isrequired()
            if obj.hasscheme()
                meta = obj.PrivateScheme_.meta();
                if ~isempty(meta)
                    if isfield(meta, "rules")
                        rules = meta.rules;
                    else
                        rules = struct();
                    end

                    % rule-based validation, see also scheme/README.md
                    [valid,reason] = ana.config.node.validate(value, obj.PrivateType_, rules);
                end
            end
        end        

        function [res,missing] = iscomplete(obj,missing,key)
            arguments
                obj ana.config.node.leaf
                missing = {}
                key = {}
            end

            if ~obj.hasscheme()
                res = true;
                return
            end

            % check
            required = ana.util.getfield(obj.PrivateScheme_.meta(), ["rules","required"]);
            if isempty(required) || ~required
                res = true;
            else
                res = ~isequal(obj.PrivateData_,[]);
            end

            % book keeping
            if ~res
                missing{end+1} = strjoin(key,'.');
            end
        end
    end

    %% PUBLIC
    methods
        function obj = leaf(value,options)
            %LEAF       Construct an instance of this class.
            %
            arguments
                value = []
                options.Parent = [];
                options.Scheme = [];
                options.Type (1,1) string = "*"
            end
        
            obj@ana.config.node.base(Parent=options.Parent,Scheme=options.Scheme);
            if obj.hasscheme()
                obj.PrivateType_ = obj.PrivateScheme_.type();
                if isempty(obj.PrivateType_)
                    obj.PrivateType_ = options.Type;
                end
            else
                obj.PrivateType_ = options.Type;
            end
        
            if nargin == 0
                obj.reset();
            else
                obj.set(value);
            end
        end
    end

    methods
        function res = get(obj)
            arguments
                obj ana.config.node.leaf
            end

            res = obj.PrivateData_;
        end       

        function set(obj,value)
            arguments
                obj ana.config.node.leaf
                value
            end

            [valid,reason,value] = obj.validate(value);
            if ~valid
                error("ANA:Config:ValidationFailed", "%s", reason)
            end

            obj.PrivateData_ = value;
        end

        function clear(obj)
            arguments
                obj ana.config.node.leaf
            end

            obj.PrivateData_ = [];
        end

        function reset(obj)
            arguments
                obj ana.config.node.leaf
            end
        
            if obj.hasscheme()
                [value,defined] = obj.PrivateScheme_.default();
                if defined
                    obj.set(value);
                    return
                end
            end
        
            obj.clear();
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
