classdef (Abstract) base < handle
    %ana.config.node.base   Base class for configuration nodes and branches.
    %
    %   Configurations in ANA are organized hierarchically as trees.
    %   We distinguish between branches and data nodes.
    %
    %   Branches represent the organizational structure of configurations,
    %   whereas nodes represent configuration entries. Both may be
    %   hierarchical, but only nodes represent configuration data.
    %
    %   Configuration nodes operate independently of a scheme.
    %   An associated scheme extends their functionality by defining
    %   additional constraints, default values and documentation.
    %

    %% PROPERTIES
    properties (SetAccess=protected)
        PrivateParent_ = [];            % Parent node.
        PrivateScheme_ = [];            % Scheme node (if available).
        PrivateType_ = [];              % Node or data type.
        PrivateData_ = [];              % Representation of encapsulated data.
    end

    %% MATLAB
    methods(Hidden)
        function disp(obj)
            wr = ana.io.writer(FileID=1,Indentation=ana.default.Indentation);
            wr.indent(1);
            obj.serialize_(wr,Comment=false);
            wr.putln();
        end

        function display(obj) %#ok<DISPLAY>
            ana.type.display(obj, inputname(1));
        end
    end        

    %% INTERNAL
    methods (Abstract, Access=protected)
        %SERIALIZE_     Serialize node contents in YAML format.
        %
        % This method serializes the content using ana.io.writer. 
        %
        % Options:
        %   Comment     Logical flag indicating whether to include comments in the output.
        %
        serialize_(obj, writer, options)
    end

    methods (Abstract)
        %VALIDATE       Validate a prospective assignment.
        %
        %   Determine whether the supplied argument (item) constitutes a valid
        %   assignment through set(), without modifying the node.
        %   The interpretation of item depends on the node type.
        %
        %   If validation fails, the method also returns a string describing
        %   the reason for failure.
        %
        [valid,reason] = validate(obj,item)

        %ISCOMPLETE     Check completeness of configuration contents.
        %
        % Syntax:
        %   [complete,missing] = obj.iscomplete();
        %
        %   Checks whether all required configuration contents are present,
        %   as defined by the associated scheme. In the absence of a scheme,
        %   no requirements are imposed and the node is considered complete.
        %
        %   Returns a logical value (complete) and a cell array (missing)
        %   containing the paths of missing required nodes
        %   (e.g. "ana.storage.searchpath").
        %
        %   The optional input arguments missing and key are used internally
        %   during recursive traversal of the configuration hierarchy.
        %
        % See also: validate
        [complete, missing] = iscomplete(obj, missing, key)
    end

    methods
        function res = hasscheme(obj)
            %HASSCHEME  Check if a scheme is used.
            %
            res = ~isempty(obj.PrivateScheme_);
        end
    end

    methods(Static)
        function node = build(obj,sch)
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

    %% OPERATORS
    methods
        function res = uplus(obj)
            %UPLUS      Dereference Matlab value.
            res = obj.get();
        end
    end

    %% PUBLIC
    methods
        function obj = base(options)
            %BASE       Construct an instance of this class
            %
            arguments
                options.Parent = [];
                options.Scheme = [];
            end

            obj.PrivateParent_ = options.Parent;

            if ~isempty(options.Scheme)
                obj.PrivateScheme_ = ana.config.scheme(options.Scheme);
                obj.PrivateType_ = obj.PrivateScheme_.type();
            end
        end

        function res = parent(obj)
            %PARENT   Return the parent node.
            %
            %   Returns an empty array if the node has no parent.
            %
            arguments
                obj ana.config.node.base
            end

            res = obj.PrivateParent_;
        end

        function res = dump(obj,options)
            %DUMP   Serialize node contents to a string.
            %
            arguments
                obj ana.config.node.base
                options.Comment (1,1) {mustBeNumericOrLogical} = false
            end

            wr = ana.io.writer(Indentation=ana.default.Indentation);
            obj.serialize_(wr,Comment=options.Comment);

            res = string(wr);
        end
    end

    methods (Abstract)
        %GET        Get contents as MATLAB values.
        %
        %   Returns the contents of the node as MATLAB values,
        %   rather than as configuration node instances.
        %
        %   The interpretation of additional arguments and the
        %   representation of the returned contents depend on the
        %   node type.
        %
        % See also: set
        res = get(obj,varargin)

        %SET        Assign contents from MATLAB values.
        %
        % The implementation is node-type dependent. For a leaf, for example,
        % this is
        %
        %     obj.set(value)
        %
        % while for a dict, this becomes
        %
        %     obj.set(key,value)
        %
        % Empty values are treated as values, not as instructions to
        % remove contents.
        %
        % See also: get, clear, reset
        set(obj,varargin)

        %CLEAR      Remove contents.
        %
        % The implementation is node-type dependent. For container nodes,
        % arguments may identify individual entries to be removed.
        %
        % Unlike reset(), this method does not restore scheme-defined
        % defaults.
        %
        % See also: set, reset
        clear(obj,varargin)

        %RESET      Restore default contents.
        %
        %   If a scheme is associated with the node, its contents are
        %   reset according to the scheme's definition. Otherwise,
        %   reset() is equivalent to clear().
        %
        % See also: set, clear
        reset(obj)
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
