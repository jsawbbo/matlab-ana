# Persistent objects — future development

## Motivation

A long-term goal of ANA is scientific reproducibility and portable scientific data. Persistent objects should allow experiments and analyses to reference calibrations, metadata, datasets and other scientific entities independently of their physical storage locations. Ultimately, ANA should be able to assemble project data and its dependencies into a self-contained publication package (e.g. `ana.package.package_project_data_for_publication`).

## Identity and resolution

The intended semantics are analogous to DOI resolution within ANA's configured resource space: a persistent identity survives relocation. UUIDs, DOIs and potentially other persistent identifiers identify objects; ANA provides the appropriate resolution mechanism. A UUID alone does not provide resolution. DOI resolution may require external services, and a DOI does not necessarily identify an immutable revision.

An illustrative interface is:

```matlab
cal = ana.object.find("0a20585f-6b72-4316-8469-d519a486d2aa", ...
    By="uuid", Type="ana.camera.calibration");
```

The caller need not know the physical location or serialization format. `Type` should constrain the declared object type, not arbitrarily instruct the resolver to construct a class. Reconstruction should use supported, validated object representations.

### Language-independent types

Distinguish three concepts:

- Identity: a persistent identifier (UUID, DOI, etc.).
- Type: a language-independent designation of what the object represents.
- Implementation: the language-specific mechanism that interprets or reconstructs the object (e.g. a MATLAB or Python class).

In the example above, `ana.camera.calibration` is a conceptual type identifier. It may coincide with a MATLAB class name, but this correspondence must not be required. A Python implementation should be able to interpret the same representation without knowing the MATLAB package hierarchy. Type identifiers should remain stable across implementation changes; the naming convention and mapping to language-specific implementations remain open design questions.

The serialized representation should describe what the object is, not how a particular programming language constructs it. Validation and reconstruction should be separate concerns; language-specific executable instructions should not be required to interpret the scientific content.

Persistent objects should have machine-readable identity, type, representation version and references to dependencies where applicable. Representations should be documented, verifiable and language-independent wherever practical. Schemes may provide the relevant validation and documentation. No common MATLAB superclass or particular serialization format is prescribed yet.

Relocation must not change identity. Scientifically significant changes must be distinguishable so that an existing reference cannot silently resolve to different scientific content. New UUIDs for changed objects or explicitly pinned immutable revisions are possible approaches; the revision model remains open. Content hashes can verify integrity and may be computed during ingestion or acquisition for large datasets.

## Responsibilities

- `ana.object`: persistent identity, registration, discovery and reconstruction.
- Domain-specific packages (e.g. `ana.camera.calibration`): scientific representation and functionality.
- `ana.resources`: availability and synchronization of resource locations, independently of distribution mechanism (Git, Seafile, local directories, etc.).
- `ana.file`: serialization and deserialization.
- `ana.fs`: physical filesystem operations.
- `ana.config`: explicit, documented configuration.

Resource setup establishes local availability; resource update establishes currency where applicable. Object resolution should not require network access when the required objects are locally available.

## Registration and indexing (open design question)

Consider introducing `ana.object.register()` early, as registration may become relevant to resource management and retrofitting object creation sites later could be tedious. The intended initial MATLAB skeleton is `ana.object.register(uuid_or_doi, varargin)`. This establishes a lifecycle entry point without prescribing the registry, additional arguments or identifier representation. Until implemented, registration does not guarantee discoverability. The eventual registration model should be language-independent; the MATLAB signature is only a local API.

Distinguish registration from indexing. Object metadata should remain authoritative, and any lookup index should be reconstructible from persistent representations. Registration should preferably occur at centralized successful save/import boundaries, rather than throughout domain-specific code. Objects introduced by external synchronization must also be discoverable without having been registered by the current ANA process.

An index may eventually support efficient UUID and type lookup, and potentially other criteria such as hashes or names. Avoid committing prematurely to a database format, index scope or update mechanism. Consider stale entries, moved objects, duplicate copies, conflicting content under one identity and reconciliation after resource updates. Identical copies need not constitute distinct objects.

## Publication and archival

A future publication facility should resolve transitive dependencies from project objects, collect required representations and data, verify integrity, and generate a manifest. Explicit machine-readable references are essential; dependencies should not be hidden exclusively in executable code. Missing or conflicting dependencies should be reported rather than silently omitted. Record relevant analysis parameters, software versions and provenance as needed to reproduce results.

A publication package should remain usable independently of the original resource locations. Revisit BIDS, RO-Crate and BagIt as potential interoperability or archival formats, without assuming that any must become ANA's internal representation.

## Scope

This document records design intentions, not an implementation specification. The immediate concern is to avoid architectural decisions that prevent persistent identity, resolution and reproducibility later. Full indexing, revision management, dependency traversal and publication packaging can be deferred until concrete use cases require them.
