# Sync your writing in Folio

Sync is manual. It includes **all books and archived notes**. Use trusted devices and private folders. Folio does not encrypt the contents of its own sync files.

Try a sample chapter first. Version 0.0.1 has automated tests for the sync protocol and simulated cloud accounts. Bluetooth on physical devices and sync with live accounts still need testing.

## Bluetooth

Pair the devices in system settings. Both need Folio and Bluetooth Classic. Linux also needs BlueZ. You can leave Wi-Fi and mobile data off.

1. On Android, open **Sync → Bluetooth**, allow access to nearby devices, select your computer, and tap **Receive**.
2. On Linux, open **Sync → Bluetooth**, select your phone or tablet, and choose **Connect to Android** within 60 seconds.
3. Keep Folio open on both devices until both confirm the exchange. Changes travel in both directions.

For two Linux computers, choose **Receive** on one and **Connect to Linux** on the other within 45 seconds.

## Local folder on Linux

Open **Sync**, choose OneDrive, MEGA, Dropbox, or Google Drive, then select **Choose folder and sync**. Pick a folder your cloud client manages. Folio saves a copy for each device in a `Folio-v1` subfolder.

Wait for the cloud client to finish before syncing on another computer. Folder sync and direct sync may use different storage locations. If you switch methods, start with the device that has the latest draft.

## Direct cloud sync on Linux and Android

Choose **Sync → your provider → Sync directly**. Use the same account and app registration on each device. Sync the first device, then the second, then the first again to pick up changes from both.

| Provider | First connection |
| --- | --- |
| OneDrive | Register an app in [Microsoft Entra](https://entra.microsoft.com/). Enable public client flows and the delegated `Files.ReadWrite.AppFolder` permission. Enter the client ID in Folio and follow the Microsoft sign-in instructions. |
| MEGA | Sign in with your email, password, and two-factor code if enabled. Folio keeps the session in memory until you disconnect or close the app. |
| Dropbox | Create an [App folder app](https://www.dropbox.com/developers/apps) with `files.metadata.read`, `files.content.read`, and `files.content.write`. Enter the app key in Folio, authorize in your browser, and paste the one-time code into Folio. |
| Google Drive | Enable the Drive API and configure OAuth consent for `drive.appdata` in [Google Cloud](https://console.cloud.google.com/). Use the same project on both platforms. Folio stores its files in the app’s private data folder. |

For **Google Drive on Linux**, create a Desktop app OAuth client and enter its client ID and client secret in Folio.

For **Google Drive on Android**, create an Android OAuth client for `org.folio.writer`. The [0.0.1 APK](https://github.com/danielescada/folio/releases/tag/0.0.1) uses the SHA-1 certificate fingerprint `E2:F0:A6:96:3F:36:63:7E:83:7E:D4:BC:E6:B8:33:E7:DE:84:E7:B3`. For your own build, use your signing certificate’s fingerprint. Android requires Google Play services for this connection.

[Back to Folio](../README.md)
