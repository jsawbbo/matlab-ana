classdef node < ana.concept.paren & handle
    %ana.file.xml.node    Represent a node in an XML document.
    %
    % A node has a Name, Attributes and a DOM Type (numeric node type).
    % Branch nodes contain ordered children; other nodes contain Data.
    % Children={} constructs an empty branch. Nodes have handle semantics.
    %
    % n(i) returns a child; n(indices) returns a cell array for a
    % nonscalar selection. Assign a node or cell array of nodes to
    % replace children, n(end+1)=child to append, and n(i)=[] to remove.
    % size and length describe the child collection, not the node itself.
    % isnode distinguishes branches from data nodes.
    %
    % See also ana.file.xml.load, ana.concept.paren.

    properties
        Name = ''
        Attributes = dictionary()
        Type (1,1) double = 0
    end

    properties (Access=private)
        Value = []
        Children = []
    end

    properties (Dependent)
        Data
    end

    methods
        function obj = node(options)
            %NODE Construct a branch or data node.
            arguments
                options.Name = ''
                options.Attributes = []
                options.Type (1,1) double = 0
                options.Children = []
                options.Data = []
            end
            obj.Name = options.Name;
            obj.Type = options.Type;
            if isa(options.Attributes,'dictionary')
                obj.Attributes = options.Attributes;
            elseif iscell(options.Attributes)
                obj.Attributes = dictionary(options.Attributes{:});
            elseif ~isempty(options.Attributes)
                error("ANA:XML:InvalidAttributes","Expected a dictionary.")
            end
            if iscell(options.Children)
                obj.validateChildren(options.Children);
                if ~isempty(options.Data)
                    error("ANA:XML:InvalidNode","A branch cannot contain Data.")
                end
                obj.Children = reshape(options.Children,1,[]);
            elseif isempty(options.Children)
                obj.Data = options.Data;
            else
                error("ANA:XML:InvalidChildren","Expected a cell array of nodes.")
            end
        end

        function set.Data(obj,value)
            if obj.isnode()
                error("ANA:XML:InvalidNode","A branch cannot contain Data.")
            end
            obj.Value = value;
        end

        function value = get.Data(obj)
            value = obj.Value;
        end

        function res = isnode(obj)
            %ISNODE True for a branch, including an empty branch.
            res = iscell(obj.Children);
        end

        function varargout = size(obj,varargin)
            %SIZE Dimensions of the ordered child collection.
            [varargout{1:nargout}] = size(obj.Children,varargin{:});
        end

        function disp(obj)
            %DISP Display the XML node and its descendants.
            obj.displayTree(0);
        end
    end

    methods (Access=protected)
        function value = doParenGet(obj,indices)
            obj.requireBranch();
            value = obj.Children(indices{:});
            if isscalar(value)
                value = value{1};
            end
        end

        function obj = doParenSet(obj,indices,value)
            obj.requireBranch();
            if ~iscell(value)
                value = {value};
            end
            obj.validateChildren(value);
            children = obj.Children;
            children(indices{:}) = value;
            obj.validateChildren(children);
            if ~isrow(children) && ~isempty(children)
                error("ANA:XML:InvalidChildren","Children must form a row vector.")
            end
            obj.Children = reshape(children,1,[]);
        end

        function obj = doParenDelete(obj,indices)
            obj.requireBranch();
            obj.Children(indices{:}) = [];
            obj.Children = reshape(obj.Children,1,[]);
        end
    end

    methods (Access=private)
        function requireBranch(obj)
            if ~obj.isnode()
                error("ANA:XML:InvalidNode","Data nodes have no children.")
            end
        end

        function displayTree(obj,level)
            indent = repmat(' ',1,2*level);
            fprintf('%s%s\n',indent,char(string(obj.Name)));
            if ~isempty(obj.Attributes)
                names = keys(obj.Attributes);
                for k = 1:numel(names)
                    fprintf('%s  @%s = %s\n',indent,string(names(k)),string(obj.Attributes(names(k))));
                end
            end
            if obj.isnode()
                for k = 1:numel(obj.Children)
                    obj.Children{k}.displayTree(level+1);
                end
            elseif ~isempty(obj.Data)
                fprintf('%s  %s\n',indent,string(obj.Data));
            end
        end
    end

    methods (Static, Access=private)
        function validateChildren(children)
            if ~all(cellfun(@(x) isa(x,'ana.file.xml.node') && isvalid(x),children),'all')
                error("ANA:XML:InvalidChildren","Expected valid XML nodes.")
            end
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
