---
title: Do You Need an Explicit EF Core Transaction for This Save?
description: One SaveChangesAsync is already atomic on relational providers. Add an explicit EF Core transaction only when one local invariant spans several writes.
author: Christopher D. Cavell
published: "2026-12-16"
summary: An order and its lines are saved, stock is taken from the shelf count, and a developer wonders whether to add BeginTransactionAsync. On a relational provider, one SaveChangesAsync already applies all of its tracked changes in one database transaction, so when the whole unit of work fits in one save, that save is the boundary. Two saves are two transactions, and a failure in the second can leave the first committed. An explicit transaction is justified when one local invariant needs several writes that cannot become one save, such as a tracked insert and a set-based ExecuteUpdateAsync. Keep that transaction in one coordinating operation, read the result through a fresh context, and run it inside the execution strategy when a retrying strategy is configured. Atomicity does not prevent lost updates, and a database rollback does not undo an HTTP call or a message that has already left the process.
feed: true
x_post: One SaveChangesAsync is already a transaction. Add BeginTransactionAsync only when one invariant spans several writes.
x_hashtags:
  - DotNet
x_question: "Where does your unit of work end?"
---

# Do You Need an Explicit EF Core Transaction for This Save?

**Pattern classification:** General learning material

**Difficulty:** Intermediate

**Prerequisites:** Comfortable reading C# and adding entities and calling `SaveChangesAsync` with EF Core. Change tracking, `ExecuteUpdateAsync`, explicit transactions, execution strategies, and the SQLite test setup are explained in the article. No AsiBackbone package or prior Learning material is required.

**Sample scope:** The sample uses EF Core 10 with the SQLite provider (`Microsoft.EntityFrameworkCore.Sqlite` 10.0.16), a relational provider that supports transactions, and enforces its rule with a database `CHECK` constraint. The behavior the article relies on (one transaction per `SaveChangesAsync` on a provider that supports transactions, `BeginTransactionAsync`, `ExecuteUpdateAsync` running immediately, and execution strategies) is documented for current EF Core versions; `ExecuteUpdateAsync` was added in EF Core 7. Isolation, locking, and retry behavior differ between database engines, and SQLite allows one writer at a time, so the tests show the guarantee on SQLite and do not substitute for tests against your production provider. The shop, its products, orders, and references are fictional. The example has no web host: the operations take a `DbContext`, as an endpoint or handler would receive one.

**Verification:** The application code, project files, and twelve test methods in the [appendix](#appendix-complete-code) were compiled and run on .NET 10 on December 16, 2026, and all twelve tests passed on three consecutive runs; the appendix records the [environment and command](#environment-used-for-verification). Each behavior the article attributes to a named test is pinned by that test. Statements attributed to Microsoft's documentation reflect that documentation as of December 16, 2026, and were not otherwise tested.

**License:** Original prose is licensed under [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/), and original code examples are additionally offered under the [MIT License](https://opensource.org/license/mit), as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md). Third-party material, where identified, remains under its original license.

**What this article covers:** stating the invariant a save must keep; why one `SaveChangesAsync` is already atomic on a relational provider, and what that depends on; how two saves leave partial state when the second fails; why an atomic save still loses a concurrent update; a set-based stock decrement that cannot join `SaveChangesAsync`; the smallest explicit transaction that joins the writes, owned by one operation; reading committed state through a fresh context; context, request, transaction, and workflow lifetimes; retrying execution strategies; what a rollback cannot undo; and a decision table.

**In plain terms:** a bank teller who moves money between two of your accounts writes both halves on one slip and stamps it once. If the second half cannot be written, the slip is torn up and neither half happened. Writing two slips and stamping each one is faster to explain, until the second stamp fails and one account has been debited with nothing credited anywhere. The stamp is the transaction. The question is not whether to use stamps, but how much goes on one slip.

## The Save in Question

A small shop places orders. Each order has lines, and each line takes stock from a product's shelf count. A product starts with `OnHand` set to its stock, and a database `CHECK` constraint keeps `OnHand` from going below zero.

Before choosing any API, state the rule in one sentence:

> **An order is recorded only if stock was taken for every one of its lines, and stock is taken only for an order that is recorded.**

This is a local invariant: every row it mentions lives in one relational database. Whether you need an explicit transaction depends on how many separate writes it takes to keep it.

The tests seed a desk lamp with five on hand and a lamp shade with one. Order `ORD-1001` asks for two lamps and one shade, which fits. Order `ORD-1002` asks for two lamps and two shades. The lamp line would fit on its own, but the shade line would take `OnHand` to `-1`, so the `CHECK` constraint rejects it. That rejection is the forced failure in the failure tests below: it comes from the database, deterministically, after EF Core has sent the earlier statements, not from a mock that throws before anything is persisted.

## One `SaveChangesAsync` Is Already a Transaction

The first version loads each product, lowers its shelf count, adds the order with its lines, and saves once:

```csharp
Order order = NewOrder(request);

foreach (LineRequest line in request.Lines)
{
    Product product = await db.Products.SingleOrDefaultAsync(
            p => p.Id == line.ProductId, cancellationToken)
        ?? throw new UnknownProductException(line.ProductId);

    product.OnHand -= line.Quantity;
}

db.Orders.Add(order);
await db.SaveChangesAsync(cancellationToken);
```

Every change here is tracked: one new order, its new lines, and two modified products. Microsoft's documentation states that, by default, if the database provider supports transactions, all changes in a single call to `SaveChanges` are applied in a transaction, and if any of them fail, the transaction is rolled back and none are applied. All relational providers support transactions. Other kinds of provider may throw or do nothing when transaction APIs are called, so this guarantee belongs to the provider, not to EF Core alone. The EF Core InMemory provider, for example, is not a relational database and cannot demonstrate it.

`OneSaveCommitsTheOrderAndTheStockTogether` places `ORD-1001` and finds the order, its two lines, and both stock changes committed. `OneSaveThatFailsLeavesNothingBehind` places `ORD-1002`. `SaveChangesAsync` throws a `DbUpdateException` whose inner `SqliteException` has error code 19 (`SQLITE_CONSTRAINT`) and names `CK_Products_OnHand_NotNegative`. A new context then finds no order, no lines, five lamps, and one shade. The lamp decrement was valid, and it was still rolled back, because it was part of the same save.

**If the whole unit of work fits in one `SaveChangesAsync`, that call is the transaction. You do not need to add one.** This includes the common parent-and-children case: add the parent with its children attached and save once, and EF Core inserts the parent, propagates its generated key to the children, and inserts them in the same transaction.

## Two Saves Are Two Transactions

Now the same work is split, as it often is when an "add order" step and a "reserve stock" step each end with their own save:

```csharp
Order order = OrderWrites.NewOrder(request);
db.Orders.Add(order);
await db.SaveChangesAsync(cancellationToken); // commits the order and its lines

foreach (LineRequest line in request.Lines)
{
    Product product = await db.Products.FindAsync([line.ProductId], cancellationToken)
        ?? throw new UnknownProductException(line.ProductId);
    product.OnHand -= line.Quantity;
}

await db.SaveChangesAsync(cancellationToken); // a second, separate transaction
```

**Do not copy this, or the other deliberately broken methods in the appendix's `BrokenOrderWrites`.** Each one exists so a test can show the failure.

`TwoSavesCanCommitTheOrderWithoutItsStock` places `ORD-1002`. The second save fails on the same constraint, but the first has already committed. A new context finds the order and its two lines, with five lamps and one shade still on hand: an order recorded with no stock taken, which is exactly what the invariant forbids.

Both saves used the same `DbContext` instance. In an ASP.NET Core application, that instance would usually be the one registered as scoped and shared for the whole request. **A request-scoped context is not a request-wide transaction.** Each `SaveChangesAsync` on it commits by itself unless something wider has been started.

The fix for this version is usually not a transaction. Nothing here needs two saves: move the stock change before the first save, delete the second, and it becomes the one-save version above. Reach for an explicit transaction only when collapsing the writes is not possible or not wise.

## When One Save Cannot Hold the Unit of Work

The one-save version has a different problem, and a transaction does not fix it.

`AnAtomicSaveCanStillLoseAConcurrentUpdate` uses two contexts, as two concurrent requests would. The second reads the lamp, with five on hand, before the first places `ORD-A` for two lamps and commits three. The second then places `ORD-B` for two lamps. Its context already tracks the lamp, so EF Core returns the tracked instance with its stale value of five, and the save writes `5 - 2 = 3`. Both saves were atomic, both orders exist, and the database shows three lamps on hand when four have been ordered from five.

**Atomicity means that each save is all or nothing. It does not mean that a value read before the save is still current when the save commits.** That is a concurrency problem, and there are two common answers. EF Core's optimistic concurrency makes the update fail if the row changed since it was read: configure a concurrency token, and `SaveChangesAsync` throws `DbUpdateConcurrencyException` when the `UPDATE` matches no rows, which your code must handle. The other answer is to stop reading the value at all and let the database compute it, in one statement, from the row's current value:

```csharp
int updated = await db.Products
    .Where(p => p.Id == line.ProductId)
    .ExecuteUpdateAsync(
        setters => setters.SetProperty(p => p.OnHand, p => p.OnHand - line.Quantity),
        cancellationToken);
```

`ASetBasedDecrementUsesTheRowsCurrentValue` repeats the same interleaving with this decrement, and finds one lamp on hand after both orders. There is no application read to go stale. (How concurrent `UPDATE` statements are ordered is the database engine's business: SQLite allows one writer at a time, while server databases use row and page locks under their isolation level. Verify that behavior on your production provider.)

This choice changes the transaction question. Microsoft's documentation is explicit that `ExecuteUpdate` and `ExecuteDelete` take effect immediately, have no interaction with the change tracker, cannot be accumulated and applied by `SaveChanges`, and do not start a transaction of their own. The order still has to be saved with `SaveChangesAsync`, so the unit of work is now at least two writes, and they cannot become one save.

Without a transaction, the result is worse than before. `SeparateWritesCanCommitTheOrderAndPartOfTheStock` runs the repaired operation with its transaction removed. The order and its lines commit, the lamp `UPDATE` commits and leaves three lamps, and only the shade `UPDATE` fails. The database now holds an order with no complete stock reservation, and two lamps taken for an order that did not reserve its shade.

This is the case the explicit transaction exists for: **one local invariant, several writes that cannot honestly become one save.** Other examples include needing a value that the database generates in one save before you can construct the next, and a stored procedure or raw SQL statement that has to commit with tracked changes.

## The Smallest Explicit Transaction

The repaired operation keeps the set-based decrement and joins it to the order with one transaction:

```csharp
public static async Task<int> PlaceAsync(
    ShopContext db, OrderRequest request, CancellationToken cancellationToken)
{
    if (db.ChangeTracker.HasChanges())
    {
        throw new InvalidOperationException(
            "PlaceAsync must start with no pending changes on the context.");
    }

    IExecutionStrategy strategy = db.Database.CreateExecutionStrategy();

    return await strategy.ExecuteAsync(
        async ct =>
        {
            db.ChangeTracker.Clear();

            Order order = NewOrder(request);

            await using IDbContextTransaction transaction =
                await db.Database.BeginTransactionAsync(ct);

            db.Orders.Add(order);
            await db.SaveChangesAsync(ct);

            await ReserveStockAsync(db, request, ct);

            await transaction.CommitAsync(ct);
            return order.Id;
        },
        cancellationToken);
}
```

(The argument checks and comments are in the appendix.) `ReserveStockAsync` runs the `ExecuteUpdateAsync` decrement above for each line, and throws if a product does not exist.

`ExplicitTransactionCommitsTheOrderAndTheStockTogether` places `ORD-1001` and finds everything committed. `ExplicitTransactionRollsBackEveryWriteWhenOneFails` places `ORD-1002`. The order `INSERT` and the lamp `UPDATE` succeed inside the transaction, the shade `UPDATE` fails with the constraint error, and the exception leaves the `await using` block before `CommitAsync`. Disposing an uncommitted transaction rolls it back, so the context's `CurrentTransaction` is null afterward, and a new context finds no order, no lines, five lamps, and one shade.

A few choices keep this transaction small and its ownership visible:

- **One operation owns it.** The transaction starts and ends in `PlaceAsync`. It is not started in middleware or a filter and committed by whichever repository happens to run last. A reader can see every statement that the commit covers.
- **It covers only the invariant.** Validation, loading reference data, and building the response stay outside it. The longer a transaction stays open, the longer it can hold locks, and the more it can contend with other work.
- **It refuses to commit someone else's work.** `PlaceAsync` throws if the caller left other changes pending on the context, because its `SaveChangesAsync` would commit them as part of an order. `PlaceAsyncRefusesAContextWithOtherPendingChanges` adds an unrelated product before calling it and shows that the call throws and nothing is saved.
- **It does not mix tracked and untracked edits of the same rows.** `ExecuteUpdateAsync` does not update tracked entities. Microsoft's documentation shows a later `SaveChangesAsync` overwriting a set-based update with a stale tracked value, and advises against mixing the two. Here the products are never tracked inside the operation.

When `SaveChangesAsync` runs inside a transaction you started, EF Core does not start another. On providers that support them, it creates a savepoint first and rolls back to the savepoint if the save fails, which leaves your transaction open for you to decide what to do. The operation above does not catch and continue, so it does not depend on this; it lets the failure end the whole transaction.

## Read the Evidence From a Fresh Context

Every test in the appendix decides what happened by opening a new `ShopContext` and querying with `AsNoTracking`. Each test also uses its own SQLite database file, created and seeded for that test and deleted afterward, and every context opens its own connection to it. A new context on a new connection can see only what was committed.

The context that ran the operation is not evidence. In `TwoSavesCanCommitTheOrderWithoutItsStock`, after the second save fails, the original context still tracks the shade with `OnHand` at `-1` in state `Modified`: a value that the database rejected and never stored. The tracker describes what the context intends to save, not what the database holds.

The same test setup separates four lifetimes that are easy to blur:

| Lifetime | What decides it | In this example |
| --- | --- | --- |
| Context | Who creates and disposes the `DbContext`; in ASP.NET Core, usually a scoped registration | One context per operation call; each test creates and disposes its own |
| Request | The HTTP request, from the first middleware to the response | Not modeled. A request may run several operations, and each `SaveChangesAsync` still commits on its own |
| Transaction | `BeginTransactionAsync` to `CommitAsync`, or one `SaveChangesAsync` | The body of `PlaceAsync`, a few statements long |
| Workflow | The business process, which may include people and other systems | Not a transaction. A workflow that waits should persist its state and end its transaction |

None of these equals another. A context can outlive several transactions; a request can hold several contexts if it creates them through a factory; and a workflow that waits for a manager's approval or a carrier's reply may take hours. **Do not hold a database transaction open while a person reviews something or while an HTTP call waits for a reply.** Commit the state you have, release the transaction, and continue from what was persisted when the reply arrives.

## Retrying Execution Strategies Change the Shape

Many applications configure connection resiliency, such as `EnableRetryOnFailure` for SQL Server, which installs a retrying execution strategy. With one in place, each query and each `SaveChangesAsync` becomes a unit that can be retried after a transient failure. A transaction that you begin yourself defines a larger unit, which the strategy cannot replay by retrying one statement at a time. Microsoft's documentation states that manually controlled transactions are incompatible with implicitly invoked retrying execution strategies, and that you will get an `InvalidOperationException` saying that the configured strategy does not support user-initiated transactions.

The SQLite provider used here has no built-in retrying strategy, so the tests configure a small one, `RetryOnInjectedFault`, which retries only an exception the tests throw on purpose. That gives the same behavior to examine on SQLite.

`RetryingStrategyRejectsAManualTransactionOutsideIt` begins a transaction directly, adds an order, and calls `SaveChangesAsync`. The save throws an `InvalidOperationException` whose message contains `does not support user-initiated transactions`, and nothing is committed. **A transaction snippet that works on a context without retries can fail at runtime after someone enables resiliency.**

The fix is the one Microsoft documents, and it is already in `PlaceAsync`: ask the context for its execution strategy and put the whole transaction, from `BeginTransactionAsync` to `CommitAsync`, inside the delegate passed to `ExecuteAsync`. If a transient failure occurs, the strategy runs the entire delegate again. When no retrying strategy is configured, the default strategy runs it once, so the same code works in both configurations.

`RetryingStrategyReplaysTheWholeTransaction` proves the replay. A command interceptor makes the first stock `UPDATE` throw the injected fault, after the order has been inserted inside the transaction. The transaction is disposed and rolls back, the strategy calls the delegate again, and the second attempt commits. A new context finds exactly one order with two lines and each product decremented once.

Replaying a delegate has consequences of its own:

- **The delegate must rebuild its own state.** `PlaceAsync` clears the change tracker and creates a new `Order` at the start of each attempt. While preparing the sample, the retry test was run with the `Clear()` call removed. It failed: the first attempt's order was still tracked after its insert was rolled back, and the retried insert produced a second `Order` with the same key, which EF Core refused to track.
- **A failure during commit can be ambiguous.** Microsoft's documentation notes that if the connection drops while the transaction is being committed, the outcome is unknown, and that retrying as if it had rolled back can fail or duplicate data. It describes adding a check that the work succeeded, for example with `ExecuteInTransactionAsync` and its `verifySucceeded` delegate. In this sample, `Order.Reference` has a unique index, so a retry of an order that actually committed would fail with a constraint violation instead of creating a duplicate. That makes the ambiguity visible, not resolved: the caller still has to find out what happened.
- **Retries need to be safe to repeat.** Only the database work belongs inside the delegate. Anything that leaves the process would be repeated too, which is one more reason the next section keeps it out.

## What the Transaction Does Not Do

`RollbackDoesNotUndoACallThatAlreadyLeftTheProcess` places `ORD-1002` with a deliberately broken variant that notifies the warehouse after inserting the order and before reserving stock, inside the open transaction. The stock `UPDATE` fails and the transaction rolls back, so the database has no order, but the warehouse has already received the notice for `ORD-1002`. In a real system, that is a pick list for an order that does not exist.

A database transaction covers statements sent through its connection to one database. It cannot undo an HTTP call, an email, a message published to a broker, a file written to storage, or a payment taken by another service. Keep those effects outside the transaction, and decide explicitly what happens in the gap between the commit and the effect: commit first and send afterward, record the intent in the same transaction and deliver it later (an outbox), or design the remote operation so that it can be repeated or reconciled. The deeper tutorial linked below covers these failure windows.

Also outside the transaction's promise:

- **Lost updates and other concurrency anomalies.** As the earlier test showed, an atomic read-modify-write can still overwrite a concurrent change. Use a concurrency token, a set-based update, or an isolation level chosen for the specific anomaly, and test it on the production provider, where locking and isolation semantics apply.
- **Exactly-once behavior.** A transaction makes its own statements commit or roll back together. It does not make a retried request, a duplicate message, or a remote call happen exactly once.
- **Other databases and services.** Work in a second database, or in a second context with its own connection, is not in this transaction unless you deliberately share the connection and transaction, and a distributed transaction is a separate decision with its own support limits.

## What the Tests Show

The appendix contains twelve test methods. Each creates and seeds its own SQLite database file, runs one scenario, and reads the outcome through a new context. Failures come from the database's `CHECK` constraint, except in the two retry tests, which use an injected fault and a stand-in retrying strategy.

| Claim | Test |
| --- | --- |
| One `SaveChangesAsync` commits the order, its lines, and both stock changes | `OneSaveCommitsTheOrderAndTheStockTogether` |
| When one change in that save violates the constraint, none of its changes are committed, including the valid lamp decrement | `OneSaveThatFailsLeavesNothingBehind` |
| Two saves on one context commit separately: the order and lines persist when the second save fails, while the failed context still tracks a value the database rejected | `TwoSavesCanCommitTheOrderWithoutItsStock` |
| A save followed by set-based updates without a transaction commits the order and the lamp decrement, and fails only the shade | `SeparateWritesCanCommitTheOrderAndPartOfTheStock` |
| The explicit transaction commits the order, lines, and both decrements together | `ExplicitTransactionCommitsTheOrderAndTheStockTogether` |
| When the last write fails, the explicit transaction rolls back the order, its lines, and the lamp decrement, and leaves no current transaction | `ExplicitTransactionRollsBackEveryWriteWhenOneFails` |
| The operation refuses to run, and saves nothing, when the caller left other changes pending | `PlaceAsyncRefusesAContextWithOtherPendingChanges` |
| With a retrying strategy, a transaction begun outside the strategy makes `SaveChangesAsync` throw, and nothing is committed | `RetryingStrategyRejectsAManualTransactionOutsideIt` |
| Inside the strategy, a transient failure after the first insert replays the whole transaction, and the result is committed once | `RetryingStrategyReplaysTheWholeTransaction` |
| Two atomic read-modify-write saves with a stale read lose one decrement | `AnAtomicSaveCanStillLoseAConcurrentUpdate` |
| A set-based decrement under the same interleaving applies both decrements | `ASetBasedDecrementUsesTheRowsCurrentValue` |
| Rolling back does not undo a call made inside the transaction | `RollbackDoesNotUndoACallThatAlreadyLeftTheProcess` |

**These tests show the guarantees on SQLite, in one process, with interleavings arranged by hand.** They do not show how your production database isolates truly concurrent transactions, how its locks and deadlock detection behave, which errors its provider's retrying strategy treats as transient, or what happens when a commit's outcome is unknown. Those need tests against the production provider. The concurrency tests show a stale read and a set-based update in a fixed order; they are not a load test, and the stand-in strategy is not SQL Server's.

## Decision Table

| Situation | What to use | Why |
| --- | --- | --- |
| Every change the invariant needs can be tracked and saved together, such as a parent with its children | One `SaveChangesAsync`, with no explicit transaction | On a relational provider, one save is already one transaction. Adding another changes nothing except the code a reader has to check |
| Several writes share one local invariant and cannot honestly become one save, such as a tracked insert with a set-based update, or a save whose generated value the next write needs | One explicit transaction, owned by one operation, inside the execution strategy, around only those writes | It makes the writes commit or roll back together, and keeps the commit visible in one place |
| Several saves that do not share an invariant | Separate saves | Wrapping them together only lengthens the transaction and couples unrelated failures |
| A concurrent change could be overwritten | A concurrency token, a set-based update, or a deliberately chosen isolation level, tested on the production provider | Atomicity alone does not prevent lost updates |
| The operation also calls another service, sends a message, or waits for a person | Commit local state, then perform the remote effect outside the transaction, with a recorded intent or reconciliation | A database rollback cannot undo a remote side effect, and a transaction should not stay open while something waits |

## Continue Deeper

This article stayed with one relational unit of work. [Data-Access Boundaries and Transaction Reasoning with EF Core](../../aspnetcore/data-access-boundaries-and-transaction-reasoning.md) widens it: who should own persistence when repositories and stores are involved, the failure windows on each side of an external call, idempotency, outbox patterns, recovery, and how to test the boundary you actually depend on. Read it when your unit of work reaches beyond one database.

The context lifetime table above assumed a scoped `DbContext`. [Your Dependency Injection Lifetime Is an Ownership Decision](dependency-injection-lifetime-is-ownership-decision.md) explains why a context is registered as scoped, what goes wrong when a longer-lived service captures it, and how background work should create its own scope for each unit of work.

### Related Work

- [Transactions](https://learn.microsoft.com/en-us/ef/core/saving/transactions), in the EF Core documentation, describes the default transaction around `SaveChanges`, provider support, `BeginTransaction`, savepoints, and sharing a transaction across contexts.
- [Connection resiliency](https://learn.microsoft.com/en-us/ef/core/miscellaneous/connection-resiliency), in the EF Core documentation, describes execution strategies, the `InvalidOperationException` for user-initiated transactions, running the transaction inside `ExecuteAsync`, and commit failures with `verifySucceeded`.
- [ExecuteUpdate and ExecuteDelete](https://learn.microsoft.com/en-us/ef/core/saving/execute-insert-update-delete), in the EF Core documentation, explains that set-based updates execute immediately, bypass the change tracker, and need an explicit transaction to join other writes.
- [Handling concurrency conflicts](https://learn.microsoft.com/en-us/ef/core/saving/concurrency), in the EF Core documentation, explains optimistic concurrency, concurrency tokens, and `DbUpdateConcurrencyException`.
- [DbContext lifetime, configuration, and initialization](https://learn.microsoft.com/en-us/ef/core/dbcontext-configuration/), in the EF Core documentation, describes a context as a short-lived unit of work and how ASP.NET Core scopes it.
- [SQLite database provider limitations](https://learn.microsoft.com/en-us/ef/core/providers/sqlite/limitations), in the EF Core documentation, lists the SQLite provider's differences from other relational providers.

---

## The Short Answer

Start from the invariant, not from the API. If every change the invariant needs can be tracked and saved in one `SaveChangesAsync`, you already have a transaction on any relational provider; collapse separate saves into one rather than wrapping them. Two saves are two transactions, and a failure in the second can leave the first committed, even on the same request-scoped context.

Add an explicit transaction when one local invariant needs several writes that cannot become one save, such as an order insert and a set-based stock decrement. Keep it in one operation that owns the whole unit of work, cover only those writes, and run it inside the context's execution strategy so it still works, and is retried as a whole, when resiliency is enabled. Check the outcome through a fresh context. Then remember what the transaction does not do: it does not stop a stale read from overwriting a concurrent change, it does not make anything happen exactly once, and it cannot undo an HTTP call, message, or notice that has already left the process.

---

## Appendix: Complete Code

The sample has two projects: a class library with the model and the operations, and a test project. Every file below was compiled and run as shown. The code is original to this article and is offered under the MIT License, as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md).

### Environment used for verification

- .NET SDK 10.0.116 with runtime 10.0.16, target framework `net10.0`, on Linux x64 (Ubuntu 24.04), in the default Debug configuration.
- `Microsoft.EntityFrameworkCore.Sqlite` 10.0.16, xUnit v3 4.0.4, `Microsoft.NET.Test.Sdk` 18.12.0, and `xunit.runner.visualstudio` 4.0.2, each resolved at the pinned version. The command used Microsoft.Testing.Platform, which `global.json` selects for `dotnet test` on the .NET 10 SDK; the two VSTest packages remain for Visual Studio Test Explorer compatibility.
- `global.json` permits any .NET 10 SDK from feature band 10.0.100 onward rather than requiring the SDK used for the recorded run.
- Warnings treated as errors, with the `latest-recommended` .NET analyzers; both projects built without warnings.
- The command `dotnet test --project Tests/OrderPlacement.Tests.csproj`, run from the folder that contains `global.json`, built both projects and reported 12 passing tests, with the same result on three consecutive runs on December 16, 2026.
- Each test creates its database in the system temporary folder and deletes it when the test ends. No database server is needed.
- The sample depends on the packages listed in its project files. They are not part of this article's original code and remain under their own licenses.

### Project files

```text
global.json
App/OrderPlacement.csproj
App/OrderPlacement.cs
Tests/OrderPlacement.Tests.csproj
Tests/Usings.cs
Tests/TestSupport.cs
Tests/BrokenOrderWrites.cs
Tests/TransactionTests.cs
```

The application project is a library because the tests call its operations directly. In an ASP.NET Core application, `Program.cs` would register `ShopContext` with `AddDbContext`, which gives it a scoped lifetime, and an endpoint or handler would call `OrderWrites.PlaceAsync` with that context. The schema is created with `EnsureCreatedAsync` for the tests; a real application would normally use migrations.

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

`App/OrderPlacement.csproj`:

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
    <PackageReference Include="Microsoft.EntityFrameworkCore.Sqlite" Version="10.0.16" />
  </ItemGroup>

</Project>
```

`App/OrderPlacement.cs`:

```csharp
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage;

namespace OrderPlacement;

public sealed class Product
{
    public int Id { get; set; }
    public required string Sku { get; set; }
    public int OnHand { get; set; }
}

public sealed class Order
{
    public int Id { get; set; }
    public required string Reference { get; set; }
    public ICollection<OrderLine> Lines { get; } = [];
}

public sealed class OrderLine
{
    public int Id { get; set; }
    public int OrderId { get; set; }
    public int ProductId { get; set; }
    public int Quantity { get; set; }
}

public sealed record OrderRequest(string Reference, IReadOnlyList<LineRequest> Lines);

public sealed record LineRequest(int ProductId, int Quantity);

public sealed class ShopContext(DbContextOptions<ShopContext> options) : DbContext(options)
{
    public DbSet<Product> Products => Set<Product>();
    public DbSet<Order> Orders => Set<Order>();
    public DbSet<OrderLine> OrderLines => Set<OrderLine>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        ArgumentNullException.ThrowIfNull(modelBuilder);

        modelBuilder.Entity<Product>(product =>
        {
            product.ToTable(table => table.HasCheckConstraint(
                "CK_Products_OnHand_NotNegative", "\"OnHand\" >= 0"));
            product.HasIndex(p => p.Sku).IsUnique();
        });

        modelBuilder.Entity<Order>().HasIndex(o => o.Reference).IsUnique();

        modelBuilder.Entity<OrderLine>(line =>
        {
            line.ToTable(table => table.HasCheckConstraint(
                "CK_OrderLines_Quantity_Positive", "\"Quantity\" > 0"));
            line.HasOne<Product>().WithMany().HasForeignKey(l => l.ProductId);
        });
    }
}

public sealed class UnknownProductException(int productId)
    : Exception($"Product {productId} does not exist.")
{
    public int ProductId { get; } = productId;
}

public static class OrderWrites
{
    // One save: the order, its lines, and the stock changes are all tracked
    // changes, so one SaveChangesAsync applies them in one database transaction.
    public static async Task<int> PlaceWithOneSaveAsync(
        ShopContext db, OrderRequest request, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(db);
        ArgumentNullException.ThrowIfNull(request);

        Order order = NewOrder(request);

        foreach (LineRequest line in request.Lines)
        {
            Product product = await db.Products.SingleOrDefaultAsync(
                    p => p.Id == line.ProductId, cancellationToken)
                ?? throw new UnknownProductException(line.ProductId);

            product.OnHand -= line.Quantity;
        }

        db.Orders.Add(order);
        await db.SaveChangesAsync(cancellationToken);
        return order.Id;
    }

    // Two writes that must succeed or fail together: the order (one save) and a
    // set-based stock decrement that runs immediately, outside SaveChangesAsync.
    // The explicit transaction is what joins them.
    public static async Task<int> PlaceAsync(
        ShopContext db, OrderRequest request, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(db);
        ArgumentNullException.ThrowIfNull(request);

        // This operation owns the context's unit of work. It refuses to run if the
        // caller left other changes pending, because it would commit or discard them.
        if (db.ChangeTracker.HasChanges())
        {
            throw new InvalidOperationException(
                "PlaceAsync must start with no pending changes on the context.");
        }

        // With a retrying execution strategy, everything inside this delegate is
        // replayed as one unit. Without one, the default strategy runs it once.
        IExecutionStrategy strategy = db.Database.CreateExecutionStrategy();

        return await strategy.ExecuteAsync(
            async ct =>
            {
                // A retry starts again from a clean change tracker.
                db.ChangeTracker.Clear();

                Order order = NewOrder(request);

                // If anything below throws before CommitAsync, disposing the
                // transaction rolls it back.
                await using IDbContextTransaction transaction =
                    await db.Database.BeginTransactionAsync(ct);

                db.Orders.Add(order);
                await db.SaveChangesAsync(ct);

                await ReserveStockAsync(db, request, ct);

                await transaction.CommitAsync(ct);
                return order.Id;
            },
            cancellationToken);
    }

    public static Order NewOrder(OrderRequest request)
    {
        ArgumentNullException.ThrowIfNull(request);

        var order = new Order { Reference = request.Reference };

        foreach (LineRequest line in request.Lines)
        {
            order.Lines.Add(new OrderLine { ProductId = line.ProductId, Quantity = line.Quantity });
        }

        return order;
    }

    // The database computes OnHand - Quantity from the row's current value.
    // ExecuteUpdateAsync sends the UPDATE now; it is not a tracked change.
    public static async Task ReserveStockAsync(
        ShopContext db, OrderRequest request, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(db);
        ArgumentNullException.ThrowIfNull(request);

        foreach (LineRequest line in request.Lines)
        {
            int updated = await db.Products
                .Where(p => p.Id == line.ProductId)
                .ExecuteUpdateAsync(
                    setters => setters.SetProperty(p => p.OnHand, p => p.OnHand - line.Quantity),
                    cancellationToken);

            if (updated != 1)
            {
                throw new UnknownProductException(line.ProductId);
            }
        }
    }
}
```

### Test project

`Tests/OrderPlacement.Tests.csproj`:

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
    <PackageReference Include="Microsoft.NET.Test.Sdk" Version="18.12.0" />
    <PackageReference Include="xunit.v3" Version="4.0.4" />
    <PackageReference Include="xunit.runner.visualstudio" Version="4.0.2">
      <PrivateAssets>all</PrivateAssets>
      <IncludeAssets>runtime; build; native; contentfiles; analyzers; buildtransitive</IncludeAssets>
    </PackageReference>
  </ItemGroup>

  <ItemGroup>
    <ProjectReference Include="../App/OrderPlacement.csproj" />
  </ItemGroup>

</Project>
```

`Tests/Usings.cs`:

```csharp
global using Xunit;
```

### Test support

`TestDatabase` gives each test its own SQLite file and opens a new connection for every context. `RetryOnInjectedFault` stands in for a provider's retrying strategy, and `FailFirstStockUpdate` injects one transient failure.

`Tests/TestSupport.cs`:

```csharp
using System.Data.Common;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.EntityFrameworkCore.Storage;
using OrderPlacement;

namespace OrderPlacement.Tests;

// One SQLite database file per test. Every context opens its own connection,
// so a fresh context reads what was committed, not what another context tracks.
public sealed class TestDatabase : IAsyncDisposable
{
    public const int LampId = 1;
    public const int ShadeId = 2;

    private readonly string _path =
        Path.Combine(Path.GetTempPath(), $"orders-{Guid.NewGuid():N}.db");

    private string ConnectionString => $"Data Source={_path};Pooling=False";

    public static async Task<TestDatabase> CreateAsync()
    {
        var database = new TestDatabase();
        await using ShopContext db = database.NewContext();
        await db.Database.EnsureCreatedAsync(TestContext.Current.CancellationToken);

        db.Products.AddRange(
            new Product { Id = LampId, Sku = "DESK-LAMP", OnHand = 5 },
            new Product { Id = ShadeId, Sku = "LAMP-SHADE", OnHand = 1 });
        await db.SaveChangesAsync(TestContext.Current.CancellationToken);
        return database;
    }

    public ShopContext NewContext(params IInterceptor[] interceptors) =>
        new(new DbContextOptionsBuilder<ShopContext>()
            .UseSqlite(ConnectionString)
            .AddInterceptors(interceptors)
            .Options);

    // Stands in for a provider's retrying strategy, such as SQL Server's
    // EnableRetryOnFailure. It retries only the fault the tests inject.
    public ShopContext NewRetryingContext(params IInterceptor[] interceptors) =>
        new(new DbContextOptionsBuilder<ShopContext>()
            .UseSqlite(
                ConnectionString,
                sqlite => sqlite.ExecutionStrategy(
                    dependencies => new RetryOnInjectedFault(dependencies)))
            .AddInterceptors(interceptors)
            .Options);

    // Evidence comes from a new context: what the database committed.
    public async Task<Snapshot> ReadCommittedAsync()
    {
        CancellationToken ct = TestContext.Current.CancellationToken;
        await using ShopContext db = NewContext();

        Dictionary<int, int> onHand = await db.Products
            .AsNoTracking()
            .ToDictionaryAsync(p => p.Id, p => p.OnHand, ct);
        List<string> orders = await db.Orders
            .AsNoTracking()
            .OrderBy(o => o.Id)
            .Select(o => o.Reference)
            .ToListAsync(ct);
        int lines = await db.OrderLines.CountAsync(ct);

        return new Snapshot(onHand[LampId], onHand[ShadeId], orders, lines);
    }

    public ValueTask DisposeAsync()
    {
        File.Delete(_path);
        return ValueTask.CompletedTask;
    }
}

public sealed record Snapshot(int LampOnHand, int ShadeOnHand, IReadOnlyList<string> Orders, int Lines);

public static class Requests
{
    // Two lamps and one shade: there is enough stock for both lines.
    public static OrderRequest Fits(string reference = "ORD-1001") =>
        new(reference, [new LineRequest(TestDatabase.LampId, 2), new LineRequest(TestDatabase.ShadeId, 1)]);

    // Two lamps and two shades: the shade line would take OnHand to -1, so the
    // CHECK constraint rejects it. The lamp line on its own would have fitted.
    public static OrderRequest ShadeShortfall(string reference = "ORD-1002") =>
        new(reference, [new LineRequest(TestDatabase.LampId, 2), new LineRequest(TestDatabase.ShadeId, 2)]);
}

public sealed class InjectedTransientException() : Exception("Injected transient fault.");

public sealed class RetryOnInjectedFault(ExecutionStrategyDependencies dependencies)
    : ExecutionStrategy(dependencies, maxRetryCount: 2, maxRetryDelay: TimeSpan.Zero)
{
    protected override bool ShouldRetryOn(Exception exception) => exception is InjectedTransientException;

    protected override TimeSpan? GetNextDelay(Exception lastException) =>
        base.GetNextDelay(lastException) is null ? null : TimeSpan.Zero;
}

// Fails the first stock UPDATE once, after the order has been saved inside the
// transaction, to simulate a dropped connection in the middle of the unit of work.
public sealed class FailFirstStockUpdate : DbCommandInterceptor
{
    public int Failures { get; private set; }

    public override ValueTask<InterceptionResult<int>> NonQueryExecutingAsync(
        DbCommand command,
        CommandEventData eventData,
        InterceptionResult<int> result,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(command);

        if (Failures == 0 && command.CommandText.StartsWith("UPDATE \"Products\"", StringComparison.Ordinal))
        {
            Failures++;
            throw new InjectedTransientException();
        }

        return base.NonQueryExecutingAsync(command, eventData, result, cancellationToken);
    }
}
```

### The deliberately broken operations

These methods break the invariant on purpose so the tests can show each failure. Do not copy them.

`Tests/BrokenOrderWrites.cs`:

```csharp
using OrderPlacement;

namespace OrderPlacement.Tests;

// Do not copy these. Each one deliberately breaks the invariant so the tests can
// show the failure.
public static class BrokenOrderWrites
{
    // Two SaveChangesAsync calls, each its own transaction.
    public static async Task<int> PlaceWithTwoSavesAsync(
        ShopContext db, OrderRequest request, CancellationToken cancellationToken)
    {
        Order order = OrderWrites.NewOrder(request);
        db.Orders.Add(order);
        await db.SaveChangesAsync(cancellationToken); // commits the order and its lines

        foreach (LineRequest line in request.Lines)
        {
            Product product = await db.Products.FindAsync([line.ProductId], cancellationToken)
                ?? throw new UnknownProductException(line.ProductId);
            product.OnHand -= line.Quantity;
        }

        await db.SaveChangesAsync(cancellationToken); // a second, separate transaction
        return order.Id;
    }

    // The repaired PlaceAsync without its transaction.
    public static async Task<int> PlaceWithoutTransactionAsync(
        ShopContext db, OrderRequest request, CancellationToken cancellationToken)
    {
        Order order = OrderWrites.NewOrder(request);
        db.Orders.Add(order);
        await db.SaveChangesAsync(cancellationToken);
        await OrderWrites.ReserveStockAsync(db, request, cancellationToken); // each UPDATE commits alone
        return order.Id;
    }

    // A remote call made while the transaction is open.
    public static async Task<int> PlaceAndNotifyInsideTransactionAsync(
        ShopContext db, OrderRequest request, Func<string, Task> notifyWarehouse, CancellationToken cancellationToken)
    {
        Order order = OrderWrites.NewOrder(request);

        await using var transaction = await db.Database.BeginTransactionAsync(cancellationToken);
        db.Orders.Add(order);
        await db.SaveChangesAsync(cancellationToken);

        await notifyWarehouse(order.Reference); // leaves the process before the commit

        await OrderWrites.ReserveStockAsync(db, request, cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return order.Id;
    }
}
```

### Tests

`Tests/TransactionTests.cs`:

```csharp
using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;
using OrderPlacement;

namespace OrderPlacement.Tests;

public sealed class TransactionTests
{
    private static CancellationToken Ct => TestContext.Current.CancellationToken;

    // The failure comes from the database: SQLite's CHECK constraint, error code 19.
    private static void AssertStockConstraintFailed(Exception exception)
    {
        SqliteException sqlite = exception as SqliteException
            ?? Assert.IsType<SqliteException>(exception.InnerException);
        Assert.Equal(19, sqlite.SqliteErrorCode); // SQLITE_CONSTRAINT
        Assert.Contains("CK_Products_OnHand_NotNegative", sqlite.Message, StringComparison.Ordinal);
    }

    [Fact]
    public async Task OneSaveCommitsTheOrderAndTheStockTogether()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using (ShopContext db = database.NewContext())
        {
            await OrderWrites.PlaceWithOneSaveAsync(db, Requests.Fits(), Ct);
        }

        Snapshot committed = await database.ReadCommittedAsync();
        Assert.Equal(["ORD-1001"], committed.Orders);
        Assert.Equal(2, committed.Lines);
        Assert.Equal(3, committed.LampOnHand);
        Assert.Equal(0, committed.ShadeOnHand);
    }

    [Fact]
    public async Task OneSaveThatFailsLeavesNothingBehind()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using (ShopContext db = database.NewContext())
        {
            DbUpdateException failure = await Assert.ThrowsAsync<DbUpdateException>(
                () => OrderWrites.PlaceWithOneSaveAsync(db, Requests.ShadeShortfall(), Ct));
            AssertStockConstraintFailed(failure);
        }

        // The lamp line was valid, but nothing from this save was committed.
        Snapshot committed = await database.ReadCommittedAsync();
        Assert.Empty(committed.Orders);
        Assert.Equal(0, committed.Lines);
        Assert.Equal(5, committed.LampOnHand);
        Assert.Equal(1, committed.ShadeOnHand);
    }

    [Fact]
    public async Task TwoSavesCanCommitTheOrderWithoutItsStock()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using (ShopContext db = database.NewContext())
        {
            DbUpdateException failure = await Assert.ThrowsAsync<DbUpdateException>(
                () => BrokenOrderWrites.PlaceWithTwoSavesAsync(db, Requests.ShadeShortfall(), Ct));
            AssertStockConstraintFailed(failure);

            // The failed context still holds its own view: tracked, never committed.
            Product shade = db.ChangeTracker.Entries<Product>().Single(e => e.Entity.Id == TestDatabase.ShadeId).Entity;
            Assert.Equal(-1, shade.OnHand);
            Assert.Equal(EntityState.Modified, db.Entry(shade).State);
        }

        // The database: the first save committed, the second did not.
        Snapshot committed = await database.ReadCommittedAsync();
        Assert.Equal(["ORD-1002"], committed.Orders);
        Assert.Equal(2, committed.Lines);
        Assert.Equal(5, committed.LampOnHand);
        Assert.Equal(1, committed.ShadeOnHand);
    }

    [Fact]
    public async Task SeparateWritesCanCommitTheOrderAndPartOfTheStock()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using (ShopContext db = database.NewContext())
        {
            SqliteException failure = await Assert.ThrowsAsync<SqliteException>(
                () => BrokenOrderWrites.PlaceWithoutTransactionAsync(db, Requests.ShadeShortfall(), Ct));
            AssertStockConstraintFailed(failure);
        }

        // The order, its lines, and the lamp decrement each committed on their own.
        Snapshot committed = await database.ReadCommittedAsync();
        Assert.Equal(["ORD-1002"], committed.Orders);
        Assert.Equal(2, committed.Lines);
        Assert.Equal(3, committed.LampOnHand);
        Assert.Equal(1, committed.ShadeOnHand);
    }

    [Fact]
    public async Task ExplicitTransactionCommitsTheOrderAndTheStockTogether()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using (ShopContext db = database.NewContext())
        {
            await OrderWrites.PlaceAsync(db, Requests.Fits(), Ct);
        }

        Snapshot committed = await database.ReadCommittedAsync();
        Assert.Equal(["ORD-1001"], committed.Orders);
        Assert.Equal(2, committed.Lines);
        Assert.Equal(3, committed.LampOnHand);
        Assert.Equal(0, committed.ShadeOnHand);
    }

    [Fact]
    public async Task ExplicitTransactionRollsBackEveryWriteWhenOneFails()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using (ShopContext db = database.NewContext())
        {
            SqliteException failure = await Assert.ThrowsAsync<SqliteException>(
                () => OrderWrites.PlaceAsync(db, Requests.ShadeShortfall(), Ct));
            AssertStockConstraintFailed(failure);
            Assert.Null(db.Database.CurrentTransaction);
        }

        Snapshot committed = await database.ReadCommittedAsync();
        Assert.Empty(committed.Orders);
        Assert.Equal(0, committed.Lines);
        Assert.Equal(5, committed.LampOnHand);
        Assert.Equal(1, committed.ShadeOnHand);
    }

    [Fact]
    public async Task PlaceAsyncRefusesAContextWithOtherPendingChanges()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using (ShopContext db = database.NewContext())
        {
            db.Products.Add(new Product { Sku = "UNRELATED", OnHand = 1 });

            await Assert.ThrowsAsync<InvalidOperationException>(
                () => OrderWrites.PlaceAsync(db, Requests.Fits(), Ct));
        }

        Snapshot committed = await database.ReadCommittedAsync();
        Assert.Empty(committed.Orders);
    }

    [Fact]
    public async Task RetryingStrategyRejectsAManualTransactionOutsideIt()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using (ShopContext db = database.NewRetryingContext())
        {
            await using var transaction = await db.Database.BeginTransactionAsync(Ct);
            db.Orders.Add(OrderWrites.NewOrder(Requests.Fits()));

            InvalidOperationException failure = await Assert.ThrowsAsync<InvalidOperationException>(
                () => db.SaveChangesAsync(Ct));
            Assert.Contains("does not support user-initiated transactions", failure.Message, StringComparison.Ordinal);
        }

        Snapshot committed = await database.ReadCommittedAsync();
        Assert.Empty(committed.Orders);
    }

    [Fact]
    public async Task RetryingStrategyReplaysTheWholeTransaction()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        var fault = new FailFirstStockUpdate();

        await using (ShopContext db = database.NewRetryingContext(fault))
        {
            await OrderWrites.PlaceAsync(db, Requests.Fits(), Ct);
        }

        // The first attempt saved the order, failed on the stock update, and rolled
        // back. The second attempt ran the whole delegate again and committed once.
        Assert.Equal(1, fault.Failures);
        Snapshot committed = await database.ReadCommittedAsync();
        Assert.Equal(["ORD-1001"], committed.Orders);
        Assert.Equal(2, committed.Lines);
        Assert.Equal(3, committed.LampOnHand);
        Assert.Equal(0, committed.ShadeOnHand);
    }

    [Fact]
    public async Task AnAtomicSaveCanStillLoseAConcurrentUpdate()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using ShopContext first = database.NewContext();
        await using ShopContext second = database.NewContext();

        // The second request reads the lamp (OnHand 5) before the first one commits.
        await second.Products.SingleAsync(p => p.Id == TestDatabase.LampId, Ct);

        var lampOnly = new LineRequest(TestDatabase.LampId, 2);
        await OrderWrites.PlaceWithOneSaveAsync(first, new OrderRequest("ORD-A", [lampOnly]), Ct);
        await OrderWrites.PlaceWithOneSaveAsync(second, new OrderRequest("ORD-B", [lampOnly]), Ct);

        // Both saves were atomic. Four lamps were ordered, but only two were taken
        // from stock, because the second save wrote 5 - 2 from its stale read.
        Snapshot committed = await database.ReadCommittedAsync();
        Assert.Equal(["ORD-A", "ORD-B"], committed.Orders);
        Assert.Equal(3, committed.LampOnHand);
    }

    [Fact]
    public async Task ASetBasedDecrementUsesTheRowsCurrentValue()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using ShopContext first = database.NewContext();
        await using ShopContext second = database.NewContext();

        // Same interleaving: the second context has read OnHand 5 and still tracks it.
        await second.Products.SingleAsync(p => p.Id == TestDatabase.LampId, Ct);

        var lampOnly = new LineRequest(TestDatabase.LampId, 2);
        await OrderWrites.PlaceAsync(first, new OrderRequest("ORD-A", [lampOnly]), Ct);
        await OrderWrites.PlaceAsync(second, new OrderRequest("ORD-B", [lampOnly]), Ct);

        Snapshot committed = await database.ReadCommittedAsync();
        Assert.Equal(["ORD-A", "ORD-B"], committed.Orders);
        Assert.Equal(1, committed.LampOnHand);
    }

    [Fact]
    public async Task RollbackDoesNotUndoACallThatAlreadyLeftTheProcess()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        var warehouseNotices = new List<string>();

        await using (ShopContext db = database.NewContext())
        {
            await Assert.ThrowsAsync<SqliteException>(
                () => BrokenOrderWrites.PlaceAndNotifyInsideTransactionAsync(
                    db,
                    Requests.ShadeShortfall(),
                    reference =>
                    {
                        warehouseNotices.Add(reference);
                        return Task.CompletedTask;
                    },
                    Ct));
        }

        // The database rolled back. The notice was already sent.
        Snapshot committed = await database.ReadCommittedAsync();
        Assert.Empty(committed.Orders);
        Assert.Equal(["ORD-1002"], warehouseNotices);
    }
}
```
