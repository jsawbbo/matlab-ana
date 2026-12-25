classdef rational
    %ana.type.rational      Rational number represented by a fraction.
    %
    %   A rational number stores an immutable numerator and denominator.
    %   Components are reduced to lowest terms with a positive denominator.
    %   Explicit components must be finite real integers with a nonzero
    %   denominator. Zero is represented as 0/1.
    %
    %   R = ana.type.rational(N,D) constructs the reduced fraction N/D.
    %   R = ana.type.rational(X) approximates X using RAT.
    %   R = ana.type.rational(X,Tolerance=T) specifies the RAT tolerance
    %   (default: 1e-6).
    %
    %   Scalar arithmetic and comparisons accept rational numbers and
    %   numeric scalars. Numeric operands are converted using the default
    %   tolerance. Arithmetic results are normalized by the constructor.
    %   Powers require integer exponents.
    %
    %   Precision is limited: arithmetic uses double-precision components,
    %   not arbitrary-precision integers. Exact integer arithmetic is only
    %   guaranteed for representable integer intermediates (conservatively,
    %   within FLINTMAX). Large components or intermediate products may
    %   cause rounding, incorrect comparisons or errors. Conversion from
    %   floating-point values using RAT is itself an approximation.
    %
    %   Example:
    %       a = ana.type.rational(1,3);
    %       b = ana.type.rational(1,6);
    %       c = a + b;                      % 1/2
    %       double(c)                       % 0.5
    %
    %   See also rat, gcd, flintmax.

    %% PROPERTIES
    properties(SetAccess=immutable)
        Numerator       % Stored numerator.
        Denominator     % Stored denominator.
    end

    %% OPERATORS
    methods
        function res = uplus(obj)
            %UPLUS   Preserve the original representation.
            res = obj;
        end

        function res = uminus(obj)
            %UMINUS   Negate the fraction.
            [n,d] = ana.type.rational.parts(obj);
            res = ana.type.rational(-n,d);
        end

        function res = plus(a,b)
            %PLUS   Add using the least common denominator.
            [n,m,d] = ana.type.rational.commonDenominator(a,b);
            res = ana.type.rational(n+m,d);
        end

        function res = minus(a,b)
            %MINUS   Subtract using the least common denominator.
            [n,m,d] = ana.type.rational.commonDenominator(a,b);
            res = ana.type.rational(n-m,d);
        end

        function res = times(a,b)
            %TIMES   Cancel common factors before multiplying.
            [n,d] = ana.type.rational.parts(a);
            [m,e] = ana.type.rational.parts(b);
            g = gcd(n,e);
            h = gcd(m,d);
            res = ana.type.rational((n/g)*(m/h),(d/h)*(e/g));
        end

        function res = mtimes(a,b)
            %MTIMES   Multiply scalar fractions.
            res = times(a,b);
        end

        function res = rdivide(a,b)
            %RDIVIDE   Multiply by the reciprocal of a nonzero divisor.
            [m,e] = ana.type.rational.parts(b);
            if m == 0
                error("ANA:Rational:DivisionByZero","Cannot divide by zero.")
            end
            res = a .* ana.type.rational(e,m);
        end

        function res = mrdivide(a,b)
            %MRDIVIDE   Divide scalar fractions.
            res = rdivide(a,b);
        end

        function res = ldivide(a,b)
            %LDIVIDE   Divide the right operand by the left operand.
            res = rdivide(b,a);
        end

        function res = mldivide(a,b)
            %MLDIVIDE   Solve a*x = b for scalar fractions.
            res = rdivide(b,a);
        end

        function res = power(a,b)
            %POWER   Raise a fraction to an integer power.
            [n,d] = ana.type.rational.parts(a);
            [k,e] = ana.type.rational.parts(b);
            if e ~= 1
                error("ANA:Rational:NonIntegerExponent","Expected an integer exponent.")
            end
            if k < 0
                res = ana.type.rational(d^(-k),n^(-k));
            else
                res = ana.type.rational(n^k,d^k);
            end
        end

        function res = mpower(a,b)
            %MPOWER   Raise a scalar fraction to an integer power.
            res = power(a,b);
        end

        function res = eq(a,b)
            %EQ   Test whether a is equal to b.
            [n,m] = ana.type.rational.commonDenominator(a,b);
            res = n == m;
        end

        function res = ne(a,b)
            %NE   Test whether a is different from b.
            [n,m] = ana.type.rational.commonDenominator(a,b);
            res = n ~= m;
        end

        function res = lt(a,b)
            %LT   Test whether a is less than b.
            [n,m] = ana.type.rational.commonDenominator(a,b);
            res = n < m;
        end

        function res = le(a,b)
            %LE   Test whether a is less than or equal to b.
            [n,m] = ana.type.rational.commonDenominator(a,b);
            res = n <= m;
        end

        function res = gt(a,b)
            %GT   Test whether a is greater than b.
            [n,m] = ana.type.rational.commonDenominator(a,b);
            res = n > m;
        end

        function res = ge(a,b)
            %GE   Test whether a is greater than or equal to b.
            [n,m] = ana.type.rational.commonDenominator(a,b);
            res = n >= m;
        end
    end

    methods(Static,Access=private)
        function [n,d] = parts(value)
            %PARTS   Convert a numeric scalar using the constructor's tolerance.
            arguments
                value (1,1)
            end
            if isnumeric(value)
                value = ana.type.rational(double(value));
            end
            n = value.Numerator;
            d = value.Denominator;
        end

        function [n,d] = normalize(n,d)
            %NORMALIZE   Reduce integer components and keep the sign in n.
            arguments
                n (1,1) double {mustBeReal,mustBeFinite,mustBeInteger}
                d (1,1) double {mustBeReal,mustBeFinite,mustBeInteger}
            end
            if d == 0
                error("ANA:Rational:DivisionByZero","A denominator cannot be zero.")
            end
            g = sign(d)*gcd(n,d);
            n = n/g;
            d = d/g;
        end

        function [n,m,d] = commonDenominator(a,b)
            %COMMONDENOMINATOR   Express a and b as n/d and m/d with d positive.
            [n,d] = ana.type.rational.parts(a);
            [m,e] = ana.type.rational.parts(b);
            g = gcd(d,e);
            n = n*(e/g);
            m = m*(d/g);
            d = d*(e/g);
        end
    end

    %% PUBLIC
    methods
        function obj = rational(num,den,options)
            %RATIONAL   Construct a rational number.
            %
            %   RATIONAL(N,D) reduces the supplied integer components.
            %   RATIONAL(X) or RATIONAL(X,[]) uses RAT to approximate X.
            %   Tolerance specifies the approximation tolerance for RAT
            %   and is ignored when a denominator is supplied.
            %
            arguments
                num (1,1) double {mustBeReal,mustBeFinite}
                den double {mustBeScalarOrEmpty,mustBeReal,mustBeFinite,mustBeInteger} = []
                options.Tolerance (1,1) double {mustBeReal,mustBeFinite,mustBeNonnegative} = 1e-6
            end
            
            if isempty(den)
                [num,den] = rat(num, options.Tolerance);
            end

            [num,den] = ana.type.rational.normalize(num,den);
            obj.Numerator = num;
            obj.Denominator = den;
        end

        function res = double(obj)
            %DOUBLE   Convert the fraction to a double-precision scalar.
            arguments
                obj (1,1) ana.type.rational
            end
            res = double(obj.Numerator) / double(obj.Denominator);
        end

        function res = isintegral(obj)
            %ISINTEGRAL   True if the rational number is an integer.
            arguments
                obj ana.type.rational
            end
            res = (obj.Denominator == 1);
        end

        function res = string(obj)
            %STRING   Convert the fraction to a string.
            arguments
                obj (1,1) ana.type.rational
            end
            
            if obj.Denominator == 1
                res = string(obj.Numerator);
            else
                res = string(obj.Numerator) + "/" + string(obj.Denominator);
            end
        end
    end
end