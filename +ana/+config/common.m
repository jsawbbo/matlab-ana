classdef (Abstract) common < handle
    %ana.config.common      Common base class for branches and nodes.
    %
    %   Provides parent association and optional scheme association,
    %   independently of the semantics of the derived class.
    %

    %% PROPERTIES
    properties (SetAccess=protected)
        PrivateParent_ = [];        % Parent object.
        PrivateScheme_ = [];        % Associated scheme (if available).
    end

    %% INTERNAL
    methods (Access=protected)
        function unlink(obj)
            %UNLINK     Remove the reference to the parent.
            %
            arguments
                obj ana.config.common
            end

            obj.PrivateParent_ = [];
        end
    end

    %% PUBLIC
    methods
        function obj = common(options)
            %COMMON     Construct an instance of this class.
            %
            arguments
                options.Parent = [];
                options.Scheme = [];
            end

            obj.PrivateParent_ = options.Parent;

            if ~isempty(options.Scheme)
                obj.PrivateScheme_ = ana.config.scheme(options.Scheme);
            end
        end

        function res = parent(obj)
            %PARENT     Return the parent object.
            %
            %   Returns an empty array if the object has no parent.
            %
            arguments
                obj ana.config.common
            end

            res = obj.PrivateParent_;
        end

        function res = hasscheme(obj)
            %HASSCHEME  Check if a scheme is associated.
            %
            res = ~isempty(obj.PrivateScheme_);
        end
    end
end