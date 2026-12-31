# ANA — Agent instructions

## Project overview

ANA is a MATLAB analysis toolbox with a focus on imaging (particularly
multi-photon imaging), videography, tracking and associated experimental data.
It also provides reusable infrastructure for configuration, filesystem access,
serialization, logging, databases and application coordination.

Repository: https://github.com/jsawbbo/matlab-ana

ANA is actively evolving. Preserve architectural intent rather than blindly
preserving historical implementation details. The current checkout is the
source of truth for implemented APIs; this document provides design guidance.

## Working on this repository

- Inspect the relevant implementation, callers and tests before making changes.
- Prefer small, coherent changes over speculative refactoring.
- Follow existing package boundaries, naming, formatting and documentation
  conventions. Do not introduce a parallel framework for an existing facility.
- Distinguish bugs, design proposals and implemented behavior.
- Do not silently change public APIs, indexing semantics, serialization formats
  or configuration schemas. Identify affected callers and discuss incompatible
  changes before undertaking them.
- Preserve unrelated changes in the working tree. Do not commit, push or perform
  destructive Git operations unless requested.
- Report assumptions, unresolved issues, compatibility implications and tests
  that could not be executed. Never claim MATLAB tests passed without running them.
- When asked to review or discuss code, do not modify it unless requested.

## MATLAB conventions

- Use MATLAB idioms, including `arguments` blocks where consistent with nearby
  code. Preserve meaningful distinctions between strings, character vectors,
  cells, structs, tables, handle objects and value objects.
- Follow the existing `+ana` package hierarchy and lowercase package/class
  naming. Follow local conventions for public properties, private backing
  properties (e.g. `PrivateData_`) and method names.
- Prefer `obj.method()` where it works. Use function notation when custom dot
  dispatch would treat a nonpublic method name as a key.
- Prefer avoiding `private/` directories. Use one when a shared helper removes
  duplication, as `setSelection` does for the list and table nodes.
- Add MATLAB help comments to every new function and method, including private
  and local helpers. Explain its purpose, contract, and any non-obvious behavior
  or limitations.
- Prefer built-in MATLAB functionality where it provides the required semantics.
  Avoid undocumented internals and unnecessary dependencies.
- Check the MATLAB release requirements and toolbox dependencies before using
  newer features. Do not assume compatibility with Octave.
- Consider scalar versus array behavior, empty values, dimensions, multiple
  outputs, handle identity and value-class assignment semantics explicitly.
- Do not add defensive checks for every conceivable misuse at the expense of
  readability or performance. Validate meaningful API boundaries.

End new MATLAB implementation files with this footer.

```matlab
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
```

## Architecture and established design decisions

### Types and custom indexing

`ana.type.dict` is a dictionary abstraction. Its indexing behavior is an API
contract, not merely an implementation convenience.

- Preserve the distinction between key lookup, property access and method calls.
- Assigning `[]` to a dictionary key is intended to remove that key. Other empty
  values, such as `{}`, `strings(0,1)` and `''`, must remain valid stored values.
  Do not implement deletion using an indiscriminate `isempty` check.
- Preserve chained indexing into stored values, including arrays.
- Inspect the current `ana.concept` classes and MATLAB indexing mixins before
  changing custom dot or parenthesis indexing. Reuse shared mechanisms where
  available instead of duplicating dispatch logic.
- `ana.concept.dot` provides shared named dot access. Its storage hooks delegate
  validation and empty-value semantics to the subclass. Accessible properties
  retain native MATLAB behavior. A public instance method takes precedence over
  a same-named key when called with parentheses. Preserve exceptions raised by
  the method.
- Chained assignment through `ana.concept.dot` reads the child, applies the
  rest of the indexing operations and writes the child back through the setter.
  When adopting the mixin in a handle-based container, verify that this
  write-back preserves child identity and validation behavior.
- Preserve `ana.type.dict` as `HandleCompatible`.
- `ana.concept.paren` provides shared parentheses indexing for the list and
  table nodes. Chained assignment writes the modified selection back at the
  original subscripts. `doParenGet` and `doParenSet` must use compatible
  representations and preserve existing child handles during write-back.
- Pay attention to `nargout`, indexing-list length, chained assignments and
  forwarding of remaining indexing operations. Do not assume ordinary `subsref`
  behavior automatically carries over to custom indexing mixins.
- Chained method calls with multiple outputs have been problematic in custom
  configuration indexing. Where necessary, retrieve the node into a local
  variable before calling its method. Preserve documented limitations unless
  a tested fix is explicitly in scope.

When changing dictionary indexing, audit consumers, particularly YAML parsing
and dumping, `ana.type.node`, filesystem alias expansion/collapse and
`ana.session`.

### Configuration

Configuration is intended to be schema-driven, verifiable and documented.

- `ana.config.common` provides parent and optional scheme association for
  branches and data nodes. `parent()` returns the immediate parent or `[]`.
- `ana.config.branch` organizes the navigation hierarchy and stores immediate
  child branches and configuration files keyed by local name.
  Attachment, replacement and removal must keep parent links consistent and
  preserve an acyclic tree.
- For data nodes, `dump()` returns YAML text through the `serialize_` hook and
  `ana.io.writer`.
- `validate()` checks a prospective assignment without changing contents.
  `iscomplete()` checks required contents. `clear()` removes contents, and
  `reset()` restores scheme defaults or clears contents in the absence of a
  scheme. On a dictionary, list, or table, `set([])` leaves the contents
  unchanged when `[]` is supplied in place of the entire mapping or sequence.
- Use `ana.type.isequal()` to compare configuration values for changes. It
  preserves array dimensions, nesting, and the distinctions between cells,
  numeric values, and logical values. Scalar structs and dictionaries compare
  by key and value regardless of key order. Character vectors and scalar
  strings compare by text.
- Construct a branch from a navigation index or a branch scheme. Keep the
  scheme's registry index distinct from its navigation key when both are
  supplied. Determine the scheme kind independently of any default node type
  supplied during normalization.
- `ana.config.file` inherits from `ana.config.node.dict` and
  `ana.config.hierarchy`. It exposes its child nodes directly, and `get()`
  returns their MATLAB values. `File=` specifies the backing filename
  independently of the navigation index. `Parent=` establishes the parent
  reference. The parent inserts the child after initialization succeeds.
- Absolute navigation indices normally select canonical objects in the session
  hierarchy. `Hierarchy=false` allows independent construction. Independent
  configurations can use the same filename.
- Named files save a YAML envelope with `config index`, optional
  `config version`, and the contents under the local navigation key. Anonymous
  files normally use a flat mapping and use `config contents` for the payload
  when an envelope is needed. The loader accepts older named envelopes and
  flat mappings.
- Use the declared scheme key for lookup, assignment, and serialization of
  configuration entries. For example, `/ana/storage` exposes its table as
  `searchpath`.
- Keep configuration formats declarative and as language-independent as practical.
  MATLAB-specific executable instructions should be identified explicitly as such,
  not presented as generic format semantics.
- Configuration GUI generation is a separate concern from the data model.
  MATLAB `uihtml` with HTML/CSS/JavaScript is a direction under consideration.
  Keep validation and configuration semantics independent of the GUI.

### Filesystem and storage

- Use existing `ana.fs.path` and `ana.fs.alias` abstractions where appropriate.
- `ana.fs.path()` and empty inputs create a path with no components. Use `"."`
  for the current working directory and `"/"` for the root. Resolving an empty
  path returns `[]`.
- Preserve distinctions between relative paths, absolute paths, drive-qualified
  paths, network shares and aliases. Consider Windows and Linux behavior.
- Aliases represent logical storage locations and should support portable
  references without embedding machine-specific absolute paths in metadata.
- Alias collapse must compare complete path components, not arbitrary string
  prefixes. Test expansion and collapse, including unmatched paths and paths
  equal to an alias root.
- Do not assume that experimental datasets are small, local or cheap to access.
  Avoid unnecessary full-file reads, copies and repeated hashing.
- Filesystem caching is not a mandate to add a cache to every workflow.

### Serialization and experimental data

- Favor documented, verifiable and interoperable data formats.
- Do not embed MATLAB- or Python-specific object representations in otherwise
  application-independent formats without an explicit, documented reason.
- Preserve data types, meaningful empty values and structure across serialization
  round trips. Test edge cases rather than only simple examples.
- `ana.file.yaml.save` and `ana.file.yaml.dump` accept `ana.type.dict` subclasses
  as YAML mappings. Use `isa` consistently when selecting the mapping converter.
  The mapping is defined by `fieldnames` and keyed lookup, so dictionary entries
  determine what is emitted.
- Keep metadata and bulk imaging/video data conceptually separate where useful.
- Consider incremental processing, bounded memory use and I/O costs for large
  imaging and video datasets. If content hashing is needed, acquisition or
  ingestion may be a better place for it than repeated analysis.

### Session and application coordination

`ana.session` provides shared session state and application coordination.

- Preserve the distinction between stored session values and registered
  applications.
- Synchronization is based on registered applications implementing `sync`.
  Do not require callbacks to return a boolean unless the current API explicitly
  establishes such a contract.
- Preserve weak-reference/lifetime behavior where implemented; do not keep
  applications alive accidentally through callback closures or registrations.
- Synchronization may be used during playback and is therefore a potential hot
  path. Avoid unnecessary introspection, allocation and repeated conversion.
- Relative synchronized time and future dataset coordination should have clear,
  documented semantics. Do not invent a timebase or synchronization protocol.

### Databases

- Database functionality belongs in `ana.db`, rather than being embedded in
  filesystem caching or application-specific code.
- Preserve transaction semantics and connection initialization behavior.
- SQLite initialization has used WAL, foreign keys, NORMAL synchronous mode and
  a busy timeout of 1000 ms. Verify the current implementation before changing
  these settings. Some PRAGMA operations have behaved differently depending on
  MATLAB's AutoCommit setting.
- Test database changes using isolated temporary databases, not user data.

### Logging and error handling

- Use the existing `ana.log` facilities where appropriate.
- Preserve useful exception context, including identifiers and stack information.
- Do not silently swallow exceptions or replace specific diagnostics with generic
  messages.
- Distinguish expected recoverable failures from programming errors.
- Temporary log capture for reporting plugin failures is a proposed direction,
  not an assumption that such an API already exists.

## Testing

**Temporary workspace limitation.** MATLAB is installed but currently cannot
start inside the bubblewrap environment. MATLAB tests cannot run here, but
the standalone MATLAB Code Analyzer (`mlint`) is available for static checks.

- Inspect existing MATLAB unit tests and follow their organization and style.
- Add focused regression tests for bug fixes and behavior changes.
- Prefer `matlab.unittest` and existing project fixtures over ad hoc test systems.
- Test public behavior rather than private implementation details where possible.
- For indexing changes, cover scalar/array values, missing keys, deletion,
  preserved empty values, dynamic keys, chained indexing and method dispatch.
- For configuration and serialization changes, cover round trips, validation,
  different node types and malformed input.
- For filesystem changes, cover platform-dependent path semantics without relying
  on a particular developer's storage layout.
- Use temporary files/directories and clean them up. Do not alter real experimental
  datasets or personal configuration in tests.
- Discover the actual test entry points from the repository. If MATLAB is
  available, run the focused tests first, then broader tests as appropriate.
  The repository's `runtests.m` takes no outputs and writes `tests/failed.mat`.
  For a focused batch run that asserts success, use the test suite directly.

  ```sh
  matlab -batch "suite = matlab.unittest.TestSuite.fromFile('tests/config/testbranch.m'); results = run(suite); assertSuccess(results);"
  ```

- If MATLAB is unavailable, perform static review and clearly identify untested
  runtime behavior. Static inspection is not equivalent to executing tests.

## Ideas under consideration — not implementation requirements

The following are design directions, not authorization to implement them:

- Schema-driven configuration GUIs, including apply/cancel/reset semantics.
- Temporary log capture for recoverable plugin failures.
- Filesystem caching and broader project/data organization infrastructure.
- A possible fascicle concept for nested or grouped configuration/data structures.
- Dataset identity and provenance, including hashing during ingestion.
- BIDS (Brain Imaging Data Structure) as a reference when developing experimental
  data organization; not necessarily as a format ANA must adopt.

Check current code and TODOs to determine whether any of these have since been
implemented. Do not treat this list as a task backlog.

## Development philosophy

Favor simple, composable abstractions with clear contracts. Generalize when
there is a demonstrated shared need, not merely a hypothetical future use.
Consider performance in genuine hot paths and large-data workflows, but avoid
premature optimization elsewhere. Prefer explicit, documented behavior over
cleverness, especially where MATLAB's indexing and object model are involved.

When architectural intent is unclear, explain the trade-off and ask before
making a consequential design decision.
