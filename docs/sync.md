# Sync two devices

[Português](sync.pt-BR.md) · [Home](../README.md) · [Writing](guide.en.md) · [Review](review.en.md) · **Sync** · [Development](development.en.md)

Open **Sync** in the library. Use the same method on both devices. Bluetooth works offline. Direct cloud sync needs internet access and provider setup.

| I want to… | Choose |
| --- | --- |
| Start on my phone and continue on Linux without internet access | [Bluetooth](#bluetooth) |
| Use a folder my cloud client already syncs on Linux | [Local folder](#local-folder-on-linux) |
| Connect Folio to my cloud account | [Direct cloud sync](#direct-cloud-sync-on-linux-and-android) |

> **Each exchange includes the entire library**, including books, archived notes, and deletions. Use trusted devices and private folders. Folio does not add its own encryption to `.folio` files.

[Back up your books](guide.en.md#storage-and-sync) before the first sync. Automated tests simulate connections and cloud accounts. Transfers over physical Bluetooth radios and live cloud accounts still need testing.

## Reuse or change a connection

After the first successful sync, use **Sync now**. Check the last successful exchange and pending edits here. Before switching destinations, you can sync the previous one or save a local JSON copy. Keep this file private. It contains the entire library. Store it separately from Markdown exports.

Use **Change connection** to adjust the current service. To switch services, select a different provider in **Sync**. Local saving and cloud transfer are separate. **Saved** means the app wrote to this device.

## Automatic cloud sync

Automatic cloud sync is **off by default**. When enabled, Folio checks on open, on resume and after an idle pause. It can pause after a conflict, expired grant, missing device copy or incomplete listing. Review conflict copies and confirm the account before resuming. MEGA requires a new login after you quit. Bluetooth and Linux folder sync stay manual.

Enable **Automatic on open and after pauses** for the last direct cloud connection. Folio waits for about ten seconds of idle time. It skips unchanged uploads and retries temporary connection failures. If it pauses, open **Sync**, check **Review copies** when available, then select the provider to confirm the destination. Resume automatic sync after resolving the problem. Keep Folio open until the exchange finishes.

## Bluetooth

Install Folio on both devices. Turn on Bluetooth Classic and pair the devices in system settings. Linux needs the BlueZ service running. You can leave Wi-Fi and mobile data off.

### Between Android and Linux

1. **On your phone or tablet**, open **Sync → Bluetooth**. Allow access to nearby devices if Android asks.
2. Select the computer and tap **Receive**.
3. **On Linux**, open **Sync → Bluetooth** and select your phone or tablet. Choose **Connect to Android** within 60 seconds.
4. Keep Folio open until both devices confirm the exchange.

<p align="center">
  <a href="screenshots/receive.png"><img src="screenshots/receive.png" width="368" alt="On Android, the computer is selected. Receive starts the wait for a connection."></a>
  <a href="screenshots/connect.png"><img src="screenshots/connect.png" width="368" alt="On Linux, the phone is selected. The first option is Connect to Android."></a>
</p>

**Receive** starts a two-way exchange. Choose **Cancel** to stop waiting before the connection starts. Once the transfer begins, wait for confirmation.

To check the result, create a test note on your phone and sync. Add a sentence on the computer and sync again. The new sentence should appear on your phone.

### Between two Linux computers

Open **Sync → Bluetooth** on each computer and select the other one. Choose **Receive** on the first. On the second, choose **Connect to Linux** within 45 seconds.

## Local folder on Linux

Use this method if your cloud client already keeps a folder in sync on each computer.

1. Open **Sync** and choose OneDrive, MEGA, Dropbox, or Google Drive.
2. Select **Choose folder and sync** and pick the folder your cloud client already syncs. Review the destination and choose **Confirm and sync**.
3. Wait for the client to finish uploading the files and downloading them on the other computer.
4. On the second computer, repeat steps 1 and 2 with the corresponding folder.

Folio creates a `Folio-v1` subfolder with one copy per device. If the path is `Dropbox/Novel/Folio-v1`, choose **Novel**. Next time, use **Sync now** or choose **Use previous folder** under the provider.

<p align="center">
  <a href="screenshots/sync.png"><img src="screenshots/sync.png" width="347" alt="Sync menu with Bluetooth, Dropbox, Google Drive, MEGA, and OneDrive."></a>
  <a href="screenshots/cloud.png"><img src="screenshots/cloud.png" width="347" alt="On Linux, the Dropbox menu offers Sync directly and Choose folder and sync."></a>
</p>

## Direct cloud sync on Linux and Android

Open **Sync**, choose the provider, then **Sync directly**. Use the same account and app registration on both devices. Check the account in the provider’s sign-in screen before choosing **Confirm and sync**. Depending on the service, Folio may only show an account identifier or the provider name.

**If you edited on both devices**, sync your phone, then your computer, then your phone again. The last step brings the computer’s changes back to your phone.

Local folders and direct cloud sync may use different storage locations. When switching methods, start with the device that has the latest draft.

### First connection

**MEGA** accepts your account credentials directly. The 0.0.9 downloads do not include shared registrations for **Dropbox**, **OneDrive** or **Google Drive**. For those services, follow the instructions below. If you have a working connection, keep its registration. A different registration can point to another folder. A self-built copy may have [provider IDs configured at build time](development.en.md#cloud-registration).

<details>
<summary><strong>MEGA</strong> · Email and password</summary>

1. Enter your email and password. If you use two-factor authentication, enter the code as well.
2. Choose **Continue**, check the email and confirm the exchange.

Folio uses the `Folio-v1` folder. It does not save your password. The session ends when you quit Folio or forget the connection.

</details>

<details>
<summary><strong>Dropbox</strong> · App key</summary>

1. In the [Dropbox console](https://www.dropbox.com/developers/apps), create an app with **App folder** access.
2. Enable `files.metadata.read`, `files.content.read`, and `files.content.write`.
3. Copy the **App key** into Folio. Approve access in your browser and paste the one-time code into Folio.

Folio asks only for the **App key**. Its [Dropbox authorization flow](https://docs.dropboxapi.com/dropbox-api/docs/oauth) uses PKCE and works without the **App secret**.

</details>

<details>
<summary><strong>OneDrive</strong> · Application ID</summary>

1. Register an app in [Microsoft Entra](https://learn.microsoft.com/en-us/entra/identity-platform/quickstart-register-app) for your account type.
2. Enable [device code sign-in](https://learn.microsoft.com/en-us/entra/identity-platform/v2-oauth2-device-code) for public clients and add the delegated [Files.ReadWrite.AppFolder](https://learn.microsoft.com/en-us/graph/onedrive-sharepoint-appfolder) permission.
3. Enter the **Application (client) ID** in Folio. Choose **Copy code and open Microsoft**. Paste the code on Microsoft’s site and approve access.
4. Return to Folio. It checks for approval automatically. Confirm the exchange or cancel the wait.

</details>

<details>
<summary><strong>Google Drive</strong> · Google Cloud project</summary>

Create a project in [Google Cloud](https://console.cloud.google.com/), enable the Drive API, and set up OAuth consent for `drive.appdata`. If your project is in testing, add your account as a test user.

Create credentials for each platform in the same project.

- **Linux** — Create a [Desktop app](https://developers.google.com/identity/protocols/oauth2/native-app) OAuth client. Enter the **Client ID** and **Client secret** in Folio and approve access in the browser.
- **Android** — Create an [Android client](https://developer.android.com/identity/authorization) using the package `org.folio.writer` and the signing certificate’s SHA-1 fingerprint. Authorization uses Google Play services.

The [official 0.0.9 APK](https://github.com/danielescada/folio/releases/tag/0.0.9) uses `E2:F0:A6:96:3F:36:63:7E:83:7E:D4:BC:E6:B8:33:E7:DE:84:E7:B3`. If you sign your own APK, use your certificate’s SHA-1 fingerprint.

Google Drive stores the copies in the [private app data folder](https://developers.google.com/workspace/drive/api/guides/appdata), hidden from the regular Drive interface.

</details>

## Troubleshooting

| Problem | What to do |
| --- | --- |
| The device is missing | Check pairing and permissions. On Linux, check BlueZ. The adapter must support Bluetooth Classic. |
| The wait timed out or only one device confirmed | Sync again and check the note on both devices. For Bluetooth, start with **Receive**. |
| A copy appeared with `(2)` in the title | Compare both versions. Combine the passages you want to keep and archive the extra copy. |
| A copy in the folder is invalid | Back up the entire folder. Let the download finish and try again. |
| The cloud service returned a partial list | Folio stopped the upload. Wait a moment and try again. |
| Folio asks for authorization again | Check the account and app registration. Without a system keyring, authorization may last only one session. |
| The device copy is missing | Check that you chose the right account and registration. Select the service and confirm the destination manually before syncing again. |
| The library reached its size limit | Export your writing before reducing the library. Archived notes still take up space. |

Each library or copy can hold up to **16 MiB** including metadata. Direct cloud sync accepts up to 128 copies and 64 MiB of incoming data per operation. If this device’s copy already matches the result, Folio skips the upload.

## Disconnect an account

Choose **Sync → Disconnect**, then confirm **Forget connection**. Local books and files in the cloud remain in place. To revoke authorization, use your provider’s account settings. On Android, Google manages Drive access.

[Back to top](#sync-two-devices) · [Backups](guide.en.md#storage-and-sync)
