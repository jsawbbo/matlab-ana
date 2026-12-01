classdef testfile < matlab.unittest.TestCase
    methods (Test)
        function exposesDictionaryNodesThroughParent(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            filename = fullfile(folder.Folder, 'settings.yml');
            parent = ana.config.branch('project');
            cfg = ana.config.file(filename, Scheme=testfile.scheme(), Parent=parent);

            testCase.verifyTrue(parent.settings == cfg);
            testCase.verifyEqual(index(cfg), ["project", "settings"]);
            testCase.verifyEqual(fieldnames(cfg), {'inner'});
            testCase.verifyTrue(isfield(cfg, 'inner'));
            count = cfg.inner.count;
            testCase.verifyEqual(get(count), 3);

            parent.settings.inner.count = 8;
            testCase.verifyTrue(cfg.inner.count == count);
            testCase.verifyEqual(get(count), 8);
            testCase.verifyEqual(get(cfg), struct('inner', struct('count', 8)));
            testCase.verifyTrue(set(cfg, 'inner', struct('count', 5)) == cfg);
            testCase.verifyEqual(+cfg, struct('inner', struct('count', 5)));
            set(cfg, []);
            testCase.verifyEqual(get(cfg), struct('inner', struct('count', 3)));
        end

        function savesAndReloadsSchemeDictionary(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            filename = fullfile(folder.Folder, 'settings.yml');
            scheme = testfile.scheme();
            scheme.config.file = filename;
            cfg = ana.config.file(Scheme=scheme);
            set(cfg, struct('inner', struct('count', 17)));
            save(cfg);

            reloaded = ana.config.file(filename, Scheme=scheme);
            testCase.verifyEqual(get(reloaded), get(cfg));
            testCase.verifyFalse(isfield(reloaded, 'version'));
            data = ana.file.yaml.load(filename);
            testCase.verifyEqual(data.version, "1.0");
        end

        function supportsAnUnschemedMapping(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            filename = ana.fs.path(fullfile(folder.Folder, 'settings.yml'));
            cfg = ana.config.file(filename);
            cfg.enabled = true;
            save(cfg);

            reloaded = ana.config.file(filename);
            testCase.verifyEqual(get(reloaded), struct('enabled', true));
            rmfield(reloaded, 'enabled');
            save(reloaded);
            current = ana.config.file(filename);
            testCase.verifyEmpty(fieldnames(current));
        end

        function exposesBundledStorageTableAndPreservesItsScheme(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            filename = fullfile(folder.Folder, 'storage.yml');
            writelines(["searchpath:"; "- location: data"; "  category: local"], filename);
            cfg = ana.config.file(filename, Scheme="/ana/storage");

            table = cfg.storage;
            testCase.verifyClass(table, 'ana.config.node.table');
            testCase.verifyTrue(table == cfg.searchpath);
            values = cfg.get();
            testCase.verifyEqual(values.searchpath, {struct('location', "data", 'category', "local")});

            rmfield(cfg, 'storage');
            rows = {struct('location', "updated", 'category', "external")};
            cfg.set('storage', rows);
            testCase.verifyClass(cfg.storage, 'ana.config.node.table');
            testCase.verifyTrue(isfield(cfg, 'storage'));
            values = cfg.get();
            testCase.verifyEqual(values.searchpath, rows);
            testCase.verifyFalse(isfield(values, 'storage'));

            cfg.set([]);
            testCase.verifyClass(cfg.storage, 'ana.config.node.table');
            testCase.verifyTrue(isempty(cfg.storage));
        end

        function getPreservesEmptyValuesWithArbitraryKeys(testCase)
            cfg = ana.config.file();
            cfg.set('empty key', []);
            values = cfg.get();
            testCase.verifyClass(values, 'ana.type.dict');
            testCase.verifyTrue(isfield(values, 'empty key'));
            testCase.verifyEmpty(values.('empty key'));
        end

        function rejectsNonDictionaryScheme(testCase)
            scheme = testfile.scheme();
            scheme.type = 'table';
            testCase.verifyError(@() ana.config.file(Scheme=scheme), 'ANA:Scheme:InvalidConfigType');
        end

        function failedLoadLeavesParentUnchanged(testCase)
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            filename = fullfile(folder.Folder, 'settings.yml');
            writelines("- 1", filename);
            parent = ana.config.branch('project');
            testCase.verifyError(@() ana.config.file(filename, Scheme=testfile.scheme(), Parent=parent), ...
                'ANA:Config:InvalidFileContents');
            testCase.verifyEmpty(fieldnames(parent));
        end
    end

    methods (Static, Access=private)
        function doc = scheme()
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
