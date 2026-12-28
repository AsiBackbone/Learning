---
title: Your ASP.NET Core Request Timed Out. Did the Work Stop?
description: Learn what ASP.NET Core request cancellation actually stops, how to propagate tokens, and how to protect work shared by multiple callers.
author: Christopher D. Cavell
published: "2026-12-28"
summary: A client gives up on a slow stock lookup, and the API notices, but the warehouse keeps working because nobody passed the cancellation on. Ending a caller's wait, signaling cancellation, having the running code observe it, and knowing the final outcome are four separate events. Give work that belongs to one request that request's token, plus a separate budget for the dependency where one is justified. Give work shared by several callers its own lifetime, and let each caller cancel only its own wait. Then decide which waiting counts against the deadline, and never read a timeout as proof that a remote write did not happen.
feed: true
x_post: A timed-out request is not proof that its work stopped. Separate cancellation of the caller's wait from cancellation of the operation.
x_hashtags:
  - DotNet
  - AspNetCore
---

# Your ASP.NET Core Request Timed Out. Did the Work Stop?

**Pattern classification:** General learning material

**Difficulty:** Intermediate

**Prerequisites:** Comfortable reading C#, `async` and `await`, and minimal API endpoints. Cancellation tokens, linked tokens, and shared tasks are explained as they appear. No AsiBackbone package or prior Learning material is required.

**Sample scope:** The sample targets ASP.NET Core 10 and runs on Kestrel. Middleware behavior observed in the tests applies to version 10.0.16, the version tested; statements about other versions come from the linked reports and source. The stock system, tenants, and SKUs are fictional.

**Verification:** The code in the [appendix](#appendix-complete-code) was compiled and run on December 28, 2026. All 51 test cases passed on three consecutive runs; the appendix records the [environment and commands](#environment-used-for-verification). Statements attributed to documentation reflect those pages when they were consulted for this article and, unless a named test covers them, were not separately tested.

**License:** Original prose is licensed under [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/), and original code examples are additionally offered under the [MIT License](https://opensource.org/license/mit), as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md). Third-party material, where identified, remains under its original license.

**What this article covers:** a request whose client left while its downstream call kept running; what a disconnect, a timeout, and a shutdown each signal; passing a request's token to the work it owns, with a separate budget for the dependency; sharing one read between callers so that one of them can leave; whether time spent in a queue counts against a deadline; and what to record so that you can tell what happened.

**In plain terms:** you order at a counter, wait a while, and walk out. Leaving ends your waiting. It does not reach the kitchen unless someone tells the cook, and the cook still has to decide to stop. If two people were waiting for the same tray of bread, your leaving is no reason to throw it away.

## The Client Left. The Warehouse Did Not Notice.

A stock API answers one question by asking a slower warehouse service:

```csharp
app.MapGet("/broken/{tenant}/{sku}", async (string tenant, string sku, IStockSource warehouse) =>
    Results.Ok(await warehouse.ReadAsync(new StockKey(tenant, sku))));
```

The warehouse slows down. A client waits, gives up, and closes its connection. ASP.NET Core notices and signals `HttpContext.RequestAborted`. Nothing else changes: the call to the warehouse is still open, the warehouse is still working, and even if it finishes, the client that asked will never see the answer. If clients retry, each retry adds another abandoned read.

The slowness is not the bug. The bug is a missing connection. `ReadAsync` accepts a cancellation token, but the parameter is optional and the endpoint never supplied one:

```csharp
Task<StockLevel> ReadAsync(StockKey key, CancellationToken cancellationToken = default);
```

`BrokenEndpointLeavesTheWarehouseWorkingAfterTheClientLeaves` shows this over real connections, with a client, the API, and a warehouse on Kestrel. The API observes the disconnect. The warehouse observes nothing and finishes its work.

The compiler does not complain. The .NET analyzer rule [CA2016](https://learn.microsoft.com/en-us/dotnet/fundamentals/code-analysis/quality-rules/ca2016) reports calls that could forward a token but do not, when it is enabled, and only analyzes methods whose last parameter is a token. This endpoint's lambda has no such parameter, so the sample builds cleanly with the `latest-recommended` analyzers. When an unused `CancellationToken` parameter was added to the endpoint as an experiment, the same build reported CA2016. Accepting the token is what makes the omission visible. In interfaces you own, you can go further and make the token a required parameter, so that leaving it out does not compile. It is optional here so that the broken version can be shown.

## Four Events That Look Like One

"The request was canceled" can mean any of these:

1. **A caller stopped waiting.** The client closed the connection, or an `await` ended early.
2. **Cancellation was signaled.** A `CancellationToken` changed state.
3. **The running operation observed the signal** and chose to stop.
4. **The outcome became known.** Something confirmed that the work finished, failed, or never happened.

None of them implies the next. .NET cancellation is [cooperative](https://learn.microsoft.com/en-us/dotnet/standard/threading/cancellation-in-managed-threads): a token carries a request to stop, and each piece of code that receives it decides whether and how to respond. A signaled token is a message that was sent, not evidence that anything stopped.

Several different causes can start the sequence:

| Cause | What it signals | What it does not tell you |
| --- | --- | --- |
| The client disconnects | `HttpContext.RequestAborted`, once the server notices | That your code, or anything it called, has stopped |
| The [request timeout middleware](https://learn.microsoft.com/en-us/aspnet/core/performance/timeouts) reaches its limit | `HttpContext.RequestAborted`. It does not itself call `Abort()`, so the app can still respond if the client is connected | That the endpoint stopped. If it ignores the token, it runs to the end |
| A dependency exceeds the budget you gave it | A token source that you created | What the dependency did with the request |
| Your code cancels an operation explicitly | Whichever token source you chose | The same |
| The host begins to shut down | `IHostApplicationLifetime.ApplicationStopping`. In the tested configuration, a request in progress did not see `RequestAborted` at that point | That requests in progress have finished |

The second row surprises people. In `ATimeoutSignalsTheTokenButDoesNotStopCodeThatIgnoresIt`, the timeout fires, the endpoint carries on, and the client receives `200 OK` with a normal body. The middleware replaces `RequestAborted` with a linked token, which is signaled by either the original request token or its own timeout. In the [10.0.16 source](https://github.com/dotnet/aspnetcore/blob/v10.0.16/src/Http/Http/src/Timeouts/RequestTimeoutsMiddleware.cs), it writes its timeout response, `504` by default, only when all of these hold:

- an `OperationCanceledException` reaches it;
- at that moment, the linked token is signaled and the original request token is not; and
- the response has not started.

The middleware checks states, as the code later in this article does. It does not establish which operation or token caused the exception. It also does not trigger timeouts while a debugger is attached, so test them without one.

Any other path has a different result. Once the first part of a response is on its way, its status can no longer be replaced: in `AfterTheResponseHasStartedATimeoutCannotReplaceIt`, the client receives `200` and the first part of the body, and then the read fails.

A disconnected client is a different case again. There is nobody to send a status to, so no code you choose for it is a promise to that client.

## Work Owned by One Request

This lookup exists only to answer one request. If the request ends, nobody needs the result, so the request's token belongs on the work. Minimal APIs [bind a `CancellationToken` parameter](https://learn.microsoft.com/en-us/aspnet/core/fundamentals/use-http-context) to `RequestAborted`:

```csharp
app.MapGet("/stock/{tenant}/{sku}", async (
    string tenant, string sku, StockReader reader, CancellationToken requestToken) =>
{
    try
    {
        return Results.Ok(await reader.ReadAsync(new StockKey(tenant, sku), requestToken));
    }
    catch (WarehouseBudgetExceededException)
    {
        return Results.Problem(
            statusCode: StatusCodes.Status504GatewayTimeout,
            title: "The warehouse did not answer in time.");
    }
});
```

The tenant here is only a value from the route. It is not evidence that the caller may see that tenant's stock, and a real endpoint must check that first.

`StockReader` adds a second reason to stop. The API is willing to wait two seconds, say, for the warehouse, even when the client would wait longer:

```csharp
public async Task<StockLevel> ReadAsync(StockKey key, CancellationToken requestToken)
{
    // This method creates both sources, so it disposes both. It does not own requestToken's source.
    using var budget = new CancellationTokenSource(warehouseBudget, time);
    using var either = CancellationTokenSource.CreateLinkedTokenSource(requestToken, budget.Token);

    try
    {
        return await source.ReadAsync(key, either.Token);
    }
    catch (OperationCanceledException exception)
        when (budget.IsCancellationRequested && !requestToken.IsCancellationRequested)
    {
        throw new WarehouseBudgetExceededException(
            "The warehouse did not answer within its budget.", exception);
    }
}
```

Three details carry the design:

- **The linked token signals cancellation for either reason.** The warehouse client needs only one token and does not need to know why it was signaled. It still has to observe the token and respond.
- **The catch checks which source fired.** An `OperationCanceledException` alone does not say. If the budget ran out, the caller gets a `WarehouseBudgetExceededException`. It derives from `TimeoutException` but can be caught separately, so a plain `TimeoutException` raised inside the dependency is not mistaken for this budget. Code that catches `TimeoutException` still catches both. If the request ended, the cancellation passes through unchanged. If both were signaled, this code treats it as the request ending. That is a policy based on what the sources say when the exception is caught. It does not prove which source caused the exception, or which came first. If the dependency cancels for a reason of its own just as the budget runs out, this code reports the budget. The exception names the policy that classified the failure; it is not proof of what stopped the work.
- **You dispose the sources you created.** The request's token belongs to the server.

Add a separate budget when you can say what it protects, such as leaving time for a fallback or limiting how long a slow dependency holds your resources. `HttpClient` has a [`Timeout`](https://learn.microsoft.com/en-us/dotnet/api/system.net.http.httpclient.timeout) of its own, 100 seconds by default. Left in place, it would be a second deadline, and whichever came first would normally end the local call. `StockReader` and the shared lookup below already own their deadlines, so the sample's registration code turns the client's timeout off and rejects a budget that is zero, negative, infinite, or too long for a timer. Both classes make the same check when they are constructed. The deliberately broken endpoint bypasses both, so the sample gives it no deadline. Do not turn the timeout off for a client whose other callers have no deadline of their own. If you keep it, make it longer than your budgets.

The `504` in the endpoint is this application's decision, not a rule about cancellation. The sample sets no request timeout of its own. If you add one, make it longer than the warehouse budget by enough to clean up and send this answer.

With the token passed along, `RepairedEndpointCarriesTheCancellationToTheWarehouse` shows the disconnect reaching the warehouse endpoint.

### The other side still has to cooperate

Canceling an outgoing HTTP call ends your side of it. In the sample's HTTP/1.1 setup the connection closed, and the warehouse's own `RequestAborted` was signaled. What the warehouse does next is up to the warehouse. `AWarehouseThatIgnoresTheSignalFinishesAnyway` runs the same repaired endpoint against a warehouse that never checks its token. The signal arrives, and the work completes regardless.

Databases follow the same rule. EF Core [passes the token to the database provider](https://learn.microsoft.com/en-us/ef/core/miscellaneous/async), and whether the provider honors it is documented by that provider. Passing the token is correct. Assuming that the query stopped at that instant is not.

For a read, the cost is wasted capacity, which can still slow other callers down if abandoned reads pile up. **For a write, a timeout leaves the outcome unknown.** The remote system may have committed the change just before you stopped listening. Do not report it as failed, and do not simply send it again. [A Payment API Timeout Leaves the Outcome Unknown](payment-api-timeout-unknown-outcome.md) works through recording and resolving that state.

## Work Shared by Several Callers

Now suppose many requests ask for the same SKU at once, and you let them share one warehouse read. Caller A arrives first and starts it. Caller B joins. Then A disconnects.

If the read runs on A's token, A's departure cancels B's answer. The tempting correction, passing no token at all, brings back the opening bug: work that nobody can stop. The way out is to notice that there are two different things to cancel:

- **the wait**, which belongs to each caller; and
- **the read**, which belongs to none of them, and so needs an owner of its own.

[`Task.WaitAsync(token)`](https://learn.microsoft.com/en-us/dotnet/api/system.threading.tasks.task.waitasync) cancels a wait. It returns a task that completes when the original task completes or when the token is signaled. The original task is not touched:

```csharp
public async Task<StockLevel> GetAsync(StockKey key, CancellationToken waiterToken)
{
    // Turns away a caller already known to be gone. Cancellation can still arrive just after this.
    waiterToken.ThrowIfCancellationRequested();

    Task<StockLevel>? producer;
    lock (gate)
    {
        ObjectDisposedException.ThrowIf(disposal is not null, this);

        if (!inFlight.TryGetValue(key, out producer))
        {
            // No caller's token goes in here. The producer has its own.
            // Its budget starts now, so waiting for a thread counts against it.
            var budget = new CancellationTokenSource(producerBudget, time);
            producer = Task.Run(() => ProduceAsync(key, budget), CancellationToken.None);
            inFlight.Add(key, producer);

            // If every waiter leaves, nobody awaits this task. Reading Exception marks a fault as observed.
            _ = producer.ContinueWith(
                static task => _ = task.Exception,
                CancellationToken.None,
                TaskContinuationOptions.OnlyOnFaulted | TaskContinuationOptions.ExecuteSynchronously,
                TaskScheduler.Default);
        }
    }

    // Cancels this caller's wait, not the producer.
    return await producer.WaitAsync(waiterToken);
}
```

The `CancellationToken.None` here is narrow and deliberate. It says that no caller may prevent the producer from being scheduled. It does not mean the producer cannot be canceled, because `ProduceAsync` links two tokens of its own: the budget created with it, and a `stopping` token that is signaled when the lookup is disposed.

```csharp
using var either = CancellationTokenSource.CreateLinkedTokenSource(stopping.Token, budget.Token);
```

`CancelingOneWaiterLeavesTheOtherWaiterAndTheProducerAlone` holds the read open, cancels A, and checks that A's wait ended, that the producer's token was not signaled, and that B receives the result from a single read. When the first caller's token was linked into the producer as an experiment, that test failed.

The sample has no endpoint for this lookup; its tests call it directly.

The same trap is easy to miss in reverse. Using `WaitAsync` on work that only one request needs makes the request end promptly while the work carries on unseen. That is the opening bug with a better response time.

### What the shared read's owner must handle

- **A limit.** Every caller may leave, so the producer cannot rely on them to end it. `AnAbandonedProducerStillEndsAtItsOwnBudgetAndRecordsWhy` covers this. The budget starts when the producer is created, so time spent waiting for a thread counts. It is a deadline for requesting cancellation, not a promise that the read has finished by then. The producer still has to run, observe the token, and end. `ASourceThatIgnoresItsTokenOutlivesTheBudget` shows the entry staying in place until the source returns.
- **Failure.** If everyone has left, nobody awaits the task. The producer records its own failure, so there is a last-resort log entry: a warning when its own budget runs out and an error for anything unexpected, including a timeout raised inside the dependency or a failure that arrives during shutdown. As in `StockReader`, this sorting goes by state and can be wrong in a race: an unrelated cancellation that arrives after the budget has expired is recorded as the budget, and one that arrives after disposal has begun is taken for shutdown and not recorded. Two tests pin down both cases as known limits. Callers who are still waiting receive the exception too, so one failure may be logged twice. Logging an exception does not mark the faulted task as observed, which is what the small `ContinueWith` is for. Without it, an experiment with an abandoned, failing read raised `TaskScheduler.UnobservedTaskException`. It is a safeguard, not a substitute for something that owns the work and waits for it, which is the lookup's job here.
- **Cleanup.** The entry is removed in a `finally` block, so a failed read is not handed to the next caller.
- **Shutdown.** Disposing the lookup cancels the remaining reads and waits for them. If a read's budget has run out as well, the sample treats it as shutdown and logs nothing. In this sample, disposal is the only shutdown signal. The container disposes the singletons it created late in a normal shutdown, which can be well after `ApplicationStopping`, because the server first waits for requests in progress, for up to the host's [shutdown timeout](https://learn.microsoft.com/en-us/aspnet/core/fundamentals/host/generic-host), 30 seconds by default. The lookup's own disposal has no such limit: if a source ignores its token, disposal waits for it. You can connect the producer to `ApplicationStopping` to stop shared reads sooner, but that also cancels reads for requests the server is still trying to finish. A crash or a forced exit gives no opportunity to clean up.
- **Isolation.** The key includes the tenant. Anything that changes the answer, or who may see it, must be part of the key, and each caller must be authorized before it joins. This sample does not authorize anyone.
- **Nothing borrowed from the first request.** The producer can outlive the request that started it, so it must not use that request's `HttpContext`, scoped `DbContext`, or user. Pass plain values, as the key does here. `Task.Run` also carries over ambient `AsyncLocal` state, such as the current trace activity and logging scopes, so the shared read may appear in traces and logs under the first caller. The same applies to identity: [`IHttpContextAccessor`](https://learn.microsoft.com/en-us/aspnet/core/fundamentals/use-http-context) relies on `AsyncLocal` too, so a message handler that uses it to forward the caller's credentials could send the first caller's credentials for everyone, or fail once that request has ended. Give a shared read its own identity.

This is a teaching sample about who owns cancellation, not a production component. It shares reads that overlap in time and remembers nothing afterward. It keeps no results, so it has no cache expiry, and it does not coordinate between servers. Also, nothing limits how many different keys can be in progress at once, so a caller who can invent keys can start many reads. For real use, start with a maintained caching or request-coalescing library and ask it the same question: what happens to the other callers when the first one leaves?

If the work must survive a restart, sharing a task is the wrong tool. [Task.Run Does Not Make ASP.NET Core Work Durable](task-run-does-not-make-aspnet-core-work-durable.md) covers that boundary.

## Decide What the Deadline Covers

Suppose a rate limiter lets one request run at a time and queues the next. The endpoint has a request timeout of 200 milliseconds. Does the time in the queue count?

It depends on which middleware is on the outside:

```mermaid
flowchart LR
    subgraph outside["Queue outside the deadline"]
        direction LR
        B1["Wait in queue"] --> B2
        subgraph spanB["Timeout can expire anywhere in here"]
            B2["Endpoint runs"]
        end
    end
    subgraph inside["Queue inside the deadline"]
        direction LR
        subgraph spanA["Timeout can expire anywhere in here"]
            direction LR
            A1["Wait in queue"] --> A2["Endpoint runs"]
        end
    end
```

With the queue **inside** the deadline, the timeout middleware runs before the rate limiter, so waiting and running share one budget. The timeout can expire before the endpoint has started. With the queue **outside** it, the limiter runs first and the budget starts only when the request leaves the queue and reaches the timeout middleware. A request can then wait much longer than its "timeout" and still succeed.

Neither is the right order for every application. Putting the queue inside covers something close to what the client experiences on this server. Leaving it outside covers only what runs after the wait. In both cases, expiry requests cancellation; it does not force the endpoint to stop or to release what it holds. The two orders answer different questions, so choose one on purpose, name it accordingly, and measure queue time and execution time separately.

"Inside" and "outside" are relative to the timeout middleware, not to the client. Anything registered before it, and the time a request spends reaching the server, is outside the budget. Anything registered after it is inside.

The framework does set some constraints. In an app that calls `UseRouting` explicitly, `UseRequestTimeouts` [must come after it](https://learn.microsoft.com/en-us/aspnet/core/performance/timeouts), and so must [`UseRateLimiter`](https://learn.microsoft.com/en-us/aspnet/core/performance/rate-limit) when limits apply to specific endpoints. Neither page gives an order for the two relative to each other. [Middleware Ordering Changes Behavior](../../aspnetcore/middleware-ordering-changes-behavior.md) explains the wrapping in general.

### Framework code faces the same questions

Two reports opened against ASP.NET Core in December 2026 show how easily these events are confused. The status below is as of December 28, 2026, and is likely to change, so check the links.

- **Reported, and observed here.** [dotnet/aspnetcore#71289](https://github.com/dotnet/aspnetcore/issues/71289) reports that when a request times out in the rate limiter's queue, the limiter treats the timeout like a client disconnect and returns normally. The timeout response is never written, and a client that is still connected gets an empty `200`. The report adds that middleware earlier in the pipeline sees a success, so output caching may store the empty response and serve it to others. The report lists version 10.0.401. This article's test saw the empty `200` on runtime 10.0.16, with the queue inside the deadline, in `WhereTheDeadlineSitsDecidesWhetherQueueTimeCounts`; the caching effect was not tested. The issue is open, with a [proposed fix](https://github.com/dotnet/aspnetcore/pull/71346) that is not merged. If a fix ships, that assertion should start to fail, and it should then be updated.
- **Reported, not reproduced here.** [dotnet/aspnetcore#71312](https://github.com/dotnet/aspnetcore/issues/71312) reports that requests waiting for another request to fill the same output cache entry keep waiting after their own clients disconnect. The reporter names releases 10.0.15 and 11.0.1. A [change that lets each waiter cancel its own wait](https://github.com/dotnet/aspnetcore/pull/70788) has been merged to the main branch, but merged is not the same as released. The dispatcher source tagged [v10.0.15](https://github.com/dotnet/aspnetcore/blob/v10.0.15/src/Middleware/OutputCaching/src/DispatcherExtensions.cs), [v10.0.16](https://github.com/dotnet/aspnetcore/blob/v10.0.16/src/Middleware/OutputCaching/src/DispatcherExtensions.cs), and [v11.0.1](https://github.com/dotnet/aspnetcore/blob/v11.0.1/src/Middleware/OutputCaching/src/DispatcherExtensions.cs) still awaits the shared task without a token. The issue is open, with [another proposal](https://github.com/dotnet/aspnetcore/pull/71316) that is not merged. That one concerns a related gap on the main branch: the shared cache lookup runs on the first caller's token, so that caller's departure can cancel the lookup for everyone. The reporter also points to [#70065](https://github.com/dotnet/aspnetcore/issues/70065) for the inverse case, in which the leading request disconnects and the requests waiting on it fail.

The first is about two causes sharing one token. The second is about a wait and the work behind it. Neither changes the design advice here, and neither is a reason to assume that your version behaves the same way. If you depend on the response for a queued timeout, test it on the version you deploy.

## What to Record

When someone asks what happened to a request, "a cancellation exception was thrown" is a weak answer. An `OperationCanceledException` tells you that something was canceled, not why.

- **Record the cause where it is known.** `StockReader` knows that its budget expired because it owns that source. For the request timeout, `IHttpRequestTimeoutFeature.RequestTimeoutToken` separates a timeout from a disconnect, which two of the tests check. Read it while the request is still inside the timeout middleware. The sample's log entries separate an exhausted budget from other failures, but record no durations; a real service should add them.
- **Allow for more than one cause.** A client can leave just as a budget expires. Record what was signaled when you looked, and avoid claiming which came first. Completion can race with cancellation as well: `WhenCompletionRacesCancellationEitherMayWinButTheProducerCompletes` accepts either result for the caller, and requires only that the producer finishes and the other caller gets its value.
- **Separate expected cancellation from failure.** A client leaving is routine and does not need an error-level entry. An exhausted budget is worth counting. An unexpected exception should keep its own type. Do not swallow every cancellation exception to quiet the log. [Centralized Error Handling and Problem Details](../../aspnetcore/centralized-error-handling-and-problem-details.md) shows where such failures become responses.
- **Measure queueing and execution separately,** so that a slow queue is not blamed on the dependency.
- **Release resources in `finally` or through disposal.** Cancellation leaves through the same exits as any other exception.
- **Keep request contents out of these logs.** The route template, cause, and durations usually answer the question.

## Choose by Ownership

| Kind of work | Who owns it | What should end a caller's wait | What should stop the work | What shows the outcome |
| --- | --- | --- | --- | --- |
| A read for one request | The request | The request's token | The same token, plus a dependency budget where justified | The call returned or threw. This does not show when the remote side stopped |
| A read shared by several requests | A component that outlives any one of them | Each caller's own token, through `WaitAsync` | The producer's budget, and disposal at shutdown | The producer's own result or recorded failure |
| Work already accepted for later | A durable store and its worker | The request's token, for the wait only | An explicit cancellation request that the worker checks | The stored state of the job |
| A write to another system | You own the attempt; the remote system owns the effect | The request's token or a budget | Often nothing reliable, once it has been sent | A confirmed answer, or a later lookup by a stable identifier |

## What the Tests Prove

The tests that use real loopback HTTP/1.1 connections to Kestrel, on .NET 10.0.16, show that:

- a disconnect reached the downstream service only when the token was passed on;
- a downstream service that ignores the signal finishes anyway; and
- request timeouts, response start, and queue placement behaved as described above.

The tests that call the shared lookup directly, with a controlled source and a fake clock, show that:

- canceling one waiter did not cancel the producer or the other waiter; and
- a producer that honors its token ended after its own budget expired.

Client, API, and warehouse all run in one test process, so nothing here crosses a machine boundary.

They do not show how HTTP/2, IIS, or another version behaves. Proxies and load balancers can delay a disconnect or hide it from your server. The tests also do not show when a database provider stops a query, that a remote write was rolled back, or that anything runs exactly once across servers.

## The Short Answer

Not necessarily. A timeout, or a disconnect that the server detects, sends a signal. The work stops only if the signal reaches it and the code there responds.

Pass the request's token to work that only that request needs. Give shared work its own budget and shutdown, and let callers cancel only their waits. Decide whether queue time counts against the deadline. After a write, treat a timeout as an unknown outcome until something confirms it.

---

## Appendix: Complete Code

The sample has a class library and a test project. Every file below was compiled and run as shown. The code was written for this article and is offered under the MIT License, as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md).

### Environment used for verification

- .NET SDK 10.0.405 with runtime 10.0.16, target framework `net10.0`, on Linux x64 (Ubuntu 24.04), in the default Debug configuration.
- xUnit v3 4.0.4, `Microsoft.NET.Test.Sdk` 18.13.0, `xunit.runner.visualstudio` 4.0.2, and `Microsoft.Extensions.TimeProvider.Testing` 10.11.1. These packages remain under their own licenses.
- Warnings treated as errors, with the `latest-recommended` .NET analyzers.

This records what was tested; it does not enforce it. The sample's `global.json` accepts any later .NET 10 SDK, so your build may use a different one. From the folder that contains `global.json`:

```bash
dotnet test --project Tests/Stock.Tests.csproj
```

It reported 51 passing cases, from 38 test methods, five of them theories. The result was the same on three consecutive runs. Run it without a debugger, because the timeout middleware does not trigger while one is attached.

Most tests wait on gates that the test controls, or on a fake clock. The request timeout middleware uses real time, so those tests use a real 200 millisecond budget, and one confirms that its request is in the limiter's queue, then waits three times that long to show that queue time was not counted. A 20-second watchdog bounds each guarded wait. It does not bound cleanup, so tests whose work ignores cancellation release that work in a `finally` block.

As a check on the tests themselves, three temporary changes, which are not part of the printed code, were each caught by at least two of them: leaving the request's token out of `StockReader`, linking the first caller's token into the shared producer, and awaiting the shared task without `WaitAsync`.

### Project files

```text
global.json
App/Stock.csproj
App/Warehouse.cs
App/Budgets.cs
App/StockReader.cs
App/SharedStockLookup.cs
App/StockEndpoints.cs
App/StockServices.cs
Tests/Stock.Tests.csproj
Tests/Usings.cs
Tests/Support.cs
Tests/DisconnectTests.cs
Tests/StockReaderTests.cs
Tests/SharedStockLookupTests.cs
Tests/RequestTimeoutTests.cs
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

`App/Stock.csproj`:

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
    <FrameworkReference Include="Microsoft.AspNetCore.App" />
  </ItemGroup>

</Project>
```

`App/Warehouse.cs`:

```csharp
using System.Net.Http.Json;

namespace Stock;

// The tenant is part of the key, so one tenant's answer can never be shared with another.
public readonly record struct StockKey(string TenantId, string Sku);

public sealed record StockLevel(string Sku, int Available);

// Thrown only when a budget owned by this application runs out. A timeout raised inside the
// dependency keeps its own type, so the two are not confused.
public sealed class WarehouseBudgetExceededException(string message, Exception innerException)
    : TimeoutException(message, innerException);

public interface IStockSource
{
    // The token is optional so that the broken endpoint compiles. Make it required in your own interfaces.
    Task<StockLevel> ReadAsync(StockKey key, CancellationToken cancellationToken = default);
}

public sealed class WarehouseClient(IHttpClientFactory clients) : IStockSource
{
    public const string ClientName = "warehouse";

    public async Task<StockLevel> ReadAsync(
        StockKey key, CancellationToken cancellationToken = default)
    {
        string path = $"stock/{Segment(key.TenantId, nameof(key.TenantId))}/{Segment(key.Sku, nameof(key.Sku))}";
        HttpClient http = clients.CreateClient(ClientName);

        return await http.GetFromJsonAsync<StockLevel>(path, cancellationToken)
            ?? throw new InvalidOperationException("The warehouse returned an empty body.");
    }

    // Escaping leaves "." and ".." unchanged, and URI resolution would then rewrite the path.
    private static string Segment(string value, string name) =>
        value is "" or "." or ".."
            ? throw new ArgumentException($"{name} cannot be empty, \".\", or \"..\".", name)
            : Uri.EscapeDataString(value);
}
```

`App/Budgets.cs`:

```csharp
using System.Runtime.CompilerServices;

namespace Stock;

internal static class Budgets
{
    public static TimeSpan Require(
        TimeSpan budget, [CallerArgumentExpression(nameof(budget))] string? name = null)
    {
        // Timeout.InfiniteTimeSpan is negative, so this rejects it too.
        ArgumentOutOfRangeException.ThrowIfLessThanOrEqual(budget, TimeSpan.Zero, name);

        try
        {
            // Uses the system timer on purpose. A fake clock would not enforce the real upper limit.
            new CancellationTokenSource(budget).Dispose();
        }
        catch (ArgumentOutOfRangeException)
        {
            throw new ArgumentOutOfRangeException(name, budget, "The budget is longer than a timer supports.");
        }

        return budget;
    }
}
```

`App/StockReader.cs`:

```csharp
namespace Stock;

public sealed class StockReader(IStockSource source, TimeProvider time, TimeSpan warehouseBudget)
{
    private readonly TimeSpan warehouseBudget = Budgets.Require(warehouseBudget);

    public async Task<StockLevel> ReadAsync(StockKey key, CancellationToken requestToken)
    {
        // This method creates both sources, so it disposes both. It does not own requestToken's source.
        using var budget = new CancellationTokenSource(warehouseBudget, time);
        using var either = CancellationTokenSource.CreateLinkedTokenSource(requestToken, budget.Token);

        try
        {
            return await source.ReadAsync(key, either.Token);
        }
        catch (OperationCanceledException exception)
            when (budget.IsCancellationRequested && !requestToken.IsCancellationRequested)
        {
            throw new WarehouseBudgetExceededException(
                "The warehouse did not answer within its budget.", exception);
        }
    }
}
```

`App/SharedStockLookup.cs`:

```csharp
using Microsoft.Extensions.Logging;

namespace Stock;

// Teaching sample: callers asking for the same key at the same time share one read.
// Nothing is cached after the read ends.
public sealed partial class SharedStockLookup(
    IStockSource source, TimeProvider time, TimeSpan producerBudget, ILogger<SharedStockLookup> logger)
    : IAsyncDisposable
{
    private readonly TimeSpan producerBudget = Budgets.Require(producerBudget);
    private readonly Lock gate = new();
    private readonly Dictionary<StockKey, Task<StockLevel>> inFlight = [];
    private readonly CancellationTokenSource stopping = new();
    private Task? disposal;

    public int InFlightCount
    {
        get
        {
            lock (gate)
            {
                return inFlight.Count;
            }
        }
    }

    public async Task<StockLevel> GetAsync(StockKey key, CancellationToken waiterToken)
    {
        // Turns away a caller already known to be gone. Cancellation can still arrive just after this.
        waiterToken.ThrowIfCancellationRequested();

        Task<StockLevel>? producer;
        lock (gate)
        {
            ObjectDisposedException.ThrowIf(disposal is not null, this);

            if (!inFlight.TryGetValue(key, out producer))
            {
                // No caller's token goes in here. The producer has its own.
                // Its budget starts now, so waiting for a thread counts against it.
                var budget = new CancellationTokenSource(producerBudget, time);
                producer = Task.Run(() => ProduceAsync(key, budget), CancellationToken.None);
                inFlight.Add(key, producer);

                // If every waiter leaves, nobody awaits this task. Reading Exception marks a fault as observed.
                _ = producer.ContinueWith(
                    static task => _ = task.Exception,
                    CancellationToken.None,
                    TaskContinuationOptions.OnlyOnFaulted | TaskContinuationOptions.ExecuteSynchronously,
                    TaskScheduler.Default);
            }
        }

        // Cancels this caller's wait, not the producer.
        return await producer.WaitAsync(waiterToken);
    }

    private async Task<StockLevel> ProduceAsync(StockKey key, CancellationTokenSource budget)
    {
        try
        {
            using var either = CancellationTokenSource.CreateLinkedTokenSource(stopping.Token, budget.Token);

            try
            {
                either.Token.ThrowIfCancellationRequested();
                return await source.ReadAsync(key, either.Token);
            }
            catch (OperationCanceledException exception)
                when (budget.IsCancellationRequested && !stopping.IsCancellationRequested)
            {
                throw new WarehouseBudgetExceededException("The shared read exceeded its budget.", exception);
            }
        }
        catch (OperationCanceledException) when (stopping.IsCancellationRequested)
        {
            // Expected: the lookup is being disposed. This wins if the budget has run out as well.
            throw;
        }
        catch (WarehouseBudgetExceededException exception)
        {
            LogBudgetExceeded(exception);
            throw;
        }
        catch (Exception exception)
        {
            // Recorded here because every waiter may already have left.
            LogProducerFailed(exception);
            throw;
        }
        finally
        {
            budget.Dispose();
            lock (gate)
            {
                inFlight.Remove(key);
            }
        }
    }

    public ValueTask DisposeAsync()
    {
        lock (gate)
        {
            // Every caller of DisposeAsync waits for the same shutdown.
            // CancelAsync runs registered callbacks asynchronously, not inside this call,
            // so a callback that needs the lock waits until disposal has been assigned.
            disposal ??= StopAsync([.. inFlight.Values]);
            return new ValueTask(disposal);
        }
    }

    private async Task StopAsync(Task[] remaining)
    {
        try
        {
            await stopping.CancelAsync();
        }
        finally
        {
            // Each producer records its own failure. Here we only wait for them to end.
            await Task.WhenAll(remaining).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
            stopping.Dispose();
        }
    }

    [LoggerMessage(EventId = 1, Level = LogLevel.Warning, Message = "A shared stock read exceeded its budget.")]
    private partial void LogBudgetExceeded(Exception exception);

    [LoggerMessage(EventId = 2, Level = LogLevel.Error, Message = "A shared stock read failed.")]
    private partial void LogProducerFailed(Exception exception);
}
```

`App/StockEndpoints.cs`:

```csharp
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace Stock;

public static class StockEndpoints
{
    public static void MapStock(this IEndpointRouteBuilder app)
    {
        // Repaired: the request owns the read, and the read has its own separate budget.
        app.MapGet("/stock/{tenant}/{sku}", async (
            string tenant, string sku, StockReader reader, CancellationToken requestToken) =>
        {
            try
            {
                return Results.Ok(await reader.ReadAsync(new StockKey(tenant, sku), requestToken));
            }
            catch (WarehouseBudgetExceededException)
            {
                return Results.Problem(
                    statusCode: StatusCodes.Status504GatewayTimeout,
                    title: "The warehouse did not answer in time.");
            }
        });
    }

    // For the tests only. Do not map this in an application.
    public static void MapBrokenStock(this IEndpointRouteBuilder app)
    {
        // Broken: nothing connects this read to the request that asked for it.
        app.MapGet("/broken/{tenant}/{sku}", async (string tenant, string sku, IStockSource warehouse) =>
            Results.Ok(await warehouse.ReadAsync(new StockKey(tenant, sku))));
    }
}
```

`App/StockServices.cs`:

```csharp
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Logging;

namespace Stock;

public static class StockServices
{
    public static IServiceCollection AddStock(
        this IServiceCollection services, Uri warehouseAddress, TimeSpan readBudget, TimeSpan sharedBudget)
    {
        // Checked here as well, so that a mistake fails at startup instead of on the first request.
        RequireUsableAddress(warehouseAddress);
        Budgets.Require(readBudget);
        Budgets.Require(sharedBudget);

        services.AddHttpClient(WarehouseClient.ClientName, http =>
        {
            http.BaseAddress = warehouseAddress;

            // StockReader and SharedStockLookup own the deadlines, so this client does not add another.
            // Do not copy this for a caller that has no deadline of its own.
            http.Timeout = Timeout.InfiniteTimeSpan;
        });
        services.TryAddSingleton(TimeProvider.System);
        services.AddSingleton<IStockSource, WarehouseClient>();
        services.AddSingleton(provider => new StockReader(
            provider.GetRequiredService<IStockSource>(),
            provider.GetRequiredService<TimeProvider>(),
            readBudget));

        // Must be a singleton. A scoped or transient lookup would share nothing between requests,
        // and a scoped one would be disposed with the request that created it.
        services.AddSingleton(provider => new SharedStockLookup(
            provider.GetRequiredService<IStockSource>(),
            provider.GetRequiredService<TimeProvider>(),
            sharedBudget,
            provider.GetRequiredService<ILogger<SharedStockLookup>>()));
        return services;
    }

    // Resolving "stock/..." against a base address drops its query, its fragment,
    // and anything after the last slash of its path. Credentials do not belong in an address.
    private static void RequireUsableAddress(Uri warehouseAddress)
    {
        ArgumentNullException.ThrowIfNull(warehouseAddress);

        if (!warehouseAddress.IsAbsoluteUri
            || (warehouseAddress.Scheme != Uri.UriSchemeHttp && warehouseAddress.Scheme != Uri.UriSchemeHttps)
            || !warehouseAddress.AbsolutePath.EndsWith('/')
            || warehouseAddress.Query.Length > 0
            || warehouseAddress.Fragment.Length > 0
            || warehouseAddress.UserInfo.Length > 0)
        {
            throw new ArgumentException(
                "Use an absolute HTTP or HTTPS address that ends with a slash "
                + "and has no query, fragment, or user information.",
                nameof(warehouseAddress));
        }
    }
}
```

An application registers the pieces with `AddStock`, choosing both budgets, and maps the repaired endpoint with `MapStock`. `MapBrokenStock` exists only for the tests. **Neither endpoint authorizes the caller:** both trust the tenant in the route. Add authorization before using this pattern with real data. `AddStock` also rejects a warehouse address that is not HTTP or HTTPS, that would lose part of itself when the relative path is added, or that contains credentials. `WarehouseClient` rejects a tenant or SKU that is empty, `.`, or `..`, because escaping does not stop those from changing the path. In a separate check, Kestrel resolved such segments before routing and answered `404`, so they did not reach the endpoint; the client's check protects callers whose keys come from somewhere else. The durations here are examples:

```csharp
builder.Services.AddStock(
    new Uri("https://warehouse.example/"),
    readBudget: TimeSpan.FromSeconds(2),
    sharedBudget: TimeSpan.FromSeconds(10));
```

### Tests

`Tests/Stock.Tests.csproj`:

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
    <FrameworkReference Include="Microsoft.AspNetCore.App" />
    <PackageReference Include="Microsoft.Extensions.TimeProvider.Testing" Version="10.11.1" />
    <PackageReference Include="Microsoft.NET.Test.Sdk" Version="18.13.0" />
    <PackageReference Include="xunit.runner.visualstudio" Version="4.0.2" />
    <PackageReference Include="xunit.v3" Version="4.0.4" />
  </ItemGroup>

  <ItemGroup>
    <ProjectReference Include="../App/Stock.csproj" />
  </ItemGroup>

</Project>
```

`Tests/Usings.cs`:

```csharp
global using Xunit;
```

`Tests/Support.cs`:

```csharp
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Hosting.Server;
using Microsoft.AspNetCore.Hosting.Server.Features;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;

namespace Stock.Tests;

internal static class Support
{
    // Bounds each guarded wait, not cleanup. No assertion depends on this duration.
    public static readonly TimeSpan Watchdog = TimeSpan.FromSeconds(20);

    public static CancellationToken Ct => TestContext.Current.CancellationToken;

    public static TaskCompletionSource NewGate() =>
        new(TaskCreationOptions.RunContinuationsAsynchronously);

    public static Task Guarded(this Task task) => task.WaitAsync(Watchdog, Ct);

    public static Task<T> Guarded<T>(this Task<T> task) => task.WaitAsync(Watchdog, Ct);

    public static async Task UntilCanceled(CancellationToken token)
    {
        TaskCompletionSource canceled = NewGate();
        await using CancellationTokenRegistration registration =
            token.Register(() => canceled.TrySetResult());
        await canceled.Task;
    }

    // For state that has no completion signal of its own.
    public static async Task Until(Func<bool> condition)
    {
        using var watchdog = CancellationTokenSource.CreateLinkedTokenSource(Ct);
        watchdog.CancelAfter(Watchdog);
        while (!condition())
        {
            await Task.Delay(TimeSpan.FromMilliseconds(5), watchdog.Token);
        }
    }

    // A real Kestrel server on a free loopback port.
    public static WebApplicationBuilder KestrelBuilder()
    {
        WebApplicationBuilder builder = WebApplication.CreateEmptyBuilder(new WebApplicationOptions());
        builder.WebHost.UseKestrel().UseUrls("http://127.0.0.1:0");
        builder.Services.AddRouting();
        return builder;
    }

    public static async Task<Uri> StartOnKestrelAsync(this WebApplication app)
    {
        await app.StartAsync(Ct);
        IServer server = app.Services.GetRequiredService<IServer>();
        return new Uri(server.Features.Get<IServerAddressesFeature>()!.Addresses.Single());
    }
}

// Each read waits until the test releases it, and records the token it was given.
internal sealed class GatedSource(bool honorsToken = true) : IStockSource
{
    private readonly TaskCompletionSource<int> release =
        new(TaskCreationOptions.RunContinuationsAsynchronously);
    private readonly TaskCompletionSource started = Support.NewGate();
    private int calls;

    public int Calls => Volatile.Read(ref calls);

    public Task Started => started.Task;

    public CancellationToken SeenToken { get; private set; }

    public void Release(int available) => release.TrySetResult(available);

    public void Fail(Exception exception) => release.TrySetException(exception);

    public async Task<StockLevel> ReadAsync(StockKey key, CancellationToken cancellationToken = default)
    {
        Interlocked.Increment(ref calls);
        SeenToken = cancellationToken;
        started.TrySetResult();
        int available = honorsToken
            ? await release.Task.WaitAsync(cancellationToken)
            : await release.Task;
        return new StockLevel(key.Sku, available);
    }
}

// Completes with the first entry at Warning or above.
internal sealed class RecordingLogger<T> : ILogger<T>
{
    private readonly TaskCompletionSource<(LogLevel Level, Exception? Exception)> firstProblem =
        new(TaskCreationOptions.RunContinuationsAsynchronously);

    public Task<(LogLevel Level, Exception? Exception)> FirstProblem => firstProblem.Task;

    public IDisposable? BeginScope<TState>(TState state) where TState : notnull => null;

    public bool IsEnabled(LogLevel logLevel) => true;

    public void Log<TState>(LogLevel logLevel, EventId eventId, TState state, Exception? exception,
        Func<TState, Exception?, string> formatter)
    {
        if (logLevel >= LogLevel.Warning)
        {
            firstProblem.TrySetResult((logLevel, exception));
        }
    }
}
```

`Tests/DisconnectTests.cs`:

```csharp
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using static Stock.Tests.Support;

namespace Stock.Tests;

// Client -> stock API -> warehouse, all over real loopback connections to Kestrel.
public sealed class DisconnectTests
{
    [Fact]
    public async Task BrokenEndpointLeavesTheWarehouseWorkingAfterTheClientLeaves()
    {
        await using var system = await StockSystem.StartAsync();

        await system.AbandonAsync("/broken/north/A-1");

        // The API knows the client has gone, but the warehouse was never told.
        await system.ApiSawAbort.Guarded();
        Assert.False(system.WarehouseSawAbort.IsCompleted);

        system.ReleaseWarehouse();
        await system.WarehouseFinished.Guarded();
        Assert.False(system.WarehouseSawAbort.IsCompleted);
    }

    [Fact]
    public async Task RepairedEndpointCarriesTheCancellationToTheWarehouse()
    {
        await using var system = await StockSystem.StartAsync();

        await system.AbandonAsync("/stock/north/A-1");

        await system.ApiSawAbort.Guarded();
        await system.WarehouseSawAbort.Guarded();
        Assert.False(system.WarehouseFinished.IsCompleted);
    }

    [Fact]
    public async Task AWarehouseThatIgnoresTheSignalFinishesAnyway()
    {
        await using var system = await StockSystem.StartAsync(warehouseHonorsAbort: false);

        await system.AbandonAsync("/stock/north/A-1");

        // The signal reached the warehouse, and the work completed all the same.
        await system.WarehouseSawAbort.Guarded();
        Assert.False(system.WarehouseFinished.IsCompleted);
        system.ReleaseWarehouse();
        await system.WarehouseFinished.Guarded();
    }

    private sealed class StockSystem : IAsyncDisposable
    {
        private readonly TaskCompletionSource warehouseStarted = NewGate();
        private readonly TaskCompletionSource warehouseRelease = NewGate();
        private readonly TaskCompletionSource warehouseSawAbort = NewGate();
        private readonly TaskCompletionSource warehouseFinished = NewGate();
        private readonly TaskCompletionSource apiSawAbort = NewGate();
        private readonly HttpClient client = new();
        private WebApplication? warehouse;
        private WebApplication? api;

        public Task ApiSawAbort => apiSawAbort.Task;

        public Task WarehouseSawAbort => warehouseSawAbort.Task;

        public Task WarehouseFinished => warehouseFinished.Task;

        public void ReleaseWarehouse() => warehouseRelease.TrySetResult();

        public static async Task<StockSystem> StartAsync(bool warehouseHonorsAbort = true)
        {
            var system = new StockSystem();
            try
            {
                await system.StartServersAsync(warehouseHonorsAbort);
                return system;
            }
            catch
            {
                await system.DisposeAsync();
                throw;
            }
        }

        private async Task StartServersAsync(bool warehouseHonorsAbort)
        {
            warehouse = KestrelBuilder().Build();
            warehouse.MapGet("/stock/{tenant}/{sku}", async (string sku, HttpContext context) =>
            {
                // Not disposed: disposal as the endpoint unwinds could remove the callback before it runs.
                context.RequestAborted.Register(() => warehouseSawAbort.TrySetResult());
                warehouseStarted.TrySetResult();
                await warehouseRelease.Task.WaitAsync(
                    warehouseHonorsAbort ? context.RequestAborted : CancellationToken.None);
                warehouseFinished.TrySetResult();
                return Results.Ok(new StockLevel(sku, 7));
            });
            Uri warehouseAddress = await warehouse.StartOnKestrelAsync();

            WebApplicationBuilder builder = KestrelBuilder();
            builder.Services.AddStock(warehouseAddress, TimeSpan.FromMinutes(1), TimeSpan.FromMinutes(1));
            api = builder.Build();
            api.Use(async (context, next) =>
            {
                context.RequestAborted.Register(() => apiSawAbort.TrySetResult());
                await next(context);
            });
            api.MapStock();
            api.MapBrokenStock();
            client.BaseAddress = await api.StartOnKestrelAsync();
        }

        // Sends a request, waits until the warehouse is working on it, then gives up.
        public async Task AbandonAsync(string path)
        {
            using var giveUp = new CancellationTokenSource();
            Task<HttpResponseMessage> response = client.GetAsync(new Uri(path, UriKind.Relative), giveUp.Token);
            await warehouseStarted.Task.Guarded();
            await giveUp.CancelAsync();
            await Assert.ThrowsAnyAsync<OperationCanceledException>(() => response.Guarded());
        }

        public async ValueTask DisposeAsync()
        {
            ReleaseWarehouse();
            client.Dispose();
            if (api is not null)
            {
                await api.DisposeAsync();
            }

            if (warehouse is not null)
            {
                await warehouse.DisposeAsync();
            }
        }
    }
}
```

`Tests/StockReaderTests.cs`:

```csharp
using System.Net;
using Microsoft.AspNetCore.Builder;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Time.Testing;
using static Stock.Tests.Support;

namespace Stock.Tests;

public sealed class StockReaderTests
{
    private static readonly StockKey Key = new("north", "A-1");
    private static readonly TimeSpan Budget = TimeSpan.FromSeconds(2);

    [Fact]
    public async Task AnExhaustedBudgetCancelsTheReadAndIsReportedAsABudgetExceeded()
    {
        var time = new FakeTimeProvider();
        var source = new GatedSource();
        Task<StockLevel> read = new StockReader(source, time, Budget).ReadAsync(Key, Ct);

        time.Advance(Budget);

        await Assert.ThrowsAsync<WarehouseBudgetExceededException>(() => read.Guarded());
        Assert.True(source.SeenToken.IsCancellationRequested);
    }

    [Fact]
    public async Task ACanceledCallerIsReportedAsCancellationNotAsABudgetExceeded()
    {
        using var caller = new CancellationTokenSource();
        var source = new GatedSource();
        Task<StockLevel> read =
            new StockReader(source, new FakeTimeProvider(), Budget).ReadAsync(Key, caller.Token);

        await caller.CancelAsync();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => read.Guarded());
        Assert.True(source.SeenToken.IsCancellationRequested);
    }

    [Fact]
    public async Task WhenBothSourcesAreSignaledThisCodeReportsCancellation()
    {
        using var caller = new CancellationTokenSource();
        var time = new FakeTimeProvider();
        var source = new GatedSource(honorsToken: false);
        Task<StockLevel> read = new StockReader(source, time, Budget).ReadAsync(Key, caller.Token);

        time.Advance(Budget);
        await caller.CancelAsync();
        source.Fail(new OperationCanceledException());

        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => read.Guarded());
    }

    [Fact]
    public async Task ACancellationFromSomewhereElseIsNotReportedAsABudgetExceeded()
    {
        var source = new GatedSource();
        Task<StockLevel> read = new StockReader(source, new FakeTimeProvider(), Budget).ReadAsync(Key, Ct);

        source.Fail(new OperationCanceledException("canceled inside the dependency"));

        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => read.Guarded());
    }

    [Fact]
    public async Task ATimeoutInsideTheDependencyIsNotReportedAsThisBudget()
    {
        var source = new GatedSource();
        Task<StockLevel> read = new StockReader(source, new FakeTimeProvider(), Budget).ReadAsync(Key, Ct);

        source.Fail(new TimeoutException("raised inside the dependency"));

        // ThrowsAsync requires this exact type, not a derived one.
        await Assert.ThrowsAsync<TimeoutException>(() => read.Guarded());
    }

    [Fact]
    public async Task WhenCompletionRacesTheBudgetEitherMayWin()
    {
        for (int i = 0; i < 200; i++)
        {
            var time = new FakeTimeProvider();
            var source = new GatedSource();
            Task<StockLevel> read = new StockReader(source, time, Budget).ReadAsync(Key, Ct);

            await Task.WhenAll(
                Task.Run(() => source.Release(7), Ct),
                Task.Run(() => time.Advance(Budget), Ct)).Guarded();

            try
            {
                Assert.Equal(7, (await read.Guarded()).Available);
            }
            catch (WarehouseBudgetExceededException)
            {
                // Equally valid. The test does not say which outcome should win.
            }
        }
    }

    [Fact]
    public async Task AnUnexpectedFailureKeepsItsOwnType()
    {
        var source = new GatedSource();
        Task<StockLevel> read = new StockReader(source, new FakeTimeProvider(), Budget).ReadAsync(Key, Ct);

        source.Fail(new HttpRequestException("connection refused"));

        await Assert.ThrowsAsync<HttpRequestException>(() => read.Guarded());
    }

    [Fact]
    public async Task TheEndpointAnswers504BecauseThisApplicationChoseTo()
    {
        var time = new FakeTimeProvider();
        var source = new GatedSource();
        WebApplicationBuilder builder = KestrelBuilder();
        builder.Services.AddSingleton<IStockSource>(source);
        builder.Services.AddSingleton(new StockReader(source, time, Budget));
        await using WebApplication app = builder.Build();
        app.MapStock();
        using var client = new HttpClient { BaseAddress = await app.StartOnKestrelAsync() };

        Task<HttpResponseMessage> pending = client.GetAsync(new Uri("/stock/north/A-1", UriKind.Relative), Ct);
        await source.Started.Guarded();
        time.Advance(Budget);

        using HttpResponseMessage response = await pending.Guarded();
        Assert.Equal(HttpStatusCode.GatewayTimeout, response.StatusCode);
    }
}
```

`Tests/SharedStockLookupTests.cs`:

```csharp
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Time.Testing;
using static Stock.Tests.Support;

namespace Stock.Tests;

public sealed class SharedStockLookupTests
{
    private static readonly StockKey Key = new("north", "A-1");
    private static readonly TimeSpan Budget = TimeSpan.FromSeconds(10);

    private readonly FakeTimeProvider time = new();
    private readonly RecordingLogger<SharedStockLookup> logger = new();

    private SharedStockLookup Lookup(IStockSource source) => new(source, time, Budget, logger);

    [Fact]
    public async Task CancelingOneWaiterLeavesTheOtherWaiterAndTheProducerAlone()
    {
        var source = new GatedSource();
        await using SharedStockLookup lookup = Lookup(source);
        using var callerA = new CancellationTokenSource();

        Task<StockLevel> a = lookup.GetAsync(Key, callerA.Token);
        Task<StockLevel> b = lookup.GetAsync(Key, Ct);
        await source.Started.Guarded();

        await callerA.CancelAsync();
        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => a.Guarded());

        Assert.False(source.SeenToken.IsCancellationRequested);
        Assert.False(b.IsCompleted);

        source.Release(7);
        Assert.Equal(new StockLevel("A-1", 7), await b.Guarded());
        Assert.Equal(1, source.Calls);
        Assert.Equal(0, lookup.InFlightCount);
    }

    [Fact]
    public async Task ACallerCanceledBeforeEntryStartsNothing()
    {
        var source = new GatedSource();
        await using SharedStockLookup lookup = Lookup(source);

        await Assert.ThrowsAnyAsync<OperationCanceledException>(
            () => lookup.GetAsync(Key, new CancellationToken(canceled: true)));

        Assert.Equal(0, source.Calls);
        Assert.Equal(0, lookup.InFlightCount);
    }

    [Fact]
    public async Task WhenCompletionRacesCancellationEitherMayWinButTheProducerCompletes()
    {
        for (int i = 0; i < 200; i++)
        {
            var source = new GatedSource();
            await using SharedStockLookup lookup = Lookup(source);
            using var racer = new CancellationTokenSource();
            Task<StockLevel> racing = lookup.GetAsync(Key, racer.Token);
            Task<StockLevel> patient = lookup.GetAsync(Key, Ct);
            await source.Started.Guarded();

            await Task.WhenAll(
                Task.Run(() => source.Release(7), Ct),
                Task.Run(racer.Cancel, Ct)).Guarded();

            try
            {
                Assert.Equal(7, (await racing.Guarded()).Available);
            }
            catch (OperationCanceledException) when (racer.IsCancellationRequested)
            {
                // Equally valid. The test does not say which outcome should win.
            }

            Assert.Equal(7, (await patient.Guarded()).Available);
        }
    }

    [Fact]
    public async Task AnAbandonedProducerStillEndsAtItsOwnBudgetAndRecordsWhy()
    {
        var source = new GatedSource();
        await using SharedStockLookup lookup = Lookup(source);
        using var caller = new CancellationTokenSource();
        Task<StockLevel> onlyWaiter = lookup.GetAsync(Key, caller.Token);
        await source.Started.Guarded();
        await caller.CancelAsync();
        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => onlyWaiter.Guarded());
        Assert.Equal(1, lookup.InFlightCount);

        time.Advance(Budget);

        (LogLevel level, Exception? exception) = await logger.FirstProblem.Guarded();
        Assert.Equal(LogLevel.Warning, level);
        Assert.IsType<WarehouseBudgetExceededException>(exception);
        Assert.True(source.SeenToken.IsCancellationRequested);
        await Until(() => lookup.InFlightCount == 0);
    }

    [Fact]
    public async Task AFailureReachesEveryWaiterAndTheNextCallStartsAgain()
    {
        var source = new GatedSource();
        await using SharedStockLookup lookup = Lookup(source);
        Task<StockLevel> a = lookup.GetAsync(Key, Ct);
        Task<StockLevel> b = lookup.GetAsync(Key, Ct);

        source.Fail(new HttpRequestException("connection refused"));

        await Assert.ThrowsAsync<HttpRequestException>(() => a.Guarded());
        await Assert.ThrowsAsync<HttpRequestException>(() => b.Guarded());
        Assert.Equal(1, source.Calls);
        Assert.Equal(LogLevel.Error, (await logger.FirstProblem.Guarded()).Level);

        await Assert.ThrowsAsync<HttpRequestException>(() => lookup.GetAsync(Key, Ct).Guarded());
        Assert.Equal(2, source.Calls);
    }

    [Fact]
    public async Task TenantsNeverShareARead()
    {
        var source = new GatedSource();
        await using SharedStockLookup lookup = Lookup(source);

        Task<StockLevel> north = lookup.GetAsync(new StockKey("north", "A-1"), Ct);
        Task<StockLevel> south = lookup.GetAsync(new StockKey("south", "A-1"), Ct);
        source.Release(7);
        await Task.WhenAll(north, south).Guarded();

        Assert.Equal(2, source.Calls);
    }

    [Fact]
    public async Task DisposalCancelsTheProducerAndWaitsForItToEnd()
    {
        var source = new GatedSource();
        SharedStockLookup lookup = Lookup(source);
        Task<StockLevel> waiter = lookup.GetAsync(Key, Ct);
        await source.Started.Guarded();

        await lookup.DisposeAsync().AsTask().Guarded();

        Assert.True(source.SeenToken.IsCancellationRequested);
        Assert.Equal(0, lookup.InFlightCount);
        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => waiter.Guarded());
        await Assert.ThrowsAsync<ObjectDisposedException>(() => lookup.GetAsync(Key, Ct));
    }

    [Fact]
    public async Task EveryDisposalCallWaitsForTheProducerAndALateFailureIsStillRecorded()
    {
        var source = new GatedSource(honorsToken: false);
        SharedStockLookup lookup = Lookup(source);
        Task<StockLevel> waiter = lookup.GetAsync(Key, Ct);
        await source.Started.Guarded();

        Task first = lookup.DisposeAsync().AsTask();
        Task second = lookup.DisposeAsync().AsTask();
        try
        {
            await UntilCanceled(source.SeenToken).Guarded();
            Assert.False(first.IsCompleted);
            Assert.False(second.IsCompleted);
        }
        finally
        {
            source.Fail(new HttpRequestException("connection refused"));
        }

        await Task.WhenAll(first, second).Guarded();
        await Assert.ThrowsAsync<HttpRequestException>(() => waiter.Guarded());
        (LogLevel level, Exception? exception) = await logger.FirstProblem.Guarded();
        Assert.Equal(LogLevel.Error, level);
        Assert.IsType<HttpRequestException>(exception);
    }

    [Fact]
    public async Task AnUnrelatedCancellationAfterTheBudgetExpiresIsRecordedAsTheBudget()
    {
        var source = new GatedSource(honorsToken: false);
        await using SharedStockLookup lookup = Lookup(source);
        Task<StockLevel> waiter = lookup.GetAsync(Key, Ct);
        try
        {
            await source.Started.Guarded();
            time.Advance(Budget);
        }
        finally
        {
            source.Fail(new OperationCanceledException("canceled inside the dependency"));
        }

        // A known limit of sorting by state, not a desired result.
        await Assert.ThrowsAsync<WarehouseBudgetExceededException>(() => waiter.Guarded());
        Assert.Equal(LogLevel.Warning, (await logger.FirstProblem.Guarded()).Level);
    }

    [Fact]
    public async Task AnUnrelatedCancellationDuringDisposalIsNotRecorded()
    {
        var source = new GatedSource(honorsToken: false);
        SharedStockLookup lookup = Lookup(source);
        Task<StockLevel> waiter = lookup.GetAsync(Key, Ct);
        await source.Started.Guarded();

        Task disposal = lookup.DisposeAsync().AsTask();
        source.Fail(new OperationCanceledException("canceled inside the dependency"));

        await disposal.Guarded();
        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => waiter.Guarded());
        Assert.False(logger.FirstProblem.IsCompleted);
    }

    [Fact]
    public async Task ACancellationCallbackCanCallBackIntoTheLookup()
    {
        var source = new GatedSource();
        SharedStockLookup lookup = Lookup(source);
        Task<StockLevel> waiter = lookup.GetAsync(Key, Ct);
        await source.Started.Guarded();
        var reentered = new TaskCompletionSource<Task>(TaskCreationOptions.RunContinuationsAsynchronously);
        source.SeenToken.Register(() =>
        {
            // Both calls take the lock. Awaiting disposal here would wait for itself.
            _ = lookup.InFlightCount;
            reentered.TrySetResult(lookup.DisposeAsync().AsTask());
        });

        Task outer = lookup.DisposeAsync().AsTask();

        Assert.Same(outer, await reentered.Task.Guarded());
        await outer.Guarded();
        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => waiter.Guarded());
    }

    [Fact]
    public async Task ASourceThatAnswersOrThrowsAtOnceLeavesNoEntryBehind()
    {
        await using SharedStockLookup answers = Lookup(new ImmediateSource(() => new StockLevel("A-1", 7)));
        Assert.Equal(7, (await answers.GetAsync(Key, Ct).Guarded()).Available);
        Assert.Equal(0, answers.InFlightCount);

        await using SharedStockLookup throws = Lookup(new ImmediateSource(() => throw new HttpRequestException()));
        await Assert.ThrowsAsync<HttpRequestException>(() => throws.GetAsync(Key, Ct).Guarded());
        Assert.Equal(0, throws.InFlightCount);
    }

    [Fact]
    public async Task TheLookupIsRegisteredAsASingleton()
    {
        var services = new ServiceCollection();
        services.AddLogging();
        services.AddStock(new Uri("http://warehouse.example/"), Budget, Budget);
        await using ServiceProvider provider = services.BuildServiceProvider(validateScopes: true);
        await using AsyncServiceScope one = provider.CreateAsyncScope();
        await using AsyncServiceScope two = provider.CreateAsyncScope();

        Assert.Same(
            one.ServiceProvider.GetRequiredService<SharedStockLookup>(),
            two.ServiceProvider.GetRequiredService<SharedStockLookup>());
    }

    [Fact]
    public void TheWarehouseClientHasNoSecondTimeout()
    {
        var services = new ServiceCollection();
        services.AddStock(new Uri("http://warehouse.example/"), Budget, Budget);
        using ServiceProvider provider = services.BuildServiceProvider();

        using HttpClient http = provider.GetRequiredService<IHttpClientFactory>()
            .CreateClient(WarehouseClient.ClientName);

        Assert.Equal(Timeout.InfiniteTimeSpan, http.Timeout);
    }

    public static TheoryData<TimeSpan> UnusableBudgets =>
        [TimeSpan.Zero, Timeout.InfiniteTimeSpan, TimeSpan.MaxValue];

    [Theory]
    [MemberData(nameof(UnusableBudgets))]
    public void RegistrationRejectsAnUnusableBudget(TimeSpan unusable)
    {
        var address = new Uri("http://warehouse.example/");

        Assert.Throws<ArgumentOutOfRangeException>(
            "readBudget", () => new ServiceCollection().AddStock(address, unusable, Budget));
        Assert.Throws<ArgumentOutOfRangeException>(
            "sharedBudget", () => new ServiceCollection().AddStock(address, Budget, unusable));
    }

    [Theory]
    [MemberData(nameof(UnusableBudgets))]
    public void TheConstructorsRejectAnUnusableBudget(TimeSpan unusable)
    {
        var source = new GatedSource();

        Assert.Throws<ArgumentOutOfRangeException>(
            "warehouseBudget", () => new StockReader(source, time, unusable));
        Assert.Throws<ArgumentOutOfRangeException>(
            "producerBudget", () => new SharedStockLookup(source, time, unusable, logger));
    }

    [Theory]
    [InlineData("relative/")]
    [InlineData("http://warehouse.example/v1")]
    [InlineData("http://warehouse.example/?region=north")]
    [InlineData("http://warehouse.example/#stock")]
    [InlineData("http://user:example@warehouse.example/")]
    [InlineData("ftp://warehouse.example/")]
    public void RegistrationRejectsAnUnusableAddress(string address)
    {
        Assert.Throws<ArgumentException>("warehouseAddress", () => new ServiceCollection().AddStock(
            new Uri(address, UriKind.RelativeOrAbsolute), Budget, Budget));
    }

    [Theory]
    [InlineData("..", "A-1")]
    [InlineData("north", "..")]
    [InlineData(".", "A-1")]
    [InlineData("", "A-1")]
    public async Task TheWarehouseClientRejectsAKeyThatWouldChangeThePath(string tenant, string sku)
    {
        var services = new ServiceCollection();
        services.AddStock(new Uri("http://warehouse.example/"), Budget, Budget);
        await using ServiceProvider provider = services.BuildServiceProvider();
        IStockSource warehouse = provider.GetRequiredService<IStockSource>();

        await Assert.ThrowsAsync<ArgumentException>(() => warehouse.ReadAsync(new StockKey(tenant, sku), Ct));
    }

    [Fact]
    public async Task TheBudgetExpiresWhetherOrNotTheSourceHasStarted()
    {
        var source = new GatedSource();
        await using SharedStockLookup lookup = Lookup(source);
        Task<StockLevel> waiter = lookup.GetAsync(Key, Ct);

        // The source may or may not have started. The result must be the same.
        time.Advance(Budget);

        await Assert.ThrowsAsync<WarehouseBudgetExceededException>(() => waiter.Guarded());
    }

    [Fact]
    public async Task ATimeoutInsideTheDependencyIsRecordedAsAFailureNotAsThisBudget()
    {
        var source = new GatedSource();
        await using SharedStockLookup lookup = Lookup(source);
        Task<StockLevel> waiter = lookup.GetAsync(Key, Ct);

        source.Fail(new TimeoutException("raised inside the dependency"));

        await Assert.ThrowsAsync<TimeoutException>(() => waiter.Guarded());
        (LogLevel level, Exception? exception) = await logger.FirstProblem.Guarded();
        Assert.Equal(LogLevel.Error, level);
        Assert.IsType<TimeoutException>(exception);
    }

    [Fact]
    public async Task ASourceThatIgnoresItsTokenOutlivesTheBudget()
    {
        var source = new GatedSource(honorsToken: false);
        await using SharedStockLookup lookup = Lookup(source);
        Task<StockLevel> waiter = lookup.GetAsync(Key, Ct);
        try
        {
            await source.Started.Guarded();
            time.Advance(Budget);

            Assert.True(source.SeenToken.IsCancellationRequested);
            Assert.False(waiter.IsCompleted);
            Assert.Equal(1, lookup.InFlightCount);
        }
        finally
        {
            // Without this, a failed assertion would leave disposal waiting for the source.
            source.Release(7);
        }

        Assert.Equal(7, (await waiter.Guarded()).Available);
    }

    private sealed class ImmediateSource(Func<StockLevel> read) : IStockSource
    {
        // Not async, so a failure is thrown to the caller instead of stored in a task.
        public Task<StockLevel> ReadAsync(StockKey key, CancellationToken cancellationToken = default) =>
            Task.FromResult(read());
    }
}
```

`Tests/RequestTimeoutTests.cs`:

```csharp
using System.Net;
using System.Text;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Http.Features;
using Microsoft.AspNetCore.Http.Timeouts;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using static Stock.Tests.Support;

namespace Stock.Tests;

// Observations of ASP.NET Core 10.0.16 on Kestrel. The timeout middleware uses real time,
// so these budgets are real but short. Attaching a debugger disables the middleware.
public sealed class RequestTimeoutTests
{
    private static readonly TimeSpan Budget = TimeSpan.FromMilliseconds(200);

    [Fact]
    public async Task ATimeoutSignalsTheTokenButDoesNotStopCodeThatIgnoresIt()
    {
        await using WebApplication app = WithTimeouts();
        app.MapGet("/", async (HttpContext context) =>
        {
            IHttpRequestTimeoutFeature timeout = context.Features.GetRequiredFeature<IHttpRequestTimeoutFeature>();
            await UntilCanceled(context.RequestAborted);
            return Results.Text($"finished anyway; timeout={timeout.RequestTimeoutToken.IsCancellationRequested}");
        }).WithRequestTimeout(Budget);
        using var client = new HttpClient { BaseAddress = await app.StartOnKestrelAsync() };

        using HttpResponseMessage response = await client.GetAsync(new Uri("/", UriKind.Relative), Ct).Guarded();

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.Equal("finished anyway; timeout=True", await response.Content.ReadAsStringAsync(Ct));
    }

    [Fact]
    public async Task ACancellationExceptionThatEscapesBecomesTheConfiguredTimeoutResponse()
    {
        await using WebApplication app = WithTimeouts();
        app.MapGet("/", (CancellationToken token) => Task.Delay(Timeout.Infinite, token))
            .WithRequestTimeout(Budget);
        using var client = new HttpClient { BaseAddress = await app.StartOnKestrelAsync() };

        using HttpResponseMessage response = await client.GetAsync(new Uri("/", UriKind.Relative), Ct).Guarded();

        Assert.Equal(HttpStatusCode.GatewayTimeout, response.StatusCode);
    }

    [Fact]
    public async Task AfterTheResponseHasStartedATimeoutCannotReplaceIt()
    {
        await using WebApplication app = WithTimeouts();
        app.MapGet("/", async (HttpContext context) =>
        {
            await context.Response.WriteAsync("first part", context.RequestAborted);
            await context.Response.Body.FlushAsync(context.RequestAborted);
            await Task.Delay(Timeout.Infinite, context.RequestAborted);
        }).WithRequestTimeout(Budget);
        using var client = new HttpClient { BaseAddress = await app.StartOnKestrelAsync() };

        using HttpResponseMessage response = await client.GetAsync(
            new Uri("/", UriKind.Relative), HttpCompletionOption.ResponseHeadersRead, Ct).Guarded();

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        await using Stream body = await response.Content.ReadAsStreamAsync(Ct);
        byte[] received = new byte["first part".Length];
        await body.ReadExactlyAsync(received, Ct).AsTask().Guarded();
        Assert.Equal("first part", Encoding.UTF8.GetString(received));
        await Assert.ThrowsAnyAsync<IOException>(() => body.ReadExactlyAsync(received, Ct).AsTask().Guarded());
    }

    [Fact]
    public async Task ADisconnectSignalsRequestAbortedButNotTheTimeoutToken()
    {
        TaskCompletionSource entered = NewGate();
        var timeoutFired = new TaskCompletionSource<bool>(TaskCreationOptions.RunContinuationsAsynchronously);
        await using WebApplication app = WithTimeouts();
        app.MapGet("/", async (HttpContext context) =>
        {
            IHttpRequestTimeoutFeature timeout = context.Features.GetRequiredFeature<IHttpRequestTimeoutFeature>();
            entered.TrySetResult();
            await UntilCanceled(context.RequestAborted);
            timeoutFired.TrySetResult(timeout.RequestTimeoutToken.IsCancellationRequested);
        }).WithRequestTimeout(TimeSpan.FromMinutes(5));
        using var client = new HttpClient { BaseAddress = await app.StartOnKestrelAsync() };
        using var giveUp = new CancellationTokenSource();

        Task<HttpResponseMessage> pending = client.GetAsync(new Uri("/", UriKind.Relative), giveUp.Token);
        await entered.Task.Guarded();
        await giveUp.CancelAsync();
        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => pending.Guarded());

        Assert.False(await timeoutFired.Task.Guarded());
    }

    [Fact]
    public async Task GracefulShutdownDoesNotImmediatelySignalRequestAborted()
    {
        TaskCompletionSource entered = NewGate();
        TaskCompletionSource release = NewGate();
        WebApplicationBuilder builder = KestrelBuilder();
        builder.Services.Configure<HostOptions>(options => options.ShutdownTimeout = TimeSpan.FromMinutes(1));
        await using WebApplication app = builder.Build();
        app.MapGet("/", async (HttpContext context) =>
        {
            entered.TrySetResult();
            await release.Task;
            return Results.Text($"aborted={context.RequestAborted.IsCancellationRequested}");
        });
        using var client = new HttpClient { BaseAddress = await app.StartOnKestrelAsync() };

        Task<string> pending = client.GetStringAsync(new Uri("/", UriKind.Relative), Ct);
        Task stopping = Task.CompletedTask;
        try
        {
            await entered.Task.Guarded();
            stopping = app.StopAsync(Ct);
            await UntilCanceled(app.Lifetime.ApplicationStopping).Guarded();
        }
        finally
        {
            release.TrySetResult();
        }

        Assert.Equal("aborted=False", await pending.Guarded());
        await stopping.Guarded();
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task WhereTheDeadlineSitsDecidesWhetherQueueTimeCounts(bool queueInsideDeadline)
    {
        TaskCompletionSource holding = NewGate();
        TaskCompletionSource release = NewGate();
        bool secondEntered = false;

        WebApplicationBuilder builder = KestrelBuilder();
        builder.Services.AddRequestTimeouts();
        await using var limiter = new ConcurrencyLimiter(
            new ConcurrencyLimiterOptions { PermitLimit = 1, QueueLimit = 1 });
        builder.Services.AddRateLimiter(options => options.AddPolicy(
            "one", _ => RateLimitPartition.Get("everyone", _ => limiter)));
        await using WebApplication app = builder.Build();
        app.UseRouting();
        if (queueInsideDeadline)
        {
            app.UseRequestTimeouts();
            app.UseRateLimiter();
        }
        else
        {
            app.UseRateLimiter();
            app.UseRequestTimeouts();
        }

        app.MapGet("/hold", async () =>
        {
            holding.TrySetResult();
            await release.Task;
        }).RequireRateLimiting("one");
        app.MapGet("/next", (CancellationToken token) =>
        {
            secondEntered = true;
            return Results.Text($"canceled on entry={token.IsCancellationRequested}");
        }).RequireRateLimiting("one").WithRequestTimeout(Budget);
        using var client = new HttpClient { BaseAddress = await app.StartOnKestrelAsync() };

        Task<HttpResponseMessage> first = client.GetAsync(new Uri("/hold", UriKind.Relative), Ct);
        try
        {
            await holding.Task.Guarded();
            Task<HttpResponseMessage> second = client.GetAsync(new Uri("/next", UriKind.Relative), Ct);

            if (queueInsideDeadline)
            {
                using HttpResponseMessage response = await second.Guarded();
                Assert.False(secondEntered);

                // Observed on 10.0.16, not a contract: the limiter returns without a timeout response.
                Assert.Equal(HttpStatusCode.OK, response.StatusCode);
                Assert.Empty(await response.Content.ReadAsStringAsync(Ct));
            }
            else
            {
                await Until(() => limiter.GetStatistics()?.CurrentQueuedCount == 1);

                // Stay queued for well over the budget. Only real time can show that it is not counted.
                await Task.Delay(Budget * 3, Ct);
                Assert.False(second.IsCompleted);
                release.TrySetResult();
                using HttpResponseMessage response = await second.Guarded();
                Assert.Equal("canceled on entry=False", await response.Content.ReadAsStringAsync(Ct));
            }
        }
        finally
        {
            release.TrySetResult();
        }

        (await first.Guarded()).Dispose();
    }

    private static WebApplication WithTimeouts()
    {
        WebApplicationBuilder builder = KestrelBuilder();
        builder.Services.AddRequestTimeouts();
        WebApplication app = builder.Build();
        app.UseRequestTimeouts();
        return app;
    }
}
```
