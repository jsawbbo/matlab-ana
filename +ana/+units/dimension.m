classdef dimension
    %ana.units.dimension        Dimensional exponents in the ANA basis.
    %
    %   The seven basis dimensions follow UCUM, rather than the seven SI
    %   base quantities: length (m), time (s), mass (g), plane angle (rad),
    %   temperature (K), electric charge (C), and luminous intensity (cd).
    %   Amount of substance is represented as a dimensionless count.
    %
    %   DIM stores the exponents in this order as a rational row vector.
    %   Dimensional arithmetic is exact within the range of ana.type.rational.
    %   Numeric floating-point exponents are approximated by that type's
    %   constructor; supply rational exponents for exact input.
    %   Equality compares dimensions, not physical quantity kinds.
    %   Use unit.basis() to obtain a symbolic unit product corresponding
    %   to the dimensional exponents.
    %
    %   This is an internal representation, not the SI base-unit system
    %   or a claim of UCUM syntax compatibility.
    %
    %   References:
    %   https://doi.org/10.59161/AUEZ1291 (SI Brochure, section 2)
    %   https://ucum.org/ucum#section-Base-Units (informative)

    %% PROPERTIES
    properties(Constant,Hidden)
        Length = 1          % Length in meter (m).
        Time = 2            % Time in seconds (s).
        Mass = 3            % Mass in grams (g).
        Angle = 4           % Plane angle in radians (rad).
        Temperature = 5     % Temperature in kelvins (K).
        Charge = 6          % Electric charge in coulombs (C).
        Intensity = 7       % Luminous intensity in candela (cd).
    end

    properties(SetAccess = protected)
        Dim (1,7) ana.type.rational = ...
            ana.type.rational(zeros(1,7))
    end

    %% MATLAB
    methods(Hidden)
        function disp(obj)
            fprintf("    [");
            fprintf("%2d ",obj.Dim(:).Numerator);
            fprintf(";\n     ");
            fprintf("%2d ",obj.Dim(:).Denominator);
            fprintf("]\n");
        end

        function display(obj) %#ok<DISPLAY>
            ana.type.display(obj, inputname(1));
        end
    end

    %% OPERATORS
    methods
        function res = eq(a,b)
            %EQ   Compare all seven dimensional exponents exactly.
            arguments
                a (1,1) ana.units.dimension
                b (1,1) ana.units.dimension
            end
            res = all(a.Dim == b.Dim);
        end

        function res = mtimes(a,b)
            %MTIMES   Multiply dimensions by adding their exponents.
            arguments
                a (1,1) ana.units.dimension
                b (1,1) ana.units.dimension
            end

            res = ana.units.dimension(a.Dim + b.Dim);
        end

        function res = mrdivide(a,b)
            %MRDIVIDE   Divide dimensions by subtracting their exponents.
            arguments
                a (1,1) ana.units.dimension
                b (1,1) ana.units.dimension
            end

            res = ana.units.dimension(a.Dim - b.Dim);
        end

        function res = mpower(a,b)
            %MPOWER   Scale all dimensional exponents by a rational power.
            arguments
                a (1,1) ana.units.dimension
                b (1,1) ana.type.rational
            end

            res = ana.units.dimension(a.Dim .* b);
        end
    end

    %% PUBLIC
    methods
        function obj = dimension(varargin)
            %DIMENSION   Construct a dimension from seven exponents.
            %
            %   Accept a numeric or rational vector, seven separate values,
            %   or a cell vector of components. Without input, construct
            %   the dimensionless identity. Store the result as a row.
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

            if ~isa(dim,'ana.type.rational')
                dim = ana.type.rational(dim);
            end
            mustBeVector(dim)

            assert(numel(dim) == 7);

            obj.Dim = reshape(dim,1,[]);
        end

        function res = isdimensionless(obj)
            %ISDIMENSIONLESS   True if all dimensional exponents are zero.
            arguments
                obj ana.units.dimension
            end

            res = all(obj.Dim == 0);
        end
    end
end