# TODO: Configuration tests

Outstanding tests for `ana.config` following the review of commit `c813f00`.
The existing node tests are sufficient for now; the main remaining gaps concern
integration of the scheme registry, navigation hierarchy and file persistence.

## High priority

- [ ] **Canonical instances** (`testbranch.m`, `testfile.m`)
  - Verify that `ana.config.branch("/")` returns `ana.session().Config`.
  - Verify that construction by an absolute index and navigation through the
    global configuration hierarchy return the same branch or file handle.
  - Verify that unsaved changes survive repeated canonical file retrieval.
  - Verify that requesting a branch at a file index (or vice versa) fails.

- [ ] **Availability** (`testbranch.m`)
  - Use a synthetic registered scheme with a deterministic availability predicate.
  - Verify that `isfield()` returns false and dot lookup fails for an unavailable,
    uninstantiated child. `fieldnames()` should still list its registered key.
  - Verify that explicit insertion of an unavailable child fails with
    `ANA:Config:Unavailable`, leaving the parent and child association unchanged.

- [ ] **Failed lazy file initialization** (`testbranch.m` or `testfile.m`)
  - Register a configuration backed by an invalid YAML file.
  - Verify that accessing it fails without inserting a child into the branch.
  - Correct the file and verify that subsequent access successfully instantiates
    the configuration and establishes its parent reference.

## Additional regression tests

- [ ] **Enumeration without instantiation** (`testbranch.m`)
  - Verify that `fieldnames()` and `isfield()` do not instantiate registered
    children (inspect `PrivateData_` before and after enumeration).
  - Verify that subsequent dot access materializes the child.
  - Verify that clearing an uninstantiated registered child does not load it.

- [ ] **External file modifications and detachment** (`testfile.m`)
  - Access a registered configuration and modify its physical YAML file externally.
  - Verify that canonical retrieval returns the same handle with unchanged values.
  - Detach the file via its parent branch's `clear()` method.
  - Verify that subsequent access returns a new instance containing the updated
    values, while the detached handle retains its original contents and filename.
  - This tests the intentional absence of automatic external change detection;
    it does not require file monitoring or a reload mechanism.

- [ ] **Filename resolution** (`testfile.m`)
  - Distinguish a resolvable but nonexistent filename (scheme defaults) from an
    unresolved alias or a directory used as a filename
    (`ANA:Config:UnresolvedFilename`).

- [ ] **Saving an existing incomplete configuration** (`testfile.m`)
  - Save a complete configuration, remove a required entry, and save again
    without `Force=true`.
  - Verify that the new file is incomplete, the backup contains the previous
    complete contents, and reopening does not silently restore missing defaults.

- [ ] **Table comment serialization** (`testfile.m` or `node/testtable.m`)
  - Verify that table column documentation is emitted once rather than repeated
    for every record, omitted with `Comment=false`, and does not change the
    parsed YAML contents.
  - Avoid asserting the complete formatted text or exact indentation.

## Test isolation

Use synthetic schemes and temporary files for integration tests. Restore any
modified scheme registry entries, navigation tree and session state through
teardown functions, including after failed assertions. Do not write to the user's
actual configuration files or leave synthetic children in the global hierarchy.

The scheme-backed `table.fieldnames()` implementation is being addressed
separately. Existing tests for branch detachment, table selection and positive
comment serialization need not be duplicated.
