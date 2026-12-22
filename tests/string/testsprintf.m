classdef testsprintf < matlab.unittest.TestCase
    methods (Test)
        function nativeFormatting(tc)
            tc.verifyEqual(ana.string.sprintf('%d ',1:3),sprintf('%d ',1:3));
            tc.verifyEqual(ana.string.sprintf("%s %g","text",2),sprintf("%s %g","text",2));
            tc.verifyEqual(ana.string.sprintf("%%!"),sprintf("%%!"));
        end

        function formatsException(tc)
            e = MException('ANA:Test:Example','Failure');
            expected = "Failure" + newline + "[ANA:Test:Example]";
            tc.verifyEqual(ana.string.exception2string(e),expected);
            tc.verifyEqual(ana.string.sprintf("%!",e),expected);
            tc.verifyEqual(ana.string.sprintf('%!',e),char(expected));
            tc.verifyEqual(ana.string.sprintf("%s: %! (%d)", "test",e,3), ...
                "test: " + expected + " (3)");
            tc.verifyEqual(ana.string.sprintf("%%! %! %!",e,e), ...
                "%! " + expected + " " + expected);
        end

        function dynamicWidthAndPrecision(tc)
            e = MException('ANA:Test:Example','Failure');
            tc.verifyEqual(ana.string.sprintf("%*.*f %!",8,2,1.25,e), ...
                sprintf("%*.*f ",8,2,1.25) + ana.string.exception2string(e));
        end

        function formatsCauses(tc)
            e = MException('ANA:Test:Outer','Outer');
            cause = MException('ANA:Test:Inner','Inner');
            e = addCause(e,cause);
            tc.verifyEqual(ana.string.exception2string(e), ...
                "Outer" + newline + "[ANA:Test:Outer]" + newline + ...
                "Caused by:" + newline + "Inner" + newline + "[ANA:Test:Inner]");
        end

        function formatsStack(tc)
            try
                error('ANA:Test:Stack','Failure');
            catch e
                text = ana.string.exception2string(e);
                tc.verifyTrue(contains(text,string(e.stack(1).name)));
                tc.verifyTrue(contains(text,"line: " + string(e.stack(1).line)));
                tc.verifyTrue(contains(text,"file: "));
            end
        end

        function rejectsInvalidArguments(tc)
            e = MException('ANA:Test:Example','Failure');
            tc.verifyError(@() ana.string.sprintf("%!",42),'ANA:String:InvalidException');
            tc.verifyError(@() ana.string.sprintf("%d %!",1:3,e),'ANA:String:InvalidFormat');
            tc.verifyError(@() ana.string.sprintf("%! %d",e),'ANA:String:InvalidFormat');
            tc.verifyError(@() ana.string.sprintf("%!",e,1),'ANA:String:InvalidFormat');
        end

        function writerIntegration(tc)
            e = MException('ANA:Test:Example','Failure');
            w = ana.io.writer();
            w.put("error: %!",e).putln(" %%!");
            tc.verifyEqual(string(w),"error: " + ana.string.exception2string(e) + " %!" + newline);
            w.clear();
            w.putln("%!",e);
            tc.verifyEqual(string(w),ana.string.exception2string(e) + newline);
        end
    end
end
