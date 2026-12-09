classdef list < ana.config.node.base & ana.concept.paren
    %ana.config.node.list       Representation of a typed sequence of values.
    %
    %   A list represents an ordered sequence of configuration values
    %   subject to a common element type constraint. Individual entries
    %   are represented by leaves.
    %
    %   Unlike a leaf containing an array-valued configuration value,
    %   a list allows its individual entries to be accessed, assigned
    %   and removed independently.
    %
    %   Parenthesis indexing returns a leaf for a single entry and a
    %   cell array of leaves for a multiple or empty selection.
    %   The get() method returns the contents as a cell array of values.
    %
    %   Lists may be constructed and manipulated independently of a
    %   scheme. The element type may be specified during construction
    %   and defaults to "*" (unrestricted).
    %
    %   An associated scheme may define the element type, impose
    %   additional constraints on individual entries and the list
    %   itself, and specify default contents.
    %
    % See also: ana.config.node.base, ana.config.node.leaf

    %% MATLAB
    methods(Hidden)
        function disp(obj)
            wr = ana.io.writer(FileID=1,Indentation=ana.default.Indentation);
            wr.indent(2);
            obj.serialize_(wr,Comment=false);
            wr.ensureln();
        end
    end

    %% INTERNAL
    methods (Access=protected)
        function serialize_(obj,wr,options)
            arguments
                obj ana.config.node.list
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
            arguments
                obj ana.config.node.list
                value 
            end

            reason = [];

            T = ana.config.typeid(value);
            switch (obj.PrivateType_) % Note: keep in sync with leaf
                case "*"
                    valid = true;
                case "path"
                    valid = strcmp(T,"path") || strcmp(T,"string");
                case "url"
                    valid = strcmp(T,"url") || strcmp(T,"string");
                case "category"
                    valid = strcmp(T,"string");
                otherwise
                    valid = strcmp(T, obj.PrivateType_);
            end

            if ~valid
                reason = "Invalid type.";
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
        function obj = list(options)
            %LIST       Construct an instance of this class
            arguments
                options.Parent = [];
                options.Scheme = [];
                options.Type (1,1) string = "*"
            end

            obj@ana.config.node.base(Parent=options.Parent,Scheme=options.Scheme);
            obj.PrivateType_ = options.Type;
            obj.reset();
        end

        function res = get(obj)
            %GET        Get list contents as a cell array.
            %
            arguments
                obj ana.config.node.list
            end
        
            res = cell(size(obj.PrivateData_));
            for k = 1:numel(obj)
                res{k} = obj.PrivateData_{k}.get();
            end
        end

        function set(obj,varargin)
            %SET    Assign list entries.
            %
            % Syntax:
            %   obj.set(index,value,...)
            %
            %   Assigns values to individual entries without modifying
            %   other entries. Values may be appended by assigning to
            %   the index immediately following the last entry.
            %
            %   obj.set({value,...})
            %   obj.set(vector)
            %
            %   Replaces the list contents with the supplied sequence.
            %   For vectors, each element constitutes an individual
            %   entry. Use a cell array to assign array-valued entries.
            %
            % See also: get, clear, reset
            arguments
                obj ana.config.node.list
            end
            arguments(Repeating)
                varargin
            end

            % no assignment
            if isscalar(varargin) && isequal(varargin{1},[])
                return
            end
            
            % get scheme
            sch = obj.PrivateScheme_;
            if ~isempty(sch)
                sch = sch.content();
                if ~isempty(sch)
                    sch = sch{1};
                end
            end

            % validate and assign
            if isscalar(varargin)
                s = varargin{1};

                if ~iscell(s) && isvector(s) && ...
                        (isnumeric(s) || islogical(s) || isstring(s))
                    s = num2cell(s);
                end

                if iscell(s)
                    obj.clear();
                    
                    if ~isempty(obj.PrivateType_) && strcmp(obj.PrivateType_,"list")
                        error("ANA:Config:InvalidArgument", "Nested lists are not supported.")
                    else
                        for k = 1:numel(s)
                            value = s{k};
    
                            [valid,msg] = obj.validate(value);
                            if ~valid
                                error("ANA:Config:ValidationFailed", "%s", msg)
                            end
    
                            obj.PrivateData_{k} = ana.config.node.leaf(value, Parent = obj, Scheme=sch,...
                                Type=obj.PrivateType_);
                        end
                    end
                else
                    error("ANA:Config:InvalidArgument", "Argument not recognized.")
                end
            elseif bitand(numel(varargin),1) == 0
                for k = 1:2:nargin-1
                    idx = varargin{k};
                    value = varargin{k+1};

                    N = numel(obj);

                    if idx > N+1
                        error("ANA:Config:InvalidIndex", "Index out of range.")
                    end

                    if idx <= N
                        obj.PrivateData_{idx}.set(value);
                    else
                        [valid,msg] = obj.validate(value);
                        if ~valid
                            error("ANA:Config:ValidationFailed", "%s", msg)
                        end
                        
                        obj.PrivateData_{idx} = ana.config.node.leaf(value, Parent = obj, Scheme=sch,...
                            Type=obj.PrivateType_);
                    end
                end
            else
                error("ANA:Config:InvalidArgument", "Invalid list of arguments, expected pairs.")
            end
        end

        function clear(obj,idx)
            arguments
                obj ana.config.node.list
                idx = []
            end
    
            if nargin == 1
                for k = 1:numel(obj)
                    obj.PrivateData_{k}.unlink();
                end
                obj.PrivateData_ = {};
            else
                obj.PrivateData_(idx).unlink();
                obj.PrivateData_(idx) = [];
            end
        end

        function reset(obj)
            arguments
                obj ana.config.node.list
            end

            obj.clear();

            if obj.hasscheme()
                content = obj.PrivateScheme_.content();
                if ~isempty(content)
                    obj.PrivateType_ = content{1}.type();
                end

                % TODO 
                % - allow a list to have default entries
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
