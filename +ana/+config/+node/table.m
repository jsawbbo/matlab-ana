classdef table < ana.config.node.base & ana.concept.paren
    %ana.config.node.table       Structure-array like node.
    %
    %   Parentheses return a dictionary node for a single row and a cell
    %   array of row nodes for a multiple or empty selection. Assigning a
    %   field at the next row index appends a row.

    %% MATLAB
    methods(Hidden)
        function disp(obj)
            wr = ana.io.writer(FileID=1,Indentation=ana.default.Indentation);
            wr.indent(2);
            obj.serialize_(wr,Comment=false);
            wr.putln();
        end
    end

    %% INTERNAL
    methods (Access=protected)
        function serialize_(obj,wr,options)
            arguments
                obj ana.config.node.table
                wr (1,1) ana.io.writer
                options.Comment (1,1) {mustBeNumericOrLogical} = true
            end
        
            if obj.isempty()
                wr.put("[]");
                return
            end
        
            % Sequences start one level up, unless already at root level.
            level = wr.Level;
            wr.indent(-1);
        
            for k = 1:numel(obj)
                wr.ensureln();
                wr.put(pad("-",wr.Indentation));
                wr.indent(+1);
        
                node = obj.PrivateData_{k};
                serialize_(node,wr,Comment=options.Comment);
        
                wr.indent(-1);
            end
        
            if level > 0
                wr.indent(+1);
            end
        end
    end
    
    methods
        function [valid,reason] = validate(obj,value)
            reason = [];

            T = ana.config.scheme.typeid(value);
            if isempty(obj.PrivateType_)
                obj.PrivateType_ = T;
            else
                switch (obj.PrivateType_)
                    case "*"
                        valid = true;
                    otherwise
                        valid = strcmp(T, obj.PrivateType_);
                end

                if ~valid
                    reason = "invalid type";
                end
            end
        end        

        function [complete,missing] = iscomplete(obj,missing,key)
            arguments
                obj ana.config.node.list
                missing = {}
                key = {}
            end

            complete = true;

            % check list
            if obj.hasscheme()
                required = ana.util.getfield(obj.PrivateScheme_.meta(), ["rules","required"]);
                complete = ~(~isempty(required) && required && isempty(obj.PrivateData_));
            end

            % book keeping
            if ~complete
                missing{end+1} = strjoin(key,'.');
                return
            end

            % check children
            for k = 1:numel(obj)
                [tmp,missing] = obj.PrivateData_{k}.iscomplete(missing, [key;{sprintf("(%d)",k)}]);
                complete = complete && tmp;
            end
        end
    end

    %% PUBLIC
    methods
        function obj = table(options)
            %TABLE      Construct an instance of this class
            %
            arguments
                options.Parent = [];
                options.Scheme = [];
            end

            obj@ana.config.node.base(Parent=options.Parent,Scheme=options.Scheme);
            obj.reset();
        end

        function res = get(obj,varargin)
            %GET        Get content(s) as Matlab value.
            %
            if isempty(obj)
                res = {};
                return;
            end

            res = cell(numel(obj),1);
            for k = 1:numel(obj)
                res{k} = obj.PrivateData_{k}.get();
            end

            % TODO
            % - return struct-array if variable names allow it
        end              

        function set(obj,varargin)
            %SET    Set entry.
            %
            % Usage:
            %
            %     node.set(index,{key=value,...},...)
            %     node.set(index,struct,...)
            %
            %   inserts individual key-value pairs at given index or replaces it.
            %
            %     node.set({{"key", value,...},... })
            %     node.set({struct,... })
            %     node.set(struct)
            %
            %   resets the list and stores the values in the list.
            %
            %See also: ana.config.node.table.clear

            % clear
            if isscalar(varargin) && isequal(varargin{1},[])
                obj.reset();
                return
            end

            % get scheme
            sch = obj.PrivateScheme_;

            % validate and assign
            if isscalar(varargin)
                obj.reset();
                s = varargin{1};
                if isstruct(s)
                    for k = 1:numel(s)
                        node = ana.config.node.dict(Parent=obj,Scheme=sch);
                        node.set(s(k));

                        obj.PrivateData_{k} = node;
                    end
                elseif iscell(s)
                    for k = 1:numel(s)
                        node = ana.config.node.dict(Parent=obj,Scheme=sch);
                        if iscell(s{k})
                            args = s{k};
                            node.set(args{:});
                        elseif isstruct(s{k})
                            node.set(s{k});
                        else
                            error("ANA:logic:invalidArgument", "argument not recognized")
                        end

                        obj.PrivateData_{k} = node;
                    end
                elseif isempty(s)
                    % nothing to do
                else
                    error("ANA:logic:invalidArgument", "argument not recognized")
                end
            elseif bitand(numel(varargin),1) == 0
                for k = 1:2:nargin-1
                    idx = varargin{k};
                    kvpair = varargin{k+1};

                    n = numel(obj);
                    if idx > n+1
                        error("ANA:runtime:invalidIndex", "index out of range")
                    elseif idx == n+1
                        node = ana.config.node.dict(Parent=obj,Scheme=sch);
                        obj.PrivateData_{idx} = node;
                    end

                    node = obj.PrivateData_{idx};
                    if iscell(kvpair)
                        node.set(kvpair{:});
                    elseif isstruct(kvpair)
                        node.set(kvpair);
                    else
                        error("ANA:logic:invalidArgument", "argument not recognized")
                    end
                end
            else
                error("ANA:runtime:invalidArgument", "invalid arguments")
            end
        end

        function reset(obj)
            obj.PrivateType_ = 'dict';
            obj.PrivateData_ = {};

            if ~isempty(obj.PrivateScheme_)
                % FIXME
            end
        end

        function clear(obj,idx)
            arguments
                obj ana.config.node.table
                idx = []
            end
        
            if nargin == 1
                % TODO: remove parent links
                obj.PrivateData_ = {};
            else
                obj.PrivateData_(idx) = [];
            end
        end
    end

    %% PAREN
    methods (Access=protected)
        function value = doParenGet(obj, indices)
            value = obj.PrivateData_(indices{:});
            if isscalar(value)
                value = value{1};
            end
        end

        function obj = doParenSet(obj, indices, value)
            setSelection(obj, indices, value);
        end

        function obj = doParenDelete(obj, indices)
            obj.clear(indices{:});
        end
    end

    methods (Access=public)
        function data = cell(obj)
            data = obj.PrivateData_;
        end

        function n = numel(obj, varargin)
            n = numel(obj.PrivateData_);
        end

        function n = length(obj)
            n = length(obj.PrivateData_);
        end

        function s = size(obj, dim)
            if nargin == 1
                s = size(obj.PrivateData_);
            else
                s = size(obj.PrivateData_, dim);
            end
        end        

        function tf = isempty(obj)
            tf = isempty(obj.PrivateData_);
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
