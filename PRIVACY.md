# Privacy

PinLog works offline. The Android release manifest does not request the `INTERNET` permission. The app requests foreground coarse or fine location access when saving a point. It does not request background location.

Saved locations, categories, preferences, and edit history are stored in the app's local Android storage. PinLog does not separately encrypt this data. Android may include app data in system backups or device transfers, depending on the device and its settings. Review your device's backup and screen-lock settings if your saved locations are sensitive.

Copying coordinates places them on the clipboard. Opening a location in a map app shares the coordinates with the app you select.

PinLog contains no analytics, advertising, account, or cloud-sync SDK.
