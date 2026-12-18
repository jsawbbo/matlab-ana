# Persistent objects — future development

## Motivation

A long-term goal of ANA is scientific reproducibility and portable scientific data. Persistent objects should allow experiments and analyses to reference calibrations, metadata, datasets and other scientific entities independently of their physical storage locations. Ultimately, ANA should be able to assemble project data and its dependencies into a self-contained publication package (e.g. `ana.package.package_project_data_for_publication`).

## Identity and resolution

The intended semantics are analogous to DOI resolution within ANA's configured resource space: a persistent identity survives relocation. UUIDs, DOIs and potentially other persistent identifiers identify objects; ANA provides the appropriate resolution mechanism. A UUID alone does not provide resolution. DOI resolution may require external services, and a DOI does not necessarily identify an immutable revision.

An illustrative interface is:

```matlab
cal = ana.object.find("0a20585f-6b72-4316-8469-d519a486d2aa", ...
    By="uuid", ID="urn:ana:camera:calibration");
```

The illustrative ID argument constrains the semantic identifier, not the implementation class. Finding returns a descriptor; access and reconstruction are separate operations and need not occur during lookup.

### Language-independent semantic identifiers

Distinguish three concepts:

- Identity: a persistent identifier (UUID, DOI, etc.).
- Semantic ID (`id`): a language-independent designation of what the object represents.
- Implementation: the language-specific mechanism that interprets or reconstructs the object (e.g. a MATLAB or Python class).

Use URNs such as `urn:ana:camera:calibration` and `urn:ana:video:stream`. Colon-separated components express a semantic hierarchy, not a MATLAB package contract. Python and other implementations may interpret the same representation. Semantic IDs remain stable across implementation changes; representation versions are separate. The ANA namespace must not be described as formally registered with IANA unless registration is completed.

The serialized representation should describe what the object is, not how a particular programming language constructs it. Validation and reconstruction should be separate concerns; language-specific executable instructions should not be required to interpret the scientific content.

Persistent objects should have machine-readable identity, semantic ID, representation version and references to dependencies where applicable. Representations should be documented, verifiable and language-independent wherever practical. Schemes may provide the relevant validation and documentation. No common MATLAB superclass or particular serialization format is prescribed yet.

Relocation must not change identity. Scientifically significant changes must be distinguishable so that an existing reference cannot silently resolve to different scientific content. New UUIDs for changed objects or explicitly pinned immutable revisions are possible approaches; the revision model remains open. Content hashes can verify integrity and may be computed during ingestion or acquisition for large datasets.

## Object descriptors and locations

A resource is also an object; resource repositories contribute search locations, not a separate identity or discovery mechanism.

Illustrative descriptor (not a finalized scheme):

```yaml
uuid: 53eb8267-d7c1-4682-82b5-573940620dc4
id: urn:ana:tracking:result
version: "1.0"
name: Animal tracking
description: |
    Corrected tracking coordinates of the animal.
location: "{project}/tracking/result.h5"
created: "2026-12-18T09:30:00+01:00"
creator: null
source:
- urn:uuid:0a20585f-6b72-4316-8469-d519a486d2aa
```

The UUID identifies the instance, the semantic ID identifies its meaning, and the version identifies the representation format. Descriptions should preferably use Markdown. Scheme descriptions explain the meaning of data definitions; object descriptions explain particular instances. Capture creation time, creator and explicit provenance/dependency references early. Source references describe derivation, not necessarily every access dependency. Creator representation (e.g. ORCID), revisions, checksums, modification times, licenses and other optional metadata remain open design questions.

Location may be a URL or alias-based path, or a reference to a containing object expressed as a UUID URN (e.g. `urn:uuid:0a20585f-6b72-4316-8469-d519a486d2aa`). No separate parent field is needed for containment. The containing object's implementation locates embedded objects by UUID; generic discovery need not interpret HDF5 paths or video stream indices. Access must handle unresolved references and containment cycles.

In project context the intended resource search order is:

1. `{project}/resources`
2. Primary resource repository
3. Supplemental resource repositories

Thus alias-based locations such as `{resources}/cameras/calibration.yml` can remain unchanged during publication packaging. Project-local resources take precedence. Publication validation must detect missing packaged resources rather than silently relying on external fallback.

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

An index may eventually support efficient UUID and semantic ID lookup, and potentially other criteria such as hashes or names. Avoid committing prematurely to a database format, index scope or update mechanism. Consider stale entries, moved objects, duplicate copies, conflicting content under one identity and reconciliation after resource updates. Identical copies need not constitute distinct objects.

## Publication and archival

A future publication facility should resolve transitive dependencies from project objects, collect required representations and data, verify integrity, and generate a manifest. Explicit machine-readable references are essential; dependencies should not be hidden exclusively in executable code. Missing or conflicting dependencies should be reported rather than silently omitted. Record relevant analysis parameters, software versions and provenance as needed to reproduce results.

A publication package should be a self-contained, relocatable ANA project, usable independently of original resource locations. Verify dependency closure and integrity with external resource fallback disabled. Publication authors, affiliations, funding, license and citation information generally belong at project level, with object-level overrides where appropriate.

## Export and interoperability

Treat external standards as export targets rather than internal architectural foundations. Exporters should translate authoritative ANA metadata and report missing required information or mappings rather than inventing it.

- [RO-Crate](https://www.researchobject.org/ro-crate/): generate `ro-crate-metadata.json` (JSON-LD) describing packaged data, contextual entities and relationships. Map semantic IDs to external vocabulary terms where appropriate and preserve ANA identifiers and provenance. Consider workflow provenance profiles. RO-Crate can wrap an existing ANA project without prescribing its internal scientific file formats.
- [BIDS](https://bids.neuroimaging.io/): consider domain-specific export for compatible neuroimaging datasets. Its layout, naming and metadata requirements may require data conversion rather than merely adding a manifest.
- [BagIt (RFC 8493)](https://www.rfc-editor.org/rfc/rfc8493.html): consider archival and transfer packaging with payload manifests and checksums, complementary to semantic metadata.

Capture useful metadata early so export does not depend on reconstructing lost information. Export interfaces, vocabulary mappings, supported profiles and compliance validation are deferred until concrete use cases arise.

## Scope

This document records design intentions, not an implementation specification. The immediate concern is to avoid architectural decisions that prevent persistent identity, resolution and reproducibility later. Full indexing, revision management, dependency traversal and publication packaging can be deferred until concrete use cases require them.
