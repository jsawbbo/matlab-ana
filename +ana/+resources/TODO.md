# TODO — Resource management

This document records the current design direction and the next implementation
steps for resource management. It is not a specification of implemented
behavior. Object identity and general object discovery remain responsibilities
of `ana.object`; see its [future development notes](../+object/FUTURE.md).

## Primary objective: manage resources and their use in projects

The primary database is the normal authoritative collection maintained by the
user or research group, including explicitly imported resources. Supplemental
databases contribute discoverable resources but are not ordinarily edited by
ANA's resource management GUI. A project may also define its own resources
when they are genuinely project-specific.

Repository membership is independent of scientific identity and project
membership. An animal, person, device or calibration can be used in several
projects without duplicating its definition. A project can use both centrally
defined and project-local resources. For example, laboratory animals may
participate in multiple projects, while animals acquired for a single field
experiment may initially be defined within that project.

### Next implementation steps

- [ ] Complete primary and supplemental database setup and availability.
  Distinguish the configured source (directory or repository URL) from its
  locally accessible directory. Use the existing resource configuration and
  internal setup scheme; local directories and synchronized or Git-based
  repositories should not require different scientific data formats.
- [ ] Define the first reusable resource schemes and their management
  components. Use the same directory and file conventions in primary,
  supplemental and project-local repositories. Do not duplicate resource
  schemes or GUI components merely because a repository differs.
- [ ] Implement the top-level `/resources` management view for maintaining
  the primary database. Display the primary collection, not an indiscriminate
  union of every discoverable supplemental database.
- [ ] Implement a `/project/resources` management view. Display the resources
  associated with the current project, whether maintained in the primary
  database or defined locally. Reuse the same editors and resource schemes.
  Project membership is a reference or association, not a second copy of the
  resource definition. Keep project-specific relationships (such as a person's
  experimental role or an animal's participation) separate from the shared
  resource's own properties.
- [ ] Determine how the two navigation branches reuse the resource definitions
  and editor components. Scheme inclusion or specialization with an explicit
  backing location is a possibility; the precise interface is not settled.
  Do not introduce a general-purpose context object that needs to be passed
  through ANA merely to manage resources.
- [ ] Define human-readable representations appropriate to resource types
  (e.g. a person's name, an animal's identifier, a camera's model and serial
  number). Display repository/source information where it helps the user
  distinguish records. UUIDs and semantic IDs support machine-readable identity
  and organization, not the primary human-facing representation.
- [ ] Decide which operations and fields are editable in each management view.
  The project view primarily filters and associates resources, rather than
  representing a separate copy of the primary database. Editing a shared
  resource through the project view should be a deliberate edit of its
  authoritative record, with its scope made clear. Project-local records and
  project-specific associations are independently editable. Supplemental
  definitions should normally be inspected or imported, not edited in place.

### Management operations

Distinguish these operations in the GUI and API:

- [ ] Create a resource in the primary database (the normal destination) or,
  where appropriate, within the project.
- [ ] Associate an existing resource with a project without copying its
  definition.
- [ ] Search and select resources from configured supplemental databases for
  explicit import into the primary database.
- [ ] Remove a resource association from a project without deleting the resource.
- [ ] Move a resource definition between primary and project-local storage
  when appropriate, retaining its UUID and existing references.
- [ ] Delete an authoritative resource definition as a separate, deliberate
  operation; consider the consequences for existing references.

Do not use the aggregate discovery alias as an implicit write target.
Management must select the actual repository to modify. The GUI can display
a combined or filtered view without serializing that view back into a
repository.

### Import and provenance

- [ ] Preserve the UUID when importing an unchanged resource. Record its origin
  in persistent metadata, including the source repository and, where available,
  the source revision and import time. The exact provenance fields remain to
  be decided.
- [ ] Recognize already imported objects; distinguish identical copies from
  conflicting or scientifically changed versions under the same identity.
- [ ] Make updates from supplemental databases explicit. Do not silently
  overwrite an imported record used by a project just because the external
  repository has changed.
- [ ] Decide when scientific content changes require a new UUID or an explicit
  immutable revision. Retain the state actually used by an experiment when
  necessary for reproducibility; publication-time import alone cannot recover
  a historical state that has already been lost.

## Discovery and aliases

Resource retrieval remains a separate concern. In normal project operation,
the intended search order of the session alias `{resources}` is:

1. Project-local resource directory (`{project}/resources`), if present.
2. Primary resource database.
3. Enabled supplemental resource databases in configured order.

Keep this search alias stable during ordinary resource management. Use an
explicit repository root or backing filename for management operations, rather
than temporarily changing the session alias to edit a different database.

- [ ] Establish the resource search path during setup and refresh it when
  database configuration or the active project changes.
- [ ] Review the built-in aliases. Prefer semantic roots, not merely shorthand
  for arbitrary filesystem directories. `{storage}`, `{project}` and
  `{resources}` are the intended portable roots for persistent scientific
  references. `{config}` and `{scratch}` have operational purposes and
  should normally not be embedded in persistent scientific metadata.
- [ ] Audit uses of `{home}` and consider removing it from the standard session
  aliases. The home directory is already available through
  `ana.os.paths("home")`. Retain the operational aliases needed by ANA itself.
- [ ] Decide later whether portable and operational aliases need programmatic
  restrictions. A resolvable filesystem path is not necessarily a portable
  scientific reference.

## Later: self-contained projects and publication packages

A packaged project should be an isolated, self-contained ANA project, not
another external resource database. Collect the required resource definitions
and their transitive dependencies into its project-local resource directory.
Preserve existing identities and portable resource references.

- [ ] Distinguish a normal project from a self-contained project. Opening a
  self-contained project should replace the `{resources}` search path with
  its own resource directory, not prepend that directory while retaining
  external fallback. Restore ordinary search behavior when closing or
  switching projects.
- [ ] Ensure lookup caches and any explicit resource resolution paths respect
  this isolation. A cached location must not circumvent the restricted search
  path.
- [ ] Verify publication packages by resolving all required dependencies in
  isolation. Report missing or conflicting resources rather than consulting
  the original primary or supplemental databases.

The publication mechanism is a later task. Its requirements should inform
resource management now, particularly provenance and identity preservation,
without making full packaging, indexing or generalized context management
prerequisites for the immediate GUI work.
