---
title: Do You Need an Explicit EF Core Transaction for This Save?
description: With default settings and no wider transaction, one SaveChangesAsync is atomic on a relational provider. Add a transaction when an invariant spans writes.
author: Christopher D. Cavell
published: "2026-12-16"
summary: An order and its lines are saved, stock is taken from the shelf count, and a developer wonders whether to add BeginTransactionAsync. On a relational provider, with EF Core's default transaction behavior and no transaction already open, one SaveChangesAsync applies all of its tracked changes atomically, so when the whole unit of work fits in one save, that save is the boundary. Two saves without an explicit transaction commit separately, and a failure in the second can leave the first committed. An explicit transaction is justified when one local invariant needs several writes that cannot become one save, such as a tracked insert and a set-based ExecuteUpdateAsync. Keep that transaction in one coordinating operation, run it inside the execution strategy so a retrying strategy can replay it as a whole, and verify the result in tests through a fresh context. Atomicity does not prevent lost updates, and a database rollback does not undo an HTTP call or a message that has already left the process.
feed: true
x_post: By default, with no wider transaction open, one SaveChangesAsync is already atomic on a relational provider. Add BeginTransactionAsync only when one invariant spans several writes.
x_hashtags:
  - DotNet
x_question: "Where does your unit of work end?"
---

# Do You Need an Explicit EF Core Transaction for This Save?

**Pattern classification:** General learning material

**Difficulty:** Intermediate

**Prerequisites:** Comfortable reading C# and adding entities and calling `SaveChangesAsync` with EF Core. Change tracking, `ExecuteUpdateAsync`, explicit transactions, execution strategies, and the SQLite test setup are explained in the article. No AsiBackbone package or prior Learning material is required.

**Sample scope:** The sample uses EF Core 10 with the SQLite provider (`Microsoft.EntityFrameworkCore.Sqlite` 10.0.16), a relational provider that supports transactions, and enforces its rule with a database `CHECK` constraint. The behavior the article relies on (one atomic `SaveChangesAsync` on a provider that supports transactions, with default settings and no wider transaction open, `BeginTransactionAsync`, `ExecuteUpdateAsync` running immediately, and execution strategies) is documented for current EF Core versions; `ExecuteUpdateAsync` was added in EF Core 7. Isolation, locking, and retry behavior differ between database engines, and SQLite allows one writer at a time, so the tests show the guarantee on SQLite and do not substitute for tests against your production provider. The shop, its products, orders, and references are fictional. The example has no web host: the operations take a `DbContext`, as an endpoint or handler would receive one. Both operations validate the request's shape (a reference, at least one non-null line, positive quantities) before writing. The transactional operation, `PlaceAsync`, then lets the provider's exceptions surface for an unknown product, insufficient stock, or a repeated reference, so that the tests can show where each failure comes from; a real application would translate those into its own results.

**Verification:** The application code, project files, and twenty test methods in the [appendix](#appendix-complete-code), one of them a theory, were compiled and run on .NET 10 on December 16, 2026, and all twenty-six test cases passed on three consecutive runs; the appendix records the [environment and command](#environment-used-for-verification). Each outcome the article attributes to a named test is asserted by that test, mostly as committed database state. Where the article explains the mechanism behind an outcome, such as identity resolution or SQLite reusing a key, that explanation comes from the documentation and the observed outcome; the tests do not assert every internal step. Statements attributed to Microsoft's documentation reflect that documentation as of December 16, 2026, and were not otherwise tested.

**License:** Original prose is licensed under [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/), and original code examples are additionally offered under the [MIT License](https://opensource.org/license/mit), as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md). Third-party material, where identified, remains under its original license.

**What this article covers:** stating the invariant a save must keep; why one `SaveChangesAsync` is atomic by default on a relational provider, and what that depends on; how two saves leave partial state when the second fails; why an atomic save still loses a concurrent update; a set-based stock decrement that cannot join `SaveChangesAsync`; the smallest explicit transaction that joins the writes, owned by one operation; reading committed state through a fresh context; context, request, transaction, and workflow lifetimes; retrying execution strategies; what a rollback cannot undo; and a decision table.

**In plain terms:** a bank teller who moves money between two of your accounts writes both halves on one slip and stamps it once. If the second half cannot be written, the slip is torn up and neither half happened. Writing two slips and stamping each one is faster to explain, until the second stamp fails and one account has been debited with nothing credited anywhere. The stamp is the transaction. The question is not whether to use stamps, but how much goes on one slip.

## The Save in Question

A small shop places orders. Each order has lines, and each line takes stock from a product's shelf count. A product starts with `OnHand` set to its stock, and a database `CHECK` constraint keeps `OnHand` from going below zero.

Before choosing any API, state the rule in one sentence:

> **An order is recorded only if stock was taken for every one of its lines, and stock is taken only for an order that is recorded.**

This is a local invariant: every row it mentions lives in one relational database. Whether you need an explicit transaction depends on how many separate writes it takes to keep it.

The tests seed a desk lamp with five on hand and a lamp shade with one. Order `ORD-1001` asks for two lamps and one shade, which fits. Order `ORD-1002` asks for two lamps and two shades. The lamp line would fit on its own, but the shade line would take `OnHand` to `-1`, so the `CHECK` constraint rejects it. That rejection is the forced persistence failure in most of the failure tests below: it comes from the database, deterministically, after EF Core has sent the earlier statements, not from a mock that throws before anything is persisted.

## One `SaveChangesAsync` Is Atomic by Default

The first version loads each product, lowers its shelf count, adds the order with its lines, and saves once:

```csharp
Order order = NewOrder(request); // validates, and builds the lines in product order

foreach (OrderLine line in order.Lines)
{
    Product product = await db.Products.SingleOrDefaultAsync(
            p => p.Id == line.ProductId, cancellationToken)
        ?? throw new UnknownProductException(line.ProductId);

    product.OnHand -= line.Quantity;
}

db.Orders.Add(order);
await db.SaveChangesAsync(cancellationToken);
```

`NewOrder` validates the request and builds the order with its lines. This operation leaves ownership of the context with its caller: it saves whatever else is pending on the context, and it joins a transaction the caller has already begun on it. The caller decides what else goes into the commit, and what to do with the context if the save fails.

Every change here is tracked: in this example, one new order, its new lines, and two modified products. Microsoft's [transactions documentation](https://learn.microsoft.com/en-us/ef/core/saving/transactions) states that, by default, if the database provider supports transactions, all changes in a single call to `SaveChanges` are applied in a transaction, and if any of them fail, the transaction is rolled back and none are applied. The same page notes that all relational database providers support transactions, while other kinds of provider may throw or do nothing when transaction APIs are called, so this guarantee belongs to the provider, not to EF Core alone. The EF Core InMemory provider, for example, is not a relational database and cannot demonstrate it.

Two settings qualify "by default". `Database.AutoTransactionBehavior` defaults to `WhenNeeded`: EF Core starts a transaction when a save needs one, and for most single SQL statements relies on the database's implicit transaction instead, so the save is all or nothing either way. Setting it to `Never` removes that guarantee, and the documentation warns that earlier commands of a multi-command save may then stay committed. And if a transaction is already open, whether begun on the context or an ambient `TransactionScope` that the provider enlists in, the save joins it and does not commit by itself; that case is the subject of the rest of this article. Later statements about "one save" assume these defaults.

`OneSaveCommitsTheOrderAndTheStockTogether` places `ORD-1001` and finds the order, its two lines, and both stock changes committed. `OneSaveThatFailsLeavesNothingBehind` places `ORD-1002`. `SaveChangesAsync` throws a `DbUpdateException` whose inner `SqliteException` has error code 19 (`SQLITE_CONSTRAINT`) and names `CK_Products_OnHand_NotNegative`. A new context then finds no order, no lines, five lamps, and one shade. The lamp decrement was valid, and it was still rolled back, because it was part of the same save.

**If the whole unit of work fits in one `SaveChangesAsync`, and you have not changed the default behavior, that call is the transaction. You do not need to add one.** This includes the common parent-and-children case: add the parent with its children attached and save once, and EF Core inserts the parent, propagates its generated key to the children, and inserts them in the same transaction.

## Two Saves Without an Explicit Transaction Commit Separately

Now the same work is split, with default settings and no wider transaction, as it often is when an "add order" step and a "reserve stock" step each end with their own save:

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

**After a failed save, the safest default is to discard the context.** In this test, its order is tracked as saved, and its products are still marked modified with values the database rejected, so another `SaveChangesAsync` on it would try to write them again. For a failure you understand and can recover from, code may deliberately reset the tracked state and continue, but clearing the change tracker does not repair a failed connection or transaction. The one-save operation leaves this decision to its caller, which owns the context. It joins a transaction the caller began on the context, and an ambient `TransactionScope` only if the provider enlists in it; the tests do not exercise ambient enlistment on SQLite.

The fix for this version is usually not a transaction. Nothing here needs two saves: move the stock change before the first save, delete the second, and it becomes the one-save version above. Reach for an explicit transaction only when collapsing the writes is not possible or not wise.

## When One Save Cannot Hold the Unit of Work

The one-save version has a different problem, and a transaction does not fix it.

`AnAtomicSaveCanStillLoseAConcurrentUpdate` uses two contexts, as two concurrent requests would. It does not run them at the same moment: it arranges the steps in a fixed order to reproduce a stale read, so the result does not depend on thread timing. The second context reads the lamp, with five on hand, before the first places `ORD-A` for two lamps and commits three. The second then places `ORD-B` for two lamps. Its query for the lamp still runs, but the context already tracks that product, and identity resolution returns the tracked instance with its stale value of five rather than the new database value. The save writes `5 - 2 = 3`. Both saves were atomic and both orders exist, but the database shows three lamps on hand: two of the four lamps ordered were never deducted.

**Atomicity means that each save is all or nothing. It does not mean that a value read before the save is still current when the save commits.** That is a concurrency problem, and there are two common answers. EF Core's [optimistic concurrency](https://learn.microsoft.com/en-us/ef/core/saving/concurrency) makes the update fail if the row changed since it was read: configure a concurrency token, and `SaveChangesAsync` throws `DbUpdateConcurrencyException` when the `UPDATE` matches no rows, which your code must handle. On a database with no automatically updated token type, such as SQLite, the application must assign the token a new value on each change, and a set-based `ExecuteUpdateAsync` does not check or update a token unless you add it to the statement yourself. The other answer is to stop reading the value at all and let the database compute it, in one statement, from the row's current value:

```csharp
int updated = await db.Products
    .Where(p => p.Id == line.ProductId)
    .ExecuteUpdateAsync(
        setters => setters.SetProperty(p => p.OnHand, p => p.OnHand - line.Quantity),
        cancellationToken);
```

`ASetBasedDecrementUsesTheRowsCurrentValue` repeats the same arranged interleaving with this decrement, and finds one lamp on hand after both orders. There is no application read to go stale. The operation it calls, shown below, also clears the context's change tracker first, so the stale lamp that the second context had loaded is detached and cannot be written back by a later save.

How truly concurrent `UPDATE` statements interact is the database engine's business. SQLite allows one writer at a time. Server databases differ by engine and isolation level, with row locks, row versioning, deadlock detection, and serialization failures that a caller may have to retry. Verify that behavior on your production provider.

This choice changes the transaction question. Microsoft's documentation is explicit that `ExecuteUpdate` and `ExecuteDelete` take effect immediately, have no interaction with the change tracker, cannot be accumulated and applied by `SaveChanges`, and do not start a transaction of their own. The order still has to be saved with `SaveChangesAsync`, so the unit of work is now at least two writes, and they cannot become one save.

Without a transaction, the result is worse than before. `SeparateWritesCanCommitTheOrderAndPartOfTheStock` runs the repaired operation with its transaction removed. The order and its lines commit, the lamp `UPDATE` commits and leaves three lamps, and only the shade `UPDATE` fails. The database now holds an order with no complete stock reservation, and two lamps taken for an order that did not reserve its shade.

This is the case the explicit transaction exists for: **one local invariant, several writes that cannot honestly become one save.** Other examples include a value that the database generates in one save and that the next write needs, when navigation properties or client-generated keys cannot supply it in the same save, and a stored procedure or raw SQL statement that has to commit with tracked changes, which joins the transaction only if it runs on the same connection and transaction, or in an ambient transaction that the provider enlists in.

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

    if (db.Database.CurrentTransaction is not null || Transaction.Current is not null)
    {
        throw new InvalidOperationException(
            "PlaceAsync must start its own transaction; one is already open.");
    }

    Validate(request);
    request = request with { Lines = [.. request.Lines] };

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

(The argument checks and comments are in the appendix.) `Validate` rejects a missing or blank reference, a missing or empty line list, a null line, and a quantity that is not positive, before anything is written; `AnInvalidRequestIsRejectedBeforeAnyWrite` covers the seven cases through `PlaceAsync`, and `NewOrder` runs the same checks for the one-save operation. The line list is then copied, so every attempt uses the same snapshot of the lines even if the caller's list changes later. The caller must not change the list while `PlaceAsync` validates and copies it, and the lines themselves are immutable records. `ReserveStockAsync` runs the `ExecuteUpdateAsync` decrement above once per line, as its own `UPDATE` statement, in product ID order; `StockIsUpdatedInProductOrderNotRequestOrder` pins that order. It calls the method through the broken no-transaction variant, where each committed `UPDATE` shows the order they ran in, so it pins `ReserveStockAsync`, which `PlaceAsync` uses. It is `internal`, not public, because outside a transaction each of its statements would commit by itself. That is a convention limiting who calls it, not enforcement: code in the same assembly could still call it without a transaction, as the broken variants do.

`ExplicitTransactionCommitsTheOrderAndTheStockTogether` places `ORD-1001` and finds everything committed. `ExplicitTransactionRollsBackEveryWriteWhenOneFails` places `ORD-1002`. The order `INSERT` and the lamp `UPDATE` succeed inside the transaction, the shade `UPDATE` fails with the constraint error, and the exception leaves the `await using` block before `CommitAsync`. Disposing an uncommitted transaction rolls it back, so the context's `CurrentTransaction` is null afterward, and a new context finds no order, no lines, five lamps, and one shade. `TwoLinesForOneProductCannotOverdrawItsStock` shows the same rollback when one order asks for three lamps on each of two lines: each line fits alone, and the second decrement fails. `AnUnknownProductIsRejectedByTheForeignKeyAndRolledBack` shows that an unknown product is caught earlier, by the order line's foreign key when the order is saved, and surfaces as a `DbUpdateException`.

The sample lets the `CHECK` constraint report insufficient stock so that the failure comes from the database, after earlier statements in the transaction have run. That is a deliberate teaching choice. Production code would usually state the rule in the update itself, with `Where(p => p.Id == line.ProductId && p.OnHand >= line.Quantity)`, and return its own result instead of letting a provider exception become control flow. Zero affected rows then means either that the product does not exist or that it has too little stock; if the business contract needs different responses, the code must tell the two apart, for example with a follow-up existence check inside the same transaction. Keep the constraint as a backstop. The transaction question does not change: the earlier writes still need to be rolled back. And the scope stays small on purpose: this is transactional consistency for a simplified stock decrement, not a reservation system with cancellation, expiry, fulfillment, and reconciliation.

A few choices keep this transaction small and its ownership visible:

- **One operation owns it.** The transaction starts and ends in `PlaceAsync`. It is not started in middleware or a filter and committed by whichever repository happens to run last. A reader can see every statement that the commit covers.
- **It covers only the invariant.** Validation, loading reference data, and building the response stay outside it. The longer a transaction stays open, the longer it can hold locks, and the more it can contend with other work. The order of the writes can matter too. On databases that use row-level locking, updating the contested stock rows late in the transaction and in a consistent product order can shorten how long their locks are held and reduce some deadlock opportunities, and building the order lines in the same product order gives a predictable application-level order, although the provider decides how the inserts are batched and their foreign keys checked. The actual effect depends on the engine, the isolation level, and the execution plan; the SQLite tests do not measure it.
- **It refuses to commit someone else's work.** `PlaceAsync` throws if the caller left other changes pending on the context, because its `SaveChangesAsync` would commit them as part of an order. `PlaceAsyncRefusesAContextWithOtherPendingChanges` adds an unrelated product before calling it and shows that the call throws and nothing, including that product, is saved. It also throws if a transaction is already open, either one begun through the context's `Database` API or an ambient `TransactionScope` (`Transaction.Current`), because then the caller, not `PlaceAsync`, would decide whether the order commits; `PlaceAsyncRefusesToRunInsideACallersTransaction` and `PlaceAsyncRefusesToRunInsideAnAmbientTransaction` pin both.
- **It takes over the context while it runs.** `ChangeTracker.Clear()` prepares each attempt for a retry, and it also detaches any unchanged entities the caller had loaded. On success, the new order is left tracked. If an attempt fails after the order was inserted and the transaction rolls back normally, the context can still track that order, with a key that was never committed. (A validation or ownership failure happens before this operation clears the tracker or tracks its order, and a failure during commit is different again, because the order may in fact have committed; see the retry section.) So the contract is: the caller must not rely on entities it loaded earlier staying tracked, and should discard the context after a failure. If the context is shared with other work in the request, the alternative is Microsoft's own pattern: create a new context inside the retried delegate, for example from an `IDbContextFactory<TContext>`, so each attempt has its own change tracker.
- **It does not mix tracked and untracked edits of the same rows.** `ExecuteUpdateAsync` does not update tracked entities. Microsoft's [ExecuteUpdate and ExecuteDelete documentation](https://learn.microsoft.com/en-us/ef/core/saving/execute-insert-update-delete) shows a later `SaveChangesAsync` overwriting a set-based update with a stale tracked value, and says it is usually a good idea to avoid mixing the two. Here the products are never tracked inside the operation.

When `SaveChangesAsync` runs inside a transaction you started, EF Core does not start another. On providers that support them, it creates a savepoint first and rolls back to the savepoint if the save fails, which leaves your transaction open for you to decide what to do. There are exceptions: the documentation notes that EF Core creates no savepoints on SQL Server when Multiple Active Result Sets (MARS) is enabled on the connection, and then a failed save can leave the transaction in an unknown state. The operation above does not catch and continue, so it does not depend on savepoints; it lets the failure end the whole transaction. The tests whose failure happens inside that save, such as the unknown product and the repeated reference, run through this savepoint path, but they do not assert it or continue the transaction afterward.

## Read the Evidence From a Fresh Context

This is advice for tests and investigations, not a rule that production code must re-read everything it writes. Every test in the appendix decides what happened by opening a new `ShopContext` and querying with `AsNoTracking`. Each test also uses its own SQLite database file, created and seeded for that test and deleted afterward, and every context opens its own connection to it. A new context on a new connection can see only what was committed.

The context that ran the operation is not evidence. In `TwoSavesCanCommitTheOrderWithoutItsStock`, after the second save fails, the original context still tracks the shade with `OnHand` at `-1` in state `Modified`: a value that the database rejected and never stored. The tracker describes what the context intends to save, not what the database holds.

The same test setup separates four lifetimes that are easy to blur:

| Lifetime | What decides it | In this example |
| --- | --- | --- |
| Context | Who creates and disposes the `DbContext`; in ASP.NET Core, usually a scoped registration | Each test gives each operation call its own context. In an application, several operations in one request may share the scoped context, which is why `PlaceAsync` refuses pending changes and an open transaction |
| Request | The HTTP request, from the first middleware to the response | Not modeled. A request may run several operations, and each `SaveChangesAsync` still commits on its own unless a wider transaction is open |
| Transaction | `BeginTransactionAsync` to `CommitAsync`, or one `SaveChangesAsync` | The body of `PlaceAsync`, a few statements long |
| Workflow | The business process, which may include people and other systems | Not a transaction. A workflow that waits should persist its state and end its transaction |

None of these equals another. A context can outlive several transactions; a request can hold several contexts if it creates them through a factory; a context shared across concurrent work is not just long-lived but unsafe, because a `DbContext` is not thread-safe; and a workflow that waits for a manager's approval or a carrier's reply may take hours. **Do not hold a database transaction open while a person reviews something or while an HTTP call waits for a reply.** Commit the state you have, release the transaction, and continue from what was persisted when the reply arrives.

## Retrying Execution Strategies Change the Shape

Many applications configure [connection resiliency](https://learn.microsoft.com/en-us/ef/core/miscellaneous/connection-resiliency), such as `EnableRetryOnFailure` for SQL Server, which installs a retrying execution strategy. With one in place, each query and each `SaveChangesAsync` becomes a unit that can be retried after a transient failure. A transaction that you begin yourself defines a larger unit, which the strategy cannot replay by retrying one statement at a time. Microsoft's documentation states that manually controlled transactions are incompatible with implicitly invoked retrying execution strategies, and that you will get an `InvalidOperationException` saying that the configured strategy does not support user-initiated transactions.

The SQLite provider used here has no built-in retrying strategy, so the tests configure a small one, `RetryOnInjectedFault`, which retries only an exception the tests throw on purpose. That reproduces the same control-flow shape on SQLite. It is not SQL Server's strategy, and it does not show which real errors a provider treats as transient.

`RetryingStrategyRejectsAManualTransactionOutsideIt` begins a transaction directly, adds an order, and calls `SaveChangesAsync`. The save throws an `InvalidOperationException` whose message contains `does not support user-initiated transactions`, and nothing is committed. **A transaction snippet that works on a context without retries can fail at runtime after someone enables resiliency.**

The fix is the one Microsoft documents, and it is already in `PlaceAsync`: ask the context for its execution strategy and put the whole transaction, from `BeginTransactionAsync` to `CommitAsync`, inside the delegate passed to `ExecuteAsync`. If an exception that the strategy classifies as transient occurs, the strategy can run the entire delegate again. That makes the operation retriable; whether repeating it is correct is still your design's responsibility, as the bullets below explain. When no retrying strategy is configured, the default strategy runs it once, so the same code works in both configurations.

`RetryingStrategyReplaysTheWholeTransaction` shows the replay. A command interceptor throws the injected fault in place of the first stock `UPDATE`, after the order has been inserted inside the transaction. The connection stays healthy, so this tests the strategy's replay and the rollback of the first attempt, not connection recovery or a failed commit. The transaction is disposed and rolls back, the strategy calls the delegate again, and the second attempt commits. A new context finds exactly one order with two lines and each product decremented once.

Replaying a delegate has consequences of its own:

- **The delegate must rebuild its own state.** `PlaceAsync` clears the change tracker and creates a new `Order` at the start of each attempt. `ARetryThatKeepsTheFailedAttemptsEntitiesFails` runs the same delegate without `Clear()`. The first attempt's order is still tracked after its insert was rolled back, with the key SQLite assigned to it. SQLite assigns the same key to the retried insert, and EF Core refuses to track a second `Order` with that key, so the retry fails and nothing is committed. A database that does not reuse the key would not fail this way, but the stale order would still be tracked as if it had been saved.
- **A failure during commit can be ambiguous.** Microsoft's documentation notes that if the connection drops while the transaction is being committed, the outcome is unknown, and that retrying as if it had rolled back can fail or duplicate data. It describes adding a check that the work succeeded, for example with `ExecuteInTransactionAsync` and its `verifySucceeded` delegate. This sample writes the delegate out so each step is visible; `ExecuteInTransactionAsync` packages the same begin, operate, and commit shape with that verification. In this sample, `Order.Reference` has a unique index, so a retry of an order that actually committed fails with a constraint violation instead of creating a duplicate; `ARepeatedReferenceFailsInsteadOfDuplicatingTheOrder` places the same order twice and shows the second attempt failing with stock taken once. Without that unique index, the same retry would insert a second order and take stock twice. Even with it, the ambiguity is visible, not resolved: the caller still has to find out what happened.
- **Retriable is not idempotent.** An execution strategy makes database work repeatable after a transient failure. It does not make the business operation idempotent. A stable request identifier, such as the order reference, and an explicit policy for verifying an unknown outcome are separate design decisions.
- **Retries need to be safe to repeat.** Only the database work belongs inside the delegate. Anything that leaves the process would be repeated too, which is one more reason the next section keeps it out.

## What the Transaction Does Not Do

`RollbackDoesNotUndoACallThatAlreadyLeftTheProcess` places `ORD-1002` with a deliberately broken variant that notifies the warehouse after inserting the order and before reserving stock, inside the open transaction. The stock `UPDATE` fails and the transaction rolls back, so the database has no order, but the warehouse has already received the notice for `ORD-1002`. In a real system, that is a pick list for an order that does not exist.

This local transaction covers statements sent through its connection to one database. It cannot undo an HTTP call, an email, a message published to a broker, a file written to storage, or a payment taken by another service. Keep those effects outside the transaction, and decide explicitly what happens in the gap between the commit and the effect: commit first and send afterward, record the intent in the same transaction and deliver it later (an outbox), or design the remote operation so that it can be repeated or reconciled. The deeper tutorial linked below covers these failure windows.

Also outside the transaction's promise:

- **Lost updates and other concurrency anomalies.** As the earlier test showed, an atomic read-modify-write can still overwrite a concurrent change. Use a concurrency token, a set-based update, or an isolation level chosen for the specific anomaly, and test it on the production provider, where locking and isolation semantics apply.
- **Exactly-once behavior.** A transaction makes its own statements commit or roll back together. It does not make a retried request, a duplicate message, or a remote call happen exactly once.
- **Other databases and services.** Work in a second database, or in a second context with its own connection, is not in this transaction unless you deliberately share the connection and transaction, or use an ambient `TransactionScope` that the providers enlist in. Ambient and distributed transactions are separate decisions, with limits of their own: Microsoft's transactions documentation notes that a provider must implement `System.Transactions` support or may ignore it, and that `TransactionScope` does not support asynchronous commit and rollback.

## What the Tests Show

The appendix contains twenty test methods, one of them a theory with seven cases, for twenty-six test cases. Each creates and seeds its own SQLite database file, runs one scenario, and reads the outcome through a new context. The forced persistence failures come from the database: the stock `CHECK` constraint, the order line's foreign key, or the unique order reference. The retry tests use an injected fault and a stand-in retrying strategy, and the ownership and validation tests fail in application code before anything is written. "Nothing committed" in the table means the snapshot matches the seed: no orders or lines, two products, and both stock counts unchanged. Each test enables SQLite foreign keys explicitly in its connection string.

| Claim | Test |
| --- | --- |
| One `SaveChangesAsync` commits the order, its lines, and both stock changes | `OneSaveCommitsTheOrderAndTheStockTogether` |
| When one change in that save violates the constraint, none of its changes are committed, including the valid lamp decrement | `OneSaveThatFailsLeavesNothingBehind` |
| Two saves on one context commit separately: the order and lines persist when the second save fails, while the failed context still tracks a value the database rejected | `TwoSavesCanCommitTheOrderWithoutItsStock` |
| A save followed by set-based updates without a transaction commits the order and the lamp decrement, and fails only the shade | `SeparateWritesCanCommitTheOrderAndPartOfTheStock` |
| Stock is updated in product ID order even when the request lists the shade first, so the lamp decrement commits before the shade fails | `StockIsUpdatedInProductOrderNotRequestOrder` |
| The explicit transaction commits the order, lines, and both decrements together | `ExplicitTransactionCommitsTheOrderAndTheStockTogether` |
| When the last write fails, the explicit transaction rolls back the order, its lines, and the lamp decrement, and leaves no current transaction | `ExplicitTransactionRollsBackEveryWriteWhenOneFails` |
| The operation refuses to run, and saves nothing, when the caller left other changes pending | `PlaceAsyncRefusesAContextWithOtherPendingChanges` |
| The operation refuses to run inside a transaction the caller already opened on the context | `PlaceAsyncRefusesToRunInsideACallersTransaction` |
| The operation refuses to run inside an ambient `TransactionScope` | `PlaceAsyncRefusesToRunInsideAnAmbientTransaction` |
| A null or blank reference, null or empty lines, a null line, a zero quantity, or a negative quantity is rejected with an `ArgumentException` before any write | `AnInvalidRequestIsRejectedBeforeAnyWrite` |
| An unknown product fails on the order line's foreign key, and nothing is committed | `AnUnknownProductIsRejectedByTheForeignKeyAndRolledBack` |
| Two lines for the same product that together exceed its stock roll back the whole order | `TwoLinesForOneProductCannotOverdrawItsStock` |
| Placing the same order reference twice fails on the unique index, and stock is taken once | `ARepeatedReferenceFailsInsteadOfDuplicatingTheOrder` |
| With a retrying strategy, a transaction begun outside the strategy makes `SaveChangesAsync` throw, and nothing is committed | `RetryingStrategyRejectsAManualTransactionOutsideIt` |
| Inside the strategy, an injected fault after the first insert makes the delegate run twice: the interceptor observes two order `INSERT` commands, one per attempt, and exactly one order is committed | `RetryingStrategyReplaysTheWholeTransaction` |
| The same replay without `ChangeTracker.Clear()` fails on SQLite, because the rolled-back order is still tracked with the key the retry receives | `ARetryThatKeepsTheFailedAttemptsEntitiesFails` |
| Two atomic read-modify-write saves, arranged so that one reads stale data, lose one decrement | `AnAtomicSaveCanStillLoseAConcurrentUpdate` |
| A set-based decrement under the same interleaving applies both decrements | `ASetBasedDecrementUsesTheRowsCurrentValue` |
| Rolling back does not undo a call made inside the transaction | `RollbackDoesNotUndoACallThatAlreadyLeftTheProcess` |

**These tests show the guarantees on SQLite, in one process, with interleavings arranged by hand.** They do not show how your production database isolates truly concurrent transactions, how its locks and deadlock detection behave, which errors its provider's retrying strategy treats as transient, or what happens when a commit's outcome is unknown. Those need tests against the production provider. The concurrency tests show a stale read and a set-based update in a fixed order; they are not a load test, and they say nothing about lock contention, deadlocks, or serialization failures. The stand-in strategy is not SQL Server's, and the injected fault is not a dropped connection.

## Decision Table

| Situation | What to use | Why |
| --- | --- | --- |
| Every change the invariant needs can be tracked and saved together, such as a parent with its children | One `SaveChangesAsync`, with no explicit transaction | With default settings on a relational provider and no wider transaction open, one save is already atomic. Wrapping it adds nothing to that guarantee and can lengthen locks |
| Several writes share one local invariant and cannot honestly become one save, such as a tracked insert with a set-based update, or a save whose generated value the next write needs | One explicit transaction, owned by one operation, inside the execution strategy, around only those writes | It makes the writes commit or roll back together, and keeps the commit visible in one place |
| Several saves that do not share an invariant | Separate saves | Wrapping them together only lengthens the transaction and couples unrelated failures |
| A concurrent change could be overwritten | A concurrency token, a set-based update (in production, with its stock condition in the `Where`, as described above), or a deliberately chosen isolation level, tested on the production provider | Atomicity alone does not prevent lost updates |
| The operation also calls another service, sends a message, or waits for a person | Either commit local state and then perform the remote effect, or record the intent in the same local transaction as the state change and deliver it after the commit (an outbox), with reconciliation for the gap | A database rollback cannot undo a remote side effect, and a transaction should not stay open while something waits |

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

Where this article attributes a statement to Microsoft's documentation, it paraphrases these pages as they read on December 16, 2026, apart from the short exception-message fragment quoted in the retry section.

---

## The Short Answer

Start from the invariant, not from the API. If every change the invariant needs can be tracked and saved in one `SaveChangesAsync`, then with EF Core's default settings on a relational provider, and no wider transaction open, you already have a transaction; collapse separate saves into one rather than wrapping them. Two saves without an explicit transaction commit separately, and a failure in the second can leave the first committed, even on the same request-scoped context.

Add an explicit transaction when one local invariant needs several writes that cannot become one save, such as an order insert and a set-based stock decrement. Keep it in one operation that owns the whole unit of work and refuses a transaction it did not start, cover only those writes, and run it inside the context's execution strategy so it still works, and is retried as a whole, when resiliency is enabled. In tests, check the committed outcome through a fresh context. Then remember what the transaction does not do: it does not stop a stale read from overwriting a concurrent change, it does not make anything happen exactly once, and it cannot undo an HTTP call, message, or notice that has already left the process.

---

## Appendix: Complete Code

The sample has two projects: a class library with the model and the operations, and a test project. Every file below was compiled and run as shown. The code was written for this article; its structure of a transaction inside the execution strategy's delegate follows the pattern in Microsoft's connection resiliency documentation, adapted to the shop example. It is offered under the MIT License, as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md).

### Environment used for verification

- .NET SDK 10.0.116 with runtime 10.0.16, target framework `net10.0`, on Linux x64 (Ubuntu 24.04), in the default Debug configuration.
- The direct package references are `Microsoft.EntityFrameworkCore.Sqlite` 10.0.16, xUnit v3 4.0.4, `Microsoft.NET.Test.Sdk` 18.12.0, and `xunit.runner.visualstudio` 4.0.2. A `PackageReference` version is a minimum, not an exact pin; the recorded run restored each at that version, with `Microsoft.EntityFrameworkCore` and `Microsoft.Data.Sqlite.Core` 10.0.16 and `SQLitePCLRaw.bundle_e_sqlite3` 2.1.14 as transitive dependencies. The command used Microsoft.Testing.Platform, which `global.json` selects for `dotnet test` on the .NET 10 SDK; the two VSTest packages remain for Visual Studio Test Explorer compatibility.
- `global.json` permits any .NET 10 SDK from feature band 10.0.100 onward rather than requiring the SDK used for the recorded run. A newer SDK can bring newer analyzers, so a warning that the recorded run did not report is possible.
- Warnings treated as errors, with the `latest-recommended` .NET analyzers; both projects built without warnings.
- The command `dotnet test --project Tests/OrderPlacement.Tests.csproj`, run from the folder that contains `global.json`, built both projects and reported 26 passing test cases (twenty test methods, one of them a theory), with the same result on three consecutive runs on December 16, 2026.
- Each test creates its database in the system temporary folder and deletes it when the test ends. No database server is needed.
- The sample depends on the packages listed in its project files and on their transitive dependencies. They are not part of this article's original code and remain under their own licenses.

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

The application project is a library because the tests call its operations directly. In an ASP.NET Core application, `Program.cs` would register `ShopContext` with `AddDbContext`, which gives it a scoped lifetime, and an endpoint or handler would call `OrderWrites.PlaceAsync` with that context. The schema is created with `EnsureCreatedAsync` for the tests; a real application would normally use migrations. The `CHECK` constraint SQL is written for SQLite and may need adjusting for another provider.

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

  <ItemGroup>
    <InternalsVisibleTo Include="OrderPlacement.Tests" />
  </ItemGroup>

</Project>
```

`App/OrderPlacement.cs`:

```csharp
using System.Transactions;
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
            // Restrict, not the default cascade: deleting a product must not delete order history.
            line.HasOne<Product>().WithMany().HasForeignKey(l => l.ProductId)
                .OnDelete(DeleteBehavior.Restrict);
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
    // changes, so with default settings and no wider transaction one
    // SaveChangesAsync applies them atomically. The caller owns the context: this
    // saves whatever else is pending on it, joins a transaction the caller began on
    // the context (or an ambient one, if the provider enlists in it), and after a
    // failure leaves its changes tracked, so the caller should discard the context.
    public static async Task<int> PlaceWithOneSaveAsync(
        ShopContext db, OrderRequest request, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(db);
        ArgumentNullException.ThrowIfNull(request);

        Order order = NewOrder(request);

        // Use the order's own lines, so the stock changes match the order even if
        // the caller's list changes during the awaits below.
        foreach (OrderLine line in order.Lines)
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
        // caller left other changes pending, because it would commit or discard them,
        // or if an EF Core or ambient (TransactionScope) transaction is already open,
        // because then the caller, not this operation, would decide the commit.
        if (db.ChangeTracker.HasChanges())
        {
            throw new InvalidOperationException(
                "PlaceAsync must start with no pending changes on the context.");
        }

        if (db.Database.CurrentTransaction is not null || Transaction.Current is not null)
        {
            throw new InvalidOperationException(
                "PlaceAsync must start its own transaction; one is already open.");
        }

        Validate(request);

        // Copy the line list so that every attempt uses the same snapshot of the
        // lines, even if the caller's list changes later. The caller must not change
        // the list while PlaceAsync validates and copies it; LineRequest is an
        // immutable record, so the copied lines cannot change afterward.
        request = request with { Lines = [.. request.Lines] };

        // With a retrying execution strategy, everything inside this delegate is
        // replayed as one unit. Without one, the default strategy runs it once.
        IExecutionStrategy strategy = db.Database.CreateExecutionStrategy();

        return await strategy.ExecuteAsync(
            async ct =>
            {
                // A retry starts again from a clean change tracker. This also detaches
                // any unchanged entities the caller had loaded: the context belongs to
                // this operation until it returns.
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

    // Rejects an invalid request before anything is written. The database
    // constraints remain as a backstop, not as the validation contract.
    internal static void Validate(OrderRequest request)
    {
        ArgumentNullException.ThrowIfNull(request);

        if (string.IsNullOrWhiteSpace(request.Reference))
        {
            throw new ArgumentException("OrderRequest.Reference is required.", nameof(request));
        }

        if (request.Lines is not { Count: > 0 })
        {
            throw new ArgumentException("OrderRequest.Lines needs at least one line.", nameof(request));
        }

        if (request.Lines.Any(line => line is null))
        {
            throw new ArgumentException("OrderRequest.Lines contains a null line.", nameof(request));
        }

        if (request.Lines.Any(line => line.Quantity <= 0))
        {
            throw new ArgumentException("Every line in OrderRequest.Lines needs a positive quantity.", nameof(request));
        }
    }

    // NewOrder is the only validation for the one-save operation, which calls it
    // directly; for PlaceAsync it repeats the earlier check. Lines are added in
    // product order, a predictable application-level order; how the provider
    // batches the inserts and checks their foreign keys is up to the provider.
    internal static Order NewOrder(OrderRequest request)
    {
        Validate(request);

        var order = new Order { Reference = request.Reference };

        foreach (LineRequest line in request.Lines.OrderBy(l => l.ProductId))
        {
            order.Lines.Add(new OrderLine { ProductId = line.ProductId, Quantity = line.Quantity });
        }

        return order;
    }

    // The database computes OnHand - Quantity from the row's current value, and
    // the CHECK constraint rejects a result below zero. Each line sends its own
    // UPDATE now; it is not a tracked change, and without the caller's
    // transaction each one commits on its own. Keeping this method internal is a
    // convention that limits callers, not an enforcement: code in this assembly
    // could still call it without a transaction. Products are updated in a
    // consistent order (by ID), a common way to reduce deadlock opportunities on
    // databases that lock rows.
    internal static async Task ReserveStockAsync(
        ShopContext db, OrderRequest request, CancellationToken cancellationToken)
    {
        foreach (LineRequest line in request.Lines.OrderBy(l => l.ProductId))
        {
            int updated = await db.Products
                .Where(p => p.Id == line.ProductId)
                .ExecuteUpdateAsync(
                    setters => setters.SetProperty(p => p.OnHand, p => p.OnHand - line.Quantity),
                    cancellationToken);

            // Defensive: in this model the order line's foreign key normally
            // rejects an unknown product first, when the order is saved.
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

    // Foreign Keys=True makes foreign-key enforcement explicit rather than relying
    // on how the bundled SQLite library was compiled.
    private string ConnectionString => $"Data Source={_path};Pooling=False;Foreign Keys=True";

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

        return new Snapshot(onHand[LampId], onHand[ShadeId], orders, lines, onHand.Count);
    }

    public ValueTask DisposeAsync()
    {
        File.Delete(_path);
        return ValueTask.CompletedTask;
    }
}

public sealed record Snapshot(
    int LampOnHand, int ShadeOnHand, IReadOnlyList<string> Orders, int Lines, int Products)
{
    // The seeded state, as far as the snapshot records it: no orders, no lines,
    // two products, and both stock counts unchanged.
    public bool IsUntouched =>
        LampOnHand == 5 && ShadeOnHand == 1 && Orders.Count == 0 && Lines == 0 && Products == 2;
}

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

// Throws a retryable exception once, instead of sending the first stock UPDATE,
// after the order has been saved inside the transaction. The connection stays
// healthy: this exercises the strategy's replay of the delegate, not connection
// recovery, the provider's transient-error classification, or a failed commit.
public sealed class FailFirstStockUpdate : DbCommandInterceptor
{
    public int Failures { get; private set; }

    // Counts attempts: each attempt of PlaceAsync inserts its order once.
    public int OrderInserts { get; private set; }

    public override ValueTask<InterceptionResult<DbDataReader>> ReaderExecutingAsync(
        DbCommand command,
        CommandEventData eventData,
        InterceptionResult<DbDataReader> result,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(command);

        if (command.CommandText.Contains("INSERT INTO \"Orders\"", StringComparison.Ordinal))
        {
            OrderInserts++;
        }

        return base.ReaderExecutingAsync(command, eventData, result, cancellationToken);
    }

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
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage;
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

    // PlaceAsync without ChangeTracker.Clear(): a retry starts with the failed
    // attempt's entities still tracked.
    public static async Task<int> PlaceWithRetryButNoClearAsync(
        ShopContext db, OrderRequest request, CancellationToken cancellationToken)
    {
        IExecutionStrategy strategy = db.Database.CreateExecutionStrategy();

        return await strategy.ExecuteAsync(
            async ct =>
            {
                Order order = OrderWrites.NewOrder(request);

                await using IDbContextTransaction transaction =
                    await db.Database.BeginTransactionAsync(ct);

                db.Orders.Add(order);
                await db.SaveChangesAsync(ct);

                await OrderWrites.ReserveStockAsync(db, request, ct);

                await transaction.CommitAsync(ct);
                return order.Id;
            },
            cancellationToken);
    }
}
```

### Tests

`Tests/TransactionTests.cs`:

```csharp
using System.Transactions;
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
        Assert.True((await database.ReadCommittedAsync()).IsUntouched);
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
    public async Task StockIsUpdatedInProductOrderNotRequestOrder()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using (ShopContext db = database.NewContext())
        {
            // The shade line comes first in the request. Without a transaction, each
            // UPDATE commits alone, so what committed shows the order they ran in.
            var shadeFirst = new OrderRequest(
                "ORD-1007",
                [new LineRequest(TestDatabase.ShadeId, 2), new LineRequest(TestDatabase.LampId, 2)]);

            SqliteException failure = await Assert.ThrowsAsync<SqliteException>(
                () => BrokenOrderWrites.PlaceWithoutTransactionAsync(db, shadeFirst, Ct));
            AssertStockConstraintFailed(failure);
        }

        // The lamp (ID 1) was updated before the failing shade (ID 2).
        Snapshot committed = await database.ReadCommittedAsync();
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

        Assert.True((await database.ReadCommittedAsync()).IsUntouched);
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

        // Neither the order nor the caller's unrelated product was saved.
        Assert.True((await database.ReadCommittedAsync()).IsUntouched);
    }

    [Fact]
    public async Task PlaceAsyncRefusesToRunInsideACallersTransaction()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using (ShopContext db = database.NewContext())
        {
            await using var transaction = await db.Database.BeginTransactionAsync(Ct);

            await Assert.ThrowsAsync<InvalidOperationException>(
                () => OrderWrites.PlaceAsync(db, Requests.Fits(), Ct));
        }

        Assert.True((await database.ReadCommittedAsync()).IsUntouched);
    }

    [Fact]
    public async Task PlaceAsyncRefusesToRunInsideAnAmbientTransaction()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using (ShopContext db = database.NewContext())
        {
            using var scope = new TransactionScope(TransactionScopeAsyncFlowOption.Enabled);

            await Assert.ThrowsAsync<InvalidOperationException>(
                () => OrderWrites.PlaceAsync(db, Requests.Fits(), Ct));
        }

        Assert.True((await database.ReadCommittedAsync()).IsUntouched);
    }

    [Theory]
    [InlineData("null reference")]
    [InlineData("blank reference")]
    [InlineData("null lines")]
    [InlineData("no lines")]
    [InlineData("null line")]
    [InlineData("zero quantity")]
    [InlineData("negative quantity")]
    public async Task AnInvalidRequestIsRejectedBeforeAnyWrite(string problem)
    {
        OrderRequest request = problem switch
        {
            "null reference" => new(null!, [new LineRequest(TestDatabase.LampId, 1)]),
            "blank reference" => new(" ", [new LineRequest(TestDatabase.LampId, 1)]),
            "null lines" => new("ORD-1003", null!),
            "no lines" => new("ORD-1003", []),
            "null line" => new("ORD-1003", [null!]),
            "zero quantity" => new("ORD-1003", [new LineRequest(TestDatabase.LampId, 0)]),
            _ => new("ORD-1003", [new LineRequest(TestDatabase.LampId, -1)]),
        };

        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using (ShopContext db = database.NewContext())
        {
            ArgumentException failure = await Assert.ThrowsAsync<ArgumentException>(
                () => OrderWrites.PlaceAsync(db, request, Ct));
            Assert.Equal("request", failure.ParamName);
            Assert.Contains("OrderRequest.", failure.Message, StringComparison.Ordinal);
        }

        Assert.True((await database.ReadCommittedAsync()).IsUntouched);
    }

    [Fact]
    public async Task AnUnknownProductIsRejectedByTheForeignKeyAndRolledBack()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using (ShopContext db = database.NewContext())
        {
            var request = new OrderRequest("ORD-1004", [new LineRequest(99, 1)]);

            // The order line's foreign key fails when the order is saved, before any
            // stock UPDATE, so the caller sees the provider's exception.
            DbUpdateException failure = await Assert.ThrowsAsync<DbUpdateException>(
                () => OrderWrites.PlaceAsync(db, request, Ct));
            SqliteException sqlite = Assert.IsType<SqliteException>(failure.InnerException);
            Assert.Equal(19, sqlite.SqliteErrorCode);
            Assert.Contains("FOREIGN KEY", sqlite.Message, StringComparison.Ordinal);
        }

        Assert.True((await database.ReadCommittedAsync()).IsUntouched);
    }

    [Fact]
    public async Task TwoLinesForOneProductCannotOverdrawItsStock()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        await using (ShopContext db = database.NewContext())
        {
            // Three lamps and three more: each line fits on its own, together they do not.
            var request = new OrderRequest(
                "ORD-1005",
                [new LineRequest(TestDatabase.LampId, 3), new LineRequest(TestDatabase.LampId, 3)]);

            SqliteException failure = await Assert.ThrowsAsync<SqliteException>(
                () => OrderWrites.PlaceAsync(db, request, Ct));
            AssertStockConstraintFailed(failure);
        }

        Assert.True((await database.ReadCommittedAsync()).IsUntouched);
    }

    [Fact]
    public async Task ARepeatedReferenceFailsInsteadOfDuplicatingTheOrder()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        var lampOnly = new OrderRequest("ORD-1006", [new LineRequest(TestDatabase.LampId, 1)]);

        await using (ShopContext db = database.NewContext())
        {
            await OrderWrites.PlaceAsync(db, lampOnly, Ct);
        }

        // The same request again, as a retry after an unknown commit outcome would send it.
        await using (ShopContext db = database.NewContext())
        {
            DbUpdateException failure = await Assert.ThrowsAsync<DbUpdateException>(
                () => OrderWrites.PlaceAsync(db, lampOnly, Ct));
            SqliteException sqlite = Assert.IsType<SqliteException>(failure.InnerException);
            Assert.Equal(19, sqlite.SqliteErrorCode);
            Assert.Contains("UNIQUE", sqlite.Message, StringComparison.Ordinal);
        }

        Snapshot committed = await database.ReadCommittedAsync();
        Assert.Equal(["ORD-1006"], committed.Orders);
        Assert.Equal(1, committed.Lines);
        Assert.Equal(4, committed.LampOnHand);
        Assert.Equal(1, committed.ShadeOnHand);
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

        Assert.True((await database.ReadCommittedAsync()).IsUntouched);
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
        Assert.Equal(2, fault.OrderInserts);
        Snapshot committed = await database.ReadCommittedAsync();
        Assert.Equal(["ORD-1001"], committed.Orders);
        Assert.Equal(2, committed.Lines);
        Assert.Equal(3, committed.LampOnHand);
        Assert.Equal(0, committed.ShadeOnHand);
    }

    [Fact]
    public async Task ARetryThatKeepsTheFailedAttemptsEntitiesFails()
    {
        await using TestDatabase database = await TestDatabase.CreateAsync();
        var fault = new FailFirstStockUpdate();

        await using (ShopContext db = database.NewRetryingContext(fault))
        {
            // The first attempt's order is still tracked, with the key SQLite gave it
            // before the rollback. SQLite hands the same key to the retried insert.
            DbUpdateException failure = await Assert.ThrowsAsync<DbUpdateException>(
                () => BrokenOrderWrites.PlaceWithRetryButNoClearAsync(db, Requests.Fits(), Ct));
            // Exception types and message text as observed with EF Core 10.0.16.
            InvalidOperationException tracking = Assert.IsType<InvalidOperationException>(failure.InnerException);
            Assert.Contains("cannot be tracked", tracking.Message, StringComparison.Ordinal);
        }

        Assert.Equal(1, fault.Failures);
        Assert.True((await database.ReadCommittedAsync()).IsUntouched);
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
        Assert.True((await database.ReadCommittedAsync()).IsUntouched);
        Assert.Equal(["ORD-1002"], warehouseNotices);
    }
}
```
