classdef testdot < matlab.unittest.TestCase

    methods (Test)
        function testBasic(tc)
            obj = dot_fixture();

            obj.foo = 42;
            tc.verifyEqual(obj.foo, 42);

            obj.foo = 43;
            tc.verifyEqual(obj.foo, 43);

            obj.foo = [];
            tc.verifyEqual(obj.foo, []);

            name = "bar";
            obj.(name) = "hello";
            tc.verifyEqual(obj.(name), "hello");

            tc.verifyClass(obj, 'dot_fixture');
        end

        function testProperties(tc)
            obj = dot_fixture();

            obj.PublicValue = 42;
            tc.verifyEqual(obj.PublicValue, 42);
        end

        function testNested(tc)
            obj = dot_fixture();

            obj.foo = struct('bar', 1);
            obj.foo.bar = 42;
            tc.verifyEqual(obj.foo.bar, 42);

            obj.vec = [1 2 3];
            obj.vec(2) = 42;
            tc.verifyEqual(obj.vec, [1 42 3]);
        end

        function testCommaSeparatedList(tc)
            obj = dot_fixture();

            obj.cells = {1, 2, 3};

            [a,b,c] = obj.cells{:};
            tc.verifyEqual([a,b,c], [1 2 3]);

            tc.verifyEqual({obj.cells{:}}, {1, 2, 3});

            [obj.cells{:}] = deal(4,5,6);
            tc.verifyEqual(obj.cells, {4, 5, 6});
        end

        function testMethodCollision(tc)
            obj = dot_fixture();

            obj.size = [10 20 30];

            % Field lookup.
            tc.verifyEqual(obj.size, [10 20 30]);

            % Method invocation.
            tc.verifyEqual(obj.size(), size(obj));
            tc.verifyEqual(obj.size(2), size(obj,2));

            % Assignment must address the field.
            obj.size(2) = 42;
            tc.verifyEqual(obj.size, [10 42 30]);
        end

        function testMethods(tc)
            obj = dot_fixture();

            % Multiple outputs.
            [a,b] = obj.pair();
            tc.verifyEqual([a,b], [1 2]);

            % Chained method result.
            tc.verifyEqual(obj.makeStruct().answer, 42);

            % Method without output arguments.
            obj.ping();
        end

        function testProtectedMethod(tc)
            obj = dot_fixture();

            obj.restricted = [10 20 30];

            % Protected method must not take precedence.
            tc.verifyEqual(obj.restricted(2), 20);
        end

        function testMethodException(tc)
            obj = dot_fixture();

            obj.fail = [10 20 30];

            % The method's exception must propagate.
            % No fallback to field indexing.
            tc.verifyError(@() obj.fail(1), ...
                "MATLAB:UndefinedFunction");
        end

        function testMissingField(tc)
            obj = dot_fixture();

            tc.verifyError(@() obj.missing, ...
                "ANA:Dot:NoSuchField");

            tc.verifyError(@() assignMissing(obj), ...
                "ANA:Dot:NoSuchField");
        end

        function testFields(tc)
            obj = dot_fixture();

            % Empty container.
            tc.verifyEmpty(fieldnames(obj));
            tc.verifyFalse(isfield(obj, 'foo'));

            % Add fields.
            obj.foo = 42;
            obj.bar = [];

            % Enumerate fields.
            names = fieldnames(obj);
            tc.verifyEqual(sort(names), {'bar'; 'foo'});

            % Check existence independently of content.
            tc.verifyTrue(isfield(obj, 'foo'));
            tc.verifyTrue(isfield(obj, 'bar'));
            tc.verifyFalse(isfield(obj, 'missing'));

            % Class properties and methods are not fields.
            tc.verifyFalse(isfield(obj, 'PublicValue'));
            tc.verifyFalse(isfield(obj, 'pair'));
        end

        function testArbitraryKey(tc)
            obj = ana.type.dict();

            obj.("bar-baz") = 'xyz';

            tc.verifyEqual(obj.("bar-baz"), 'xyz');
            tc.verifyTrue(isfield(obj, "bar-baz"));
            tc.verifyEqual(fieldnames(obj), {'bar-baz'});
        end
        
        function testEmptyAssignment(tc)
            obj = dot_fixture();
        
            obj.foo = 42;
            tc.verifyTrue(isfield(obj, 'foo'));
        
            obj.foo = [];
            tc.verifyTrue(isfield(obj, 'foo'));
            tc.verifyEmpty(obj.foo);
            tc.verifyEqual(fieldnames(obj), {'foo'});
        end

        function testValueSemantics(tc)
            a = dot_fixture();
            a.foo = struct('bar', 1);

            b = a;
            b.foo.bar = 42;

            tc.verifyEqual(a.foo.bar, 1);
            tc.verifyEqual(b.foo.bar, 42);
        end

        function testHandleSemantics(tc)
            a = dot_handle_fixture();
            a.foo = struct('bar', 1);

            b = a;
            b.foo.bar = 42;

            tc.verifyEqual(a.foo.bar, 42);
            tc.verifyEqual(b.foo.bar, 42);
        end
    end
end

function assignMissing(obj)
    obj.missing.bar = 42;
end
