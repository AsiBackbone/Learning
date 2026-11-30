[CmdletBinding()]
param(
    [string]$SiteDirectory,
    [switch]$SelfTest
)

# Validates the shared <meta> Content Security Policy from the organization landing-page standard 3.3.0
# (AsiBackbone/.github#78, issue #556): the exact policy in the DocFX layout override and on every built page,
# placed directly after <meta charset> inside <head> and before any script, style or link; inline scripts covered by
# the policy hash; same-origin external scripts; no inline handlers or javascript: URLs; and the rendered DocFX theme
# bootstrap still matching the hash. The policy checks match the Framework's, Template's and Reference
# Application's validators (AsiBackbone/AsiBackbone#990, AsiBackbone/NetCoreApplicationTemplate#773,
# AsiBackbone/ReferenceApplication#201).

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot

# The text must equal the standard exactly; a policy change starts in AsiBackbone/.github, not here.
$contentSecurityPolicy = "default-src 'self'; script-src 'self' 'sha256-EqCpmPzzL1OBCKRrI480jhMLWMTYbVQgeZZftbEm4yE='; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self' data:; connect-src 'self'; object-src 'none'; base-uri 'self'; form-action 'self'"
$contentSecurityPolicyElement = "<meta http-equiv=`"Content-Security-Policy`" content=`"$contentSecurityPolicy`">"
$contentSecurityPolicyScriptHashes = @([regex]::Matches($contentSecurityPolicy, "'sha256-(?<hash>[A-Za-z0-9+/=]+)'") | ForEach-Object { $_.Groups['hash'].Value })

# The DocFX modern theme bootstrap is the only inline script the policy allows; its rendered
# text is what the policy hash covers.
$themeScriptMarker = "const theme = localStorage.getItem('theme')"

# Generator-produced reports copied under the site are outside the landing-page standard.
$generatorReportDirectories = @('coverage', 'mutation')

# A small HTML tokenizer for the policy checks. It is not a full HTML parser, but it reads markup the way a browser
# does in the respects the checks depend on: comments are inert, quoted attribute values may contain '>' or text that
# looks like another attribute, character references are decoded, and an end tag may contain whitespace.
# A comment ends at the first "-->" or "--!>"; "<!-->" and "<!--->" are complete empty comments, as in the HTML
# tokenizer. An unterminated comment runs to the end of the document.
$htmlCommentPattern = '<!--(?:-?>|[\s\S]*?(?:--!?>|\z))'
$htmlScriptPattern = '<script(?=[\s/>])(?<attributes>(?:"[^"]*"|''[^'']*''|[^''">])*)>(?<body>[\s\S]*?)(?:</script(?=[\s/>])[^>]*>|\z)'
$htmlTagPattern = '<(?<name>[A-Za-z][A-Za-z0-9:-]*)(?<attributes>(?:"[^"]*"|''[^'']*''|[^''">])*)>'
# Elements whose content a browser reads as text, not markup (raw text and escapable raw text, plus plaintext, which
# runs to the end of the document, since no end tag closes it). A "<!--" or "<script>" inside them is text.
$htmlTextElementPattern = '<(?<textname>style|textarea|title|xmp|iframe|noembed|noframes|noscript)(?=[\s/>])(?<attributes>(?:"[^"]*"|''[^'']*''|[^''">])*)>[\s\S]*?(?:</\k<textname>(?=[\s/>])[^>]*>|\z)|<(?<textname>plaintext)(?=[\s/>])(?<attributes>(?:"[^"]*"|''[^'']*''|[^''">])*)>[\s\S]*'
$htmlAttributePattern = '(?<name>[^\s"''>/=]+)(?:\s*=\s*(?:"(?<value>[^"]*)"|''(?<value>[^'']*)''|(?<value>[^\s"''=<>`]+)))?'
$regexIgnoreCase = [Text.RegularExpressions.RegexOptions]::IgnoreCase

# Comments, script elements, text elements, other start tags and end tags are read in one left-to-right pass, as a
# browser does: whichever starts first wins. A comment hides a script or tag inside it; comment-like text inside a
# script body, a text element such as <textarea> or <style>, or a quoted attribute value is just text, so it cannot
# swallow the rest of the page. End tags are tokens so the placement check can tell where <head> ends.
$htmlEndTagPattern = '</(?<endname>[A-Za-z][A-Za-z0-9:-]*)[^>]*>'
$htmlRawTextPattern = "(?<comment>$htmlCommentPattern)|(?<script>$htmlScriptPattern)|(?<text>$htmlTextElementPattern)|(?<tag>$htmlTagPattern)|(?<endtag>$htmlEndTagPattern)"

function Remove-HtmlComments {
    param([string]$Content)

    return [regex]::Replace($Content, $htmlRawTextPattern, {
        param($m)
        if ($m.Groups['comment'].Success) { '' } else { $m.Value }
    }, $regexIgnoreCase)
}

function Get-HtmlAttributes {
    param([string]$AttributeText)

    $attributes = [ordered]@{}
    foreach ($match in [regex]::Matches($AttributeText, $htmlAttributePattern)) {
        $attributeName = $match.Groups['name'].Value.ToLowerInvariant()
        # As in HTML, the first occurrence of a repeated attribute wins.
        if (-not $attributes.Contains($attributeName)) {
            $attributes[$attributeName] = [System.Net.WebUtility]::HtmlDecode($match.Groups['value'].Value)
        }
    }

    return $attributes
}

# Returns tags whose name matches $NamePattern and whose raw attribute text matches $AttributePrefilter. Callers pass
# a prefilter that over-matches (it only skips tags that cannot fail their check), which keeps large API pages fast.
function Get-HtmlTags {
    param(
        [string]$Content,
        [string]$NamePattern = '.',
        [string]$AttributePrefilter = '.'
    )

    $tags = [System.Collections.Generic.List[object]]::new()
    foreach ($match in [regex]::Matches($Content, $htmlRawTextPattern, $regexIgnoreCase)) {
        if ($match.Groups['comment'].Success -or $match.Groups['endtag'].Success) {
            continue
        }

        # Script and text-element matches cover their bodies, so text inside them is never read as tags; only the
        # opening tag's attributes are checked.
        $tagName = if ($match.Groups['script'].Success) { 'script' }
            elseif ($match.Groups['text'].Success) { $match.Groups['textname'].Value }
            else { $match.Groups['name'].Value }
        $attributeText = $match.Groups['attributes'].Value
        if ($tagName -match $NamePattern -and $attributeText -match $AttributePrefilter) {
            $tags.Add([pscustomobject]@{
                Name = $tagName.ToLowerInvariant()
                Attributes = Get-HtmlAttributes $attributeText
            })
        }
    }

    return $tags
}

# Content of these elements is not part of the document as the checks need it: <template> content is inert, and
# <svg> and <math> are foreign content, so a <head>, <meta> or theme script inside them has no document effect.
$inertContainerElements = @('svg', 'math', 'template')

function Test-SelfClosingTag {
    param([System.Text.RegularExpressions.Match]$Token)

    # A trailing slash marks a self-closing tag only outside an attribute value: HTML reads <svg data-x=foo/> as an
    # open <svg> whose unquoted value is "foo/".
    $text = $Token.Groups['attributes'].Value.TrimEnd()
    return $text.EndsWith('/') -and $text -notmatch '=\s*[^\s"''=<>`]+$'
}

# HTML ignores the self-closing slash on <template>, so it always opens inert content; a self-closing <svg/> or
# <math/> opens nothing.
function Test-OpensInertContainer {
    param([System.Text.RegularExpressions.Match]$Token)

    if (-not $Token.Groups['tag'].Success) {
        return $false
    }

    $name = $Token.Groups['name'].Value.ToLowerInvariant()
    return $name -in $inertContainerElements -and ($name -eq 'template' -or -not (Test-SelfClosingTag $Token))
}

# Start tags the HTML parser keeps in <head>; any other start tag, or non-whitespace text, ends the head.
$headContentElements = @('base', 'basefont', 'bgsound', 'link', 'meta', 'noframes', 'noscript', 'script', 'style', 'template', 'title', 'html', 'head')

function Test-ContentSecurityPolicyPlacement {
    param([string]$Content, [string]$Name, [System.Collections.Generic.List[string]]$Errors)

    # Every placement check works on the tokenizer's view of the page, so a policy, charset or resource that is only
    # text (inside a comment, a <title>, a <textarea> or a quoted attribute) neither satisfies nor fails a check.
    $policyToken = $null
    $tokenBeforePolicy = $null
    $policyCount = 0
    $firstResource = $null
    $previousToken = $null
    $headOpen = $false
    $headClosed = $false
    $policyInHead = $false
    # Open <svg>, <math> and <template> elements, innermost last. Only a matching end tag closes the innermost one; an
    # unmatched end tag inside inert content is ignored, as the HTML parser does.
    $inertStack = [System.Collections.Generic.List[string]]::new()
    $textStart = 0
    foreach ($token in [regex]::Matches($Content, $htmlRawTextPattern, $regexIgnoreCase)) {
        # Non-whitespace text in or before the head ends it: before <head>, the parser implies the head and then
        # leaves it for the body, so a later <head> tag is ignored. A doctype, a processing instruction or a template
        # Mustache tag is not text.
        if ($inertStack.Count -eq 0 -and -not $headClosed) {
            $text = $Content.Substring($textStart, $token.Index - $textStart)
            $text = [regex]::Replace($text, '<[!?][^>]*>|\{\{[\s\S]*?\}\}', '')
            # Only ASCII whitespace is whitespace to the HTML parser; a no-break space is text.
            if ($text -match '[^\t\n\f\r ]') {
                $headClosed = $true
            }
        }

        $textStart = $token.Index + $token.Length
        if ($token.Groups['comment'].Success) {
            continue
        }

        if ($token.Groups['endtag'].Success) {
            $endName = $token.Groups['endname'].Value.ToLowerInvariant()
            if ($inertStack.Count -gt 0) {
                if ($endName -eq $inertStack[$inertStack.Count - 1]) {
                    $inertStack.RemoveAt($inertStack.Count - 1)
                }
            }
            elseif ($endName -eq 'head') {
                $headClosed = $true
            }

            $previousToken = $token
            continue
        }

        $tokenName = if ($token.Groups['script'].Success) { 'script' }
            elseif ($token.Groups['text'].Success) { $token.Groups['textname'].Value.ToLowerInvariant() }
            else { $token.Groups['name'].Value.ToLowerInvariant() }

        # Inside <svg>, <math> or <template>, nothing affects the document head, its policy or its resources. An <svg>
        # or <math> start tag, self-closing or not, also ends the head, as a browser moves to the body for it.
        $isContainer = $tokenName -in $inertContainerElements -and $token.Groups['tag'].Success
        if ($inertStack.Count -gt 0 -or $isContainer) {
            if ($inertStack.Count -eq 0 -and $isContainer -and $tokenName -ne 'template') {
                $headClosed = $true
            }

            if (Test-OpensInertContainer $token) {
                $inertStack.Add($tokenName)
            }

            $previousToken = $token
            continue
        }

        # Any start tag that is not head content ends the head, as the parser reprocesses it in the body. Before an
        # explicit <head>, such a tag makes the parser imply the head and body, so a later <head> tag is ignored.
        if ($tokenName -notin $headContentElements) {
            $headClosed = $true
        }

        if ($tokenName -eq 'head' -and -not $headClosed) {
            $headOpen = $true
        }
        elseif ($tokenName -eq 'body') {
            $headClosed = $true
        }

        if ($null -eq $firstResource -and $tokenName -in @('script', 'style', 'link')) {
            $firstResource = $token
        }

        if ($tokenName -eq 'meta') {
            $attributes = Get-HtmlAttributes $token.Groups['attributes'].Value
            if ($attributes.Contains('http-equiv') -and $attributes['http-equiv'].Trim() -ieq 'Content-Security-Policy') {
                $policyCount++
                if ($null -eq $policyToken) {
                    $policyToken = $token
                    $tokenBeforePolicy = $previousToken
                    $policyInHead = $headOpen -and -not $headClosed
                }
            }
        }

        $previousToken = $token
    }

    if ($policyCount -ne 1) {
        $Errors.Add("$Name must declare exactly one Content-Security-Policy meta element; found $policyCount.")
    }

    if ($null -eq $policyToken -or $policyToken.Value -cne $contentSecurityPolicyElement) {
        $Errors.Add("$Name is missing the exact landing-page standard Content Security Policy element.")
        return
    }

    # Immediately after: the element before the policy is the charset declaration, with only whitespace (or a
    # comment) between them.
    $charsetFirst = $null -ne $tokenBeforePolicy -and $tokenBeforePolicy.Value -ieq '<meta charset="utf-8">'
    if ($charsetFirst) {
        $gapStart = $tokenBeforePolicy.Index + $tokenBeforePolicy.Length
        $gap = Remove-HtmlComments $Content.Substring($gapStart, $policyToken.Index - $gapStart)
        $charsetFirst = $gap -match '^\s*$'
    }

    if (-not $charsetFirst) {
        $Errors.Add("$Name must place the Content Security Policy element immediately after <meta charset=`"utf-8`">.")
    }

    if ($null -ne $firstResource -and $firstResource.Index -lt $policyToken.Index) {
        $Errors.Add("$Name must place the Content Security Policy element before the first <script, <style or <link.")
    }

    # Browsers ignore a Content-Security-Policy meta element outside <head>.
    if (-not $policyInHead) {
        $Errors.Add("$Name must place the Content Security Policy element inside <head>, before </head> or <body>.")
    }
}

function Get-InlineScriptHash {
    param([string]$ScriptText)

    $bytes = [System.Text.Encoding]::UTF8.GetBytes($ScriptText)
    return [Convert]::ToBase64String([System.Security.Cryptography.SHA256]::HashData($bytes))
}

# script-src 'self': an external script must be a relative URL or one on the organization's own origin.
function Test-SameOriginScriptSource {
    param([string]$Source)

    # As the URL parser does: drop leading and trailing C0 controls and spaces, and remove tabs and newlines anywhere.
    # A decoded "&#x1f;https://..." still loads from that host, while a space inside the host makes the URL invalid.
    $trimmed = [regex]::Replace($Source, '[\t\n\r]', '').Trim([char[]](0..32))
    if ($trimmed.Length -eq 0) {
        return $false
    }

    # A relative path (no scheme, not protocol-relative) stays on the page's own origin.
    $hasScheme = $trimmed -match '^[A-Za-z][A-Za-z0-9+.-]*:'
    $protocolRelative = $trimmed -match '^[/\\]{2}'
    if (-not $hasScheme -and -not $protocolRelative) {
        return $true
    }

    # Otherwise compare the parsed origin, so a query-only path or an explicit :443 is accepted and userinfo such as
    # "https://asibackbone.github.io@evil.example/" is not. Browsers treat '\' as '/' in http(s) URLs.
    $absolute = if ($protocolRelative) { 'https:' + $trimmed } else { $trimmed }
    $uri = $null
    if (-not [Uri]::TryCreate($absolute.Replace('\', '/'), [UriKind]::Absolute, [ref]$uri)) {
        return $false
    }

    return $uri.Scheme -eq 'https' -and $uri.Host -eq 'asibackbone.github.io' -and $uri.Port -eq 443 -and $uri.UserInfo.Length -eq 0
}

# The HTML standard's JavaScript MIME type essences. A script whose type is one of these, empty or absent runs as a
# classic script.
$javaScriptMimeTypes = @(
    'application/ecmascript', 'application/javascript', 'application/x-ecmascript', 'application/x-javascript',
    'text/ecmascript', 'text/javascript', 'text/javascript1.0', 'text/javascript1.1', 'text/javascript1.2',
    'text/javascript1.3', 'text/javascript1.4', 'text/javascript1.5', 'text/jscript', 'text/livescript',
    'text/x-ecmascript', 'text/x-javascript'
)

# Module scripts run; inline import maps and speculation rules are not JavaScript but are still governed by script-src.
$policyGovernedScriptTypes = $javaScriptMimeTypes + @('module', 'importmap', 'speculationrules')

# Follows the HTML standard's script-type rules: anything else (application/json, text/plain, text/template, ...) is
# an inert data block that the browser neither runs nor checks against the policy.
function Test-PolicyGovernedScript {
    param([System.Collections.Specialized.IOrderedDictionary]$Attributes)

    if ($Attributes.Contains('type')) {
        $type = $Attributes['type']
    }
    elseif ($Attributes.Contains('language') -and $Attributes['language'].Length -gt 0) {
        $type = 'text/' + $Attributes['language']
    }
    else {
        $type = ''
    }

    # Compared by MIME essence (before any ';' parameter, whitespace trimmed), ignoring case. The standard matches the
    # whole type string, so a parameter or stray whitespace may make a browser skip the script; checking it anyway errs
    # toward a stricter validator rather than letting a script that does run go unchecked.
    $essence = $type.Split(';')[0].Trim()
    return $essence.Length -eq 0 -or $essence -in $policyGovernedScriptTypes
}

# HTML attributes whose value is a URL a browser may navigate to or load, including legacy and SVG forms. A
# javascript: value in any of them is a script the policy blocks.
$urlValuedAttributes = @(
    'action', 'background', 'cite', 'classid', 'codebase', 'data', 'dynsrc', 'formaction', 'href', 'icon',
    'longdesc', 'lowsrc', 'manifest', 'ping', 'poster', 'profile', 'src', 'usemap', 'xlink:href'
)

# Every inline script the policy governs must be allowed by a policy hash; data blocks such as JSON-LD are skipped.
function Test-InlineScriptHashes {
    param([string]$Content, [string]$Name, [System.Collections.Generic.List[string]]$Errors)

    foreach ($script in [regex]::Matches($Content, $htmlRawTextPattern, $regexIgnoreCase)) {
        if (-not $script.Groups['script'].Success) {
            continue
        }

        $attributes = Get-HtmlAttributes $script.Groups['attributes'].Value
        if (-not (Test-PolicyGovernedScript $attributes)) {
            continue
        }

        if ($attributes.Contains('src')) {
            if (-not (Test-SameOriginScriptSource $attributes['src'])) {
                $Errors.Add("$Name loads a script from '$($attributes['src'])', which script-src 'self' blocks.")
            }

            continue
        }

        $hash = Get-InlineScriptHash $script.Groups['body'].Value
        if ($contentSecurityPolicyScriptHashes -cnotcontains $hash) {
            $Errors.Add("$Name contains an inline script whose SHA-256 ($hash) is not allowed by the Content Security Policy.")
        }
    }

    # Only an on* attribute, a character reference, or a "java" possibly split by whitespace can fail these checks.
    $handlerOrUrlPrefilter = '(?i)on[a-z]|&|j[\x00-\x20]*a[\x00-\x20]*v[\x00-\x20]*a'
    foreach ($tag in Get-HtmlTags $Content -AttributePrefilter $handlerOrUrlPrefilter) {
        foreach ($attribute in $tag.Attributes.GetEnumerator()) {
            if ($attribute.Key -match '^on[a-z]+$') {
                $Errors.Add("$Name has an inline '$($attribute.Key)' event handler on <$($tag.Name)>, which the Content Security Policy blocks.")
            }

            # Only attributes whose value a browser treats as a URL can carry a javascript: URL; text such as
            # data-example="javascript:..." or an aria-label is not navigated to. Browsers decode character references
            # and ignore ASCII whitespace and control characters in a URL scheme.
            if ($attribute.Key -notin $urlValuedAttributes) {
                continue
            }

            $url = [regex]::Replace($attribute.Value, '[\x00-\x20]', '')
            if ($url.StartsWith('javascript:', [StringComparison]::OrdinalIgnoreCase)) {
                $Errors.Add("$Name has a javascript: URL in the '$($attribute.Key)' attribute of <$($tag.Name)>, which the Content Security Policy blocks.")
            }
        }
    }
}

function Test-BuiltThemeScript {
    param([string]$Content, [System.Collections.Generic.List[string]]$Errors)

    # Taken from the tokenizer's real script elements, so a copy in a comment, a <textarea>, an inert <template> or
    # foreign <svg> or <math> content does not count.
    $themeScript = $null
    $inertStack = [System.Collections.Generic.List[string]]::new()
    foreach ($token in [regex]::Matches($Content, $htmlRawTextPattern, $regexIgnoreCase)) {
        if (Test-OpensInertContainer $token) {
            $inertStack.Add($token.Groups['name'].Value.ToLowerInvariant())
            continue
        }

        # Only a matching end tag closes the innermost open container; an unmatched one is ignored.
        if ($token.Groups['endtag'].Success -and $inertStack.Count -gt 0 -and
            $token.Groups['endname'].Value.ToLowerInvariant() -eq $inertStack[$inertStack.Count - 1]) {
            $inertStack.RemoveAt($inertStack.Count - 1)
            continue
        }

        if ($inertStack.Count -eq 0 -and $token.Groups['script'].Success -and $token.Groups['attributes'].Value.Trim().Length -eq 0 -and
            $token.Groups['body'].Value.Contains($themeScriptMarker, [StringComparison]::Ordinal)) {
            $themeScript = $token
            break
        }
    }

    if ($null -eq $themeScript) {
        $Errors.Add('built index.html does not render the DocFX inline theme script.')
        return
    }

    $hash = Get-InlineScriptHash $themeScript.Groups['body'].Value
    if ($contentSecurityPolicyScriptHashes -cnotcontains $hash) {
        $Errors.Add("built index.html renders a theme script with SHA-256 $hash, which the Content Security Policy does not allow; a DocFX or layout change altered the script.")
    }
}

function Test-BuiltSitePolicy {
    param(
        [string]$SiteRoot,
        [System.Collections.Generic.List[string]]$Errors,
        [bool]$RequireApiPages = $true
    )

    $pages = @(Get-ChildItem -LiteralPath $SiteRoot -Recurse -File -Filter '*.html' | Where-Object {
        $relative = [System.IO.Path]::GetRelativePath($SiteRoot, $_.FullName).Replace('\', '/')
        $generatorReportDirectories -notcontains $relative.Split('/')[0]
    })

    $checkedApiPages = 0
    $checkedPages = 0
    foreach ($page in $pages) {
        $relative = [System.IO.Path]::GetRelativePath($SiteRoot, $page.FullName).Replace('\', '/')
        $content = Get-Content -LiteralPath $page.FullName -Raw

        # The "default" template still emits toc.html table-of-contents fragments. They have no document head,
        # and the modern template loads toc.json instead, so they are not pages the policy applies to.
        if ($page.Name -eq 'toc.html' -and $content -notmatch '(?i)<html[\s>]') {
            continue
        }

        if ($relative.StartsWith('api/', [StringComparison]::Ordinal)) {
            $checkedApiPages++
        }

        $checkedPages++
        Test-ContentSecurityPolicyPlacement $content "built $relative" $Errors
        Test-InlineScriptHashes $content "built $relative" $Errors
    }

    if ($checkedPages -eq 0) {
        $Errors.Add('built site has no HTML pages to check for the Content Security Policy.')
    }

    # Counted after fragment exclusion, so a site whose api/ folder holds only skipped fragments still fails.
    if ($RequireApiPages -and $checkedApiPages -eq 0) {
        $Errors.Add('built site has no generated API pages to check for the Content Security Policy.')
    }
}

function Test-LayoutPolicy {
    param(
        [string]$Content,
        [System.Collections.Generic.List[string]]$Errors,
        [string]$Name = 'docs/templates/layout/_master.tmpl'
    )

    # Mustache comments are removed when DocFX renders the template, so markup mentioned in one is not markup.
    $rendered = [regex]::Replace($Content, '\{\{![\s\S]*?\}\}', '')
    Test-ContentSecurityPolicyPlacement $rendered $Name $Errors
}

function Test-DocFxAnalytics {
    param([string]$Content, [System.Collections.Generic.List[string]]$Errors)

    if ($Content.Contains('"_googleAnalyticsTagId"', [StringComparison]::Ordinal)) {
        $Errors.Add('docs/docfx.json must not set _googleAnalyticsTagId; the Content Security Policy blocks third-party analytics.')
    }
}

function Invoke-SelfTest {
    # A minimal layout override around the policy, with the head markup that follows it in the real template.
    $validLayout = (@(
        '{{!This file is based on the DocFX modern template v2.81.0.}}'
        '<!DOCTYPE html>'
        '<html {{#_lang}}lang="{{_lang}}"{{/_lang}}>'
        '<head>'
        '<meta charset="utf-8">'
        "    $contentSecurityPolicyElement"
        '{{#_canonicalUrl}}<link rel="canonical" href="{{_canonicalUrl}}">{{/_canonicalUrl}}'
        '</head>'
    )) -join "`n"
    $policyAfterLink = $validLayout.Replace("<meta charset=`"utf-8`">`n    $contentSecurityPolicyElement", '<meta charset="utf-8">').Replace('<link rel="canonical" href="{{_canonicalUrl}}">{{/_canonicalUrl}}', "<link rel=`"canonical`" href=`"{{_canonicalUrl}}`">{{/_canonicalUrl}}`n$contentSecurityPolicyElement")
    # The redirect-page override, as DocFX renders redirect_url pages from it.
    $validRedirect = (@(
        '{{!This file is based on the DocFX default template v2.81.0 Redirection.html.primary.tmpl.}}'
        '<!DOCTYPE html>'
        '<html {{#_lang}}lang="{{_lang}}"{{/_lang}}>'
        '  <head>'
        '    <meta charset="utf-8">'
        "    $contentSecurityPolicyElement"
        "    <meta http-equiv=`"refresh`" content=`"0;URL='{{redirect_url}}'`">"
        '  </head>'
        '</html>'
    )) -join "`n"
    $reorderedPolicy = $validLayout.Replace("object-src 'none'; base-uri 'self'", "base-uri 'self'; object-src 'none'")

    # The theme script exactly as DocFX 2.81.0 renders it from the layout; its hash is the one in the policy.
    $themeScriptBody = "`n        const theme = localStorage.getItem('theme') || 'auto'`n        document.documentElement.setAttribute('data-bs-theme', theme === 'auto' ? (window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light') : theme)`n      "
    $validPolicyPage = (@(
        '<!DOCTYPE html>'
        '<html lang="en">'
        '<head>'
        '<meta charset="utf-8">'
        $contentSecurityPolicyElement
        '<title>Page</title>'
        '<link rel="stylesheet" href="public/main.css">'
        '<script type="module" src="./public/docfx.min.js"></script>'
        "<script>$themeScriptBody</script>"
        '<script type="application/ld+json">{"@context":"https://schema.org"}</script>'
        '</head>'
        '<body><main></main></body>'
        '</html>'
    )) -join "`n"
    $alteredThemePage = $validPolicyPage.Replace("|| 'auto'", "|| 'light'")
    $siteRootValid = Join-Path ([System.IO.Path]::GetTempPath()) ("asibackbone-csp-selftest-" + [guid]::NewGuid().ToString('N'))
    $siteRootMissingPolicy = "$siteRootValid-missing"
    foreach ($root in @($siteRootValid, $siteRootMissingPolicy)) {
        New-Item -ItemType Directory -Path (Join-Path $root 'api'), (Join-Path $root 'coverage') -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $root 'index.html') -Value $validPolicyPage -NoNewline
        Set-Content -LiteralPath (Join-Path $root 'coverage/index.html') -Value '<html><script>alert(1)</script></html>' -NoNewline
        Set-Content -LiteralPath (Join-Path $root 'api/toc.html') -Value '<div id="sidetoggle"><input onkeypress="return false;"></div>' -NoNewline
    }

    # Copied before the generated API page is added, so its api/ folder holds only the skipped toc.html fragment.
    $siteRootApiFragmentOnly = "$siteRootValid-apifragment"
    Copy-Item -LiteralPath $siteRootValid -Destination $siteRootApiFragmentOnly -Recurse

    Set-Content -LiteralPath (Join-Path $siteRootValid 'api/Type.html') -Value $validPolicyPage -NoNewline
    Set-Content -LiteralPath (Join-Path $siteRootMissingPolicy 'api/Type.html') -Value $validPolicyPage.Replace($contentSecurityPolicyElement, '') -NoNewline

    # Otherwise valid, so the only defect is a full document named toc.html without the policy.
    $siteRootFullTocPage = "$siteRootValid-tocpage"
    Copy-Item -LiteralPath $siteRootValid -Destination $siteRootFullTocPage -Recurse
    Set-Content -LiteralPath (Join-Path $siteRootFullTocPage 'toc.html') -Value $validPolicyPage.Replace($contentSecurityPolicyElement, '') -NoNewline
    $siteRootEmpty = "$siteRootValid-empty"
    New-Item -ItemType Directory -Path $siteRootEmpty -Force | Out-Null

    $cases = @(
        @{ Name = 'valid layout template'; Check = { param($e) Test-LayoutPolicy $validLayout $e }; Pass = $true }
        @{ Name = 'valid redirect template'; Check = { param($e) Test-LayoutPolicy $validRedirect $e 'redirect' }; Pass = $true }
        @{ Name = 'template comment mentioning head markup'; Check = { param($e) Test-LayoutPolicy $validRedirect.Replace('<!DOCTYPE html>', "{{!adds the policy after <meta charset> and before <link>}}`n<!DOCTYPE html>") $e 'redirect' }; Pass = $true }
        @{ Name = 'redirect template without Content Security Policy'; Check = { param($e) Test-LayoutPolicy $validRedirect.Replace("$contentSecurityPolicyElement`n", '') $e 'redirect' }; Pass = $false }
        @{ Name = 'redirect template with policy after refresh'; Check = { param($e) Test-LayoutPolicy $validRedirect.Replace("$contentSecurityPolicyElement`n    <meta http-equiv=`"refresh`" content=`"0;URL='{{redirect_url}}'`">", "<meta http-equiv=`"refresh`" content=`"0;URL='{{redirect_url}}'`">`n    $contentSecurityPolicyElement") $e 'redirect' }; Pass = $false }
        @{ Name = 'built site without API pages when they are optional'; Check = { param($e) Test-BuiltSitePolicy $siteRootApiFragmentOnly $e $false }; Pass = $true }
        @{ Name = 'built site with no HTML pages'; Check = { param($e) Test-BuiltSitePolicy $siteRootEmpty $e $false }; Pass = $false }
        @{ Name = 'DocFX metadata without analytics'; Check = { param($e) Test-DocFxAnalytics '{ "build": { "globalMetadata": { "_appTitle": "Learning" } } }' $e }; Pass = $true }
        @{ Name = 'DocFX metadata with analytics'; Check = { param($e) Test-DocFxAnalytics '{ "build": { "globalMetadata": { "_googleAnalyticsTagId": "G-TEST" } } }' $e }; Pass = $false }
        @{ Name = 'layout template without Content Security Policy'; Check = { param($e) Test-LayoutPolicy $validLayout.Replace($contentSecurityPolicyElement, '') $e }; Pass = $false }
        @{ Name = 'layout template with reordered Content Security Policy'; Check = { param($e) Test-LayoutPolicy $reorderedPolicy $e }; Pass = $false }
        @{ Name = 'layout template with Content Security Policy after link'; Check = { param($e) Test-LayoutPolicy $policyAfterLink $e }; Pass = $false }
        @{ Name = 'layout template with duplicate Content Security Policy'; Check = { param($e) Test-LayoutPolicy ($validLayout + "`n" + $contentSecurityPolicyElement) $e }; Pass = $false }
        @{ Name = 'valid built theme script'; Check = { param($e) Test-BuiltThemeScript $validPolicyPage $e }; Pass = $true }
        @{ Name = 'built theme script changed'; Check = { param($e) Test-BuiltThemeScript $alteredThemePage $e }; Pass = $false }
        @{ Name = 'built theme script missing'; Check = { param($e) Test-BuiltThemeScript $validPolicyPage.Replace($themeScriptMarker, 'const other = 1') $e }; Pass = $false }
        @{ Name = 'valid built page inline scripts'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage 'page' $e }; Pass = $true }
        @{ Name = 'built page with unhashed inline script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script>console.log('x')</script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with event handler'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main onclick="x()">') 'page' $e }; Pass = $false }
        @{ Name = 'built page with javascript URL'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><a href="javascript:void(0)">x</a>') 'page' $e }; Pass = $false }
        @{ Name = 'valid built site policy (generator reports excluded)'; Check = { param($e) Test-BuiltSitePolicy $siteRootValid $e }; Pass = $true }
        @{ Name = 'built API page without Content Security Policy'; Check = { param($e) Test-BuiltSitePolicy $siteRootMissingPolicy $e }; Pass = $false }
        @{ Name = 'built full page named toc.html without Content Security Policy'; Check = { param($e) Test-BuiltSitePolicy $siteRootFullTocPage $e }; Pass = $false }
        @{ Name = 'built site whose api folder holds only a toc fragment'; Check = { param($e) Test-BuiltSitePolicy $siteRootApiFragmentOnly $e }; Pass = $false }
        @{ Name = 'built page with second policy after another attribute'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace('<title>', "<meta name=`"x`" http-equiv=`"Content-Security-Policy`" content=`"default-src *`">`n<title>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with inline script behind data-src'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script data-src=`"x`">alert(1)</script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with inline script behind data-type'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script data-type=`"application/json`">alert(1)</script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with javascript formaction'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><form><button formaction="javascript:alert(1)">x</button></form>') 'page' $e }; Pass = $false }
        @{ Name = 'built page whose only policy is commented out'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace($contentSecurityPolicyElement, "<!-- $contentSecurityPolicyElement -->") 'page' $e }; Pass = $false }
        @{ Name = 'built page with an inert commented-out second policy'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace('<title>', "<!-- <meta http-equiv=`"Content-Security-Policy`" content=`"default-src *`"> -->`n<title>") 'page' $e }; Pass = $true }
        @{ Name = 'built page with policy attribute value containing >'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace('<title>', "<meta name=`"a>b`" http-equiv=`"Content-Security-Policy`" content=`"default-src *`">`n<title>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with whitespace in script end tag'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script>alert(1)</script >`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with src= inside a data attribute value'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script data-note=`"x src=foo`">alert(1)</script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with third-party script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`"https://cdn.example.com/x.js`"></script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with protocol-relative script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`"//cdn.example.com/x.js`"></script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with data: script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`"data:text/javascript,alert(1)`"></script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with same-origin absolute script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`"https://asibackbone.github.io/AsiBackbone/public/x.js`"></script>`n</head>") 'page' $e }; Pass = $true }
        @{ Name = 'built page with character-encoded javascript URL'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><a href="java&#x73;cript:alert(1)">x</a>') 'page' $e }; Pass = $false }
        @{ Name = 'built page with tab-split javascript URL'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', "<main><a href=`"java`tscript:alert(1)`">x</a>") 'page' $e }; Pass = $false }
        @{ Name = 'built page mentioning javascript: in text'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><p>Never use javascript: URLs or onclick= handlers.</p>') 'page' $e }; Pass = $true }
        @{ Name = 'built page with comment opener in a data block before an inline script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script type=`"application/json`">{`"text`":`"<!--`"}</script><script>alert(1)</script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with comment opener in a data block before an event handler'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script type=`"application/json`">{`"text`":`"<!--`"}</script>`n</head>").Replace('<main>', '<main onclick="x()">') 'page' $e }; Pass = $false }
        @{ Name = 'built page with an inline script inside a comment'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<!-- <script>alert(1)</script> -->`n</head>") 'page' $e }; Pass = $true }
        @{ Name = 'built page with JSON data block carrying a charset parameter'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script type=`"Application/JSON; charset=utf-8`">{`"a`":1}</script>`n</head>") 'page' $e }; Pass = $true }
        @{ Name = 'built page with comment opener in an attribute before an event handler'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main data-note="<!--"><button onclick="x()">x</button>') 'page' $e }; Pass = $false }
        @{ Name = 'built page with comment opener in an attribute before an inline script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', "<main data-note='<!--'><script>alert(1)</script>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with comment opener in an attribute before a second policy'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace('<title>', "<meta name=`"x`" content=`"<!--`">`n<meta http-equiv=`"Content-Security-Policy`" content=`"default-src *`">`n<title>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with text/plain data block'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script type=`"text/plain`">not run</script>`n</head>") 'page' $e }; Pass = $true }
        @{ Name = 'built page with text/template data block'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script type=`"text/template`"><p>{{name}}</p></script>`n</head>") 'page' $e }; Pass = $true }
        @{ Name = 'built page with inline module script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script type=`"module`">import './x.js'</script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with inline import map'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script type=`"importmap`">{`"imports`":{}}</script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with mixed-case JavaScript type'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script type=`" Text/JavaScript `">alert(1)</script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with comment opener in a textarea before an inline script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><textarea><!--</textarea><script>alert(1)</script>') 'page' $e }; Pass = $false }
        @{ Name = 'built page with comment opener in a title before an event handler'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<title>Page</title>', '<title>a <!-- b</title>').Replace('<main>', '<main onclick="x()">') 'page' $e }; Pass = $false }
        @{ Name = 'built page with comment opener in a style block before an inline script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<style>/* <!-- */ p { color: red; }</style>`n<script>alert(1)</script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with comment opener in a title before a second policy'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace('<title>Page</title>', "<title>a <!-- b</title>`n<meta http-equiv=`"Content-Security-Policy`" content=`"default-src *`">") 'page' $e }; Pass = $false }
        @{ Name = 'built page with script markup as textarea text'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><textarea><script>alert(1)</script></textarea>') 'page' $e }; Pass = $true }
        @{ Name = 'built page with event handler on a textarea'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><textarea onfocus="x()">text</textarea>') 'page' $e }; Pass = $false }
        @{ Name = 'built page with same-origin query-only script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`"https://asibackbone.github.io?bundle=1`"></script>`n</head>") 'page' $e }; Pass = $true }
        @{ Name = 'built page with same-origin script on explicit port 443'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`"https://ASIBACKBONE.github.io:443/AsiBackbone/public/x.js`"></script>`n</head>") 'page' $e }; Pass = $true }
        @{ Name = 'built page with same-origin protocol-relative script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`"//asibackbone.github.io/AsiBackbone/public/x.js`"></script>`n</head>") 'page' $e }; Pass = $true }
        @{ Name = 'built page with userinfo-disguised third-party script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`"https://asibackbone.github.io@evil.example/x.js`"></script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with lookalike-host script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`"https://asibackbone.github.io.evil.example/x.js`"></script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with same-host script on another port'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`"https://asibackbone.github.io:8443/x.js`"></script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with same-host plain-http script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`"http://asibackbone.github.io/x.js`"></script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with an inline script after an abrupt empty comment'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><!--><script>alert(1)</script><!-- later -->') 'page' $e }; Pass = $false }
        @{ Name = 'built page with an inline script after a dash empty comment'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><!---><script>alert(1)</script><!-- later -->') 'page' $e }; Pass = $false }
        @{ Name = 'built page with an inline script after a bang-terminated comment'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><!-- note --!><script>alert(1)</script><!-- later -->') 'page' $e }; Pass = $false }
        @{ Name = 'built page with an inline script inside a normal comment'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><!-- <script>alert(1)</script> -->') 'page' $e }; Pass = $true }
        @{ Name = 'built page with text before the head tag'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<head>`n", "stray text`n<head>`n") 'page' $e }; Pass = $false }
        @{ Name = 'built page with a no-break space before the head tag'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<head>`n", "$([char]0x00A0)`n<head>`n") 'page' $e }; Pass = $false }
        @{ Name = 'built page with a doctype and template tags before the head'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace('<html lang="en">', "{{!a template note}}`n<html lang=`"en`">") 'page' $e }; Pass = $true }
        @{ Name = 'built page with body content before the head tag'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<head>`n", "<div></div>`n<head>`n") 'page' $e }; Pass = $false }
        @{ Name = 'built theme script after an unmatched svg end tag inside a template'; Check = { param($e) Test-BuiltThemeScript $validPolicyPage.Replace("<script>$themeScriptBody</script>", "<template><div></svg><script>$themeScriptBody</script></template>") $e }; Pass = $false }
        @{ Name = 'built page with a policy after an unmatched end tag inside a head template'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<meta charset=`"utf-8`">`n$contentSecurityPolicyElement", "<template></math><meta charset=`"utf-8`">`n$contentSecurityPolicyElement</template>") 'page' $e }; Pass = $false }
        @{ Name = 'built theme script after nested containers close'; Check = { param($e) Test-BuiltThemeScript $validPolicyPage.Replace("<script>$themeScriptBody</script>", "<template><svg></svg></template><script>$themeScriptBody</script>") $e }; Pass = $true }
        @{ Name = 'built page with a policy after a template whose unquoted value ends in a slash'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<meta charset=`"utf-8`">`n$contentSecurityPolicyElement", "<template data-x=foo/><meta charset=`"utf-8`">`n$contentSecurityPolicyElement") 'page' $e }; Pass = $false }
        @{ Name = 'built theme script after an svg whose unquoted value ends in a slash'; Check = { param($e) Test-BuiltThemeScript $validPolicyPage.Replace("<script>$themeScriptBody</script>", "<svg data-x=foo/><script>$themeScriptBody</script>") $e }; Pass = $false }
        @{ Name = 'built theme script after a self-closing svg with a spaced slash'; Check = { param($e) Test-BuiltThemeScript $validPolicyPage.Replace("<script>$themeScriptBody</script>", "<svg width=10 /><script>$themeScriptBody</script>") $e }; Pass = $true }
        @{ Name = 'built theme script after a self-closing svg with a quoted value'; Check = { param($e) Test-BuiltThemeScript $validPolicyPage.Replace("<script>$themeScriptBody</script>", "<svg data-x=`"foo`"/><script>$themeScriptBody</script>") $e }; Pass = $true }
        @{ Name = 'built page with body content in the head before the policy'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<meta charset=`"utf-8`">`n$contentSecurityPolicyElement", "<div></div>`n<meta charset=`"utf-8`">`n$contentSecurityPolicyElement") 'page' $e }; Pass = $false }
        @{ Name = 'built page with text in the head before the policy'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<meta charset=`"utf-8`">`n$contentSecurityPolicyElement", "stray text`n<meta charset=`"utf-8`">`n$contentSecurityPolicyElement") 'page' $e }; Pass = $false }
        @{ Name = 'built page with a self-closing svg in the head before the policy'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<meta charset=`"utf-8`">`n$contentSecurityPolicyElement", "<svg/>`n<meta charset=`"utf-8`">`n$contentSecurityPolicyElement") 'page' $e }; Pass = $false }
        @{ Name = 'built page with head elements before the charset'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<head>`n", "<head>`n<base href=`"/`"><noscript></noscript>`n") 'page' $e }; Pass = $true }
        @{ Name = 'built theme script after a self-closing template'; Check = { param($e) Test-BuiltThemeScript $validPolicyPage.Replace("<script>$themeScriptBody</script>", "<template/><script>$themeScriptBody</script>") $e }; Pass = $false }
        @{ Name = 'built theme script only inside svg'; Check = { param($e) Test-BuiltThemeScript $validPolicyPage.Replace("<script>$themeScriptBody</script>", "<svg><script>$themeScriptBody</script></svg>") $e }; Pass = $false }
        @{ Name = 'built theme script only inside math'; Check = { param($e) Test-BuiltThemeScript $validPolicyPage.Replace("<script>$themeScriptBody</script>", "<math><script>$themeScriptBody</script></math>") $e }; Pass = $false }
        @{ Name = 'built theme script after a self-closing svg'; Check = { param($e) Test-BuiltThemeScript $validPolicyPage.Replace("<script>$themeScriptBody</script>", "<svg/><script>$themeScriptBody</script>") $e }; Pass = $true }
        @{ Name = 'built page whose charset and policy are both inside a head template'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<meta charset=`"utf-8`">`n$contentSecurityPolicyElement", "<template><meta charset=`"utf-8`">`n$contentSecurityPolicyElement</template>") 'page' $e }; Pass = $false }
        @{ Name = 'built page whose only policy is in an svg head'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<meta charset=`"utf-8`">`n$contentSecurityPolicyElement`n", '').Replace('<body><main>', "<body><svg><head><meta charset=`"utf-8`">$contentSecurityPolicyElement</head></svg><main>") 'page' $e }; Pass = $false }
        @{ Name = 'built page whose policy is inside a template in the head'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<meta charset=`"utf-8`">`n$contentSecurityPolicyElement", "<meta charset=`"utf-8`">`n<template>$contentSecurityPolicyElement</template>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with an inert policy copy in a body template'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace('<body><main>', "<body><template><meta http-equiv=`"Content-Security-Policy`" content=`"default-src *`"></template><main>") 'page' $e }; Pass = $true }
        @{ Name = 'built page with a self-closing svg in the body'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace('<body><main>', '<body><svg/><main>') 'page' $e }; Pass = $true }
        @{ Name = 'built theme script only inside a template'; Check = { param($e) Test-BuiltThemeScript $validPolicyPage.Replace("<script>$themeScriptBody</script>", "<template><script>$themeScriptBody</script></template>") $e }; Pass = $false }
        @{ Name = 'built page with a space inside a same-origin script host'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`"https://asibackbone.github.io /x.js`"></script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with a tab inside a same-origin script path'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`" https://asibackbone.github.io/Asi`tBackbone/x.js `"></script>`n</head>") 'page' $e }; Pass = $true }
        @{ Name = 'built page with charset and policy in the body'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<meta charset=`"utf-8`">`n$contentSecurityPolicyElement`n", '').Replace('<body><main>', "<body><meta charset=`"utf-8`">`n$contentSecurityPolicyElement`n<main>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with charset and policy after the head end tag'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<head>`n<meta charset=`"utf-8`">`n$contentSecurityPolicyElement", "<head></head>`n<meta charset=`"utf-8`">`n$contentSecurityPolicyElement") 'page' $e }; Pass = $false }
        @{ Name = 'built page without a head element'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<head>`n", '').Replace('</head>', '') 'page' $e }; Pass = $false }
        @{ Name = 'built page with a control-prefixed third-party script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`"&#x1f;https://cdn.example.com/x.js`"></script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with a tab-split protocol-relative script'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script src=`"/`t/cdn.example.com/x.js`"></script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built theme script only inside a comment'; Check = { param($e) Test-BuiltThemeScript $validPolicyPage.Replace("<script>$themeScriptBody</script>", "<!-- <script>$themeScriptBody</script> -->") $e }; Pass = $false }
        @{ Name = 'built theme script only as textarea text'; Check = { param($e) Test-BuiltThemeScript $validPolicyPage.Replace("<script>$themeScriptBody</script>", '').Replace('<main>', "<main><textarea><script>$themeScriptBody</script></textarea>") $e }; Pass = $false }
        @{ Name = 'built page with an inert policy copy in a title and the real policy after a link'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<meta charset=`"utf-8`">`n$contentSecurityPolicyElement", "<title><meta charset=`"utf-8`">$contentSecurityPolicyElement</title>`n<meta charset=`"utf-8`">`n<link rel=`"stylesheet`" href=`"x.css`">`n$contentSecurityPolicyElement") 'page' $e }; Pass = $false }
        @{ Name = 'built page with an inert policy copy in a textarea only'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace($contentSecurityPolicyElement, "<textarea>$contentSecurityPolicyElement</textarea>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with a comment between charset and policy'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<meta charset=`"utf-8`">`n$contentSecurityPolicyElement", "<meta charset=`"utf-8`"><!-- policy -->`n$contentSecurityPolicyElement") 'page' $e }; Pass = $true }
        @{ Name = 'built page with an element between charset and policy'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<meta charset=`"utf-8`">`n$contentSecurityPolicyElement", "<meta charset=`"utf-8`">`n<meta name=`"x`" content=`"y`">`n$contentSecurityPolicyElement") 'page' $e }; Pass = $false }
        @{ Name = 'built page with resource-like text in a title before the policy'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<meta charset=`"utf-8`">`n$contentSecurityPolicyElement", "<title><link> <script></title>`n<meta charset=`"utf-8`">`n$contentSecurityPolicyElement") 'page' $e }; Pass = $true }
        @{ Name = 'built page with a style element before the policy'; Check = { param($e) Test-ContentSecurityPolicyPlacement $validPolicyPage.Replace("<meta charset=`"utf-8`">`n$contentSecurityPolicyElement", "<style>p{}</style>`n<meta charset=`"utf-8`">`n$contentSecurityPolicyElement") 'page' $e }; Pass = $false }
        @{ Name = 'built page with markup after a plaintext end tag'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><plaintext>text </plaintext><script>alert(1)</script><a href="javascript:x">x</a>') 'page' $e }; Pass = $true }
        @{ Name = 'built page with event handler on plaintext'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><plaintext onclick="x()">text') 'page' $e }; Pass = $false }
        @{ Name = 'built page with inline speculation rules'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script type=`"speculationrules`">{`"prerender`":[{`"source`":`"list`",`"urls`":[`"next.html`"]}]}</script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with JavaScript type carrying a charset parameter'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script type=`"text/javascript; charset=utf-8`">alert(1)</script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with language attribute carrying trailing whitespace'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script language=`"javascript `">alert(1)</script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with whitespace-only type'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script type=`"  `">alert(1)</script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with javascript language attribute'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('</head>', "<script language=`"javascript`">alert(1)</script>`n</head>") 'page' $e }; Pass = $false }
        @{ Name = 'built page with javascript: text in a data attribute'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main data-example="javascript:example">') 'page' $e }; Pass = $true }
        @{ Name = 'built page with javascript: text in an aria-label'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main aria-label="javascript: tips">') 'page' $e }; Pass = $true }
        @{ Name = 'built page with javascript poster'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><video poster="javascript:x()"></video>') 'page' $e }; Pass = $false }
        @{ Name = 'built page with javascript xlink:href'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><svg><a xlink:href="javascript:x()">x</a></svg>') 'page' $e }; Pass = $false }
        @{ Name = 'built page with javascript URL outside href/src/action'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main><object data="javascript:alert(1)"></object>') 'page' $e }; Pass = $false }
        @{ Name = 'built page with mixed-case event handler'; Check = { param($e) Test-InlineScriptHashes $validPolicyPage.Replace('<main>', '<main OnClick="x()">') 'page' $e }; Pass = $false }
    )

    $failures = [System.Collections.Generic.List[string]]::new()
    foreach ($case in $cases) {
        $caseErrors = [System.Collections.Generic.List[string]]::new()
        & $case.Check $caseErrors
        if (($caseErrors.Count -eq 0) -ne $case.Pass) {
            $expected = if ($case.Pass) { 'success' } else { 'failure' }
            $failures.Add("Self-test '$($case.Name)' expected $expected but got $($caseErrors.Count) error(s).")
        }
    }

    foreach ($root in @($siteRootValid, $siteRootMissingPolicy, $siteRootFullTocPage, $siteRootApiFragmentOnly, $siteRootEmpty)) {
        Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
    }

    if ($failures.Count -gt 0) {
        $failures | ForEach-Object { Write-Error $_ -ErrorAction Continue }
        exit 1
    }

    Write-Host "Content Security Policy validator self-test passed ($($cases.Count) cases)."
    exit 0
}

function Read-RequiredFile {
    param([string]$Path, [System.Collections.Generic.List[string]]$Errors)

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        $Errors.Add("Required file is missing: $Path")
        return $null
    }

    return Get-Content -LiteralPath $Path -Raw
}

if ($SelfTest) {
    Invoke-SelfTest
}

$errors = [System.Collections.Generic.List[string]]::new()

# Every template that renders a page: the modern layout override and the redirect-page override, which DocFX
# renders from the default template's Redirection.html.primary.tmpl rather than the layout.
foreach ($templatePath in @('docs/templates/layout/_master.tmpl', 'docs/templates/Redirection.html.primary.tmpl')) {
    $template = Read-RequiredFile (Join-Path $repoRoot $templatePath) $errors
    if ($null -ne $template) { Test-LayoutPolicy $template $errors $templatePath }
}

$docfx = Read-RequiredFile (Join-Path $repoRoot 'docs/docfx.json') $errors
if ($null -ne $docfx) { Test-DocFxAnalytics $docfx $errors }

if ($SiteDirectory) {
    $siteRoot = if ([System.IO.Path]::IsPathRooted($SiteDirectory)) { $SiteDirectory } else { Join-Path $repoRoot $SiteDirectory }
    $builtHomepage = Read-RequiredFile (Join-Path $siteRoot 'index.html') $errors
    if ($null -ne $builtHomepage) { Test-BuiltThemeScript $builtHomepage $errors }

    if (Test-Path -LiteralPath $siteRoot -PathType Container) {
        # Learning publishes no generated API reference.
        Test-BuiltSitePolicy $siteRoot $errors $false
    }
}

if ($errors.Count -gt 0) {
    $errors | ForEach-Object { Write-Error $_ -ErrorAction Continue }
    exit 1
}

if ($SiteDirectory) {
    Write-Host 'Layout override and every built page carry the landing-page standard Content Security Policy.'
}
else {
    Write-Host 'Layout override carries the landing-page standard Content Security Policy.'
}
