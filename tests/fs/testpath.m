classdef testpath < matlab.unittest.TestCase
    %TESTPATH   Contract and regression tests for ana.fs.path.
    %
    % Install as tests/fs/testpath.m.  The existing folder-based runner
    % should discover this class automatically.
    %
    % These tests describe intended behavior, not just current behavior.
    % In particular, root paths, fileparts(), and isurl() may reveal bugs.
    % No global ANA storage configuration is changed by this suite.

    methods (Test)
        %% Construction and normalization
        function defaultConstructorYieldsEmptyPath(testCase)
            p = ana.fs.path();
            testCase.verifyClass(p, 'ana.fs.path');
            testCase.verifyTrue(isempty(p));
            testCase.verifyEqual(numel(p), 0);
            testCase.verifyEqual(string(p), "");
        end

        function joiningTwoEmptyPaths(testCase)
            p = ana.fs.path() / ana.fs.path();
            testCase.verifyTrue(isempty(p));
            testCase.verifyEqual(string(p), "");
        end        

        function assignFirstPartToEmptyPath(testCase)
            p = ana.fs.path();
            p(1) = "alpha";
            testCase.verifyEqual(string(p), "alpha");
            testCase.verifyTrue(p.isrelative());
        end

        function joinsRelativePathFromRoot(testCase)
            p = ana.fs.path("/") / "ana" / "storage";
            testCase.verifyEqual(string(p), "/ana/storage");
            testCase.verifyTrue(p.isabsolute());
        end        

        function emptyInputsYieldEmptyPaths(testCase)
            %EMPTYINPUTSYIELDEMPTYPATHS Cover empty text and empty arrays.
            for value = {"", '', [], strings(1,0)}
                p = ana.fs.path(value{1});
                testCase.verifyTrue(isempty(p));
                testCase.verifyEqual(string(p), "");
            end
        end

        function staticEmptyMatchesDefaultConstructor(testCase)
            %STATICEMPTYMATCHESDEFAULTCONSTRUCTOR Check the alternate constructor.
            p = ana.fs.path.empty();
            testCase.verifyClass(p, 'ana.fs.path');
            testCase.verifyTrue(isempty(p));
            testCase.verifyTrue(p == ana.fs.path());
        end

        function dotStringUsesPwd(testCase)
            p = ana.fs.path(".");
            testCase.verifyFalse(isempty(p));
            testCase.verifyTrue(p.isabsolute());
            testCase.verifyEqual(string(p), string(ana.fs.path(pwd)));
        end

        function copyConstructor(testCase)
            original = ana.fs.path("alpha/beta");
            copied = ana.fs.path(original);
            testCase.verifyClass(copied, 'ana.fs.path');
            testCase.verifyEqual(string(copied), "alpha/beta");
            testCase.verifyTrue(copied == original);
        end

        function charInput(testCase)
            p = ana.fs.path('alpha/beta');
            testCase.verifyEqual(string(p), "alpha/beta");
        end

        function normalizesMixedSeparators(testCase)
            % Backslashes in MATLAB strings/chars are literal characters.
            p = ana.fs.path('alpha//beta\\gamma/');
            testCase.verifyEqual(string(p), "alpha/beta/gamma");
        end

        function removesTrailingSeparator(testCase)
            p = ana.fs.path("alpha/beta/");
            testCase.verifyEqual(string(p), "alpha/beta");
        end

        function absolutePosixPath(testCase)
            p = ana.fs.path("/alpha/beta");
            testCase.verifyEqual(string(p), "/alpha/beta");
            testCase.verifyFalse(isrelative(p));
            testCase.verifyFalse(isshare(p));
        end

        function rootDirectoryRoundTrip(testCase)
            % Regression: a root must not become an empty path string.
            p = ana.fs.path("/");
            testCase.verifyFalse(isempty(p));
            testCase.verifyEqual(string(p), "/");
            testCase.verifyFalse(isrelative(p));
            testCase.verifyFalse(p == ana.fs.path.empty());
        end

        function windowsDrive(testCase)
            p = ana.fs.path('c:\Data\trial.bin');
            testCase.verifyEqual(string(p), "C:/Data/trial.bin");
            testCase.verifyTrue(p.Drive);
            testCase.verifyEqual(string(drive(p)), "C:");
            testCase.verifyFalse(isrelative(p));
            testCase.verifyFalse(isshare(p));
        end

        function uncShare(testCase)
            p = ana.fs.path('\\server\share\trial.bin');
            testCase.verifyEqual(string(p), "//server/share/trial.bin");
            testCase.verifyTrue(isshare(p));
            testCase.verifyFalse(isrelative(p));
        end

        function relativePath(testCase)
            p = ana.fs.path("alpha/beta");
            testCase.verifyTrue(isrelative(p));
            testCase.verifyFalse(isshare(p));
            testCase.verifyEmpty(drive(p));
        end

        function recognizesAliasAtBeginning(testCase)
            p = ana.fs.path("{storage}/session/recording.dat");
            testCase.verifyTrue(isalias(p));
            testCase.verifyEqual(string(alias(p)), "storage");
            testCase.verifyTrue(isrelative(p));
        end

        function bracesElsewhereAreNotAliases(testCase)
            p = ana.fs.path("data/{storage}/file.bin");
            testCase.verifyFalse(isalias(p));
            testCase.verifyEmpty(alias(p));
        end

        function constructFromFileUrl(testCase)
            % A single-slash file: URI keeps its absolute POSIX path.
            u = ana.type.url("file:/alpha/beta.dat");
            p = ana.fs.path(u);
            testCase.verifyEqual(string(p), "/alpha/beta.dat");
            testCase.verifyFalse(isrelative(p));
        end

        function constructFromShareUrl(testCase)
            u = ana.type.url("//server/share/file.bin");
            p = ana.fs.path(u);
            testCase.verifyEqual(string(p), "//server/share/file.bin");
            testCase.verifyTrue(isshare(p));
        end

        function rejectsNonFilesystemUrl(testCase)
            u = ana.type.url("https://example.org/data");
            testCase.verifyError(@() ana.fs.path(u), "ANA:Path:InvalidPath");
        end

        %% Composition and operators
        function joinsRelativePath(testCase)
            p = ana.fs.path("alpha") / "beta";
            testCase.verifyEqual(string(p), "alpha/beta");
        end

        function joinsSeveralComponents(testCase)
            p = ana.fs.path("alpha");
            testCase.verifyEqual(string(fullfile(p, "beta", "gamma.bin")), ...
                "alpha/beta/gamma.bin");
            testCase.verifyEqual(string(p), "alpha");
        end

        function appendsToAbsolutePath(testCase)
            p = ana.fs.path("/alpha") / "beta";
            testCase.verifyEqual(string(p), "/alpha/beta");
            testCase.verifyFalse(isrelative(p));
        end

        function joinsPathInstance(testCase)
            p = ana.fs.path("alpha") / ana.fs.path("beta/gamma");
            testCase.verifyEqual(string(p), "alpha/beta/gamma");
        end

        function joinsRelativePathFromEmptyBase(testCase)
            %JOINSRELATIVEPATHFROMEMPTYBASE An empty base keeps its category.
            category = ana.fs.category.network;
            base = ana.fs.path("", Category=category);
            p = base / "alpha/beta";
            testCase.verifyEqual(string(p), "alpha/beta");
            testCase.verifyEqual(p.Category, category);
            testCase.verifyTrue(isempty(base));
        end

        function joiningEmptyPathKeepsBase(testCase)
            %JOININGEMPTYPATHKEEPSBASE An empty operand adds no components.
            base = ana.fs.path("/alpha");
            p = base / ana.fs.path.empty();
            testCase.verifyTrue(p == base);
            testCase.verifyEqual(fullfile(base, "", "beta"), "/alpha/beta");
        end

        function backslashOperatorAlsoJoins(testCase)
            p = ana.fs.path("alpha") \ "beta";
            testCase.verifyEqual(string(p), "alpha/beta");
        end

        function rejectsAbsoluteChild(testCase)
            base = ana.fs.path("alpha");
            testCase.verifyError(@() base / "/beta", "ANA:Path:RelativePathExpected");
        end

        function rejectsDriveChild(testCase)
            base = ana.fs.path("alpha");
            testCase.verifyError(@() base / "C:/beta", "ANA:Path:RelativePathExpected");
        end

        function rejectsShareChild(testCase)
            base = ana.fs.path("alpha");
            testCase.verifyError(@() base / "//server/share", "ANA:Path:RelativePathExpected");
        end

        function concatenatesRelativePaths(testCase)
            p = cat(2, ana.fs.path("alpha"), ...
                ana.fs.path("beta"), "gamma");
            testCase.verifyEqual(string(p), "alpha/beta/gamma");
        end

        function rejectsAbsoluteConcatenation(testCase)
            base = ana.fs.path("alpha");
            testCase.verifyError(@() cat(2, base, "/beta"), "ANA:Path:RelativePathExpected");
        end

        function appendsFilenameSuffix(testCase)
            original = ana.fs.path("alpha/trial");
            updated = original + ".mat";
            testCase.verifyEqual(string(updated), "alpha/trial.mat");
            testCase.verifyEqual(string(original), "alpha/trial");
        end

        function textAddsFirstComponentToEmptyPath(testCase)
            %TEXTADDSFIRSTCOMPONENTTOEMPTYPATH Plus can start a relative path.
            p = ana.fs.path.empty() + "trial.mat";
            testCase.verifyEqual(numel(p), 1);
            testCase.verifyEqual(string(p), "trial.mat");
        end

        %% Indexing and equality
        function sizeCountsPathParts(testCase)
            p = ana.fs.path("alpha/beta/gamma");
            testCase.verifyEqual(size(p), [1 3]);
        end

        function referenceOnePart(testCase)
            p = ana.fs.path("alpha/beta/gamma");
            part = p(2);
            testCase.verifyClass(part, 'ana.fs.path');
            testCase.verifyEqual(string(part), "beta");
        end

        function referencePartRange(testCase)
            p = ana.fs.path("alpha/beta/gamma");
            tail = p(2:3);
            testCase.verifyEqual(string(tail), "beta/gamma");
            testCase.verifyEqual(string(p), "alpha/beta/gamma");
        end

        function referenceRangeUsingEnd(testCase)
            p = ana.fs.path("alpha/beta/gamma/delta");
            tail = p(3:end);
            testCase.verifyEqual(string(tail), "gamma/delta");
        end

        function assignPart(testCase)
            p = ana.fs.path("alpha/beta/gamma");
            p(2) = "delta";
            testCase.verifyEqual(string(p), "alpha/delta/gamma");
        end

        function rejectsInvalidComponents(testCase)
            %REJECTSINVALIDCOMPONENTS   Assignment accepts components, not paths.
            p = ana.fs.path("alpha/beta");
            for part = ["a/b","a\b","","C:","z:","//server",string(missing)]
                testCase.verifyError(@() assignParts(p,2,part), "ANA:Path:InvalidPath");
            end
            for part = ["//","///host","//host/share","//host\share",string(missing)]
                testCase.verifyError(@() assignParts(p,1,part), "ANA:Path:InvalidPath");
            end
        end

        function checksEntireAssignment(testCase)
            %CHECKSENTIREASSIGNMENT   Check vector edits and gaps from growth.
            p = ana.fs.path("alpha/beta");
            testCase.verifyError(@() assignParts(p,1:2,["","D:"]), "ANA:Path:InvalidPath");
            testCase.verifyError(@() assignParts(p,4,"delta"), "ANA:Path:InvalidPath");
            p(2:3) = ["gamma","delta"];
            testCase.verifyEqual(string(p), "alpha/gamma/delta");
        end

        function replaceAndDeleteLeadingMarker(testCase)
            %REPLACEANDDELETELEADINGMARKER   Location follows the edited parts.
            p = ana.fs.path("alpha/data");
            p(1) = "";
            testCase.verifyEqual(string(p), "/data");
            p(1) = "D:";
            testCase.verifyTrue(p.Drive);
            testCase.verifyEqual(string(p), "D:/data");
            p(1) = "//host";
            testCase.verifyFalse(p.Drive);
            testCase.verifyTrue(isshare(p));
            testCase.verifyEqual(string(p), "//host/data");

            for name = ["/data","D:/data","//host/data"]
                p = ana.fs.path(name);
                p(1) = [];
                testCase.verifyTrue(isrelative(p));
                testCase.verifyEqual(string(p), "data");
            end
        end

        function deletionChecksRemainingMarkers(testCase)
            %DELETIONCHECKSREMAININGMARKERS   Construction permits interior drive text.
            p = ana.fs.path("alpha/D:/data");
            testCase.verifyError(@() deletePartAt(p,3), "ANA:Path:InvalidPath");
            p(1) = [];
            testCase.verifyTrue(p.Drive);
            testCase.verifyEqual(string(p), "D:/data");
        end

        function deletePart(testCase)
            p = ana.fs.path("alpha/beta/gamma");
            p(2) = [];
            testCase.verifyEqual(string(p), "alpha/gamma");
        end

        function emptySelectionAndFullDeletionYieldEmptyPaths(testCase)
            %EMPTYSELECTIONANDFULLDELETIONYIELDEMPTYPATHS Check empty indexing results.
            p = ana.fs.path("alpha/beta");
            selected = p([]);
            testCase.verifyClass(selected, 'ana.fs.path');
            testCase.verifyTrue(isempty(selected));
            testCase.verifyEqual(string(selected), "");

            p(:) = [];
            testCase.verifyTrue(isempty(p));
            testCase.verifyEqual(string(p), "");
        end

        function partAssignmentHasValueSemantics(testCase)
            original = ana.fs.path("alpha/beta");
            changed = original;
            changed(2) = "gamma";
            testCase.verifyEqual(string(original), "alpha/beta");
            testCase.verifyEqual(string(changed), "alpha/gamma");
        end

        function equalPaths(testCase)
            p = ana.fs.path("alpha/beta");
            testCase.verifyTrue(p == ana.fs.path("alpha/beta"));
            testCase.verifyTrue(p == "alpha/beta");
        end

        function differentNamesAreNotEqual(testCase)
            testCase.verifyFalse(ana.fs.path("alpha/beta") == ...
                ana.fs.path("alpha/gamma"));
        end

        function differentPartCountsAreNotEqual(testCase)
            % Regression: unequal lengths should return false, not error.
            testCase.verifyFalse(ana.fs.path("alpha/beta") == ...
                ana.fs.path("alpha/beta/gamma"));
        end

        function driveLetterCaseIsNormalized(testCase)
            testCase.verifyTrue(ana.fs.path("c:/folder/file.bin") == ...
                ana.fs.path("C:/folder/file.bin"));
        end

        %% Fileparts and predicates
        function filepartsWithoutExtension(testCase)
            p = ana.fs.path("alpha/beta/file");
            [parent, name, ext] = fileparts(p);
            testCase.verifyEqual(string(parent), "alpha/beta");
            testCase.verifyEqual(string(name), "file");
            testCase.verifyEqual(string(ext), "");
        end

        function filepartsWithExtension(testCase)
            % The class documentation promises MATLAB fileparts semantics.
            p = ana.fs.path("alpha/beta/file.tar.gz");
            [parent, name, ext] = fileparts(p);
            testCase.verifyEqual(string(parent), "alpha/beta");
            testCase.verifyEqual(string(name), "file.tar");
            testCase.verifyEqual(string(ext), ".gz");
        end

        function isurlReturnsLogicalTrue(testCase)
            p = ana.fs.path("ssh:/host/data");
            testCase.verifyEqual(isurl(p), true);
        end

        function isurlReturnsLogicalFalse(testCase)
            p = ana.fs.path("alpha/beta");
            testCase.verifyEqual(isurl(p), false);
        end

        function emptyPathHasNoLocationQualifier(testCase)
            %EMPTYPATHHASNOLOCATIONQUALIFIER Check predicates with no components.
            p = ana.fs.path.empty();
            testCase.verifyTrue(p.isrelative());
            testCase.verifyFalse(p.isshare());
            testCase.verifyFalse(p.isurl());
            testCase.verifyFalse(p.isalias());
            testCase.verifyEmpty(p.alias());
            testCase.verifyEmpty(p.drive());
        end

        %% Filesystem interaction (isolated; no hard-coded local paths)
        function checksExistingFileAndFolder(testCase)
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture);
            folder = fixture.Folder;
            name = fullfile(folder, 'trial.dat');
            fid = fopen(name, 'w');
            testCase.assertGreaterThan(fid, 0);
            fclose(fid);

            filePath = ana.fs.path(name);
            folderPath = ana.fs.path(folder);
            testCase.verifyTrue(isfile(filePath));
            testCase.verifyFalse(isfolder(filePath));
            testCase.verifyEqual(exist(filePath, 'file'), 2);
            testCase.verifyTrue(isfolder(folderPath));
            testCase.verifyFalse(isfile(folderPath));
            testCase.verifyEqual(exist(folderPath, 'dir'), 7);
        end

        function checksMissingFile(testCase)
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture);
            p = ana.fs.path(fullfile(fixture.Folder, 'missing.dat'));
            testCase.verifyFalse(isfile(p));
            testCase.verifyFalse(isfolder(p));
            testCase.verifyEqual(exist(p, 'file'), 0);
        end

        function locatesAbsolutePathWithoutSearch(testCase)
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture);
        
            name = fullfile(fixture.Folder, 'test.dat');
            fid = fopen(name, 'w');
            testCase.assertGreaterThan(fid, 0);
            fclose(fid);
        
            p = ana.fs.path(name);
            resolved = p.resolve();
        
            testCase.verifyClass(resolved, 'ana.fs.path');
            testCase.verifyEqual(string(resolved), string(p));
        end
        
        function missingAbsolutePathReturnsEmpty(testCase)
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture);
        
            p = ana.fs.path(fullfile(fixture.Folder, 'missing.dat'));
        
            testCase.verifyEmpty(p.resolve());
        end

        function emptyPathCannotBeResolved(testCase)
            %EMPTYPATHCANNOTBERESOLVED An empty path has no filesystem location.
            p = ana.fs.path.empty();
            testCase.verifyEqual(p.resolve(), []);
            testCase.verifyEqual(p.resolve(MustExist=false), []);
            testCase.verifyError(@() +p, "ANA:Path:NoSuchLocation");
        end

        function locatesRelativeFileUsingExplicitSearchPath(testCase)
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture);
            folder = fixture.Folder;
            name = fullfile(folder, 'trial.dat');
            fid = fopen(name, 'w');
            testCase.assertGreaterThan(fid, 0);
            fclose(fid);

            sp = ana.fs.searchpath(folder);
            resolved = resolve(ana.fs.path("trial.dat"), SearchPath=sp);
            testCase.assertClass(resolved, 'ana.fs.path');
            testCase.verifyEqual(string(resolved), string(ana.fs.path(name)));
        end

        function missingFileInExplicitSearchPath(testCase)
            fixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture);
            sp = ana.fs.searchpath(fixture.Folder);
            resolved = resolve(ana.fs.path("does-not-exist.dat"), ...
                SearchPath=sp);
            testCase.verifyEmpty(resolved);
        end
    end
end

function assignParts(p,indices,parts)
    %ASSIGNPARTS   Exercise indexed assignment inside verifyError.
    p(indices) = parts;
end

function deletePartAt(p,index)
    %DELETEPARTAT   Exercise indexed deletion inside verifyError.
    p(index) = [];
end
