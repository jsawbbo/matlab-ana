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
% or [] if none. isroot() identifies the root.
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
% A scheme identity is its path relative to the scheme directory,
% with a leading slash and without the filename extension.
% Its declared index is independent of its identity. Only explicitly
% declared absolute indices participate in the session hierarchy.
% Matching identity and index is recommended, not required.
%
%   sch = ana.config.scheme.load("/ana/storage");
%   [tf,identity] = ana.config.scheme.has("/ana/storage");
%   names = ana.config.scheme.fields("/ana");
%   sch = ana.config.scheme(struct(type="numeric"));
%
% load() resolves identity; has() and fields() query the navigation
% index. scan() writes internal/schemes.yml and internal/index.yml.
% Branches use the index to discover children on demand. The hierarchy
% base class does not resolve schemes by index.
%
% The Hierarchy option controls canonical instance lookup. Internal
% lazy construction disables lookup to avoid recursion.
%
% Scheme validity is distinct from documentation and presentation
% quality. The lint() interface is intended for additional checks that
% do not necessarily affect the validity of the scheme. Explicit
% scheme association does not invoke linting.
%
% Scheme documentation
% ====================
%
% Scheme metadata uses title, brief and detail. The title is the
% human-readable name, the brief is a standalone short description,
% and the detail is supplementary Markdown documentation.
%
%   sch = ana.config.scheme.load("/ana/storage");
%   name = sch.title();
%   brief = sch.brief();
%   wr = ana.io.writer();
%   sch.describe(wr, Recursive=true, Detail=true, Format="html");
%   html = string(wr);
%
% describe() writes Markdown (default), plain text or an HTML fragment
% to the supplied writer. Recursive traversal and supplementary detail
% are independent options. Rendering is independent of GUI styling.
%
% Configuration serialization uses plain-text scheme documentation
% as YAML comments. Tables and catalogs are documented recursively
% once at the containing entry, not for each individual record.
% Re-scan scheme metadata after modifying the scheme files.
%
% For the scheme document format, see
% <a href="https://github.com/jsawbbo/matlab-ana/blob/main/scheme/README.md">scheme/README.md</a>.
%
% Configuration data
% ==================
%
% Five fundamental node kinds represent configuration entries:
%
%   leaf        A single value, which may be array-valued.
%   dict        A mapping of named nodes of possibly different kinds.
%   list        A sequence of leaves with a common type constraint.
%   table       A sequence of dictionary nodes (records).
%   catalog     A string-keyed mapping of records.
%
% Dot indexing of a dictionary and parenthesis indexing of a list or
% table (or string-keyed parenthesis indexing of a catalog) retrieve subordinate nodes rather than their encapsulated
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
% A file can be opened by scheme identity or by physical filename:
%
%   cfg = ana.config.file("/ana/storage");
%   cfg = ana.config.file(Scheme="/ana/storage");
%   cfg = ana.config.file(File=filename);
%
% File= discovers the scheme from the file header, if present, and
% creates an independent object. Without a header it opens an untyped
% dictionary. File= and Scheme= may be combined only when the supplied
% scheme has no declared index. A scheme may specify its filename
% through config.file, including filesystem aliases.
%
% Registered scheme files are referenced by a configuration header:
%
%   scheme: urn:ana:scheme#/ana/storage
%   version: "1.0"
%
% The fragment is the scheme identity, not its navigation index.
% Configuration values follow directly as a flat YAML mapping.
%
% A missing configuration file and an unresolved filename are distinct
% situations. In the former case, scheme-defined initial contents may
% be used. In the latter, the configuration may not currently be
% available, even though its scheme is registered.
%
% Use save() to persist configuration contents. The node method dump()
% serializes configuration data to a YAML string without saving a file.
%
% Scheme linting is still incomplete. See the individual classes
% for details of their interfaces.
%
% See also: ana.config.node, ana.config.branch, ana.config.file,
%           ana.config.hierarchy, ana.config.scheme, ana.session,
%           ana.file.yaml, ana.fs.path
