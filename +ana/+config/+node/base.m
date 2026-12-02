classdef (Abstract) base < handle
    %ana.config.node.base   Common parent for configuration nodes and branches.
    %
    
    %% PROPERTIES
    properties (SetAccess=protected)
        PrivateParent_ = [];            % Parent node.
        PrivateScheme_ = [];            % Scheme node (if available).
        PrivateType_ = [];              % Node or data type.
        PrivateData_ = [];              % Representation of encapsulated data.
    end

    %% INTERNAL
    methods (Hidden,Access = protected)
        function res = indent_(~,level)
            %INDENT_    Returns target column for indentation.
            res = ana.default.YAMLIndentation*level;
            % TODO:
            % - make this configurable
        end

        function writeYamlKey_(obj, fd, name, level)
            %WRITEYAMLKEY_      Write a mapping key before streaming its value.
            %
            % Dump a one-entry mapping so SnakeYAML formats the name as a key.
            %
            entry = ana.type.dict(string(name), {struct()});
            header = ana.file.yaml.dump(entry);
            suffix = " {}" + newline;
            assert(endsWith(header, suffix), "ANA:Config:InvalidYamlKey", ...
                "Could not format the YAML mapping key '%s'.", name);
            header = extractBefore(header, strlength(header) - strlength(suffix) + 1);

            indent = pad("", obj.indent_(level));
            fprintf(fd, "%s%s", indent, replace(header, newline, newline + indent));
        end
    end

    methods (Abstract, Hidden, Access=protected)
        %SAVE_      Emit node contents as YAML at the requested indentation level.
        %
        save_(obj, fd, options)
    end

    methods (Abstract)
        %GET        Return the contents as MATLAB values.
        %
        res = get(obj)

        %ISPARTIAL  Check for missing required values and report their paths.
        %
        %   MISSING collects paths already reported. KEY gives this node's
        %   path, which containers extend when checking their children.
        %   
        [res, missing] = ispartial(obj, missing, key)
    end

    %% HELPER
    methods
        function disp(obj)
            save_(obj,1,Level=1,Comment=false);
            fprintf("\n")
        end

        function display(obj) %#ok<DISPLAY>
            ana.type.display(obj, inputname(1));
        end
    end        

    %% SCHEME
    methods (Access = protected)
        function res = initialize(obj) %#ok<STOUT,MANU>
            %INIT   Initialize (if scheme is present)
            error("ANA:logic:requiresImplementation", "Internal error: method requires implementation.")
        end

        function [valid,reason] = validate(obj,item) %#ok<STOUT,INUSD>
            %VALIDATE   Validate an assignment.
            %
            %   This method shall return the validity of a set() operation, where
            %   the argument (`item`) depends on the node type.
            %
            %   On failure it also returns a reason for failure (as string).
            %
            error("ANA:logic:requiresImplementation", "Internal error: method requires implementation.")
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
            %base   Construct an instance of this class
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
            %ROOT   Find root node.
            %
            arguments
                obj 
            end

            res = obj;
            while ~isempty(res.PrivateParent_)
                res = res.PrivateParent_;
            end
        end

        function dump(obj, fd)
            %DUMP Write node contents as YAML to an open file or standard output.
            arguments
                obj
                fd (1,1) double = 1
            end
            save_(obj,fd,Level=0);
        end

        function clear(obj)
            %CLEAR  Clear content.
            %
            % Clear or re-initialize contents to default values.
            %
            % This is the same as
            %
            %   obj.set([])
            %
            obj.initialize();
        end

        function set(obj,varargin)
            %SET    Set entries.
            %
            error("ANA:logic:requiresImplementation", "Internal error: function or method should but is not implemented.")
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
