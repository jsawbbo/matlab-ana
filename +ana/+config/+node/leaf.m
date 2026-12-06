classdef leaf < ana.config.node.base
    %ana.config.node.leaf      Representation of a value.
    %
    % See also: ana.config.node.base

    %% HELPER
    methods (Hidden, Access=protected)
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
                        wr.putln(" %s\n", lines(1));
                        for i = 2:N
                            wr.put("%s",strtrim(lines(i)));
                            if i < N
                                wr.putln();
                            end
                        end
                    otherwise
                        error("ANA:logic:requiresImplementation", "internal error: unexpected YAML format")
                end
            else
                wr.put(" %s", s);
            end
        end
    end
    
    %% SCHEME
    methods (Access = protected)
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

    %% GET/SET
    methods
        function reset(obj)
            obj.PrivateData_ = [];

            if obj.hasscheme()
                meta = obj.PrivateScheme_.meta();
                if isfield(meta,"default")
                    default = meta.default;

                    if ana.type.dict.iscompatible(default)
                        if isfield(default,"eval")
                            default = eval(meta.default.eval);
                        else
                            error("ANA:Config:UnexpectedScheme", "Internal error: unexpected scheme layout.")
                        end
                    end

                    obj.PrivateData_ = default;
                end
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
                error("ANA:Config:ValidationFailed", reason)
            end
            if isa(value,"ana.config.node.leaf")
                obj.PrivateData_ = value.get();
            else
                obj.PrivateData_ = value;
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
                obj.reset();
            elseif iscell(value)
                error("ANA:Config:InvalidType", "Cannot assign a cell to a leaf");
            else
                [valid,reason] = obj.validate(value);
                if ~valid
                    error("ANA:Config:ValidationFailed", reason)
                end

                obj.PrivateData_ = value;
            end
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
