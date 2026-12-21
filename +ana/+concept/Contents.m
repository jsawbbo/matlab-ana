% Reusable programming concepts.
%
% Abstract base classes
%   dot        - Struct-like access to named content.
%   paren      - Parentheses indexing, assignment and deletion.
%   singleton  - Shared instance of a handle class.
%
% Functions
%   root       - Follow parent links to the root of a tree.
%
% Custom indexing
% ===============
%
% Both dot and paren support value and handle classes. A container can
% inherit from both to provide named and positional access. The derived
% class defines how to retrieve and store its contents.
%
% Chained assignment retrieves the selected value, modifies it and writes
% it back through the corresponding setter. With dot indexing, intermediate
% fields must already exist.
%
% See also ana.concept.dot, ana.concept.paren, ana.concept.singleton,
%          ana.concept.root, ana.concept.serialize
