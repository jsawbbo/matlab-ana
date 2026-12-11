% Configuration management.
%
% Configuration hierarchy
%   branch      - Organizational branch of a configuration tree.
%   file        - Configuration dictionary with YAML file persistence.
%   hierarchy   - Base class for hierarchical configuration objects.
%
% Configuration data and schemes
%   node        - Package of configuration node classes.
%   scheme      - Configuration scheme and scheme registry.
%   typeid      - Infer the configuration type of a MATLAB value.
%
% Abstract base class
%   common      - Parent and optional scheme association.
%
% Overview
% ========
%
% Configurations in ANA are organized hierarchically and may consist
% of several configuration files. We distinguish between branches and
% data nodes: branches provide the organizational structure, whereas
% nodes represent configuration entries. Both may be hierarchical,
% but only nodes represent configuration data.
%
% A configuration file connects these two parts of the configuration
% system. It is a dictionary node with a navigation index and additional
% functionality for loading and saving its contents. A branch, in
% contrast, associates navigation keys with branches or configuration
% files and does not represent configuration data of its own.
%
% Configuration nodes and files may be constructed and manipulated
% independently of a scheme. Schemes extend this data model with
% declarative constraints, required contents, default values,
% documentation and information for graphical user interfaces.
%
% Navigation hierarchy
% ====================
%
% Branches and configuration files derive from ana.config.hierarchy.
% Their navigation indices are represented by ana.fs.path instances.
% A navigation index identifies a location in the configuration tree,
% not a location in the filesystem.
%
%   /                 Root of the global configuration hierarchy.
%   /ana/storage      Absolute index within the global hierarchy.
%   project/settings  Relative index within an independent hierarchy.
%   ""                Empty index, e.g. an independent root.
%
% The complete index is returned by index(), and its local navigation
% key by key(). The parent() method returns the associated parent object,
% or [] if none. isroot() identifies the absolute root ("/").
%
% The global configuration hierarchy is accessible through the Config
% property of ana.session. Absolute indices identify canonical objects
% in this hierarchy. Relative indices allow independent hierarchies to
% be constructed without involving the global configuration registry.
%
% The intended navigation interface uses dot indexing to retrieve
% subordinate branches or configuration files. Registered schemes
% describe available objects, which are instantiated on demand.
% Enumerating available children is intended not to instantiate them.
%
% Branches and files are handle objects. Accessing a canonical object
% through different navigation expressions is intended to return the
% same live instance, including any unsaved changes. An object must
% be successfully initialized before it is associated with its parent.
%
% Schemes
% =======
%
% Schemes are definitions, distinct from both the runtime configuration
% objects and the YAML files containing their actual values.
% There are three kinds of scheme documents:
%
%   branch      Defines an organizational branch and its metadata.
%   config      Defines a configuration dictionary, its persistence
%               settings and optional user-interface information.
%   type        Defines a reusable configuration data type or structure.
%
% The scheme registry is maintained by ana.config.scheme. Use
% ana.config.scheme.scan() to discover or re-scan scheme definitions.
% A scheme can be constructed from a registered index or from a
% programmatically supplied definition, e.g.:
%
%   sch = ana.config.scheme("/ana/storage");
%   sch = ana.config.scheme(struct(type="numeric"));
%
% A non-root absolute navigation index normally selects its associated
% scheme automatically. Relative and empty indices do not trigger this
% lookup. An explicit Scheme argument permits programmatic association
% of a scheme and bypasses normal scheme selection by index.
%
% The Hierarchy option controls canonical instance lookup in derived
% constructors. Supplying Scheme explicitly or disabling hierarchy
% lookup allows advanced programmatic use; the caller is responsible
% for the consistency of the resulting associations. An explicitly
% supplied scheme may be ignored when a canonical object is returned.
%
% Scheme validity is distinct from documentation and presentation
% quality. The lint() interface is intended for additional checks that
% do not necessarily affect the validity of the scheme. Explicit
% scheme association does not invoke linting.
%
% For the scheme document format, see
% <a href="https://github.com/jsawbbo/matlab-ana/blob/main/scheme/README.md">scheme/README.md</a>.
%
% Configuration data
% ==================
%
% Four fundamental node kinds represent configuration entries:
%
%   leaf        A single value, which may be array-valued.
%   dict        A mapping of named nodes of possibly different kinds.
%   list        A sequence of leaves with a common type constraint.
%   table       A sequence of dictionary nodes (records).
%
% Dot indexing of a dictionary and parenthesis indexing of a list or
% table retrieve subordinate nodes rather than their encapsulated
% values. Use get() or unary plus (+) to retrieve the values, and
% set() or the appropriate indexing syntax to assign contents.
%
% All nodes provide clear() to remove contents, reset() to restore
% initial contents, validate() to check a prospective assignment,
% iscomplete() to check for missing required contents, and dump() to
% serialize contents as YAML. See ana.config.node for details,
% including the distinction between empty values and removal.
%
%   % Construct and manipulate an independent configuration dictionary.
%   cfg = ana.config.node.dict();
%   cfg.gain = 2;
%   cfg.resolution = [512 512];
%   gain = +cfg.gain;
%   data = cfg.get();
%
%   % Construct a leaf with a programmatically supplied scheme.
%   n = ana.config.node.leaf(2, Scheme=struct(type="numeric"));
%
% Persistence
% ===========
%
% Configuration files store actual configuration values as YAML.
% Scheme files, by contrast, describe those values and their structure.
% A configuration dictionary can also exist without a backing file.
%
% The intended file interface separates the navigation index from
% the physical filename (File option). An associated configuration
% scheme may provide the filename through config.file. This allows
% configuration paths to depend on filesystem aliases, e.g. the
% location of the current project.
%
% A missing configuration file and an unresolved filename are distinct
% situations. In the former case, scheme-defined initial contents may
% be used. In the latter, the configuration may not currently be
% available, even though its scheme is registered.
%
% Use save() to persist configuration contents. The node method dump()
% serializes configuration data to a YAML string without saving a file.
%
% Implementation status
% =====================
%
% The branch and file classes are undergoing revision. Canonical
% hierarchy lookup, lazy child creation, child association and the
% File constructor option describe the intended interface; they are
% not yet fully implemented. Scheme linting is currently a skeleton.
% See the individual class documentation for implemented interfaces.
%
% See also: ana.config.node, ana.config.branch, ana.config.file,
%           ana.config.hierarchy, ana.config.scheme, ana.session,
%           ana.file.yaml, ana.fs.path
