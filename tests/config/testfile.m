classdef testfile < matlab.unittest.TestCase
    %TESTFILE Verify dictionary contents, navigation, and file persistence.

    methods (Test)
        % function exposesDictionaryNodesThroughParent(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     filename = fullfile(folder.Folder, 'settings.yml');
        %     parent = ana.config.branch('project');
        %     cfg = ana.config.file(filename, Scheme=testfile.scheme(), Parent=parent);
        % 
        %     testCase.verifyInstanceOf(cfg, 'ana.config.node.base');
        %     testCase.verifyTrue(parent.settings == cfg);
        %     testCase.verifyTrue(cfg.parent() == parent);
        %     testCase.verifyEqual(index(cfg), ["project", "settings"]);
        %     testCase.verifyEqual(fieldnames(cfg), {'inner'});
        %     testCase.verifyTrue(isfield(cfg, 'inner'));
        %     inner = cfg.inner;
        %     count = inner.count;
        %     testCase.verifyTrue(count.parent() == inner);
        %     testCase.verifyEqual(count.get(), 3);
        % 
        %     parent.settings.inner.count = 8;
        %     testCase.verifyTrue(cfg.inner.count == count);
        %     testCase.verifyEqual(count.get(), 8);
        %     testCase.verifyEqual(cfg.get(), struct('inner', struct('count', 8)));
        %     cfg.set('inner', struct('count', 5));
        %     testCase.verifyTrue(cfg.inner == inner);
        %     testCase.verifyEqual(+cfg, struct('inner', struct('count', 5)));
        %     cfg.set([]);
        %     testCase.verifyEqual(cfg.get(), struct('inner', struct('count', 5)));
        % end
        % 
        % function clearAndResetFollowTheRootDictionaryContract(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     filename = fullfile(folder.Folder, 'settings.yml');
        %     cfg = ana.config.file(filename, Scheme=testfile.scheme());
        %     cfg.inner.count = 8;
        %     cfg.clear();
        %     testCase.verifyEqual(cfg.get(), struct());
        %     cfg.reset();
        %     testCase.verifyEqual(cfg.get(), struct('inner', struct('count', 3)));
        % end
        % 
        % function completenessReportsRequiredFileContentsThroughBranch(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     filename = fullfile(folder.Folder, 'settings.yml');
        %     scheme = testfile.scheme();
        %     scheme.content{1}.content{1}.meta.rules.required = true;
        %     parent = ana.config.branch('project');
        %     cfg = ana.config.file(filename, Scheme=scheme, Parent=parent);
        %     testCase.verifyTrue(parent.iscomplete());
        % 
        %     count = cfg.inner.count;
        %     count.clear();
        %     [complete, missing] = cfg.iscomplete();
        %     testCase.verifyFalse(complete);
        %     testCase.verifyEqual(string(missing), "inner.count");
        %     [complete, missing] = parent.iscomplete();
        %     testCase.verifyFalse(complete);
        %     testCase.verifyEqual(string(missing), "settings.inner.count");
        % end
        % 
        % function savesAndReloadsSchemeDictionary(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     filename = fullfile(folder.Folder, 'settings.yml');
        %     scheme = testfile.scheme();
        %     scheme.config.file = filename;
        %     cfg = ana.config.file(Scheme=scheme);
        %     cfg.set(struct('inner', struct('count', 17)));
        %     cfg.save();
        %     expected = cfg.get();
        %     delete(cfg);
        % 
        %     reloaded = ana.config.file(filename, Scheme=scheme);
        %     testCase.verifyEqual(reloaded.get(), expected);
        %     testCase.verifyFalse(isfield(reloaded, 'version'));
        %     data = ana.file.yaml.load(filename);
        %     testCase.verifyEqual(data.version, "1.0");
        %     testCase.verifyEqual(data.settings, expected);
        %     testCase.verifyFalse(isfield(data, 'inner'));
        % end
        % 
        % function savesEmptyNamedDictionaryAsMapping(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     filename = fullfile(folder.Folder, 'settings.yml');
        %     cfg = ana.config.file(filename, Scheme=testfile.scheme());
        %     cfg.clear();
        %     cfg.save();
        % 
        %     data = ana.file.yaml.load(filename);
        %     testCase.verifyEqual(data.settings, struct());
        %     delete(cfg);
        %     reloaded = ana.config.file(filename, Scheme=testfile.scheme());
        %     testCase.verifyEqual(reloaded.get(), struct());
        % end
        % 
        % function savesYamlKeywordAsStringKey(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     filename = fullfile(folder.Folder, 'settings.yml');
        %     scheme = testfile.scheme();
        %     scheme.key = '/project/on';
        %     cfg = ana.config.file(filename, Scheme=scheme);
        %     cfg.save();
        %     data = ana.file.yaml.load(filename);
        %     testCase.verifyEqual(data.on, cfg.get());
        % end
        % 
        % function supportsAnUnschemedMapping(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     filename = ana.fs.path(fullfile(folder.Folder, 'settings.yml'));
        %     cfg = ana.config.file(filename);
        %     cfg.enabled = true;
        %     cfg.save();
        %     delete(cfg);
        % 
        %     reloaded = ana.config.file(filename);
        %     testCase.verifyEqual(reloaded.get(), struct('enabled', true));
        %     reloaded.clear('enabled');
        %     reloaded.save();
        %     delete(reloaded);
        %     current = ana.config.file(filename);
        %     testCase.verifyEmpty(fieldnames(current));
        % end
        % 
        % function reusesAnOpenFileAndItsUnsavedValues(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     filename = fullfile(folder.Folder, 'settings.yml');
        %     scheme = testfile.scheme();
        %     scheme.config.file = filename;
        %     cfg = ana.config.file(Scheme=scheme);
        %     cfg.inner.count = 42;
        % 
        %     otherSpelling = string(folder.Folder) + "/./settings.yml";
        %     reopened = ana.config.file(otherSpelling);
        %     testCase.verifyTrue(reopened == cfg);
        %     clear cfg reopened
        % 
        %     reopened = ana.config.file(filename, Scheme=scheme);
        %     testCase.verifyEqual(reopened.inner.count.get(), 42);
        %     testCase.verifyFalse(isfile(filename));
        % end
        % 
        % function keepsDifferentFilesAndFilenameLessConfigsIndependent(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     first = ana.config.file(fullfile(folder.Folder, 'first.yml'), Scheme=testfile.scheme());
        %     second = ana.config.file(fullfile(folder.Folder, 'second.yml'), Scheme=testfile.scheme());
        %     testCase.verifyFalse(first == second);
        % 
        %     first = ana.config.file();
        %     second = ana.config.file();
        %     testCase.verifyFalse(first == second);
        % end
        % 
        % function rejectsConflictingSchemeForOpenFile(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     filename = fullfile(folder.Folder, 'settings.yml');
        %     scheme = testfile.scheme();
        %     cfg = ana.config.file(filename, Scheme=scheme);
        %     scheme.version = "2.0";
        %     testCase.verifyError(@() ana.config.file(filename, Scheme=scheme), ...
        %         'ANA:Config:ConflictingFileScheme');
        %     testCase.verifyTrue(ana.config.file(filename) == cfg);
        % end
        % 
        % function attachesCachedFileToOneParent(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     filename = fullfile(folder.Folder, 'settings.yml');
        %     cfg = ana.config.file(filename, Scheme=testfile.scheme());
        %     parent = ana.config.branch('project');
        %     attached = ana.config.file(filename, Parent=parent);
        %     testCase.verifyTrue(attached == cfg);
        %     testCase.verifyTrue(parent.settings == cfg);
        % 
        %     otherParent = ana.config.branch('project');
        %     testCase.verifyError(@() ana.config.file(filename, Parent=otherParent), ...
        %         'ANA:Config:InvalidBranchParent');
        %     testCase.verifyEmpty(fieldnames(otherParent));
        % end
        % 
        % function exposesBundledStorageTableAndPreservesItsScheme(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     filename = fullfile(folder.Folder, 'storage.yml');
        %     writelines(["searchpath:"; "- location: data"; "  category: local"], filename);
        %     cfg = ana.config.file(filename, Scheme="/ana/storage");
        % 
        %     searchpath = cfg.searchpath;
        %     testCase.verifyClass(searchpath, 'ana.config.node.table');
        %     values = cfg.get();
        %     testCase.verifyEqual(values.searchpath, {struct('location', "data", 'category', "local")});
        % 
        %     cfg.clear('searchpath');
        %     testCase.verifyFalse(isfield(cfg, 'searchpath'));
        %     rows = {struct('location', "updated", 'category', "external")};
        %     cfg.set('searchpath', rows);
        %     testCase.verifyClass(cfg.searchpath, 'ana.config.node.table');
        %     values = cfg.get();
        %     testCase.verifyEqual(values.searchpath, rows);
        % 
        %     searchpath = cfg.searchpath;
        %     testCase.verifyError(@() searchpath.set(1, {'category', "unknown"}), ...
        %         'ANA:Config:ValidationFailed');
        %     testCase.verifyEqual(searchpath.get(), rows);
        % 
        %     cfg.reset();
        %     testCase.verifyClass(cfg.searchpath, 'ana.config.node.table');
        %     testCase.verifyTrue(isempty(cfg.searchpath));
        % end
        % 
        % function getPreservesEmptyValuesWithArbitraryKeys(testCase)
        %     cfg = ana.config.file();
        %     cfg.set('empty key', []);
        %     values = cfg.get();
        %     testCase.verifyClass(values, 'ana.type.dict');
        %     testCase.verifyTrue(isfield(values, 'empty key'));
        %     testCase.verifyEmpty(values.('empty key'));
        % end
        % 
        % function rejectsNonDictionaryScheme(testCase)
        %     scheme = testfile.scheme();
        %     scheme.type = 'table';
        %     testCase.verifyError(@() ana.config.file(Scheme=scheme), 'ANA:Scheme:InvalidConfigType');
        % end
        % 
        % function failedLoadLeavesParentUnchanged(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     filename = fullfile(folder.Folder, 'settings.yml');
        %     writelines("- 1", filename);
        %     parent = ana.config.branch('project');
        %     testCase.verifyError(@() ana.config.file(filename, Scheme=testfile.scheme(), Parent=parent), ...
        %         'ANA:Config:InvalidFileContents');
        %     testCase.verifyEmpty(fieldnames(parent));
        % 
        %     writelines("{}", filename);
        %     cfg = ana.config.file(filename, Scheme=testfile.scheme(), Parent=parent);
        %     testCase.verifyTrue(parent.settings == cfg);
        % end
        % 
        % function rejectsRecursiveInitializationAndAllowsRetry(testCase)
        %     folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
        %     filename = fullfile(folder.Folder, 'settings.yml');
        %     scheme = testfile.scheme();
        %     scheme.content{1}.content{1}.meta.default = struct( ...
        %         'eval', "ana.config.file(""" + filename + """)");
        %     testCase.verifyError(@() ana.config.file(filename, Scheme=scheme), ...
        %         'ANA:Config:RecursiveFileOpen');
        % 
        %     cfg = ana.config.file(filename, Scheme=testfile.scheme());
        %     testCase.verifyEqual(cfg.inner.count.get(), 3);
        % end
    end

    methods (Static, Access=private)
        function doc = scheme()
            %SCHEME Build a named file scheme with a nested numeric default.
            count = struct('key', 'count', 'type', 'numeric', 'meta', struct('default', 3));
            inner = struct('key', 'inner', 'type', 'dict', 'content', {{count}});
            doc = struct('key', '/project/settings', 'version', "1.0", ...
                'config', struct(), 'content', {{inner}});
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
