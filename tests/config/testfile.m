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

        function indexedSchemeRejectsExplicitFilename(testCase)
            filename = testfile.temporaryFilename(testCase);
            doc = testfile.scheme();
            for index = ["project/settings", "/project/settings"]
                doc.index = index;
                testCase.verifyError(@() ana.config.file(File=filename, Scheme=doc), ...
                    'ANA:Config:InvalidFileScheme');
            end
        end

        function clearAndResetUseTheDictionaryContract(testCase)
            %CLEARANDRESETUSETHEDICTIONARYCONTRACT Clear contents and restore scheme defaults.
            doc = testfile.scheme();
            cfg = ana.config.file(Scheme=doc);
            cfg.inner.count = 8;
            inner = cfg.inner;

            cfg.clear();
            testCase.verifyEqual(cfg.get(), struct());
            testCase.verifyEmpty(inner.parent());
            cfg.reset();
            testCase.verifyEqual(cfg.get(), struct('inner', struct('count', 3)));
        end

        function savesAndReloadsRegisteredScheme(testCase)
            filename = testfile.temporaryFilename(testCase);
            doc = testfile.scheme();
            doc.config.file = filename;
            doc.content{1}.content{1}.meta.description = "Counter documentation.";
            identity = "/testfile/definition";
            testfile.register(testCase,identity,doc);
            cfg = ana.config.file(identity);
            cfg.inner.count = 17;
            expected = cfg.get();
            cfg.save(Comment=false);
            testCase.verifyFalse(contains(fileread(filename),"Counter documentation."));
            data = ana.file.yaml.load(filename);
            testCase.verifyEqual(data.scheme,"urn:ana:scheme#" + identity);
            testCase.verifyEqual(data.version,"1.0");
            testCase.verifyEqual(data.inner,expected.inner);
            testCase.verifyFalse(isfield(data,'settings'));
            cfg.save();
            testCase.verifyTrue(contains(fileread(filename),"# Counter documentation."));
            reopened = ana.config.file(File=filename);
            testCase.verifyTrue(reopened.hasscheme());
            testCase.verifyEqual(reopened.get(),expected);
            testCase.verifyFalse(reopened == cfg);
            alternate = ana.config.file(Scheme=identity);
            testCase.verifyEqual(alternate.get(),expected);
        end

        function savesEmptyRegisteredMapping(testCase)
            filename = testfile.temporaryFilename(testCase);
            doc = testfile.scheme();
            doc.config.file = filename;
            doc.content = {};
            identity = "/testfile/empty";
            testfile.register(testCase,identity,doc);
            cfg = ana.config.file(identity);
            cfg.save();
            data = ana.file.yaml.load(filename);
            testCase.verifyEqual(data.scheme,"urn:ana:scheme#" + identity);
            testCase.verifyEqual(numel(fieldnames(data)),2);
            reopened = ana.config.file(File=filename);
            testCase.verifyEmpty(fieldnames(reopened));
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
            testCase.verifyEqual(data,cfg.get());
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
            
            doc.config.file = fullfile(fileparts(filename), "unused.yml");
            first = ana.config.file(File=filename, Scheme=doc, Hierarchy=false);
            first.inner.count = 42;
            second = ana.config.file(File=filename, Scheme=doc, Hierarchy=false);

            testCase.verifyFalse(first == second);
            testCase.verifyEmpty(second.index());
            testCase.verifyEqual(string(first.filename()), string(ana.fs.path(filename)));
            testCase.verifyEqual(string(second.filename()), string(first.filename()));
            testCase.verifyEqual(first.get(), struct('inner', struct('count', 42)));
            testCase.verifyEqual(second.get(), struct('inner', struct('count', 3)));
            testCase.verifyFalse(isfile(filename));
        end

        function readsFlatUntypedMapping(testCase)
            filename = testfile.temporaryFilename(testCase);
            writelines(["version: '0.9'"; "settings:"; "  enabled: true"],filename);
            cfg = ana.config.file(File=filename);
            testCase.verifyFalse(cfg.hasscheme());
            testCase.verifyEqual(cfg.get(),struct('version',"0.9",'settings',struct('enabled',true)));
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
            testCase.verifyEqual(values.searchpath, struct('location', ana.fs.path("data"), 'category', "local"));
            searchpath = cfg.searchpath;
            testCase.verifyEqual(searchpath.select("category", "local"), 1);

            cfg.clear('searchpath');
            rows = {struct('location', "updated", 'category', "external")};
            cfg.set('searchpath', rows);
            searchpath = cfg.searchpath;
            testCase.verifyClass(searchpath, 'ana.config.node.table');
            testCase.verifyError(@() searchpath.set(1, {'category', "unknown"}), ...
                'ANA:Config:ValidationFailed');
            expected = struct('location', ana.fs.path("updated"), 'category', "external");
            testCase.verifyEqual(searchpath.get(), expected);
            testCase.verifyEqual(searchpath.select("category", "external"), 1);
        end

        function rejectsMalformedMappingsAndSchemeHeaders(testCase)
            filename = testfile.temporaryFilename(testCase);
            writelines("- 1",filename);
            testCase.verifyError(@() ana.config.file(File=filename),'ANA:Config:InvalidFileFormat');
            writelines("scheme: urn:ana:other",filename);
            testCase.verifyError(@() ana.config.file(File=filename),'ANA:Config:InvalidFileFormat');
            doc = testfile.scheme();
            identity = "/testfile/versioned";
            testfile.register(testCase,identity,doc);
            writelines(["scheme: urn:ana:scheme#" + identity; "version: '0.9'"],filename);
            testCase.verifyError(@() ana.config.file(File=filename),'ANA:Config:Version');
            writelines(["scheme: urn:ana:scheme#" + identity; "version: '1.0'"],filename);
            testfile.register(testCase,"/testfile/other",doc);
            testCase.verifyError(@() ana.config.file(File=filename,Scheme="/testfile/other"),'ANA:Config:InvalidFileScheme');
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
            doc = testfile.scheme();
            doc.index = "/";
            testCase.verifyError(@() ana.config.file(Scheme=doc, Hierarchy=false), ...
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
            testCase.verifyEqual(data, struct('inner', struct()));
        end

        function fileDiscoveryDoesNotAssociateWithSession(testCase)
            filename = testfile.temporaryFilename(testCase);
            doc = testfile.scheme();
            doc.index = "/testfile/settings";
            identity = "/testfile/discovery";
            testfile.register(testCase,identity,doc);
            writelines(["scheme: urn:ana:scheme#" + identity; "version: '1.0'"; "inner:"; "  count: 12"],filename);
            cfg = ana.config.file(File=filename);
            testCase.verifyEmpty(cfg.parent());
            testCase.verifyEmpty(cfg.index());
            testCase.verifyEqual(cfg.inner.count.get(),12);
        end

    end

    methods (Static, Access=private)
        function register(testCase,identity,doc)
            registry = ana.config.scheme.private();
            original = registry.schemes;
            entries = ana.type.dict();
            names = fieldnames(original);
            for k = 1:numel(names)
                entries.(names{k}) = original.(names{k});
            end
            entries.(identity) = doc;
            registry.schemes = entries;
            testCase.addTeardown(@() testfile.restore(registry,original));
        end

        function restore(registry,original)
            registry.schemes = original;
        end

        function filename = temporaryFilename(testCase)
            %TEMPORARYFILENAME Provide a fresh file in a test-owned folder.
            folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            filename = string(fullfile(folder.Folder, 'physical.yml'));
        end

        function doc = scheme()
            %SCHEME Build a named file scheme with a nested numeric default.
            count = struct('key', 'count', 'type', 'numeric', 'meta', struct('default', 3));
            inner = struct('key', 'inner', 'type', 'dict', 'content', {{count}});
            doc = struct('version', "1.0", ...
                'config', struct(), 'content', {{inner}});
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
