# PSScriptAnalyzer settings for the Windows scripts.
#
# We run at Warning + Error severity (see .github/workflows/test.yml) and keep
# every correctness rule. These two rules are excluded on purpose:
#
#   PSAvoidUsingWriteHost
#     install.ps1 is a user-facing installer whose whole job is coloured
#     console status lines. Write-Host is the right tool here.
#
#   PSUseShouldProcessForStateChangingFunctions
#     Set-HoffWallpaper is a one-line internal helper; -WhatIf/-Confirm
#     plumbing would add noise without value for a prank script.
@{
    Severity     = @('Error', 'Warning')
    ExcludeRules = @(
        'PSAvoidUsingWriteHost',
        'PSUseShouldProcessForStateChangingFunctions'
    )
}
