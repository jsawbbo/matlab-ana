classdef testfile < matlab.unittest.TestCase
    %TESTFILE Verify configuration file navigation, contents, and persistence.

    methods (Test)
        function anonymousFilesWithoutFilenamesAreIndependent(testCase)
            %ANONYMOUSFILESWITHOUTFILENAMESAREINDEPENDENT Check in-memory dictionaries.
            cfg = ana.config.file();
            other = ana.config.file();

            testCase.verifyInstanceOf(cfg, 'ana.config.node.dict');
            testCase.verifyInstanceOf(cfg, 'ana.config.hierarchy');
            testCase.verifyEmpty(cfg.index());
            testCase.verifyClass(cfg.filename(), 'ana.fs.path');
            testCase.verifyEmpty(cfg.filename());

            cfg.set('empty key', []);
            values = cfg.get();
            testCase.verifyClass(values, 'ana.type.dict');
            testCase.verifyTrue(isfield(values, 'empty key'));
            testCase.verifyEmpty(values.('empty key'));
            testCase.verifyEqual(other.get(), struct());
            testCase.verifyError(@() cfg.save(), 'ANA:Config:MissingFilename');
        end

        function attachedFileExposesItsDictionaryThroughTheBranch(testCase)
            %ATTACHEDFILEEXPOSESITSDICTIONARYTHROUGHTHEBRANCH Check explicit insertion and nested edits.
            filename = testfile.temporaryFilename(testCase);
            parent = ana.config.branch("project");
            cfg = ana.config.file("project/settings", File=filename, ...
                Scheme=testfile.scheme(), Parent=parent);

            testCase.verifyTrue(cfg.parent() == parent);
            testCase.verifyFalse(isfield(parent, 'settings'));
            parent.settings = cfg;
            testCase.verifyTrue(parent.settings == cfg);

            testCase.verifyEqual(string(cfg.index()), "project/settings");
            testCase.verifyEqual(cfg.key(), "settings");
            testCase.verifyEqual(string(cfg.filename()), string(ana.fs.path(filename)));
            testCase.verifyEqual(fieldnames(cfg), {'inner'});
            inner = cfg.inner;
            count = inner.count;
            testCase.verifyTrue(inner.parent() == cfg);
            testCase.verifyTrue(count.parent() == inner);
            testCase.verifyEqual(count.get(), 3);

            parent.settings.inner.count = 8;
            testCase.verifyTrue(cfg.inner.count == count);
            testCase.verifyEqual(count.get(), 8);
            cfg.set('inner', struct('count', 5));
            testCase.verifyTrue(cfg.inner == inner);
            cfg.set([]);
            testCase.verifyEqual(+cfg, struct('inner', struct('count', 5)));
        end

        function clearAndResetUseTheDictionaryContract(testCase)
            %CLEARANDRESETUSETHEDICTIONARYCONTRACT Clear contents and restore scheme defaults.
            doc = rmfield(testfile.scheme(), 'index');
            cfg = ana.config.file(Scheme=doc);
            cfg.inner.count = 8;
            inner = cfg.inner;

            cfg.clear();
            testCase.verifyEqual(cfg.get(), struct());
            testCase.verifyEmpty(inner.parent());
            cfg.reset();
            testCase.verifyEqual(cfg.get(), struct('inner', struct('count', 3)));
        end

        function savesAndReloadsNamedSchemeEnvelope(testCase)
            %SAVESANDRELOADSNAMEDSCHEMEENVELOPE Separate the navigation index, filename, and contents.
            filename = testfile.temporaryFilename(testCase);
            doc = testfile.scheme();
            doc.config.file = filename;
            doc.content{1}.content{1}.meta.description = "Counter documentation.";
            cfg = ana.config.file(Scheme=doc);
            cfg.set(struct('inner', struct('count', 17)));
            expected = cfg.get();

            testCase.verifyEqual(string(cfg.index()), "project/settings");
            testCase.verifyEqual(string(cfg.filename()), string(ana.fs.path(filename)));
            testCase.verifyEqual(ana.file.yaml.parse(cfg.dump()), expected);
            cfg.save(Comment=false);
            testCase.verifyFalse(contains(fileread(filename), "Counter documentation."));

            data = ana.file.yaml.load(filename);
            testCase.verifyEqual(data.('config index'), "project/settings");
            testCase.verifyEqual(data.('config version'), "1.0");
            testCase.verifyEqual(data.settings, expected);

            cfg.save();
            testCase.verifyTrue(contains(fileread(filename), "# Counter documentation."));
            reloaded = ana.config.file("project/settings", File=filename, Scheme=doc);
            testCase.verifyEqual(reloaded.get(), expected);
            testCase.verifyFalse(reloaded == cfg);

            anonymous = ana.config.file(File=filename);
            testCase.verifyEqual(anonymous.get(), expected);
            testCase.verifyEmpty(anonymous.index());
            testCase.verifyFalse(anonymous.hasscheme());
        end

        function savesEmptyNamedMappingUnderQuotedKey(testCase)
            %SAVESEMPTYNAMEDMAPPINGUNDERQUOTEDKEY Preserve an empty mapping and a YAML keyword.
            filename = testfile.temporaryFilename(testCase);
            doc = testfile.scheme();
            doc.index = "project/on";
            cfg = ana.config.file(File=filename, Scheme=doc);
            cfg.clear();
            cfg.save();

            data = ana.file.yaml.load(filename);
            testCase.verifyEqual(data.('config index'), "project/on");
            testCase.verifyEqual(data.on, struct());
            reloaded = ana.config.file(File=filename, Scheme=doc);
            testCase.verifyEqual(reloaded.get(), struct());
        end

        function savesAnonymousMappingAndBacksUpPreviousContents(testCase)
            %SAVESANONYMOUSMAPPINGANDBACKSUPPREVIOUSCONTENTS Keep ordinary keys in a flat mapping.
            filename = testfile.temporaryFilename(testCase);
            cfg = ana.config.file(File=filename);
            cfg.set('version', "user data", 'enabled', true);
            original = cfg.get();
            cfg.save();
            testCase.verifyEqual(ana.file.yaml.load(filename), original);
            testCase.verifyFalse(isfile(filename + ".bak"));

            cfg.enabled = false;
            cfg.save();
            testCase.verifyEqual(ana.file.yaml.load(filename + ".bak"), original);
            reopened = ana.config.file(File=filename);
            testCase.verifyEqual(reopened.get(), cfg.get());
        end

        function anonymousEnvelopePreservesReservedKeysAsData(testCase)
            %ANONYMOUSENVELOPEPRESERVESRESERVEDKEYSASDATA Check metadata and payload separation.
            filename = testfile.temporaryFilename(testCase);
            cfg = ana.config.file(File=filename);
            cfg.set('config index', "data index", 'config version', "data version");
            cfg.save();

            data = ana.file.yaml.load(filename);
            testCase.verifyEqual(data.('config index'), "");
            testCase.verifyTrue(isfield(data, 'config contents'));
            reopened = ana.config.file(File=filename);
            values = reopened.get();
            testCase.verifyEmpty(reopened.index());
            testCase.verifyEqual(values.('config index'), "data index");
            testCase.verifyEqual(values.('config version'), "data version");
        end

        function sameFilenameDoesNotShareUnsavedContents(testCase)
            %SAMEFILENAMEDOESNOTSHAREUNSAVEDCONTENTS Open two independent dictionaries.
            filename = testfile.temporaryFilename(testCase);
            doc = testfile.scheme();
            doc.index = "/testfile/settings";
            doc.config.file = fullfile(fileparts(filename), "unused.yml");
            first = ana.config.file(File=filename, Scheme=doc, Hierarchy=false);
            first.inner.count = 42;
            second = ana.config.file(File=filename, Scheme=doc, Hierarchy=false);

            testCase.verifyFalse(first == second);
            testCase.verifyEqual(string(second.index()), "/testfile/settings");
            testCase.verifyEqual(string(first.filename()), string(ana.fs.path(filename)));
            testCase.verifyEqual(string(second.filename()), string(first.filename()));
            testCase.verifyEqual(first.get(), struct('inner', struct('count', 42)));
            testCase.verifyEqual(second.get(), struct('inner', struct('count', 3)));
            testCase.verifyFalse(isfile(filename));
        end

        function readsLegacyNamedEnvelopes(testCase)
            %READSLEGACYNAMEDENVELOPES Accept envelopes with and without a version header.
            filename = testfile.temporaryFilename(testCase);
            payload = ["settings:"; "  enabled: true"];
            writelines(payload, filename);
            unversioned = ana.config.file("project/settings", File=filename);
            testCase.verifyEqual(unversioned.get(), struct('enabled', true));

            writelines(["version: '0.9'"; payload], filename);
            versioned = ana.config.file("project/settings", File=filename);
            testCase.verifyEqual(versioned.get(), struct('enabled', true));
            versioned.save();
            data = ana.file.yaml.load(filename);
            testCase.verifyEqual(data.('config version'), "0.9");
        end

        function readsFlatMappingWhenLocalKeyIsDefinedInScheme(testCase)
            %READSFLATMAPPINGWHENLOCALKEYISDEFINEDINSCHEME Keep the matching key as ordinary data.
            filename = testfile.temporaryFilename(testCase);
            doc = testfile.scheme();
            doc.content{1}.key = 'settings';
            writelines("settings: {}", filename);

            cfg = ana.config.file(File=filename, Scheme=doc);
            testCase.verifyEqual(cfg.get(), struct('settings', struct()));
            cfg.reset();
            testCase.verifyEqual(cfg.get(), struct('settings', struct('count', 3)));
        end

        function loadedTableRetainsItsRecordScheme(testCase)
            %LOADEDTABLERETAINSITSRECORDSCHEME Validate entries after loading and recreating a table.
            filename = testfile.temporaryFilename(testCase);
            doc = testfile.scheme();
            category = struct('key', 'category', 'type', 'category', ...
                'meta', struct('rules', struct('value', {'local', 'external'})));
            searchpath = struct('key', 'searchpath', 'type', 'table', 'content', {{ ...
                struct('key', 'location', 'type', 'path'), category}});
            doc.content = {searchpath};
            writelines(["searchpath:"; "- location: data"; "  category: local"], filename);
            cfg = ana.config.file(File=filename, Scheme=doc);

            testCase.verifyClass(cfg.searchpath, 'ana.config.node.table');
            values = cfg.get();
            testCase.verifyEqual(values.searchpath, {struct('location', ana.fs.path("data"), 'category', "local")});
            searchpath = cfg.searchpath;
            testCase.verifyEqual(searchpath.select("category", "local"), 1);

            cfg.clear('searchpath');
            rows = {struct('location', "updated", 'category', "external")};
            cfg.set('searchpath', rows);
            searchpath = cfg.searchpath;
            testCase.verifyClass(searchpath, 'ana.config.node.table');
            testCase.verifyError(@() searchpath.set(1, {'category', "unknown"}), ...
                'ANA:Config:ValidationFailed');
            expected = {struct('location', ana.fs.path("updated"), 'category', "external")};
            testCase.verifyEqual(searchpath.get(), expected);
            testCase.verifyEqual(searchpath.select("category", "external"), 1);
        end

        function rejectsMalformedMappingsAndMismatchedIndices(testCase)
            %REJECTSMALFORMEDMAPPINGSANDMISMATCHEDINDICES Check file and envelope validation.
            filename = testfile.temporaryFilename(testCase);
            writelines("- 1", filename);
            testCase.verifyError(@() ana.config.file(File=filename), ...
                'ANA:Config:InvalidFileContents');

            writelines(["config index: project/settings"; "settings: 1"], filename);
            testCase.verifyError(@() ana.config.file("project/settings", File=filename), ...
                'ANA:Config:InvalidFileContents');

            writelines(["config index: project/other"; "other: {}"], filename);
            testCase.verifyError(@() ana.config.file("project/settings", File=filename), ...
                'ANA:Config:InvalidIndex');
        end

        function rejectsIncompatibleSchemesAndGlobalRootIndex(testCase)
            %REJECTSINCOMPATIBLESCHEMESANDGLOBALROOTINDEX Reject invalid construction.
            doc = testfile.scheme();
            doc.type = 'table';
            testCase.verifyError(@() ana.config.file(Scheme=doc), ...
                'ANA:Scheme:InvalidConfigType');
            typeScheme = struct('type', 'dict', 'meta', struct('label', "Dictionary"));
            testCase.verifyError(@() ana.config.file(Scheme=typeScheme), ...
                'ANA:Config:InvalidFileScheme');
            testCase.verifyError(@() ana.config.file("/", Hierarchy=false), ...
                'ANA:Config:InvalidIndex');
        end

        function forceAllowsSavingNewIncompleteFile(testCase)
            %FORCEALLOWSSAVINGNEWINCOMPLETEFILE Report missing required contents before saving.
            filename = testfile.temporaryFilename(testCase);
            doc = testfile.scheme();
            doc.content{1}.content{1}.meta.rules.required = true;
            cfg = ana.config.file(File=filename, Scheme=doc);
            testCase.verifyTrue(cfg.iscomplete());

            inner = cfg.inner;
            inner.clear('count');
            [complete, missing] = cfg.iscomplete();
            testCase.verifyFalse(complete);
            testCase.verifyEqual(string(missing), "inner.count");
            testCase.verifyWarning(@() cfg.save(), 'ANA:Config:Incomplete');
            testCase.verifyFalse(isfile(filename));

            cfg.save(Force=true);
            data = ana.file.yaml.load(filename);
            testCase.verifyEqual(data.settings, struct('inner', struct()));
        end

        function invalidEnvelopeLeavesExistingFileInPlace(testCase)
            %INVALIDENVELOPELEAVESEXISTINGFILEINPLACE Check that serialization precedes replacement.
            filename = testfile.temporaryFilename(testCase);
            writelines("enabled: true", filename);
            original = fileread(filename);
            cfg = ana.config.file("config index", File=filename);
            cfg.enabled = false;

            testCase.verifyError(@() cfg.save(), 'ANA:Config:InvalidIndex');
            testCase.verifyEqual(fileread(filename), original);
            testCase.verifyFalse(isfile(filename + ".bak"));
        end
    end

    methods (Static, Access=private)
        function filename = temporaryFilename(testCase)
            %TEMPORARYFILENAME Provide a fresh file in a test-owned folder.
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            filename = string(fullfile(folder.Folder, 'physical.yml'));
        end

        function doc = scheme()
            %SCHEME Build a named file scheme with a nested numeric default.
            count = struct('key', 'count', 'type', 'numeric', 'meta', struct('default', 3));
            inner = struct('key', 'inner', 'type', 'dict', 'content', {{count}});
            doc = struct('index', "project/settings", 'version', "1.0", ...
                'config', struct(), 'content', {{inner}});
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
