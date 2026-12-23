classdef testbranch < matlab.unittest.TestCase
    %TESTBRANCH Verify navigation, scheme lookup, and child ownership.

    methods (Test)
        function defaultConstructorCreatesIndependentRoot(testCase)
            %DEFAULTCONSTRUCTORCREATESINDEPENDENTROOT Check an empty navigation index.
            root = ana.config.branch();
            index = root.index();

            testCase.verifyInstanceOf(root, 'ana.config.hierarchy');
            testCase.verifyClass(index, 'ana.fs.path');
            testCase.verifyTrue(isempty(index));
            testCase.verifyEqual(root.key(), "");
            testCase.verifyTrue(root.isroot());
            testCase.verifyEmpty(root.parent());
            testCase.verifyFalse(root.hasscheme());
        end

        function constructsAbsoluteRootWithoutSessionLookup(testCase)
            %CONSTRUCTSABSOLUTEROOTWITHOUTSESSIONLOOKUP Check the absolute root index.
            root = ana.config.branch("/", Hierarchy=false);

            testCase.verifyEqual(string(root.index()), "/");
            testCase.verifyEqual(root.key(), "/");
            testCase.verifyTrue(root.isroot());
            testCase.verifyFalse(root.hasscheme());
        end

        function parentOptionSetsReferenceBeforeInsertion(testCase)
            %PARENTOPTIONSETSREFERENCEBEFOREINSERTION Check the two association steps.
            root = ana.config.branch("project/settings");
            child = ana.config.branch("project/settings/storage", Parent=root);

            testCase.verifyEqual(string(root.index()), "project/settings");
            testCase.verifyEqual(root.key(), "settings");
            testCase.verifyFalse(root.hasscheme());
            testCase.verifyEqual(string(child.index()), "project/settings/storage");
            testCase.verifyEqual(child.key(), "storage");
            testCase.verifyFalse(child.isroot());
            testCase.verifyTrue(child.parent() == root);
            testCase.verifyFalse(isfield(root, 'storage'));

            root.storage = child;
            testCase.verifyTrue(root.storage == child);
            testCase.verifyEqual(fieldnames(root), {'storage'});
        end

        function constructsFromBranchScheme(testCase)
            %CONSTRUCTSFROMBRANCHSCHEME Use the scheme index when no index is supplied.
            doc = struct('index', "/testbranch/locations", 'key', "locations", ...
                'meta', struct('label', "Locations"));
            sch = ana.config.scheme(doc);
            branch = ana.config.branch(Scheme=sch, Hierarchy=false);
            testCase.verifyError(@() ana.config.branch("project/storage", Scheme=doc), ...
                'ANA:Config:InvalidIndex');
            doc.index = "project/storage";
            explicit = ana.config.branch("project/storage", Scheme=doc);

            testCase.verifyTrue(branch.hasscheme());
            testCase.verifyEqual(string(branch.index()), "/testbranch/locations");
            testCase.verifyEqual(branch.key(), "locations");
            testCase.verifyTrue(explicit.hasscheme());
            testCase.verifyEqual(string(explicit.index()), "project/storage");
        end

        function dotAssignmentMaintainsParentLinks(testCase)
            %DOTASSIGNMENTMAINTAINSPARENTLINKS Check nested attachment and replacement.
            root = ana.config.branch("project");
            original = ana.config.branch("project/settings");
            storage = ana.config.branch("project/settings/storage");
            root.settings = original;
            root.settings.storage = storage;
            testCase.verifyTrue(root.settings == original);
            testCase.verifyTrue(original.storage == storage);
            testCase.verifyTrue(storage.parent() == original);

            replacement = ana.config.branch("project/settings");
            root.settings = replacement;
            testCase.verifyEmpty(original.parent());
            testCase.verifyEqual(string(original.index()), "project/settings");
            testCase.verifyTrue(original.storage == storage);
            testCase.verifyTrue(storage.parent() == original);
            testCase.verifyTrue(root.settings == replacement);
            testCase.verifyTrue(replacement.parent() == root);
        end

        function rejectsInvalidChildren(testCase)
            %REJECTSINVALIDCHILDREN Require hierarchy objects with matching indices.
            root = ana.config.branch("project");
            child = ana.config.branch("settings");
            testCase.verifyError(@() assign(root, 'node', ana.config.node.leaf(1)), ...
                'ANA:Config:InvalidChild');
            testCase.verifyError(@() assign(root, 'settings', child), ...
                'ANA:Config:InvalidIndex');
            testCase.verifyEmpty(child.parent());
            testCase.verifyEmpty(fieldnames(root));
        end

        function clearDetachesChildrenWithoutClearingTheirContents(testCase)
            %CLEARDETACHESCHILDRENWITHOUTCLEARINGTHEIRCONTENTS Check selective and full removal.
            root = ana.config.branch("project");
            child = ana.config.branch("project/settings");
            storage = ana.config.branch("project/settings/storage");
            sibling = ana.config.branch("project/other");
            root.settings = child;
            root.other = sibling;
            child.storage = storage;

            root.clear('settings');
            testCase.verifyFalse(isfield(root, 'settings'));
            testCase.verifyEmpty(child.parent());
            testCase.verifyTrue(child.storage == storage);
            testCase.verifyTrue(storage.parent() == child);
            testCase.verifyTrue(root.other == sibling);
            testCase.verifyTrue(sibling.parent() == root);

            root.clear();
            testCase.verifyEmpty(fieldnames(root));
            testCase.verifyEmpty(sibling.parent());
        end

        function rejectsChildAlreadyAssociatedWithAnotherParent(testCase)
            %REJECTSCHILDALREADYASSOCIATEDWITHANOTHERPARENT Preserve the original owner.
            root = ana.config.branch("project");
            other = ana.config.branch("project");
            child = ana.config.branch("project/settings");
            root.settings = child;

            testCase.verifyError(@() assign(other, 'settings', child), ...
                'ANA:Config:AlreadyAssociated');
            testCase.verifyTrue(root.settings == child);
            testCase.verifyTrue(child.parent() == root);
            testCase.verifyEmpty(fieldnames(other));
        end

        function rejectsFilesystemLocationsAsNavigationIndices(testCase)
            %REJECTSFILESYSTEMLOCATIONSASNAVIGATIONINDICES Reject filesystem-only paths.
            doc = struct('meta', struct('label', "Settings"));
            for index = ["{project}/settings", "C:/settings", "//server/share", "ssh:/host/settings"]
                testCase.verifyError(@() ana.config.branch(index, Scheme=doc, Hierarchy=false), ...
                    'ANA:Config:InvalidIndex');
            end
        end

        function missingChildReportsDotLookupError(testCase)
            %MISSINGCHILDREPORTSDOTLOOKUPERROR Check lookup in an independent branch.
            root = ana.config.branch("project");
            testCase.verifyFalse(isfield(root, 'missing'));
            testCase.verifyError(@() root.missing, 'ANA:Dot:NoSuchField');
        end

        function registeredChildIsCreatedOnAccessAndReused(testCase)
            %REGISTEREDCHILDISCREATEDONACCESSANDREUSED Exercise lazy lookup without the session.
            registry = ana.config.scheme.private();
            originalIndex = registry.schemes;
            originalTree = registry.tree;
            testCase.addTeardown(@() restoreRegistry(registry, originalIndex, originalTree));
            entries = ana.type.dict();
            doc = struct('index', "/testbranch", 'meta', struct('label', "Test branch"));
            entries.("/testbranch/definition") = doc;
            registry.schemes = entries;
            registry.tree = struct('key', "testbranch", 'identity', "/testbranch/definition", 'meta', doc.meta, ...
                'config', [], 'branches', []);

            [tf,identity] = ana.config.scheme.has("/testbranch");
            testCase.verifyTrue(tf);
            testCase.verifyEqual(identity,"/testbranch/definition");
            testCase.verifyFalse(ana.config.scheme.has("/testbranch/definition"));
            sch = ana.config.scheme.load(identity);
            testCase.verifyEqual(sch.Identity,identity);
            root = ana.config.branch("/", Hierarchy=false);
            testCase.verifyEqual(fieldnames(root), {'testbranch'});
            testCase.verifyTrue(isfield(root, 'testbranch'));

            child = root.testbranch;
            testCase.verifyClass(child, 'ana.config.branch');
            testCase.verifyEqual(string(child.index()), "/testbranch");
            testCase.verifyTrue(child.hasscheme());
            testCase.verifyTrue(child.parent() == root);
            testCase.verifyTrue(root.testbranch == child);

            root.clear('testbranch');
            testCase.verifyEmpty(child.parent());
            testCase.verifyEqual(fieldnames(root), {'testbranch'});
            reopened = root.testbranch;
            testCase.verifyFalse(reopened == child);
            testCase.verifyTrue(reopened.parent() == root);
        end
    end
end

function assign(parent, name, child)
    %ASSIGN Exercise dynamic dot assignment of a branch child.
    parent.(name) = child;
end

function restoreRegistry(registry, index, tree)
    %RESTOREREGISTRY Restore the scheme lookup and navigation tree after a test.
    registry.schemes = index;
    registry.tree = tree;
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
