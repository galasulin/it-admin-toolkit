# Rules that are off on purpose. Everything else must be clean (app/qa/Analyze.ps1, also in CI).
@{
    Severity     = @('Error', 'Warning', 'Information')
    ExcludeRules = @(
        # The standalone scripts and the installer talk to a person at a console; colours matter there and nothing pipes their text.
        'PSAvoidUsingWriteHost'
        # Informational style rule. Short internal calls such as Join-Path $a $b and T 'he' 'en' read better this way.
        'PSAvoidUsingPositionalParameters'
        # Every tool takes the same $P table even when it needs nothing from it, so one runner can start them all.
        # The rule also misreports parameters that are used only inside a nested function (Expand, Revert, Lang).
        'PSReviewUnusedParameter'
    )
}
