classdef dimension
    %ana.units.dimension        Dimensional exponents of the seven SI base quantities.
    %
    %   Detailed explanation goes here
    %
    % See also: https://ucum.org/ucum#section-Base-Units

    %% PROPERTIES
    properties(Constant)
        Length = 1          % Length in meter (m).
        Time = 2            % Time in seconds (s).
        Mass = 3            % Mass in grams (g).
        Angle = 4           % Plain angle ind rad.
        Temperature = 5     % Temperature in Kelvin (K).
        Charge = 6          % Electric charge in Coulomb (C).
        Intensity = 7       % Luminous intensity in candela (cd).
    end

    properties(SetAccess = protected)
        Dim (1,7) double = [0 0 0 0 0 0 0]      % Base dimension exponents.
    end

    %% OPERATORS
    methods
        function res = eq(a,b)
            arguments
                a (1,1) ana.units.dimension
                b (1,1) ana.units.dimension
            end
            res = all(a.Dim == b.Dim);
        end

        function res = mtimes(a,b)
            arguments
                a (1,1) ana.units.dimension
                b (1,1) ana.units.dimension
            end

            res = ana.units.dimension(a.Dim + b.Dim);
        end

        function res = mrdivide(a,b)
            arguments
                a (1,1) ana.units.dimension
                b (1,1) ana.units.dimension
            end

            res = ana.units.dimension(a.Dim - b.Dim);
        end

        function res = mpower(a,b)
            arguments
                a (1,1) ana.units.dimension
                b (1,1) double {mustBeReal,mustBeFinite}
            end

            res = ana.units.dimension(a.Dim * b);
        end
    end

    %% PUBLIC
    methods
        function obj = dimension(varargin)
            %DIMENSION          Construct an instance of this class
            %
            %   Detailed explanation goes here
            %
            arguments(Repeating)
                varargin 
            end

            if isempty(varargin)
                return
            elseif isscalar(varargin)
                dim = varargin{1};
                if iscell(dim)
                    dim = [dim{:}];
                end
            else
                dim = [varargin{:}];
            end

            mustBeNumeric(dim)
            mustBeVector(dim)
            mustBeReal(dim)
            mustBeFinite(dim)

            assert(numel(dim) == 7);

            obj.Dim = reshape(dim,1,[]);
        end

        function res = isdimensionless(obj)
            arguments
                obj ana.units.dimension
            end

            res = all(obj.Dim == 0);
        end
    end
end