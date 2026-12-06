# Changelog

## 2026-12

### Fixed
- LAB deployment failed on current subscriptions because the domain controller Public IP defaulted to the retired Basic SKU. It is now Standard, protected by a network security group (new `RdpSourceAddressPrefix` parameter).
- CA VM had no outbound internet access on new subnets (default outbound access is retired). A NAT gateway is now deployed with the virtual network.
- The domain controller DSC configuration no longer assumes the data disk is `Disk 2`; it is detected, so VM sizes without a temp disk work.

### Changed
- Default VM size is now `Standard_D2s_v7`; the domain controller runs Windows Server 2025 and the CA Windows Server 2022 (both Gen2; the demo's SMTP Server feature is not available in Windows Server 2025).
- ARM API versions updated to the latest for all resource types in the LAB, base and dashboard templates.
- Key Vault VM extension 4.0 (the unsupported `linkOnRenewal` and `keyExportable` settings were removed from the template; the extension now validates the certificate chain, so a step waits for the lab root CA to be trusted on the DC first), Hybrid Worker extension 1.3, PSPKI 4.4.1 for the Automation Account.
- Added a CI workflow validating the templates and scripts, and Dependabot for GitHub Actions.
