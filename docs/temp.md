Here is the industry-standard blueprint for implementing local SQLite snapshot backups in a Flutter application, specifically tailored for your drift database and Google Drive appDataFolder integration.

1. The Backup Payload (Format & Content)
Do not write a custom JSON exporter to serialize your templates, tags, and logs. The industry standard for local-first apps is to backup the raw SQLite database file itself.

What to backup: The single db.sqlite file (which inherently contains your entire schema, all templates, tags, logs, and CRDT tombstones) and your SharedPreferences XML/JSON file (which contains user settings like the app-wide theme color seed).

The Format: Before uploading, compress the .db file into a .zip archive (e.g., vidha_backup.zip). SQLite databases consist mostly of blank space and text; zipping typically reduces the file size by 70% to 80%, saving user bandwidth and speeding up the Drive upload significantly.

2. The "WAL Mode" Trap (Critical SQLite Constraint)
Modern SQLite (and drift by default) uses Write-Ahead Logging (WAL). This means recent logs are not written to db.sqlite immediately; they sit in a temporary db.sqlite-wal file.

The Blocker: If you just copy db.sqlite while the app is running, your backup will be corrupted or missing the most recent expenses.

The Fix: Before copying the file for backup, you must instruct SQLite to flush the WAL file into the main database. In your drift database class, execute the custom query PRAGMA wal_checkpoint(TRUNCATE);. Once this executes, it is safe to copy the .db file.

3. Local File Locations (Flutter Context)
Source Data: Your active database lives in the directory provided by Flutter's sqflite or path_provider using getDatabasesPath().

Staging Area: When generating the backup, copy the database to getTemporaryDirectory() (the cache folder). Zip it there, upload that zip to Google Drive, and then immediately delete the local zip file so you do not permanently waste the user's phone storage.

4. Auto-Backup Logic & Frequency
Standard practice for daily trackers is a Daily Background Backup, but aggressive background tasks get killed by Android/iOS battery optimizers. The most reliable trigger is the App Lifecycle.

The Auto-Backup Flow:

Store a last_backup_timestamp (DateTime) and a has_unsynced_changes (Boolean) in SharedPreferences.

Every time the user logs an item or edits a template, set has_unsynced_changes = true.

Listen to the Flutter AppLifecycleState. When the state changes to paused (the user swipes the app to the background), trigger the backup check.

The Rule: If has_unsynced_changes is true AND last_backup_timestamp is older than 24 hours, execute the backup.

On success, update the timestamp and set has_unsynced_changes = false.

If the app is closed before 24 hours pass, perform the same check on app launch (AppLifecycleState.resumed).

5. Manual Backups (The UX)
In the app's settings menu, dedicate a "Data & Backup" section.

Status Text: Display the timestamp of the last successful Drive upload (e.g., "Last backed up: Today at 10:15 AM").

Manual Trigger: Provide a "Back Up Now" button. This ignores the 24-hour rule, runs the wal_checkpoint, zips the file, uploads it to Drive, and immediately updates the status text.

6. The Restore Protocol (Data Recovery)
When a user installs the app on a new phone or uninstalls/reinstalls, the app will boot with an empty SQLite database.

Authentication: The onboarding screen asks the user to "Continue with Google."

Drive Query: Once authenticated, the app silently queries the Drive appDataFolder for vidha_backup.zip.

Prompt: If found, do not force the restore. Ask the user: "We found a backup from [Date]. Would you like to restore your data?" (If they skip, they start fresh).

The Restore Execution:

Download the .zip to the temporary directory.

CRITICAL: Close the active drift database connection in Flutter.

Unzip the file and overwrite the empty db.sqlite in getDatabasesPath().

Re-initialize the drift database connection.

Navigate the user to their fully populated Dashboard.