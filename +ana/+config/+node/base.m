classdef base < handle
    %ana.config.node.base               Configuration node base class.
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
            res = 2*level;
            % TODO:
            % - make this configurable
        end

        function save_(obj,fd,options)
            %SAVE_      Emit node in YAML format.
            arguments
                obj (1,1) 
                fd (1,1) double 
                options.Level (1,1) {mustBeInteger,mustBeGreaterThan(options.Level,-1)} = 0
                options.Comment (1,1) {mustBeNumericOrLogical} = false
            end

            error("ANA:logic:requiresImplementation", "Internal error: function or method should but is not implemented.")
        end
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

    %% PROTECTED
    methods (Access=protected)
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

        function res = get(obj)
            %GET    Get content(s) as Matlab value.
            %
            error("ANA:logic:requiresImplementation", "Internal error: function or method should but is not implemented.")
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
        
        function [res,missing] = ispartial(obj,missing,key)
            %ISPARTIAL      Check if configuration does not fulfill requirements.
            %
            %   A configuration should only be saved if requirements are fulfilled (see "Rules" in <a
            %   href="https://github.com/jsawbbo/matlab-ana/blob/main/scheme/README.md">scheme/README.md</a>).
            %   This method checks if there are unsatisfied requirements.
            %
            arguments
                obj ana.config.node.base
                missing = {}
                key = {}
            end

            error("ANA:logic:requiresImplementation", "Internal error: function or method should but is not implemented.")
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
