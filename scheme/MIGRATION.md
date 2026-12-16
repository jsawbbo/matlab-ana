# Scheme migrations

**Planned feature.** This document records preliminary design ideas for a
language-independent mechanism for migrating configuration files between scheme
versions. Neither the syntax nor the semantics described here constitute an
implemented specification.

## Motivation

A scheme describes a valid state; a migration describes the transition between
two states. A migration should be defined independently of the programming
language used to read or manipulate a configuration file.

In particular, MATLAB and Python implementations should be able to execute the
same migration definitions and produce equivalent results. Ordinary migrations
should not require application-specific code or the execution of MATLAB or
Python expressions.

## Organization

Migrations may be maintained separately from scheme definitions, for example in
a parallel directory hierarchy:

```text
scheme/
    ana/
        persons.yml
        storage.yml
migration/
    ana/
        persons/
            1.0-to-1.1.yml
            1.1-to-2.0.yml
        storage/
            1.0-to-2.0.yml
```

Each migration identifies the scheme index and the source and target versions.
Only individual version transitions need to be described; an implementation
can compose migrations to update older configuration files to the current
version.

Version identifiers should be quoted in YAML and treated as strings.

## Declarative operations

[JSON Patch (RFC 6902)](https://www.rfc-editor.org/rfc/rfc6902) provides an
existing language-independent model for modifying hierarchical data. Its six
operations are `add`, `remove`, `replace`, `move`, `copy` and `test`.
[JSON Pointer (RFC 6901)](https://www.rfc-editor.org/rfc/rfc6901) provides the
corresponding path syntax.

A YAML migration format could be based on these standards, with carefully
specified extensions where necessary. For example, a hypothetical change to
the persons registry:

```yaml
index: /ana/persons
from: "1.0"
to: "2.0"

operations:
-   op: move
    from: /users
    path: /persons

-   op: add
    path: /persons/*/orcid
    value: ""
```

Operations are applied sequentially. The wildcard in the second path is a
proposed extension, not part of JSON Pointer or JSON Patch. Its expansion
over mappings and sequences, as well as escaping of literal keys, must be
defined unambiguously.

Further declarative operations could include value mappings and unit
conversions:

```yaml
-   op: map
    path: /storage/*/type
    values:
        local: primary
        remote: secondary
        backup: archive

-   op: convert
    path: /acquisition/exposure
    from: ms
    to: s
```

These extensions are illustrative, rather than a commitment to a particular
operation vocabulary.

## Expressions and transformations

Structural operations alone may not suffice for more complex migrations.
A small, language-independent expression language could be used for
computations:

```yaml
-   op: transform
    path: /acquisition/exposure
    expression: value / 1000

-   op: add
    path: /persons/*/fullname
    expression: given_name + " " + family_name
```

The expression syntax, variable bindings, context for wildcard matches,
supported types, functions, arithmetic and error semantics must be specified
independently of MATLAB and Python. Existing expression languages should be
evaluated before introducing a new one.

Expressions should be deterministic and should not rely on the host
language's evaluation facilities (e.g. `eval()`). Avoid arbitrary executable
code and host-language-specific function references in portable migrations.

## Migration procedure

Migrations should operate on the parsed configuration data rather than on
configuration nodes already instantiated according to the current scheme:

1. Load the configuration file and read its version.
2. Determine a migration chain from that version to the target version.
3. Apply the operations to the raw data representation in memory.
4. Interpret and validate the resulting data against the target scheme.
5. Update the persistent configuration and its version only after successful
   migration and validation.

The raw data representation must preserve distinctions relevant to schemes,
including null values, empty mappings and empty sequences.

This approach does not inherently require old scheme definitions to remain
available. Whether intermediate results must also be validated against their
respective schemes remains to be determined. On failure, the original
persistent configuration must remain unchanged.

Migrations should be explicitly authored rather than inferred from differences
between scheme definitions. A structural difference cannot reliably distinguish
a renamed entry from a removed entry followed by an unrelated addition, nor
detect a semantic change that leaves the structure unchanged.

## Language independence and conformance tests

The long-term objective is to treat ANA schemes and migrations as
language-independent specifications, with MATLAB and Python as independent
implementations.

Shared test definitions could themselves be expressed in YAML:

```yaml
input:
    exposure: 250

migration:
-   op: transform
    path: /exposure
    expression: value / 1000

expected:
    exposure: 0.25
```

Both implementations should execute the same fixtures, including failure
cases. This principle could also be extended to scheme validation, defaults
and other portable scheme semantics.

## Open questions

- Migration discovery, version matching and selection of an unambiguous chain.
- Compatibility with JSON Patch and the exact semantics of path extensions,
  sequence indexing, missing entries, null values and key collisions.
- The operation vocabulary and treatment of unknown values in mappings.
- Selection of an expression language and cross-language numeric semantics.
- Unit conversion semantics and dependencies.
- Failure handling, backup and atomic replacement of persistent files.
- Whether migrations should support downgrades.
- Language-independent representations of currently language-dependent
  scheme features, such as dynamic defaults and availability functions.

No migration engine is required at present. These considerations primarily
serve to avoid unnecessary language-specific constraints in the evolution
of the scheme format.
