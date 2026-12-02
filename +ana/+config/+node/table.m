classdef table < ana.config.node.base & ana.concept.paren
    %ana.config.node.table       Structure-array like node.
    %
    %   Parentheses return a dictionary node for a single row and a cell
    %   array of row nodes for a multiple or empty selection. Assigning a
    %   field at the next row index appends a row.

    %% HELPER
    methods (Hidden, Access=protected)
        function save_(obj,fd,options)
            arguments
                obj
                fd (1,1) double
                options.Level (1,1) {mustBeInteger,mustBeGreaterThan(options.Level,-1)} = 0
                options.Comment (1,1) {mustBeNumericOrLogical} = true
            end

            if ~isempty(obj)
                indent_column = ana.default.YAMLIndentation*(options.Level-1);
                for k = 1:numel(obj)
                    node = obj.PrivateData_{k};
                    
                    if options.Level > 0
                        indent_s = pad("", indent_column);
                        fprintf(fd, "\n%s",indent_s);
                    end

                    fprintf(fd, "- ");
                    save_(node,fd,Level=options.Level,Comment=options.Comment);
                end
            end
        end        
    end
    
    %% SCHEME
    methods (Access = protected)
        function initialize(obj)
            obj.PrivateData_ = {};
            if ~isempty(obj.PrivateScheme_)
                obj.PrivateType_ = obj.PrivateScheme_.type();
                % TODO 
                % - allow a list to have default entries?
            end
        end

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
            obj.initialize();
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

        function obj = set(obj,varargin)
            %SET    Set entry.
            %
            % Usage:
            %
            %     node.set(index,{key=value,...},...)
            %     node.set(index,struct,...)
            %
            %   inserts individual key-value pairs at given index or replaces it.
            %
            %     node.set({{key=value,...},... })
            %     node.set({struct,... })
            %     node.set(struct)
            %
            %   resets the list and stores the values in the list.
            %
            %See also: ana.config.node.table.clear

            % clear
            if isscalar(varargin) && isequal(varargin{1},[])
                obj.initialize();
                return
            end

            % get scheme
            sch = obj.PrivateScheme_;

            % validate and assign
            if isscalar(varargin)
                obj.initialize();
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

        function [res,missing] = ispartial(obj,missing,key)
            arguments
                obj ana.config.node.base
                missing = {}
                key = {}
            end

            res = false;

            % check list
            if ~isempty(obj.PrivateScheme_)
                required = ana.util.getfield(obj.PrivateScheme_.meta(), ["rules","required"]);
                res = ~isempty(required) && required && isempty(obj.PrivateData_);
            end

            % book keeping
            if res
                missing{end+1} = strjoin(key,'.') + ":table";
                return
            end

            % check children
            res = false;
            for k = 1:numel(obj)
                [partial,missing] = obj.PrivateData_{k}.ispartial(missing, [key;{sprintf("(%d)",k)}]);
                if partial
                    res = true;
                    return
                end
            end
        end
    end

    %% PARENTHESES INDEXING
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
            obj.PrivateData_(indices{:}) = [];
        end

        function obj = parenAssign(obj, indexOp, varargin)
            positions = rowAssignmentPositions(obj, indexOp);
            if isempty(positions)
                obj = parenAssign@ana.concept.paren(obj, indexOp, varargin{:});
                return
            end

            for k = 1:numel(positions)
                position = positions(k);
                next = numel(obj) + 1;
                if position > next
                    error("ANA:runtime:invalidIndex", "index out of range")
                elseif position == next
                    row = ana.config.node.dict(Parent=obj, Scheme=obj.PrivateScheme_);
                else
                    row = obj.PrivateData_{position};
                end
                row.(indexOp(2:end)) = varargin{k};
                if position == next
                    obj.PrivateData_{position} = row;
                end
            end
        end

        function n = parenListLength(obj, indexOp, indexContext)
            if indexContext == matlab.indexing.IndexingContext.Assignment
                positions = rowAssignmentPositions(obj, indexOp);
                if ~isempty(positions)
                    n = numel(positions);
                    return
                end
            end
            n = parenListLength@ana.concept.paren(obj, indexOp, indexContext);
        end
    end

    methods (Access=private)
        function positions = rowAssignmentPositions(obj, indexOp)
            % Handle chained writes that append a row or address each row
            % directly. Ordinary multiple selections are cell arrays.
            positions = [];
            if isscalar(indexOp)
                return
            end

            indices = indexOp(1).Indices;
            if isscalar(indices) && isnumeric(indices{1})
                selected = indices{1};
                if any(selected(:) > numel(obj)) || (numel(selected) > 1 && indexOp(2).Type == "Dot")
                    positions = selected;
                end
            end
        end
    end
    
    methods (Access=public)
        function out = value(obj)
            out = obj.PrivateData_;
        end
        
        function out = cat(dim,varargin)
            error("ANA:internal:requiresImplementation", "Internal error: function or method should but is not implemented.")
        end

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

    methods (Static, Access=public)
        function obj = empty()
            obj = ana.config.node.table();
        end
    end   
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
