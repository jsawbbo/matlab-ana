classdef (Abstract) base < handle
    %ana.config.node.base   Base class for configuration nodes and branches.
    %
    %   The configuration in ANA is organized hierarchically, i.e. in a tree format.
    %   We distinguish between branches and data nodes.
    %
    %   Branches represent the organizational structure of configurations, whereas nodes represent 
    %   the scheme-defined configuration data. Both may be hierarchical, but only nodes represent 
    %   configuration entries.
    %
    
    %% PROPERTIES
    properties (SetAccess=protected)
        PrivateParent_ = [];            % Parent node.
        PrivateScheme_ = [];            % Scheme node (if available).
        PrivateType_ = [];              % Node or data type.
        PrivateData_ = [];              % Representation of encapsulated data.
    end

    %% HELPER
    methods (Abstract, Hidden, Access=protected)
        %SERIALIZE_     Serialize node contents in YAML format.
        %
        % This method serializes the content using ana.io.writer. 
        %
        % Options:
        %   Comment     Boolean value indication if comments should appear in the output.
        %
        serialize_(obj, writer, options)
    end

    %% MATLAB
    methods(Hidden)
        function disp(obj)
            wr = ana.io.writer(FileID=1);
            obj.serialize_(wr,Comment=false);
            wr.putln();
        end

        function display(obj) %#ok<DISPLAY>
            ana.type.display(obj, inputname(1));
        end
    end        

    %% SCHEME
    methods (Abstract, Hidden, Access = protected)
        %VALIDATE   Validate an assignment.
        %
        %   This method shall return the validity of a set() operation, where
        %   the argument (`item`) depends on the node type.
        %
        %   On failure it also returns a reason for failure (as string).
        %
        [valid,reason] = validate(obj,item)

        %ISPARTIAL  Check for missing required values and report their paths.
        %
        % Syntax:
        %   [partial,missing] = obj.ispartial();
        %
        % Input arguments missing and key are used internally.
        % 
        % This function returns the truth-value `partial` and a cell list of
        % `missing` nodes by path (e.g. "ana.storage.searchpath").
        %
        [partial, missing] = ispartial(obj, missing, key)
    end

    methods(Hidden)
        function res = hasscheme(obj)
            %HASSCHEME  Check if a scheme is used.
            %
            res = ~isempty(obj.PrivateScheme_);
        end
    end

    %% OPERATORS
    methods
        function res = uplus(obj)
            %UPLUS      Dereference Matlab value.
            res = obj.get();
        end
    end

    %% GET/SET
    methods (Abstract)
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

        %RESET      Restore initial contents.
        %
        % This method resets the node contents according to the scheme.
        % Without a scheme, the contents are cleared.
        %
        % See also: set, clear
        reset(obj)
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

        function res = root(obj)
            %ROOT       Find root node.
            %
            arguments
                obj ana.config.node.base
            end

            res = obj;
            while ~isempty(res.PrivateParent_)
                res = res.PrivateParent_;
            end
        end

        function res = dump(obj,options)
            %DUMP   Serialize node contents to a string.
            %
            arguments
                obj ana.config.node.base
                options.Comment {mustBeNumericOrLogical} = false
            end

            wr = ana.io.writer();
            obj.serialize_(wr,Comment=options.Comment);

            res = string(wr);
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
