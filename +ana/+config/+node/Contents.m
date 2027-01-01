% Configuration nodes.
%
% Concrete node classes
%   leaf       - A single configuration value.
%   dict       - A mapping of named configuration nodes.
%   list       - An ordered sequence of leaves.
%   table      - An ordered sequence of dictionary nodes (records).
%   catalog    - A string-keyed mapping of records.
%
% Validation
%   validate   - Evaluate type-dependent scheme rules.
%
% Abstract base classes
%   base       - Common interface of configuration nodes.
%   sequence   - Common implementation of sequential container nodes.
%
% Overview
% ========
%
% Configuration nodes represent entries in a configuration. Unlike branches
% (ana.config.branch), which provide organizational structure, nodes
% represent configuration data. Container nodes may themselves contain
% subordinate nodes, forming a hierarchy of configuration entries.
%
% A leaf represents a single, semantically meaningful value, which need
% not be scalar. For example, a numeric array may constitute one leaf.
% A list, in contrast, represents a sequence of individually accessible
% values, subject to a common element type constraint. A table represents
% a sequence of records, which may conform to a common structural
% definition. A catalog uses string keys instead of positional indices
% to address records with a common definition. A dictionary may contain
% nodes of different kinds.
%
% Schemes
% =======
%
% Nodes may be constructed and manipulated independently of a scheme.
% An associated scheme defines additional constraints on the contents
% and structure of a node, required entries, default values and
% documentation.
%
% The Scheme name-value argument associates a scheme with a node.
% Without a scheme, the Type argument of leaf and list may be used to
% constrain the value or element type, respectively. Supported value
% types are identified by ana.config.typeid.
%
% Common interface
% ================
%
%   get()           Return the contents as MATLAB values.
%   set(...)        Assign contents from MATLAB values.
%   clear(...)      Remove contents without restoring defaults.
%   reset()         Restore scheme-defined initial contents, where
%                   supported; otherwise clear the contents.
%   validate(...)   Check a prospective assignment without modifying
%                   the node. The argument depends on the node kind.
%   iscomplete()    Check for missing scheme-required contents.
%   dump()          Serialize the contents to a YAML string.
%   parent()        Return the parent object, or [] if none.
%   hasscheme()     Check whether a scheme is associated with the node.
%   getscheme()     Return the associated scheme, or [] if none.
%
% The unary plus operator (+) is shorthand for get(). Use
% dump(Comment=true) to include scheme-derived comments in YAML output.
%
% Validation and completeness are distinct: a node may accept valid
% values and still lack required configuration entries.
% Shape rules constrain scalar, vector or matrix values of logical,
% integral, numeric and quantity leaves. A quantity's shape refers to
% its numerical contents; its unit rule checks dimensional equivalence.
% See scheme/README.md and ana.config.node.validate.
%
% Indexing and assignment
% =======================
%
% Dictionary nodes provide dot indexing by key. Lists and tables
% provide parenthesis indexing by position; catalogs use parenthesis
% indexing by string key. Indexing retrieves the
% subordinate nodes themselves, whereas get() retrieves their values.
% A single list or table entry returns a node; a multiple or empty
% selection returns a cell array of nodes.
%
% Nodes are handle objects. Assigning to an existing dictionary key or
% sequence position generally modifies the existing subordinate node.
% To change the kind of node associated with a dictionary key, remove
% that entry first.
%
% Use clear(key) for dictionaries or clear(index) for lists and tables
% (or clear(key) for catalogs) to remove individual entries. Parenthesis assignment of [] removes
% entries from lists, tables and catalogs.
%
% Assignment of [] through set() is not a removal operation. For a leaf,
% it is an empty value, subject to validation. For container nodes,
% set([]) leaves the contents unchanged. An explicit empty mapping or
% sequence replaces the contents with an empty container.
%
% Examples
% ========
%
%   % A single array-valued configuration entry.
%   n = ana.config.node.leaf([512 512]);
%   resolution = n.get();
%
%   % A heterogeneous mapping.
%   d = ana.config.node.dict();
%   d.gain = 2;
%   d.name = "camera";
%   gain = +d.gain;
%   d.gain.set(3);
%   data = d.get();
%
%   % A sequence of individually accessible values.
%   l = ana.config.node.list(Type="string");
%   l.set({"green","red"});
%   l(2) = "blue";
%
%   % A sequence of records.
%   t = ana.config.node.table();
%   t.set({struct(name="camera",rate=30)});
%   record = t(1);
%   record.rate = 60;
%
% Limitations
% ===========
%
% Chained indexing may not be fully supported, particularly for methods
% returning multiple output arguments.
%
% Instead of
%   [a,b] = obj.key.method(...);
% or
%   [a,b] = obj(1).method(...);
%
% retrieve the node first:
%   node = obj.key;
% or
%   node = obj(1);
% followed by
%   [a,b] = node.method(...);
%
% This avoids limitations of the custom indexing implementation.
%
% See also: ana.config.scheme, ana.config.typeid, ana.config.node.base
