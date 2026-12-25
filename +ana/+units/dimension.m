classdef dimension
    %ana.units.dimension        Dimensional exponents in the ANA basis.
    %
    %   The seven basis dimensions follow UCUM, rather than the seven SI
    %   base quantities: length (m), time (s), mass (g), plane angle (rad),
    %   temperature (K), electric charge (C), and luminous intensity (cd).
    %   Amount of substance is represented as a dimensionless count.
    %
    %   DIM stores the exponents in this order as a double row vector.
    %   Non-integer dimensional exponents are permitted. Unlike the rational
    %   exponent of an elementary term, DIM uses floating-point arithmetic
    %   and is subject to its rounding limitations.
    %
    %   This is an internal representation, not the SI base-unit system
    %   or a claim of UCUM syntax compatibility.
    %
    %   References:
    %   https://doi.org/10.59161/AUEZ1291 (SI Brochure, section 2)
    %   https://ucum.org/ucum#section-Base-Units (informative)

    %% PROPERTIES
    properties(Constant)
        Length = 1          % Length in meter (m).
        Time = 2            % Time in seconds (s).
        Mass = 3            % Mass in grams (g).
        Angle = 4           % Plane angle in radians (rad).
        Temperature = 5     % Temperature in kelvins (K).
        Charge = 6          % Electric charge in coulombs (C).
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