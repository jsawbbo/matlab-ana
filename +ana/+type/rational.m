classdef rational
    %ana.type.rational   Array of reduced fractions with int64 components.
    %
    %   R = ana.type.rational(N,D) reduces integer components of compatible
    %   sizes, placing the sign in the numerator. Zero is always 0/1.
    %   R = ana.type.rational(X) converts integers exactly and approximates
    %   floating-point values using RAT. R = ana.type.rational(X,[]) is
    %   equivalent. Tolerance=T sets the RAT tolerance (default 1e-6).
    %   R = ana.type.rational() constructs zero for array preallocation.
    %
    %   R is a MATLAB object array. R(i).Numerator and R(i).Denominator
    %   are immutable scalars. DOUBLE, STRING and ISINTEGRAL preserve shape.
    %   Element-wise operators accept numeric or rational operands with
    %   compatible sizes. Powers require integer exponents. Matrix operators
    %   support scalar scaling, scalar divisors and scalar powers only.
    %
    %   Components and arithmetic intermediates must fit in int64. Overflow
    %   raises ANA:Rational:Overflow, even if subsequent reduction could
    %   bring the result back into range.
    %
    %   Example:
    %       a = ana.type.rational([1 2],3);
    %       string(a + ana.type.rational(1,6))   % ["1/2" "5/6"]
    %
    %   See also rat, gcd, idivide.

    properties(SetAccess=immutable)
        Numerator (1,1) int64 = 0
        Denominator (1,1) int64 = 1
    end

    methods
        function obj = rational(num,den,options)
            %RATIONAL   Construct one reduced fraction per element.
            arguments
                num {mustBeNumeric,mustBeReal,mustBeFinite} = 0
                den {mustBeNumeric,mustBeReal,mustBeFinite,mustBeInteger} = []
                options.Tolerance (1,1) double {mustBeReal,mustBeFinite,mustBeNonnegative} = 1e-6
            end

            if nargin == 0
                return
            end
            if isempty(den)
                if isinteger(num) || isempty(num)
                    den = 1;
                else
                    shape = size(num);
                    [num,den] = rat(double(num(:)),options.Tolerance);
                    num = reshape(num,shape);
                    den = reshape(den,shape);
                end
            else
                mustBeInteger(num)
            end
            num = ana.type.rational.component(num);
            den = ana.type.rational.component(den);
            [num,den] = ana.type.rational.expand(num,den);
            [num,den] = ana.type.rational.normalize(num,den);

            if ~isscalar(num)
                obj = repmat(obj,size(num));
            end
            for i = 1:numel(num)
                obj(i).Numerator = num(i);
                obj(i).Denominator = den(i);
            end
        end

        function res = double(obj)
            %DOUBLE   Convert fractions to floating-point values.
            [n,d] = ana.type.rational.parts(obj);
            res = double(n)./double(d);
        end

        function res = isintegral(obj)
            %ISINTEGRAL   Identify fractions with unit denominator.
            [~,d] = ana.type.rational.parts(obj);
            res = d == 1;
        end

        function res = string(obj)
            %STRING   Format fractions, omitting unit denominators.
            [n,d] = ana.type.rational.parts(obj);
            res = string(n);
            idx = d ~= 1;
            res(idx) = res(idx) + "/" + string(d(idx));
        end
    end

    %% OPERATORS
    methods
        function res = uplus(obj)
            %UPLUS   Preserve the original representation.
            res = obj;
        end

        function res = uminus(obj)
            %UMINUS   Negate each fraction.
            [n,d] = ana.type.rational.parts(obj);
            ana.type.rational.checkOverflow(n == intmin('int64'))
            res = ana.type.rational(-n,d);
        end

        function res = plus(a,b)
            %PLUS   Add using the least common denominator.
            [n,m,d] = ana.type.rational.commonDenominator(a,b);
            s = n+m;
            ana.type.rational.checkOverflow(s-m ~= n)
            res = ana.type.rational(s,d);
        end

        function res = minus(a,b)
            %MINUS   Subtract using the least common denominator.
            [n,m,d] = ana.type.rational.commonDenominator(a,b);
            s = n-m;
            ana.type.rational.checkOverflow(s+m ~= n)
            res = ana.type.rational(s,d);
        end

        function res = times(a,b)
            %TIMES   Cancel common factors before multiplying.
            [n,d,m,e] = ana.type.rational.operands(a,b);
            res = ana.type.rational.multiply(n,d,m,e);
        end

        function res = mtimes(a,b)
            %MTIMES   Scale an array by a scalar.
            ana.type.rational.requireScalar(isscalar(a) || isscalar(b))
            res = times(a,b);
        end

        function res = rdivide(a,b)
            %RDIVIDE   Cancel before forming a potentially large reciprocal.
            [n,d,m,e] = ana.type.rational.operands(a,b);
            res = ana.type.rational.multiply(n,d,e,m);
        end

        function res = mrdivide(a,b)
            %MRDIVIDE   Divide an array by a scalar.
            ana.type.rational.requireScalar(isscalar(b))
            res = rdivide(a,b);
        end

        function res = ldivide(a,b)
            %LDIVIDE   Divide the right operand by the left operand.
            res = rdivide(b,a);
        end

        function res = mldivide(a,b)
            %MLDIVIDE   Divide an array by a scalar on the left.
            ana.type.rational.requireScalar(isscalar(a))
            res = rdivide(b,a);
        end

        function res = power(a,b)
            %POWER   Compute signed integer powers by repeated squaring.
            [n,d,k,e] = ana.type.rational.operands(a,b);
            if any(e ~= 1,'all')
                error("ANA:Rational:NonIntegerExponent","Expected an integer exponent.")
            end
            idx = k < 0;
            tmp = n(idx);
            n(idx) = d(idx);
            d(idx) = tmp;
            res = ana.type.rational(ana.type.rational.integerPower(n,k), ...
                ana.type.rational.integerPower(d,k));
        end

        function res = mpower(a,b)
            %MPOWER   Raise a scalar fraction to an integer power.
            ana.type.rational.requireScalar(isscalar(a) && isscalar(b))
            res = power(a,b);
        end

        function res = eq(a,b)
            %EQ   Reduced fractions have unique components.
            [n,d] = ana.type.rational.parts(a);
            [m,e] = ana.type.rational.parts(b);
            res = n == m & d == e;
        end

        function res = ne(a,b)
            %NE   Compare fractions for inequality.
            res = ~(a == b);
        end

        function res = lt(a,b)
            %LT   Compare numerators on a common denominator.
            [n,m] = ana.type.rational.commonDenominator(a,b);
            res = n < m;
        end

        function res = le(a,b)
            %LE   Compare fractions for less than or equal.
            res = ~(b < a);
        end

        function res = gt(a,b)
            %GT   Compare fractions for greater than.
            res = b < a;
        end

        function res = ge(a,b)
            %GE   Compare fractions for greater than or equal.
            res = ~(a < b);
        end
    end

    methods(Static,Access=private)
        function x = component(x)
            %COMPONENT   Reject out-of-range values before int64 saturates.
            if isfloat(x)
                ana.type.rational.checkOverflow(~isfinite(x) | x < -2^63 | x >= 2^63)
            elseif isa(x,'uint64')
                ana.type.rational.checkOverflow(x > uint64(intmax('int64')))
            end
            x = int64(x);
        end

        function [a,b] = expand(a,b)
            %EXPAND   Give integer operands matching sizes for GCD and IDIVIDE.
            if ~isequal(size(a),size(b))
                a = a + zeros(size(b),'int64');
                b = b + zeros(size(a),'int64');
            end
        end

        function [n,d] = parts(value)
            %PARTS   Collect scalar components in the original array shape.
            if isnumeric(value)
                value = ana.type.rational(value);
            end
            if isempty(value)
                n = zeros(size(value),'int64');
                d = n;
            else
                n = reshape([value.Numerator],size(value));
                d = reshape([value.Denominator],size(value));
            end
        end

        function [n,d,m,e] = operands(a,b)
            %OPERANDS   Convert and expand both fractions element-wise.
            [n,d] = ana.type.rational.parts(a);
            [m,e] = ana.type.rational.parts(b);
            [n,m] = ana.type.rational.expand(n,m);
            [d,e] = ana.type.rational.expand(d,e);
        end

        function [num,den] = normalize(num,den)
            %NORMALIZE   Reduce matching int64 arrays with positive final denominators.
            if any(den == 0,'all')
                error("ANA:Rational:DivisionByZero","A denominator cannot be zero.")
            end

            % Positive 2^63 cannot be stored. Cancel a factor of two
            % before changing the sign of an intmin denominator.
            idx = den == intmin('int64');
            if any(idx,'all')
                ana.type.rational.checkOverflow(rem(num(idx),int64(2)) ~= 0)
                den(idx) = idivide(den(idx),int64(2));
                num(idx) = idivide(num(idx),int64(2));
            end
            % One Euclidean step avoids taking abs(intmin) in GCD.
            d = abs(den);
            g = sign(den).*gcd(rem(num,d),d);
            ana.type.rational.checkOverflow(num == intmin('int64') & g == -1)
            num = idivide(num,g);
            den = idivide(den,g);
        end

        function res = multiply(n,d,m,e)
            %MULTIPLY   Cross-cancel n/d and m/e before forming either product.
            [n,e] = ana.type.rational.normalize(n,e);
            [m,d] = ana.type.rational.normalize(m,d);
            res = ana.type.rational(ana.type.rational.product(n,m), ...
                ana.type.rational.product(d,e));
        end

        function [n,m,d] = commonDenominator(a,b)
            %COMMONDENOMINATOR   Scale numerators, forming the LCM only if needed.
            [n,d,m,e] = ana.type.rational.operands(a,b);
            g = gcd(d,e);
            f = idivide(e,g);
            n = ana.type.rational.product(n,f);
            m = ana.type.rational.product(m,idivide(d,g));
            if nargout == 3
                d = ana.type.rational.product(d,f);
            end
        end

        function p = product(a,b)
            %PRODUCT   Detect saturated multiplication by reversing it.
            p = a.*b;
            idx = a ~= 0;
            ana.type.rational.checkOverflow(idivide(p(idx),a(idx)) ~= b(idx))
        end

        function p = integerPower(x,k)
            %INTEGERPOWER   Compute x.^abs(k) without negating intmin.
            p = ones(size(x),'int64');
            while any(k,'all')
                odd = rem(k,int64(2)) ~= 0;
                p(odd) = ana.type.rational.product(p(odd),x(odd));
                k = idivide(k,int64(2),'fix');
                active = k ~= 0;
                x(active) = ana.type.rational.product(x(active),x(active));
            end
        end

        function checkOverflow(condition)
            %CHECKOVERFLOW   Reject unrepresentable components or intermediates.
            if any(condition,'all')
                error("ANA:Rational:Overflow","Integer outside the int64 range.")
            end
        end

        function requireScalar(condition)
            %REQUIRESCALAR   Keep unsupported matrix operations distinct.
            if ~condition
                error("ANA:Rational:MatrixOperation","Use the element-wise operator.")
            end
        end
    end
end
