classdef testdict < matlab.unittest.TestCase
    % Unit tests for ana.type.dict.
    % Dot references address stored data; public instance methods take
    % precedence when called with parentheses. Empty assignment removes keys.

    methods (Test)
        function emptyConstructor(tc)
            d = ana.type.dict();
            tc.verifyEmpty(fieldnames(d));
            tc.verifyFalse(isfield(d, "missing"));
        end

        function dotAccess(tc)
            d = ana.type.dict();
            d.answer = 42;
            d.("matrix") = magic(3);
            tc.verifyEqual(d.answer, 42);
            tc.verifyEqual(d.("answer"), 42);
            tc.verifyEqual(d.('answer'), 42);
            tc.verifyEqual(d.matrix, magic(3));
            tc.verifyEqual(d.("matrix"), magic(3));
        end

        function overwriteExistingKey(tc)
            d = ana.type.dict();
            d.value = 1;
            d.("value") = 2;
            d.value = 3;
            tc.verifyEqual(d.value, 3);
            tc.verifyEqual(fieldnames(d), {'value'});
        end

        function heterogeneousValues(tc)
            d = ana.type.dict();
            d.number = 17;
            d.text = "hello";
            d.array = [1 2; 3 4];
            d.cell = {1, "two"};
            d.zero = 0;
            d.flag = false;
            d.textEmpty = "";
            tc.verifyEqual(d.number, 17);
            tc.verifyEqual(d.text, "hello");
            tc.verifyEqual(d.array, [1 2; 3 4]);
            tc.verifyEqual(d.cell, {1, "two"});
            tc.verifyEqual(d.zero, 0);
            tc.verifyEqual(d.flag, false);
            tc.verifyEqual(d.textEmpty, "");
        end

        function constructFromStruct(tc)
            s = struct('answer', 42, 'samples', [10 20 30]);
            d = ana.type.dict(s);
            tc.verifyEqual(d.answer, 42);
            tc.verifyEqual(d.samples, [10 20 30]);
            tc.verifyEqual(sort(fieldnames(d)), {'answer'; 'samples'});
        end

        function constructFromNameValuePairs(tc)
            d = ana.type.dict("one", 1, "two", [2 3]);
            tc.verifyEqual(d.one, 1);
            tc.verifyEqual(d.two, [2 3]);
        end

        function constructFromKeyAndValueArrays(tc)
            d = ana.type.dict(["first", "second"], {42, magic(3)});
            tc.verifyEqual(d.first, 42);
            tc.verifyEqual(d.second, magic(3));
        end

        function constructFromNumericValueArray(tc)
            d = ana.type.dict(["a", "b"], [10 20]);
            tc.verifyEqual(d.a, 10);
            tc.verifyEqual(d.b, 20);
        end

        function singleKeyMatrixConstructor(tc)
            value = magic(3);
            d = ana.type.dict("matrix", value);
            tc.verifyEqual(d.matrix, value);
        end

        function invalidNameValueConstructor(tc)
            tc.verifyError(@() ana.type.dict("a", 1, "b"), ...
                "ANA:type:dict:InvalidConstructor");
        end

        function keyEnumeration(tc)
            d = ana.type.dict("b", 2, "a", 1);
            tc.verifyEqual(sort(fieldnames(d)), {'a'; 'b'});
            tc.verifyTrue(isfield(d, 'a'));
            tc.verifyTrue(isfield(d, "b"));
            tc.verifyFalse(isfield(d, "c"));
        end

        function keysWithNonIdentifierCharacters(tc)
            d = ana.type.dict();
            names = ["with space", "a.b", "a-b", "a/b"];
            for k = 1:numel(names)
                d.(names(k)) = k;
            end
            for k = 1:numel(names)
                tc.verifyEqual(d.(names(k)), k);
                tc.verifyTrue(isfield(d, names(k)));
            end
            tc.verifyEqual(d.('a-b'), 3);
            tc.verifyEqual(sort(fieldnames(d)), sort(cellstr(names(:))));
        end

        function missingKeys(tc)
            d = ana.type.dict();
            tc.verifyError(@() d.("missing"), "ANA:Dot:NoSuchField");
            tc.verifyError(@() d.missing, "ANA:Dot:NoSuchField");
        end

        function emptyAssignmentRemovesKey(tc)
            d = ana.type.dict("keep", 1, "drop", 2);
            d.drop = [];
            tc.verifyFalse(isfield(d, "drop"));
            tc.verifyEqual(fieldnames(d), {'keep'});
            tc.verifyEqual(d.keep, 1);
            tc.verifyError(@() d.drop, "ANA:Dot:NoSuchField");
        end

        function otherEmptyValuesArePreserved(tc)
            d = ana.type.dict("a", 1, "b", 2, "c", 3);
            d.a = {};
            d.b = strings(0,1);
            d.c = '';
            d.d = [];
            tc.verifyEqual(fieldnames(d), {'a';'b';'c'});
        end

        function emptyValueFromConstructor(tc)
            % Current constructor semantics differ from dot assignment.
            d = ana.type.dict("empty", []);
            tc.verifyTrue(isfield(d, "empty"));
            tc.verifyEmpty(d.empty);
            d.empty = [];
            tc.verifyFalse(isfield(d, "empty"));
        end

        function rmfieldRemovesKey(tc)
            d = ana.type.dict("keep", 1, "drop", 2);
            d = rmfield(d, "drop");
            tc.verifyFalse(isfield(d, "drop"));
            tc.verifyTrue(isfield(d, "keep"));
            tc.verifyEqual(d.keep, 1);
        end

        function rmfieldRemovesMultipleKeys(tc)
            d = ana.type.dict("a", 1, "b", 2, "c", 3);
            d = rmfield(d, ["a", "c"]);
            tc.verifyEqual(fieldnames(d), {'b'});
            tc.verifyEqual(d.b, 2);
        end

        function convertToStruct(tc)
            d = ana.type.dict("alpha", 1, "beta", [2 3]);
            s = struct(d);
            tc.verifyEqual(s.alpha, 1);
            tc.verifyEqual(s.beta, [2 3]);
            tc.verifyEqual(sort(fieldnames(s)), sort(fieldnames(d)));
        end

        function nestedIndexing(tc)
            d = ana.type.dict();
            d.node = struct('child', struct('value', 5));
            tc.verifyEqual(d.node.child.value, 5);
            tc.verifyEqual(d.("node").child.value, 5);
            d.node.child.value = 10;
            tc.verifyEqual(d.node.child.value, 10);
        end

        function missingIntermediateField(tc)
            d = ana.type.dict();
            tc.verifyError(@() assignMissing(d), "ANA:Dot:NoSuchField");
        end

        function nestedDictionary(tc)
            d = ana.type.dict();
            d.node = ana.type.dict("child", 5);
            d.node.child = 10;
            tc.verifyEqual(d.node.child, 10);
            d.node.child = [];
            tc.verifyTrue(isfield(d, "node"));
            tc.verifyFalse(isfield(d.node, "child"));
        end

        function dotIndexingIntoStoredArray(tc)
            d = ana.type.dict();
            d.array = [10 20 30];
        
            tc.verifyEqual(d.array(2), 20);
        
            d.array(2) = 99;
            tc.verifyEqual(d.array, [10 99 30]);
        
            % Partial deletion.
            d.array(1:2) = [];
            tc.verifyEqual(d.array, [30]);
        
            % Explicit key removal.
            d.array = [];
            tc.verifyFalse(isfield(d, "array"));
        end

        function commaSeparatedList(tc)
            d = ana.type.dict();
            d.cells = {1, "two", 3};
            [a,b,c] = d.cells{:};
            tc.verifyEqual({a,b,c}, {1, "two", 3});
            tc.verifyEqual({d.cells{:}}, {1, "two", 3});
            [d.cells{:}] = deal(4,5,6);
            tc.verifyEqual(d.cells, {4,5,6});
        end

        function methodNamesAreValidKeys(tc)
            names = ["fieldnames", "isfield", "rmfield", "struct", ...
                     "disp", "display", "dict", "size"];
            d = ana.type.dict();
            for k = 1:numel(names)
                d.(names(k)) = k;
            end
            for k = 1:numel(names)
                tc.verifyEqual(d.(names(k)), k, ...
                    "Dot access failed for key '" + names(k) + "'.");
            end
            tc.verifyEqual(sort(fieldnames(d)), sort(cellstr(names(:))));
        end

        function methodCallsWinOverSameNamedKeys(tc)
            d = ana.type.dict();
            d.fieldnames = "stored fieldnames value";
            d.isfield = "stored isfield value";
            d.struct = "stored struct value";
            tc.verifyEqual(d.fieldnames, "stored fieldnames value");
            tc.verifyEqual(d.isfield, "stored isfield value");
            tc.verifyTrue(d.isfield("fieldnames"));
            tc.verifyEqual(sort(d.fieldnames()), sort(fieldnames(d)));
            s = d.struct();
            tc.verifyEqual(s.fieldnames, "stored fieldnames value");
            tc.verifyEqual(s.struct, "stored struct value");
        end

        function rmfieldMethodCollidingWithKey(tc)
            d = ana.type.dict();
            d.rmfield = "stored rmfield value";
            d.target = 123;
            tc.verifyEqual(d.rmfield, "stored rmfield value");
            d = d.rmfield("target");
            tc.verifyFalse(isfield(d, "target"));
            tc.verifyEqual(d.rmfield, "stored rmfield value");
        end

        function methodNamedKeyCanBeIndexedAsData(tc)
            d = ana.type.dict();
            d.size = [10 20 30];
            tc.verifyEqual(d.size(), size(d));
            tc.verifyEqual(d.size(2), size(d,2));
            value = d.size;
            tc.verifyEqual(value(2), 20);
            d.size(2) = 99;
            tc.verifyEqual(d.size, [10 99 30]);
        end

        function formerMethodNamesAreOrdinaryKeys(tc)
            d = ana.type.dict();
            d.keys = [10 20 30];
            d.isKey = [40 50 60];
            d.remove = [70 80 90];
            tc.verifyEqual(d.keys(2), 20);
            tc.verifyEqual(d.isKey(2), 50);
            tc.verifyEqual(d.remove(2), 80);
        end

        function privatePropertyNameAsKey(tc)
            d = ana.type.dict();
            d.PrivateData_ = 42;
            tc.verifyEqual(d.PrivateData_, 42);
            tc.verifyTrue(isfield(d, "PrivateData_"));
            tc.verifyEqual(fieldnames(d), {'PrivateData_'});
        end

        function valueSemantics(tc)
            a = ana.type.dict("node", struct('value', 1));
            b = a;
            b.node.value = 2;
            tc.verifyEqual(a.node.value, 1);
            tc.verifyEqual(b.node.value, 2);
            b.node = [];
            tc.verifyTrue(isfield(a, "node"));
            tc.verifyFalse(isfield(b, "node"));
        end
    end
end

function assignMissing(d)
    d.missing.child = 42;
end


    