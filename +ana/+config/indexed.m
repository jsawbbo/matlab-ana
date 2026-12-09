classdef (Abstract) indexed < ana.config.common
    %ana.config.index       Base class for index items.
    %
    %   undefined
    %

    %% PROPERTIES
    properties(SetAccess = protected)
        PrivateIndex_ ana.fs.path = "." % Navigational path.
    end

    methods
        function obj = indexed(options)
            %INDEX      Create an instance of this class.
            %
            arguments
                options.Parent = [];
                options.Scheme = [];
            end

            obj@ana.config.common(Parent=options.Parent,Scheme=options.Scheme);
        end

        function res = index(obj)
            %INDEX      FIXME
            %
            arguments
                obj ana.config.common
            end

            res = obj.PrivateIndex_;
        end
    end
end