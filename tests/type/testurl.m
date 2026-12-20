classdef testurl < matlab.unittest.TestCase
    %TESTURL Unit tests for ana.type.url.
    % Run with: runtests('testurl')

    properties (TestParameter)
        textType = {'char', 'string'};
    end

    methods (Test)
        function emptyConstructor(testCase)
            u = ana.type.url();
            testCase.verifyClass(u, 'ana.type.url');
            testCase.verifyEqual(string(u), "");
            testCase.verifyEmpty(u.Scheme);
            testCase.verifyEmpty(u.Host);
            testCase.verifyEqual(string(u.Path), "");
        end

        function ordinaryPath(testCase, textType)
            u = ana.type.url(feval(textType, "relative/to/file.dat"));
            testCase.verifyEmpty(u.Scheme);
            testCase.verifyEmpty(u.Host);
            testCase.verifyEqual(string(u.Path), "relative/to/file.dat");
            testCase.verifyEqual(string(u), "relative/to/file.dat");
        end

        function windowsDriveIsNotScheme(testCase, textType)
            u = ana.type.url(feval(textType, "C:\data\file.dat"));
            testCase.verifyEmpty(u.Scheme);
            testCase.verifyEqual(string(u.Path), "C:\data\file.dat");
            testCase.verifyEqual(string(u), "C:\data\file.dat");
        end

        function urlWithHostAndPath(testCase, textType)
            u = ana.type.url(feval(textType, "https://example.org/data/file.dat"));
            testCase.verifyEqual(string(u.Scheme), "https");
            testCase.verifyEqual(string(u.Host), "example.org");
            testCase.verifyEmpty(u.Userinfo);
            testCase.verifyEmpty(u.Port);
            testCase.verifyEqual(string(u.Path), "data/file.dat");
            testCase.verifyEqual(string(u), "https://example.org/data/file.dat");
        end

        function urlWithAuthorityOnly(testCase, textType)
            u = ana.type.url(feval(textType, "https://example.org"));
            testCase.verifyEqual(string(u.Host), "example.org");
            testCase.verifyEqual(string(u), "https://example.org");
        end

        function urlWithUserinfoAndPort(testCase, textType)
            u = ana.type.url(feval(textType, "ftp://user:secret@example.org:2121/archive"));
            testCase.verifyEqual(string(u.Scheme), "ftp");
            testCase.verifyEqual(string(u.Userinfo), "user:secret");
            testCase.verifyEqual(string(u.Host), "example.org");
            testCase.verifyEqual(u.Port, 2121);
            testCase.verifyEqual(string(u.Path), "archive");
            testCase.verifyEqual(string(u), "ftp://user:secret@example.org:2121/archive");
        end

        function schemeWithoutAuthority(testCase, textType)
            u = ana.type.url(feval(textType, "file:/tmp/data.bin"));
            testCase.verifyEqual(string(u.Scheme), "file");
            testCase.verifyEmpty(u.Host);
            testCase.verifyEqual(string(u.Path), "/tmp/data.bin");
            testCase.verifyEqual(string(u), "file:/tmp/data.bin");
        end

        function pathSeparatorsAreCanonicalizedInUrl(testCase, textType)
            u = ana.type.url(feval(textType, "file:/tmp\\folder\\data.bin"));
            testCase.verifyEqual(string(u.Path), "/tmp/folder/data.bin");
            testCase.verifyEqual(string(u), "file:/tmp/folder/data.bin");
        end

        function uncShare(testCase, textType)
            u = ana.type.url(feval(textType, "\\server\folder\file.dat"));
            testCase.verifyEqual(string(u.Scheme), "share");
            testCase.verifyEqual(string(u.Host), "server");
            testCase.verifyEqual(string(u.Path), "folder/file.dat");
            testCase.verifyEqual(string(u), "share://server/folder/file.dat");
        end

        function roundTrip(testCase)
            original = "https://user@example.org:8080/a/b";
            u = ana.type.url(original);
            v = ana.type.url(string(u));
            testCase.verifyEqual(string(v), original);
            testCase.verifyEqual(string(v.Scheme), string(u.Scheme));
            testCase.verifyEqual(string(v.Host), string(u.Host));
            testCase.verifyEqual(v.Port, u.Port);
            testCase.verifyEqual(string(v.Path), string(u.Path));
        end

        function query(testCase, textType)
            original = "https://example.org/a?q=1&name=a%20b";
            u = ana.type.url(feval(textType, original));
            testCase.verifyEqual(string(u.Path), "a");
            testCase.verifyEqual(string(u.Query), "q=1&name=a%20b");
            testCase.verifyFalse(ana.string.hastext(u.Fragment));
            testCase.verifyEqual(string(u), original);
        end

        function fragment(testCase, textType)
            original = "https://example.org/a#section";
            u = ana.type.url(feval(textType, original));
            testCase.verifyEqual(string(u.Path), "a");
            testCase.verifyFalse(ana.string.hastext(u.Query));
            testCase.verifyEqual(string(u.Fragment), "section");
            testCase.verifyEqual(string(u), original);
        end

        function queryAndFragment(testCase, textType)
            original = "https://user@example.org:8080/a/b?q=1#section";
            u = ana.type.url(feval(textType, original));
            testCase.verifyEqual(string(u.Scheme), "https");
            testCase.verifyEqual(string(u.Userinfo), "user");
            testCase.verifyEqual(string(u.Host), "example.org");
            testCase.verifyEqual(u.Port, 8080);
            testCase.verifyEqual(string(u.Path), "a/b");
            testCase.verifyEqual(string(u.Query), "q=1");
            testCase.verifyEqual(string(u.Fragment), "section");
            testCase.verifyEqual(string(u), original);
            v = ana.type.url(string(u));
            testCase.verifyEqual(v, u);
        end

        function absolutePath(testCase, textType)
            for original = ["/a/path", "/"]
                u = ana.type.url(feval(textType, original));
                testCase.verifyEmpty(u.Scheme);
                testCase.verifyEmpty(u.Host);
                testCase.verifyEqual(string(u.Path), original);
                testCase.verifyEqual(string(u), original);
            end
        end

        function emptyText(testCase, textType)
            u = ana.type.url(feval(textType, ""));
            testCase.verifyEmpty(u.Scheme);
            testCase.verifyEqual(string(u), "");
        end

        function emptyAuthority(testCase, textType)
            u = ana.type.url(feval(textType, "file:///a/path"));
            testCase.verifyEqual(string(u.Scheme), "file");
            testCase.verifyFalse(ana.string.hastext(u.Host));
            testCase.verifyEqual(string(u.Path), "/a/path");
            testCase.verifyEqual(string(u), "file:/a/path");
        end

        function queryWithoutPath(testCase, textType)
            u = ana.type.url(feval(textType, "https://example.org?q=1"));
            testCase.verifyEqual(string(u.Host), "example.org");
            testCase.verifyFalse(ana.string.hastext(u.Path));
            testCase.verifyEqual(string(u.Query), "q=1");
        end

        function fragmentWithoutPath(testCase, textType)
            u = ana.type.url(feval(textType, "https://example.org#section"));
            testCase.verifyEqual(string(u.Host), "example.org");
            testCase.verifyFalse(ana.string.hastext(u.Path));
            testCase.verifyEqual(string(u.Fragment), "section");
        end

        function filesystemPath(testCase)
            p = ana.fs.path("/a/path");
            u = ana.type.url(p);
            testCase.verifyEqual(string(u.Scheme), "file");
            testCase.verifyEqual(string(u.Path), string(p));
            testCase.verifyTrue(ana.fs.path(u) == p);
        end

        function forwardSlashShare(testCase, textType)
            u = ana.type.url(feval(textType, "//server/folder/file.dat"));
            testCase.verifyEqual(string(u.Scheme), "share");
            testCase.verifyEqual(string(u.Host), "server");
            testCase.verifyEqual(string(u.Path), "folder/file.dat");
            testCase.verifyEqual(string(u), "share://server/folder/file.dat");
        end

        function invalidInputType(testCase)
            % The constructor explicitly rejects non-text, non-path inputs.
            testCase.verifyError(@() ana.type.url(struct('a', 1)), ...
                'MATLAB:assertion:failed');
        end
    end
end
