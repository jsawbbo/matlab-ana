classdef testparen < matlab.unittest.TestCase
    methods (Test)
        function readsAndUpdatesArraySelections(testCase)
            obj = paren_fixture([1 2 3; 4 5 6]);

            testCase.verifyEqual(obj(:,end), [3; 6]);
            testCase.verifyEqual(obj([true false], [1 3]), [1 3]);
            testCase.verifyEqual(obj([]), zeros(0,0));

            obj(:, [1 3]) = [7 8; 9 10];
            testCase.verifyEqual(obj(:,:), [7 2 8; 9 5 10]);
        end

        function forwardsChainedIndexingAndWritesBack(testCase)
            data = struct('values', {[1 2 3], [4 5 6]});
            obj = paren_fixture(data);
            testCase.verifyEqual(obj(2).values(2), 5);

            obj(2).values(2) = 8;
            obj(1).values(2) = [];
            testCase.verifyEqual(obj(2).values, [4 8 6]);
            testCase.verifyEqual(obj(1).values, [1 3]);
        end

        function forwardsCommaSeparatedLists(testCase)
            obj = paren_fixture(struct('value', {1, 2, 3}));

            [first, third] = obj([1 3]).value;
            testCase.verifyEqual([first third], [1 3]);
            [obj([1 3]).value] = deal(4, 6);
            testCase.verifyEqual([obj(:).value], [4 2 6]);
        end

        function forwardsToCustomizedDotIndexing(testCase)
            child = dot_fixture();
            child.payload = [1 2];
            obj = paren_fixture(struct('child', child));

            obj(1).child.payload(2) = 3;
            testCase.verifyEqual(obj(1).child.payload, [1 3]);
            testCase.verifyEqual(child.payload, [1 2]);
        end

        function deletesSelections(testCase)
            obj = paren_fixture([1 2 3; 4 5 6]);

            obj(:,2) = [];
            testCase.verifyEqual(obj(:,:), [1 3; 4 6]);
            obj(:) = [];
            testCase.verifyTrue(isempty(obj));
        end

        function preservesValueSemantics(testCase)
            original = paren_fixture(struct('value', 1));
            copy = original;
            copy(1).value = 2;

            testCase.verifyEqual(original(1).value, 1);
            testCase.verifyEqual(copy(1).value, 2);
        end

        function preservesHandleSemantics(testCase)
            original = paren_handle_fixture(struct('value', 1));
            alias = original;
            alias(1).value = 2;

            testCase.verifyEqual(original(1).value, 2);
        end
    end
end
