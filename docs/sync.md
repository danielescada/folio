# Sync your writing in Folio

[User guide](guide.en.md) · [Português](sync.pt-BR.md)

Open **Sync** in the sidebar. Choose a method based on your devices and connection.

| I want to… | Method |
| --- | --- |
| Send a chapter from my phone or tablet to my computer without internet access | [Bluetooth](#bluetooth) |
| Use a folder my cloud service already syncs | [Local folder on Linux](#local-folder-on-linux) |
| Connect directly to the cloud from Folio on Linux or Android | [Direct cloud sync](#direct-cloud-sync-on-linux-and-android) |

> **Each exchange includes the whole library**, including books, archived items, and deletions. Use trusted devices and private folders. Folio does not add its own encryption to `.folio` files.

Before the first exchange, update both devices and export a copy of important drafts. Version 0.0.2 has automated tests with simulated connections and accounts. Bluetooth on physical devices and sync with live cloud accounts still need testing.

## Bluetooth

Install Folio on both devices. Enable Bluetooth Classic and pair the devices in system settings. Linux needs BlueZ running. You can turn off Wi-Fi and mobile data.

After selecting **Receive**, you can choose **Cancel** while waiting for the other device. Once connected, wait for confirmation on both devices.

### Between Android and Linux

1. **On Android**, open **Sync → Bluetooth**. Allow access to nearby devices if prompted.
2. Select the computer and tap **Receive**.
3. **On Linux**, open **Sync → Bluetooth** and select your phone or tablet. Click **Connect to Android** within 60 seconds.
4. Keep Folio open on both devices until both confirm the exchange.

**Receive** starts a two-way exchange. To try it, write a sentence on your phone, sync, edit the sentence on your computer, and sync again. Check the result on your phone.

### Between two Linux computers

Open **Sync → Bluetooth** on each computer and select the other one. Choose **Receive** on the first and **Connect to Linux** on the second within 45 seconds.

## Local folder on Linux

1. Open **Sync** and choose OneDrive, MEGA, Dropbox, or Google Drive.
2. Select **Choose folder and sync**. Pick the folder your cloud client already syncs.
3. Wait for the client to finish uploading and for the other computer to download the files. Open Folio there and select the corresponding folder.
4. For later exchanges, select **Use previous folder**.

Folio creates a `Folio-v1` subfolder and writes one copy per device. Select the folder that contains `Folio-v1`. If you switch to direct cloud sync, start with the device that has the latest draft. The two methods may use different storage locations.

## Direct cloud sync on Linux and Android

Open **Sync**, choose the service, and select **Sync directly**. Use the same account and app registration on every device. This method requires internet access.

To bring changes from both devices together, sync the first device, then the second, then the first again.

Folio checks the copies in your account before uploading changes. If this device’s copy already matches the result, Folio skips the upload. Listing and reading files still uses data.

### First connection

MEGA uses your account. For the other three services, version 0.0.2 requires you to register an app with the provider. Follow the steps for the service you plan to use.

#### MEGA

Enter your email, password, and two-factor code if enabled. Select **Sign in and sync**. Folio uses the `Folio-v1` folder. It does not save your password. The session ends when you forget the connection or quit the app.

#### Dropbox

1. In the [Dropbox console](https://www.dropbox.com/developers/apps), create an app with **App folder** access.
2. Enable `files.metadata.read`, `files.content.read`, and `files.content.write`.
3. Enter the **App key** in Folio. Authorize in your browser and paste the one-time code into Folio. The [PKCE flow](https://developers.dropbox.com/oauth-guide) works without the app secret.

#### OneDrive

1. Register an app in [Microsoft Entra](https://entra.microsoft.com/) for your account type.
2. Enable [device code flow](https://learn.microsoft.com/en-us/entra/identity-platform/v2-oauth2-device-code) for public clients and the delegated [Files.ReadWrite.AppFolder](https://learn.microsoft.com/en-us/graph/onedrive-sharepoint-appfolder) permission.
3. Enter the **Application (client) ID** in Folio. Choose **Open Microsoft** and enter the code on Microsoft’s site.
4. Return to Folio and choose **Authorized. Sync now**.

#### Google Drive

Use one [Google Cloud](https://console.cloud.google.com/) project. Enable the Drive API and configure OAuth consent for `drive.appdata`. If the project is in testing, add your account as a test user.

- **Linux** — Create a [Desktop app](https://developers.google.com/identity/protocols/oauth2/native-app) OAuth client. Enter the **Client ID** and **Client secret** in Folio. Complete authorization in your browser.
- **Android** — Create an Android OAuth client with package name `org.folio.writer` and the signing certificate’s SHA-1 fingerprint. [Android authorization](https://developer.android.com/identity/authorization) uses Google Play services.

The [0.0.2 APK](https://github.com/danielescada/folio/releases/tag/0.0.2) uses SHA-1 fingerprint `E2:F0:A6:96:3F:36:63:7E:83:7E:D4:BC:E6:B8:33:E7:DE:84:E7:B3`. If you sign the APK yourself, use your own certificate’s fingerprint.

Google Drive keeps copies in the [private app data folder](https://developers.google.com/workspace/drive/api/guides/appdata). This folder is hidden from the regular Drive interface.

## Troubleshooting

| What happened | What to do |
| --- | --- |
| The other device is missing | Check pairing, Android permissions, and BlueZ on Linux. Bluetooth Low Energy–only adapters cannot make this connection. |
| The connection timed out or only one device confirmed | Select **Receive** again, reconnect from the other device, and check the text on both. |
| Folio says it saved changes on this device only | Sync again to confirm the other copy. This can happen if you lose the connection at the end of a transfer or an edit arrives during sync. |
| The service returned a partial list | Wait a moment and try again. Folio stops the upload to avoid saving an incomplete version. |
| A copy in the folder is invalid | Back up the entire folder before changing it. Let the cloud client finish downloading the `.folio` files and try again. |
| A copy appeared with `(2)` in its title | Both devices may have edited the same note. Compare the versions, combine the passages you want to keep, and archive the extra copy. |
| The app needs authorization again | Check your account and app registration. If the system keyring is unavailable, authorization may last only for the session. |
| The library reached the size limit | Each library or copy can hold up to 16 MiB including metadata. Direct cloud sync accepts up to 128 copies and 64 MiB of incoming data per operation. Archiving a note keeps its text in the library. |

## Disconnect an account

Where available, **Forget connection** removes access saved on the device. Cloud copies remain in place. To revoke service access, use the security settings in your account. On Android, Google manages Drive authorization.

[Back to the user guide](guide.en.md) · [Storage and backups](guide.en.md#storage-and-sync)
