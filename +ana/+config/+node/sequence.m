classdef (Abstract) sequence < ana.config.node.base & ana.concept.paren
    %ana.config.node.sequence   Base class for sequential configuration nodes.
    %
    %   Abstract base class representing an ordered collection of
    %   subordinate configuration nodes.
    %
    %   Provides common functionality for positional indexing,
    %   retrieval and removal of entries, completeness checking
    %   and YAML serialization.
    %
    %   The kind of subordinate nodes, their construction, assignment
    %   semantics and validation are the responsibility of the
    %   derived class.
    %
    % See also: ana.config.node.list, ana.config.node.table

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
                obj ana.config.node.sequence
                wr (1,1) ana.io.writer
                options.Comment (1,1) {mustBeNumericOrLogical} = true
            end
        
            if obj.isempty()
                wr.put("[]");
                return
            end
        
            % sequences start one level up, unless already at root level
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
        function [complete,missing] = iscomplete(obj,missing,key)
            arguments
                obj ana.config.node.sequence
                missing = {}
                key = {}
            end

            complete = true;

            % check sequence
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
        function obj = sequence(options)
            %SEQUENCE       Construct an instance of this class
            arguments
                options.Parent = [];
                options.Scheme = [];
            end

            obj@ana.config.node.base(Parent=options.Parent,Scheme=options.Scheme);
            obj.PrivateData_ = {};
        end

        function clear(obj,idx)
            arguments
                obj ana.config.node.sequence
                idx = []
            end

            if nargin == 1
                nodes = obj.PrivateData_;
            else
                nodes = obj.PrivateData_(idx);
            end

            for k = 1:numel(nodes)
                unlink(nodes{k});
            end

            if nargin == 1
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
