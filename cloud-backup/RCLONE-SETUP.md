# Rclone setup

Arch Linux / ArchCrafted — for the Restic-based encrypted cloud backup system.

## 1. Install

```bash
sudo pacman -Syu rclone
rclone version
```

Configure as your normal user, not with `sudo`.

## 2. Dropbox and OneDrive

Run `rclone config` separately for each remote.

| Prompt | Dropbox | OneDrive |
|---|---|---|
| New remote | `n` | `n` |
| Name | `dropbox` | `onedrive` |
| Storage | `dropbox` | `onedrive` |
| Client ID / secret | Enter (blank) | Enter (blank) |
| Region (if asked) | — | Global |
| Advanced config | `n` | `n` |
| Browser authentication | `y` | `y` |

Authorize in the browser. For OneDrive, choose **OneDrive Personal or Business**, select your drive and confirm. Save (`y`) and quit (`q`).

## 3. Google Drive: create OAuth client

Create your own OAuth client; rclone's shared Google client ID is being retired.

1. Open [Google Cloud Console](https://console.cloud.google.com/).
2. Create/select the `rclone-backup` project.
3. Under **APIs & Services → Library**, enable **Google Drive API**.
4. Open **OAuth consent screen** (Google Auth Platform).
5. Set app name to `rclone-backup`, enter your support/contact email and select **External**.
6. Under **Audience → Test users**, add your Google account.
7. Under **Data Access**, add `https://www.googleapis.com/auth/drive.file` for a new, narrowly scoped backup.
8. Under **Clients → Create client**, select **Desktop app**. Securely save the Client ID and Client Secret.
9. Publish the app under **Audience**. Testing mode otherwise expires after seven days.

### If Publish app is disabled

Provide valid homepage and privacy policy URLs under **Branding**. GitHub Pages is a free option.

Create a public GitHub repository named `rclone-backup-info`, then clone it:

```bash
gh repo clone rclone-backup-info
cd rclone-backup-info
```

In the new, empty repository:

```bash
cat > index.html <<'EOF'
<!doctype html>
<html lang="en"><meta charset="utf-8"><title>Personal Backup</title>
<h1>Personal Encrypted Backup</h1><a href="privacy.html">Privacy Policy</a></html>
EOF

cat > privacy.html <<'EOF'
<!doctype html>
<html lang="en"><meta charset="utf-8"><title>Privacy Policy</title>
<h1>Privacy Policy</h1><p>This application is for personal use.
Backup data is encrypted locally before transfer to authorized cloud providers.
No credentials or backup data are published here.</p></html>
EOF

git add index.html privacy.html
git commit -m "Add homepage and privacy policy"
git branch -M main
git push -u origin main
```

In GitHub, open **Settings → Pages**. Select **Deploy from a branch → main → / (root)** and save. Wait for deployment.

Return to Google Auth Platform → **Branding**:

| Field | Value |
|---|---|
| Homepage | `https://USERNAME.github.io/rclone-backup-info/` |
| Privacy policy | `https://USERNAME.github.io/rclone-backup-info/privacy.html` |
| Authorized domain | `USERNAME.github.io` |
| Logo / Terms of service | Leave blank |

Replace `USERNAME` with your GitHub username. Verify both pages load. Save, return to **Audience**, and select **Publish app**.

## 4. Configure Google Drive in rclone

```bash
rclone config
```

| Prompt | Response |
|---|---|
| New remote | `n` |
| Name | `google-drive` |
| Storage | `drive` |
| Client ID / secret | Your Google OAuth credentials |
| Scope | `drive.file` (new backup) |
| Service account file | Enter (blank) |
| Advanced config | `n` |
| Browser authentication | `y` |
| Shared Drive | `n` |
| Save / quit | `y` / `q` |

Authorize Google in the browser. With `drive.file`, a new remote may list no files. Preserve the client credentials for recovery; keep an existing working remote's client ID and scope.

## 5. Verify the remotes

```bash
rclone listremotes
rclone lsd dropbox:
rclone lsd onedrive:
rclone lsd google-drive:
```

Expected remote names: `dropbox:`, `onedrive:`, `google-drive:`.

Check storage limits if needed:

```bash
rclone about dropbox:
rclone about onedrive:
rclone about google-drive:
```

## 6. Secure the configuration

```bash
rclone config file
chmod 700 ~/.config/rclone
chmod 600 ~/.config/rclone/rclone.conf
```

Adjust paths if the configuration is stored elsewhere. Never commit OAuth credentials or `rclone.conf` to an unencrypted Git repository. Keep secure recovery copies.

## 7. Backup integration

In `~/.config/cloud-backup/config.json`, use the actual remote names. Example destinations for **new** repositories:

```json
"remotes": {
  "dropbox": "dropbox:EncryptedBackups/arch-pc",
  "onedrive": "onedrive:EncryptedBackups/arch-pc",
  "gdrive": "google-drive:EncryptedBackups/arch-pc"
}
```

`gdrive` is the kit's provider label; `google-drive` is the rclone remote. Keep existing initialized repository paths unchanged.

Restic encrypts locally; no rclone crypt remote is needed. Never upload private plaintext source files directly.

## 8. Reauthorize a remote

Run only the command for the affected provider:

```bash
rclone config reconnect dropbox:
rclone config reconnect onedrive:
rclone config reconnect google-drive:
```

## References

- [Rclone Dropbox](https://rclone.org/dropbox/)
- [Rclone OneDrive](https://rclone.org/onedrive/)
- [Rclone Google Drive](https://rclone.org/drive/#making-your-own-client-id)
- [GitHub Pages publishing source](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)

