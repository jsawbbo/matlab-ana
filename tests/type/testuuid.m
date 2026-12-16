classdef testuuid < matlab.unittest.TestCase
    % Unit tests for ana.type.uuid.

    methods (Test)
        function specialValues(tc)
            a = ana.type.uuid(Version=0);
            tc.verifyEqual(a.Bytes, zeros(1,16,'uint8'));
            tc.verifyEqual(string(string(a)), "00000000-0000-0000-0000-000000000000");
            b = ana.type.uuid(Version=15);
            tc.verifyEqual(b.Bytes, repmat(uint8(255),1,16));
            tc.verifyEqual(string(string(b)), "ffffffff-ffff-ffff-ffff-ffffffffffff");
            tc.verifyRoundTrip(a);
            tc.verifyRoundTrip(b);
        end

        function referenceTimeBased(tc)
            % RFC 9562, Appendix A.1 and A.5.
            a = ana.type.uuid("c232ab00-9414-11ec-b3c8-9f6bdeced846");
            b = ana.type.uuid("1ec9414c-232a-6b00-b3c8-9f6bdeced846");
            expected = uint64(0x1EC9414C232AB00);
            tc.verifyEqual(a.Timestamp, expected);
            tc.verifyEqual(b.Timestamp, expected);
            tc.verifyEqual(a.Node, uint8([159 107 222 206 216 70]));
            tc.verifyEqual(b.Node, a.Node);
            tc.verifyEqual(double(a.Version), 1);
            tc.verifyEqual(double(b.Version), 6);
            tc.verifyRoundTrip(a);
            tc.verifyRoundTrip(b);
        end

        function referenceUnixTime(tc)
            % RFC 9562, Appendix A.6.
            a = ana.type.uuid("017f22e2-79b0-7cc3-98c4-dc0c0c07398f");
            tc.verifyEqual(a.Timestamp, uint64(1645557742000));
            tc.verifyEqual(double(a.Version), 7);
            tc.verifyEmpty(a.Node);
            tc.verifyRoundTrip(a);
        end

        function nameBasedReferenceVectors(tc)
            % RFC 9562, Appendix A.2 and A.4.
            ns = ana.type.uuid("6ba7b810-9dad-11d1-80b4-00c04fd430c8");
            expected = ["5df41881-3aed-3515-88a7-2f4a814cf09e", ...
                        "2ed6657d-e927-568b-95e1-2665a8aea6a2"];
            versions = [3,5];
            for k = 1:numel(versions)
                a = ana.type.uuid(Version=versions(k), Namespace=ns, Name="www.example.com");
                b = ana.type.uuid(Version=versions(k), Namespace=string(ns), Name="www.example.com");
                tc.verifyEqual(string(string(a)), expected(k));
                tc.verifyEqual(a.Bytes, b.Bytes);
                tc.verifyLayout(a, versions(k));
                tc.verifyEmpty(a.Timestamp);
                tc.verifyEmpty(a.Node);
                tc.verifyRoundTrip(a);
            end
        end

        function generatedTimeBased(tc)
            node = uint8([0 17 34 51 68 85]);
            for version = [1,6]
                a = ana.type.uuid(Version=version, Node=node);
                b = ana.type.uuid(Version=version, Node=node);
                tc.verifyLayout(a, version);
                tc.verifyEqual(a.Node, node);
                tc.verifyEqual(a.Bytes(11:16), node);
                tc.verifyGreaterThan(b.Timestamp, a.Timestamp);
                tc.verifyRoundTrip(a);
                tc.verifyRoundTrip(b);
            end
        end

        function generatedRandom(tc)
            a = ana.type.uuid(Version=4);
            b = ana.type.uuid(Version=4);
            tc.verifyLayout(a, 4);
            tc.verifyNotEqual(a.Bytes, b.Bytes);
            tc.verifyEmpty(a.Timestamp);
            tc.verifyEmpty(a.Node);
            tc.verifyRoundTrip(a);
        end

        function generatedUnixTime(tc)
            epoch = datetime(1970,1,1,'TimeZone','UTC');
            before = uint64(floor(seconds(datetime('now','TimeZone','UTC') - epoch)*1e3));
            a = ana.type.uuid(Version=7);
            after = uint64(floor(seconds(datetime('now','TimeZone','UTC') - epoch)*1e3));
            tc.verifyLayout(a, 7);
            tc.verifyGreaterThanOrEqual(a.Timestamp, before);
            tc.verifyLessThanOrEqual(a.Timestamp, after);
            tc.verifyEmpty(a.Node);
            tc.verifyRoundTrip(a);
        end

        function customPayload(tc)
            bytes = repmat(uint8(255),1,16);
            a = ana.type.uuid(Version=8, Bytes=bytes);
            bytes(7) = uint8(143);
            bytes(9) = uint8(191);
            tc.verifyEqual(a.Bytes, bytes);
            tc.verifyLayout(a, 8);
            tc.verifyRoundTrip(a);
        end

        function textualFormat(tc)
            canonical = "c232ab00-9414-11ec-b3c8-9f6bdeced846";
            a = ana.type.uuid(upper(canonical));
            tc.verifyEqual(string(string(a)), canonical);
            invalid = ["", erase(canonical,"-"), canonical+"0", ...
                " "+canonical, canonical+newline, ...
                replace(canonical,"c232","g232"), ...
                replace(canonical,"c232ab00-","c232ab0-0")];
            for k = 1:numel(invalid)
                tc.verifyError(@() ana.type.uuid(invalid(k)), "ANA:UUID:InvalidFormat");
            end
            tc.verifyError(@() ana.type.uuid(''), "ANA:UUID:InvalidFormat");
            tc.verifyError(@() ana.type.uuid([canonical canonical]), "ANA:UUID:InvalidFormat");
        end

        function unsupportedAndInvalidOptions(tc)
            tc.verifyError(@() ana.type.uuid(Version=2), "ANA:UUID:NotSupported");
            tc.verifyError(@() ana.type.uuid(Version=9), "ANA:UUID:InvalidVersion");
            tc.verifyError(@() ana.type.uuid(Version=3), "ANA:UUID:MissingName");
            tc.verifyError(@() ana.type.uuid(Version=5), "ANA:UUID:MissingName");
            tc.verifyError(@() ana.type.uuid(Version=8), "ANA:UUID:InvalidBytes");
        end
    end

    methods (Access=private)
        function verifyLayout(tc, a, version)
            tc.verifyClass(a.Bytes, 'uint8');
            tc.verifySize(a.Bytes, [1 16]);
            tc.verifyEqual(double(a.Version), version);
            tc.verifyEqual(bitshift(a.Bytes(7),-4), uint8(version));
            tc.verifyEqual(bitand(a.Bytes(9),uint8(192)), uint8(128));
        end

        function verifyRoundTrip(tc, a)
            b = ana.type.uuid(string(a));
            tc.verifyEqual(b.Bytes, a.Bytes);
            tc.verifyEqual(double(b.Version), double(a.Version));
            tc.verifyEqual(b.Timestamp, a.Timestamp);
            tc.verifyEqual(b.Node, a.Node);
        end
    end
end
