---
title: Your EF Core Query Filter Hides Deleted Rows. Does It Still Isolate Tenants?
description: Learn how EF Core query filters interact with soft deletion and tenant isolation, and test that archive views preserve tenant scope.
author: Christopher D. Cavell
published: "2026-12-30"
summary: An archive view needs to show deleted documents, so a developer lifts the EF Core query filters. The deleted rows appear, and so do another tenant's. Soft deletion decides what is visible by default, tenant scope decides whose rows they are, and authorization decides who may use the view at all. Named filters, available since EF Core 10, let one query lift the first and keep the second. On older versions, contain the bypass and put the tenant predicate straight back. Then test with two tenants, because a test with one cannot see the leak, and protect writes separately, because SaveChanges does not check query filters.
feed: true
x_post: A soft-delete exception should not become a tenant-isolation exception. Test both filters with data from more than one tenant.
x_hashtags:
  - DotNet
  - CyberSecurity
---

# Your EF Core Query Filter Hides Deleted Rows. Does It Still Isolate Tenants?

**Pattern classification:** General learning material

**Difficulty:** Intermediate

**Prerequisites:** Comfortable reading C# and LINQ, and querying and saving entities with EF Core. Query filters, named filters, and the model cache are explained as they appear. No AsiBackbone package or prior Learning material is required.

**Sample scope:** The sample uses EF Core 10 on SQLite in memory, plus one small project on EF Core 9 for the older-version pattern. The main tests were also run on EF Core 11. Results on SQLite are not evidence about another provider. The tenants, Alder and Birch, and their documents are fictional.

**Production note:** Before relying on a design like this in production, test it with your own database, sign-in, and connection or context pooling.

**Verification:** The code in the [appendix](#appendix-complete-code) was compiled and run on December 30, 2026. All 48 test cases on EF Core 10 and both tests on EF Core 9 passed on three consecutive runs, and the same 48 cases passed on EF Core 11; the appendix records the [environment and commands](#environment-used-for-verification). These are the article's own results, and the appendix has the code needed to repeat them. Seven deliberate mistakes were then introduced one at a time, and [each made at least one test fail](#do-the-tests-notice). Statements attributed to documentation reflect those pages when they were consulted for this article and, unless a named test covers them, were not separately tested.

**License:** Original prose is licensed under [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/), and original code examples are additionally offered under the [MIT License](https://opensource.org/license/mit), as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md). Third-party material, where identified, remains under its original license.

**What this article covers:** an archive view that shows another tenant's documents; why a test with one tenant passes anyway; lifting one named filter and keeping the other; the same exception on versions without named filters; where the tenant value comes from; what query filters reach and what they miss, including writes; and how to review the exceptions you already have.

**In plain terms:** an office building puts old files in a locked back room. You ask for the key because you need last year's papers. If the key you are handed opens every company's back room, the problem is not that you wanted old papers. It is that one key was doing two jobs.

## The Archive View That Showed Too Much

An application stores documents for several customers, called tenants, in one table. Deleting a document sets `IsDeleted` instead of removing the row. Two EF Core query filters keep ordinary code simple: one hides deleted rows, and one limits every query to the current tenant.

Then a feature arrives. A support operator at Alder, who is allowed to look at Alder's archive, needs a list of its deleted documents. The filter hides exactly those rows, so the developer lifts it:

```csharp
// DELIBERATELY WRONG
db.Documents
    .IgnoreQueryFilters()
    .Where(d => d.IsDeleted)
```

The list shows Alder's old plan. The feature works, and the test is green:

```csharp
await using TestDatabase database = await TestDatabase.CreateAsync(Seed.Alder);
await using DocumentContext db = database.NewContext(Callers.ArchiveViewer(Seed.Alder));

AssertRows(await FlawedArchive.ListAsync(db, Ct), Seed.Alder, Seed.AlderOldPlan);
```

The database in that test holds only Alder's documents. Add a second tenant, and the same query returns `Alder old plan`, `Birch old plan`, and `Birch old menu`. `IgnoreQueryFilters()` lifted every filter, and the tenant filter was one of them.

The first test, `WithOneTenantTheBroadArchiveLooksCorrect`, compares exact IDs and owners, and it still cannot see the problem. **With one tenant in the database, a query that is scoped to the tenant and a query that is not scoped at all return the same rows.**

## Three Questions, Not One

The two filters look alike in code, but they answer different questions. The archive view adds a third:

| Question | Name | Who may relax it |
| --- | --- | --- |
| Is this row shown by default? | Visibility | A feature that has a reason to show it, such as an archive view |
| Whose row is it? | Tenant scope | No ordinary feature |
| May this caller use this operation? | Authorization | Nobody relaxes it; the application decides it for each operation |

The operator's request was about visibility. The code answered by also giving up tenant scope. A query filter is a useful default for choosing rows. **Relaxing a visibility filter must not silently relax tenant scope.** Nor does either filter answer the third question: a correctly scoped archive query is still wrong for a caller who may not see the archive.

## Lift One Filter and Keep the Other

EF Core 10 introduced [named query filters](https://learn.microsoft.com/en-us/ef/core/what-is-new/ef-core-10.0/whatsnew#named-query-filters). Give each rule its own name:

```csharp
modelBuilder.Entity<Document>()
    .HasQueryFilter(DocumentFilters.Tenant, d => d.TenantId == Scope.TenantId)
    .HasQueryFilter(DocumentFilters.NotDeleted, d => !d.IsDeleted);
```

The archive query then names the one filter it needs to lift:

```csharp
public async Task<List<Document>> ListArchivedAsync(CancellationToken cancellationToken)
{
    // The decision comes first. Without it, no query is sent.
    if (!db.Scope.CanViewArchive)
    {
        throw new UnauthorizedAccessException("The caller may not view this tenant's archive.");
    }

    return await db.Documents
        .IgnoreQueryFilters([DocumentFilters.NotDeleted])
        .Where(d => d.IsDeleted)
        .AsNoTracking()
        .OrderBy(d => d.Id)
        .ToListAsync(cancellationToken);
}
```

Three lines carry the three answers. The `if` decides whether this caller may use the archive. `IgnoreQueryFilters([...])` lifts visibility only. `Where(d => d.IsDeleted)` makes this an archive list, not a list of everything. The tenant filter is never mentioned, so it still applies.

`ArchiveViewShowsOnlyTheCallersTenant` checks both tenants' archives by exact ID and owner, and then checks that the ordinary list has not changed. `WithoutThePermissionNoArchiveQueryIsSent` records the commands EF Core sends and finds none when permission is missing.

Some details are worth knowing before you rely on names:

- **`IgnoreQueryFilters()` without names still lifts everything**, named filters included. Naming your filters does not protect a query that asks for all of them to go.
- **A second unnamed filter replaces the first.** The [documentation](https://learn.microsoft.com/en-us/ef/core/querying/filters) says so, and `ASecondUnnamedFilterReplacesTheFirst` shows the result: a model configured with a tenant filter and then a soft-delete filter hides deleted rows and shows every tenant's active ones. No query asked for an exception.
- **Named and unnamed filters cannot share an entity type.** In the tested versions, building such a model throws (`NamedAndUnnamedFiltersCannotBeMixed`).
- **An unrecognized name lifts nothing**, and it does not raise an error (`AnUnknownFilterNameLiftsNothing`). The row you wanted stays hidden and nothing tells you why. A typo that happens to match another filter would lift that one. Shared constants reduce spelling mistakes. Add a test that shows the intended filter, and only that one, was lifted.
- **A name applies to the whole query.** If documents and folders both have a filter called `NotDeleted`, lifting that name lifts it on both when a query joins them (`ANameIsLiftedOnEveryEntityInTheQuery`). Use separate names if you need separate exceptions.
- **Test the query shape you ship.** The sample passes the name inline, on the outermost query. It does not cover subqueries, compiled queries, or lists of names that are built elsewhere or changed after the query is built.

### If your version has no named filters

Before EF Core 10, an entity type has one filter, so both rules share it and are lifted together. The bypass cannot be selective. It can be small, and it can put the tenant back at once:

```csharp
modelBuilder.Entity<Document>()
    .HasQueryFilter(d => d.TenantId == _tenantId && !d.IsDeleted);

// The only place allowed to call IgnoreQueryFilters. It puts the tenant straight back.
public IQueryable<Document> ArchivedDocuments() =>
    Documents.IgnoreQueryFilters().Where(d => d.TenantId == _tenantId && d.IsDeleted);
```

`_tenantId` is the context's own value, not a parameter that a caller supplies. The appendix runs this on EF Core 9.0.23 with two tenants, and also shows that the same bypass without the restored predicate returns both. It was not run on earlier versions. If your combined filter holds more than these two rules, put back every rule that should still apply, not only the tenant.

Returning `IQueryable` keeps the example short, but it hands callers a query whose filters are already lifted. The restored predicate protects the documents only. If a caller joins another entity type to the query, that type's filter is lifted as well, and nothing puts it back. In an application, keep the permission check, the whole query, and its execution inside one store method, as `ListArchivedAsync` does.

This is a bridge, not a destination. According to Microsoft's [release table](https://learn.microsoft.com/en-us/ef/core/what-is-new/), support for EF Core 8 and 9 ended on November 10, 2026. EF Core 10, a long-term support release, and EF Core 11, the newest release when this was written, are both supported until November 2028.

## Where the Tenant Comes From

A tenant filter is only as trustworthy as the value it compares with. If that value is copied from a header or a route, the filter faithfully returns whichever tenant the caller typed.

A caller may still need to *choose* a tenant, because some people belong to several. Treat the requested value as a selector. It can pick one of the tenants the application already knows the caller belongs to, and it can never add one:

```csharp
if (requestedTenant is not null)
{
    if (!TryParseTenant(requestedTenant, out tenantId) || !memberOf.Contains(tenantId))
    {
        return null;
    }
}
else if (memberOf.Count == 1)
{
    tenantId = memberOf.Single();
}
else
{
    return null;
}
```

`memberOf` comes from claims, and being authenticated does not make every claim trustworthy. An application that accepts several sign-in methods can end up with several identities on one user, and a partner's identity should not be able to announce a membership here. The sample therefore reads tenant claims only from identities whose `AuthenticationType` is the application's own (`ClaimsOfAnotherAuthenticatedIdentityAreIgnored`). The comparison only selects which claims to read. It is not a security guarantee, because the value is a label chosen by whatever code created the identity, not proof of origin. The host still has to make sure that nothing else uses it, and that tenant claims from an outside provider are not copied in unchecked.

`Documents.SignIn` is a sample value. Replace it with the exact `AuthenticationType` that your sign-in produces; ASP.NET Core Identity, for example, uses `Identity.Application` by default. With the wrong value, every caller is refused. Correct the value then, and do not remove the check. If several sources share the label, tell them apart in some other way that the host controls. The sample also combines the claims of every identity that carries the trusted label. That is only right if the host has made sure that they all describe the same caller. If memberships change often, look them up instead, because a claim can outlive the membership it describes.

Leaving out the *selection* is fine when the caller has exactly one membership, because the answer is not in doubt. Lacking a *scope* never is. `null` means "deny", and a malformed, foreign, or ambiguous choice never turns into "all tenants" or into a guess. `DocumentContext` refuses to be created without a `CallerScope`, and `CallerScope` has a private constructor, so the ordinary way to get a context runs through this check. The host turns `null` into a refusal, such as a `403` response, before any query runs.

The archive permission is tied to a tenant too. Someone may manage Birch's archive and be an ordinary member at Alder. `ArchivePermissionInOneTenantDoesNotCarryToAnother` covers that. A single "can view archives" flag would get it wrong even with a perfect tenant filter.

### Do not bake the tenant into the model

EF Core normally builds the model once and reuses it for every context of the same type. The filter must therefore read the tenant *through the context instance*, as `Scope.TenantId` does. This version looks equivalent:

```csharp
// DELIBERATELY WRONG
int currentTenant = TenantId;
modelBuilder.Entity<Document>()
    .HasQueryFilter(DocumentFilters.Tenant, d => d.TenantId == currentTenant)
```

The local variable's value becomes part of the shared model. In `ACapturedTenantIsReusedForTheNextTenant`, Alder's context runs first, and then Birch's context reads Alder's documents. A test that creates only one context cannot see this either.

The sample also sets the tenant once, in the constructor, and has no way to change it. A context that switched tenants would carry tracked entities from one into the other.

**Context pooling** needs extra care, because a pooled context is reused by later requests. Microsoft's guidance on [managing state in pooled contexts](https://learn.microsoft.com/en-us/ef/core/performance/advanced-performance-topics) rules out `OnConfiguring` as the place for a per-request tenant, because a reused instance does not go through it again. The guide's own factory assigns the tenant whenever it hands out a context. When there is no tenant, that example falls back to a default ID of `-1`; the approach in this article would refuse to hand out a context at all. The sample uses ordinary contexts, and pooling is untested here. If you adopt it, test that a reused context gets the new tenant and that an unresolved tenant is refused.

## What the Filters Reach, and What They Miss

Query filters are applied when EF Core translates a query over an entity type. That covers a lot, but it is not "all data access".

| Access path | Are the filters applied? | Test |
| --- | --- | --- |
| LINQ over `db.Documents` | Yes, unless lifted | `EachTenantSeesOnlyItsOwnActiveDocuments` |
| `FromSql` with a composable `SELECT` | Yes; EF Core wraps the SQL in its own query | `AComposableEntityQueryKeepsTheFilters` |
| `Database.SqlQuery<int>` | No; there is no entity type to filter | `ASqlQueryForPlainValuesHasNoFilters` |
| `FindAsync` | Yes if it has to query; no if the entity is already tracked | `FindFiltersWhenItQueriesButNotWhenTheEntityIsTracked`, `FindReturnsAnotherTenantsRowOnceItIsTracked` |
| `ExecuteUpdateAsync` and `ExecuteDeleteAsync` | Yes; they use the filters of their query, and lose them if you lift them | `ExecuteUpdateHonorsTheFiltersOfItsQuery`, `AScopedDeleteRemovesOnlyTheCallersActiveDocument` |
| `GetDatabaseValuesAsync` and `ReloadAsync` on a tracked entry | No; they read the stored row by its key | `RefreshingTheOriginalTenantTakesTheDocumentBack` |
| `SaveChangesAsync` | No | `SaveChangesDoesNotCheckTheTenantFilter` |
| Commands on the raw connection, other applications, reports | No; EF Core's query pipeline is not involved | Not tested as an application path |

The `FindAsync` row explains the `AsNoTracking()` in the archive query, and in the ordinary list too. [`FindAsync`](https://learn.microsoft.com/en-us/dotnet/api/microsoft.entityframeworkcore.dbcontext.findasync) returns a tracked entity without asking the database. If an archive query leaves deleted documents tracked, a later `FindAsync` in the same context returns one, although an ordinary query would not. The same goes for another tenant's row, if a query that lifted every filter left it tracked.

`AsNoTracking()` only keeps the archive query from adding rows to the context. It does not refresh what earlier work left there. In `ExecuteUpdateLeavesAnAlreadyTrackedEntityStale`, a document is renamed and then archived in one context, and `FindAsync` still returns a copy that says it is not deleted. Short-lived contexts make this less likely, but it can still happen within one operation. Do not use `FindAsync` alone to establish that a row belongs to the tenant or is still visible. When that matters, run a query that carries the conditions, and use `AsNoTracking()` if you only need to read the current values. `ReloadAsync` is no substitute: it copies the stored row into the tracked entity without applying either filter, as [a later test](#the-tracked-write-has-an-assumption) shows.

The `FromSql` row has a limit too. The filter is applied to the entities your SQL *returns*. It does not check what the SQL does inside, so a join, subquery, or aggregate over another tenant's rows needs its own tenant predicate and its own review.

### A join can hide a missing filter

Suppose folders have both filters, and notes, which must belong to a folder, have none. A developer lists notes together with their folders:

```csharp
db.Notes.Include(n => n.Folder)
```

Only Alder's notes come back. It looks as if notes are isolated, but they are not. Because the folder is required, EF Core uses an inner join, and a note whose folder is filtered out disappears with it. Remove the `Include` and the query returns Birch's note too. `IncludeHidesAMissingFilterOnTheDependent` runs both.

EF Core raises a model-validation warning for this shape, which `EfCoreWarnsAboutTheMissingFilter` confirms. Whether you see it depends on your logging configuration. The documentation describes the effect as a surprise about *missing* rows, and it is one: an active note in a deleted folder vanishes as well. With tenants, the more serious half is the query *without* the join. The rows that vanish are a clue that the other query exposes them.

The documentation offers two remedies. Making the navigation optional would keep the notes and leave them unscoped, so it does not help here. Matching filters on both entity types do, and `AFilterOnTheDependentScopesBothQueries` confirms that both queries then agree. The sample's note filter reaches the tenant through its folder. Storing `TenantId` on the dependent row avoids that join, but then something must keep the two values consistent.

The documentation lists two more limits. In an inheritance hierarchy, a filter can be defined only on the root entity type, so that is where a tenant filter has to go. And if filters refer to each other's entities in a circle, EF Core does not notice, and translating a query may never finish.

## Reads Are Scoped. Now the Writes.

`SaveChangesDoesNotCheckTheTenantFilter` uses a context that belongs to Alder and does two things. It adds a document whose `TenantId` is Birch. It also attaches an object carrying the ID of Birch's budget, without ever loading that row, and changes the title. Both writes succeed. The filters never took part, because nothing was queried.

A soft-delete filter does not change deleting either. It hides rows that are already marked. `Remove` and `ExecuteDeleteAsync` still delete the row for good, as `ASoftDeleteFilterDoesNotTurnRemoveIntoASoftDelete` shows. A `SaveChanges` override or interceptor can turn a tracked `Remove` into an update. It never sees `ExecuteDeleteAsync`, so rewrite those calls as updates, forbid them, or review them separately, and give any that remain the same tenant condition as the set-based update below.

So the store gives each write its own protection:

```csharp
// No tenant parameter: the new row belongs to the tenant the caller is working in.
var document = new Document { TenantId = db.Scope.TenantId, Title = title };
```

```csharp
// Tracked write: the filtered lookup establishes ownership when the row is loaded.
// This assumes that a document never moves to another tenant.
Document? document = await db.Documents
    .SingleOrDefaultAsync(d => d.Id == id, cancellationToken);
if (document is null)
{
    return false;
}
```

```csharp
// Set-based write: ownership is part of the UPDATE statement itself.
int rows = await db.Documents
    .Where(d => d.Id == id && d.TenantId == db.Scope.TenantId)
    .ExecuteUpdateAsync(
        set => set.SetProperty(d => d.IsDeleted, true), cancellationToken);
return rows == 1;
```

If you do need a permanent delete, scope it the same way:

```csharp
// Set-based delete: ownership is part of the DELETE statement itself.
int rows = await db.Documents
    .Where(d => d.Id == id && d.TenantId == db.Scope.TenantId)
    .ExecuteDeleteAsync(cancellationToken);
return rows == 1;
```

The store leaves this out, because its documents are archived, not deleted. `AScopedDeleteRemovesOnlyTheCallersActiveDocument` tests the query. It leaves Birch's document alone, and also Alder's archived one, because the visibility filter still applies. Purging an archive takes more than lifting `NotDeleted` by name, because that alone puts active documents within reach too. A purge should also require `d.IsDeleted`, keep the tenant condition, and have its own permission. The tests do not cover one.

`AnotherTenantsDocumentIsNotModified` tries to rename and archive Birch's budget from Alder's scope. Both return `false`, and the stored row, read afterward with a direct query and through a fresh context, is unchanged. An endpoint can answer both "it does not exist" and "it is not yours" with the same `404`, so that it does not confirm which IDs exist elsewhere.

### The tracked write has an assumption

The two writes are not equally strong. The set-based one checks the tenant in the same statement that changes the row. The tracked one checks it when the row is *loaded*, and the `UPDATE` that follows finds the row by its ID alone. If a document can move from one tenant to another, it can move in between. `ATrackedWriteDoesNotRecheckOwnership` does that, and Alder's title lands on a document that now belongs to Birch.

The sample's store assumes that documents never change tenant. Nothing in the entity or the database enforces that. If yours can, put the tenant in the write itself. For an operation like this rename, prefer a set-based update like the one above, which names the caller's tenant directly. As an extra layer for tracked writes, you can also mark the tenant as a [concurrency token](https://learn.microsoft.com/en-us/ef/core/saving/concurrency):

```csharp
modelBuilder.Entity<Document>().Property(d => d.TenantId).IsConcurrencyToken();
```

EF Core then adds the original `TenantId` to the condition of each tracked update, and throws `DbUpdateConcurrencyException` when no row matches. The tests show it rejecting both the transferred document and Birch's row attached with a false `TenantId`. A new row has no original value to compare, so inserts are not covered, and `CreateAsync` still depends on taking the tenant from the scope. For existing rows, the token compares with the value the context *believes*. A caller who can make your code attach a row with its real tenant gets past it. It is an extra condition, not an authorization check.

When a conflict may mean that the tenant changed, treat it as a refusal, not as something to smooth over. Other concurrency conflicts can have other answers. One documented way to resolve concurrency conflicts is to refresh the original values and save again. Here that is worse than having no token. In `RefreshingTheOriginalTenantTakesTheDocumentBack`, the retry succeeds, renames Birch's document, and moves it back to Alder, because the tracked copy still says that Alder owns it.

The same test shows how the other tenant's values got there: `GetDatabaseValuesAsync` returned Birch's row to Alder's context, so the query filters did not apply to it. `ReloadAsync` is not filtered either, and it writes those values straight into the tracked entity. Do not treat the result of either as authorized data, and do not show it to the caller. Before another attempt, abandon the failed context, create a new one for the caller's scope, load the row through the filters, and repeat the authorization check.

### What the store does not cover

These methods protect the operations that go through them, and only those. The sample's context still exposes `Documents`, so other code could write around the store. The sample also leaves out the question of which members may create, rename, archive, permanently delete, or purge; a real application must decide that as well.

A `SaveChanges` interceptor that checks `TenantId` is a common extra layer. It sees tracked changes only: `ExecuteUpdateAsync` and `ExecuteDeleteAsync` [do not interact with the change tracker](https://learn.microsoft.com/en-us/ef/core/saving/execute-insert-update-delete), and direct SQL does not pass through it either. It can also be told a comfortable story. The attached object in the test above *claims* to belong to Alder, so a check that looks only at its `TenantId` would pass. This article does not build one.

### When the database should enforce it too

Row-level security puts the rule in the database, where it can also cover SQL that EF Core never sees. The details vary by product and configuration. In [PostgreSQL](https://www.postgresql.org/docs/current/ddl-rowsecurity.html), for example, separate expressions can control which rows are visible and which may be written, but superusers and roles with `BYPASSRLS` always skip the policies, and table owners normally do. [SQL Server](https://learn.microsoft.com/en-us/sql/relational-databases/security/row-level-security) uses filter predicates to hide existing rows from reads, updates, and deletes, and block predicates to reject writes that break the rule. Its documentation says that they apply even to `dbo` users, who can nevertheless alter or drop the policy. In either case, the database must learn the current tenant from something it can trust, and with pooled connections that value has to be set correctly every time. It is a strong second layer, not a reason to skip the first. This article does not test it.

## Which Rule Applies to Which Operation

| Operation | Tenant scope | Visibility | Authorization | Notes |
| --- | --- | --- | --- | --- |
| Ordinary list | Filter applies | Filter applies | Membership in the tenant | The default; no exception needed |
| Archive view for one tenant | Filter still applies | Lifted by name, plus `Where(d => d.IsDeleted)` | A separate permission, in that tenant | Decide before sending the query |
| Administration across tenants | Deliberately absent | Depends on the task | A separate, narrow permission | Build it as its own path with its own audit trail, not as an option on this one; outside this sample |
| Create, rename, archive | Set or checked by the operation | Create: not applicable. Rename: filtered lookup. Archive: filtered update | Permission for that write | Filters do not validate `SaveChanges` |
| Permanent delete or purge | Filter applies, plus an explicit `TenantId` condition | Delete: filter applies, so only active documents. Purge: lifted by name, plus `d.IsDeleted` | A separate permission for each, in that tenant | Outside the store; the tests cover the delete, not the purge |
| Direct SQL, reports, other programs | Must be written into the SQL or enforced by the database | Same | Permission for that path | Review separately |

Filters are also not the only way to build this:

- **Explicit predicates** in every query are visible in review and easy to forget. They work well inside a small store class.
- **Named filters** make the safe behavior the default and each exception visible. They depend on EF Core and on nobody lifting them all.
- **A separate archive table or read model** removes the visibility exception from the main table. It needs its own tenant scope.
- **A database per tenant** makes a forgotten predicate far less dangerous, provided that the right database is chosen and its permissions keep others out. It costs more work in operations and migrations. A schema per tenant can look like a middle way, but Microsoft's [multi-tenancy guide](https://learn.microsoft.com/en-us/ef/core/miscellaneous/multitenancy) says that EF Core does not directly support it and does not recommend it.

## Do the Tests Notice?

A green test means more if you have seen it fail for the right reason. Each of these changes was made alone, in a copy of the sample:

| Mistake | Change to the appendix code | Failing cases, of 48 |
| --- | --- | --- |
| Archive view lifts every filter | `ListArchivedAsync`: call `IgnoreQueryFilters()` without names | 1 |
| Permission is not checked | `ListArchivedAsync`: replace the condition with one that is never true, `db.Scope.TenantId == 0` | 1 |
| Archive write is not scoped | `ArchiveAsync`: add `IgnoreQueryFilters()` and remove the `TenantId` condition | 1 |
| No tenant filter | `DocumentContext`: delete the `Tenant` filter | 10 |
| Tenant baked into the model | `DocumentContext`: copy `Scope.TenantId` into a local variable and compare with that | 3 |
| Archive rows are tracked | `ListArchivedAsync`: remove `AsNoTracking()` | 1 |
| Any authenticated identity is trusted | `CallerScope`: drop the `AuthenticationType` check | 1 |

What makes the tests work is not their number. The isolation tests use two tenants with both active and deleted documents, except for the one that deliberately shows why a single tenant is not enough. Where the cached model matters, two contexts for different tenants share it. Assertions on lists compare exact IDs, not counts. Writes are checked in the stored row.

They have limits. They describe these queries and commands, on SQLite, in an application whose code goes through this store. They do not establish that a whole production system is isolated, that another provider or a set of database roles behaves the same way, or that privileged code cannot step around the boundary.

## A Review You Can Do This Week

1. Search for `IgnoreQueryFilters`. For each call, write down the business reason and which filters it is meant to lift. Where named filters are available, a call without names that is meant to lift one filter is the bug from the opening. Where a call without names is necessary, check that every rule that should still apply is put back.
2. Search for `HasQueryFilter`. Look for two unnamed filters on one entity type, and for a tenant value that does not come through the context instance.
3. List the entity types that hold tenant data and have no tenant filter, starting with children of a filtered parent. Check that EF Core's warning about required navigations is not being filtered out of your logs, and look for it.
4. Add a second tenant to your test data, with active and deleted rows in both.
5. Test a caller with no membership, a tenant the caller does not belong to, an ambiguous choice, and tenant claims from an identity you do not trust. Each should be refused before a query runs.
6. Review writes, direct SQL, and set-based commands separately. For each one, say what checks ownership. Then search for `FindAsync`, `GetDatabaseValuesAsync`, and `ReloadAsync`, and their synchronous forms `Find`, `GetDatabaseValues`, and `Reload`, and say what establishes that the row still belongs to the tenant and may be shown.
7. When a result is unclear, read the generated SQL. Do not log real tenant data or parameter values to do it.
8. If you target a newer EF Core version than the one you tested, rerun the two-tenant tests on it.

A legitimate exception names one rule, has a reason, and has a test with somebody else's data in it.

## Continue Deeper

[Where Should Authorization Live in a .NET Application?](where-authorization-should-live-dotnet-application.md) places query filters and row-level security next to endpoint policies, services, and domain rules. Read it when you need to decide where the archive permission belongs.

[Passing Authentication Does Not Make Input Trustworthy](authentication-does-not-make-input-trustworthy.md) goes further into why a signed-in caller's tenant ID or document ID is still only a request.

[Your EF Core InMemory Test Passed. What Did It Prove?](ef-core-inmemory-test-what-it-proves.md) explains the open SQLite connection and fresh contexts used in these tests, and when you need the database you deploy.

[Data-Access Boundaries and Transaction Reasoning with EF Core](../../aspnetcore/data-access-boundaries-and-transaction-reasoning.md) covers the wider question of what belongs behind a store like this one.

### Related Work

- [Global query filters](https://learn.microsoft.com/en-us/ef/core/querying/filters), in the EF Core documentation, covers named filters, required navigations, and limitations.
- [What's new in EF Core 10](https://learn.microsoft.com/en-us/ef/core/what-is-new/ef-core-10.0/whatsnew#named-query-filters) introduces named filters.
- [Advanced performance topics](https://learn.microsoft.com/en-us/ef/core/performance/advanced-performance-topics), in the EF Core documentation, includes the pooled, multi-tenant factory.
- [ExecuteUpdate and ExecuteDelete](https://learn.microsoft.com/en-us/ef/core/saving/execute-insert-update-delete), in the EF Core documentation, explains how set-based writes differ from `SaveChanges`.
- [Handling concurrency conflicts](https://learn.microsoft.com/en-us/ef/core/saving/concurrency), in the EF Core documentation, explains concurrency tokens.
- [Testing without your production database system](https://learn.microsoft.com/en-us/ef/core/testing/testing-without-the-database), in the EF Core documentation, shows the open-connection pattern for SQLite that the tests follow.
- [SQL queries](https://learn.microsoft.com/en-us/ef/core/querying/sql-queries), in the EF Core documentation, explains which SQL EF Core can compose over.
- [Row security policies](https://www.postgresql.org/docs/current/ddl-rowsecurity.html), in the PostgreSQL documentation, describes policies and who bypasses them.

Documentation claims in this article are paraphrased.

---

## The Short Answer

Not necessarily. A soft-delete filter decides what is visible by default. A tenant filter decides whose rows a query can return. If both are lifted together, an archive view becomes a view of every tenant's archive, and a test with one tenant will not notice.

On EF Core 10 or 11, name the filters and lift only the one you mean. On earlier versions, contain the bypass and restore the tenant predicate in the same place. Take the tenant from trusted context, refuse the request when no single tenant can be established, and decide separately whether the caller may use the archive. Protect writes on their own, because `SaveChanges` does not check query filters. Then test all of it with two tenants.

---

## Appendix: Complete Code

The sample has three projects: a class library with the caller scope, context, and store; its tests; and a separate, self-contained test project for the older-version pattern on EF Core 9. Every file below was compiled and run as shown. The code was written for this article; keeping a SQLite connection open for the life of a test follows the pattern in Microsoft's [testing documentation](https://learn.microsoft.com/en-us/ef/core/testing/testing-without-the-database). It is offered under the MIT License, as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md).

The sample has no web host. Types and queries whose comments say `DELIBERATELY WRONG` exist to show a failure, and types marked `TEST FIXTURE ONLY` take shortcuts that an application should not. Do not copy either.

### Environment used for verification

- .NET SDK 10.0.405 with runtime 10.0.16, target framework `net10.0`, on Linux x64 (Ubuntu 24.04), in the default Debug configuration.
- `Microsoft.EntityFrameworkCore.Relational` and `.Sqlite` 10.0.16; `Microsoft.EntityFrameworkCore.Sqlite` 9.0.23 in the older-version project; xUnit v3 4.0.4, `Microsoft.NET.Test.Sdk` 18.13.0, and `xunit.runner.visualstudio` 4.0.2. The recorded run restored `SQLitePCLRaw.bundle_e_sqlite3` 2.1.14, and 2.1.13 in the older-version project, transitively. The older-version project also targets `net10.0`: EF Core 9 is built for .NET 8 and runs on later runtimes, so no older SDK is needed.
- Warnings treated as errors, with the `latest-recommended` .NET analyzers; all three projects built without warnings.
- The packages are not part of this article's original code and remain under their own licenses.

From the folder that contains `global.json`:

```bash
dotnet test --project Tests/Documents.Tests.csproj
dotnet test --project OlderVersion/Documents.OlderVersion.csproj
```

The first reported 48 passing cases, from 39 test methods, two of them theories. The second reported 2 passing tests. Both results were the same on three consecutive runs on December 30, 2026.

For the EF Core 11 run, a copy of the application and main test projects used SDK 11.0.101 with runtime 11.0.1. Three things were changed in the copy: the SDK version in `global.json` to `11.0.100`, the target framework to `net11.0`, and the two EF Core packages to 11.0.1. The C# source was the same, and all 48 cases passed on three consecutive runs.

### Project files

```text
global.json
App/Documents.csproj
App/CallerScope.cs
App/DocumentContext.cs
App/DocumentStore.cs
Tests/Documents.Tests.csproj
Tests/Usings.cs
Tests/TestDatabase.cs
Tests/FlawedFixtures.cs
Tests/ReadTests.cs
Tests/CallerScopeTests.cs
Tests/ReachTests.cs
Tests/WriteTests.cs
Tests/NavigationTests.cs
OlderVersion/Documents.OlderVersion.csproj
OlderVersion/Usings.cs
OlderVersion/CombinedFilterTests.cs
```

`global.json`:

```json
{
  "sdk": {
    "version": "10.0.100",
    "rollForward": "latestFeature"
  },
  "test": {
    "runner": "Microsoft.Testing.Platform"
  }
}
```

### Application code

`App/Documents.csproj`:

```xml
<Project Sdk="Microsoft.NET.Sdk">

  <PropertyGroup>
    <TargetFramework>net10.0</TargetFramework>
    <ImplicitUsings>enable</ImplicitUsings>
    <Nullable>enable</Nullable>
    <AnalysisLevel>latest-recommended</AnalysisLevel>
    <TreatWarningsAsErrors>true</TreatWarningsAsErrors>
  </PropertyGroup>

  <ItemGroup>
    <PackageReference Include="Microsoft.EntityFrameworkCore.Relational" Version="10.0.16" />
  </ItemGroup>

</Project>
```

`App/CallerScope.cs`:

```csharp
using System.Globalization;
using System.Security.Claims;

namespace Documents;

// Which tenant this caller is working in, and what the caller may do there.
// The constructor is private, so FromAuthenticated is the only way to obtain one.
public sealed class CallerScope
{
    // Only identities created by the application's own sign-in may carry tenant claims.
    // SAMPLE VALUE: replace it with the exact AuthenticationType your sign-in produces.
    // This is a label, not proof: the host must make sure nothing else creates identities
    // with it, and that outside claims of the types below are never copied into one.
    public const string TrustedAuthenticationType = "Documents.SignIn";

    // One claim of each type per tenant.
    public const string MemberClaim = "tenant.member";
    public const string ArchiveClaim = "tenant.archive.view";

    private CallerScope(int tenantId, bool canViewArchive)
    {
        TenantId = tenantId;
        CanViewArchive = canViewArchive;
    }

    public int TenantId { get; }
    public bool CanViewArchive { get; }

    // requestedTenant comes from the request. It can choose between the caller's own
    // tenants, and it can never add one. Null means "deny", never "every tenant".
    public static CallerScope? FromAuthenticated(ClaimsPrincipal user, string? requestedTenant)
    {
        ArgumentNullException.ThrowIfNull(user);

        HashSet<int> memberOf = TenantsIn(user, MemberClaim);

        int tenantId;
        if (requestedTenant is not null)
        {
            if (!TryParseTenant(requestedTenant, out tenantId) || !memberOf.Contains(tenantId))
            {
                return null;
            }
        }
        else if (memberOf.Count == 1)
        {
            tenantId = memberOf.Single();
        }
        else
        {
            return null;
        }

        // The permission is checked for the selected tenant, not for "any tenant".
        return new CallerScope(tenantId, TenantsIn(user, ArchiveClaim).Contains(tenantId));
    }

    private static HashSet<int> TenantsIn(ClaimsPrincipal user, string claimType)
    {
        var tenants = new HashSet<int>();
        foreach (ClaimsIdentity identity in user.Identities.Where(IsTrusted))
        {
            foreach (Claim claim in identity.FindAll(claimType))
            {
                if (TryParseTenant(claim.Value, out int tenantId))
                {
                    tenants.Add(tenantId);
                }
            }
        }

        return tenants;
    }

    private static bool IsTrusted(ClaimsIdentity identity) =>
        identity.IsAuthenticated
        && string.Equals(
            identity.AuthenticationType, TrustedAuthenticationType, StringComparison.Ordinal);

    private static bool TryParseTenant(string value, out int tenantId) =>
        int.TryParse(value, NumberStyles.None, CultureInfo.InvariantCulture, out tenantId)
        && tenantId > 0;
}
```

`App/DocumentContext.cs`:

```csharp
using Microsoft.EntityFrameworkCore;

namespace Documents;

public sealed class Document
{
    public int Id { get; set; }
    public int TenantId { get; set; }
    public required string Title { get; set; }
    public bool IsDeleted { get; set; }
}

public static class DocumentFilters
{
    public const string Tenant = "Tenant";
    public const string NotDeleted = "NotDeleted";
}

public sealed class DocumentContext : DbContext
{
    public DocumentContext(DbContextOptions<DocumentContext> options, CallerScope scope)
        : base(options)
    {
        ArgumentNullException.ThrowIfNull(scope);
        Scope = scope;
    }

    // Set once. A context serves one caller in one tenant for its whole life.
    public CallerScope Scope { get; }

    public DbSet<Document> Documents => Set<Document>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        ArgumentNullException.ThrowIfNull(modelBuilder);

        // Scope is read through the context instance, so each context supplies its own value
        // although EF Core builds this model once and reuses it.
        modelBuilder.Entity<Document>()
            .HasQueryFilter(DocumentFilters.Tenant, d => d.TenantId == Scope.TenantId)
            .HasQueryFilter(DocumentFilters.NotDeleted, d => !d.IsDeleted);
    }
}
```

`App/DocumentStore.cs`:

```csharp
using Microsoft.EntityFrameworkCore;

namespace Documents;

public sealed class DocumentStore(DocumentContext db)
{
    // AsNoTracking keeps both lists from leaving rows in the context, where a later
    // FindAsync could return them without applying the filters.
    public Task<List<Document>> ListActiveAsync(CancellationToken cancellationToken) =>
        db.Documents.AsNoTracking().OrderBy(d => d.Id).ToListAsync(cancellationToken);

    public async Task<List<Document>> ListArchivedAsync(CancellationToken cancellationToken)
    {
        // The decision comes first. Without it, no query is sent. A built-in exception keeps
        // the sample short; use your application's own way of reporting a refusal.
        if (!db.Scope.CanViewArchive)
        {
            throw new UnauthorizedAccessException("The caller may not view this tenant's archive.");
        }

        return await db.Documents
            .IgnoreQueryFilters([DocumentFilters.NotDeleted])
            .Where(d => d.IsDeleted)
            .AsNoTracking()
            .OrderBy(d => d.Id)
            .ToListAsync(cancellationToken);
    }

    // No tenant parameter: the new row belongs to the tenant the caller is working in.
    public async Task<int> CreateAsync(string title, CancellationToken cancellationToken)
    {
        var document = new Document { TenantId = db.Scope.TenantId, Title = title };
        db.Documents.Add(document);
        await db.SaveChangesAsync(cancellationToken);
        return document.Id;
    }

    // Tracked write: the filtered lookup establishes ownership when the row is loaded.
    // This assumes that a document never moves to another tenant.
    public async Task<bool> RenameAsync(int id, string title, CancellationToken cancellationToken)
    {
        Document? document = await db.Documents
            .SingleOrDefaultAsync(d => d.Id == id, cancellationToken);
        if (document is null)
        {
            return false;
        }

        document.Title = title;
        await db.SaveChangesAsync(cancellationToken);
        return true;
    }

    // Set-based write: ownership is part of the UPDATE statement itself. The tenant is
    // repeated here so that the write stays scoped even if someone lifts the filters.
    public async Task<bool> ArchiveAsync(int id, CancellationToken cancellationToken)
    {
        int rows = await db.Documents
            .Where(d => d.Id == id && d.TenantId == db.Scope.TenantId)
            .ExecuteUpdateAsync(
                set => set.SetProperty(d => d.IsDeleted, true), cancellationToken);
        return rows == 1;
    }
}
```

### Tests

`Tests/Documents.Tests.csproj`:

```xml
<Project Sdk="Microsoft.NET.Sdk">

  <PropertyGroup>
    <TargetFramework>net10.0</TargetFramework>
    <OutputType>Exe</OutputType>
    <ImplicitUsings>enable</ImplicitUsings>
    <Nullable>enable</Nullable>
    <AnalysisLevel>latest-recommended</AnalysisLevel>
    <TreatWarningsAsErrors>true</TreatWarningsAsErrors>
    <IsPackable>false</IsPackable>
    <IsTestProject>true</IsTestProject>
  </PropertyGroup>

  <ItemGroup>
    <PackageReference Include="Microsoft.EntityFrameworkCore.Sqlite" Version="10.0.16" />
    <PackageReference Include="Microsoft.NET.Test.Sdk" Version="18.13.0" />
    <PackageReference Include="xunit.runner.visualstudio" Version="4.0.2" />
    <PackageReference Include="xunit.v3" Version="4.0.4" />
  </ItemGroup>

  <ItemGroup>
    <ProjectReference Include="../App/Documents.csproj" />
  </ItemGroup>

</Project>
```

`Tests/Usings.cs`:

```csharp
global using Xunit;
```

`Tests/TestDatabase.cs`:

```csharp
using System.Data.Common;
using System.Globalization;
using System.Security.Claims;
using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;

namespace Documents.Tests;

// Two fictional tenants, each with active and archived documents.
internal static class Seed
{
    public const int Alder = 1;
    public const int Birch = 2;

    public const int AlderBudget = 11;
    public const int AlderRoster = 12;
    public const int AlderOldPlan = 13;
    public const int BirchBudget = 21;
    public const int BirchOldPlan = 22;
    public const int BirchOldMenu = 23;

    public static Document[] For(int tenantId) => tenantId switch
    {
        Alder =>
        [
            new() { Id = AlderBudget, TenantId = Alder, Title = "Alder budget" },
            new() { Id = AlderRoster, TenantId = Alder, Title = "Alder roster" },
            new() { Id = AlderOldPlan, TenantId = Alder, Title = "Alder old plan", IsDeleted = true },
        ],
        Birch =>
        [
            new() { Id = BirchBudget, TenantId = Birch, Title = "Birch budget" },
            new() { Id = BirchOldPlan, TenantId = Birch, Title = "Birch old plan", IsDeleted = true },
            new() { Id = BirchOldMenu, TenantId = Birch, Title = "Birch old menu", IsDeleted = true },
        ],
        _ => throw new ArgumentOutOfRangeException(nameof(tenantId)),
    };
}

internal static class Callers
{
    public static ClaimsPrincipal User(
        int[] memberOf, int[] archiveIn,
        string? authenticationType = CallerScope.TrustedAuthenticationType) =>
        new(new ClaimsIdentity(
            memberOf.Select(t => new Claim(CallerScope.MemberClaim, Text(t)))
                .Concat(archiveIn.Select(t => new Claim(CallerScope.ArchiveClaim, Text(t)))),
            authenticationType));

    public static CallerScope Member(int tenantId) =>
        CallerScope.FromAuthenticated(User([tenantId], []), null)!;

    public static CallerScope ArchiveViewer(int tenantId) =>
        CallerScope.FromAuthenticated(User([tenantId], [tenantId]), null)!;

    private static string Text(int tenantId) => tenantId.ToString(CultureInfo.InvariantCulture);
}

// One SQLite in-memory database per test. It lives as long as this connection stays open.
internal sealed class TestDatabase : IAsyncDisposable
{
    private readonly SqliteConnection _connection =
        new("Data Source=:memory:;Foreign Keys=True");

    public CommandLog Commands { get; } = new();

    public static async Task<TestDatabase> CreateAsync(params int[] tenants)
    {
        CancellationToken ct = TestContext.Current.CancellationToken;
        var database = new TestDatabase();
        await database._connection.OpenAsync(ct);

        await using (DocumentContext db = database.NewContext(Callers.Member(tenants[0])))
        {
            await db.Database.EnsureCreatedAsync(ct);
        }

        foreach (int tenant in tenants)
        {
            await using DocumentContext db = database.NewContext(Callers.Member(tenant));
            db.Documents.AddRange(Seed.For(tenant));
            await db.SaveChangesAsync(ct);
        }

        database.Commands.Texts.Clear();
        return database;
    }

    public static Task<TestDatabase> CreateWithTwoTenantsAsync() =>
        CreateAsync(Seed.Alder, Seed.Birch);

    public DocumentContext NewContext(CallerScope scope) =>
        new(Options<DocumentContext>(), scope);

    public DbContextOptions<TContext> Options<TContext>() where TContext : DbContext =>
        new DbContextOptionsBuilder<TContext>()
            .UseSqlite(_connection)
            .AddInterceptors(Commands)
            .Options;

    // Reads a stored row directly, so that no filter or tracked state can hide the answer.
    public async Task<(int TenantId, string Title, bool IsDeleted)> StoredAsync(int id)
    {
        await using SqliteCommand command = _connection.CreateCommand();
        command.CommandText = "SELECT TenantId, Title, IsDeleted FROM Documents WHERE Id = $id";
        command.Parameters.AddWithValue("$id", id);
        await using SqliteDataReader reader =
            await command.ExecuteReaderAsync(TestContext.Current.CancellationToken);
        Assert.True(await reader.ReadAsync(TestContext.Current.CancellationToken));
        return (reader.GetInt32(0), reader.GetString(1), reader.GetBoolean(2));
    }

    public ValueTask DisposeAsync() => _connection.DisposeAsync();
}

// Records every command that EF Core is about to send through its asynchronous methods.
internal sealed class CommandLog : DbCommandInterceptor
{
    public List<string> Texts { get; } = [];

    public override ValueTask<InterceptionResult<DbDataReader>> ReaderExecutingAsync(
        DbCommand command, CommandEventData eventData,
        InterceptionResult<DbDataReader> result, CancellationToken cancellationToken = default)
    {
        Texts.Add(command.CommandText);
        return ValueTask.FromResult(result);
    }

    public override ValueTask<InterceptionResult<int>> NonQueryExecutingAsync(
        DbCommand command, CommandEventData eventData,
        InterceptionResult<int> result, CancellationToken cancellationToken = default)
    {
        Texts.Add(command.CommandText);
        return ValueTask.FromResult(result);
    }

    public override ValueTask<InterceptionResult<object>> ScalarExecutingAsync(
        DbCommand command, CommandEventData eventData,
        InterceptionResult<object> result, CancellationToken cancellationToken = default)
    {
        Texts.Add(command.CommandText);
        return ValueTask.FromResult(result);
    }
}
```

`Tests/FlawedFixtures.cs`:

```csharp
using Microsoft.EntityFrameworkCore;

namespace Documents.Tests;

// DELIBERATELY WRONG. These exist only so that tests can show what goes wrong.
internal static class FlawedArchive
{
    // Meant to show one tenant's archive. Lifts every filter, the tenant filter included.
    public static Task<List<Document>> ListAsync(DocumentContext db, CancellationToken ct) =>
        db.Documents
            .IgnoreQueryFilters()
            .Where(d => d.IsDeleted)
            .AsNoTracking()
            .OrderBy(d => d.Id)
            .ToListAsync(ct);
}

// DELIBERATELY WRONG. The second unnamed filter replaces the first.
internal sealed class OverwrittenFilterContext(
    DbContextOptions<OverwrittenFilterContext> options, int tenantId) : DbContext(options)
{
    public int TenantId { get; } = tenantId;
    public DbSet<Document> Documents => Set<Document>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Document>().HasQueryFilter(d => d.TenantId == TenantId);
        modelBuilder.Entity<Document>().HasQueryFilter(d => !d.IsDeleted);
    }
}

// DELIBERATELY WRONG. The local variable is copied into a model that EF Core reuses.
internal sealed class CapturedTenantContext(
    DbContextOptions<CapturedTenantContext> options, int tenantId) : DbContext(options)
{
    public int TenantId { get; } = tenantId;
    public DbSet<Document> Documents => Set<Document>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        int currentTenant = TenantId;
        modelBuilder.Entity<Document>()
            .HasQueryFilter(DocumentFilters.Tenant, d => d.TenantId == currentTenant)
            .HasQueryFilter(DocumentFilters.NotDeleted, d => !d.IsDeleted);
    }
}

// TEST FIXTURE ONLY. Accepts any tenant; an application context should take a CallerScope.
// Shows that EF Core rejects a mix of named and unnamed filters.
internal sealed class MixedFilterContext(
    DbContextOptions<MixedFilterContext> options, int tenantId) : DbContext(options)
{
    public int TenantId { get; } = tenantId;
    public DbSet<Document> Documents => Set<Document>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Document>().HasQueryFilter(d => d.TenantId == TenantId);
        modelBuilder.Entity<Document>()
            .HasQueryFilter(DocumentFilters.NotDeleted, d => !d.IsDeleted);
    }
}
```

`Tests/ReadTests.cs`:

```csharp
using Microsoft.EntityFrameworkCore;

namespace Documents.Tests;

public class ReadTests
{
    private static CancellationToken Ct => TestContext.Current.CancellationToken;

    [Fact]
    public async Task EachTenantSeesOnlyItsOwnActiveDocuments()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext alder = database.NewContext(Callers.Member(Seed.Alder));
        await using DocumentContext birch = database.NewContext(Callers.Member(Seed.Birch));

        // Both contexts use one cached model, and still filter by their own tenant.
        Assert.Same(alder.Model, birch.Model);
        AssertRows(
            await new DocumentStore(alder).ListActiveAsync(Ct),
            Seed.Alder, Seed.AlderBudget, Seed.AlderRoster);
        AssertRows(
            await new DocumentStore(birch).ListActiveAsync(Ct),
            Seed.Birch, Seed.BirchBudget);
        AssertRows(
            await new DocumentStore(alder).ListActiveAsync(Ct),
            Seed.Alder, Seed.AlderBudget, Seed.AlderRoster);
    }

    [Fact]
    public async Task ArchiveViewShowsOnlyTheCallersTenant()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext alder = database.NewContext(Callers.ArchiveViewer(Seed.Alder));
        await using DocumentContext birch = database.NewContext(Callers.ArchiveViewer(Seed.Birch));

        AssertRows(
            await new DocumentStore(alder).ListArchivedAsync(Ct), Seed.Alder, Seed.AlderOldPlan);
        AssertRows(
            await new DocumentStore(birch).ListArchivedAsync(Ct),
            Seed.Birch, Seed.BirchOldPlan, Seed.BirchOldMenu);

        // The exception belonged to that one query. The ordinary list is unchanged.
        AssertRows(
            await new DocumentStore(alder).ListActiveAsync(Ct),
            Seed.Alder, Seed.AlderBudget, Seed.AlderRoster);
    }

    [Fact]
    public async Task ArchiveRowsAreNotTracked()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext db = database.NewContext(Callers.ArchiveViewer(Seed.Alder));

        Assert.NotEmpty(await new DocumentStore(db).ListArchivedAsync(Ct));

        Assert.Empty(db.ChangeTracker.Entries());
        Assert.Null(await db.Documents.FindAsync([Seed.AlderOldPlan], Ct));
    }

    [Fact]
    public async Task WithoutThePermissionNoArchiveQueryIsSent()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext db = database.NewContext(Callers.Member(Seed.Alder));
        var store = new DocumentStore(db);

        await Assert.ThrowsAsync<UnauthorizedAccessException>(() => store.ListArchivedAsync(Ct));
        Assert.Empty(database.Commands.Texts);

        // The log does record queries, so the empty log above means something.
        await store.ListActiveAsync(Ct);
        Assert.Single(database.Commands.Texts);
    }

    [Fact]
    public async Task WithOneTenantTheBroadArchiveLooksCorrect()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync(Seed.Alder);
        await using DocumentContext db = database.NewContext(Callers.ArchiveViewer(Seed.Alder));

        AssertRows(await FlawedArchive.ListAsync(db, Ct), Seed.Alder, Seed.AlderOldPlan);
    }

    [Fact]
    public async Task WithTwoTenantsTheBroadArchiveLeaks()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext db = database.NewContext(Callers.ArchiveViewer(Seed.Alder));

        List<Document> rows = await FlawedArchive.ListAsync(db, Ct);

        Assert.Equal(
            [Seed.AlderOldPlan, Seed.BirchOldPlan, Seed.BirchOldMenu], rows.Select(d => d.Id));
        Assert.Contains(rows, d => d.TenantId == Seed.Birch);
    }

    [Fact]
    public async Task ASecondUnnamedFilterReplacesTheFirst()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using var db = new OverwrittenFilterContext(
            database.Options<OverwrittenFilterContext>(), Seed.Alder);

        List<int> ids = await db.Documents.OrderBy(d => d.Id).Select(d => d.Id).ToListAsync(Ct);

        // Deleted rows are hidden, but the tenant filter is gone.
        Assert.Equal([Seed.AlderBudget, Seed.AlderRoster, Seed.BirchBudget], ids);
    }

    [Fact]
    public async Task ACapturedTenantIsReusedForTheNextTenant()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        DbContextOptions<CapturedTenantContext> options = database.Options<CapturedTenantContext>();

        await using (var alder = new CapturedTenantContext(options, Seed.Alder))
        {
            Assert.Equal(2, await alder.Documents.CountAsync(Ct));
        }

        await using var birch = new CapturedTenantContext(options, Seed.Birch);
        List<Document> rows = await birch.Documents.OrderBy(d => d.Id).ToListAsync(Ct);

        // The Birch context reads Alder's documents.
        AssertRows(rows, Seed.Alder, Seed.AlderBudget, Seed.AlderRoster);
    }

    [Fact]
    public async Task NamedAndUnnamedFiltersCannotBeMixed()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using var db = new MixedFilterContext(
            database.Options<MixedFilterContext>(), Seed.Alder);

        Assert.Throws<InvalidOperationException>(() => db.Model);
    }

    [Fact]
    public async Task AnUnknownFilterNameLiftsNothing()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext db = database.NewContext(Callers.ArchiveViewer(Seed.Alder));

        List<Document> rows = await db.Documents
            .IgnoreQueryFilters(["NotDeletd"]).OrderBy(d => d.Id).ToListAsync(Ct);

        AssertRows(rows, Seed.Alder, Seed.AlderBudget, Seed.AlderRoster);
    }

    // Compares exact IDs and ownership. A count alone could be right by accident.
    private static void AssertRows(List<Document> rows, int tenantId, params int[] ids)
    {
        Assert.Equal(ids, rows.Select(d => d.Id));
        Assert.All(rows, d => Assert.Equal(tenantId, d.TenantId));
    }
}
```

`Tests/CallerScopeTests.cs`:

```csharp
using System.Security.Claims;
using Microsoft.EntityFrameworkCore;

namespace Documents.Tests;

public class CallerScopeTests
{
    [Theory]
    [InlineData(null)]          // Two memberships and no choice: ambiguous.
    [InlineData("3")]           // Not a member.
    [InlineData("")]
    [InlineData("0")]
    [InlineData("-1")]
    [InlineData(" 1")]
    [InlineData("1,2")]
    [InlineData("alder")]
    [InlineData("99999999999")]
    public void AnUnusableSelectionIsDenied(string? requested) =>
        Assert.Null(CallerScope.FromAuthenticated(
            Callers.User([Seed.Alder, Seed.Birch], []), requested));

    [Theory]
    [InlineData(null)]
    [InlineData("1")]
    public void NoMembershipIsDenied(string? requested) =>
        Assert.Null(CallerScope.FromAuthenticated(Callers.User([], []), requested));

    [Fact]
    public void ClaimsOfAnUnauthenticatedIdentityAreIgnored()
    {
        ClaimsPrincipal user = Callers.User([Seed.Alder], [Seed.Alder], authenticationType: null);
        Assert.Null(CallerScope.FromAuthenticated(user, "1"));
    }

    [Fact]
    public void ClaimsOfAnotherAuthenticatedIdentityAreIgnored()
    {
        // Signed in to Alder by the application, and also authenticated by something else,
        // which claims Birch membership and archive permission in both tenants.
        ClaimsPrincipal user = WithSecondIdentity("Partner");
        Assert.Null(CallerScope.FromAuthenticated(user, "2"));
        Assert.False(CallerScope.FromAuthenticated(user, "1")!.CanViewArchive);

        // The same claims are accepted from the trusted type, so only the type made a difference.
        ClaimsPrincipal trusted = WithSecondIdentity(CallerScope.TrustedAuthenticationType);
        Assert.True(CallerScope.FromAuthenticated(trusted, "2")!.CanViewArchive);
        Assert.True(CallerScope.FromAuthenticated(trusted, "1")!.CanViewArchive);

        static ClaimsPrincipal WithSecondIdentity(string authenticationType)
        {
            ClaimsPrincipal user = Callers.User([Seed.Alder], []);
            user.AddIdentities(Callers.User(
                [Seed.Birch], [Seed.Alder, Seed.Birch], authenticationType).Identities);
            return user;
        }
    }

    [Fact]
    public void AMissingSelectionIsAcceptedOnlyForASingleMembership()
    {
        Assert.Equal(
            Seed.Alder,
            CallerScope.FromAuthenticated(Callers.User([Seed.Alder], []), null)!.TenantId);
        Assert.Null(
            CallerScope.FromAuthenticated(Callers.User([Seed.Alder, Seed.Birch], []), null));
    }

    [Fact]
    public void AMemberOfTwoTenantsMayChooseEither()
    {
        ClaimsPrincipal user = Callers.User([Seed.Alder, Seed.Birch], []);
        Assert.Equal(Seed.Alder, CallerScope.FromAuthenticated(user, "1")!.TenantId);
        Assert.Equal(Seed.Birch, CallerScope.FromAuthenticated(user, "2")!.TenantId);
    }

    [Fact]
    public void ArchivePermissionInOneTenantDoesNotCarryToAnother()
    {
        ClaimsPrincipal user = Callers.User([Seed.Alder, Seed.Birch], [Seed.Birch]);
        Assert.False(CallerScope.FromAuthenticated(user, "1")!.CanViewArchive);
        Assert.True(CallerScope.FromAuthenticated(user, "2")!.CanViewArchive);
    }

    [Fact]
    public void ArchivePermissionWithoutMembershipIsDenied() =>
        Assert.Null(CallerScope.FromAuthenticated(Callers.User([], [Seed.Alder]), "1"));

    [Fact]
    public void AContextCannotBeCreatedWithoutAScope()
    {
        DbContextOptions<DocumentContext> options =
            new DbContextOptionsBuilder<DocumentContext>().UseSqlite("Data Source=:memory:").Options;
        Assert.Throws<ArgumentNullException>(() => new DocumentContext(options, null!));
    }
}
```

`Tests/ReachTests.cs`:

```csharp
using Microsoft.EntityFrameworkCore;

namespace Documents.Tests;

// What the filters reach, and what they do not.
public class ReachTests
{
    private static CancellationToken Ct => TestContext.Current.CancellationToken;

    [Fact]
    public async Task AComposableEntityQueryKeepsTheFilters()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext db = database.NewContext(Callers.Member(Seed.Alder));

        List<int> ids = await db.Documents
            .FromSql($"SELECT * FROM Documents")
            .OrderBy(d => d.Id).Select(d => d.Id).ToListAsync(Ct);

        Assert.Equal([Seed.AlderBudget, Seed.AlderRoster], ids);
    }

    [Fact]
    public async Task ASqlQueryForPlainValuesHasNoFilters()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext db = database.NewContext(Callers.Member(Seed.Alder));

        List<int> ids = await db.Database
            .SqlQuery<int>($"SELECT Id AS Value FROM Documents ORDER BY Id").ToListAsync(Ct);

        Assert.Equal(
            [Seed.AlderBudget, Seed.AlderRoster, Seed.AlderOldPlan,
             Seed.BirchBudget, Seed.BirchOldPlan, Seed.BirchOldMenu], ids);
    }

    [Fact]
    public async Task FindFiltersWhenItQueriesButNotWhenTheEntityIsTracked()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext db = database.NewContext(Callers.ArchiveViewer(Seed.Alder));

        Assert.Null(await db.Documents.FindAsync([Seed.AlderOldPlan], Ct));
        Assert.Null(await db.Documents.FindAsync([Seed.BirchBudget], Ct));

        // An archive query without AsNoTracking leaves the archived row in the context.
        await db.Documents.IgnoreQueryFilters([DocumentFilters.NotDeleted]).ToListAsync(Ct);

        Assert.NotNull(await db.Documents.FindAsync([Seed.AlderOldPlan], Ct));
        Assert.Null(await db.Documents.SingleOrDefaultAsync(d => d.Id == Seed.AlderOldPlan, Ct));
        Assert.Null(await db.Documents.FindAsync([Seed.BirchBudget], Ct));
    }

    [Fact]
    public async Task FindReturnsAnotherTenantsRowOnceItIsTracked()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext db = database.NewContext(Callers.Member(Seed.Alder));

        Assert.Null(await db.Documents.FindAsync([Seed.BirchBudget], Ct));

        // DELIBERATELY WRONG. Lifts every filter and tracks the results.
        await db.Documents.IgnoreQueryFilters().ToListAsync(Ct);

        Document? found = await db.Documents.FindAsync([Seed.BirchBudget], Ct);
        Assert.Equal(Seed.Birch, found!.TenantId);
    }

    [Fact]
    public async Task ExecuteUpdateLeavesAnAlreadyTrackedEntityStale()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext db = database.NewContext(Callers.Member(Seed.Alder));
        var store = new DocumentStore(db);

        Assert.True(await store.RenameAsync(Seed.AlderBudget, "Alder budget v2", Ct));
        Assert.True(await store.ArchiveAsync(Seed.AlderBudget, Ct));

        // The row is archived, but the copy tracked by the rename still says otherwise.
        Document? found = await db.Documents.FindAsync([Seed.AlderBudget], Ct);
        Assert.False(found!.IsDeleted);
        Assert.True((await database.StoredAsync(Seed.AlderBudget)).IsDeleted);
    }

    [Fact]
    public async Task ASoftDeleteFilterDoesNotTurnRemoveIntoASoftDelete()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext db = database.NewContext(Callers.Member(Seed.Alder));

        db.Documents.Remove(await db.Documents.SingleAsync(d => d.Id == Seed.AlderBudget, Ct));
        await db.SaveChangesAsync(Ct);
        await db.Documents.Where(d => d.Id == Seed.AlderRoster).ExecuteDeleteAsync(Ct);

        // Neither row is hidden. Both are gone.
        Assert.Equal(
            [Seed.AlderOldPlan],
            await db.Documents.IgnoreQueryFilters([DocumentFilters.NotDeleted])
                .Select(d => d.Id).ToListAsync(Ct));
    }

    [Fact]
    public async Task ExecuteUpdateHonorsTheFiltersOfItsQuery()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext db = database.NewContext(Callers.Member(Seed.Alder));

        int filtered = await db.Documents
            .Where(d => d.Id == Seed.BirchBudget)
            .ExecuteUpdateAsync(set => set.SetProperty(d => d.Title, "Changed"), Ct);
        Assert.Equal(0, filtered);

        // Lifting the filters widens the write exactly as it widens a read.
        int unfiltered = await db.Documents
            .IgnoreQueryFilters()
            .Where(d => d.Id == Seed.BirchBudget)
            .ExecuteUpdateAsync(set => set.SetProperty(d => d.Title, "Changed"), Ct);
        Assert.Equal(1, unfiltered);
    }

    [Fact]
    public async Task SaveChangesDoesNotCheckTheTenantFilter()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext db = database.NewContext(Callers.Member(Seed.Alder));

        // An insert for the other tenant.
        var planted = new Document { TenantId = Seed.Birch, Title = "Planted" };
        db.Documents.Add(planted);

        // An update of the other tenant's row, from an ID that was never looked up.
        var stub = new Document { Id = Seed.BirchBudget, TenantId = Seed.Alder, Title = "" };
        db.Documents.Attach(stub);
        stub.Title = "Changed";

        await db.SaveChangesAsync(Ct);

        Assert.Equal(
            (Seed.Birch, "Planted", false), await database.StoredAsync(planted.Id));
        Assert.Equal(
            (Seed.Birch, "Changed", false), await database.StoredAsync(Seed.BirchBudget));
    }
}
```

`Tests/WriteTests.cs`:

```csharp
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;

namespace Documents.Tests;

// TEST FIXTURE ONLY. Accepts any tenant; an application context should take a CallerScope.
// The same model with TenantId as a concurrency token, so that a tracked UPDATE or DELETE
// also requires the stored tenant to match the one the context believes the row has.
internal sealed class TenantTokenContext(
    DbContextOptions<TenantTokenContext> options, int tenantId) : DbContext(options)
{
    public int TenantId { get; } = tenantId;
    public DbSet<Document> Documents => Set<Document>();

    protected override void OnModelCreating(ModelBuilder modelBuilder) =>
        modelBuilder.Entity<Document>()
            .HasQueryFilter(DocumentFilters.Tenant, d => d.TenantId == TenantId)
            .HasQueryFilter(DocumentFilters.NotDeleted, d => !d.IsDeleted)
            .Property(d => d.TenantId).IsConcurrencyToken();
}

public class WriteTests
{
    private static CancellationToken Ct => TestContext.Current.CancellationToken;

    [Fact]
    public async Task CreateAssignsTheCallersTenant()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        int id;
        await using (DocumentContext db = database.NewContext(Callers.Member(Seed.Birch)))
        {
            id = await new DocumentStore(db).CreateAsync("Birch notes", Ct);
        }

        Assert.Equal((Seed.Birch, "Birch notes", false), await database.StoredAsync(id));

        await using DocumentContext fresh = database.NewContext(Callers.Member(Seed.Alder));
        Assert.DoesNotContain(
            await new DocumentStore(fresh).ListActiveAsync(Ct), d => d.Id == id);
    }

    [Fact]
    public async Task ATenantCanChangeItsOwnDocuments()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using (DocumentContext db = database.NewContext(Callers.Member(Seed.Alder)))
        {
            var store = new DocumentStore(db);
            Assert.True(await store.RenameAsync(Seed.AlderBudget, "Alder budget v2", Ct));
            Assert.True(await store.ArchiveAsync(Seed.AlderRoster, Ct));
        }

        Assert.Equal(
            (Seed.Alder, "Alder budget v2", false), await database.StoredAsync(Seed.AlderBudget));
        Assert.Equal(
            (Seed.Alder, "Alder roster", true), await database.StoredAsync(Seed.AlderRoster));
    }

    [Fact]
    public async Task AnotherTenantsDocumentIsNotModified()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using (DocumentContext db = database.NewContext(Callers.ArchiveViewer(Seed.Alder)))
        {
            var store = new DocumentStore(db);
            Assert.False(await store.RenameAsync(Seed.BirchBudget, "Changed", Ct));
            Assert.False(await store.ArchiveAsync(Seed.BirchBudget, Ct));
        }

        Assert.Equal(
            (Seed.Birch, "Birch budget", false), await database.StoredAsync(Seed.BirchBudget));

        await using DocumentContext fresh = database.NewContext(Callers.Member(Seed.Birch));
        Document row = Assert.Single(await new DocumentStore(fresh).ListActiveAsync(Ct));
        Assert.Equal((Seed.BirchBudget, "Birch budget"), (row.Id, row.Title));
    }

    [Fact]
    public async Task AScopedDeleteRemovesOnlyTheCallersActiveDocument()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext db = database.NewContext(Callers.Member(Seed.Alder));

        Assert.Equal(0, await DeleteAsync(Seed.BirchBudget));
        Assert.Equal(0, await DeleteAsync(Seed.AlderOldPlan)); // Archived, so still filtered.
        Assert.Equal(1, await DeleteAsync(Seed.AlderBudget));

        Assert.Equal(
            [Seed.AlderRoster, Seed.AlderOldPlan,
             Seed.BirchBudget, Seed.BirchOldPlan, Seed.BirchOldMenu],
            await db.Documents.IgnoreQueryFilters()
                .OrderBy(d => d.Id).Select(d => d.Id).ToListAsync(Ct));

        Task<int> DeleteAsync(int id) => db.Documents
            .Where(d => d.Id == id && d.TenantId == db.Scope.TenantId)
            .ExecuteDeleteAsync(Ct);
    }

    [Fact]
    public async Task ATrackedWriteDoesNotRecheckOwnership()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using DocumentContext db = database.NewContext(Callers.Member(Seed.Alder));

        Document document = await db.Documents.SingleAsync(d => d.Id == Seed.AlderBudget, Ct);
        await MoveToBirchAsync(db, Seed.AlderBudget);
        document.Title = "Changed by Alder";
        await db.SaveChangesAsync(Ct);

        // The document belonged to Birch when Alder's change was saved.
        Assert.Equal(
            (Seed.Birch, "Changed by Alder", false), await database.StoredAsync(Seed.AlderBudget));
    }

    [Fact]
    public async Task ATenantConcurrencyTokenRejectsATransferredRow()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using var db = new TenantTokenContext(
            database.Options<TenantTokenContext>(), Seed.Alder);

        Document document = await db.Documents.SingleAsync(d => d.Id == Seed.AlderBudget, Ct);
        await MoveToBirchAsync(db, Seed.AlderBudget);
        document.Title = "Changed by Alder";

        await Assert.ThrowsAsync<DbUpdateConcurrencyException>(() => db.SaveChangesAsync(Ct));
        Assert.Equal(
            (Seed.Birch, "Alder budget", false), await database.StoredAsync(Seed.AlderBudget));
    }

    [Fact]
    public async Task ATenantConcurrencyTokenRejectsAFalseClaimOfOwnership()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using var db = new TenantTokenContext(
            database.Options<TenantTokenContext>(), Seed.Alder);

        // Birch's ID, attached as if it were Alder's row.
        var stub = new Document { Id = Seed.BirchBudget, TenantId = Seed.Alder, Title = "" };
        db.Documents.Attach(stub);
        stub.Title = "Changed by Alder";

        await Assert.ThrowsAsync<DbUpdateConcurrencyException>(() => db.SaveChangesAsync(Ct));
        Assert.Equal(
            (Seed.Birch, "Birch budget", false), await database.StoredAsync(Seed.BirchBudget));
    }

    [Fact]
    public async Task RefreshingTheOriginalTenantTakesTheDocumentBack()
    {
        await using TestDatabase database = await TestDatabase.CreateWithTwoTenantsAsync();
        await using var db = new TenantTokenContext(
            database.Options<TenantTokenContext>(), Seed.Alder);

        Document document = await db.Documents.SingleAsync(d => d.Id == Seed.AlderBudget, Ct);
        await MoveToBirchAsync(db, Seed.AlderBudget);
        document.Title = "Changed by Alder";
        DbUpdateConcurrencyException error = await Assert.ThrowsAsync<DbUpdateConcurrencyException>(
            () => db.SaveChangesAsync(Ct));

        // The query filters do not apply here: Alder's context receives Birch's values.
        EntityEntry entry = Assert.Single(error.Entries);
        PropertyValues? stored = await entry.GetDatabaseValuesAsync(Ct);
        Assert.Equal(Seed.Birch, stored!.GetValue<int>(nameof(Document.TenantId)));

        // ReloadAsync is not filtered either. It copies Birch's values into the tracked entity.
        await using (DocumentContext other = database.NewContext(Callers.Member(Seed.Alder)))
        {
            var stub = new Document { Id = Seed.AlderBudget, TenantId = Seed.Alder, Title = "" };
            await other.Attach(stub).ReloadAsync(Ct);
            Assert.Equal((Seed.Birch, "Alder budget"), (stub.TenantId, stub.Title));
        }

        // DELIBERATELY WRONG. Accepts the stored tenant as the new expectation and retries.
        entry.OriginalValues.SetValues(stored);
        await db.SaveChangesAsync(Ct);

        // Birch's document has been renamed and moved back to Alder.
        Assert.Equal(
            (Seed.Alder, "Changed by Alder", false), await database.StoredAsync(Seed.AlderBudget));
    }

    // Stands in for another process that transfers a document between the read and the write.
    private static Task<int> MoveToBirchAsync(DbContext db, int id) =>
        db.Database.ExecuteSqlAsync(
            $"UPDATE Documents SET TenantId = {Seed.Birch} WHERE Id = {id}", Ct);
}
```

`Tests/NavigationTests.cs`:

```csharp
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;

namespace Documents.Tests;

public sealed class Folder
{
    public int Id { get; set; }
    public int TenantId { get; set; }
    public bool IsDeleted { get; set; }
}

public sealed class Note
{
    public int Id { get; set; }
    public int FolderId { get; set; }
    public Folder Folder { get; set; } = null!;
    public bool IsDeleted { get; set; }
}

// TEST FIXTURE ONLY. Accepts any tenant, as do the two contexts derived from it.
// An application context should take a CallerScope, as DocumentContext does.
// Folders are filtered. Notes are filtered only when filterNotes is true.
internal abstract class NotesContext(DbContextOptions options, bool filterNotes) : DbContext(options)
{
    public int TenantId { get; init; }
    public DbSet<Folder> Folders => Set<Folder>();
    public DbSet<Note> Notes => Set<Note>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Folder>()
            .HasQueryFilter(DocumentFilters.Tenant, f => f.TenantId == TenantId)
            .HasQueryFilter(DocumentFilters.NotDeleted, f => !f.IsDeleted);

        if (filterNotes)
        {
            modelBuilder.Entity<Note>()
                .HasQueryFilter(DocumentFilters.Tenant, n => n.Folder.TenantId == TenantId)
                .HasQueryFilter(DocumentFilters.NotDeleted, n => !n.IsDeleted);
        }
    }
}

// DELIBERATELY WRONG. EF Core raises a warning about this model, and the query still runs.
internal sealed class UnfilteredNotesContext(DbContextOptions<UnfilteredNotesContext> options)
    : NotesContext(options, filterNotes: false);

internal sealed class FilteredNotesContext(DbContextOptions<FilteredNotesContext> options)
    : NotesContext(options, filterNotes: true);

public class NavigationTests
{
    private const int AlderNote = 1;
    private const int AlderDeletedNote = 2;
    private const int AlderNoteInDeletedFolder = 3;
    private const int BirchNote = 4;

    private static CancellationToken Ct => TestContext.Current.CancellationToken;

    [Fact]
    public async Task IncludeHidesAMissingFilterOnTheDependent()
    {
        await using NotesDatabase database = await NotesDatabase.CreateAsync();
        await using var db = new UnfilteredNotesContext(database.Options<UnfilteredNotesContext>())
            { TenantId = Seed.Alder };

        // Alone, the query returns every tenant's notes.
        Assert.Equal(
            [AlderNote, AlderDeletedNote, AlderNoteInDeletedFolder, BirchNote],
            await Ids(db.Notes));

        // With Include, the inner join to the filtered folders drops rows, Birch's among them.
        Assert.Equal([AlderNote, AlderDeletedNote], await Ids(db.Notes.Include(n => n.Folder)));
    }

    [Fact]
    public async Task EfCoreWarnsAboutTheMissingFilter()
    {
        await using NotesDatabase database = await NotesDatabase.CreateAsync();

        // Built first with ordinary options, so that the result does not depend on test order.
        // A different warning configuration gets its own cached model, which is why the strict
        // options below are still validated.
        await using var ordinary = new UnfilteredNotesContext(
            database.Options<UnfilteredNotesContext>());
        Assert.NotNull(ordinary.Model);

        // Turned into an exception here, so that the test does not depend on logging.
        await using var unfiltered = new UnfilteredNotesContext(
            Strict(database.Options<UnfilteredNotesContext>()));
        InvalidOperationException error =
            Assert.Throws<InvalidOperationException>(() => unfiltered.Model);
        Assert.Contains(
            nameof(CoreEventId.PossibleIncorrectRequiredNavigationWithQueryFilterInteractionWarning),
            error.Message, StringComparison.Ordinal);

        await using var filtered = new FilteredNotesContext(
            Strict(database.Options<FilteredNotesContext>()));
        Assert.NotNull(filtered.Model);

        static DbContextOptions<TContext> Strict<TContext>(DbContextOptions<TContext> options)
            where TContext : DbContext =>
            new DbContextOptionsBuilder<TContext>(options)
                .ConfigureWarnings(w => w.Throw(CoreEventId
                    .PossibleIncorrectRequiredNavigationWithQueryFilterInteractionWarning))
                .Options;
    }

    [Fact]
    public async Task AFilterOnTheDependentScopesBothQueries()
    {
        await using NotesDatabase database = await NotesDatabase.CreateAsync();
        await using var db = new FilteredNotesContext(database.Options<FilteredNotesContext>())
            { TenantId = Seed.Alder };

        Assert.Equal([AlderNote], await Ids(db.Notes));
        Assert.Equal([AlderNote], await Ids(db.Notes.Include(n => n.Folder)));
    }

    [Fact]
    public async Task ANameIsLiftedOnEveryEntityInTheQuery()
    {
        await using NotesDatabase database = await NotesDatabase.CreateAsync();
        await using var db = new FilteredNotesContext(database.Options<FilteredNotesContext>())
            { TenantId = Seed.Alder };

        // Lifts NotDeleted on notes and on the folders they are joined to. Tenant stays.
        Assert.Equal(
            [AlderNote, AlderDeletedNote, AlderNoteInDeletedFolder],
            await Ids(db.Notes
                .IgnoreQueryFilters([DocumentFilters.NotDeleted])
                .Include(n => n.Folder)));
    }

    // Loads whole entities, because a projection would let EF Core drop an unused Include.
    private static async Task<List<int>> Ids(IQueryable<Note> notes) =>
        [.. (await notes.AsNoTracking().OrderBy(n => n.Id).ToListAsync(Ct)).Select(n => n.Id)];

    private sealed class NotesDatabase : IAsyncDisposable
    {
        private readonly Microsoft.Data.Sqlite.SqliteConnection _connection =
            new("Data Source=:memory:;Foreign Keys=True");

        public static async Task<NotesDatabase> CreateAsync()
        {
            var database = new NotesDatabase();
            await database._connection.OpenAsync(Ct);
            await using var db = new FilteredNotesContext(database.Options<FilteredNotesContext>());
            await db.Database.EnsureCreatedAsync(Ct);
            db.Folders.AddRange(
                new Folder { Id = 1, TenantId = Seed.Alder },
                new Folder { Id = 2, TenantId = Seed.Alder, IsDeleted = true },
                new Folder { Id = 3, TenantId = Seed.Birch });
            db.Notes.AddRange(
                new Note { Id = AlderNote, FolderId = 1 },
                new Note { Id = AlderDeletedNote, FolderId = 1, IsDeleted = true },
                new Note { Id = AlderNoteInDeletedFolder, FolderId = 2 },
                new Note { Id = BirchNote, FolderId = 3 });
            await db.SaveChangesAsync(Ct);
            return database;
        }

        public DbContextOptions<TContext> Options<TContext>() where TContext : DbContext =>
            new DbContextOptionsBuilder<TContext>().UseSqlite(_connection).Options;

        public ValueTask DisposeAsync() => _connection.DisposeAsync();
    }
}
```

### The older-version pattern on EF Core 9

`OlderVersion/Documents.OlderVersion.csproj`:

```xml
<Project Sdk="Microsoft.NET.Sdk">

  <PropertyGroup>
    <TargetFramework>net10.0</TargetFramework>
    <OutputType>Exe</OutputType>
    <ImplicitUsings>enable</ImplicitUsings>
    <Nullable>enable</Nullable>
    <AnalysisLevel>latest-recommended</AnalysisLevel>
    <TreatWarningsAsErrors>true</TreatWarningsAsErrors>
    <IsPackable>false</IsPackable>
    <IsTestProject>true</IsTestProject>
  </PropertyGroup>

  <ItemGroup>
    <PackageReference Include="Microsoft.EntityFrameworkCore.Sqlite" Version="9.0.23" />
    <PackageReference Include="Microsoft.NET.Test.Sdk" Version="18.13.0" />
    <PackageReference Include="xunit.runner.visualstudio" Version="4.0.2" />
    <PackageReference Include="xunit.v3" Version="4.0.4" />
  </ItemGroup>

</Project>
```

`OlderVersion/Usings.cs`:

```csharp
global using Xunit;
```

`OlderVersion/CombinedFilterTests.cs`:

```csharp
using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;

namespace Documents.OlderVersion;

public sealed class Document
{
    public int Id { get; set; }
    public int TenantId { get; set; }
    public bool IsDeleted { get; set; }
}

// The host must pass a tenant that it has already authorized, never a raw request value.
public sealed class CombinedContext(DbContextOptions<CombinedContext> options, int tenantId)
    : DbContext(options)
{
    private readonly int _tenantId = tenantId > 0
        ? tenantId
        : throw new ArgumentOutOfRangeException(nameof(tenantId));

    public DbSet<Document> Documents => Set<Document>();

    // One unnamed filter holds both predicates, so lifting it lifts both.
    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        ArgumentNullException.ThrowIfNull(modelBuilder);
        modelBuilder.Entity<Document>()
            .HasQueryFilter(d => d.TenantId == _tenantId && !d.IsDeleted);
    }

    // The only place allowed to call IgnoreQueryFilters. It puts the tenant straight back.
    // The caller must already be authorized to view this tenant's archive.
    public IQueryable<Document> ArchivedDocuments() =>
        Documents.IgnoreQueryFilters().Where(d => d.TenantId == _tenantId && d.IsDeleted);
}

public class CombinedFilterTests
{
    private static CancellationToken Ct => TestContext.Current.CancellationToken;

    [Fact]
    public void ThisProjectRunsOnEfCore9() =>
        Assert.Equal(9, typeof(DbContext).Assembly.GetName().Version!.Major);

    [Fact]
    public async Task TheContainedBypassKeepsTheTenant()
    {
        await using var connection = new SqliteConnection("Data Source=:memory:");
        await connection.OpenAsync(Ct);
        DbContextOptions<CombinedContext> options =
            new DbContextOptionsBuilder<CombinedContext>().UseSqlite(connection).Options;

        await using (var seed = new CombinedContext(options, tenantId: 1))
        {
            await seed.Database.EnsureCreatedAsync(Ct);
            seed.Documents.AddRange(
                new Document { Id = 11, TenantId = 1 },
                new Document { Id = 12, TenantId = 1, IsDeleted = true },
                new Document { Id = 21, TenantId = 2 },
                new Document { Id = 22, TenantId = 2, IsDeleted = true });
            await seed.SaveChangesAsync(Ct);
        }

        await using var one = new CombinedContext(options, tenantId: 1);
        await using var two = new CombinedContext(options, tenantId: 2);

        Assert.Equal([11], await Ids(one.Documents));
        Assert.Equal([12], await Ids(one.ArchivedDocuments()));
        Assert.Equal([21], await Ids(two.Documents));
        Assert.Equal([22], await Ids(two.ArchivedDocuments()));

        // Without the restored predicate, the same bypass returns both tenants.
        Assert.Equal([12, 22], await Ids(one.Documents.IgnoreQueryFilters().Where(d => d.IsDeleted)));
    }

    private static Task<List<int>> Ids(IQueryable<Document> documents) =>
        documents.OrderBy(d => d.Id).Select(d => d.Id).ToListAsync(Ct);
}
```
