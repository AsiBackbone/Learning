# AsiBackbone Learning 1.12.0

Which database rules did a passing test actually exercise? Learning 1.12.0 follows a workshop registration through three EF Core test environments to show how the answer changes with the provider.

## New Educational Material

[Your EF Core InMemory Test Passed. What Did It Prove?](https://asibackbone.github.io/Learning/articles/2026/ef-core-inmemory-test-what-it-proves.html) shows why a registration for a missing workshop succeeds with EF Core InMemory and fails with a foreign key violation in SQLite. A second example shows PostgreSQL rejecting an overlong badge name that SQLite accepts.

The article explains when a database-free test is enough, how to keep a SQLite in-memory database alive across contexts, and when to test with the production provider. The data-access tutorial now links to this example.

## Repository Maintenance

Updated the pinned GitHub Actions for CodeQL to 4.39.7, Harden-Runner to 2.24.1 and Pages artifact uploads to 5.0.1.

## Compatibility and Limitations

The executable samples remain on `net10.0`. The December 6 review still selects AsiBackbone 7.0.0 and NetCoreApplicationTemplate 2.11.2 as teaching references. This archive does not change product support or runtime contracts.

A passing provider test covers the rules exercised in that environment. Check migrations, query translation and concurrent writes separately against the provider you deploy.

## Release Evidence

The [release runbook](https://github.com/AsiBackbone/Learning/blob/main/RELEASE.md) describes the SPDX sample inventory, release notes, SHA-256 manifest and Sigstore bundle. Verify those assets against the published tag. Entry pages point to 1.11.0 until the 1.12.0 archive is published.
