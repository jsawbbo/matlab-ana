classdef (Abstract) hierarchy < ana.config.common
    %ana.config.hierarchy       Base class for hierarchy navigation.
    %
    %   undefined
    %

    %% PROPERTIES
    properties(SetAccess = protected)
        PrivateIndex_ ana.fs.path = ana.fs.path()   % Navigational path.
    end

    %% INTERNAL
    methods(Access=protected)

    end

    %% PUBLIC
    methods
        function obj = hierarchy(index, options)
            %INDEX      Create an instance of this class.
            %
            arguments
                index = []
                options.Parent = []
                options.Scheme = []
            end

            if ~isempty(index)
                
            end

            obj@ana.config.common(Parent=options.Parent,Scheme=options.Scheme);
        end

        function res = index(obj)
            %INDEX      Get the navigation path.
            %
            arguments
                obj ana.config.indexed
            end

            res = obj.PrivateIndex_;
        end

        function res = key(obj)
            %KEY        Get the navigation key of this branch.
            %
            arguments
                obj ana.config.indexed
            end

            if isempty(obj.PrivateIndex_)
                res = "/";
            else
                res = obj.PrivateIndex_(end);
            end
        end

        function res = isroot(obj)
            %ROOT       Check if this branch is the root.
            %
            arguments
                obj ana.config.indexed
            end

            res = isempty(obj.PrivateIndex_);
        end
    end
end