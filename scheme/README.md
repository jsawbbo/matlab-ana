# Schemes

Configurations in ANA (see ``ana.config``) are organized hierarchically as trees and may
consist of several configuration files. We distinguish between branches and data nodes:
branches provide the organizational structure, whereas nodes represent configuration entries.
Both may be hierarchical, but only nodes represent configuration data.

The configuration system operates independently of schemes. Configuration nodes and files
can be constructed and manipulated programmatically without an associated scheme.
Schemes extend this data model with declarative semantics, such as type and structural
constraints, validation rules, required contents, default values, documentation and
(graphical) user-interface integration.

*Note*:
Throughout this document, optional scheme entries are denoted by ``[key]``.

## Format

### Overview

A scheme file begins with the following header:

    scheme: urn:ana:scheme:1.0
    version: "<version-string>"
    [index]: <navigation-index>

The `scheme` URN identifies the scheme document format; `version` identifies the
version of the individual definition.

A scheme's **identity** is its path relative to the scheme directory, with a
leading slash and without the filename extension. For example,
`scheme/ana/storage.yml` has identity `/ana/storage`.

The optional **index** specifies placement in the configuration hierarchy.
Only explicitly declared absolute indices participate in the session hierarchy.
Relative indices describe independent hierarchies; an omitted index does not
imply placement. Matching the index to the scheme identity is recommended,
not required. Type schemes do not participate in the navigation hierarchy.

The physical configuration filename is a third, independent concept.
Use `ana.config.scheme.load(identity)` to load a definition and
`[tf, identity] = ana.config.scheme.has(index)` to resolve a navigation index.
`ana.config.scheme.scan()` generates the internal scheme catalog
(`internal/schemes.yml`) and hierarchical index (`internal/index.yml`).

It is followed by the body that depends on the kind of the scheme, which is either a
1. ``configuration scheme`` - defining a persistent configuration based on a particular structure,
2. ``branch scheme`` - defining an organizational branch in the scheme hierarchy, without describing data, or
3. ``type scheme`` - defining a reusable data structure, including validation rules.

#### Branch schemes

The minimal body of a branch scheme is

    meta:
        label: <label>
        [description]: |
            <long description>
        [order]: <integer>
        [available]: <availability-function>

The ``meta`` information — as with any node in the scheme — is used for display purposes.

Note: A branch scheme may not describe configuration data. The ``type`` field, present in the other scheme
formats, must not be used.

#### Type schemes

Type schemes follow the same semantics as the content (see below). The format is

    type: <data-type>
    meta:
        <meta-information>
    [content]:
        <content-definition>

For further information, see [Node format](#node-format) below.

#### Configuration schemes

Configuration schemes refer to an actual configuration file. In addition to the content (see below), the top-level definition also
contains the ``config`` entry:

    [type]: dict
    meta:
        <meta-information>
    config:
        [file]: <config-file>
        [ui]:
            <user-interface-definition>
    [content]:
        <content-definition>

The ``config.file`` entry sets the filename. By default it is created from the declared index under the default
configuration save path (see ``ana.os.paths()``). Project configurations may instead use a settings path within
the project tree, for example "{project}/settings/config.yml".

The optional `config.ui` names a configuration page component, for example
`ana.config.component.storage`. If no dedicated component is provided, a generic
editor is used.

#### Configuration files

A configuration file associated with a registered scheme contains a flat mapping:

    scheme: urn:ana:scheme#/ana/storage
    version: "1.0"
    searchpath: []

The URN fragment identifies the scheme, not its navigation index. The version
must match the scheme definition. Configuration values appear directly at the
top level, without a wrapper named after the navigation key. The header keys
`scheme` and `version` are reserved in configuration schemes.

Open a configuration by scheme identity using `ana.config.file(identity)` or
`ana.config.file(Scheme=identity)`. Alternatively, `ana.config.file(File=filename)`
discovers the scheme from the header, if present, or opens an untyped mapping.
Direct file discovery creates an independent object, even for an indexed scheme.
An explicit File and Scheme combination is permitted only for a scheme without
a declared index. Anonymous mappings without a scheme header are stored directly.
Use `save()` to write the file and `dump()` to serialize only its contents.

### Node format

A named configuration node is described under ``content`` as:

    -   key: <node-key>
        type: <node-type>
        meta:
            <meta information...>
        [content]:
            <content definition>

The ``node key`` is a single word. Both navigation paths and node keys appear in the configuration
(see e.g. ``ana.config.file``) as structure-like keys. It is recommended to use MATLAB identifiers.

A dictionary child may declare ``aliases`` as a list of alternate keys accepted
for lookup and assignment. Aliases should be unique within the dictionary and
distinct from its keys. Returned mappings and saved files use the canonical ``key``.

#### Node kinds and value types

The **node kind** determines how configuration data are organized, whereas the **value type**
describes the data represented by a leaf or the entries of a list.

There are five fundamental node kinds:

- **leaf** (``ana.config.node.leaf``): a terminal node representing a single configuration
  value, which may be array-valued where appropriate.
- **dict** (``ana.config.node.dict``): a mapping of unique keys to subordinate nodes, which
  may be of different node kinds and value types.
- **list** (``ana.config.node.list``): an ordered sequence of leaves subject to a common
  element type constraint.
- **table** (``ana.config.node.table``): an ordered sequence of dictionaries conforming
  to a common record definition;
- **catalog** (``ana.config.node.catalog``): a mapping of unique string keys to
  dictionaries conforming to a common record definition.

A scheme defines the node kind and, where applicable, the value or element type.
For leaf nodes, the ``type`` field specifies the value type directly.

In the absence of a scheme or an explicitly declared type, leaves may hold any supported
configuration value, and the value type may change upon assignment. Lists likewise
default to an unrestricted element type (``*``). A type can be specified programmatically
using the ``Type`` constructor option; an associated scheme takes precedence.
The declared type is a constraint on the contents, independent of the current value,
and is retained when the contents are cleared or reset.

#### Dictionaries, tables and catalogs

For **dict**, **table** and **catalog**, ``content`` is a list of named node definitions:

    -   key: "key-name"
        type: dict
        meta:
            <meta information...>
        content:
        -   key: "child-key"
            type: <type-of-entry>
            meta:
                <meta information...>
            [content]:
                <content definition>
        ...

For a dictionary, the definitions describe the individual entries. For a table or catalog,
the same definitions describe the common structure of each record. Tables use
positional indices; catalogs use string keys and serialize as YAML mappings.

#### Lists

A **list** has a single, unnamed element definition under ``content``:

    -   key: "key-name"
        type: list
        meta:
            <meta information...>
        content:
            type: <leaf-type>
            meta:
                <meta information...>

This is a scalar definition, not a sequence of node definitions. It specifies the common
element type and any additional constraints on individual entries. The outer ``meta``
describes the list itself; the inner ``meta`` describes its entries.

Individual entries are represented by leaves. Dictionaries, tables and nested lists
are not supported as list entries. The values of the leaves may themselves be array-valued
where permitted by their value type.

Unlike an array-valued leaf, a list allows its individual entries to be accessed,
assigned and removed independently. When assigning list contents programmatically,
a numeric, logical or string vector represents a sequence of individual values.
A cell array can also be used and permits array-valued entries, e.g.
``{[1,2], [3,4]}``.

For example, a list of file extensions may be defined as:

    -   key: extensions
        type: list
        meta:
            label: File extensions
        content:
            type: string

with the corresponding configuration:

    extensions:
    -   tif
    -   tiff

A list of search paths can be defined similarly, using ``path`` as its element type.

#### Leaves

**Leaf nodes** are described by

    -   key: "key-name"
        type: <leaf-type>
        meta:
            <meta information...>

Supported leaf types include:

- **logical** (``true`` or ``false``),
- **integral** (integer values),
- **numeric** (floating-point values),
- **string** (a single textual value, supplied as a scalar string or character vector),
- **datetime** (see ``ana.type.datetime``),
- **path** (see ``ana.fs.path``),
- **url** (see ``ana.type.url``),
- **urn** (see ``ana.type.urn``), and
- **uuid** (see ``ana.type.uuid``).

See ``ana.config.typeid`` for the identification of MATLAB value types.
In particular, MATLAB integer classes are distinguished from other numeric classes.

For declared types ``datetime``, ``path``, ``url``, ``urn`` and ``uuid``, validation
normalizes compatible external representations to the corresponding MATLAB classes.
This applies to individual leaves and entries of typed lists, including leaves in
table records. The third output of ``validate()`` is the normalized value;
``set()`` stores that value and ``get()`` returns it. Validation alone does not
modify the node. Object-valued leaves are serialized as text in YAML.
An unset value (``[]``) is not converted into a typed value, in particular not
into a Nil UUID.

Only numeric, integral and logical values may be array-valued. Other types represent
single values. A leaf need not be a MATLAB scalar: a numeric vector or matrix may
represent a single meaningful configuration value, such as image dimensions or
a transformation matrix.

For example, the following configuration entry may be represented by a numeric leaf:

    transform:
    -   -   1.0
        -   0.0
    -   -   0.0
        -   1.0

The YAML parser (``ana.file.yaml.parse``) already consolidates suitable numeric
sequences into MATLAB arrays or matrices. Consequently, a YAML sequence does not
necessarily represent an ANA list node. The scheme provides the additional
interpretation where the serialized representation alone is ambiguous.

#### Assignment and empty contents

The programmatic configuration API distinguishes between three operations:

- ``set()`` assigns contents, subject to the constraints of the receiving node.
- ``clear()`` removes contents without restoring defaults. For container nodes,
  individual entries may also be removed.
- ``reset()`` restores contents according to the associated scheme. Without a
  scheme, it is equivalent to ``clear()``.

Assignment to an existing dictionary key does not change the kind of its subordinate
node. Validation of the key is the responsibility of the dictionary; validation
of the assigned value is the responsibility of the subordinate node.

Assigning a complete mapping or sequence replaces the contents of the receiving
dictionary or list, respectively. Assigning individual entries leaves other entries
unchanged.

YAML distinguishes between null values, empty mappings and empty sequences:

    unspecified:
    emptydict: {}
    emptylist: []

A null value (also written as ``null``) is represented by ``[]`` in MATLAB.
For a dictionary or list, ``set([])`` is interpreted as the absence of an assignment
and leaves the current contents unchanged. This allows an empty entry in a handwritten
configuration file to be accepted without explicitly replacing the contents of an
already constructed node.

By contrast, assigning an empty mapping (``struct()`` or an empty ``ana.type.dict``)
or an empty sequence (``{}`` in MATLAB) replaces the corresponding contents with an
empty collection. Empty values assigned to leaves are subject to validation.

When serializing empty containers, use an explicit YAML empty mapping (``{}``) or
empty sequence (``[]``) rather than a null value, so that their kind is not lost
during serialization.

### Imported types

Common node types may also be defined in "type schemes" (see above). They can be imported using

    -   key: "key-name"
        import: <scheme-path>
        [meta]:
            <meta information...>

Note:
- type, content, and meta.rules cannot be overridden.
- meta.label, meta.description, meta.order, and meta.default can be overridden.
- Imported schemes never cause configuration files to be loaded.

### Meta-information

#### General

The ``meta`` field has the following format:

        meta:
            label: <short-label>
            description: >
                <long-description>
            [order]: <integer>
            ...

The label and description are used for presentation and documentation. Descriptions
may contain Markdown. Use YAML folded scalars (`>`) for prose and literal scalars
(`|`) where line breaks matter. In folded prose, two empty source lines preserve
one empty line between paragraphs. Configuration
file comments are generated from the associated scheme during serialization.
The scheme is optional; the node contents do not depend on these comments.

Default values can be assigned with

            default: <value>

or

            default:
                matlab: |
                    <script>

The absence of a default definition is distinct from an explicitly defined empty
default or a dynamic default that evaluates to an empty value. A defined default
is an assignment and must satisfy the applicable validation rules. In the absence
of a default, a leaf is cleared on reset.

TODO:
- Distinguish an absent default from an empty default in the programmatic scheme
  interface (including dynamically evaluated defaults).
- Support scheme-defined default entries for lists. The list default describes
  the sequence as a whole; the element definition describes individual entries.

- Allow importing YAML to populate a whole configuration (e.g. the roles in a project).
  Possible format:

        default:
            [matlab]: |
                <script>
            [import]: <yaml-file>
            [value]: <default-value>

- Future dynamic default providers may include ``python`` and ``system`` (external executables).

#### Presentation order

The optional ``order`` entry in ``meta`` specifies the presentation order of
configuration nodes and branches relative to their siblings. It is a finite
integer and defaults to ``0``.

- Positive values place entries before the alphabetically ordered entries.
  They are sorted in ascending order, with ``1`` having the highest priority.
- Zero (or an omitted ``order``) places entries in the alphabetically ordered
  middle group.
- Negative values place entries after the alphabetically ordered entries.
  They are sorted in ascending order, with ``-1`` appearing last in this group.

Entries with identical orders are sorted alphabetically. Gaps and duplicate
orders are permitted: the values express relative priorities, not absolute
positions.

For example:

| Label | ``order`` |
| --- | ---: |
| Overview | 1 |
| General | 2 |
| Acquisition | 0 |
| Equipment | 0 |
| Participants | 0 |
| Storage | 0 |
| Advanced | -2 |
| Notes | -1 |

The order is local to each group of siblings and is exclusively a presentation
property. It does not affect configuration contents, indexing, validation,
serialization or the order of entries in list and table values.

#### Rules for validation

The general format for validation rules is:

            rules:
                required: <boolean>
                <type-dependent rules>

The ``required`` entry is optional and ``false`` by default.

Validation and completeness are distinct concepts. ``validate()`` checks a prospective
assignment without modifying the node; ``iscomplete()`` checks whether the required
contents are present according to the associated scheme. A node without a scheme
has no scheme-defined requirements of its own. For container nodes, completeness
also depends on the subordinate nodes.

For a required leaf, the unset value ``[]`` indicates missing contents. Other empty
values, such as an empty string, are not considered missing merely because they are
empty; their admissibility is governed by the validation rules.

A required list must contain at least one entry. Individual entries may have their
own requirements as specified in the element definition.

For dictionaries, ``required`` has no meaning for the dictionary itself. Completeness
is determined by the requirements of its subordinate nodes.

TODO:
- Include required but absent scheme-defined dictionary entries in completeness
  checking.

For type-dependent rules, see ``ana.config.node.validate`` for further information.

#### Visibility

The optional `available` entry specifies a MATLAB function that
determines whether a configuration node or branch is to be displayed
in the configuration UI.

The function returns two values:

    [available,alt]

- `available`: Logical value indicating whether the branch is available.
- `alt`: The alternative representation for UIs. This may be either a string or a UI component.

This allows the configuration UI to account for context-dependent
availability of configuration options. For example, project-specific
settings may only be available when a project is loaded, or camera
settings when a compatible camera is connected.

Rather than silently hiding unavailable configuration options, the
alternative content informs the user about the circumstances under
which these options become available.

Availability also governs lazy access to registered branches and configuration
files. It does not change the validation rules or serialized data.

TODO:
- Allow `alt` to specify a UI component instead of a descriptive
  string, enabling interactive alternative content.
