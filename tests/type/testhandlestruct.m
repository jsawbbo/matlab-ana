classdef testhandlestruct < matlab.unittest.TestCase
    %TESTHANDLESTRUCT Test scalar storage and shared struct indexing.

    methods (Test)
        function sharedFields(testCase)
            % Chained assignment creates intermediate fields on the shared handle.
            obj = ana.type.handlestruct();
            other = obj;
            other.newfield.x = 42;
            testCase.verifyEqual(obj.newfield.x, 42);
        end

        function arrayField(testCase)
            % The scalar restriction applies to the container and allows array fields.
            data.items = struct('x', {1, 2});
            obj = ana.type.handlestruct(data);
            testCase.verifyTrue(isscalar(obj));
            testCase.verifyEqual(obj.items, data.items);
        end

        function invalidData(testCase)
            % Reject empty and nonscalar struct arrays as well as nonstructs.
            for input = {struct([]), repmat(struct(), 1, 2), 1}
                testCase.verifyError(@() ana.type.handlestruct(input{1}), ...
                    'ANA:HandleStruct:InvalidData');
            end
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
