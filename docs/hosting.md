# Hosting

The app runs on one small Fly.io server, with its database on that server's disk. Cloudflare R2 keeps the uploaded files and a copy of the database. Expect about $3.84 a month before tax, or possibly nothing if your Fly.io plan covers small bills.

This repo is public. **Never put keys, passwords or the app's name in it.**

## Set it up

### 1. Fly.io

1. On the [Fly.io dashboard](https://fly.io/dashboard), check your plan and that there's a payment card.
2. Update the tool, then check that you're signed in:

       brew upgrade flyctl
       fly auth whoami

3. Pick a name that nobody else on Fly.io has. The address will be `https://<name>.fly.dev`, and people can see it. Set it in every new terminal window you use for this:

       export FLY_APP=your-app-name

### 2. Cloudflare R2

1. Create a [Cloudflare account](https://dash.cloudflare.com/sign-up) and turn on two-factor sign-in.
2. Open **R2** and turn it on. It may ask for a card, even though 10 GB is free.
3. Create two buckets, one for **backups** and one for **files**. Leave public access off for both.
4. In the **files** bucket's settings, add a **bucket lock rule** for all objects that lasts **30 days**. Don't lock the backups bucket: Litestream has to tidy up its own files there.
5. Create two API tokens, one for each bucket. For both, choose **Object Read & Write** and **Apply to specific buckets only**. Save each access key ID and secret in your password manager, because the secret is shown only once.
6. Copy the S3 endpoint, `https://<account id>.r2.cloudflarestorage.com`, without a bucket name at the end.

### 3. Create the app

From the app's folder, on an up-to-date `main`:

    fly apps create "$FLY_APP"
    fly volumes create storage --size 1 --region iad --snapshot-retention 14

Fly.io warns that one disk isn't enough for an app that must always be up. That's fine here: say yes.

Save the keys. Neither command shows a secret or leaves it in your terminal's history:

    echo "SECRET_KEY_BASE=$(openssl rand -hex 64)" | fly secrets import --stage
    bin/hosting-keys

### 4. Start it

    fly deploy --remote-only --ha=false

`--ha=false` matters: a second server would have its own separate database. If the app doesn't start, `fly logs` says why.

### 5. Add people

Once for each person. It asks for a name, email and password:

    fly ssh console --pty --user rails -C "bash -c 'cd /rails && bin/rails users:add'"

### 6. Prove the backups work

Do this before adding anything you care about.

1. Sign in, add a story, and attach a photo to it. Check that the photo opens.
2. Wait a minute, then delete the server **and its disk**:

       fly machine list
       fly machine destroy <machine id> --force
       fly volumes list
       fly volumes destroy <volume id>

3. Make a new disk and start again:

       fly volumes create storage --size 1 --region iad --snapshot-retention 14
       fly deploy --remote-only --ha=false

4. Sign in. The story and photo should both be there. If not, don't use the app for real yet.

Never do step 2 on a day when the backup warning is showing.

## Deploy a change

After the pull request is merged:

    git switch main && git pull
    bin/ci && fly deploy --remote-only --ha=false

The app is unavailable for a short time while it restarts. To go back to an earlier version, find its image with `fly releases --image`, then run `fly deploy --image <image>`. That doesn't undo changes to the database's structure.

## Backups

| What | Where | How far back |
|---|---|---|
| Database | R2, about 10 seconds after a change | Any day in the last 30, to within about an hour for older moments |
| Database | Fly.io's daily disk snapshots | 14 days |
| Uploaded files | R2 only, locked for their first 30 days | Removed files are erased after 30 days |

Once a day, when someone opens a sprint, the app restores the backup to a temporary file and checks that it's complete and up to date.

### When the backup warning shows

    fly logs
    fly ssh console --user rails -C "sqlite3 -readonly /rails/storage/production.sqlite3 'SELECT * FROM backup_checks ORDER BY id DESC LIMIT 3'"

The usual cause is a deleted or expired R2 key. Make a new one, run `bin/hosting-keys`, and deploy. The app checks again about an hour later, and the warning goes away once a check passes.

### Go back to an earlier moment

This replaces the **whole** database for everyone, so changes made after that moment disappear from the app. Give the time in UTC:

    fly ssh console --user rails -C "/rails/bin/restore-backup 2027-01-05T14:00:00Z"

It says how many stories it found. If that looks right, restart to use it:

    fly machine list
    fly machine restart <machine id>

The database it replaced stays on the disk as `replaced-<time>.sqlite3`. Delete it once you're sure, because the disk is only 1 GB.

### If the server or its disk is lost

Make a new disk and deploy, as in step 6.3. An empty disk gets the latest backup. If there is a backup but it can't be read, the app refuses to start, so it never overwrites the backup with an empty database.
