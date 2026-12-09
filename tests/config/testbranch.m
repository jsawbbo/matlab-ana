classdef testbranch < matlab.unittest.TestCase
    %TESTBRANCH Verify navigation, child ownership, and serialization.

    methods (Test)
        % function constructsFromIndex(testCase)
        %     root = ana.config.branch('/project/settings');
        %     child = ana.config.branch('storage', Parent=root);
        % 
        %     testCase.verifyInstanceOf(root, 'ana.config.node.base');
        %     testCase.verifyEmpty(root.parent());
        %     testCase.verifyTrue(child.parent() == root);
        %     testCase.verifyEqual(root.Index, "settings");
        %     testCase.verifyEqual(index(root), ["project", "settings"]);
        %     testCase.verifyEqual(index(child), ["project", "settings", "storage"]);
        %     testCase.verifyTrue(root.storage == child);
        % end
        % 
        % function constructsFromBranchScheme(testCase)
        %     root = ana.config.branch('/project');
        %     doc = struct('index', '/schemes/storage', 'key', '/project/locations');
        %     sch = ana.config.scheme(doc);
        %     child = ana.config.branch(Scheme=sch, Parent=root);
        % 
        %     testCase.verifyEqual(sch.kind(), 'branch');
        %     testCase.verifyTrue(child.hasscheme());
        %     testCase.verifyTrue(root.locations == child);
        %     testCase.verifyEqual(index(child), ["project", "locations"]);
        %     testCase.verifyEqual(index(ana.config.branch(doc)), ["project", "locations"]);
        % end
        % 
        % function dotAssignmentMaintainsParentLinks(testCase)
        %     root = ana.config.branch("project");
        %     original = ana.config.branch();
        %     root.settings = original;
        %     root.settings.storage = ana.config.branch();
        %     storage = original.storage;
        %     testCase.verifyTrue(storage.parent() == original);
        %     testCase.verifyEqual(index(root.settings.storage), ["project", "settings", "storage"]);
        % 
        %     replacement = ana.config.branch();
        %     root.settings = replacement;
        %     testCase.verifyEmpty(original.parent());
        %     testCase.verifyEqual(index(original), "settings");
        %     testCase.verifyTrue(root.settings == replacement);
        %     testCase.verifyTrue(replacement.parent() == root);
        % end
        % 
        % function clearDetachesSelectedChildOnly(testCase)
        %     root = ana.config.branch("project");
        %     child = ana.config.branch("settings", Parent=root);
        %     sibling = ana.config.branch("storage", Parent=root);
        % 
        %     root.clear('settings');
        %     testCase.verifyFalse(isfield(root, 'settings'));
        %     testCase.verifyEmpty(child.parent());
        %     testCase.verifyEqual(index(child), "settings");
        %     testCase.verifyTrue(root.storage == sibling);
        %     testCase.verifyTrue(sibling.parent() == root);
        % 
        %     root.reset();
        %     testCase.verifyEmpty(fieldnames(root));
        %     testCase.verifyEmpty(sibling.parent());
        % end
        % 
        % function rejectsInvalidChildren(testCase)
        %     root = ana.config.branch('project');
        %     child = ana.config.branch('settings', Parent=root);
        %     other = ana.config.branch('other');
        % 
        %     testCase.verifyError(@() assign(root, 'node', ana.config.node.leaf(1)), ...
        %         'ANA:Config:InvalidChildBranch');
        %     testCase.verifyError(@() assign(other, 'settings', child), ...
        %         'ANA:Config:InvalidBranchParent');
        %     testCase.verifyError(@() assign(child, 'project', root), ...
        %         'ANA:Config:BranchCycle');
        %     testCase.verifyError(@() ana.config.branch('/other/extra', Parent=root), ...
        %         'ANA:Config:InvalidBranchIndex');
        %     testCase.verifyError(@() ana.config.branch(Scheme=struct('type', 'dict')), ...
        %         'ANA:Config:InvalidBranchScheme');
        %     testCase.verifyEqual(fieldnames(root), {'settings'});
        %     testCase.verifyEmpty(fieldnames(child));
        %     testCase.verifyEmpty(fieldnames(other));
        % end
        % 
        % function savesHierarchyAsYamlMapping(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     filename = fullfile(folder.Folder, 'branches.yml');
        %     root = ana.config.branch();
        %     root.project = ana.config.branch();
        %     root.project.settings = ana.config.branch();
        % 
        %     ana.file.yaml.save(filename, root);
        % 
        %     result = ana.file.yaml.load(filename);
        %     testCase.verifyEqual(result, struct('project', struct('settings', struct())));
        % end
        % 
        % function exposesNodeValuesAndYaml(testCase)
        %     branch = ana.config.branch();
        %     branch.project = ana.config.branch();
        %     expected = struct('project', struct());
        % 
        %     testCase.verifyEqual(branch.get(), expected);
        %     testCase.verifyEqual(ana.file.yaml.parse(branch.dump()), expected);
        %     [complete, missing] = branch.iscomplete();
        %     testCase.verifyTrue(complete);
        %     testCase.verifyEmpty(missing);
        %     baseClass = meta.class.fromName('ana.config.node.base');
        %     testCase.verifyTrue(baseClass.Abstract);
        % end
        % 
        % function preservesYamlSensitiveKeys(testCase)
        %     branch = ana.config.branch();
        %     name = "feature: flags";
        %     branch.project = ana.config.branch();
        %     branch.project.(name) = ana.config.branch();
        % 
        %     data = ana.file.yaml.parse(branch.dump());
        %     project = data.project;
        %     testCase.verifyEqual(project.(name), struct());
        % end
    end
end

function assign(parent, name, child)
    %ASSIGN Exercise dynamic dot assignment of a branch child.
    parent.(name) = child;
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
