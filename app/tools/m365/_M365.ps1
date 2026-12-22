# פונקציות משותפות לכלי Office 365 (רצים בחלון גלוי במחשב שלך)
function Use-TkModule([string]$Name) {
    if (-not (Get-Module -ListAvailable -Name $Name)) {
        Write-Host (T "מתקין את המודול $Name (פעם אחת, למשתמש שלך בלבד)..." "Installing the $Name module (once, for your user only)...") -ForegroundColor Cyan
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        if (-not (Get-PackageProvider -ListAvailable -Name NuGet -ErrorAction SilentlyContinue)) { Install-PackageProvider -Name NuGet -Scope CurrentUser -Force | Out-Null }
        Install-Module $Name -Scope CurrentUser -Force -AllowClobber
    }
    Import-Module $Name -ErrorAction Stop
}
function Connect-TkExchange {
    Use-TkModule 'ExchangeOnlineManagement'
    $c = $null; try { $c = Get-ConnectionInformation -ErrorAction Stop | Where-Object { $_.State -eq 'Connected' } } catch { Write-Verbose 'No existing Exchange session' }
    if (-not $c) { Write-Host (T 'מתחבר ל-Exchange Online. תיפתח חלונית התחברות.' 'Connecting to Exchange Online. A sign-in window will open.') -ForegroundColor Cyan; Connect-ExchangeOnline -ShowBanner:$false -ErrorAction Stop }
}
function Connect-TkGraph([string[]]$Scopes) {
    Use-TkModule 'Microsoft.Graph.Authentication'
    Write-Host (T 'מתחבר ל-Microsoft Graph. תיפתח חלונית התחברות.' 'Connecting to Microsoft Graph. A sign-in window will open.') -ForegroundColor Cyan
    Connect-MgGraph -Scopes $Scopes -NoWelcome -ErrorAction Stop
}
function Invoke-TkGraphAll([string]$Uri) {
    $all = @(); $next = $Uri
    while ($next) { $r = Invoke-MgGraphRequest -Method GET -Uri $next -OutputType PSObject; $all += @($r.value); $next = $r.'@odata.nextLink' }
    return $all
}
