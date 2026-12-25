classdef rational
    %ana.type.rational      Summary of this class goes here
    %
    %   Detailed explanation goes here
    %

    %% PROPERTIES
    properties(SetAccess=immutable)
        Numerator
        Denominator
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
            res = ana.type.rational.reduced(n+m,d);
        end

        function res = minus(a,b)
            %MINUS   Subtract using the least common denominator.
            [n,m,d] = ana.type.rational.commonDenominator(a,b);
            res = ana.type.rational.reduced(n-m,d);
        end

        function res = times(a,b)
            %TIMES   Cancel common factors before multiplying.
            [n,d] = ana.type.rational.parts(a);
            [m,e] = ana.type.rational.parts(b);
            g = gcd(n,e);
            h = gcd(m,d);
            res = ana.type.rational.reduced((n/g)*(m/h),(d/h)*(e/g));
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
                res = ana.type.rational.reduced(d^(-k),n^(-k));
            else
                res = ana.type.rational.reduced(n^k,d^k);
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
            %   Reduce before arithmetic to limit intermediate products.
            arguments
                value (1,1)
            end
            if isnumeric(value)
                value = ana.type.rational(double(value));
            end
            [n,d] = ana.type.rational.normalize(double(value.Numerator), ...
                double(value.Denominator));
        end

        function res = reduced(n,d)
            %REDUCED   Construct an arithmetic result in lowest terms.
            [n,d] = ana.type.rational.normalize(n,d);
            res = ana.type.rational(n,d);
        end

        function [n,d] = normalize(n,d)
            %NORMALIZE   Reduce integer components and keep the sign in n.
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
            %RATIONAL Construct an instance of this class
            %
            %   Detailed explanation goes here
            %
            arguments
                num (1,1) {mustBeNumeric}
                den {mustBeNumeric,mustBeScalarOrEmpty} = []
                options.Tolerance (1,1) {mustBeNumeric} = 1e-6
            end
            
            if isempty(den)
                [num,den] = rat(num, options.Tolerance);
            end

            obj.Numerator = num;
            obj.Denominator = den;
        end

        function res = double(obj)
            arguments
                obj ana.type.rational
            end
            res = obj.Numerator / obj.Denominator;
        end

        function res = isintegral(obj)
            arguments
                obj ana.type.rational
            end
            res = (obj.Denominator == 1);
        end
    end
end