#!/bin/bash
set -eux
apt-get update
apt-get install -y wget apt-transport-https software-properties-common
. /etc/os-release
wget -q "https://packages.microsoft.com/config/ubuntu/${VERSION_ID}/packages-microsoft-prod.deb"
dpkg -i packages-microsoft-prod.deb
rm packages-microsoft-prod.deb
apt-get update
apt-get install -y powershell
pwsh -c "Install-Module -Force -Name VCF.PowerCLI -Scope AllUsers -AcceptLicense"
