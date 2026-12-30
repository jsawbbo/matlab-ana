classdef testleaf < matlab.unittest.TestCase
    %TESTLEAF   Unit tests for ana.config.node.leaf.
    %
    % All schemes are in-memory structs. No YAML files, session settings,
    % filesystem state, or GUI interaction is required.
    %
    % Without a scheme, supported leaf value types may change freely.
    % A concrete scheme type constrains subsequent assignments.

    methods (Test)
        %% Basic value handling
        function defaultConstructorIsEmpty(testCase)
            node = ana.config.node.leaf();
            testCase.verifyEmpty(node.get());
        end

        function constructorPreservesNumericValue(testCase)
            value = [1 2; 3 4];
            node = ana.config.node.leaf(value);
            testCase.verifyEqual(node.get(), value);
        end

        function constructorPreservesString(testCase)
            node = ana.config.node.leaf("hello");
            testCase.verifyEqual(node.get(), "hello");
        end

        function constructorPreservesLogical(testCase)
            node = ana.config.node.leaf(true);
            testCase.verifyEqual(node.get(), true);
        end

        function unaryPlusReturnsValue(testCase)
            node = ana.config.node.leaf(42);
            testCase.verifyEqual(+node, 42);
        end

        function constructorRejectsCellValue(testCase)
            testCase.verifyError( ...
                @() ana.config.node.leaf({1,2}), ...
                'ANA:Config:ValidationFailed');
        end

        function constructorRejectsUnsupportedValue(testCase)
            testCase.verifyError( ...
                @() ana.config.node.leaf(struct('a',1)), ...
                'ANA:Config:ValidationFailed');
        end

        function untypedLeafPreservesPath(testCase)
            path = ana.fs.path("alpha/beta");
            node = ana.config.node.leaf(path);
            testCase.verifyClass(node.get(), 'ana.fs.path');
            testCase.verifyEqual(string(node.get()), string(path));
        end        

        %% Clearing, validation and declared types
        function clearWithoutSchemeEmptiesValue(testCase)
            node = ana.config.node.leaf(15);
            node.clear();
            testCase.verifyEmpty(node.get());
        end

        function untypedEmptyValueRemainsDynamic(testCase)
            node = ana.config.node.leaf([]);
            node.set(10);
            testCase.verifyEqual(node.get(), 10);
            node.set("text");
            testCase.verifyEqual(node.get(), "text");
            node.set(true);
            testCase.verifyEqual(node.get(), true);
        end

        function numericLeafCanStoreEmptyArray(testCase)
            node = ana.config.node.leaf(5,Type="numeric");
            node.set([]);
            testCase.verifyEmpty(node.get());
        end

        function untypedLeafAcceptsDifferentValueTypes(testCase)
            node = ana.config.node.leaf(10);
            node.set("text");
            testCase.verifyEqual(node.get(), "text");
            node.set(eye(2));
            testCase.verifyEqual(node.get(), eye(2));
        end

        function untypedLogicalLeafCanBecomeNumeric(testCase)
            node = ana.config.node.leaf(true);
            node.set(false);
            testCase.verifyEqual(node.get(), false);
            node.set(1);
            testCase.verifyEqual(node.get(), 1);
        end

        function untypedIntegralLeafCanBecomeFloatingPoint(testCase)
            node = ana.config.node.leaf(int32(1));
            node.set(int64(2));
            testCase.verifyEqual(node.get(), int64(2));
            node.set(2.5);
            testCase.verifyEqual(node.get(), 2.5);
        end

        function rejectsFunctionHandle(testCase)
            node = ana.config.node.leaf(1);
            testCase.verifyError(@() node.set(@sin), 'ANA:Config:ValidationFailed');
            testCase.verifyEqual(node.get(), 1);
        end

        %% Synthetic schemes (no scheme file loading)
        function validateReportsInvalidValueWithoutChangingContents(testCase)
            node = ana.config.node.leaf(5, Type="numeric");
            [valid, reason] = node.validate("text");
            testCase.verifyFalse(valid);
            testCase.verifyNotEmpty(reason);
            testCase.verifyTrue(node.validate(8));
            testCase.verifyEqual(node.get(), 5);
        end

        function explicitWildcardSchemeAllowsTypeChanges(testCase)
            node = ana.config.node.leaf(1, Scheme=struct('type','*'));
            node.set("text");
            testCase.verifyEqual(node.get(), "text");
            node.set(false);
            testCase.verifyEqual(node.get(), false);
        end

        function explicitWildcardTypeAllowsTypeChanges(testCase)
            node = ana.config.node.leaf(1, Type="*");
            node.set("text");
            testCase.verifyEqual(node.get(), "text");
            node.set(false);
            testCase.verifyEqual(node.get(), false);
        end

        %% Declared types remain static

        function schemaAcceptsNumericValue(testCase)
            sch = struct('type', 'numeric');
            node = ana.config.node.leaf(2.5, Scheme=sch);
            node.set(3.5);
            testCase.verifyEqual(node.get(), 3.5);
            testCase.verifyError(@() node.set("wrong"), 'ANA:Config:ValidationFailed');
        end

        function declaredNumericTypeRejectsChangeAndRetainsValue(testCase)
            node = ana.config.node.leaf(3, Scheme=struct('type','numeric'));
            testCase.verifyError(@() node.set("text"), 'ANA:Config:ValidationFailed');
            testCase.verifyEqual(node.get(), 3);
        end

        function declaredLogicalTypeRejectsNumeric(testCase)
            node = ana.config.node.leaf(true, Scheme=struct('type','logical'));
            node.set(false);
            testCase.verifyError(@() node.set(1), 'ANA:Config:ValidationFailed');
            testCase.verifyEqual(node.get(), false);
        end

        function declaredIntegralTypeAcceptsIntegerClassesOnly(testCase)
            node = ana.config.node.leaf(int32(1), Scheme=struct('type','integral'));
            node.set(int64(2));
            testCase.verifyEqual(node.get(), int64(2));
            testCase.verifyError(@() node.set(2.5), 'ANA:Config:ValidationFailed');
            testCase.verifyEqual(node.get(), int64(2));
        end

        function declaredTypeRemainsAfterAssigningEmpty(testCase)
            node = ana.config.node.leaf(5, Scheme=struct('type','numeric'));
            node.set([]);
            testCase.verifyEmpty(node.get());
            testCase.verifyError(@() node.set("wrong"), 'ANA:Config:ValidationFailed');
            node.set(8);
            testCase.verifyEqual(node.get(), 8);
        end

        function constructorRejectsValueOutsideDeclaredType(testCase)
            testCase.verifyError(@() ana.config.node.leaf("text", ...
                Scheme=struct('type','numeric')), 'ANA:Config:ValidationFailed');
        end

        function resetKeepsTypeWithoutScheme(testCase)
            node = ana.config.node.leaf(5, Type="numeric");
            node.reset();
            testCase.verifyEqual(node.get(), []);
            testCase.verifyError(@() node.set("text"), 'ANA:Config:ValidationFailed');
        end

        function schemeTakesPrecedenceOverConstructorType(testCase)
            node = ana.config.node.leaf("text", Type="numeric", ...
                Scheme=struct('type','string'));
            testCase.verifyEqual(node.get(), "text");
            testCase.verifyError(@() node.set(5), 'ANA:Config:ValidationFailed');
        end

        function rejectsArrayOfTextValues(testCase)
            node = ana.config.node.leaf("text");
            testCase.verifyError(@() node.set(["one", "two"]), ...
                'ANA:Config:ValidationFailed');
            testCase.verifyEqual(node.get(), "text");
        end

        function leafAcceptsCharacterVector(testCase)
            node = ana.config.node.leaf('hello');
            testCase.verifyEqual(node.get(), 'hello');
        end
        
        function numericBoundsIncludeEndpoints(testCase)
            sch = testleaf.numberScheme(0, 10);
            node = ana.config.node.leaf(0, Scheme=sch);
            node.set(10);
            testCase.verifyEqual(node.get(), 10);
        end

        function numericBoundsRejectBelowMinimum(testCase)
            sch = testleaf.numberScheme(0, 10);
            node = ana.config.node.leaf(5, Scheme=sch);
            testCase.verifyError(@() node.set(-1), 'ANA:Config:ValidationFailed');
            testCase.verifyEqual(node.get(), 5);
        end

        function numericBoundsRejectAboveMaximum(testCase)
            sch = testleaf.numberScheme(0, 10);
            node = ana.config.node.leaf(5, Scheme=sch);
            testCase.verifyError(@() node.set(11), 'ANA:Config:ValidationFailed');
            testCase.verifyEqual(node.get(), 5);
        end

        function numericBoundsCheckEveryArrayElement(testCase)
            % REGRESSION: a single out-of-range element must be rejected.
            sch = testleaf.numberScheme(0, 10);
            node = ana.config.node.leaf([2 4], Scheme=sch);
            testCase.verifyError(@() node.set([3 11]), 'ANA:Config:ValidationFailed');
            testCase.verifyEqual(node.get(), [2 4]);
        end

        function scalarShapeAppliesToNumericLikeTypes(testCase)
            for entry = {"numeric",3,[3 4]; ...
                         "integral",int32(3),int32([3 4]); ...
                         "logical",true,[true false]}'
                sch = struct('type',entry{1}, ...
                    'meta',struct('rules',struct('shape','scalar')));
                node = ana.config.node.leaf(entry{2}, Scheme=sch);
                testCase.verifyTrue(node.validate(entry{2}));
                testCase.verifyFalse(node.validate(entry{3}));
            end
        end

        function vectorShapeIgnoresOrientation(testCase)
            sch = struct('type','numeric', ...
                'meta',struct('rules',struct('shape',3)));
            node = ana.config.node.leaf([1 2 3], Scheme=sch);
            testCase.verifyTrue(node.validate([1;2;3]));
            testCase.verifyFalse(node.validate([1 2]));
            testCase.verifyFalse(node.validate(ones(3,3)));
        end

        function matrixShapeChecksBothExtents(testCase)
            sch = struct('type','numeric', ...
                'meta',struct('rules',struct('shape',[2 3])));
            node = ana.config.node.leaf(ones(2,3), Scheme=sch);
            testCase.verifyFalse(node.validate(ones(3,2)));
            testCase.verifyFalse(node.validate(ones(2,3,2)));
            testCase.verifyTrue(node.validate(zeros(2,3)));
        end

        function wildcardShapeExtents(testCase)
            rules = ana.file.yaml.parse("shape: [3]");
            testCase.verifyTrue(ana.config.node.validate([1;2;3],"numeric",rules));
            testCase.verifyFalse(ana.config.node.validate([1 2],"numeric",rules));
            rules = ana.file.yaml.parse("shape: [2, null]");
            testCase.verifyTrue(ana.config.node.validate(ones(2,4),"numeric",rules));
            testCase.verifyTrue(ana.config.node.validate(ones(2,1),"numeric",rules));
            testCase.verifyFalse(ana.config.node.validate(ones(3,4),"numeric",rules));
            rules = ana.file.yaml.parse("shape: [null]");
            testCase.verifyTrue(ana.config.node.validate([1 2 3],"numeric",rules));
            testCase.verifyFalse(ana.config.node.validate(eye(2),"numeric",rules));
        end

        function malformedShapeRules(testCase)
            for shape = {"unknown", [], -1, 1.5, Inf, [1 2 3], {2,"?"}}
                rules = struct();
                rules.shape = shape{1};
                [valid,reason] = ana.config.node.validate(1,"numeric",rules);
                testCase.verifyFalse(valid);
                testCase.verifyNotEmpty(reason);
            end
        end

        function quantityShapeAndUnitAreIndependent(testCase)
            sch = struct('type','quantity', ...
                'meta',struct('rules',struct('shape',[2 2],'unit','m')));
            node = ana.config.node.leaf(ana.units.quantity(ones(2,2),"mm"), Scheme=sch);
            testCase.verifyTrue(node.validate(ana.units.quantity(ones(2,2),"cm")));
            testCase.verifyFalse(node.validate(ana.units.quantity(ones(2,1),"m")));
            testCase.verifyFalse(node.validate(ana.units.quantity(ones(2,2),"s")));
            stored = node.get();
            testCase.verifyTrue(stored.Unit == ana.units.unit("mm"));
        end

        function emptyQuantityHasShape(testCase)
            value = ana.units.quantity([],"m");
            testCase.verifyTrue(ana.config.node.validate(value,"quantity",struct('shape',0)));
            testCase.verifyFalse(ana.config.node.validate(value,"quantity",struct('shape','scalar')));
        end

        function requiredShapeAllowsUnsetLeaf(testCase)
            sch = struct('type','quantity', ...
                'meta',struct('rules',struct('shape','scalar','unit','m','required',true)));
            node = ana.config.node.leaf([], Scheme=sch);
            testCase.verifyTrue(node.validate([]));
            testCase.verifyFalse(node.iscomplete());
            node.set("1 mm");
            testCase.verifyTrue(node.iscomplete());
            node.set([]);
            testCase.verifyFalse(node.iscomplete());
        end

        function categorySchemeAcceptsListedValues(testCase)
            sch = testleaf.categoryScheme();
            node = ana.config.node.leaf("local", Scheme=sch);
            node.set("network");
            testCase.verifyEqual(node.get(), "network");
        end

        function categorySchemeRejectsUnlistedValue(testCase)
            sch = testleaf.categoryScheme();
            node = ana.config.node.leaf("local", Scheme=sch);
            testCase.verifyError(@() node.set("unknown"), 'ANA:Config:ValidationFailed');
            testCase.verifyEqual(node.get(), "local");
        end

        function untypedLeafPreservesUrn(testCase)
            % Infer the type from the object while leaving plain text alone.
            value = ana.type.urn("urn:ana:camera:calibration");
            testCase.verifyEqual(ana.config.typeid(value), "urn");
            node = ana.config.node.leaf(value);
            testCase.verifyEqual(node.get(), value);
            node.set(string(value));
            testCase.verifyEqual(node.get(), string(value));
        end

        function urnSchemeNormalizesText(testCase)
            % Validation returns the normalized URN without assigning it.
            node = ana.config.node.leaf([], Scheme=struct('type','urn'));
            [valid,reason,value] = node.validate('URN:ANA:Camera:Calibration');
            testCase.verifyTrue(valid);
            testCase.verifyEmpty(reason);
            testCase.verifyEqual(value, ana.type.urn("urn:ana:Camera:Calibration"));
            testCase.verifyEmpty(node.get());
            node.set(value);
            testCase.verifyEqual(node.get(), value);
        end

        function urnLeafRejectsInvalidValues(testCase)
            % Reject malformed names and arrays without replacing the value.
            value = ana.type.urn("urn:example:item");
            node = ana.config.node.leaf(value, Type="urn");
            testCase.verifyFalse(node.validate(repmat(value,1,2)));
            testCase.verifyError(@() node.set("urn:example:"), ...
                'ANA:Config:ValidationFailed');
            testCase.verifyEqual(node.get(), value);
        end

        %% YAML serialization
        function yamlPreservesAmbiguousTextInMapping(testCase)
            % Keep YAML indicators and implicit scalar types as literal text.
            mapping = ana.config.node.dict();
            for value = ["", "null", "true", "42", "- item", "key: value", ...
                    "text # comment", "[1, 2]", "  padded  "]
                mapping.set('label', value);
                testCase.verifyEqual(ana.file.yaml.parse(mapping.dump()), ...
                    struct('label', value));
            end
        end

        function yamlPreservesMultilineTextInNestedMapping(testCase)
            % A blank line and YAML indicators belong to the scalar.
            value = join(["first"; ""; "- item"; "key: value"; "# last"], newline);
            inner = ana.config.node.dict();
            inner.set('body', value, 'count', 2);
            outer = ana.config.node.dict();
            outer.set('record', inner, 'done', true);
            testCase.verifyEqual(ana.file.yaml.parse(outer.dump()), outer.get());
        end

        function yamlPreservesRelativeIndentation(testCase)
            % Only the YAML block indentation may be removed on loading.
            value = "first" + newline + "  indented" + newline + "last";
            node = ana.config.node.leaf(value);
            testCase.verifyEqual(ana.file.yaml.parse(node.dump()), value);
        end

        function yamlPreservesTrailingLineBreaks(testCase)
            % Exercise strip, clip and keep chomping before another item.
            body = "first" + newline + "second";
            items = ana.config.node.list();
            items.set({body, body + newline, body + newline + newline, "last"});
            actual = ana.file.yaml.parse(items.dump(), ConvertToArray=false);
            testCase.verifyEqual(actual, ...
                {body; body + newline; body + newline + newline; "last"});
        end

        function yamlPreservesMatrixInMapping(testCase)
            % The next key must be outside the matrix's block sequence.
            matrix = [1 2 3; -4 5 6];
            mapping = ana.config.node.dict();
            mapping.set('samples', ana.config.node.leaf(matrix), 'count', 2);
            testCase.verifyEqual(ana.file.yaml.parse(mapping.dump()), ...
                struct('samples', matrix, 'count', 2));
        end

        function yamlKeepsArrayLeavesAsSeparateListItems(testCase)
            % Each vector must form its own sequence within the outer list.
            items = ana.config.node.list();
            items.set({[1 2 3], [4 5 6]});
            actual = ana.file.yaml.parse(items.dump(), ConvertToArray=false);
            testCase.verifyEqual(actual, {{1; 2; 3}; {4; 5; 6}});
        end

        function urnYamlRoundTrip(testCase)
            % The scheme restores the object from its serialized text.
            sch = struct('type','urn');
            node = ana.config.node.leaf("URN:ANA:Camera?=x=1#part", Scheme=sch);
            text = ana.file.yaml.parse(node.dump());
            testCase.verifyEqual(string(text), "urn:ana:Camera?=x=1#part");
            restored = ana.config.node.leaf(text, Scheme=sch);
            testCase.verifyEqual(restored.get(), node.get());
        end

        function pathSchemeAcceptsText(testCase)
            sch = struct('type', 'path');
            node = ana.config.node.leaf("alpha/beta", Scheme=sch);
            node.set("gamma/delta");
            [valid, ~, value] = node.validate("epsilon/zeta");
            testCase.verifyTrue(valid);
            testCase.verifyClass(value, 'ana.fs.path');
            testCase.verifyEqual(string(value), string(ana.fs.path("epsilon/zeta")));
            testCase.verifyClass(node.get(), 'ana.fs.path');
            testCase.verifyEqual(string(node.get()), string(ana.fs.path("gamma/delta")));
        end

        function leafPreservesPathWithMultipleComponents(testCase)
            path = ana.fs.path("alpha/beta");
            node = ana.config.node.leaf(path, Scheme=struct('type','path'));
            testCase.verifyClass(node.get(), 'ana.fs.path');
            testCase.verifyEqual(string(node.get()), string(path));
        end

        function clearUnsetsValueAndResetRestoresLiteralDefault(testCase)
            sch = struct('type','numeric', ...
                'meta',struct('default',7));
            node = ana.config.node.leaf(2, Scheme=sch);
            node.set(4);
            node.clear();
            testCase.verifyEqual(node.get(), []);
            node.reset();
            testCase.verifyEqual(node.get(), 7);
        end

        function resetRestoresEvaluatedDefault(testCase)
            sch = struct('type','numeric', ...
                'meta',struct('default',struct('matlab','2 + 3')));
            node = ana.config.node.leaf(1, Scheme=sch);
            node.reset();
            testCase.verifyEqual(node.get(), 5);
        end

        function schemeOnlyConstructorUsesDefault(testCase)
            sch = struct('type','numeric', ...
                'meta',struct('default',7));
            node = ana.config.node.leaf(Scheme=sch);
            testCase.verifyEqual(node.get(), 7);
        end

        function assigningAnotherLeafStoresItsValue(testCase)
            target = ana.config.node.leaf(1);
            source = ana.config.node.leaf(23);
            [valid, ~, value] = target.validate(source);
            testCase.verifyTrue(valid);
            testCase.verifyEqual(value, 23);
            testCase.verifyEqual(target.get(), 1);

            target.set(source);
            testCase.verifyEqual(target.get(), 23);
        end

        function requiredLeafDistinguishesUnsetValueFromEmptyText(testCase)
            sch = struct('type','string', 'meta',struct('rules',struct('required',true)));
            node = ana.config.node.leaf("", Scheme=sch);
            testCase.verifyTrue(node.iscomplete());
            testCase.verifyTrue(node.validate([]));
            node.clear();
            testCase.verifyFalse(node.iscomplete());
        end

        function optionalLeafIsCompleteWhenUnset(testCase)
            node = ana.config.node.leaf(Scheme=struct('type','numeric'));
            [complete, missing] = node.iscomplete();
            testCase.verifyTrue(complete);
            testCase.verifyEmpty(missing);
        end
    end

    methods (Static, Access=private)
        function sch = numberScheme(minimum, maximum)
            %NUMBERSCHEME Build a numeric scheme with inclusive limits.
            sch = struct('type','numeric', ...
                'meta',struct('rules', ...
                    struct('limits', ...
                        struct('min',minimum,...
                        'max',maximum))));
        end

        function sch = categoryScheme()
            %CATEGORYSCHEME Build a scheme with a fixed set of categories.
            cats = struct('value', {'local','network','remote'});
            sch = struct('type','category', ...
                'meta',struct('rules',cats));
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
