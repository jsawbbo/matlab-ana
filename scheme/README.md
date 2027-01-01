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
The internal scheme catalog (`internal/schemes.yml`) and hierarchical index
(`internal/index.yml`) link scheme identities to their definitions and navigation
indices. See `ana.config.scheme`.

It is followed by the body that depends on the kind of the scheme, which is either a
1. ``configuration scheme`` - defining a persistent configuration based on a particular structure,
2. ``branch scheme`` - defining an organizational branch in the scheme hierarchy, without describing data, or
3. ``type scheme`` - defining a reusable data structure, including validation rules.

#### Branch schemes

The minimal body of a branch scheme is

    meta:
        [title]: <title>
        [brief]: <brief description>
        [detail]: |
            <supplementary documentation>
        [order]: <integer>
        [available]: <availability-function>

The ``meta`` information describes the branch and supplies presentation metadata.
See [Meta-information](#meta-information) below.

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
configuration save path (see ``ana.os.paths``). Project configurations may instead use a settings path within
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

A configuration can be identified by its scheme identity or physical filename.
When identified by filename, the scheme is determined from the header, if present;
otherwise the file represents an untyped mapping. Direct file discovery creates an
independent configuration, even for an indexed scheme. An explicit combination of
filename and scheme is permitted only for a scheme without a declared index.
Anonymous mappings without a scheme header are stored directly.
See `ana.config.file`.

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
default to an unrestricted element type (``*``). An associated scheme takes precedence over a programmatically declared type.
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
assigned and removed independently. See `ana.config.node.list` for the
programmatic representation of lists.

For example, a list of file extensions may be defined as:

    -   key: extensions
        type: list
        meta:
            title: File extensions
            brief: File extensions accepted by the application.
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
- **urn** (``ana.type.urn``),
- **uuid** (``ana.type.uuid``),
- **unit** (a physical unit, see ``ana.units.unit``), and
- **quantity** (a scalar, vector or matrix of numerical values with a common unit,
  see ``ana.units.quantity``).

See ``ana.config.typeid`` for the identification of MATLAB value types.
In particular, MATLAB integer classes are distinguished from other numeric classes.

For declared types ``datetime``, ``path``, ``url``, ``urn``, ``uuid``
and ``quantity``, compatible textual representations are interpreted according
to the declared type. This applies to individual leaves and entries of typed lists,
including leaves in table records. Object-valued leaves are serialized as text in
YAML. Without a declared type, text is not automatically interpreted as a typed
value. A null value denotes unset contents and is not converted into a typed value,
in particular not into a Nil UUID. See ``ana.config.node.leaf``.

Numeric, integral, logical and quantity values may be array-valued. A vector
or matrix may represent a single meaningful configuration value, such as image
dimensions or a transformation matrix. A quantity has one shared unit and
base-10 exponent for its numerical contents.

For example, the following configuration entry may be represented by a numeric leaf:

    transform:
    - [1.0, 0.0]
    - [0.0, 1.0]

Array-valued quantities use parentheses, commas between values in a row,
and semicolons between rows, so that they remain single YAML scalars:

    pixelpitch: (3.0, 3.0) um
    displacement: (1.0, 2.0; 3.0, 4.0) mm

The YAML parser (``ana.file.yaml.parse``) already consolidates suitable numeric
sequences into MATLAB arrays or matrices. Consequently, a YAML sequence does not
necessarily represent an ANA list node. The scheme provides the additional
interpretation where the serialized representation alone is ambiguous.

#### Assignment and empty contents

Assignment is subject to the constraints of the receiving node. Removing contents
does not restore defaults, whereas restoring the initial contents uses the defaults
defined by the scheme, if any. Container nodes also allow individual entries to be
removed. See ``ana.config.node`` for the programmatic interface.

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

A null value (also written as ``null``) denotes unset contents in a leaf.
For a dictionary or list, it is interpreted as the absence of an assignment
and leaves the current contents unchanged. This allows an empty entry in a
handwritten configuration file to be accepted without explicitly replacing
the contents of an already constructed node.

By contrast, an explicit empty mapping or empty sequence replaces the
corresponding contents with an empty collection. Empty values assigned to
leaves are subject to validation.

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
- `meta.title`, `meta.brief`, `meta.detail`, `meta.order`, and `meta.default`
  can be overridden individually. Metadata not supplied locally is inherited
  from the imported scheme.
- Imported schemes never cause configuration files to be loaded.

### Meta-information

#### General

The ``meta`` field has the following format:

        meta:
            [title]: <short-title>
            [brief]: <concise-description>
            [detail]: >
                <supplementary-documentation>
            [order]: <integer>
            ...

The documentation fields describe what the scheme, branch or node represents,
independently of the configuration values or the way they are presented.

- `title`: A short, human-readable name. It is also intended to serve as a label in graphical
  user interfaces. Where possible, a missing title is derived from the navigation
  index or node key. A title is not a key or scheme identity.
- `brief`: A concise, standalone description of the subject, preferably one
  sentence. It is suitable for a tooltip, a small help panel, or an introduction
  to the full documentation.
- `detail`: Supplementary documentation in Markdown. Explain concepts,
  constraints, practical usage and examples as appropriate. Do not repeat the
  brief merely to make the detail self-contained; the full documentation
  includes both. Omit the detail if the brief is sufficient.

All three fields are optional, but documenting each node is recommended.
The title and brief should be usable as plain text in a GUI. Use YAML folded
scalars (`>-`) for prose and literal scalars (`|-`) where line breaks matter,
such as Markdown lists and code blocks. Two empty source lines between
paragraphs of a folded scalar produce a blank line in the resulting Markdown.
Category rule entries still use `label` for the display name of a particular
value; this is distinct from a node's `meta.title`.

For example:

    -   key: scratch
        type: path
        meta:
            title: Scratch directory
            brief: Directory for temporary working data.
            detail: >-
                Prefer fast local storage with sufficient free space.
                Do not use scratch storage for the only copy of a dataset.

#### Generated documentation

The scheme class provides access to the individual metadata fields through
`title()` and `brief()`. The former returns the effective title (or
"Documentation" if no title is available); the latter returns the brief, or
an empty string if none is defined.

Use `describe(writer, ...)` to generate documentation for a scheme or node.
The destination is an `ana.io.writer`, which controls output and indentation.
For example:

    sch = ana.config.scheme.load("/ana/storage");
    wr = ana.io.writer();
    sch.describe(wr, Recursive=true, Detail=true);
    markdown = string(wr);

The following name-value arguments are supported:

| Option | Default | Meaning |
| --- | --- | --- |
| `Format` | `"markdown"` | Output format: `"markdown"`, `"text"` (Unicode plain text), or `"html"` (an HTML fragment). |
| `Recursive` | `false` | Include the documentation of subordinate data definitions recursively. Does not traverse the separate navigation hierarchy. |
| `Detail` | `false` | Include supplementary detail in addition to the brief. |
| `Prefix` | `""` | Prefix each output line, e.g. `"# "` for YAML comments. |

The renderer generates Markdown from the title, brief and optional detail,
and uses `ana.file.markdown.text` or `ana.file.markdown.html` for conversion
when requested. The generated document uses headings to express hierarchy;
at deeper levels the renderer falls back to bold titles. The current renderer
adds a Contents heading for versioned scheme documents, even when recursion
is disabled.

For complete documentation in HTML, use a fresh writer:

    wr = ana.io.writer();
    sch.describe(wr, Format="html", Recursive=true, Detail=true);
    html = string(wr);

The scheme renderer does not supply GUI stylesheets or theme information.
These belong to the presentation layer (see `ana.ui.markdown`). Integrating
the new metadata accessors and generated help into the configuration GUI
is separate from implementing the documentation API.

Configuration file comments are generated from the associated scheme during
serialization. Saving a configuration with a registered scheme writes the
scheme's own documentation after the header. Dictionary entries are documented
before their corresponding YAML keys. Tables and catalogs are documented
recursively at the containing entry, so that the common record definition is
documented once rather than repeated for each record. The serializer selects
`Format="text"`, `Detail=true` and `Prefix="# "`. Its writer supplies the
configuration indentation. Use `save(Comment=false)` to omit the comments,
or `dump(Comment=true)` to request comments when serializing node contents.

The scheme is optional; node contents and validation do not depend on these
comments. Existing scheme definitions using `meta.label` or
`meta.description` should be migrated to `meta.title`, `meta.brief` and
`meta.detail`. The old `description()` interface is legacy and does not
render the new documentation fields. Re-scan the scheme registry with
`ana.config.scheme.scan()` after changing scheme metadata.

#### Default values

Default values can be assigned with

            default: <value>

or

            default:
                matlab: |
                    <script>

The absence of a default definition is distinct from an explicitly defined empty
default or a dynamic default that evaluates to an empty value. A defined default
is an assignment and must satisfy the applicable validation rules. In the absence
of a default, restoration of the initial contents leaves a leaf unset.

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

| Title | ``order`` |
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

**Validation** determines whether a value satisfies the applicable type and value
constraints. **Completeness** determines whether all required contents are present.
A node without a scheme has no scheme-defined requirements of its own. For
container nodes, completeness also depends on the subordinate nodes.

For a required leaf, an unset value (YAML null, represented by ``[]`` in MATLAB)
indicates missing contents. Other empty values, such as an empty string, are not
considered missing merely because they are empty; their admissibility is governed
by the validation rules.

A required list must contain at least one entry. Individual entries may have their
own requirements as specified in the element definition.

For dictionaries, ``required`` has no meaning for the dictionary itself. Completeness
is determined by the requirements of its subordinate nodes.

TODO:
- Include required but absent scheme-defined dictionary entries in completeness
  checking.

##### Shape

The optional ``shape`` rule is supported by logical, integral, numeric and quantity
leaves. It constrains the shape of the numerical or logical contents independently
of their values. If omitted, no shape constraint applies.

| Rule | Accepted shape |
| --- | --- |
| `shape: scalar` | A single value |
| `shape: [3]` | A vector of three values |
| `shape: [2, 3]` | A matrix with two rows and three columns |
| `shape: [null]` | A vector of arbitrary length |
| `shape: [2, null]` | A matrix with two rows and an arbitrary number of columns |

An extent is a nonnegative integer or ``null`` (unrestricted). One extent describes
a vector independently of its row or column orientation in MATLAB. Two extents
describe a matrix in YAML nesting order: the first is the number of outer entries
(rows), the second is the number of values within each entry (columns). A scalar
also satisfies a one-element vector constraint in MATLAB. Shape rules do not
transpose or reshape supplied values.

For quantities, the rule applies to the numerical contents, not the unit or the
common base-10 exponent. For example:

    -   key: pixelpitch
        type: quantity
        meta:
            title: Pixel pitch
            rules:
                shape: [2]
                unit: m
                required: true

The configuration value ``(3.0, 3.0) um`` satisfies both shape and unit constraints.
Unset numeric-like leaves are permitted independently of their shape or unit
constraints; the ``required`` rule governs their completeness.

##### Numerical limits

Integral and numeric leaves may specify inclusive bounds on all elements:

    rules:
        limits:
            min: 0
            max: 1

Either bound may be omitted. This rule does not currently apply to quantities.

##### Unit

A quantity may specify a reference unit under ``rules.unit``. The supplied unit
must be dimensionally equivalent to that reference unit. Prefixes and scaling
factors do not affect this test; the rule does not require the same kind of
quantity or the same unit representation and does not convert the supplied value.
For example, ``mm`` satisfies a rule specifying ``m``, while ``s`` does not.

##### Category

A category restricts contents to a predefined set of textual values. The rules
are a sequence of values with optional presentation labels:

    rules:
    -   value: local
        label: Local
    -   value: network
        label: Network

See ``ana.config.node.validate`` for implementation details.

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
