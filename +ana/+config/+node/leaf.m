classdef leaf < ana.config.node.base
    %ana.config.node.leaf      Representation of a value.
    %
    % See also: ana.config.node.base

    %% HELPER
    methods (Hidden, Access=protected)
        function save_(obj,fd,options)
            arguments
                obj
                fd (1,1) double
                options.Level (1,1) {mustBeInteger,mustBeGreaterThan(options.Level,-1)} = 0
                options.Comment (1,1) {mustBeNumericOrLogical} = true
            end

            assert(~isa(obj.PrivateData_, 'ana.config.node.base'));
            if isobject(obj.PrivateData_)
                value = string(obj.PrivateData_);
            else
                value = obj.PrivateData_;
            end
            s = strtrim(ana.file.yaml.dump(value));
            lines = strsplit(s,"\n",CollapseDelimiters=false);
            if length(lines) > 1
                N = length(lines);
                switch (extract(s,1))
                    case "-"
                        indent_s = pad("", ana.default.YAMLIndentation*(options.Level-1));
                        fprintf(fd,"\n");
                        for i = 1:N
                            fprintf(fd,"%s%s",indent_s,lines(i));
                            if i < N
                                fprintf(fd,"\n");
                            end
                        end
                    case {"|",">"}
                        indent_s = pad("", ana.default.YAMLIndentation*options.Level);
                        fprintf(fd," %s\n", lines(1));
                        for i = 2:N
                            fprintf(fd,"%s%s",indent_s,strtrim(lines(i)));
                            if i < N
                                fprintf(fd,"\n");
                            end
                        end
                    otherwise
                        error("ANA:logic:requiresImplementation", "internal error: unexpected YAML format")
                end
            else
                fprintf(fd, " %s", s);
            end
        end
    end
    
    %% SCHEME
    methods (Access = protected)
        function initialize(obj)
            obj.PrivateData_ = [];
            if ~isempty(obj.PrivateScheme_)
                meta = obj.PrivateScheme_.meta();
                if ~isempty(meta)
                    meta = obj.PrivateScheme_.meta;
                    if isfield(meta,"default")
                        default = meta.default;

                        if isstruct(default)
                            if isfield(default,"eval")
                                default = eval(meta.default.eval);
                            else
                                error("ANA:internal", "internal error: should not happend...")
                            end
                        end

                        obj.PrivateData_ = default;
                    end
                end
            end
        end

        function [valid,reason] = validate(obj,value)
            if isa(value,"ana.config.node.base")
                value = value.get();
            end

            % check, if 'value' is an acceptable type
            T = ana.config.scheme.typeid(value);
            if isempty(T)
                valid = false;
                reason = "invalid value type";
                return;
            end
            
            % check, what can be assigned
            reason = [];
            if isempty(obj.PrivateType_) || strcmp(obj.PrivateType_, "*")
                valid = true;
            else
                switch (obj.PrivateType_)
                    case "*"
                        valid = true;
                    case "path"
                        valid = strcmp(T,"path") || strcmp(T,"string");
                    case "url"
                        valid = strcmp(T,"url") || strcmp(T,"string");
                    case "category"
                        valid = strcmp(T,"string");
                    otherwise
                        valid = strcmp(T,"*") || strcmp(T,obj.PrivateType_);
                end
                
                if ~valid
                    reason = "data type cannot be changed";
                    return
                end
            end

            % additional checks in the scheme's meta struct
            if ~isempty(obj.PrivateScheme_)
                meta = obj.PrivateScheme_.meta();
                if ~isempty(meta)
                    if isfield(meta, "rules")
                        rules = meta.rules;
                    else
                        rules = struct();
                    end

                    [valid,reason] = ana.config.node.validate(value, obj.PrivateType_, rules);
                end
            end
        end        
    end

    %% PUBLIC
    methods
        function obj = leaf(value,options)
            arguments
                value  = {}
                options.Parent = [];
                options.Scheme = [];
            end

            obj@ana.config.node.base(Parent=options.Parent,Scheme=options.Scheme);

            if nargin == 0
                obj.PrivateData_ = [];

                obj.initialize();
            elseif iscell(value)
                error("ANA:scheme:invalidType", "cannot assign a cell to a leaf");
            else
                [valid,reason] = obj.validate(value);
                if ~valid
                    error("ANA:runtime", reason)
                end

                obj.PrivateData_ = value;
            end
        end

        function res = get(obj,varargin)
            %GET    Get content(s) as Matlab value.
            %
            % See also: ana.config.node.base.uplus
            res = obj.PrivateData_;
        end       

        function obj = set(obj,value)
            %SET    Set value.
            %
            %
            %See also: ana.config.node.leaf.clear

            % clear
            if isequal(value,[])
                obj.initialize();
                return
            end

            % fix type
            if ~isempty(obj.PrivateType_)
                switch(obj.PrivateType_)
                    case 'datetime'
                        value = ana.type.datetime(value);
                    otherwise
                        % all good
                end
            end

            % validate and assign
            [valid,reason] = obj.validate(value);
            if ~valid
                error("ANA:runtime", reason)
            end
            if isa(value,"ana.config.node.leaf")
                obj.PrivateData_ = value.get();
            else
                obj.PrivateData_ = value;
            end
        end

        function [res,missing] = ispartial(obj,missing,key)
            arguments
                obj ana.config.node.base
                missing = {}
                key = {}
            end

            if isempty(obj.PrivateScheme_)
                res = false;
                return
            end

            % check
            required = ana.util.getfield(obj.PrivateScheme_.meta(), ["rules","required"]);
            if isempty(required) || ~required
                res = false;
            else
                res = isequal(obj.PrivateData_,[]);
            end

            % book keeping
            if res
                missing{end+1} = strjoin(key,'.') + ":leaf";
            end
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
