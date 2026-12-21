% General-purpose data types.
%
% Containers
%   dict           - Dictionary with struct-like access to named values.
%   handlestruct   - Scalar struct with reference semantics.
%   node           - Tree node with attributes.
%
% Time, identifiers and versions
%   datetime       - Date and time with ISO 8601 text and UTC storage.
%   url            - Parse and represent URLs and filesystem locations.
%   urn            - Parse and represent Uniform Resource Names.
%   uuid           - Generate and represent universally unique identifiers.
%   version        - Represent and compare version numbers.
%
% Functions
%   describe       - Return a compact text description of a value.
%   display        - Display an object with its variable name.
%   isequal        - Compare values, treating scalar structs and dictionaries
%                    as mappings independent of key order.
%
% Assigning [] to a field of an ana.type.dict removes the key. An
% ana.type.handlestruct stores [] as the field value. Assigning a
% handlestruct to another variable shares the same underlying struct.
