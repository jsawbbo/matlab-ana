classdef testcell2struct < matlab.unittest.TestCase
    %TESTCELL2STRUCT   Conversion of YAML sequences of mappings.
    methods (Test)
        function fieldOrderDoesNotMatter(tc)
            %FIELDORDERDOESNOTMATTER   Match values by name and retain shape.
            records = {struct('x',1,'y',2), struct('y',3,'x',4)};
            expected = struct('x',{1,4},'y',{2,3});
            tc.verifyEqual(ana.file.yaml.cell2struct(records), expected);
            tc.verifyEqual(ana.file.yaml.parse("[{x: 1, y: 2}, {y: 3, x: 4}]"), expected(:));
        end

        function incompatibleRecordsStayInCells(tc)
            %INCOMPATIBLERECORDSSTAYINCELLS   Preserve mixed sequences.
            a = struct('x',1);
            tc.verifyEqual(ana.file.yaml.parse("[{x: 1}, {y: 2}]"), {a; struct('y',2)});
            tc.verifyEqual(ana.file.yaml.parse("[{x: 1}, 2]"), {a; 2});
            tc.verifyEqual(ana.file.yaml.parse("[{x: 1}]",ConvertToArray=false), {a});
        end

        function nestedSequencesRetainDimensions(tc)
            %NESTEDSEQUENCESRETAINDIMENSIONS   Stack only equal-sized sequences.
            data = ana.file.yaml.parse("[[{x: 1}, {x: 2}], [{x: 3}, {x: 4}]]");
            tc.verifyEqual(data, struct('x',{1,2;3,4}));
            data = ana.file.yaml.parse("[[{x: 1}], [{x: 2}, {x: 3}]]");
            tc.verifyEqual(data, {struct('x',1); struct('x',{2;3})});
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
