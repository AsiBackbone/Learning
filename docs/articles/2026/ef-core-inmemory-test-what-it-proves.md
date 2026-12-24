---
title: Your EF Core InMemory Test Passed. What Did It Prove?
description: An EF Core InMemory test can pass on a write your database would reject. Choose the test environment from the rule being tested, and know its limits.
author: Christopher D. Cavell
published: "2026-12-24"
summary: A repository test saves a registration, reads it back, and passes on the EF Core InMemory provider, although the workshop it refers to does not exist. The provider is not a relational database, so it never checked the foreign key. Run the same steps on SQLite, on a connection kept open for the whole test, and the database rejects the write. SQLite only answers for SQLite, though. It stores a badge name of forty-one letters despite a configured limit of forty, and PostgreSQL refuses the same name. Choose the test environment from the rule you are testing. Application rules need no database, relational rules need a relational one, and behavior that belongs to the deployed provider needs that provider. Then say what each passing test proved and what is still untested.
feed: true
x_post: EF Core InMemory can save an entity whose foreign key points at nothing. If a database enforces the rule, test the rule on a database that enforces it.
x_hashtags:
  - DotNet
x_question: "Which rule do your tests assume?"
---

# Your EF Core InMemory Test Passed. What Did It Prove?

**Pattern classification:** General learning material

**Difficulty:** Intermediate

**Prerequisites:** Comfortable reading C# and xUnit tests, and saving entities with EF Core. The two in-memory options, SQLite connection lifetime, and the reason for a fresh context are explained in the article. No AsiBackbone package or prior Learning material is required.

**Sample scope:** The sample uses EF Core 10, a long-term support release, with three providers: `Microsoft.EntityFrameworkCore.InMemory`, SQLite running in memory, and PostgreSQL 16 through Npgsql. PostgreSQL stands in for "the database you deploy". If you deploy something else, run the same kind of test there, because the results shown here for PostgreSQL are not evidence about it. Rerun the tests before carrying the results to another major version of EF Core. The workshops, registrations, and names are fictional.

**Verification:** The code in the [appendix](#appendix-complete-code) was compiled and run on .NET 10 on December 24, 2026. All seventeen cases in the main test project and all three PostgreSQL tests passed on three consecutive runs of the unmodified sample; the appendix records the [environment and commands](#environment-used-for-verification). Two further checks were made by temporarily changing the sample, and the article says where: removing the foreign key from the model, and turning off SQLite's foreign-key enforcement. Statements attributed to documentation reflect those pages when they were consulted for this article and, unless a named test covers them, were not separately tested.

**License:** Original prose is licensed under [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/), and original code examples are additionally offered under the [MIT License](https://opensource.org/license/mit), as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md). Third-party material, where identified, remains under its original license.

**What this article covers:** a repository test that passes while breaking a foreign key; the difference between EF Core InMemory and SQLite in memory; keeping a SQLite in-memory database alive and private to one test; why the assertion uses a fresh context; a rule SQLite does not enforce and PostgreSQL does; and how to choose a test environment from the rule you are testing.

**In plain terms:** a rehearsal in an empty room can show that you know your lines. It cannot show that the door is wide enough for the piano. If the question is about the door, you need a door, and in the end you need the one in the building where you will perform.

## The Test That Passed

A small application takes registrations for workshops. Its store, a small repository, adds a row and saves:

```csharp
public async Task<int> AddAsync(
    int workshopId, string badgeName, CancellationToken cancellationToken)
{
    var registration = new Registration { WorkshopId = workshopId, BadgeName = badgeName };
    db.Registrations.Add(registration);
    await db.SaveChangesAsync(cancellationToken);
    return registration.Id;
}
```

The model declares a relationship, so that the database can protect one rule:

> **Every registration belongs to a workshop that exists.**

```csharp
registration.HasOne<Workshop>().WithMany().HasForeignKey(r => r.WorkshopId);
```

And there is a test. It saves through the store, opens a new context, and reads the row back:

```csharp
[Fact]
public async Task AddSavesTheRegistration()
{
    DbContextOptions<WorkshopContext> options = Options($"workshops-{Guid.NewGuid():N}");

    await using (var db = new WorkshopContext(options))
    {
        await new RegistrationStore(db).AddAsync(workshopId: 42, "Ana", Ct);
    }

    await using var fresh = new WorkshopContext(options);
    Registration saved = await fresh.Registrations.SingleAsync(Ct);
    Assert.Equal(42, saved.WorkshopId);
    Assert.Equal("Ana", saved.BadgeName);
}
```

`Options` calls `UseInMemoryDatabase`. The test is tidy, uses a fresh context, asserts stored values, and passes.

Nobody created workshop 42.

A second test, `TheSavedRegistrationBelongsToNoWorkshop`, makes that explicit: after the same steps there is one registration and no workshops at all. In production, if a workshop was deleted a moment ago, the database would reject the registration because of the foreign key. Unless the application handles that rejection, it surfaces as an unhandled exception. The test suite gave no hint, because its setup had been doing the forbidden thing all along.

The test did prove something. The store maps its arguments to the right properties, and the InMemory provider keeps the resulting entity for a later context to read. It did not prove that a relational database would accept the row. With the `HasForeignKey` line removed from the model, `AddSavesTheRegistration` still passes. **A test that passes with and without a rule is not testing that rule.**

## Two Different Things Called "In Memory"

The names are easy to confuse:

- **EF Core InMemory** (`UseInMemoryDatabase`) is an EF Core provider that keeps entities in process memory. It is not a relational database. It runs no SQL, and it did not check the foreign key above.
- **SQLite in memory** (`UseSqlite` with `Data Source=:memory:`) is the SQLite engine with its storage in memory instead of a file. EF Core uses its relational provider, creates tables, and sends SQL, and SQLite enforces the constraints it supports. For foreign keys, enforcement is also a connection setting, which the sample turns on explicitly.

Microsoft's guide to [choosing a testing strategy](https://learn.microsoft.com/en-us/ef/core/testing/choosing-a-testing-strategy) says that the InMemory provider does not support transactions or raw SQL, and concludes that it "has all the disadvantages of SQLite, along with a few more - and offers no advantages in return." The companion page on [testing without the database](https://learn.microsoft.com/en-us/ef/core/testing/testing-without-the-database) strongly discourages using it for tests.

Transactions show how a missing feature can turn into false evidence. By default, beginning a transaction on the InMemory provider throws, which is helpful. The usual way to silence that is to ignore `InMemoryEventId.TransactionIgnoredWarning`. After that, `WithTheWarningIgnoredRollbackUndoesNothing` saves a workshop, rolls back, and still finds the workshop. On SQLite, `RollbackRemovesTheSavedWorkshop` runs the same steps and finds none.

## The Same Steps on a Relational Database

Here is the opening test's call on SQLite:

```csharp
[Fact]
public async Task AddRejectsAnUnknownWorkshopAndStoresNothing()
{
    await using SqliteDatabase database = await SqliteDatabase.CreateAsync();

    await using (WorkshopContext db = database.NewContext())
    {
        DbUpdateException error = await Assert.ThrowsAsync<DbUpdateException>(
            () => new RegistrationStore(db).AddAsync(workshopId: 42, "Ana", Ct));

        SqliteException cause = Assert.IsType<SqliteException>(error.InnerException);
        Assert.Equal(ForeignKeyViolation, cause.SqliteExtendedErrorCode);
    }

    await using WorkshopContext fresh = database.NewContext();
    Assert.Equal(0, await fresh.Registrations.CountAsync(Ct));
}
```

`ForeignKeyViolation` is 787, SQLite's extended code for a foreign key failure. Checking it matters: a missing table or a null column would also make the save throw, and a test that accepts any exception could pass for the wrong reason. With the `HasForeignKey` line removed, this test fails, as it should.

The happy path now has to be honest too. `AddStoresARegistrationForAnExistingWorkshop` creates a workshop first, because the database will not accept the registration otherwise.

What the application should do about the rejection is a separate decision. It might report "that workshop is no longer available". Checking first with a query gives a friendlier message, but the workshop can be deleted between the check and the save, so keep the foreign key as the final guard.

### Keep the connection open

A SQLite `:memory:` database belongs to its connection. When that connection closes, [the database is deleted](https://learn.microsoft.com/en-us/dotnet/standard/data/sqlite/in-memory-databases). EF Core normally opens and closes the connection around each operation, so if you give it only a connection string, the tables vanish between calls. `WithoutAnOpenConnectionTheSchemaDisappears` shows it: `EnsureCreatedAsync` succeeds, and the next query fails with `no such table`.

The fix is to open the connection yourself and hand it to every context:

```csharp
public sealed class SqliteDatabase : IAsyncDisposable
{
    private readonly SqliteConnection _connection =
        new("Data Source=:memory:;Foreign Keys=True");

    public static async Task<SqliteDatabase> CreateAsync()
    {
        var database = new SqliteDatabase();
        await database._connection.OpenAsync(TestContext.Current.CancellationToken);

        await using WorkshopContext db = database.NewContext();
        await db.Database.EnsureCreatedAsync(TestContext.Current.CancellationToken);
        return database;
    }

    public WorkshopContext NewContext() =>
        new(new DbContextOptionsBuilder<WorkshopContext>().UseSqlite(_connection).Options);

    public ValueTask DisposeAsync() => _connection.DisposeAsync();
}
```

(The appendix version adds a helper that creates a workshop.) `Foreign Keys=True` states the requirement in the connection string instead of relying on how the SQLite library was built. It matters: with the setting changed to `False`, the orphan is stored and `AddRejectsAnUnknownWorkshopAndStoresNothing` fails.

### Give each test its own database

Each test creates its own `SqliteDatabase`. Each plain `:memory:` connection gets its own private database, as `TwoOpenConnectionsAreTwoDatabases` shows, so separate tests can run in any order or in parallel without seeing each other's rows. (SQLite also has a named, shared-cache form of in-memory database that several connections can share. Tests that use it need their own names.) Disposing the connection is the cleanup. Within one test, though, do not run operations on two contexts at the same moment, because they share a single connection.

The InMemory provider works the other way: contexts that use the same database *name* share data, as long as they also share EF Core's internal service provider, which contexts with the same kind of configuration normally do, or are given the same `InMemoryDatabaseRoot`. `TheSameNameIsTheSameDatabase` shows a second context finding a row that the first one saved. If two tests hard-code one name, one can pass or fail because of the other. That is why the InMemory tests here use a new GUID in each name.

### Assert through a fresh context

After the rejected save, the original context still tracks Ana's registration. `TheFailedContextStillHoldsTheRejectedRegistration` finds it in `Registrations.Local` while the table is empty. The change tracker records what the context means to save, not what the database holds. A new context starts with an empty tracker, so its query result comes from the database.

There is one limit. These contexts share a single connection, so a fresh context protects you from the change tracker, not from an open transaction. To assert that something was committed, finish the transaction first, as the rollback test does, or read through a second connection to a database that allows one.

## SQLite Passed Too. Now What Did It Prove?

It is tempting to stop here, but the same mistake is available one level up. The model has a second rule. Badges have room for forty characters:

```csharp
registration.Property(r => r.BadgeName).HasMaxLength(40);
```

`ABadgeNameOverTheLimitIsStoredBySqlite` registers a name made of forty-one `A` characters. SQLite stores all forty-one. This is not a bug. EF Core [does not validate maximum length](https://learn.microsoft.com/en-us/ef/core/modeling/entity-properties) before passing data to the provider, and its SQLite provider creates the column as plain `TEXT`, so the limit never reaches the database. Declaring the column as `VARCHAR(40)` would not help, because SQLite [ignores the number in such a type](https://www.sqlite.org/datatype3.html).

On PostgreSQL, the same model creates a `character varying(40)` column. `AddRejectsABadgeNameOverTheLimit` runs the same call against a real PostgreSQL 16 server. The save fails with SQLSTATE `22001`, the code for a string that is too long, and nothing is stored. `AddStoresABadgeNameAtTheLimit` shows that forty characters are accepted, so the limit is exactly where the model puts it. `ABadgeNameOverTheLimitIsStoredBySqlite` and `AddStoresABadgeNameAtTheLimit` also check the column type in the script that EF Core generates from the model; the inserts show what each database does with it. PostgreSQL has [one exception](https://www.postgresql.org/docs/16/datatype-character.html): if the excess characters are all spaces, it truncates them instead of failing.

**Same store, same model, two relational databases, opposite results.** SQLite gave good evidence about the foreign key and none about the length limit.

The limit in the model is also not input validation. If a badge name must never exceed forty characters, check it in your code as well, where you can return a clear message. That check is then an application rule, and a unit test can cover it. The sample leaves the check out so that the database's behavior is visible. If you add one, decide what counts as a character: .NET's `string.Length` counts UTF-16 code units, so an emoji can count as two, while PostgreSQL counts characters. The names in these tests use only ASCII letters, where the two agree.

The length limit is only the easiest difference to demonstrate. Others include:

- **Query translation and comparison.** The testing guide above notes that with default collations, string equality is case-insensitive on SQL Server and case-sensitive on SQLite, so the same LINQ equality filter can return different rows. Some queries that work on one provider are not supported on another.
- **Concurrency.** SQLite does not support [database-generated concurrency tokens](https://learn.microsoft.com/en-us/ef/core/providers/sqlite/limitations) such as SQL Server's `rowversion`. Isolation, locking, and deadlocks belong to each engine, and tests that share one connection cannot exercise them.
- **Migrations.** Every database in the sample is built with `EnsureCreatedAsync`, which creates tables from the model without running migrations. SQLite also performs several schema changes by rebuilding the table. A passing test here says nothing about whether your migrations apply to your production database.

The article's tests do not cover these three. They also do not delete a workshop that has registrations, which this model would cascade. If your application depends on any of this, it needs its own test on the provider you deploy.

## Choose the Environment From the Rule

Ask **who enforces the rule**, then test it where the enforcer is present:

| What you want to know | Who enforces it | Test it with | What a pass does not show |
| --- | --- | --- | --- |
| Registration closes on the first day of the workshop | Your code | A plain unit test, with a hand-written stub for the store if needed | That anything can be stored |
| A registration needs an existing workshop; a rollback undoes a save | A relational database | SQLite in memory, or the deployed provider | That another provider treats lengths, comparisons, or locks the same way |
| Column limits, provider-specific queries, native concurrency tokens, locking, and migrations | The database you deploy | That database, with matching engine and provider versions and relevant settings, such as collation; for migrations, a database built by applying them | Behavior under production data and load |

The first row is where most small tests should stay. The closing rule compares two dates:

```csharp
public static bool IsOpen(DateOnly startsOn, DateOnly today) => today < startsOn;
```

Its tests use no `DbContext` and no provider. `AClosedWorkshopNeverReachesTheStore` passes a hand-written recording store to the service and checks that it was never called. That is a good use of a test double, because the rule lives in the service. The same stub accepts workshop 42 without complaint, so it is no evidence about the foreign key. Verifying that a mocked `SaveChangesAsync` was called has the same limit: it shows that your code asked, not what the database answered.

The table is not a ladder that every rule must climb. If your team can easily run the deployed database in tests, you can use it for the second row as well and skip SQLite. Microsoft's [strategy guide](https://learn.microsoft.com/en-us/ef/core/testing/choosing-a-testing-strategy) recommends good coverage against the actual production database system and suggests starting there. SQLite is useful when you want fast relational feedback with nothing to install, as long as you remember which engine answered.

Nor does the third row require containers. The sample reads a connection string and does not care whether the server is a local installation, a CI service, or a container. A container is a convenient way to start a database. What makes the test valid is that the right engine, at the right version and with the relevant settings, evaluated the rule.

One detail matters whichever way you run it: when the connection string is missing or blank, the PostgreSQL tests **fail** with a message that says what to set. A silent skip would show a green run in which the rule was never tested. If you choose to leave these tests out of a quick local run, do it visibly, by not running that project, and make sure CI does run it.

## What Each Passing Test Proves

| Test | Proves | Still untested |
| --- | --- | --- |
| `RegistrationClosesOnTheFirstDay`, `AClosedWorkshopNeverReachesTheStore`, `AnOpenWorkshopIsSentToTheStoreOnce` | The closing rule, and that the service calls the store only when registration is open | Everything about storage |
| `AddSavesTheRegistration` (InMemory) | The store maps its arguments to the right properties, and a later context can read the entity back | Every relational rule, including the foreign key it breaks |
| `TheSavedRegistrationBelongsToNoWorkshop`, `BeginningATransactionThrowsByDefault`, `WithTheWarningIgnoredRollbackUndoesNothing`, `TheSameNameIsTheSameDatabase` | How this version of the InMemory provider treats foreign keys, transactions, and shared names | How any relational database behaves |
| `AddRejectsAnUnknownWorkshopAndStoresNothing`, `AddStoresARegistrationForAnExistingWorkshop`, `RollbackRemovesTheSavedWorkshop` (SQLite) | The mapped foreign key rejects an orphan, a valid row is stored, and rollback works, on SQLite | The same rules on another provider |
| `TheFailedContextStillHoldsTheRejectedRegistration`, `WithoutAnOpenConnectionTheSchemaDisappears`, `TwoOpenConnectionsAreTwoDatabases` | The test setup itself: fresh contexts, connection lifetime, and isolation | Application behavior |
| `ABadgeNameOverTheLimitIsStoredBySqlite` | SQLite does not enforce the configured length | Whether production does |
| `AddRejectsABadgeNameOverTheLimit`, `AddStoresABadgeNameAtTheLimit`, `AddRejectsAnUnknownWorkshop` (PostgreSQL) | The length limit and the foreign key, on PostgreSQL 16 with a schema created from the model | Migrations, concurrent requests, other versions, and other databases |

## Continue Deeper

[Data-Access Boundaries and Transaction Reasoning with EF Core](../../aspnetcore/data-access-boundaries-and-transaction-reasoning.md) goes further into guarantees that depend on the provider, such as isolation and atomic claims, and into where persistence belongs in an application. Read it when you need to decide which database guarantees your design relies on.

[Do You Need an Explicit EF Core Transaction for This Save?](when-explicit-ef-core-transaction-needed.md) covers the rollback side: when one save is enough, and when several writes need a transaction. Its tests run on SQLite, so the questions in this article apply to them too.

[How to Test That a Denied Operation Never Executes](test-denied-operation-never-executes.md) applies the same discipline to authorization, by choosing an assertion that observes the protected effect instead of trusting a returned status.

### Related Work

- [Choosing a testing strategy](https://learn.microsoft.com/en-us/ef/core/testing/choosing-a-testing-strategy), in the EF Core documentation, compares the production database, SQLite, the InMemory provider, and a repository layer.
- [Testing without your production database system](https://learn.microsoft.com/en-us/ef/core/testing/testing-without-the-database), in the EF Core documentation, shows the open-connection pattern for SQLite and explains InMemory database names and the transaction warning.
- [Testing against your production database system](https://learn.microsoft.com/en-us/ef/core/testing/testing-with-the-database), in the EF Core documentation, covers setup and isolation for tests on a real server.
- [SQLite database provider limitations](https://learn.microsoft.com/en-us/ef/core/providers/sqlite/limitations), in the EF Core documentation, lists the modeling, query, and migration differences.
- [Character types](https://www.postgresql.org/docs/16/datatype-character.html), in the PostgreSQL 16 documentation, describes the error for a string longer than its column and the exception for trailing spaces.

The passage in quotation marks about the InMemory provider is from "Choosing a testing strategy" by Microsoft, licensed under [CC BY 4.0](https://github.com/dotnet/EntityFramework.Docs/blob/main/LICENSE) and quoted without changes. Other documentation claims in this article are paraphrased.

---

## The Short Answer

A passing EF Core InMemory test proves that your code ran and that EF Core could store and return the entities. It does not prove that a relational database would accept them. The provider ignored a foreign key in this article's example, and a rollback once its warning was silenced.

Decide who enforces the rule. If your code does, use a small unit test with no database. If a relational database does, use one: SQLite in memory works when foreign keys are enabled and each test keeps its own connection open and asserts through a fresh context. If the behavior belongs to the database you deploy, such as column limits, translation, concurrency, or migrations, test on that database. Then write down what each passing test proved, and treat everything else as untested.

---

## Appendix: Complete Code

The sample has three projects: a class library with the model, store, and service; a test project that needs no server; and a separate test project that needs PostgreSQL. Every file below was compiled and run as shown. The code was written for this article; keeping a SQLite connection open for the life of the test follows the pattern in Microsoft's testing documentation. It is offered under the MIT License, as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md).

### Environment used for verification

- .NET SDK 10.0.116 with runtime 10.0.16, target framework `net10.0`, on Linux x64 (Ubuntu 24.04), in the default Debug configuration.
- `Microsoft.EntityFrameworkCore.InMemory`, `.Sqlite`, and `.Relational` 10.0.16, `Npgsql.EntityFrameworkCore.PostgreSQL` 10.0.4, xUnit v3 4.0.4, `Microsoft.NET.Test.Sdk` 18.13.0, and `xunit.runner.visualstudio` 4.0.2. The recorded run restored `SQLitePCLRaw.bundle_e_sqlite3` 2.1.14 and `Npgsql` 10.0.4 transitively.
- PostgreSQL 16.16, installed locally without a container.
- Warnings treated as errors, with the `latest-recommended` .NET analyzers; all three projects built without warnings.
- `TestContext.Current.CancellationToken`, used throughout the tests, is an xUnit v3 API.
- The packages are not part of this article's original code and remain under their own licenses.

From the folder that contains `global.json`, the main tests need nothing else installed:

```bash
dotnet test --project Tests/Workshops.Tests.csproj
```

They reported 17 passing cases, from fifteen test methods, one of them a theory with three cases. The PostgreSQL tests need a disposable server and a dedicated role that can create databases and drop the ones it owns. For this sample, a login role with only `CREATEDB` was enough. Do not point them at a server you care about. Each test creates a uniquely named database and drops only that one afterward. If a run is interrupted, or creating or dropping the database fails, a `workshops_*` database can be left behind for you to remove:

```bash
export WORKSHOPS_POSTGRES="Host=127.0.0.1;Port=5432;Username=workshops_test;Password=..."
dotnet test --project ProductionTests/Workshops.ProductionTests.csproj
```

They reported 3 passing tests. With the variable missing or blank, all three fail. Both results were the same on three consecutive runs on December 24, 2026.

### Project files

```text
global.json
App/Workshops.csproj
App/Workshops.cs
Tests/Workshops.Tests.csproj
Tests/Usings.cs
Tests/RuleTests.cs
Tests/InMemoryTests.cs
Tests/SqliteDatabase.cs
Tests/SqliteTests.cs
ProductionTests/Workshops.ProductionTests.csproj
ProductionTests/Usings.cs
ProductionTests/PostgresDatabase.cs
ProductionTests/PostgresTests.cs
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

`App/Workshops.csproj`:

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

`App/Workshops.cs`:

```csharp
using Microsoft.EntityFrameworkCore;

namespace Workshops;

public sealed class Workshop
{
    public int Id { get; set; }
    public required string Title { get; set; }
    public DateOnly StartsOn { get; set; }
}

public sealed class Registration
{
    public int Id { get; set; }
    public int WorkshopId { get; set; }
    public required string BadgeName { get; set; }
}

public sealed class WorkshopContext(DbContextOptions<WorkshopContext> options) : DbContext(options)
{
    public DbSet<Workshop> Workshops => Set<Workshop>();
    public DbSet<Registration> Registrations => Set<Registration>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        ArgumentNullException.ThrowIfNull(modelBuilder);

        modelBuilder.Entity<Registration>(registration =>
        {
            // The invariant: every registration belongs to a workshop that exists.
            registration.HasOne<Workshop>().WithMany().HasForeignKey(r => r.WorkshopId);

            // Forty characters fit on a printed badge.
            registration.Property(r => r.BadgeName).HasMaxLength(40);
        });
    }
}

public interface IRegistrationStore
{
    Task<int> AddAsync(int workshopId, string badgeName, CancellationToken cancellationToken);
}

public sealed class RegistrationStore(WorkshopContext db) : IRegistrationStore
{
    public async Task<int> AddAsync(
        int workshopId, string badgeName, CancellationToken cancellationToken)
    {
        var registration = new Registration { WorkshopId = workshopId, BadgeName = badgeName };
        db.Registrations.Add(registration);
        await db.SaveChangesAsync(cancellationToken);
        return registration.Id;
    }
}

public enum RegistrationOutcome
{
    Registered,
    Closed,
}

public sealed class RegistrationService(IRegistrationStore store)
{
    // An application rule: registration closes when the workshop's first day begins.
    public static bool IsOpen(DateOnly startsOn, DateOnly today) => today < startsOn;

    public async Task<RegistrationOutcome> RegisterAsync(
        Workshop workshop, string badgeName, DateOnly today, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(workshop);

        if (!IsOpen(workshop.StartsOn, today))
        {
            return RegistrationOutcome.Closed;
        }

        await store.AddAsync(workshop.Id, badgeName, cancellationToken);
        return RegistrationOutcome.Registered;
    }
}
```

### Main test project

`Tests/Workshops.Tests.csproj`:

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
    <PackageReference Include="Microsoft.EntityFrameworkCore.InMemory" Version="10.0.16" />
    <PackageReference Include="Microsoft.EntityFrameworkCore.Sqlite" Version="10.0.16" />
    <PackageReference Include="Microsoft.NET.Test.Sdk" Version="18.13.0" />
    <PackageReference Include="xunit.v3" Version="4.0.4" />
    <PackageReference Include="xunit.runner.visualstudio" Version="4.0.2">
      <PrivateAssets>all</PrivateAssets>
      <IncludeAssets>runtime; build; native; contentfiles; analyzers; buildtransitive</IncludeAssets>
    </PackageReference>
  </ItemGroup>

  <ItemGroup>
    <ProjectReference Include="../App/Workshops.csproj" />
  </ItemGroup>

</Project>
```

`Tests/Usings.cs`:

```csharp
global using Xunit;
```

`Tests/RuleTests.cs`:

```csharp
using Workshops;

namespace Workshops.Tests;

// No DbContext, no provider, no database: these rules do not need one.
public sealed class RuleTests
{
    private static readonly DateOnly Start = new(2027, 3, 10);

    [Theory]
    [InlineData(-1, true)]
    [InlineData(0, false)]
    [InlineData(1, false)]
    public void RegistrationClosesOnTheFirstDay(int daysFromStart, bool expected) =>
        Assert.Equal(expected, RegistrationService.IsOpen(Start, Start.AddDays(daysFromStart)));

    [Fact]
    public async Task AClosedWorkshopNeverReachesTheStore()
    {
        var store = new RecordingStore();
        var service = new RegistrationService(store);

        RegistrationOutcome outcome = await service.RegisterAsync(
            Workshop(), "Ana", today: Start, TestContext.Current.CancellationToken);

        Assert.Equal(RegistrationOutcome.Closed, outcome);
        Assert.Empty(store.Added);
    }

    [Fact]
    public async Task AnOpenWorkshopIsSentToTheStoreOnce()
    {
        var store = new RecordingStore();
        var service = new RegistrationService(store);

        RegistrationOutcome outcome = await service.RegisterAsync(
            Workshop(), "Ana", today: Start.AddDays(-1), TestContext.Current.CancellationToken);

        Assert.Equal(RegistrationOutcome.Registered, outcome);
        Assert.Equal((42, "Ana"), Assert.Single(store.Added));
    }

    private static Workshop Workshop() => new() { Id = 42, Title = "Bookbinding", StartsOn = Start };

    // Records what it was asked to store. It accepts any workshop ID, so a passing
    // test says nothing about what a database would accept.
    private sealed class RecordingStore : IRegistrationStore
    {
        public List<(int WorkshopId, string BadgeName)> Added { get; } = [];

        public Task<int> AddAsync(
            int workshopId, string badgeName, CancellationToken cancellationToken)
        {
            Added.Add((workshopId, badgeName));
            return Task.FromResult(Added.Count);
        }
    }
}
```

`Tests/InMemoryTests.cs`:

```csharp
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.EntityFrameworkCore.Storage;
using Workshops;

namespace Workshops.Tests;

// These tests pass. They record what the EF Core InMemory provider does not check.
public sealed class InMemoryTests
{
    private static CancellationToken Ct => TestContext.Current.CancellationToken;

    // The test from the opening. No workshop 42 exists.
    [Fact]
    public async Task AddSavesTheRegistration()
    {
        DbContextOptions<WorkshopContext> options = Options($"workshops-{Guid.NewGuid():N}");

        await using (var db = new WorkshopContext(options))
        {
            await new RegistrationStore(db).AddAsync(workshopId: 42, "Ana", Ct);
        }

        await using var fresh = new WorkshopContext(options);
        Registration saved = await fresh.Registrations.SingleAsync(Ct);
        Assert.Equal(42, saved.WorkshopId);
        Assert.Equal("Ana", saved.BadgeName);
    }

    [Fact]
    public async Task TheSavedRegistrationBelongsToNoWorkshop()
    {
        DbContextOptions<WorkshopContext> options = Options($"workshops-{Guid.NewGuid():N}");

        await using (var db = new WorkshopContext(options))
        {
            await new RegistrationStore(db).AddAsync(workshopId: 42, "Ana", Ct);
        }

        await using var fresh = new WorkshopContext(options);
        Assert.Equal(1, await fresh.Registrations.CountAsync(Ct));
        Assert.False(await fresh.Workshops.AnyAsync(Ct));
    }

    [Fact]
    public async Task BeginningATransactionThrowsByDefault()
    {
        await using var db = new WorkshopContext(Options($"workshops-{Guid.NewGuid():N}"));

        InvalidOperationException error = await Assert.ThrowsAsync<InvalidOperationException>(
            () => db.Database.BeginTransactionAsync(Ct));

        Assert.Contains(nameof(InMemoryEventId.TransactionIgnoredWarning), error.Message, StringComparison.Ordinal);
    }

    [Fact]
    public async Task WithTheWarningIgnoredRollbackUndoesNothing()
    {
        DbContextOptions<WorkshopContext> options =
            new DbContextOptionsBuilder<WorkshopContext>(Options($"workshops-{Guid.NewGuid():N}"))
                .ConfigureWarnings(w => w.Ignore(InMemoryEventId.TransactionIgnoredWarning))
                .Options;

        await using (var db = new WorkshopContext(options))
        {
            await using IDbContextTransaction transaction = await db.Database.BeginTransactionAsync(Ct);
            db.Workshops.Add(new Workshop { Title = "Bookbinding", StartsOn = new(2027, 3, 10) });
            await db.SaveChangesAsync(Ct);
            await transaction.RollbackAsync(Ct);
        }

        await using var fresh = new WorkshopContext(options);
        Assert.Equal(1, await fresh.Workshops.CountAsync(Ct));
    }

    // The provider shares data by name, so two tests that reuse a name share state.
    [Fact]
    public async Task TheSameNameIsTheSameDatabase()
    {
        string name = $"workshops-{Guid.NewGuid():N}";

        await using (var first = new WorkshopContext(Options(name)))
        {
            await new RegistrationStore(first).AddAsync(workshopId: 42, "Ana", Ct);
        }

        await using var second = new WorkshopContext(Options(name));
        await using var other = new WorkshopContext(Options(name + "-other"));
        Assert.Equal(1, await second.Registrations.CountAsync(Ct));
        Assert.Equal(0, await other.Registrations.CountAsync(Ct));
    }

    private static DbContextOptions<WorkshopContext> Options(string name) =>
        new DbContextOptionsBuilder<WorkshopContext>().UseInMemoryDatabase(name).Options;
}
```

`Tests/SqliteDatabase.cs`:

```csharp
using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;
using Workshops;

namespace Workshops.Tests;

// One private SQLite database per instance. It exists while the connection is open.
public sealed class SqliteDatabase : IAsyncDisposable
{
    private readonly SqliteConnection _connection =
        new("Data Source=:memory:;Foreign Keys=True");

    public static async Task<SqliteDatabase> CreateAsync()
    {
        var database = new SqliteDatabase();
        await database._connection.OpenAsync(TestContext.Current.CancellationToken);

        await using WorkshopContext db = database.NewContext();
        await db.Database.EnsureCreatedAsync(TestContext.Current.CancellationToken);
        return database;
    }

    // Every context shares the open connection. EF Core does not close or dispose
    // a connection that it was given already open.
    public WorkshopContext NewContext() =>
        new(new DbContextOptionsBuilder<WorkshopContext>().UseSqlite(_connection).Options);

    public async Task<int> AddWorkshopAsync()
    {
        await using WorkshopContext db = NewContext();
        var workshop = new Workshop { Title = "Bookbinding", StartsOn = new(2027, 3, 10) };
        db.Workshops.Add(workshop);
        await db.SaveChangesAsync(TestContext.Current.CancellationToken);
        return workshop.Id;
    }

    public ValueTask DisposeAsync() => _connection.DisposeAsync();
}
```

`Tests/SqliteTests.cs`:

```csharp
using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage;
using Workshops;

namespace Workshops.Tests;

public sealed class SqliteTests
{
    // SQLite's extended result code SQLITE_CONSTRAINT_FOREIGNKEY.
    private const int ForeignKeyViolation = 787;

    private static CancellationToken Ct => TestContext.Current.CancellationToken;

    [Fact]
    public async Task AddRejectsAnUnknownWorkshopAndStoresNothing()
    {
        await using SqliteDatabase database = await SqliteDatabase.CreateAsync();

        await using (WorkshopContext db = database.NewContext())
        {
            DbUpdateException error = await Assert.ThrowsAsync<DbUpdateException>(
                () => new RegistrationStore(db).AddAsync(workshopId: 42, "Ana", Ct));

            SqliteException cause = Assert.IsType<SqliteException>(error.InnerException);
            Assert.Equal(ForeignKeyViolation, cause.SqliteExtendedErrorCode);
        }

        await using WorkshopContext fresh = database.NewContext();
        Assert.Equal(0, await fresh.Registrations.CountAsync(Ct));
    }

    [Fact]
    public async Task AddStoresARegistrationForAnExistingWorkshop()
    {
        await using SqliteDatabase database = await SqliteDatabase.CreateAsync();
        int workshopId = await database.AddWorkshopAsync();

        int registrationId;
        await using (WorkshopContext db = database.NewContext())
        {
            registrationId = await new RegistrationStore(db).AddAsync(workshopId, "Ana", Ct);
        }

        await using WorkshopContext fresh = database.NewContext();
        Registration saved = await fresh.Registrations.SingleAsync(Ct);
        Assert.Equal(registrationId, saved.Id);
        Assert.Equal(workshopId, saved.WorkshopId);
        Assert.Equal("Ana", saved.BadgeName);
    }

    // Why the assertions above use a fresh context.
    [Fact]
    public async Task TheFailedContextStillHoldsTheRejectedRegistration()
    {
        await using SqliteDatabase database = await SqliteDatabase.CreateAsync();
        await using WorkshopContext db = database.NewContext();

        await Assert.ThrowsAsync<DbUpdateException>(
            () => new RegistrationStore(db).AddAsync(workshopId: 42, "Ana", Ct));

        Assert.Equal("Ana", Assert.Single(db.Registrations.Local).BadgeName);
        await using WorkshopContext fresh = database.NewContext();
        Assert.Equal(0, await fresh.Registrations.CountAsync(Ct));
    }

    [Fact]
    public async Task RollbackRemovesTheSavedWorkshop()
    {
        await using SqliteDatabase database = await SqliteDatabase.CreateAsync();

        await using (WorkshopContext db = database.NewContext())
        {
            await using IDbContextTransaction transaction = await db.Database.BeginTransactionAsync(Ct);
            db.Workshops.Add(new Workshop { Title = "Bookbinding", StartsOn = new(2027, 3, 10) });
            await db.SaveChangesAsync(Ct);
            Assert.Equal(1, await db.Workshops.CountAsync(Ct));
            await transaction.RollbackAsync(Ct);
        }

        await using WorkshopContext fresh = database.NewContext();
        Assert.Equal(0, await fresh.Workshops.CountAsync(Ct));
    }

    // With only a connection string, EF Core opens and closes the connection around
    // each operation, and the in-memory database disappears with it.
    [Fact]
    public async Task WithoutAnOpenConnectionTheSchemaDisappears()
    {
        DbContextOptions<WorkshopContext> options = new DbContextOptionsBuilder<WorkshopContext>()
            .UseSqlite("Data Source=:memory:")
            .Options;
        await using var db = new WorkshopContext(options);

        Assert.True(await db.Database.EnsureCreatedAsync(Ct));

        SqliteException error = await Assert.ThrowsAsync<SqliteException>(
            () => db.Workshops.CountAsync(Ct));
        Assert.Contains("no such table", error.Message, StringComparison.Ordinal);
    }

    [Fact]
    public async Task TwoOpenConnectionsAreTwoDatabases()
    {
        await using SqliteDatabase first = await SqliteDatabase.CreateAsync();
        await using SqliteDatabase second = await SqliteDatabase.CreateAsync();

        await first.AddWorkshopAsync();

        await using WorkshopContext inFirst = first.NewContext();
        await using WorkshopContext inSecond = second.NewContext();
        Assert.Equal(1, await inFirst.Workshops.CountAsync(Ct));
        Assert.Equal(0, await inSecond.Workshops.CountAsync(Ct));
    }

    // The next false confidence: SQLite accepts a name longer than HasMaxLength(40).
    [Fact]
    public async Task ABadgeNameOverTheLimitIsStoredBySqlite()
    {
        await using SqliteDatabase database = await SqliteDatabase.CreateAsync();
        int workshopId = await database.AddWorkshopAsync();

        await using (WorkshopContext db = database.NewContext())
        {
            await new RegistrationStore(db).AddAsync(workshopId, new string('A', 41), Ct);
        }

        await using WorkshopContext fresh = database.NewContext();
        Assert.Equal(41, (await fresh.Registrations.SingleAsync(Ct)).BadgeName.Length);

        // The provider maps the property to TEXT, so the limit is not in the schema.
        // This reads the script EF Core generates from the model, not the live catalog.
        // A provider upgrade may change its exact text.
        Assert.Contains(
            "\"BadgeName\" TEXT NOT NULL", fresh.Database.GenerateCreateScript(), StringComparison.Ordinal);
    }
}
```

### PostgreSQL test project

`ProductionTests/Workshops.ProductionTests.csproj`:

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
    <PackageReference Include="Microsoft.EntityFrameworkCore.Relational" Version="10.0.16" />
    <PackageReference Include="Npgsql.EntityFrameworkCore.PostgreSQL" Version="10.0.4" />
    <PackageReference Include="Microsoft.NET.Test.Sdk" Version="18.13.0" />
    <PackageReference Include="xunit.v3" Version="4.0.4" />
    <PackageReference Include="xunit.runner.visualstudio" Version="4.0.2">
      <PrivateAssets>all</PrivateAssets>
      <IncludeAssets>runtime; build; native; contentfiles; analyzers; buildtransitive</IncludeAssets>
    </PackageReference>
  </ItemGroup>

  <ItemGroup>
    <ProjectReference Include="../App/Workshops.csproj" />
  </ItemGroup>

</Project>
```

`ProductionTests/Usings.cs`:

```csharp
global using Xunit;
```

`ProductionTests/PostgresDatabase.cs`:

```csharp
using Microsoft.EntityFrameworkCore;
using Npgsql;
using Workshops;

namespace Workshops.ProductionTests;

// Creates a uniquely named database on a real PostgreSQL server and drops it at the
// end. WORKSHOPS_POSTGRES must point at a disposable test server, with a role that
// may create databases. If it is missing or blank these tests fail; they are never
// skipped silently. An interrupted run can leave a workshops_* database behind.
public sealed class PostgresDatabase : IAsyncDisposable
{
    private readonly DbContextOptions<WorkshopContext> _options;

    private PostgresDatabase(string serverConnectionString)
    {
        var builder = new NpgsqlConnectionStringBuilder(serverConnectionString)
        {
            Database = $"workshops_{Guid.NewGuid():N}",
            Pooling = false,
        };
        _options = new DbContextOptionsBuilder<WorkshopContext>()
            .UseNpgsql(builder.ConnectionString)
            .Options;
    }

    public static async Task<PostgresDatabase> CreateAsync()
    {
        string? server = Environment.GetEnvironmentVariable("WORKSHOPS_POSTGRES");
        if (string.IsNullOrWhiteSpace(server))
        {
            throw new InvalidOperationException(
                "Set WORKSHOPS_POSTGRES to the connection string of a disposable PostgreSQL server.");
        }

        var database = new PostgresDatabase(server);
        try
        {
            await using WorkshopContext db = database.NewContext();
            await db.Database.EnsureCreatedAsync(TestContext.Current.CancellationToken);
            return database;
        }
        catch
        {
            // The caller never receives the wrapper, so try to drop a half-created
            // database here. A failed cleanup must not hide the original exception.
            try
            {
                await database.DisposeAsync();
            }
            catch (Exception)
            {
                // The workshops_* database may need to be removed by hand.
            }

            throw;
        }
    }

    public WorkshopContext NewContext() => new(_options);

    public async Task<int> AddWorkshopAsync()
    {
        await using WorkshopContext db = NewContext();
        var workshop = new Workshop { Title = "Bookbinding", StartsOn = new(2027, 3, 10) };
        db.Workshops.Add(workshop);
        await db.SaveChangesAsync(TestContext.Current.CancellationToken);
        return workshop.Id;
    }

    public async ValueTask DisposeAsync()
    {
        await using WorkshopContext db = NewContext();
        await db.Database.EnsureDeletedAsync(CancellationToken.None);
    }
}
```

`ProductionTests/PostgresTests.cs`:

```csharp
using Microsoft.EntityFrameworkCore;
using Npgsql;
using Workshops;

namespace Workshops.ProductionTests;

public sealed class PostgresTests
{
    private static CancellationToken Ct => TestContext.Current.CancellationToken;

    [Fact]
    public async Task AddRejectsABadgeNameOverTheLimit()
    {
        await using PostgresDatabase database = await PostgresDatabase.CreateAsync();
        int workshopId = await database.AddWorkshopAsync();

        await using (WorkshopContext db = database.NewContext())
        {
            DbUpdateException error = await Assert.ThrowsAsync<DbUpdateException>(
                () => new RegistrationStore(db).AddAsync(workshopId, new string('A', 41), Ct));

            PostgresException cause = Assert.IsType<PostgresException>(error.InnerException);
            Assert.Equal(PostgresErrorCodes.StringDataRightTruncation, cause.SqlState);
        }

        await using WorkshopContext fresh = database.NewContext();
        Assert.Equal(0, await fresh.Registrations.CountAsync(Ct));
    }

    [Fact]
    public async Task AddStoresABadgeNameAtTheLimit()
    {
        await using PostgresDatabase database = await PostgresDatabase.CreateAsync();
        int workshopId = await database.AddWorkshopAsync();

        await using (WorkshopContext db = database.NewContext())
        {
            await new RegistrationStore(db).AddAsync(workshopId, new string('A', 40), Ct);
        }

        await using WorkshopContext fresh = database.NewContext();
        Assert.Equal(40, (await fresh.Registrations.SingleAsync(Ct)).BadgeName.Length);

        // Here the limit is part of the column type.
        // This reads the script EF Core generates from the model, not the live catalog.
        // A provider upgrade may change its exact text.
        Assert.Contains(
            "\"BadgeName\" character varying(40) NOT NULL",
            fresh.Database.GenerateCreateScript(),
            StringComparison.Ordinal);
    }

    [Fact]
    public async Task AddRejectsAnUnknownWorkshop()
    {
        await using PostgresDatabase database = await PostgresDatabase.CreateAsync();

        await using (WorkshopContext db = database.NewContext())
        {
            DbUpdateException error = await Assert.ThrowsAsync<DbUpdateException>(
                () => new RegistrationStore(db).AddAsync(workshopId: 42, "Ana", Ct));

            PostgresException cause = Assert.IsType<PostgresException>(error.InnerException);
            Assert.Equal(PostgresErrorCodes.ForeignKeyViolation, cause.SqlState);
        }

        await using WorkshopContext fresh = database.NewContext();
        Assert.Equal(0, await fresh.Registrations.CountAsync(Ct));
    }
}
```
