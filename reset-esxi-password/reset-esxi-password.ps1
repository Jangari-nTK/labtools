

## List of required parameters
$paramList = @('vcHost','vcUser','vcPass','esxiHost','esxiUser','esxiNewPass')
param(
    [string]$vcHost = $null,      # vCenter hostname or IP
    [string]$vcUser = $null,      # vCenter username
    [string]$vcPass = $null,      # vCenter password
    [string]$esxiHost = $null,    # Target ESXi hostname or IP
    [string]$esxiUser = $null,    # Target ESXi username
    [string]$esxiNewPass = $null, # New password for ESXi user
    [string]$json = $null         # Optional: JSON file with parameters
)

# Load parameters from JSON file if specified
if ($json) {
    if (-Not (Test-Path $json)) {
        Write-Error "JSON file not found: $json"
        exit 99
    }
    $jsonParams = Get-Content $json | ConvertFrom-Json
    foreach ($key in $paramList) {
        if ($null -eq (Get-Variable $key -ValueOnly) -or [string]::IsNullOrEmpty((Get-Variable $key -ValueOnly))) {
            if ($jsonParams.PSObject.Properties.Name -contains $key) {
                Set-Variable -Name $key -Value $jsonParams.$key
            }
        }
    }
}
# Check for missing required parameters
$missing = @()
foreach ($key in $paramList) {
    $val = Get-Variable $key -ValueOnly
    if ($null -eq $val -or [string]::IsNullOrEmpty($val)) {
        $missing += $key
    }
}
if ($missing.Count -gt 0) {
    Write-Error ("Missing required parameter(s): " + ($missing -join ", ") + ". Use -<param> or -json <file>.")
    exit 98
}
# Create secure credential and connect to vCenter
$securePass = ConvertTo-SecureString $vcPass -AsPlainText -Force
$cred = New-Object System.Management.Automation.PSCredential($vcUser, $securePass)
try {
    Connect-VIServer -Server $vcHost -Credential $cred -ErrorAction Stop
} catch {
    Write-Error "Failed to connect to vCenter: $_"
    exit 1
}

# Reset ESXi user password
try {
    $vmHost = Get-VMHost $esxiHost -ErrorAction Stop
    $esxcli = Get-EsxCli -VMHost $vmHost -V2
    $arguments = $esxcli.system.account.set.CreateArgs()
    $arguments.id = $esxiUser
    $arguments.password = $esxiNewPass
    $arguments.passwordconfirmation = $esxiNewPass
    $esxcli.system.account.set.Invoke($arguments)
    Write-Host "Password reset successfully for $esxiUser on $esxiHost."
} catch {
    Write-Error "Failed to reset password: $_"
    exit 2
}

# Disconnect vCenter session
try {
    Disconnect-VIServer -Server $vcHost -Confirm:$false
} catch {
    Write-Warning "Failed to disconnect vCenter session: $_"
}