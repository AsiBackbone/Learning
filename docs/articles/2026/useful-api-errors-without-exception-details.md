---
title: Return Useful API Errors Without Leaking Exception Details
description: Give ASP.NET Core API clients a stable Problem Details contract and a trace ID, keep exception details in one log event, and test that none reach the response.
author: Christopher D. Cavell
published: "2026-12-03"
summary: An API error has two audiences. The client needs a stable, documented answer it can act on; the operator needs the exception, the stack trace, and enough context to find the cause. Sending the exception to the client fails both, and so does sending nothing. Separate expected outcomes, which an endpoint returns as results, from unexpected exceptions, which one ASP.NET Core exception boundary turns into a generic Problem Details response and, on ASP.NET Core 10, logs once. Give that response a public trace ID that correlates with the internal log event, keep malformed requests at 4xx in every environment, handle error statuses that never involve an exception on their own path, and pin the contract with tests that plant a synthetic secret and prove it never reaches the response body.
feed: true
x_post: Clients need a stable error type and a trace ID. Operators need the exception, logged once and findable by that ID.
x_hashtags:
  - DotNet
  - AspNetCore
x_question: "What is the most revealing API error you have seen?"
---

# Return Useful API Errors Without Leaking Exception Details

**Pattern classification:** General learning material

**Difficulty:** Beginner to intermediate

**Prerequisites:** Comfortable reading basic C# and ASP.NET Core minimal API code, and registering services with `builder.Services`. Problem Details, the exception handler middleware, `IExceptionHandler`, trace identifiers, and integration tests with `TestServer` are introduced in the article. No AsiBackbone package or prior Learning material is required.

**Sample scope:** The contract and the separation it teaches apply to any HTTP API. The ASP.NET Core code uses primitives available since ASP.NET Core 8 (`AddProblemDetails`, `IExceptionHandler`, `TypedResults.Problem`, and `UseStatusCodePages`). Three behaviors in the article are version-specific and are labeled where they appear: which component logs an exception that an `IExceptionHandler` has handled, which status a `BadHttpRequestException` receives when it reaches a handler, and the framework internals described from the ASP.NET Core 10 source as of the verification date. The complete sample targets .NET 10 and uses the .NET 10 SDK's built-in Microsoft.Testing.Platform support. The shipment API, its ledger, and every identifier, host name, and credential in it are fictional.

**Verification:** The application code, project files, and fifteen in-process integration tests (one of them a two-case theory) in the [appendix](#appendix-complete-code) were compiled and run on .NET 10, and all sixteen test cases passed on three consecutive runs; the appendix records the [environment and command](#environment-used-for-verification). Each behavior the article attributes to a named test is pinned by that test. Everything the article attributes to Microsoft's documentation or to the ASP.NET Core source was not tested, including the statements about ASP.NET Core 8, 9, and 11, cancellation, request timeouts, Kestrel, the status-code pages plain-text fallback, and the full Problem Details shape of the developer exception page. Descriptions of framework behavior and of RFC 9457 are paraphrased and linked, not quoted. External sources were last verified on December 3, 2026; links to the ASP.NET Core source are pinned to commit `5c766c3`, the head of the `release/10.0` branch on that date, so they keep pointing at the code that was reviewed.

**License:** Original prose is licensed under [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/), and original code examples are additionally offered under the [MIT License](https://opensource.org/license/mit), as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md). Third-party material, where identified, remains under its original license.

**What this article covers:** two ways an API error fails its clients and its operators; why an expected outcome such as "not found" should be returned rather than thrown; a small Problem Details contract with a stable `type`, safe human-readable text, and a public trace ID; one exception boundary that logs an unexpected failure once and returns that contract; why ASP.NET Core 10 logs that failure once where ASP.NET Core 8 and 9 logged it twice; what a trace ID can and cannot identify; error statuses that never involve an exception and need their own path; a malformed request that becomes an exception only in `Development`; what changes in `Development`; cancellation as a separate policy; why a response that has started cannot be replaced; and tests that plant a synthetic secret and prove the response body never contains it.

**In plain terms:** think of a pharmacy counter. When an order cannot be filled, the customer gets a short note: what kind of problem it is, whether there is anything they can do, and a reference number. The pharmacist's internal record, kept in the back, holds everything else: which supplier failed, which system timed out, and who to call. The reference number on the customer's note points the pharmacist to that record. Handing the customer the internal record would be wrong, and so would handing them nothing.

Consider a hypothetical shipment-tracking API. A client calls `GET /shipments/SHP-500`, and the ledger database behind the API fails with an exception whose message contains the connection details the driver was given:

```text
Ledger query failed on Server=ledger-db-07.internal.example;User Id=svc_shipping;Password=SYNTHETIC-ledger-secret-0000
```

The message is synthetic, but the pattern is common: database drivers, HTTP clients, serializers, and configuration binders can include parts of the data they were processing in their exception messages. What ends up there can be a credential, a detail of internal topology such as a host name, or personal data. Each category has its own handling rules, and none of them belongs in a public error response. Here are two endpoint implementations that each seem reasonable in isolation.

The first catches everything and returns a bare status code:

```csharp
catch (Exception)
{
    return Results.StatusCode(StatusCodes.Status500InternalServerError);
}
```

The client receives this, with no body:

```http
HTTP/1.1 500 Internal Server Error
Content-Length: 0
```

The client's developer cannot tell whether the request was wrong, whether retrying might help, or what to tell support. Support cannot help either, because the exception was swallowed: nothing was logged, and there is no reference that could find a log entry if one existed.

The second tries to be helpful:

```csharp
catch (Exception ex)
{
    return Results.Problem(detail: ex.ToString(), statusCode: StatusCodes.Status500InternalServerError);
}
```

The client now receives a well-formed Problem Details document with the media type `application/problem+json`, and the `detail` member contains the exception type, the planted host name, user name, and password, and the stack trace, which names the application's namespaces, classes, and methods. Anyone who can make this endpoint fail can read the API's internals, and any client, proxy, cache, or log that stores the response now holds a copy.

Notice what the second version proves: **Problem Details is a format, not a safety property.** RFC 9457 defines how to shape an error document; what goes into it is the application's decision.

Both versions also share a quieter defect. Each endpoint invents its own error handling, so the next endpoint will invent a third version. The rest of this article replaces both with one contract and one boundary.

## An Error Response Has Two Audiences

The two failures above are mirror images. The first gives the client too little and the operator nothing. The second gives the client the operator's information. The repair is to send each audience what it needs, through a different channel:

| | Client (public response) | Operator (internal log event) |
| --- | --- | --- |
| Needs to know | What kind of problem this is, whether the client can fix it, whether to retry, and what to quote to support | Which exception, where, in which request, with the stack trace and enough context to reproduce |
| Must not receive | Raw exception messages, stack traces, internal host names, credentials, or anything else the API has not deliberately chosen to disclose through its public contract | Nothing is ruled out by the response contract, but logs have their own rules about secrets and personal data |
| Stability | A contract: clients write code against it | A diagnostic record: its shape can change with the code |
| Link between them | A trace ID in the response | The same trace ID as a property of the log event |

Everything else in the article is a way to keep these two channels separate while keeping them linked.

## Expected Outcomes Are Results, Not Exceptions

Start with the outcome the endpoint expects. A client asking for a shipment that does not exist is not a failure of the API; it is one of the endpoint's normal answers. The endpoint returns it directly:

```csharp
endpoints.MapGet("/shipments/{id}", async Task<Results<Ok<Shipment>, ProblemHttpResult>> (
    string id,
    IShipmentLedger ledger,
    CancellationToken cancellationToken) =>
{
    Shipment? shipment = await ledger.FindAsync(id, cancellationToken);

    if (shipment is null)
    {
        return ShipmentProblems.NotFound();   // expected outcome: a result, not an exception
    }

    return TypedResults.Ok(shipment);
})
.ProducesProblem(StatusCodes.Status404NotFound);   // the result type alone does not say which status
```

`Results<Ok<Shipment>, ProblemHttpResult>` declares both possible result types in the endpoint's signature, where OpenAPI generation and tests can see them. **`ProblemHttpResult` can carry any status, so the type alone does not say that this endpoint returns `404`;** the `.ProducesProblem(StatusCodes.Status404NotFound)` metadata documents that for OpenAPI. `ShipmentProblems.NotFound()` builds a Problem Details result with `TypedResults.Problem`, shown in the next section.

A common alternative is to throw a `ShipmentNotFoundException` from the ledger and let a central handler turn it into a `404`. That works, but it costs something at each layer:

- **Control flow becomes invisible.** The endpoint's code and signature no longer show that it can produce a problem result at all; a reader has to know which exceptions each call can throw and how the central handler maps them.
- **The exception boundary has to know the domain.** Every new expected outcome adds a mapping to a component whose job is handling the unexpected, and a missing mapping turns an ordinary "not found" into a `500`.
- **Diagnostics get noisier.** Application performance monitoring agents and exception counters often record every thrown exception, and a central handler that logs what it maps logs these too. Thousands of expected "not found" exceptions make the one real failure harder to see. ASP.NET Core 10's exception middleware no longer records exceptions a handler has handled, as described later, but that does not silence other instrumentation.

This article does not argue that a domain exception is never right. Some teams deliberately map a small set of known exceptions centrally, and [Centralized Error Handling and Problem Details](../../aspnetcore/centralized-error-handling-and-problem-details.md) discusses when that mapping is worth it. The narrower rule here is: if the endpoint already knows the answer, return it.

## A Small Public Error Contract

[RFC 9457](https://www.rfc-editor.org/rfc/rfc9457) defines Problem Details: a JSON object with the media type `application/problem+json` and a few standard members. It replaces RFC 7807, which many libraries and articles still cite, and keeps the same overall model. Here is the expected not-found response:

```json
{
  "type": "https://errors.example.com/shipment-not-found",
  "title": "Shipment not found.",
  "status": 404,
  "detail": "No shipment with the requested ID was found.",
  "traceId": "4bf92f3577b34da6a3ce929d0e0e4736"
}
```

And the response for an unexpected failure:

```json
{
  "type": "https://errors.example.com/unexpected-failure",
  "title": "The request could not be completed.",
  "status": 500,
  "detail": "An unexpected error occurred. Quote the traceId value when you contact support.",
  "traceId": "0af7651916cd43dd8448eb211c80319c"
}
```

The trace IDs are illustrative. Each member has one job, and the RFC says which ones a client may depend on:

- **`type`** is the stable identifier. RFC 9457 calls it the problem type's primary identifier: clients branch on `type`, not on text. The RFC prefers absolute URIs and encourages resolvable ones that lead to documentation; the `errors.example.com` addresses here are fictional placeholders for that documentation. When `type` is absent, its value is `about:blank`, which says nothing beyond the HTTP status.
- **`title`** is a short human-readable summary of the type. The RFC says it should not change from occurrence to occurrence, except for localization.
- **`status`** repeats the HTTP status code for convenience. The RFC calls it advisory and requires the generator to use the same code as the actual response, because intermediaries and generic HTTP software act on the real status, not on this member.
- **`detail`** explains this occurrence to a person. The RFC says it should help the client correct the problem rather than provide debugging information, and that consumers should not parse it. That is exactly the rule the verbose catch broke.
- **`traceId`** is an extension member. RFC 9457 lets a problem type add members, and clients must ignore ones they do not recognize. This one is the occurrence's public reference.

The contract is defined in one place:

```csharp
public static class ShipmentProblems
{
    public const string NotFoundType = "https://errors.example.com/shipment-not-found";
    public const string NotFoundTitle = "Shipment not found.";
    public const string NotFoundDetail = "No shipment with the requested ID was found.";

    public const string UnexpectedType = "https://errors.example.com/unexpected-failure";
    public const string UnexpectedTitle = "The request could not be completed.";
    public const string UnexpectedDetail = "An unexpected error occurred. Quote the traceId value when you contact support.";

    public static ProblemHttpResult NotFound() =>
        TypedResults.Problem(
            statusCode: StatusCodes.Status404NotFound,
            type: NotFoundType,
            title: NotFoundTitle,
            detail: NotFoundDetail);

    public static ProblemDetails Unexpected() =>
        new()
        {
            Status = StatusCodes.Status500InternalServerError,
            Type = UnexpectedType,
            Title = UnexpectedTitle,
            Detail = UnexpectedDetail,
        };
}
```

### Why the not-found response needs its own type

A client receiving a `404` from this API can be in two very different situations. Either the shipment does not exist, which may be a normal answer to show a user, or the client called a URL the API does not serve, which is a bug in the client. Both are `404 Not Found`. The status code cannot tell them apart; `type` can. That is the test for whether a problem deserves its own type: **does a client need to act differently on it?** If not, the HTTP status and a generic type are enough, and adding more types only grows a contract you must keep stable.

The not-found `detail` deliberately does not repeat the requested ID. Echoing input back is not wrong in itself, but it is one more place where a value the client sent ends up in a response, a cache, or a log, and the client already knows what it asked for.

### What Problem Details does not decide for you

Problem Details standardizes the shape of an error document. It does not standardize application error identifiers: `https://errors.example.com/shipment-not-found` means something only because this API defines it, documents it, and keeps it stable. Two APIs that both return Problem Details can still use incompatible types, and a client still has to read each API's documentation. ASP.NET Core fills in a default `type` for responses that do not set one; in the ASP.NET Core 10 source it is a link to the HTTP specification section for the status code, such as RFC 9110 section 15.5.5 for `404`. That default describes the status, not your application's problem, and a client should treat it as generic.

The same discipline applies to extension members. This contract adds only `traceId`. A separate `code` member is common and sometimes useful, but it duplicates the job `type` already does here, so the example does not add one. Add an extension member when a client needs a machine-readable fact the standard members do not carry, such as the invalid fields of a validation failure.

## One Exception Boundary for Everything Unexpected

Expected outcomes are now results. Everything else is a failure the endpoint did not anticipate, and it should cross one boundary that logs it and returns the generic contract. ASP.NET Core provides the pieces:

```csharp
builder.Services.AddPublicErrorContract();

WebApplication app = builder.Build();
app.UseExceptionHandler();
app.UseStatusCodePages();
app.MapShipments();
```

`AddPublicErrorContract` registers the two services the boundary needs:

```csharp
public static IServiceCollection AddPublicErrorContract(this IServiceCollection services)
{
    services.AddProblemDetails(options =>
        options.CustomizeProblemDetails = context =>
            context.ProblemDetails.Extensions["traceId"] = PublicTraceId.For(context.HttpContext));
    services.AddExceptionHandler<UnexpectedFailureHandler>();
    return services;
}
```

`AddProblemDetails` registers `IProblemDetailsService`, which writes Problem Details responses for the exception handler middleware, for `TypedResults.Problem`, and for status-code pages; the default Problem Details writer behind that service invokes the `CustomizeProblemDetails` callback whenever it writes a response, which is why the trace ID is set there. A custom `IProblemDetailsWriter` you register yourself is not obliged to call it. One exception, where `TypedResults.Problem` writes without the service, is covered below. `AddExceptionHandler<T>` registers an `IExceptionHandler`: a class that the exception handler middleware calls with the exception and the request, as described in Microsoft's [error-handling documentation](https://learn.microsoft.com/en-us/aspnet/core/fundamentals/error-handling). Registered handlers run in order until one returns `true`. The documentation notes that `IExceptionHandler` instances are singletons, so a handler should depend only on services that are safe to share, such as the logger and `IProblemDetailsService` used here.

For a request that reaches the exception boundary before its response has started, the handler is the only place in the application that decides what an unexpected failure looks like:

```csharp
public sealed partial class UnexpectedFailureHandler(
    IProblemDetailsService problemDetailsService,
    ILogger<UnexpectedFailureHandler> logger) : IExceptionHandler
{
    public const int UnexpectedFailureEventId = 5201;

    public async ValueTask<bool> TryHandleAsync(
        HttpContext httpContext,
        Exception exception,
        CancellationToken cancellationToken)
    {
        if (exception is BadHttpRequestException badRequest)
        {
            // A request the server or framework rejected: for example, a body read past the server's
            // size limit (413) or, when ThrowOnBadRequest is true, a minimal API binding failure.
            // Keep its own 4xx status; it is not a 500.
            httpContext.Response.StatusCode = badRequest.StatusCode;
            await problemDetailsService.TryWriteAsync(new ProblemDetailsContext
            {
                HttpContext = httpContext,
                ProblemDetails = new ProblemDetails { Status = badRequest.StatusCode },
            });
            return true;
        }

        string traceId = PublicTraceId.For(httpContext);
        string routeTemplate =
            (httpContext.Features.Get<IExceptionHandlerFeature>()?.Endpoint as RouteEndpoint)?.RoutePattern.RawText
            ?? "(no endpoint)";

        LogUnexpectedFailure(logger, exception, httpContext.Request.Method, routeTemplate, traceId);

        httpContext.Response.StatusCode = StatusCodes.Status500InternalServerError;
        await problemDetailsService.TryWriteAsync(new ProblemDetailsContext
        {
            HttpContext = httpContext,
            ProblemDetails = ShipmentProblems.Unexpected(),
        });

        // Handled even if no writer accepted the client's Accept header. Returning false would replace
        // this contract with the framework's default 500, or, for that client, log the failure again.
        return true;
    }

    // The [LoggerMessage] declaration of LogUnexpectedFailure is shown in the next section.
}
```

Five choices in this handler matter more than its length suggests:

- **It never reads `exception.Message` into the response.** The public body is built from constants. Nothing about the exception (its type, message, data, or stack trace) can reach the client through this handler, whatever a future driver puts into its messages. That guarantee covers this handler only: the developer exception page, an endpoint that writes an exception message into a successful response, or a proxy's own error page are separate paths, discussed below.
- **It classifies exactly one exception.** A `BadHttpRequestException` means the server or framework rejected the request as malformed. Examples include an endpoint reading a body larger than Kestrel's size limit, which throws it with `413`, and a minimal API binding failure. The tests cover only the binding case; depending on the server and protocol, an oversized request can also be rejected before it reaches the pipeline at all. That is the client's error, so the handler keeps the exception's own 4xx status and writes a generic Problem Details body for it. [The same malformed request takes two paths](#the-same-malformed-request-takes-two-paths) explains why a binding failure can reach the handler at all.
- **Everything else becomes the same `500`.** Mapping other selected exceptions to other statuses, such as `503` for a dependency that is known to be unavailable, is a legitimate extension, and the tutorial linked at the end covers it. An unmapped exception must still fall through to this generic answer rather than to whatever status seems closest.
- **It logs the route template, not the raw path.** The exception handler middleware clears the request's endpoint before handlers run, but it records the original one on `IExceptionHandlerFeature.Endpoint`. A template such as `/shipments/{id}` groups failures by endpoint without copying the requested ID into every log event.
- **It returns `true` even when the body could not be written.** The next subsection explains why.

### When the error body cannot be written

Returning `false` would hand the exception back to the middleware. For a client that accepts JSON, the middleware would then write its own Problem Details response with the framework's default `type` and `title` for `500`, replacing this contract.

`TryWriteAsync` itself returns `false` when the client's `Accept` header admits no format a registered writer supports, such as a client that accepts only `text/html`. That client receives a `500` with no body and the failure is logged once (`HtmlOnlyClientGetsA500WithoutABodyAndOneLogEvent`); handing the exception back would only log it a second time and fail to write a body in the same way. This is a deliberate limit of the example: it stays safe, but a browser navigating to the API directly gets no explanation. If such clients matter, add a writer for the format they accept, or a fixed plain-text fallback, and test it.

The companion sample for [Centralized Error Handling and Problem Details](../../aspnetcore/centralized-error-handling-and-problem-details.md) makes the other choice: its handler returns the writer's result, so an unwritable response goes back to the framework. Either is defensible when it is chosen deliberately; this article returns `true` because it values the custom contract and a single log entry over the framework's fallback.

The handler does not use its `CancellationToken`, because `TryWriteAsync` has no cancellation parameter. The middleware separately sets aside certain aborted requests before any handler runs, as [described below](#cancellation-is-a-separate-policy), but a request can still be canceled, or its connection lost, while the error is being written. Writing the error response is a best-effort operation.

Content negotiation depends on which component writes the response, so the expected and unexpected paths do not behave identically for that HTML-only client. `TypedResults.Problem` asks `IProblemDetailsService` first, but in the ASP.NET Core 10 source it writes the Problem Details as JSON itself when no registered writer accepts the request. The HTML-only client therefore still receives the not-found Problem Details with its own `type`, but without the customized `traceId`, because `CustomizeProblemDetails` belongs to the writer that was skipped (`HtmlOnlyClientStillGetsTheNotFoundProblemFromTheResultsFallback`). The exception handler, by contrast, ends with an empty `500`. Status-code pages have a third behavior: in the ASP.NET Core 10 source of [`StatusCodePagesOptions`](https://github.com/dotnet/aspnetcore/blob/5c766c3e858b77ef5ca18e39625b5057920c99a3/src/Middleware/Diagnostics/src/StatusCodePage/StatusCodePagesOptions.cs#L23-L37), when the Problem Details service cannot write a response, they fall back to a short `text/plain` body naming the status code and its reason phrase. The tests do not exercise that fallback. A client that sends an unusual `Accept` header sees these differences, so document which representation each path guarantees.

The middleware has to wrap the code whose exceptions it handles, so `UseExceptionHandler()` belongs near the start of the pipeline. [Why Moving ASP.NET Core Middleware Breaks Your Endpoint](moving-aspnet-core-middleware-breaks-endpoint.md) shows what happens when it moves below a component that throws.

## Log the Failure Once and Return a Reference

The operator's half of the contract is one log event:

```csharp
[LoggerMessage(
    EventId = UnexpectedFailureEventId,
    EventName = "UnexpectedRequestFailure",
    Level = LogLevel.Error,
    Message = "Unexpected failure in {Method} {RouteTemplate}. TraceId: {TraceId}")]
private static partial void LogUnexpectedFailure(
    ILogger logger,
    Exception exception,
    string method,
    string routeTemplate,
    string traceId);
```

The `[LoggerMessage]` attribute makes the compiler generate the logging method. The event has a stable ID and name, so a query or alert can find it without matching message text, and `Method`, `RouteTemplate`, and `TraceId` become separate structured properties rather than fragments of a string. The exception is passed as the exception, not formatted into the message, so a logging provider records its type, message, and stack trace in the fields designed for them.

### One value for the response and the log

The response and the log event get their trace ID from the same helper:

```csharp
public static class PublicTraceId
{
    public static string For(HttpContext httpContext) =>
        Activity.Current?.TraceId.ToHexString() ?? httpContext.TraceIdentifier;
}
```

When ASP.NET Core has started an `Activity` for the request, the value is the request's W3C trace ID: 32 hexadecimal characters that distributed tracing systems also index. The hosting layer starts that `Activity` when logging is enabled or when a diagnostic or activity listener, such as OpenTelemetry instrumentation, is subscribed. Otherwise the helper falls back to `HttpContext.TraceIdentifier`, ASP.NET Core's per-request identifier, which looks different and whose format depends on the server; with Kestrel it combines a connection ID and a request number. Because the handler logs whichever value it returned under its own `TraceId` property, support searches that one property in either case. Other framework log entries may carry the trace ID under a differently named scope field, or not at all in the fallback case.

Why not use the value ASP.NET Core already writes? Without the customization, the default Problem Details writer also adds a `traceId` member. In the ASP.NET Core 10 source, that value is `Activity.Current?.Id`: the full W3C trace-context identifier, such as `00-0af7651916cd43dd8448eb211c80319c-b7ad6b7169203331-01`, which contains the trace ID and a span ID. It still identifies the trace, but an operator who pastes it into a search over a `TraceId` field finds nothing. The exact format matters less than the rule. **The value in the response must be a value your operators can search for. The safest way to guarantee that is to derive both from the same helper.** The handler and `CustomizeProblemDetails` each call `PublicTraceId.For` once. For a given request, both calls observe the same `Activity` and `TraceIdentifier` and therefore produce the same value. `CustomizeProblemDetails` runs after the default writer has set its value, so the customization replaces it.

Teams that do not run distributed tracing can apply the same rule to a correlation ID they already log for every request: what matters is that the value in the response is the value in the operator's log.

### What a trace ID identifies, and what it does not

What the public value identifies depends on which branch of `PublicTraceId.For` produced it.

When an `Activity` exists, the value is a W3C trace ID, and a trace ID identifies a trace, not one failure. A trace can span several requests and services, and by default ASP.NET Core continues the trace named in an incoming W3C `traceparent` header. A caller that sends that header chooses the trace ID, and two of its requests can share one.

When there is no `Activity`, the value is `HttpContext.TraceIdentifier`. That identifies a single request on the server that assigned it, and the caller's `traceparent` header does not choose it, but the server generates it without coordinating with other instances, so it is not guaranteed to be unique across them.

In both cases the value is a correlation reference: support should combine it with the event ID, the time, and the route to find the specific failure, rather than assuming the trace ID alone selects exactly one record.

That has two consequences for publishing either kind of value:

- **It reveals nothing on its own.** Someone without access to the logs learns nothing about the failure from it, which is why it can go in a public response. It is not an authorization token, and possession of one is never permission to see the matching records.
- **It is not proof of anything.** When the value is a trace ID, a caller can supply it, so a value quoted to support may have been chosen to collide with someone else's trace; a request identifier is not guaranteed to be unique across instances. If you need an identifier the caller cannot influence, generate one for each handled failure, log it with the event, and return it as an additional extension member.

### Once, not twice

Where the failure is logged matters as much as what is logged. In ASP.NET Core 10, when an `IExceptionHandler` returns `true`, the exception handler middleware no longer records its own diagnostics for that exception: no `UnhandledException` log entry, no `HandledException` event, and no `error.type` tag on the request-duration metric. Microsoft lists this as a [behavioral breaking change in .NET 10](https://learn.microsoft.com/en-us/dotnet/core/compatibility/aspnet-core/10/exception-handler-diagnostics-suppressed). In ASP.NET Core 8 and 9 the middleware logged the exception whether or not a handler had handled it, so a handler that also logged produced two error entries for one failure: one from the handler and one from the middleware.

Two tests pin both sides of that on .NET 10. With the default configuration, the test's captured logging pipeline receives exactly one error-level log event with an exception, and it is the handler's (`PublicTraceIdMatchesTheOnlyErrorEvent`). Restoring the earlier behavior with the new `SuppressDiagnosticsCallback` option produces two (`RestoringPreviousDiagnosticsLogsTheSameFailureTwice`):

```csharp
app.UseExceptionHandler(new ExceptionHandlerOptions { SuppressDiagnosticsCallback = _ => false });
```

If your application must also run on ASP.NET Core 8 or 9, decide which of the two entries is the record of the failure. One option is to keep the middleware's entry and move the handler's context into a logging scope; another is to filter the middleware's category. Either way, the decision belongs in the design, not in whoever reads the duplicate alerts.

"Once" has a deliberately narrow meaning here: one error-level event in the application's ASP.NET Core logging pipeline, for a failure whose response had not started. The suppression covers only the exception middleware's own log entry, event, and metric tag. OpenTelemetry or another tracing system can record the exception on the request's span, an application performance monitoring agent can count it, and request-logging middleware or infrastructure can record the `500` independently. A [started response](#a-response-that-has-started-cannot-be-replaced) is also logged by the middleware itself. Decide which record is authoritative for alerting rather than expecting exactly one record across every observability system.

### The log is not exempt from data protection

The log event now contains the exception, and with it the planted connection string. Operators need enough detail to investigate the failure, but an internal log is still a data store, with its own readers, retention, and exports. Exception messages can carry credentials, connection strings, and personal data, so production systems should keep such values out of exception messages where they control them, redact what they cannot prevent, and restrict log access and retention. The planted secret in this example shows where the separation draws its line; it is not a recommendation to store secrets in logs. The tests below likewise prove that the response stays clean, not that the secret is protected end to end. [Structured Logging Without Sensitive-Data Sprawl](../../aspnetcore/structured-logging-without-sensitive-data-sprawl.md) covers those controls.

## Not Every HTTP Error Is an Exception

The exception boundary handles exceptions. Many error responses never involve one:

- A request to a route the API does not serve gets `404` from routing.
- A request with the wrong HTTP method for a route gets `405`.
- An unauthenticated request to a protected API endpoint can get `401` from an authentication challenge, and an authorization failure can produce `403`. The actual response depends on the authentication scheme and its configuration. Cookie authentication traditionally redirected to a login page; starting with ASP.NET Core 10, it [returns `401` and `403` for known API endpoints](https://learn.microsoft.com/en-us/dotnet/core/compatibility/aspnet-core/10/cookie-authentication-api-endpoints), such as minimal API endpoints that return `TypedResults` or read and write JSON, and still redirects for other endpoints.
- A minimal API request whose parameters or body cannot be bound gets `400`, or `415` for an unsupported JSON content type, when `RouteHandlerOptions.ThrowOnBadRequest` is `false`, which is its default outside `Development`. The next subsection covers what happens when it is `true`.

With `ThrowOnBadRequest` at its non-`Development` default, none of these reach `UnexpectedFailureHandler`. Without anything else in the pipeline, the missing route returns a `404` with an empty body (`MissingRouteWithoutStatusCodePagesHasNoBody`), which is the opaque experience from the opening, produced by the framework instead of by a catch block.

`UseStatusCodePages()` is the separate path. With `AddProblemDetails` registered, it writes a Problem Details body for error responses that do not have a body yet, provided the client's `Accept` header admits a supported format. In the repaired pipeline, the same missing route returns `application/problem+json` with the framework's generic `type` and the customized `traceId` (`MissingRouteWithStatusCodePagesGetsAGenericProblem`).

Qualify that coverage claim carefully:

- Status-code pages act only on a response whose status is between `400` and `599`, that has not started, and that has neither a `Content-Length` nor a `Content-Type` set. That is the check in the ASP.NET Core 10 source. A response an endpoint or component has already written, or merely labeled with a content type, is left alone, and so is a request for which status-code pages were turned off, through `IStatusCodePagesFeature` or the `[SkipStatusCodePages]` attribute on an endpoint.
- The body it writes is generic. When a Problem Details writer accepts the request, it tells the client the status and gives a reference; when none does, the plain-text fallback described earlier carries only the status code and reason phrase, with no `traceId`. Either way, it does not know whether a `404` was a missing route or something else, which is why the expected not-found result carries its own `type`.
- The tests here exercise one error that never involves an exception, the missing route, and one request that involves an exception only in `Development`, the malformed query value. The other statuses in the list above follow the same rule as far as the framework's documentation describes, but each one is produced by a different component with its own options, so test the ones your clients depend on rather than assuming all of them are covered.

The repaired pipeline therefore produces error responses in four ways, and they meet only in the contract:

```text
Exception thrown          →  UseExceptionHandler  →  UnexpectedFailureHandler  →  log once + generic 500 contract
BadHttpRequestException   →  UseExceptionHandler  →  UnexpectedFailureHandler  →  its own 4xx, generic contract
Error status, no body     →  UseStatusCodePages   →  IProblemDetailsService    →  generic contract for that status
Expected outcome          →  endpoint returns TypedResults.Problem               →  specific contract for that type
```

### The same malformed request takes two paths

The sample adds one more endpoint, `GET /shipments?page=2`, whose `int page` parameter comes from the query string. A request for `/shipments?page=abc` cannot be bound. What happens next depends on the environment, through the `RouteHandlerOptions.ThrowOnBadRequest` setting that Microsoft's [API error-handling documentation](https://learn.microsoft.com/en-us/aspnet/core/fundamentals/error-handling-api) describes:

- **Outside `Development`**, the option defaults to `false`. Minimal APIs write the `400` (or `415` for an unsupported JSON content type) directly, without throwing, so exception handlers never see it. In this pipeline, status-code pages then gives it a generic Problem Details body.
- **In `Development`**, the option defaults to `true`. The same request throws a `BadHttpRequestException`, which flows through `UseExceptionHandler` and reaches registered `IExceptionHandler` services.

That second path is a trap for a handler that treats every exception alike. The documentation notes that in ASP.NET Core 10 and earlier, such an exception becomes `500 Internal Server Error` unless the handler explicitly preserves `BadHttpRequestException.StatusCode` on both the response and the Problem Details `status`; it says ASP.NET Core 11 preserves it by default. A developer testing locally would see a server failure for a client's mistake, and a team that sets `ThrowOnBadRequest` to `true` everywhere, which the documentation describes as an option for consistent handling across environments, would ship that misclassification to production.

`UnexpectedFailureHandler` therefore checks for this one exception first and keeps its status. The theory `MalformedQueryValueIsA400InEveryEnvironment` sends the same distinctive malformed value in `Production` and in `Development`, and both return `400`, `application/problem+json`, a trace ID, and the same `type` and `title`. Neither path sets those two members itself; both come from the framework's defaults for `400`, which is why they match. Neither response has a `detail` member or echoes the malformed value, and neither path records an error-level event carrying an exception. The handler writes no `detail` because the exception's message names the parameter and repeats the value the client sent.

Not logging a client's mistake as an error is deliberate, but it is not the same as having no visibility. If you need to know how often clients send malformed requests, count them with a metric or a lower-level log event rather than inferring the rate from error logs.

## Development Is a Different Contract

`WebApplication` adds the developer exception page automatically when the environment is `Development`. Microsoft's documentation lists what that page can include: the stack trace, query string parameters, cookies, headers, and endpoint metadata. When the client does not accept HTML and `IProblemDetailsService` is registered, the ASP.NET Core 10 source of [`DeveloperExceptionPageMiddlewareImpl`](https://github.com/dotnet/aspnetcore/blob/5c766c3e858b77ef5ca18e39625b5057920c99a3/src/Middleware/Diagnostics/src/DeveloperExceptionPage/DeveloperExceptionPageMiddlewareImpl.cs#L228-L271) writes those details as Problem Details: the exception type as `title`, its message as `detail`, and an `exception` extension member with the full exception text and the request headers. The test `DevelopmentWithoutUseExceptionHandlerShowsTheException` proves less than that description, but enough: in `Development`, with the handler services registered but no `UseExceptionHandler()` in the pipeline, the response contains the planted secret.

That is a reasonable tool on a developer's machine and a serious leak anywhere else. Two practices follow:

- **Register the exception boundary unconditionally.** The developer exception page is added outside your middleware, so your `UseExceptionHandler()` handles exceptions before the page can see them. In the repaired pipeline, `Development` returns the same generic contract as production (`DevelopmentKeepsTheContractWhenTheHandlerIsRegistered`). Developers read the exception in their local logs, where it already is. If your team wants the detailed page locally, call `UseExceptionHandler()` only outside `Development`, and accept that local responses then differ from the contract clients will see. Malformed requests are a second, quieter difference between environments; [the same malformed request takes two paths](#the-same-malformed-request-takes-two-paths) shows how the handler keeps them at `400`.
- **Treat the environment name as a security setting.** `ASPNETCORE_ENVIRONMENT=Development` on a shared or public host turns on the page for every caller. In the repaired pipeline, exceptions that `UseExceptionHandler()` handles never reach the page. The exposure comes from exceptions the boundary does not handle: when `UseExceptionHandler()` is missing, or is registered below the component that throws, the exception reaches the page and its details go to the caller. The environment name also changes other defaults, such as `ThrowOnBadRequest`. Deployment configuration should set the environment explicitly and treat a change to it with the same review as any other change that affects what clients can see.

## Cancellation Is a Separate Policy

Not every exception during a request is a failure of the API. Several cancellation cases look alike in a stack trace and mean different things:

- **The request was aborted.** When an `OperationCanceledException` or `IOException` is thrown and the request's own `RequestAborted` token has been canceled, the ASP.NET Core 10 exception handler middleware does not call any `IExceptionHandler`. It writes a debug-level log entry, [defined in `DiagnosticsLoggerExtensions`](https://github.com/dotnet/aspnetcore/blob/5c766c3e858b77ef5ca18e39625b5057920c99a3/src/Middleware/Diagnostics/src/DiagnosticsLoggerExtensions.cs#L14-L15), saying the request was aborted by the client, sets the response status to `499 Client Closed Request` if the response has not started, and stops. `499` is a nonstandard code that a disconnected client never sees; it shows up in server logs and metrics. When the client really has disconnected, nobody is listening for a response, and an error-level log entry would be noise.
- **A request timeout expired.** ASP.NET Core's [request-timeout middleware](https://learn.microsoft.com/en-us/aspnet/core/performance/timeouts) also cancels `RequestAborted` when a timeout expires, but it does not abort the connection, so the client is still waiting. If the application produces no response of its own, the request-timeout middleware, not the exception handler, answers with its default `504`. An application that uses it cannot assume that a canceled `RequestAborted` token means the client left. It must also decide where `UseRequestTimeouts()` sits relative to `UseExceptionHandler()`, because that order determines which of the two sees the cancellation first and whose response the client receives; the linked documentation covers its placement rules. The sample does not register request timeouts.
- **The application gave up on a dependency.** An `HttpClient` timeout usually surfaces as a `TaskCanceledException`, a kind of cancellation exception, while a database command timeout often surfaces as a provider-specific exception instead. A dependency timeout on its own does not cancel `RequestAborted`, although a client disconnect or a request timeout can happen at the same moment. If the request is still active and its response has not started, that exception reaches `UnexpectedFailureHandler` and becomes the generic `500`, with one error-level event carrying the exception in this sample's logging pipeline. That is correct: the client is waiting and the API failed it. If your clients need to know that a dependency timed out, map that specific case deliberately, for example to `504 Gateway Timeout`; do not infer it from the exception type alone.
- **The host is shutting down.** During a graceful shutdown, the server stops accepting new requests and gives requests in flight until the host's shutdown timeout to finish. Requests still running when it expires are aborted, which cancels their `RequestAborted` token too, so they look like the first case. Code that needs to tell them apart can also check `IHostApplicationLifetime.ApplicationStopping`. Whether shutdown cancellations deserve an error log, a metric, or nothing is an operational decision, not something the error contract should guess.

The tests in this article do not exercise cancellation. The abort behavior above is described from the ASP.NET Core 10 source of [`ExceptionHandlerMiddlewareImpl`](https://github.com/dotnet/aspnetcore/blob/5c766c3e858b77ef5ca18e39625b5057920c99a3/src/Middleware/Diagnostics/src/ExceptionHandler/ExceptionHandlerMiddlewareImpl.cs#L116-L127) as of the verification date, and internals like these can change between releases. The policy to take away is that the exception type alone does not tell you which case you are in: check which token was canceled, and, where it matters, whether a request timeout fired or the application is stopping.

## A Response That Has Started Cannot Be Replaced

Everything above assumes that when the exception arrives, nothing has been sent yet. A streaming endpoint breaks that assumption. The sample's manifest endpoint writes CSV as it reads lines from the ledger:

```csharp
endpoints.MapGet("/shipments/{id}/manifest", async (
    string id,
    IShipmentLedger ledger,
    HttpContext context) =>
{
    context.Response.ContentType = "text/csv";
    await context.Response.WriteAsync("line,sku,quantity\n", context.RequestAborted);
    await context.Response.Body.FlushAsync(context.RequestAborted);

    await foreach (ManifestLine line in ledger.ReadManifestAsync(id, context.RequestAborted))
    {
        await context.Response.WriteAsync($"{line.Number},{line.Sku},{line.Quantity}\n", context.RequestAborted);
    }
});
```

The flush sends the status line and headers: `200 OK` and `text/csv`. HTTP sends the status before the body, so once it is on the wire there is no way to change it to `500`, and no way to swap the CSV for a Problem Details document. When the ledger fails after the first line, the exception handler middleware sees that the response has started (`HttpContext.Response.HasStarted` is `true`), logs that it cannot handle the exception, records the exception itself as unhandled, and rethrows it without calling any `IExceptionHandler`. This failure is therefore logged by the middleware, not by the handler, and carries no `UnexpectedRequestFailure` event or `TraceId` property. Microsoft's [server exception handling documentation](https://learn.microsoft.com/en-us/aspnet/core/fundamentals/error-handling#server-exception-handling) says that when the server catches an exception after the response headers have been sent, it closes the connection.

The test `StartedResponseCannotBeReplacedWithProblemDetails` observes the in-memory version of this through `TestServer`: the client receives `200` and `text/csv`, reading the body fails, and `UnexpectedFailureHandler` never runs. That is `TestServer`'s behavior; with Kestrel the client sees a closed connection or a reset stream, and how a given client library reports that varies. The test therefore demonstrates the application's behavior, not the exact exception a production client will observe, and it accepts any exception from the read rather than one type. It also does not inspect the bytes that arrived before the failure; the confidentiality of the normal error path is what `UnexpectedFailureKeepsInternalDetailOutOfTheBody` proves. What it does show is that the client never receives the error contract: it receives a truncated download that began as a success. A client must therefore treat `200 OK` on a streamed response as the start of the operation, not proof that it completed.

For endpoints that stream, choose the failure behavior deliberately:

- **Fail before you start.** Validate the request and open the data source before writing anything, so the common failures still produce a normal error response.
- **Buffer small responses.** If the response is small enough to build in memory, build it first and write it once. Buffering is appropriate only when response size and memory limits make it practical; large exports and long-lived streams need the next option instead.
- **Make truncation detectable.** A `Content-Length` header, an end-of-stream marker or record count, or a checksum lets a client tell a complete download from a cut-off one, and the client has to check it.
- **Report errors in the stream's own format** when the format has a place for them, such as an error event in server-sent events.

## What the Tests Prove

The appendix contains fifteen integration tests, one of them a theory that runs in two environments. Each starts a real `WebApplication` with `TestServer` in the `Production` environment unless the test says otherwise, uses a fake ledger whose failure message contains the planted secret, and uses a logging provider that captures the log events delivered to it, with their structured properties and attached exceptions. It does not capture logging scopes or telemetry outside the logging pipeline.

| Claim | Test |
| --- | --- |
| The opaque catch returns `500` with an empty body and records no error-level event carrying the exception | `OpaqueCatchReturnsA500WithNothingToQuote` |
| The verbose catch returns Problem Details that contain the planted secret and the exception type | `VerboseCatchPutsTheExceptionInsideProblemDetails` |
| The expected not-found result returns `404`, `application/problem+json`, its own `type` and `title`, and a trace ID, without running the exception boundary or recording an error-level event carrying an exception | `ExpectedNotFoundIsAResultWithAStableType` |
| An unexpected failure returns `500`, `application/problem+json`, and the generic `type`, `title`, `detail`, and a trace ID | `UnexpectedFailureReturnsTheGenericContract` |
| The body omits the planted secret, the internal host and user names, the exception type, stack frames, and the application's namespace | `UnexpectedFailureKeepsInternalDetailOutOfTheBody` |
| In the captured logging pipeline, exactly one error-level event carries the exception; it is the handler's event, its `TraceId` equals the response's `traceId`, and it records the route template | `PublicTraceIdMatchesTheOnlyErrorEvent` |
| A client that accepts only `text/html` receives `500` with an empty body, and the failure is still logged once | `HtmlOnlyClientGetsA500WithoutABodyAndOneLogEvent` |
| The same client still receives the not-found Problem Details as JSON from the `TypedResults.Problem` fallback, without the customized `traceId` | `HtmlOnlyClientStillGetsTheNotFoundProblemFromTheResultsFallback` |
| Restoring the earlier diagnostics behavior records the same failure twice | `RestoringPreviousDiagnosticsLogsTheSameFailureTwice` |
| A missing route returns `404` with an empty body when status-code pages are absent | `MissingRouteWithoutStatusCodePagesHasNoBody` |
| With status-code pages, the missing route returns generic Problem Details with a trace ID, and no error-level event carries an exception | `MissingRouteWithStatusCodePagesGetsAGenericProblem` |
| A distinctive malformed query value returns `400` with the same default `type` and `title`, no `detail`, and no echo of the value, in `Production`, where the framework writes it directly, and in `Development`, where it is thrown into the handler | `MalformedQueryValueIsA400InEveryEnvironment` |
| Through `TestServer`, a started response keeps its `200` and content type, reading its body fails, and the handler never runs | `StartedResponseCannotBeReplacedWithProblemDetails` |
| In `Development`, the registered boundary still returns the generic contract | `DevelopmentKeepsTheContractWhenTheHandlerIsRegistered` |
| In `Development` without `UseExceptionHandler()`, the response contains the planted secret | `DevelopmentWithoutUseExceptionHandlerShowsTheException` |

The status, the media type, the stable members, and the absence of internal detail are asserted separately, so a failure names which part of the contract broke. The leak checks assert the absence of specific planted values rather than comparing the whole body to a snapshot: a snapshot breaks on every harmless change, and people learn to update it without reading it.

These tests do not prove that no response can ever contain sensitive data, and they say nothing about what happens to the secret in the logs. They also do not exercise the `413` case for an oversized body, cancellation, request timeouts, or Kestrel. They prove that this boundary, for these paths, builds its body from constants and a trace ID, and that the logging claims hold for the logging pipeline the tests capture. A different endpoint that writes an exception message into a successful response, a validation message that echoes a secret the client sent, or a proxy that adds its own error page is outside what they cover.

## Client and Operator, Side by Side

The same failure, `GET /shipments/SHP-500`, as each audience now experiences it:

| | Client sees | Operator sees |
| --- | --- | --- |
| Status | `500 Internal Server Error` | The same request recorded with its final status |
| Kind of problem | `type`: `https://errors.example.com/unexpected-failure`, documented by the API as a server-side failure the client did not cause | Event `5201` `UnexpectedRequestFailure`, at error level |
| Explanation | A fixed `title` and `detail` written for people | The exception type, message, and stack trace |
| Where | Nothing beyond the URL the client called | `GET /shipments/{id}` |
| Reference | `traceId`: `0af7651916cd43dd8448eb211c80319c` | `TraceId`: `0af7651916cd43dd8448eb211c80319c`, narrowed by event ID, time, and route |
| Secret in the exception message | Absent | Present, so it should be prevented or redacted where possible, and log access and retention are controlled separately |

The client has a stable answer and something to quote. The operator has what is needed to diagnose the failure, filed under the value the client quotes.

## Continue Deeper

This article builds one small contract for a few endpoints. [Centralized Error Handling and Problem Details](../../aspnetcore/centralized-error-handling-and-problem-details.md) treats the error boundary as an application-wide design: mapping known exceptions to specific statuses, deciding what belongs in the public contract versus the internal event, separating expected governance decisions from exceptions, and reviewing the contract from the client's and the operator's side. Its companion sample includes a mapped `503` for a known dependency failure.

The log event in this article holds the full exception. [Structured Logging Without Sensitive-Data Sprawl](../../aspnetcore/structured-logging-without-sensitive-data-sprawl.md) covers what to put in such events, how to correlate them without copying request data, and why redaction is a backstop rather than a collection strategy.

### Related Work

- [RFC 9457: Problem Details for HTTP APIs](https://www.rfc-editor.org/rfc/rfc9457) defines the Problem Details members, the `application/problem+json` media type, extension members, and the security consideration against exposing implementation details such as stack dumps.
- [Handle errors in ASP.NET Core APIs](https://learn.microsoft.com/en-us/aspnet/core/fundamentals/error-handling-api), in the ASP.NET Core documentation, covers `AddProblemDetails`, the exception handler and status-code pages middleware, content negotiation for Problem Details, the developer exception page for API clients, and returning `TypedResults` for expected errors.
- [Handle errors in ASP.NET Core](https://learn.microsoft.com/en-us/aspnet/core/fundamentals/error-handling), in the ASP.NET Core documentation, describes `IExceptionHandler`, its registration and lifetime, and the `SuppressDiagnosticsCallback` option.
- [Exception diagnostics suppressed when TryHandleAsync returns true](https://learn.microsoft.com/en-us/dotnet/core/compatibility/aspnet-core/10/exception-handler-diagnostics-suppressed), in the .NET breaking-changes documentation, explains the ASP.NET Core 10 logging change and how to restore the earlier behavior.
- [Compile-time logging source generation](https://learn.microsoft.com/en-us/dotnet/core/extensions/logger-message-generator), in the .NET documentation, explains the `[LoggerMessage]` attribute used for the handler's event.

---

## The Short Answer

Give each audience its own channel. The client gets a small, documented Problem Details contract: a stable `type` it can branch on, a fixed `title` and `detail` written for people, the correct status, `application/problem+json` when the client accepts it, and a trace ID whenever the default Problem Details writer, with this sample's `CustomizeProblemDetails`, writes the response. The operator gets a structured log event with the exception, the route, and the same trace ID, which correlates the two without being proof of identity. Problem Details is only the format; what goes into it is your decision, and an exception message never should.

Return expected outcomes, such as "not found", from the endpoint as results with their own `type` when clients need to tell them apart. Let everything unexpected cross one `IExceptionHandler` that builds the response from constants, logs, and returns `true`; in ASP.NET Core 10 the middleware then stays silent, so the application's logging pipeline records an unstarted failure once, while ASP.NET Core 8 and 9 logged it a second time. Other telemetry can still record it independently. The handler shown turns every exception into `500` except `BadHttpRequestException`, which keeps its own 4xx status, because a malformed or oversized request is the client's error, and `Development` also throws binding failures into the handler that other environments answer directly. Add `UseStatusCodePages()` for error responses that never involve an exception, and test the ones your clients depend on. Register the boundary in every environment unless your team deliberately accepts different local responses, treat cancellation as its own policy, and design streaming endpoints knowing that a started response cannot be replaced. Then plant a synthetic secret and prove, in tests, that it never reaches the response body.

---

## Appendix: Complete Code

The sample has two projects: an ASP.NET Core application project and a test project. Every file below was compiled and run as shown. The code is original to this article and is offered under the MIT License, as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md).

### Environment used for verification

- .NET SDK 10.0.404, target framework `net10.0`, on Windows x64 (Windows 10.0.22631), in the default Debug configuration.
- xUnit v3 4.0.3, `Microsoft.AspNetCore.TestHost` 10.0.15, `Microsoft.NET.Test.Sdk` 18.12.0, and `xunit.runner.visualstudio` 4.0.1, each resolved at the pinned version. The command used Microsoft.Testing.Platform, which `global.json` selects for `dotnet test` on the .NET 10 SDK; the two VSTest packages remain for Visual Studio Test Explorer compatibility.
- The recorded run used SDK 10.0.404. `global.json` permits any .NET 10 SDK from feature band 10.0.100 onward rather than requiring that exact SDK.
- Warnings treated as errors, with the `latest-recommended` .NET analyzers; both projects built without warnings.
- The command `dotnet test --project Tests/ShipmentApi.Tests.csproj`, run from the folder that contains `global.json`, built both projects and reported 16 passing test cases (fifteen tests, one of them a two-case theory), with the same result on three consecutive runs.

### Project files

```text
global.json
App/ShipmentApi.csproj
App/ShipmentApi.cs
Tests/ShipmentApi.Tests.csproj
Tests/Usings.cs
Tests/TestSupport.cs
Tests/BrokenShipmentEndpoints.cs
Tests/ErrorContractTests.cs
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

`App/ShipmentApi.csproj`:

```xml
<Project Sdk="Microsoft.NET.Sdk.Web">

  <PropertyGroup>
    <TargetFramework>net10.0</TargetFramework>
    <OutputType>Library</OutputType>
    <ImplicitUsings>enable</ImplicitUsings>
    <Nullable>enable</Nullable>
    <AnalysisLevel>latest-recommended</AnalysisLevel>
    <TreatWarningsAsErrors>true</TreatWarningsAsErrors>
  </PropertyGroup>

</Project>
```

`Tests/ShipmentApi.Tests.csproj`:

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
    <PackageReference Include="Microsoft.AspNetCore.TestHost" Version="10.0.15" />
    <PackageReference Include="Microsoft.NET.Test.Sdk" Version="18.12.0" />
    <PackageReference Include="xunit.v3" Version="4.0.3" />
    <PackageReference Include="xunit.runner.visualstudio" Version="4.0.1">
      <PrivateAssets>all</PrivateAssets>
      <IncludeAssets>runtime; build; native; contentfiles; analyzers; buildtransitive</IncludeAssets>
    </PackageReference>
  </ItemGroup>

  <ItemGroup>
    <FrameworkReference Include="Microsoft.AspNetCore.App" />
    <ProjectReference Include="../App/ShipmentApi.csproj" />
  </ItemGroup>

</Project>
```

`Tests/Usings.cs`:

```csharp
global using Xunit;
```

The application project is a library here because the tests start it themselves. In a real application, `Program.cs` would register `AddPublicErrorContract()` and a real `IShipmentLedger` implementation, then build one pipeline that starts with `UseExceptionHandler()` and `UseStatusCodePages()`, followed by the application's other middleware and `MapShipments()`. Where authentication, CORS, forwarded headers, or rate limiting belong depends on your application.

### Application code

`App/ShipmentApi.cs`:

```csharp
using System.Diagnostics;
using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Http.HttpResults;
using Microsoft.AspNetCore.Mvc;

namespace ShipmentApi;

public sealed record Shipment(string Id, string Status);

public sealed record ManifestLine(int Number, string Sku, int Quantity);

public interface IShipmentLedger
{
    Task<Shipment?> FindAsync(string id, CancellationToken cancellationToken);

    Task<IReadOnlyList<Shipment>> ListAsync(int page, CancellationToken cancellationToken);

    IAsyncEnumerable<ManifestLine> ReadManifestAsync(string id, CancellationToken cancellationToken);
}

// The public error contract. Clients branch on Type; Title and Detail are for people.
public static class ShipmentProblems
{
    public const string NotFoundType = "https://errors.example.com/shipment-not-found";
    public const string NotFoundTitle = "Shipment not found.";
    public const string NotFoundDetail = "No shipment with the requested ID was found.";

    public const string UnexpectedType = "https://errors.example.com/unexpected-failure";
    public const string UnexpectedTitle = "The request could not be completed.";
    public const string UnexpectedDetail = "An unexpected error occurred. Quote the traceId value when you contact support.";

    public static ProblemHttpResult NotFound() =>
        TypedResults.Problem(
            statusCode: StatusCodes.Status404NotFound,
            type: NotFoundType,
            title: NotFoundTitle,
            detail: NotFoundDetail);

    public static ProblemDetails Unexpected() =>
        new()
        {
            Status = StatusCodes.Status500InternalServerError,
            Type = UnexpectedType,
            Title = UnexpectedTitle,
            Detail = UnexpectedDetail,
        };
}

// One value for the response body and the log event, so the two cannot drift apart.
public static class PublicTraceId
{
    public static string For(HttpContext httpContext) =>
        Activity.Current?.TraceId.ToHexString() ?? httpContext.TraceIdentifier;
}

// Handles what the endpoints did not anticipate: logs it once and returns the generic contract.
// A recognized bad request that reaches it keeps its own 4xx status instead.
public sealed partial class UnexpectedFailureHandler(
    IProblemDetailsService problemDetailsService,
    ILogger<UnexpectedFailureHandler> logger) : IExceptionHandler
{
    public const int UnexpectedFailureEventId = 5201;

    public async ValueTask<bool> TryHandleAsync(
        HttpContext httpContext,
        Exception exception,
        CancellationToken cancellationToken)
    {
        if (exception is BadHttpRequestException badRequest)
        {
            // A request the server or framework rejected: for example, a body read past the server's
            // size limit (413) or, when ThrowOnBadRequest is true, a minimal API binding failure.
            // Keep its own 4xx status; it is not a 500.
            httpContext.Response.StatusCode = badRequest.StatusCode;
            await problemDetailsService.TryWriteAsync(new ProblemDetailsContext
            {
                HttpContext = httpContext,
                ProblemDetails = new ProblemDetails { Status = badRequest.StatusCode },
            });
            return true;
        }

        string traceId = PublicTraceId.For(httpContext);
        string routeTemplate =
            (httpContext.Features.Get<IExceptionHandlerFeature>()?.Endpoint as RouteEndpoint)?.RoutePattern.RawText
            ?? "(no endpoint)";

        LogUnexpectedFailure(logger, exception, httpContext.Request.Method, routeTemplate, traceId);

        httpContext.Response.StatusCode = StatusCodes.Status500InternalServerError;
        await problemDetailsService.TryWriteAsync(new ProblemDetailsContext
        {
            HttpContext = httpContext,
            ProblemDetails = ShipmentProblems.Unexpected(),
        });

        // Handled even if no writer accepted the client's Accept header. Returning false would replace
        // this contract with the framework's default 500, or, for that client, log the failure again.
        return true;
    }

    [LoggerMessage(
        EventId = UnexpectedFailureEventId,
        EventName = "UnexpectedRequestFailure",
        Level = LogLevel.Error,
        Message = "Unexpected failure in {Method} {RouteTemplate}. TraceId: {TraceId}")]
    private static partial void LogUnexpectedFailure(
        ILogger logger,
        Exception exception,
        string method,
        string routeTemplate,
        string traceId);
}

public static class ShipmentEndpoints
{
    public static IServiceCollection AddPublicErrorContract(this IServiceCollection services)
    {
        services.AddProblemDetails(options =>
            options.CustomizeProblemDetails = context =>
                context.ProblemDetails.Extensions["traceId"] = PublicTraceId.For(context.HttpContext));
        services.AddExceptionHandler<UnexpectedFailureHandler>();
        return services;
    }

    public static IEndpointRouteBuilder MapShipments(this IEndpointRouteBuilder endpoints)
    {
        // Lists shipments one page at a time. "?page=abc" is a malformed request, not a server failure.
        endpoints.MapGet("/shipments", async (int page, IShipmentLedger ledger, CancellationToken cancellationToken) =>
            TypedResults.Ok(await ledger.ListAsync(page, cancellationToken)));

        endpoints.MapGet("/shipments/{id}", async Task<Results<Ok<Shipment>, ProblemHttpResult>> (
            string id,
            IShipmentLedger ledger,
            CancellationToken cancellationToken) =>
        {
            Shipment? shipment = await ledger.FindAsync(id, cancellationToken);

            if (shipment is null)
            {
                return ShipmentProblems.NotFound();   // expected outcome: a result, not an exception
            }

            return TypedResults.Ok(shipment);
        })
        .ProducesProblem(StatusCodes.Status404NotFound);   // the result type alone does not say which status

        // Streams a CSV manifest. Once the first line is flushed, the status and headers are committed.
        endpoints.MapGet("/shipments/{id}/manifest", async (
            string id,
            IShipmentLedger ledger,
            HttpContext context) =>
        {
            context.Response.ContentType = "text/csv";
            await context.Response.WriteAsync("line,sku,quantity\n", context.RequestAborted);
            await context.Response.Body.FlushAsync(context.RequestAborted);

            await foreach (ManifestLine line in ledger.ReadManifestAsync(id, context.RequestAborted))
            {
                await context.Response.WriteAsync($"{line.Number},{line.Sku},{line.Quantity}\n", context.RequestAborted);
            }
        });

        return endpoints;
    }
}
```

### Test support

The broken endpoints live in the test project because they exist only to be compared with the repaired one.

`Tests/TestSupport.cs`:

```csharp
using System.Collections.Concurrent;
using System.Runtime.CompilerServices;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using ShipmentApi;

namespace ShipmentApi.Tests;

public sealed class FakeShipmentLedger : IShipmentLedger
{
    public const string MissingId = "SHP-404";
    public const string FailingId = "SHP-500";

    // Synthetic. It stands for anything internal that must never reach a client.
    // Letters, digits, and hyphens only, so JSON encoding cannot hide it from a substring check.
    public const string PlantedSecret = "SYNTHETIC-ledger-secret-0000";

    public static string InternalFailureMessage { get; } =
        $"Ledger query failed on Server=ledger-db-07.internal.example;User Id=svc_shipping;Password={PlantedSecret}";

    public Task<Shipment?> FindAsync(string id, CancellationToken cancellationToken) =>
        id switch
        {
            MissingId => Task.FromResult<Shipment?>(null),
            FailingId => Task.FromException<Shipment?>(new InvalidOperationException(InternalFailureMessage)),
            _ => Task.FromResult<Shipment?>(new Shipment(id, "In transit")),
        };

    public Task<IReadOnlyList<Shipment>> ListAsync(int page, CancellationToken cancellationToken) =>
        Task.FromResult<IReadOnlyList<Shipment>>([new Shipment("SHP-1", "In transit")]);

    public async IAsyncEnumerable<ManifestLine> ReadManifestAsync(
        string id,
        [EnumeratorCancellation] CancellationToken cancellationToken)
    {
        yield return new ManifestLine(1, "SKU-1001", 2);
        await Task.Yield();
        throw new InvalidOperationException(InternalFailureMessage);
    }
}

public sealed record CapturedLog(
    string Category,
    LogLevel Level,
    EventId EventId,
    Exception? Exception,
    IReadOnlyDictionary<string, object?> Properties);

// Records every log event, including its structured properties, for assertions.
public sealed class CapturingLoggerProvider : ILoggerProvider
{
    private readonly ConcurrentQueue<CapturedLog> _entries = new();

    public IReadOnlyList<CapturedLog> Entries => [.. _entries];

    public ILogger CreateLogger(string categoryName) => new CapturingLogger(categoryName, _entries);

    public void Dispose()
    {
    }

    private sealed class CapturingLogger(string category, ConcurrentQueue<CapturedLog> entries) : ILogger
    {
        public IDisposable? BeginScope<TState>(TState state)
            where TState : notnull => null;

        public bool IsEnabled(LogLevel logLevel) => true;

        public void Log<TState>(
            LogLevel logLevel,
            EventId eventId,
            TState state,
            Exception? exception,
            Func<TState, Exception?, string> formatter)
        {
            var properties = new Dictionary<string, object?>(StringComparer.Ordinal);

            if (state is IEnumerable<KeyValuePair<string, object?>> values)
            {
                foreach (KeyValuePair<string, object?> value in values)
                {
                    properties[value.Key] = value.Value;
                }
            }

            entries.Enqueue(new CapturedLog(category, logLevel, eventId, exception, properties));
        }
    }
}

public static class TestApp
{
    public static async Task<WebApplication> StartAsync(
        Action<WebApplication> configurePipeline,
        string environmentName = "Production")
    {
        var builder = WebApplication.CreateBuilder(
            new WebApplicationOptions { EnvironmentName = environmentName });

        builder.WebHost.UseTestServer();

        var logs = new CapturingLoggerProvider();
        builder.Logging.ClearProviders();
        builder.Logging.SetMinimumLevel(LogLevel.Trace);
        builder.Logging.AddProvider(logs);

        builder.Services.AddSingleton(logs);
        builder.Services.AddSingleton<IShipmentLedger, FakeShipmentLedger>();

        // Always registered. Only the pipeline a test passes in decides whether UseExceptionHandler runs.
        builder.Services.AddPublicErrorContract();

        WebApplication app = builder.Build();
        configurePipeline(app);

        await app.StartAsync();
        return app;
    }

    public static IReadOnlyList<CapturedLog> Logs(this WebApplication app) =>
        app.Services.GetRequiredService<CapturingLoggerProvider>().Entries;

    public static IReadOnlyList<CapturedLog> ErrorLogsWithExceptions(this WebApplication app) =>
        [.. app.Logs().Where(static entry => entry.Level >= LogLevel.Error && entry.Exception is not null)];
}
```

`Tests/BrokenShipmentEndpoints.cs`:

```csharp
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using ShipmentApi;

namespace ShipmentApi.Tests;

// Deliberately broken versions of GET /shipments/{id}, kept in the test project for comparison.
public static class BrokenShipmentEndpoints
{
#pragma warning disable CA1031 // Deliberately broken: each catches every exception.

    // Broken 1: the client gets a bare 500, and nobody can find out what happened.
    public static IEndpointRouteBuilder MapShipmentsWithOpaqueCatch(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/shipments/{id}", async (string id, IShipmentLedger ledger, CancellationToken cancellationToken) =>
        {
            try
            {
                Shipment? shipment = await ledger.FindAsync(id, cancellationToken);
                return shipment is null ? Results.NotFound() : Results.Ok(shipment);
            }
            catch (Exception)
            {
                return Results.StatusCode(StatusCodes.Status500InternalServerError);
            }
        });

        return endpoints;
    }

    // Broken 2: the client gets Problem Details, with the exception inside it.
    public static IEndpointRouteBuilder MapShipmentsWithVerboseCatch(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/shipments/{id}", async (string id, IShipmentLedger ledger, CancellationToken cancellationToken) =>
        {
            try
            {
                Shipment? shipment = await ledger.FindAsync(id, cancellationToken);
                return shipment is null ? Results.NotFound() : Results.Ok(shipment);
            }
            catch (Exception ex)
            {
                return Results.Problem(detail: ex.ToString(), statusCode: StatusCodes.Status500InternalServerError);
            }
        });

        return endpoints;
    }

#pragma warning restore CA1031
}
```

### Tests

`Tests/ErrorContractTests.cs`:

```csharp
using System.Net;
using System.Text.Json;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.Logging;
using ShipmentApi;

namespace ShipmentApi.Tests;

public sealed class ErrorContractTests
{
    private const string ProblemJson = "application/problem+json";

    // A distinctive malformed value, so the test can prove the response does not echo it.
    private const string MalformedPage = "SYNTHETIC-not-a-number";

    // The repaired pipeline: one exception boundary, plus a separate path for empty error responses.
    private static void RepairedPipeline(WebApplication app)
    {
        app.UseExceptionHandler();
        app.UseStatusCodePages();
        app.MapShipments();
    }

    [Fact]
    public async Task OpaqueCatchReturnsA500WithNothingToQuote()
    {
        await using WebApplication app = await TestApp.StartAsync(static app => app.MapShipmentsWithOpaqueCatch());

        HttpResponseMessage response = await app.GetTestClient().GetAsync(
            $"/shipments/{FakeShipmentLedger.FailingId}", TestContext.Current.CancellationToken);

        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
        Assert.Empty(await response.Content.ReadAsByteArrayAsync(TestContext.Current.CancellationToken));
        Assert.Empty(app.ErrorLogsWithExceptions());
    }

    [Fact]
    public async Task VerboseCatchPutsTheExceptionInsideProblemDetails()
    {
        await using WebApplication app = await TestApp.StartAsync(static app => app.MapShipmentsWithVerboseCatch());

        HttpResponseMessage response = await app.GetTestClient().GetAsync(
            $"/shipments/{FakeShipmentLedger.FailingId}", TestContext.Current.CancellationToken);
        string body = await response.Content.ReadAsStringAsync(TestContext.Current.CancellationToken);

        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
        Assert.Equal(ProblemJson, response.Content.Headers.ContentType?.MediaType);
        Assert.Contains(FakeShipmentLedger.PlantedSecret, body, StringComparison.Ordinal);
        Assert.Contains(nameof(InvalidOperationException), body, StringComparison.Ordinal);
    }

    [Fact]
    public async Task ExpectedNotFoundIsAResultWithAStableType()
    {
        await using WebApplication app = await TestApp.StartAsync(RepairedPipeline);

        HttpResponseMessage response = await app.GetTestClient().GetAsync(
            $"/shipments/{FakeShipmentLedger.MissingId}", TestContext.Current.CancellationToken);
        using JsonDocument problem = await ReadJsonAsync(response);

        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
        Assert.Equal(ProblemJson, response.Content.Headers.ContentType?.MediaType);
        Assert.Equal(404, problem.RootElement.GetProperty("status").GetInt32());
        Assert.Equal(ShipmentProblems.NotFoundType, problem.RootElement.GetProperty("type").GetString());
        Assert.Equal(ShipmentProblems.NotFoundTitle, problem.RootElement.GetProperty("title").GetString());
        Assert.False(string.IsNullOrWhiteSpace(problem.RootElement.GetProperty("traceId").GetString()));

        // No exception was thrown, so the exception boundary never ran and nothing was logged as an error.
        Assert.DoesNotContain(app.Logs(), static entry => entry.Category == typeof(UnexpectedFailureHandler).FullName);
        Assert.Empty(app.ErrorLogsWithExceptions());
    }

    [Fact]
    public async Task UnexpectedFailureReturnsTheGenericContract()
    {
        await using WebApplication app = await TestApp.StartAsync(RepairedPipeline);

        HttpResponseMessage response = await app.GetTestClient().GetAsync(
            $"/shipments/{FakeShipmentLedger.FailingId}", TestContext.Current.CancellationToken);
        using JsonDocument problem = await ReadJsonAsync(response);

        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
        Assert.Equal(ProblemJson, response.Content.Headers.ContentType?.MediaType);
        Assert.Equal(500, problem.RootElement.GetProperty("status").GetInt32());
        Assert.Equal(ShipmentProblems.UnexpectedType, problem.RootElement.GetProperty("type").GetString());
        Assert.Equal(ShipmentProblems.UnexpectedTitle, problem.RootElement.GetProperty("title").GetString());
        Assert.Equal(ShipmentProblems.UnexpectedDetail, problem.RootElement.GetProperty("detail").GetString());
        Assert.False(string.IsNullOrWhiteSpace(problem.RootElement.GetProperty("traceId").GetString()));
    }

    [Fact]
    public async Task UnexpectedFailureKeepsInternalDetailOutOfTheBody()
    {
        await using WebApplication app = await TestApp.StartAsync(RepairedPipeline);

        HttpResponseMessage response = await app.GetTestClient().GetAsync(
            $"/shipments/{FakeShipmentLedger.FailingId}", TestContext.Current.CancellationToken);
        string body = await response.Content.ReadAsStringAsync(TestContext.Current.CancellationToken);

        Assert.DoesNotContain(FakeShipmentLedger.PlantedSecret, body, StringComparison.OrdinalIgnoreCase);
        Assert.DoesNotContain("ledger-db-07", body, StringComparison.OrdinalIgnoreCase);
        Assert.DoesNotContain("svc_shipping", body, StringComparison.OrdinalIgnoreCase);
        Assert.DoesNotContain(nameof(InvalidOperationException), body, StringComparison.Ordinal);
        Assert.DoesNotContain("   at ", body, StringComparison.Ordinal);   // no stack frames
        Assert.DoesNotContain(typeof(UnexpectedFailureHandler).Namespace!, body, StringComparison.Ordinal);
    }

    [Fact]
    public async Task PublicTraceIdMatchesTheOnlyErrorEvent()
    {
        await using WebApplication app = await TestApp.StartAsync(RepairedPipeline);

        HttpResponseMessage response = await app.GetTestClient().GetAsync(
            $"/shipments/{FakeShipmentLedger.FailingId}", TestContext.Current.CancellationToken);
        using JsonDocument problem = await ReadJsonAsync(response);
        string? publicTraceId = problem.RootElement.GetProperty("traceId").GetString();

        CapturedLog logged = Assert.Single(app.ErrorLogsWithExceptions());
        Assert.Equal(typeof(UnexpectedFailureHandler).FullName, logged.Category);
        Assert.Equal(UnexpectedFailureHandler.UnexpectedFailureEventId, logged.EventId.Id);
        Assert.Equal(publicTraceId, logged.Properties["TraceId"]?.ToString());
        Assert.Equal("/shipments/{id}", logged.Properties["RouteTemplate"]?.ToString());
        Assert.Equal(FakeShipmentLedger.InternalFailureMessage, logged.Exception?.Message);
    }

    [Fact]
    public async Task HtmlOnlyClientGetsA500WithoutABodyAndOneLogEvent()
    {
        await using WebApplication app = await TestApp.StartAsync(RepairedPipeline);

        using var request = new HttpRequestMessage(HttpMethod.Get, $"/shipments/{FakeShipmentLedger.FailingId}");
        request.Headers.Accept.ParseAdd("text/html");
        HttpResponseMessage response = await app.GetTestClient().SendAsync(request, TestContext.Current.CancellationToken);

        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
        Assert.Empty(await response.Content.ReadAsByteArrayAsync(TestContext.Current.CancellationToken));
        CapturedLog logged = Assert.Single(app.ErrorLogsWithExceptions());
        Assert.Equal(typeof(UnexpectedFailureHandler).FullName, logged.Category);
    }

    [Fact]
    public async Task HtmlOnlyClientStillGetsTheNotFoundProblemFromTheResultsFallback()
    {
        await using WebApplication app = await TestApp.StartAsync(RepairedPipeline);

        using var request = new HttpRequestMessage(HttpMethod.Get, $"/shipments/{FakeShipmentLedger.MissingId}");
        request.Headers.Accept.ParseAdd("text/html");
        HttpResponseMessage response = await app.GetTestClient().SendAsync(request, TestContext.Current.CancellationToken);
        using JsonDocument problem = await ReadJsonAsync(response);

        // TypedResults.Problem writes JSON itself when no IProblemDetailsWriter accepts the request,
        // so CustomizeProblemDetails never runs and the trace ID is missing.
        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
        Assert.Equal(ProblemJson, response.Content.Headers.ContentType?.MediaType);
        Assert.Equal(ShipmentProblems.NotFoundType, problem.RootElement.GetProperty("type").GetString());
        Assert.False(problem.RootElement.TryGetProperty("traceId", out _));
    }

    [Fact]
    public async Task RestoringPreviousDiagnosticsLogsTheSameFailureTwice()
    {
        // ASP.NET Core 8 and 9 behavior: the middleware also logs exceptions an IExceptionHandler handled.
        await using WebApplication app = await TestApp.StartAsync(static app =>
        {
            app.UseExceptionHandler(new ExceptionHandlerOptions { SuppressDiagnosticsCallback = static _ => false });
            app.UseStatusCodePages();
            app.MapShipments();
        });

        HttpResponseMessage response = await app.GetTestClient().GetAsync(
            $"/shipments/{FakeShipmentLedger.FailingId}", TestContext.Current.CancellationToken);

        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
        IReadOnlyList<CapturedLog> errors = app.ErrorLogsWithExceptions();
        Assert.Equal(2, errors.Count);
        Assert.Contains(errors, static entry => entry.Category == typeof(UnexpectedFailureHandler).FullName);
        Assert.Contains(errors, static entry => entry.Category.StartsWith("Microsoft.AspNetCore.Diagnostics", StringComparison.Ordinal));
    }

    [Fact]
    public async Task MissingRouteWithoutStatusCodePagesHasNoBody()
    {
        await using WebApplication app = await TestApp.StartAsync(static app =>
        {
            app.UseExceptionHandler();
            app.MapShipments();
        });

        HttpResponseMessage response = await app.GetTestClient().GetAsync(
            "/shipment/SHP-1", TestContext.Current.CancellationToken);

        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
        Assert.Empty(await response.Content.ReadAsByteArrayAsync(TestContext.Current.CancellationToken));
        Assert.Empty(app.ErrorLogsWithExceptions());
    }

    [Fact]
    public async Task MissingRouteWithStatusCodePagesGetsAGenericProblem()
    {
        await using WebApplication app = await TestApp.StartAsync(RepairedPipeline);

        HttpResponseMessage response = await app.GetTestClient().GetAsync(
            "/shipment/SHP-1", TestContext.Current.CancellationToken);
        using JsonDocument problem = await ReadJsonAsync(response);

        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
        Assert.Equal(ProblemJson, response.Content.Headers.ContentType?.MediaType);
        Assert.NotEqual(ShipmentProblems.NotFoundType, problem.RootElement.GetProperty("type").GetString());
        Assert.False(string.IsNullOrWhiteSpace(problem.RootElement.GetProperty("traceId").GetString()));
        Assert.Empty(app.ErrorLogsWithExceptions());
    }

    [Theory]
    [InlineData("Production")]
    [InlineData("Development")]
    public async Task MalformedQueryValueIsA400InEveryEnvironment(string environmentName)
    {
        // Production writes the 400 directly; Development throws BadHttpRequestException into the handler.
        await using WebApplication app = await TestApp.StartAsync(RepairedPipeline, environmentName);

        HttpResponseMessage response = await app.GetTestClient().GetAsync(
            $"/shipments?page={MalformedPage}", TestContext.Current.CancellationToken);
        using JsonDocument problem = await ReadJsonAsync(response);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Equal(ProblemJson, response.Content.Headers.ContentType?.MediaType);
        Assert.Equal(400, problem.RootElement.GetProperty("status").GetInt32());

        // Both paths leave type and title to the framework's defaults for 400 and write no detail.
        // The exact type URI is the .NET 10 default; a later framework release could change it.
        Assert.Equal("https://tools.ietf.org/html/rfc9110#section-15.5.1", problem.RootElement.GetProperty("type").GetString());
        Assert.Equal("Bad Request", problem.RootElement.GetProperty("title").GetString());
        Assert.False(problem.RootElement.TryGetProperty("detail", out _));
        Assert.DoesNotContain(MalformedPage, problem.RootElement.GetRawText(), StringComparison.Ordinal);
        Assert.False(string.IsNullOrWhiteSpace(problem.RootElement.GetProperty("traceId").GetString()));
        Assert.Empty(app.ErrorLogsWithExceptions());
    }

    [Fact]
    public async Task StartedResponseCannotBeReplacedWithProblemDetails()
    {
        await using WebApplication app = await TestApp.StartAsync(RepairedPipeline);

        HttpResponseMessage response = await app.GetTestClient().GetAsync(
            "/shipments/SHP-1/manifest",
            HttpCompletionOption.ResponseHeadersRead,
            TestContext.Current.CancellationToken);

        // The status and content type were committed before the failure.
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.Equal("text/csv", response.Content.Headers.ContentType?.MediaType);

        // The body is cut off instead of being replaced, and the exception handler service never ran.
        await Assert.ThrowsAnyAsync<Exception>(
            () => response.Content.ReadAsStringAsync(TestContext.Current.CancellationToken));
        Assert.DoesNotContain(app.Logs(), static entry => entry.Category == typeof(UnexpectedFailureHandler).FullName);
    }

    [Fact]
    public async Task DevelopmentKeepsTheContractWhenTheHandlerIsRegistered()
    {
        await using WebApplication app = await TestApp.StartAsync(RepairedPipeline, environmentName: "Development");

        HttpResponseMessage response = await app.GetTestClient().GetAsync(
            $"/shipments/{FakeShipmentLedger.FailingId}", TestContext.Current.CancellationToken);
        string body = await response.Content.ReadAsStringAsync(TestContext.Current.CancellationToken);

        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
        Assert.Contains(ShipmentProblems.UnexpectedType, body, StringComparison.Ordinal);
        Assert.DoesNotContain(FakeShipmentLedger.PlantedSecret, body, StringComparison.Ordinal);
    }

    [Fact]
    public async Task DevelopmentWithoutUseExceptionHandlerShowsTheException()
    {
        await using WebApplication app = await TestApp.StartAsync(
            static app => app.MapShipments(),
            environmentName: "Development");

        HttpResponseMessage response = await app.GetTestClient().GetAsync(
            $"/shipments/{FakeShipmentLedger.FailingId}", TestContext.Current.CancellationToken);
        string body = await response.Content.ReadAsStringAsync(TestContext.Current.CancellationToken);

        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
        Assert.Contains(FakeShipmentLedger.PlantedSecret, body, StringComparison.Ordinal);
    }

    private static async Task<JsonDocument> ReadJsonAsync(HttpResponseMessage response)
    {
        Stream body = await response.Content.ReadAsStreamAsync(TestContext.Current.CancellationToken);
        return await JsonDocument.ParseAsync(body, cancellationToken: TestContext.Current.CancellationToken);
    }
}
```
