---
title: Stop Logging Entire Request Objects to Debug One Failure
description: Replace a request-object log dump with a few allowlisted properties, a stable template and a narrow scope, and test that a planted secret stays out.
author: Christopher D. Cavell
published: "2026-12-13"
summary: A developer investigating one rejected request adds a log line that dumps the whole request object, and the logs start collecting a delivery token, an email address, free-text notes and hundreds of column names. Start from the diagnostic question instead. Pick the few properties that answer it, log values you control rather than the client's text, give the event a stable template and event ID, and put repeated context in a narrow scope. Structured properties make the event queryable, but they do not make the values safe, and identifiers and exception messages can still carry sensitive data. Decide which handler owns the exception, choose the level from what an operator must do, keep properties small and their cardinality deliberate, and treat redaction as a backstop. Then plant a synthetic secret in a test and show that this path's captured log records do not contain it, without claiming that the test detects every leak.
feed: true
x_post: Debugging one failure? Log the few properties that answer why. Structure makes a log queryable, not safe.
x_hashtags:
  - DotNet
  - AspNetCore
x_question: "What is the strangest thing you have found in a log?"
---

# Stop Logging Entire Request Objects to Debug One Failure

**Pattern classification:** General learning material

**Difficulty:** Beginner to intermediate

**Prerequisites:** Comfortable reading basic C# and ASP.NET Core minimal API code, and calling `ILogger`. Message templates, structured properties, event IDs, log scopes, the `[LoggerMessage]` source generator, and capturing log records in a test with `FakeLogger` are introduced in the article. No AsiBackbone package or prior Learning material is required.

**Sample scope:** The logging APIs used here (`ILogger`, message templates, `BeginScope` through `LoggerMessage.DefineScope`, and `[LoggerMessage]`) are part of `Microsoft.Extensions.Logging` and are available in .NET 6 and later; `[LoggerMessage]`, introduced in .NET 6, is the newest of them. The complete sample as printed targets .NET 10, uses newer C# features such as collection expressions, and captures log records with `FakeLogger` from the `Microsoft.Extensions.Diagnostics.Testing` package. The rendered JSON shown in the article comes from one provider, the console's JSON formatter, and is an illustration, not a format the tests assert; other providers store the same properties differently. The export API, its account, its request payload, and every name, address, token, and identifier in it are fictional. Authentication and authorization are omitted, and the account ID is taken from the route only to keep the sample short. Input validation is limited to what the logging example needs: an omitted, null, or empty column list is rejected, and a missing format is logged as `unsupported`, but other required fields and the dates' bounds are not validated.

**Verification:** The application code, project files, and eleven test methods in the [appendix](#appendix-complete-code), three of them theories, were compiled and run on .NET 10 on December 13, 2026, and all nineteen test cases passed on three consecutive runs; the appendix records the [environment and command](#environment-used-for-verification). Each behavior the article attributes to a named test is pinned by that test. Statements attributed to Microsoft's documentation reflect that documentation as of December 13, 2026, and were not otherwise tested.

**License:** Original prose is licensed under [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/), and original code examples are additionally offered under the [MIT License](https://opensource.org/license/mit), as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md). Third-party material, where identified, remains under its original license.

**What this article covers:** one debugging question and the request dump added to answer it; which fields the dump collected and why each is a problem; why serializing the request into a named property is still a dump; choosing an allowlist of properties from the question; logging values you control instead of the client's text; a stable message template and event identity with `[LoggerMessage]`; a narrow scope for repeated context; querying the event by its properties; why structured values are not automatically safe, including identifiers; one owner for the exception; the level; size and cardinality; redaction as a backstop; and tests that plant a synthetic credential and show it stays out of this path's captured records, along with what those tests cannot prove.

**In plain terms:** think of a mechanic diagnosing a car that will not start. They note the battery voltage, the error code, and the mileage. They do not photocopy everything in the glove box in case it helps, because the glove box holds the owner's registration, receipts, and a spare key, and the copy then has to be stored, shared, and eventually shredded. The note answers the question; the photocopy creates a new problem.

## One Question, One Dump

A support ticket arrives: account 1042 says its scheduled exports keep being rejected, and nobody can tell why. The export endpoint returns `422 Unprocessable Entity`, but the logs show only that a request to `/accounts/1042/exports` finished with `422`.

So a developer adds one line where the request is rejected, to see everything the client sent. **Do not copy this line, or the serialized-request example later in this section.** Both deliberately log sensitive request content so that the tests can show the failure.

```csharp
logger.LogWarning($"Export rejected for account {accountId}: {reason}. Request: {request}");
```

`request` is a C# record, and its compiler-generated `ToString()` prints the names and values of the properties shown here. The next rejected export produces this message. The payload is fictional, and the token is a synthetic sentinel planted for the tests:

```text
Export rejected for account 1042: TooManyColumns. Request: ExportRequest { Format = xlsx,
From = 01/01/2026, To = 01/30/2026, Columns = System.Collections.Generic.List`1[System.String],
NotifyEmail = pat.fictional@example.com, DeliveryToken = SYNTHETIC-delivery-token-0000,
Notes = Pat called from 555-0100 about the audit }
```

(The line breaks are added for the page, and the dates are formatted with the current culture.) The question is answered: `TooManyColumns`. But the log now holds much more than the answer.

### What the dump collected

| Field | What it is | Why it should not be in this event |
| --- | --- | --- |
| `DeliveryToken` | A credential the client supplies so the export can be delivered to its storage | Anyone who can read the logs may be able to use it, depending on its scope and validity. Logs are copied to collectors, indexes, backups, and support exports, each with its own readers. |
| `NotifyEmail` | Where to send the completion notice | Personal data. It plays no part in why the export was rejected. |
| `Notes` | Free text a person typed | Nobody reviewed what it contains. Here it contains a name and a phone number. |
| `Columns` | The requested columns, 400 of them in this request | Here it printed only as a type name, but the next "fix" serializes it, and then the event's size depends on what the client sent. |
| `Format` | The requested format | Client-controlled text. When it is invalid, it is whatever the client typed. |

Two further problems are invisible in a single example. First, the event's contents are decided by the `ExportRequest` type rather than by the person who wrote the log line: while the generated `ToString()` stays in use, a public property added next quarter enters the message without anyone reviewing it as a logging decision. Second, with this `LogWarning(string)` call, ordinary string interpolation formats the text before the logging pipeline sees it, so the event has no separate properties for the account, the reason, or the request. `InterpolatedDumpFlattensTheRequestIntoText` shows that the only structured property on the captured record is `{OriginalFormat}`, whose value is the already-formatted string, and that the planted token, email, and notes are in it. The event's category, level, and timestamp remain searchable, but unless a downstream system parses the message, the request fields can be searched only as text.

### Serializing it into a named property is still a dump

The next attempt looks structured:

```csharp
logger.LogWarning(
    "Export rejected for account {AccountId}: {RejectionReason}. Request: {Request}",
    accountId,
    reason,
    JsonSerializer.Serialize(request));
```

This is an improvement in shape. `RejectionReason` is now a separate property that a consumer can filter on without parsing text, as `SerializedPropertyIsQueryableButCarriesEverything` shows. But `Request` is a single property holding the whole serialized payload: in that test it contains the token, the email, the notes, and the column names up to the 400th, and it is more than 5,000 characters long. The JSON has a structure, but the logging pipeline sees one opaque string. A property-level redaction mechanism, for example, cannot classify `DeliveryToken` inside that opaque string; it sees only the outer `Request` value, unless the application classifies or transforms that value as a whole.

**Structured logging is about the event's shape. It says nothing about whether the values should have been collected.**

## Start From the Question

Instead of asking what the request contains, ask what the operator needs to decide. The ticket's question is: *why was this account's export rejected?* An operator answering it needs to know:

| Decision the operator makes | Property | Shape and cardinality |
| --- | --- | --- |
| Which rule rejected it, and is that rule behaving correctly? | `RejectionReason` | Small; a fixed set of five values |
| Was the requested format one we support? | `Format` | Small; a fixed set of four logged values (three formats or `unsupported`) |
| Was the date range the problem? | `RangeDays` | A small integer with no application-defined cap; widely separated dates can give many distinct values |
| Were there too many columns? | `ColumnCount` | A small integer with no application-defined cap; distinct values grow with input |
| Which account, and which attempt, is this? | `AccountId`, `ExportRequestId` (in a scope) | Small representations; high-cardinality identifiers |

Nothing in the table needs the token, the email, the notes, or the column names. The column *count* answers the question that the column *list* was being used for.

This is an **allowlist**: the application explicitly selects the properties named here rather than logging the request object, and adding a field to the request type does not add it to the event's application properties until someone decides it should. The opposite approach, logging everything and removing known-sensitive fields, is a denylist; it fails open, because the field nobody thought of is logged by default.

## The Repaired Event

The event is declared once, with the `[LoggerMessage]` source generator:

```csharp
[LoggerMessage(
    EventId = ExportRejectedEventId,
    EventName = "ExportRejected",
    Level = LogLevel.Information,
    Message = "Export rejected: {RejectionReason} (format {Format}, {RangeDays} days, {ColumnCount} columns)")]
public static partial void ExportRejected(
    ILogger logger,
    ExportRejectionReason rejectionReason,
    string format,
    int rangeDays,
    int columnCount);
```

The method's parameters are the event's allowlist of application properties, and its signature is the first place a reviewer looks to see which application properties this event method accepts. (The captured record also carries the template and active scopes, and a log record can additionally carry an attached exception or provider-added metadata; those are covered below.) There is no parameter of type `ExportRequest`, so the request cannot be passed in directly, and adding a property means changing a signature that code review will see. The signature constrains the event's shape, not the safety of its values: someone could still pass serialized request data through the existing `format` parameter, so each parameter must still be given an approved value.

For the event, the endpoint computes three of the allowlisted values, and the policy supplies the fourth, the rejection reason:

```csharp
string format = ExportPolicy.FormatForLogging(request.Format);
int rangeDays = ExportPolicy.RangeDays(request);
int columnCount = ExportPolicy.ColumnCount(request);

ExportRejectionReason? rejection = ExportPolicy.Evaluate(request);

if (rejection is { } reason)
{
    ExportLog.ExportRejected(logger, reason, format, rangeDays, columnCount);
    // ... return 422 Problem Details
}
```

`ExportPolicy.ColumnCount` returns `0` when `Columns` is null. The record declares the list as non-nullable, but that annotation is a compile-time promise, and with the sample's default JSON settings on .NET 10 two separate behaviors let null through. An omitted `columns` property is accepted because `System.Text.Json` treats constructor parameters as optional unless `RespectRequiredConstructorParameters` is enabled, so the parameter gets its default, null. An explicit `null` is accepted because nullable annotations are not enforced unless `RespectNullableAnnotations` is enabled. An application that enables either option rejects the corresponding body during deserialization, before the endpoint runs. Computing a logging property must not be the thing that turns a malformed request into a `500`, so the policy treats an omitted, null, or empty list as one rejection reason, `ColumnsRequired`: no columns were requested. `NoColumnsIsARejectionNotACrash` sends all three bodies and asserts a `422` whose `reason` is `ColumnsRequired`, and one `ExportRejected` event, ID `4101`, at `Information`, with `ColumnCount` `0` and no exception. The policy checks its rules in a fixed order (format, columns, range validity, range length, column count) and reports the first that fails, so a request with several problems logs only one reason; `FormatIsLoggedAsTheApplicationsValueNotTheClientsText` includes a request with an unsupported format and no columns, which is rejected as `UnsupportedFormat`.

`RejectedExportEmitsOneEventWithTheAllowlistedProperties` asserts the result as data rather than as text: exactly one event in the export category; event ID `4101`, named `ExportRejected`, at `Information`; no exception; and structured properties that are exactly `RejectionReason`, `Format`, `RangeDays`, `ColumnCount`, and the template itself, with the expected values. Asserting the set of property names, not just their presence, means that adding a fifth property makes the test fail and forces a review.

### Allowlist values, not only names

Choosing safe property *names* is not enough when the value comes from the client. `Format` is the clearest case. When the format is valid, it is one of three strings the API defines. When it is invalid, which is one reason this event is written, it is whatever the client sent, and a client can send anything, including a pasted token:

```csharp
// Returns the application's own spelling of a supported format when the client's value matches
// one, and a fixed category otherwise. The client's text itself is never returned: it may be long,
// unique, or contain a pasted secret.
public static string FormatForLogging(string? format) =>
    Array.Find(SupportedFormats, known => string.Equals(known, format, StringComparison.OrdinalIgnoreCase))
    ?? "unsupported";
```

`FormatIsLoggedAsTheApplicationsValueNotTheClientsText` sends `xlsx; token=SYNTHETIC-delivery-token-0000`, a null format, and `pdf` as the format and asserts that each event records `unsupported`; it also sends `XLSX` with too many columns, so that a supported format still produces a rejection event, and asserts that the logged value is the application's `xlsx`, not the client's string. When the rejection reason is `UnsupportedFormat`, it already identifies the format as the problem, and this event does not need the exact invalid text. If a separate diagnostic workflow genuinely needs it, capture it through a deliberately controlled mechanism rather than routine operational logs.

The same reasoning applies to every client-supplied string: log the category you derived from it, a length, or a count, rather than the string. Replacing this client-controlled text with an application-defined value also closes one log-injection opening in this event, where line breaks or delimiters in untrusted text make a log misleading. Parameterized logging alone does not prevent that. When raw text must be kept, validate it and bound its length, and make sure the formatter or sink you use actually encodes control characters and delimiters (a JSON formatter escapes them inside string values; check what a plain-text provider does); the [OWASP Logging Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html) recommends sanitizing such characters and encoding data for the output format.

### A stable template and an event identity

The message template is a constant. Every occurrence of this event has the same `{OriginalFormat}`, so a log store can group occurrences by it, and the human-readable message is generated from the same properties a query uses. With the generator, placeholders are matched to parameters by name, case-insensitively. With the `LogInformation`-style extension methods, argument values are assigned to placeholders by position, even though the placeholder names become the property names, so reordering arguments silently mislabels values. That is one more reason to prefer the generator for events you query.

The event ID and name give the event an identity that survives rewording the message. A query or alert written against event `4101` keeps working when someone improves the sentence. Whether a provider stores the ID, the name, or both is provider-specific: Microsoft's documentation notes that a provider may log the event ID in a field, in the message, or not at all, and in the run shown below, the JSON console formatter wrote the numeric ID but not the name. Check what your provider keeps before writing queries against either.

### A narrow scope for repeated context

Some context belongs to the whole operation rather than to one event: which account this is, and which attempt. Putting it in every event's parameter list repeats it and invites drift. A log scope makes it available to events written within the scope's logical execution context, and providers that support scopes include it in those records:

```csharp
// One scope for the context every event in this operation repeats.
private static readonly Func<ILogger, string, long, IDisposable?> ExportScope =
    LoggerMessage.DefineScope<string, long>("Export {ExportRequestId} for account {AccountId}");
```

```csharp
string exportRequestId = Guid.NewGuid().ToString("N");

using IDisposable? scope = ExportLog.BeginExportScope(logger, exportRequestId, accountId);
```

The application-defined scope holds two values, not the request. `ExportRequestId` is generated by the server for each attempt and returned to the client in the response, so support can ask the customer for it; the client cannot choose it. In the tested configuration, the framework already contributes scopes of its own. Inspecting the captured records showed ASP.NET Core's hosting scope with `RequestId` and `RequestPath`, and the logger factory's activity scope with `TraceId`, `SpanId`, and `ParentId`, which `WebApplication.CreateBuilder`'s default host configuration enables through `ActivityTrackingOptions` (a `LoggerFactory` created without that configuration tracks none); the test pins `RequestId` and `TraceId`. Which values appear depends on the host's logging configuration and the provider. The application's scope adds only the business context this operation needs and the framework cannot supply.

A returned identifier is itself part of the API's design. It should be opaque, carry no embedded information, and never by itself grant access to status or diagnostic data.

`ScopeCarriesTheRepeatedContextAndMatchesTheResponse` asserts that the captured event carries `ExportRequestId` and `AccountId` from the scope, that the ID equals the `exportRequestId` in the response body, that neither scope value was also copied into the event's own properties, and that the framework's `RequestId` and `TraceId` scopes are present.

Scopes are only as useful as the provider that writes them. Microsoft's documentation lists the providers that support scopes, and the console provider includes them only when `IncludeScopes` is enabled. If your provider drops scopes, the account and attempt disappear from the event, so confirm the rendered output once rather than assuming it. A scope is a design choice, not a rule: if your provider does not keep scopes, or an alert needs a value as an event-local field, repeating that value in the event can be the more reliable option.

## Query the Properties, Not the Sentence

With the console's JSON formatter and `IncludeScopes` enabled, one occurrence of the event renders like this. This is the formatter's actual output, written from the same `ExportLog` methods outside a hosted request, so the framework's request and activity scopes described above are absent; in the running application they appear alongside the application's scope. The request ID is illustrative:

```json
{
  "EventId": 4101,
  "LogLevel": "Information",
  "Category": "ExportApi.Exports",
  "Message": "Export rejected: TooManyColumns (format xlsx, 30 days, 400 columns)",
  "State": {
    "RejectionReason": "TooManyColumns",
    "Format": "xlsx",
    "RangeDays": 30,
    "ColumnCount": 400,
    "{OriginalFormat}": "Export rejected: {RejectionReason} (format {Format}, {RangeDays} days, {ColumnCount} columns)"
  },
  "Scopes": [
    {
      "Message": "Export 3f2a9c1e5b7d4e6f8a0b1c2d3e4f5a6b for account 1042",
      "ExportRequestId": "3f2a9c1e5b7d4e6f8a0b1c2d3e4f5a6b",
      "AccountId": 1042,
      "{OriginalFormat}": "Export {ExportRequestId} for account {AccountId}"
    }
  ]
}
```

In practice the formatter writes one line per event; it was indented here for reading. A log store that keeps these properties as fields can answer the ticket, and the questions behind it, with filters instead of text searches. In schematic, provider-neutral pseudocode:

```text
EventId = 4101 AND AccountId = 1042                     → this account's rejections, with reasons
EventId = 4101 | count by RejectionReason               → is one rule rejecting far more than expected?
EventId = 4101 AND RejectionReason = "TooManyColumns"
               | max(ColumnCount)                        → how far over the limit do clients go?
```

The exact syntax and field paths depend on your log store. `ConsumersQueryTheEventByItsProperties` runs the second query against the captured records: five requests (four rejections, one accepted), filtered by event name and grouped by `RejectionReason`, give exactly two `TooManyColumns`, one `RangeTooLong`, and one `UnsupportedFormat`.

### Structured does not mean safe

The allowlist removed the token, the email, and the notes, but it did not make the remaining values harmless, and nothing about the structured form decides that.

- **Identifiers can be personal data.** An account ID belonging to a sole trader, or a customer or order number that staff can resolve through another system, may identify a person in that operational context. Log the identifier when a decision needs it, as this event does, and treat logs that contain it accordingly.
- **Identifiers travel further than your event.** The sample takes the account ID from the URL, and ASP.NET Core's own request events record the path. `ScopeCarriesTheRepeatedContextAndMatchesTheResponse` also asserts that ASP.NET Core's own request events carry `Path = /accounts/1042/exports`. Values in a path or query string can appear in framework-generated request logs whatever the application's own events say; which values are recorded depends on the framework event, the logging configuration, and the provider. Keep credentials and sensitive personal data out of URLs, and check what your pipeline actually collects. (In a real application, the account must be resolved or authorized against the accounts the authenticated caller may use; a route-supplied identifier does not by itself establish authorization.)
- **Correlation is not proof.** The `ExportRequestId` and the trace ID let an operator find related records. They do not establish who made the request, whether it was authorized, or that the log is complete. [A Correlation ID Is Not a Distributed Audit Trail](correlation-id-is-not-distributed-audit-trail.md) explains what such identifiers can and cannot support.

## Four Decisions That Keep Logging Deliberate

### One owner for the exception

Rejection is an expected outcome; scheduling can fail unexpectedly. In this sample, the endpoint turns the scheduler's exception into the final `503` response, so it owns the failure record: it logs one event with the exception attached and the same allowlisted properties, and does not rethrow. In another design, middleware or a background-operation boundary might be the right owner; what matters is that one place owns the failure record.

```csharp
catch (ExportSchedulerUnavailableException exception)
{
    // This handler owns the exception: it logs it once and does not rethrow.
    ExportLog.ExportSchedulingFailed(logger, exception, format, rangeDays, columnCount);
    // ... return 503 Problem Details
}
```

The pattern to avoid is log-and-rethrow, where every layer the exception passes through writes its own error event, often each with a little more of the request. `SchedulerFailureIsLoggedOnceByTheHandlerThatOwnsIt` asserts that exactly one captured record across every category is at `Warning` or above; that it is `ExportSchedulingFailed`, event `4102`, at `Error`, with the scheduler's exception attached and exactly the allowlisted properties; and that none of the planted values appear in any captured record, including the exception's text. "Once" means once in the application's logging pipeline on this handled path. A dependency, an exporter, or infrastructure can still record the failure itself, and the handler catches only `ExportSchedulerUnavailableException`: any other exception escapes to whatever boundary the application has for unexpected failures, which then owns it.

The exception, however, is not part of the allowlist. Its message and any inner exceptions are written by whoever threw it. `AnExceptionMessageIsOutsideTheAllowlist` uses a scheduler that, like some libraries, puts its input into the message, and asserts the uncomfortable result: the event's own properties are still clean, and the planted email address is in the logged exception. When you attach an exception, review what the code that throws it puts in its messages, and prefer exceptions from your own code that name the failure rather than repeat the input. If a dependency's exception text cannot be trusted, do not attach the original exception to a routine event: record the failure's type or an application-defined classification instead, and keep any detailed exception capture in a separately controlled diagnostic path with its own access and retention. Redaction, as Microsoft documents it, applies to classified logging parameters; do not assume it also sanitizes exception messages, inner exceptions, or exception data.

### The level

`ExportRejected` is `Information`, not `Warning`. A client asking for too many columns is the API working as designed, and a warning for every client mistake trains operators to ignore warnings. In this sample, `ExportSchedulingFailed` is `Error` because the operation failed and the endpoint returned `503`; whether each occurrence needs a person depends on the service's retry, alerting, and availability policy. A pattern of rejections can also matter in a different way: repeated or suspicious violations may deserve a separately classified security event rather than a higher level on this one. If the number of rejections matters operationally, count them with a metric and alert on the rate rather than raising the level of each event.

### Size and cardinality

Size and cardinality are separate concerns. Every diagnostic property the application chose for the event is a scalar with a bounded representation size, so the event's size does not grow with the client's text or list: it logs the column count, not the columns. Cardinality, the number of distinct values a property takes across records, differs by property, and high-cardinality properties can raise indexing and storage costs, depending on the log store and its configuration. `RejectionReason` (five values) and `Format` (three values plus `unsupported`) are low-cardinality. `RangeDays` and `ColumnCount` are integers but are not capped or bucketed, so widely varying input can produce many distinct values. Keeping the exact numbers is a deliberate tradeoff: they answer questions such as how far over the limit clients go, which the earlier query uses. If indexing cost matters more than that precision, log a bucket instead (for example, `51-100` or `over 500` columns) and accept that the exact value is gone. The account and request identifiers in the scope are high-cardinality by nature; they are there because the question needs them, which is a deliberate choice, not a default. An attached exception or provider-added context can still make a record larger. Column names, free text, and serialized objects vary in size with the client's input and can be high-cardinality as well.

### Redaction is a backstop

.NET's redaction support can mask or erase values before they are written, based on a data classification you attach to logging parameters. It is not on by default: the logging integration comes from `EnableRedaction` in `Microsoft.Extensions.Telemetry`, redactors are registered with `AddRedaction` from `Microsoft.Extensions.Compliance.Redaction`, and the values to protect need data-classification attributes. Microsoft's documentation advises using redaction when logging potentially sensitive data and reviewing the resulting output; calling it a backstop is this article's framing. Redaction can protect only values that reach it with a classification. It cannot decide that the column list was unnecessary, and a serialized request in one string property no longer exposes its fields as separate logging properties to classify. Use redaction for the sensitive values you have decided to keep; do not use it as permission to log a body and hope the rules catch everything.

The same applies to framework features. ASP.NET Core's HTTP logging middleware can log request bodies when it is added and configured to do so. Microsoft's documentation warns that it can log personally identifiable information and reduce performance. Configuring it to capture request bodies for an endpoint like this one can recreate the same collection problem in infrastructure.

## What the Tests Show

The appendix contains eleven test methods, three of them theories, for nineteen cases. Each starts a real `WebApplication` on `TestServer` in the `Production` environment, removes the default logging providers, and captures the records delivered to `FakeLogger` under the test host's logging configuration, including each record's formatted message, structured properties, attached exception, and active scopes. Requests built by the shared `Requests.Export` factory carry the same planted values: a synthetic delivery token, a fictional email address, free-text notes, and column names with a distinctive synthetic prefix. `NoColumnsIsARejectionNotACrash` builds its bodies by hand with only the token planted, and searches only for the token. `FakeLogger` captures scopes without any `IncludeScopes` setting, so a passing scope test says nothing about whether your production provider writes them.

| Claim | Test |
| --- | --- |
| The interpolated dump produces one record whose only structured property is the formatted text, and the token, email, and notes are in it; the same search the passing tests use finds the token | `InterpolatedDumpFlattensTheRequestIntoText` |
| The serialized dump makes `RejectionReason` queryable, but its `Request` property holds the token, email, notes, and the 400th column name, and is more than 5,000 characters | `SerializedPropertyIsQueryableButCarriesEverything` |
| The repaired path emits one event, `4101` `ExportRejected` at `Information`, with exactly the allowlisted properties, the stable template, and the expected values | `RejectedExportEmitsOneEventWithTheAllowlistedProperties` |
| For four rejection cases (`TooManyColumns`, `RangeTooLong`, `InvalidRange`, and `UnsupportedFormat` with a format that contains the token), no planted value appears in any captured record of any category: messages, properties, exceptions, or scopes | `RejectedExportKeepsPlantedValuesOutOfEveryCapturedRecord` |
| A body whose `columns` is omitted, `null`, or empty returns `422` with `reason` `ColumnsRequired` and logs one `ExportRejected` event at `Information` with `ColumnCount` `0`, instead of failing while the logging properties are computed | `NoColumnsIsARejectionNotACrash` |
| `XLSX` is logged as the application's `xlsx`; a format containing the token, a null format, and `pdf` are logged as `unsupported`, never as the client's text; and a request with an unsupported format and no columns is rejected as `UnsupportedFormat`, the first failing rule | `FormatIsLoggedAsTheApplicationsValueNotTheClientsText` |
| The scope carries the account and the request ID the response returned, neither scope value is duplicated into the event, the framework's `RequestId` and `TraceId` scopes are present, and the framework's request events record the path with the account ID | `ScopeCarriesTheRepeatedContextAndMatchesTheResponse` |
| Filtering captured records by event name and grouping by `RejectionReason` gives the expected counts | `ConsumersQueryTheEventByItsProperties` |
| A scheduler failure produces exactly one record at `Warning` or above: event `4102` `ExportSchedulingFailed` at `Error`, with the exception attached, exactly the allowlisted properties, the stable template, and the expected values; no planted value appears anywhere | `SchedulerFailureIsLoggedOnceByTheHandlerThatOwnsIt` |
| A dependency that writes input into its exception message puts the email into the logged exception, where the record-wide search finds it, while the event's own properties stay clean | `AnExceptionMessageIsOutsideTheAllowlist` |
| An accepted export reaches the scheduler, writes no application event, and no planted value appears in the framework's captured records, which the test confirms are present | `AcceptedExportReachesTheSchedulerWithoutAnApplicationEvent` |

The tests assert properties, event identity, and levels on the records `FakeLogger` captures, rather than matching a rendered line, so they do not depend on a console or file format. They validate what the application emits through that test provider, not how a production provider stores or exports it. The two "before" tests are deliberately included: a search for a planted value is only evidence if the same search finds the value when it is there.

**A passing sentinel test shows that the searched form of each planted value did not appear in the captured records on the paths exercised. It does not prove that the application cannot leak.** The search is a literal match, so an encoded, hashed, truncated, or partial copy would not be found. These tests do not cover other endpoints, other providers, processors, or exporters between the application and the log store, telemetry outside the logging pipeline such as traces and metrics, values that differ from the planted ones, or text that a future dependency puts in an exception. They show that this event was designed to omit these fields and that the design held for these cases.

## The Review Question

When a log statement is added or changed, ask one question of every property it collects:

> **Which diagnostic decision needs this value?**

If no decision needs it, remove it. If a decision needs only a fact about it, such as a count, a length, or a category, log the fact. If a decision needs the value itself, keep it, and remember that identifiers and exception messages can carry personal or sensitive data even when they look like plumbing. Logging the value is a choice about collection, and operational logs are not evidence that a request was authorized or that a compliance requirement was met.

## Continue Deeper

This article replaced one log line. [Structured Logging Without Sensitive-Data Sprawl](../../aspnetcore/structured-logging-without-sensitive-data-sprawl.md) treats logging as event design across an application: stable event identity, choosing properties by diagnostic question, correlation, logging at architectural boundaries, levels, noise, cardinality, retention, and the boundary between operational logs and governance evidence. Read it to turn this one decision into a team policy.

The scope here carries a request ID and ASP.NET Core adds a trace ID. [A Correlation ID Is Not a Distributed Audit Trail](correlation-id-is-not-distributed-audit-trail.md) explains what such identifiers let you find, and why finding related records is not the same as knowing what happened.

### Related Work

- [Logging in C# and .NET](https://learn.microsoft.com/en-us/dotnet/core/extensions/logging), in the .NET documentation, covers message templates and their positional matching, event IDs and how providers store them, log scopes and `IncludeScopes`, and logging exceptions.
- [Compile-time logging source generation](https://learn.microsoft.com/en-us/dotnet/core/extensions/logger-message-generator), in the .NET documentation, explains `[LoggerMessage]`, its name-based placeholder matching, and how it treats an `Exception` parameter.
- [Data redaction in .NET](https://learn.microsoft.com/en-us/dotnet/core/extensions/data-redaction), in the .NET documentation, describes classification-based redaction for logging and recommends reviewing log output.
- [HTTP logging in ASP.NET Core](https://learn.microsoft.com/en-us/aspnet/core/fundamentals/http-logging), in the ASP.NET Core documentation, describes the middleware's fields and its warnings about personally identifiable information and performance.
- [Respect nullable annotations](https://learn.microsoft.com/en-us/dotnet/standard/serialization/system-text-json/nullable-annotations), in the .NET documentation, explains that `System.Text.Json` leaves nullable annotations unenforced unless you opt in, so an explicit JSON `null` can bind to a non-nullable property.
- [Require properties for deserialization](https://learn.microsoft.com/en-us/dotnet/standard/serialization/system-text-json/required-properties), in the .NET documentation, explains required properties and the `RespectRequiredConstructorParameters` option, without which an omitted constructor parameter gets its default value.
- [Records](https://learn.microsoft.com/en-us/dotnet/csharp/language-reference/builtin-types/record), in the C# language reference, describes the compiler-generated `ToString()` and how to customize it.
- [Logging in .NET and ASP.NET Core](https://learn.microsoft.com/en-us/aspnet/core/fundamentals/logging), in the ASP.NET Core documentation, describes the activity scope that `ActivityTrackingOptions` adds to log records.
- The [OWASP Logging Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html) gives independent guidance on data to exclude from logs and on preventing log injection.
- [Microsoft.Extensions.Logging.Testing namespace](https://learn.microsoft.com/en-us/dotnet/api/microsoft.extensions.logging.testing), in the .NET API reference (package `Microsoft.Extensions.Diagnostics.Testing`), documents `FakeLogger`, `FakeLogCollector`, and `FakeLogRecord`, used by the tests.

---

## The Short Answer

When one failure needs investigating, do not log the request; log the answer to the question you are asking. Write down the decision the operator has to make, choose the few properties that decide it, and make those the parameters of one `[LoggerMessage]` event with a stable template, an event ID, and a name. Log values you control, such as enum reasons, known formats, counts, and lengths, rather than the client's text. Put repeated context, such as the account and a server-generated request ID, in a narrow scope.

Structured properties make the event queryable, but they do not make the values safe: a serialized request in a named property is still a dump, and identifiers and exception messages can still carry sensitive data. Let the handler that owns an exception log it once, choose the level from what an operator must do, keep properties small and their cardinality deliberate, and use redaction for what you have decided to keep, not as a reason to collect everything. Then plant a synthetic secret in a test and assert, on the captured records, that it is absent and that the one intended event is present. That shows the example's omission, not that leaks are impossible.

---

## Appendix: Complete Code

The sample has two projects: an ASP.NET Core application library and a test project. Every file below was compiled and run as shown. The code is original to this article and is offered under the MIT License, as described in the repository's [licensing terms](https://github.com/AsiBackbone/Learning/blob/main/LICENSING.md).

### Environment used for verification

- .NET SDK 10.0.116 with runtime 10.0.16 and ASP.NET Core runtime 10.0.16, target framework `net10.0`, on Linux x64 (Ubuntu 24.04), in the default Debug configuration.
- xUnit v3 4.0.4, `Microsoft.AspNetCore.TestHost` 10.0.16, `Microsoft.Extensions.Diagnostics.Testing` 10.11.1, `Microsoft.NET.Test.Sdk` 18.12.0, and `xunit.runner.visualstudio` 4.0.2, each resolved at the pinned version. `Microsoft.Extensions.Diagnostics.Testing` ships from the .NET extensions repository with its own version numbers, so 10.11.1 is not expected to match the runtime's patch number. The command used Microsoft.Testing.Platform, which `global.json` selects for `dotnet test` on the .NET 10 SDK; the two VSTest packages remain for Visual Studio Test Explorer compatibility.
- `global.json` permits any .NET 10 SDK from feature band 10.0.100 onward rather than requiring the SDK used for the recorded run.
- Warnings treated as errors, with the `latest-recommended` .NET analyzers; both projects built without warnings.
- The command `dotnet test --project Tests/ExportApi.Tests.csproj`, run from the folder that contains `global.json`, built both projects and reported 19 passing test cases (eleven test methods, three of them theories), with the same result on three consecutive runs on December 13, 2026.
- The JSON rendering shown in the article was produced separately with `AddJsonConsole` and `IncludeScopes` from the same `ExportLog` methods, outside a hosted request; it is not part of the test projects.
- The sample depends on the packages listed in its project files. They are not part of this article's original code and remain under their own licenses.

### Project files

```text
global.json
App/ExportApi.csproj
App/ExportApi.cs
Tests/ExportApi.Tests.csproj
Tests/Usings.cs
Tests/TestSupport.cs
Tests/BrokenExportEndpoints.cs
Tests/ExportLoggingTests.cs
```

The application project is a library here because the tests start it themselves. In a real application, `Program.cs` would register `AddProblemDetails()` and a real `IExportScheduler`, add authentication and authorization, resolve or authorize the account against the authenticated caller rather than trusting the route value, and call `MapExports()`.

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

`App/ExportApi.csproj`:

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

`Tests/ExportApi.Tests.csproj`:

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
    <PackageReference Include="Microsoft.AspNetCore.TestHost" Version="10.0.16" />
    <PackageReference Include="Microsoft.Extensions.Diagnostics.Testing" Version="10.11.1" />
    <PackageReference Include="Microsoft.NET.Test.Sdk" Version="18.12.0" />
    <PackageReference Include="xunit.v3" Version="4.0.4" />
    <PackageReference Include="xunit.runner.visualstudio" Version="4.0.2">
      <PrivateAssets>all</PrivateAssets>
      <IncludeAssets>runtime; build; native; contentfiles; analyzers; buildtransitive</IncludeAssets>
    </PackageReference>
  </ItemGroup>

  <ItemGroup>
    <FrameworkReference Include="Microsoft.AspNetCore.App" />
    <ProjectReference Include="../App/ExportApi.csproj" />
  </ItemGroup>

</Project>
```

`Tests/Usings.cs`:

```csharp
global using Xunit;
```

### Application code

`App/ExportApi.cs`:

```csharp
using Microsoft.AspNetCore.Http.HttpResults;

namespace ExportApi;

public sealed record ExportRequest(
    string Format,
    DateOnly From,
    DateOnly To,
    IReadOnlyList<string> Columns,
    string NotifyEmail,
    string? DeliveryToken,
    string? Notes);

public sealed record ExportAccepted(string ExportRequestId, string ExportId);

public interface IExportScheduler
{
    Task<string> ScheduleAsync(long accountId, ExportRequest request, CancellationToken cancellationToken);
}

public sealed class ExportSchedulerUnavailableException : Exception
{
    public ExportSchedulerUnavailableException()
    {
    }

    public ExportSchedulerUnavailableException(string message)
        : base(message)
    {
    }

    public ExportSchedulerUnavailableException(string message, Exception innerException)
        : base(message, innerException)
    {
    }
}

public enum ExportRejectionReason
{
    UnsupportedFormat,
    ColumnsRequired,
    InvalidRange,
    RangeTooLong,
    TooManyColumns,
}

public static class ExportPolicy
{
    public const int MaxRangeDays = 92;
    public const int MaxColumns = 50;

    private static readonly string[] SupportedFormats = ["csv", "xlsx", "json"];

    // Returns the application's own spelling of a supported format when the client's value matches
    // one, and a fixed category otherwise. The client's text itself is never returned: it may be long,
    // unique, or contain a pasted secret.
    public static string FormatForLogging(string? format) =>
        Array.Find(SupportedFormats, known => string.Equals(known, format, StringComparison.OrdinalIgnoreCase))
        ?? "unsupported";

    // Not bucketed: this sample does not constrain the dates, so widely separated dates can produce
    // many distinct int values.
    public static int RangeDays(ExportRequest request) =>
        request.To.DayNumber - request.From.DayNumber + 1;

    // The type says Columns is never null, but a JSON body can omit it or send null.
    public static int ColumnCount(ExportRequest request) =>
        request.Columns?.Count ?? 0;

    // Rules run in a fixed order and the first failing rule is the reason: format, columns, range
    // validity, range length, column count.
    public static ExportRejectionReason? Evaluate(ExportRequest request)
    {
        ArgumentNullException.ThrowIfNull(request);

        if (FormatForLogging(request.Format) == "unsupported")
        {
            return ExportRejectionReason.UnsupportedFormat;
        }

        int columnCount = ColumnCount(request);

        // An omitted, null, or empty list is the same rejection: no columns were requested.
        if (columnCount == 0)
        {
            return ExportRejectionReason.ColumnsRequired;
        }

        int rangeDays = RangeDays(request);

        if (rangeDays < 1)
        {
            return ExportRejectionReason.InvalidRange;
        }

        if (rangeDays > MaxRangeDays)
        {
            return ExportRejectionReason.RangeTooLong;
        }

        if (columnCount > MaxColumns)
        {
            return ExportRejectionReason.TooManyColumns;
        }

        return null;
    }
}

public static partial class ExportLog
{
    public const string Category = "ExportApi.Exports";

    public const int ExportRejectedEventId = 4101;
    public const int ExportSchedulingFailedEventId = 4102;

    // One scope for the context every event in this operation repeats.
    private static readonly Func<ILogger, string, long, IDisposable?> ExportScope =
        LoggerMessage.DefineScope<string, long>("Export {ExportRequestId} for account {AccountId}");

    public static IDisposable? BeginExportScope(ILogger logger, string exportRequestId, long accountId) =>
        ExportScope(logger, exportRequestId, accountId);

    [LoggerMessage(
        EventId = ExportRejectedEventId,
        EventName = "ExportRejected",
        Level = LogLevel.Information,
        Message = "Export rejected: {RejectionReason} (format {Format}, {RangeDays} days, {ColumnCount} columns)")]
    public static partial void ExportRejected(
        ILogger logger,
        ExportRejectionReason rejectionReason,
        string format,
        int rangeDays,
        int columnCount);

    [LoggerMessage(
        EventId = ExportSchedulingFailedEventId,
        EventName = "ExportSchedulingFailed",
        Level = LogLevel.Error,
        Message = "Export scheduling failed (format {Format}, {RangeDays} days, {ColumnCount} columns)")]
    public static partial void ExportSchedulingFailed(
        ILogger logger,
        Exception exception,
        string format,
        int rangeDays,
        int columnCount);
}

public static class ExportEndpoints
{
    public static IEndpointRouteBuilder MapExports(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost(
            "/accounts/{accountId:long}/exports",
            async Task<Results<Accepted<ExportAccepted>, ProblemHttpResult>> (
                long accountId,
                ExportRequest request,
                IExportScheduler scheduler,
                ILoggerFactory loggerFactory,
                CancellationToken cancellationToken) =>
            {
                ILogger logger = loggerFactory.CreateLogger(ExportLog.Category);
                string exportRequestId = Guid.NewGuid().ToString("N");

                using IDisposable? scope = ExportLog.BeginExportScope(logger, exportRequestId, accountId);

                // The allowlist: chosen from the question "why was this export rejected?"
                // All three are computed before any rule runs, so every rejection carries all of them,
                // even when an earlier rule (such as an unsupported format) decided the outcome.
                string format = ExportPolicy.FormatForLogging(request.Format);
                int rangeDays = ExportPolicy.RangeDays(request);
                int columnCount = ExportPolicy.ColumnCount(request);

                ExportRejectionReason? rejection = ExportPolicy.Evaluate(request);

                if (rejection is { } reason)
                {
                    ExportLog.ExportRejected(logger, reason, format, rangeDays, columnCount);

                    return TypedResults.Problem(
                        statusCode: StatusCodes.Status422UnprocessableEntity,
                        type: "https://errors.example.com/export-rejected",
                        title: "The export request was rejected.",
                        extensions: new Dictionary<string, object?>
                        {
                            ["reason"] = reason.ToString(),
                            ["exportRequestId"] = exportRequestId,
                        });
                }

                try
                {
                    string exportId = await scheduler.ScheduleAsync(accountId, request, cancellationToken);

                    return TypedResults.Accepted(
                        $"/accounts/{accountId}/exports/{exportId}",
                        new ExportAccepted(exportRequestId, exportId));
                }
                catch (ExportSchedulerUnavailableException exception)
                {
                    // This handler owns the exception: it logs it once and does not rethrow.
                    ExportLog.ExportSchedulingFailed(logger, exception, format, rangeDays, columnCount);

                    return TypedResults.Problem(
                        statusCode: StatusCodes.Status503ServiceUnavailable,
                        type: "https://errors.example.com/export-scheduler-unavailable",
                        title: "Exports cannot be scheduled right now.",
                        extensions: new Dictionary<string, object?>
                        {
                            ["exportRequestId"] = exportRequestId,
                        });
                }
            });

        return endpoints;
    }
}
```

### Test support

The planted values, the fake schedulers, the host the tests start, and the helper that collects the searchable text of a captured record.

`Tests/TestSupport.cs`:

```csharp
using System.Net.Http.Json;
using System.Text;
using ExportApi;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Routing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Logging.Testing;

namespace ExportApi.Tests;

// Every value here is fictional. The planted values exist only so a test can look for them.
public static class Planted
{
    public const string DeliveryToken = "SYNTHETIC-delivery-token-0000";
    public const string NotifyEmail = "pat.fictional@example.com";
    public const string Notes = "Pat called from 555-0100 about the audit";
    public const string ColumnPrefix = "SYNTHETIC-column-";

    public static readonly string[] Values = [DeliveryToken, NotifyEmail, Notes, ColumnPrefix];
}

public static class Requests
{
    public static ExportRequest Export(
        string? format = "xlsx",
        int rangeDays = 30,
        int columnCount = 12) =>
        new(
            // The record says Format is never null, but a client can send null; tests do too.
            Format: format!,
            From: new DateOnly(2026, 1, 1),
            To: new DateOnly(2026, 1, 1).AddDays(rangeDays - 1),
            Columns: [.. Enumerable.Range(1, columnCount).Select(i => $"{Planted.ColumnPrefix}{i:D4}")],
            NotifyEmail: Planted.NotifyEmail,
            DeliveryToken: Planted.DeliveryToken,
            Notes: Planted.Notes);

    public static Task<HttpResponseMessage> PostAsync(HttpClient client, ExportRequest request) =>
        client.PostAsJsonAsync("/accounts/1042/exports", request, TestContext.Current.CancellationToken);
}

public sealed class RecordingScheduler : IExportScheduler
{
    public int Calls { get; private set; }

    public Task<string> ScheduleAsync(long accountId, ExportRequest request, CancellationToken cancellationToken)
    {
        Calls++;
        return Task.FromResult("exp-0001");
    }
}

public sealed class UnavailableScheduler : IExportScheduler
{
    public Task<string> ScheduleAsync(long accountId, ExportRequest request, CancellationToken cancellationToken) =>
        throw new ExportSchedulerUnavailableException("Export queue 'exports-primary' is unavailable.");
}

// A dependency that puts its input into its exception message, as some libraries do. Code you
// control should not do this: name the failure, not the data that caused it.
public sealed class TalkativeScheduler : IExportScheduler
{
    public Task<string> ScheduleAsync(long accountId, ExportRequest request, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(request);
        throw new ExportSchedulerUnavailableException(
            $"Could not queue export for {request.NotifyEmail}: delivery target rejected the token.");
    }
}

public sealed class TestApp : IAsyncDisposable
{
    private readonly WebApplication _app;

    private TestApp(WebApplication app, HttpClient client)
    {
        _app = app;
        Client = client;
        Logs = app.Services.GetFakeLogCollector();
    }

    public HttpClient Client { get; }

    public FakeLogCollector Logs { get; }

    public static async Task<TestApp> StartAsync(
        IExportScheduler? scheduler = null,
        Action<IEndpointRouteBuilder>? map = null)
    {
        WebApplicationBuilder builder = WebApplication.CreateBuilder(
            new WebApplicationOptions { EnvironmentName = Environments.Production });

        builder.WebHost.UseTestServer();
        builder.Logging.ClearProviders();
        builder.Logging.AddFakeLogging();
        builder.Services.AddProblemDetails();
        builder.Services.AddSingleton(scheduler ?? new RecordingScheduler());

        WebApplication app = builder.Build();
        (map ?? (endpoints => endpoints.MapExports()))(app);

        await app.StartAsync(TestContext.Current.CancellationToken);
        return new TestApp(app, app.GetTestClient());
    }

    public IReadOnlyList<FakeLogRecord> Events(string category = ExportLog.Category) =>
        [.. Logs.GetSnapshot().Where(record => record.Category == category)];

    public async ValueTask DisposeAsync()
    {
        Client.Dispose();
        await _app.DisposeAsync();
    }
}

public static class CapturedText
{
    // The searchable text of a captured record for this sample's sentinel checks: the formatted
    // message, each structured property, the attached exception's ToString() (type, message, stack,
    // inner exceptions) and each active scope. It finds literal matches only; an encoded, hashed,
    // truncated or otherwise transformed value would not be found.
    public static string Of(FakeLogRecord record)
    {
        ArgumentNullException.ThrowIfNull(record);

        var text = new StringBuilder();
        text.AppendLine(record.Message);

        foreach (KeyValuePair<string, string?> property in record.StructuredState ?? [])
        {
            text.Append(property.Key).Append('=').AppendLine(property.Value);
        }

        text.AppendLine(record.Exception?.ToString());

        foreach (object? scope in record.Scopes)
        {
            if (scope is IEnumerable<KeyValuePair<string, object?>> properties)
            {
                foreach (KeyValuePair<string, object?> property in properties)
                {
                    text.Append(property.Key).Append('=').AppendLine(property.Value?.ToString());
                }
            }

            text.AppendLine(scope?.ToString());
        }

        return text.ToString();
    }

    public static string OfAll(IEnumerable<FakeLogRecord> records) =>
        string.Join(Environment.NewLine, records.Select(Of));

    public static IReadOnlyDictionary<string, string?> ScopeProperties(FakeLogRecord record)
    {
        ArgumentNullException.ThrowIfNull(record);

        var properties = new Dictionary<string, string?>();

        foreach (IEnumerable<KeyValuePair<string, object?>> scope in record.Scopes.OfType<IEnumerable<KeyValuePair<string, object?>>>())
        {
            foreach (KeyValuePair<string, object?> property in scope)
            {
                properties[property.Key] = property.Value?.ToString();
            }
        }

        return properties;
    }
}
```

### The deliberately unsafe endpoints

These reproduce the two dumps from the beginning of the article, so the tests can show what they emit. They are not a pattern to copy.

`Tests/BrokenExportEndpoints.cs`:

```csharp
using System.Text.Json;
using ExportApi;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Logging;

namespace ExportApi.Tests;

// Deliberately unsafe versions of the same endpoint, kept only so the tests can show what they emit.
#pragma warning disable CA1848 // Use the LoggerMessage delegates: these are the "before" examples.
#pragma warning disable CA2254 // The logging message template should not vary between calls.
public static class BrokenExportEndpoints
{
    // Before 1: interpolate the whole request into the message.
    public static void MapInterpolatedDump(IEndpointRouteBuilder endpoints) =>
        endpoints.MapPost("/accounts/{accountId:long}/exports", (long accountId, ExportRequest request, ILoggerFactory loggerFactory) =>
        {
            ILogger logger = loggerFactory.CreateLogger(ExportLog.Category);

            if (ExportPolicy.Evaluate(request) is { } reason)
            {
                logger.LogWarning($"Export rejected for account {accountId}: {reason}. Request: {request}");
                return Results.UnprocessableEntity();
            }

            return Results.Accepted();
        });

    // Before 2: a named property, but its value is the serialized request.
    public static void MapSerializedProperty(IEndpointRouteBuilder endpoints) =>
        endpoints.MapPost("/accounts/{accountId:long}/exports", (long accountId, ExportRequest request, ILoggerFactory loggerFactory) =>
        {
            ILogger logger = loggerFactory.CreateLogger(ExportLog.Category);

            if (ExportPolicy.Evaluate(request) is { } reason)
            {
                logger.LogWarning(
                    "Export rejected for account {AccountId}: {RejectionReason}. Request: {Request}",
                    accountId,
                    reason,
                    JsonSerializer.Serialize(request));
                return Results.UnprocessableEntity();
            }

            return Results.Accepted();
        });
}
#pragma warning restore CA2254
#pragma warning restore CA1848
```

### Tests

`Tests/ExportLoggingTests.cs`:

```csharp
using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using ExportApi;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Logging.Testing;

namespace ExportApi.Tests;

public sealed class ExportLoggingTests
{
    private const string RejectedTemplate =
        "Export rejected: {RejectionReason} (format {Format}, {RangeDays} days, {ColumnCount} columns)";

    // ---- Before: the two dumps the article starts from ----

    [Fact]
    public async Task InterpolatedDumpFlattensTheRequestIntoText()
    {
        await using TestApp app = await TestApp.StartAsync(map: BrokenExportEndpoints.MapInterpolatedDump);

        using HttpResponseMessage response = await Requests.PostAsync(app.Client, Requests.Export(columnCount: 400));

        Assert.Equal(HttpStatusCode.UnprocessableEntity, response.StatusCode);
        FakeLogRecord record = Assert.Single(app.Events());

        // The only structured property is the already-formatted text.
        KeyValuePair<string, string?> only = Assert.Single(record.StructuredState!);
        Assert.Equal("{OriginalFormat}", only.Key);
        Assert.Equal(record.Message, only.Value);

        // The record's generated ToString() printed every scalar property, including the token.
        Assert.Contains(Planted.DeliveryToken, record.Message, StringComparison.Ordinal);
        Assert.Contains(Planted.NotifyEmail, record.Message, StringComparison.Ordinal);
        Assert.Contains(Planted.Notes, record.Message, StringComparison.Ordinal);

        // The same search the passing tests use finds the token here, so it can fail.
        Assert.Contains(Planted.DeliveryToken, CapturedText.OfAll(app.Logs.GetSnapshot()), StringComparison.Ordinal);
    }

    [Fact]
    public async Task SerializedPropertyIsQueryableButCarriesEverything()
    {
        await using TestApp app = await TestApp.StartAsync(map: BrokenExportEndpoints.MapSerializedProperty);

        using HttpResponseMessage response = await Requests.PostAsync(app.Client, Requests.Export(columnCount: 400));

        Assert.Equal(HttpStatusCode.UnprocessableEntity, response.StatusCode);
        FakeLogRecord record = Assert.Single(app.Events());

        // Structured: a consumer can filter on the reason without parsing text...
        Assert.Equal(nameof(ExportRejectionReason.TooManyColumns), record.GetStructuredStateValue("RejectionReason"));

        // ...but structure is about shape, not safety. The Request property holds all of it.
        string request = record.GetStructuredStateValue("Request")!;
        Assert.Contains(Planted.DeliveryToken, request, StringComparison.Ordinal);
        Assert.Contains(Planted.NotifyEmail, request, StringComparison.Ordinal);
        Assert.Contains(Planted.Notes, request, StringComparison.Ordinal);
        Assert.Contains($"{Planted.ColumnPrefix}0400", request, StringComparison.Ordinal);
        Assert.True(request.Length > 5_000, $"Expected a large serialized payload, got {request.Length} characters.");
    }

    // ---- After: one allowlisted event ----

    [Fact]
    public async Task RejectedExportEmitsOneEventWithTheAllowlistedProperties()
    {
        await using TestApp app = await TestApp.StartAsync();

        using HttpResponseMessage response = await Requests.PostAsync(app.Client, Requests.Export(columnCount: 400));

        Assert.Equal(HttpStatusCode.UnprocessableEntity, response.StatusCode);
        FakeLogRecord record = Assert.Single(app.Events());

        Assert.Equal(ExportLog.ExportRejectedEventId, record.Id.Id);
        Assert.Equal("ExportRejected", record.Id.Name);
        Assert.Equal(LogLevel.Information, record.Level);
        Assert.Null(record.Exception);

        Dictionary<string, string?> properties = record.StructuredState!.ToDictionary(p => p.Key, p => p.Value);
        Assert.Equal(
            ["ColumnCount", "Format", "RangeDays", "RejectionReason", "{OriginalFormat}"],
            properties.Keys.Order(StringComparer.Ordinal));
        Assert.Equal(RejectedTemplate, properties["{OriginalFormat}"]);
        Assert.Equal("TooManyColumns", properties["RejectionReason"]);
        Assert.Equal("xlsx", properties["Format"]);
        Assert.Equal("30", properties["RangeDays"]);
        Assert.Equal("400", properties["ColumnCount"]);
    }

    [Theory]
    [InlineData("xlsx", 30, 400, "TooManyColumns")]
    [InlineData("xlsx", 120, 12, "RangeTooLong")]
    [InlineData("xlsx", 0, 12, "InvalidRange")]
    [InlineData("xlsx; token=" + Planted.DeliveryToken, 30, 12, "UnsupportedFormat")]
    public async Task RejectedExportKeepsPlantedValuesOutOfEveryCapturedRecord(
        string format,
        int rangeDays,
        int columnCount,
        string expectedReason)
    {
        await using TestApp app = await TestApp.StartAsync();

        using HttpResponseMessage response = await Requests.PostAsync(
            app.Client,
            Requests.Export(format, rangeDays, columnCount));

        Assert.Equal(HttpStatusCode.UnprocessableEntity, response.StatusCode);
        FakeLogRecord record = Assert.Single(app.Events());
        Assert.Equal(expectedReason, record.GetStructuredStateValue("RejectionReason"));

        // Every category, including ASP.NET Core's own request events and their scopes. The first
        // assertion is deliberate: if framework events stopped being captured, this search would
        // silently cover less, so the test fails instead.
        IReadOnlyList<FakeLogRecord> all = app.Logs.GetSnapshot();
        Assert.Contains(all, r => r.Category != ExportLog.Category);
        string captured = CapturedText.OfAll(all);

        foreach (string planted in Planted.Values)
        {
            Assert.DoesNotContain(planted, captured, StringComparison.Ordinal);
        }
    }

    [Theory]
    [InlineData("")]
    [InlineData(",\"columns\":null")]
    [InlineData(",\"columns\":[]")]
    public async Task NoColumnsIsARejectionNotACrash(string columnsMember)
    {
        await using TestApp app = await TestApp.StartAsync();

        // Nullable annotations are not enforced by default when the body is deserialized, so an
        // omitted or null "columns" binds with Columns == null. An empty list is the third case.
        // This hand-built body plants only the delivery token.
        using var body = new StringContent(
            $$"""{"format":"xlsx","from":"2026-01-01","to":"2026-01-30","deliveryToken":"{{Planted.DeliveryToken}}"{{columnsMember}}}""",
            System.Text.Encoding.UTF8,
            "application/json");
        using HttpResponseMessage response = await app.Client.PostAsync(
            "/accounts/1042/exports",
            body,
            TestContext.Current.CancellationToken);

        Assert.Equal(HttpStatusCode.UnprocessableEntity, response.StatusCode);
        using JsonDocument problem = JsonDocument.Parse(
            await response.Content.ReadAsStringAsync(TestContext.Current.CancellationToken));
        Assert.Equal("ColumnsRequired", problem.RootElement.GetProperty("reason").GetString());

        FakeLogRecord record = Assert.Single(app.Events());
        Assert.Equal(ExportLog.ExportRejectedEventId, record.Id.Id);
        Assert.Equal("ExportRejected", record.Id.Name);
        Assert.Equal(LogLevel.Information, record.Level);
        Assert.Null(record.Exception);
        Assert.Equal("ColumnsRequired", record.GetStructuredStateValue("RejectionReason"));
        Assert.Equal("0", record.GetStructuredStateValue("ColumnCount"));
        Assert.DoesNotContain(app.Logs.GetSnapshot(), r => r.Level >= LogLevel.Warning);
        Assert.DoesNotContain(Planted.DeliveryToken, CapturedText.OfAll(app.Logs.GetSnapshot()), StringComparison.Ordinal);
    }

    // Each case needs a rejection so that the event is written. A supported format is rejected here
    // for too many columns; the last two cases have several problems, and the first failing rule wins.
    [Theory]
    [InlineData("XLSX", 400, "xlsx", ExportRejectionReason.TooManyColumns)]
    [InlineData("xlsx; token=" + Planted.DeliveryToken, 12, "unsupported", ExportRejectionReason.UnsupportedFormat)]
    [InlineData(null, 12, "unsupported", ExportRejectionReason.UnsupportedFormat)]
    [InlineData("pdf", 0, "unsupported", ExportRejectionReason.UnsupportedFormat)]
    public async Task FormatIsLoggedAsTheApplicationsValueNotTheClientsText(
        string? format,
        int columnCount,
        string expectedLoggedFormat,
        ExportRejectionReason expectedReason)
    {
        await using TestApp app = await TestApp.StartAsync();

        using HttpResponseMessage response = await Requests.PostAsync(
            app.Client,
            Requests.Export(format, columnCount: columnCount));

        Assert.Equal(HttpStatusCode.UnprocessableEntity, response.StatusCode);
        FakeLogRecord record = Assert.Single(app.Events());
        Assert.Equal(expectedLoggedFormat, record.GetStructuredStateValue("Format"));
        Assert.Equal(expectedReason.ToString(), record.GetStructuredStateValue("RejectionReason"));
    }

    [Fact]
    public async Task ScopeCarriesTheRepeatedContextAndMatchesTheResponse()
    {
        await using TestApp app = await TestApp.StartAsync();

        using HttpResponseMessage response = await Requests.PostAsync(app.Client, Requests.Export(rangeDays: 120));
        using JsonDocument problem = JsonDocument.Parse(
            await response.Content.ReadAsStringAsync(TestContext.Current.CancellationToken));
        string exportRequestId = problem.RootElement.GetProperty("exportRequestId").GetString()!;

        FakeLogRecord record = Assert.Single(app.Events());
        IReadOnlyDictionary<string, string?> scope = CapturedText.ScopeProperties(record);

        Assert.Equal(exportRequestId, scope["ExportRequestId"]);
        Assert.Equal("1042", scope["AccountId"]);

        // The scope is not duplicated into the event's own properties.
        Assert.Null(record.GetStructuredStateValue("ExportRequestId"));
        Assert.Null(record.GetStructuredStateValue("AccountId"));

        // In this configuration the framework contributes its own scopes: the hosting scope's
        // request ID and the logger factory's activity scope with the trace ID.
        Assert.True(scope.ContainsKey("RequestId"));
        Assert.True(scope.ContainsKey("TraceId"));

        // An identifier in the URL travels further than this event: ASP.NET Core's own
        // request events record the path too.
        Assert.Contains(
            app.Logs.GetSnapshot(),
            r => r.Category == "Microsoft.AspNetCore.Hosting.Diagnostics"
                && r.GetStructuredStateValue("Path") == "/accounts/1042/exports");
    }

    [Fact]
    public async Task ConsumersQueryTheEventByItsProperties()
    {
        await using TestApp app = await TestApp.StartAsync();

        (ExportRequest Request, HttpStatusCode Status)[] calls =
        [
            (Requests.Export(columnCount: 400), HttpStatusCode.UnprocessableEntity),
            (Requests.Export(rangeDays: 120), HttpStatusCode.UnprocessableEntity),
            (Requests.Export(format: "pdf"), HttpStatusCode.UnprocessableEntity),
            (Requests.Export(columnCount: 75), HttpStatusCode.UnprocessableEntity),
            (Requests.Export(), HttpStatusCode.Accepted),
        ];

        foreach ((ExportRequest request, HttpStatusCode status) in calls)
        {
            using HttpResponseMessage response = await Requests.PostAsync(app.Client, request);
            Assert.Equal(status, response.StatusCode);
        }

        // The same filter a log store would run: event name, then group by a property.
        Dictionary<string, int> rejectionsByReason = app.Logs.GetSnapshot()
            .Where(r => r.Id.Name == "ExportRejected")
            .GroupBy(r => r.GetStructuredStateValue("RejectionReason")!)
            .ToDictionary(g => g.Key, g => g.Count());

        Assert.Equal(
            new Dictionary<string, int>
            {
                ["TooManyColumns"] = 2,
                ["RangeTooLong"] = 1,
                ["UnsupportedFormat"] = 1,
            },
            rejectionsByReason);
    }

    // ---- The exception path ----

    [Fact]
    public async Task SchedulerFailureIsLoggedOnceByTheHandlerThatOwnsIt()
    {
        await using TestApp app = await TestApp.StartAsync(new UnavailableScheduler());

        using HttpResponseMessage response = await Requests.PostAsync(app.Client, Requests.Export());

        Assert.Equal(HttpStatusCode.ServiceUnavailable, response.StatusCode);

        IReadOnlyList<FakeLogRecord> all = app.Logs.GetSnapshot();
        FakeLogRecord failure = Assert.Single(all, r => r.Level >= LogLevel.Warning);
        Assert.Equal(ExportLog.Category, failure.Category);
        Assert.Equal(ExportLog.ExportSchedulingFailedEventId, failure.Id.Id);
        Assert.Equal(
            "Export scheduling failed (format {Format}, {RangeDays} days, {ColumnCount} columns)",
            failure.GetStructuredStateValue("{OriginalFormat}"));
        Assert.Equal("ExportSchedulingFailed", failure.Id.Name);
        Assert.Equal(LogLevel.Error, failure.Level);
        Assert.IsType<ExportSchedulerUnavailableException>(failure.Exception);
        Assert.Equal(
            ["ColumnCount", "Format", "RangeDays", "{OriginalFormat}"],
            failure.StructuredState!.Select(p => p.Key).Order(StringComparer.Ordinal));
        Assert.Equal("xlsx", failure.GetStructuredStateValue("Format"));
        Assert.Equal("30", failure.GetStructuredStateValue("RangeDays"));
        Assert.Equal("12", failure.GetStructuredStateValue("ColumnCount"));

        string captured = CapturedText.OfAll(all);

        foreach (string planted in Planted.Values)
        {
            Assert.DoesNotContain(planted, captured, StringComparison.Ordinal);
        }
    }

    [Fact]
    public async Task AnExceptionMessageIsOutsideTheAllowlist()
    {
        await using TestApp app = await TestApp.StartAsync(new TalkativeScheduler());

        using HttpResponseMessage response = await Requests.PostAsync(app.Client, Requests.Export());

        Assert.Equal(HttpStatusCode.ServiceUnavailable, response.StatusCode);
        FakeLogRecord failure = Assert.Single(app.Events());

        // The event's own properties are still the allowlist...
        Assert.DoesNotContain(
            failure.StructuredState!,
            p => p.Value?.Contains(Planted.NotifyEmail, StringComparison.Ordinal) == true);

        // ...but the dependency wrote the email into its exception, and the exception is logged.
        // The same record-wide search the passing tests use finds it.
        Assert.Contains(Planted.NotifyEmail, failure.Exception!.Message, StringComparison.Ordinal);
        Assert.Contains(Planted.NotifyEmail, CapturedText.Of(failure), StringComparison.Ordinal);
    }

    [Fact]
    public async Task AcceptedExportReachesTheSchedulerWithoutAnApplicationEvent()
    {
        var scheduler = new RecordingScheduler();
        await using TestApp app = await TestApp.StartAsync(scheduler);

        using HttpResponseMessage response = await Requests.PostAsync(app.Client, Requests.Export());

        Assert.Equal(HttpStatusCode.Accepted, response.StatusCode);
        ExportAccepted? accepted = await response.Content.ReadFromJsonAsync<ExportAccepted>(
            TestContext.Current.CancellationToken);
        Assert.Equal("exp-0001", accepted?.ExportId);
        Assert.Equal(1, scheduler.Calls);
        Assert.Empty(app.Events());

        // The same request carried the planted values; the framework's records do not contain them either.
        IReadOnlyList<FakeLogRecord> all = app.Logs.GetSnapshot();
        Assert.Contains(all, r => r.Category != ExportLog.Category);
        string captured = CapturedText.OfAll(all);

        foreach (string planted in Planted.Values)
        {
            Assert.DoesNotContain(planted, captured, StringComparison.Ordinal);
        }
    }
}
```
