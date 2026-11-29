classdef testobject < matlab.unittest.TestCase
    %TESTOBJECT  In-memory get()/set() round trips for ana.config.object.
    %
    % Install as tests/config/testobject.m.
    % No real configuration files, session state, aliases or GUI.
    % A value snapshot is expected to survive set(get()), including nested
    % dictionaries, tables, lists, and leaves. The tree is schema-backed.
    %
    % NOTE: These tests intentionally do not assert that existing child
    % *handles* survive set(struct). Currently dict.set(struct) calls
    % initialize(), which replaces them. This is a distinct contract.

    methods (Test)
    end

    methods (Static, Access=private)
    end
end
