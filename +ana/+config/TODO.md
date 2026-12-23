# Configuration development backlog

Deferred features and architectural improvements. Defects and reliability issues requiring attention remain marked in the source.

## Features

- [ ] **Units** — Add support for units in configuration schemes and values. (`scheme.m`)
- [ ] **Toolbox discovery** — Extend `scheme.scan()` to read `toolbox.yml` from the configuration directory and discover additional toolbox scheme directories.
- [ ] **Scheme linting** — Complete `scheme.lint()`, including recursive node-structure checks in `lint_()`.
- [ ] **List defaults** — Support scheme-defined default entries in `node.list`.
- [ ] **Validation rules** — Extend `node.validate` with dimension constraints and string validation (length range and regular-expression pattern).

## Architectural improvements

- [ ] **Scheme-dependent validation** — Consider moving metadata-rule validation from `node.leaf` into `scheme.validate(value)`, returning validity and reason. Also consider a `scheme.isrequired()` accessor.
- [ ] **Metadata normalization** — Review whether initialization of missing scheme metadata in `scheme.scan()` should also occur in `scheme.load()`, or be centralized.
