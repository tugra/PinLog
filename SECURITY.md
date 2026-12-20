# Security policy

PinLog has no network client, account system, backend, analytics SDK, or background-location permission. Saved locations are stored locally. Android system backups or device transfers may include them, depending on device settings. Copying coordinates or opening a map shares them with the destination chosen by the user.

Please do not report sensitive security issues in a public issue. If you publish a fork, provide a private security contact appropriate for your project.

Before publishing a signed binary, use a private release keystore and keep it outside the repository. Never commit `key.properties`, `.jks`, or `.keystore` files.
