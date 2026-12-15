# Chaos shop

A standalone FastAPI demo app with endpoints that misbehave on purpose.

## Quick start

1. Install dependencies:
   ```bash
   pip install fastapi uvicorn
   ```

2. Start the server:
   ```bash
   uvicorn chaos_shop:app --port 8000
   ```

3. Open your browser:
   ```
   http://localhost:8000
   ```

## Test Faultline webhook notifications

1. From the demo repo, with the demo dependencies installed, start the app.

   ```bash
   uvicorn chaos_shop:app --port 8000
   ```

2. Start an HTTPS tunnel that forwards to `http://127.0.0.1:8000`. Faultline
   needs a public HTTPS URL to reach the receiver even when the demo runs
   locally.
3. In your Faultline project, go to **Alerts → Notification channels** and
   create a **Webhook** channel. Append `/webhooks/faultline` to your tunnel's
   public HTTPS URL, then save it as the destination.
4. Copy the channel's signing secret when Faultline displays it. Set
   `FAULTLINE_WEBHOOK_SIGNING_SECRET` in the demo repo's `.env`, then restart
   Uvicorn with the command above.
5. Click **Test** on the channel. The receiver returns HTTP 204 and logs
   `event_type='notification.test'` and the delivery ID in the Uvicorn terminal.

## Register a release locally

With the local Faultline Control Plane running, run this from the demo repo.
The script requires Bash, Git, curl, Python 3, and `dirname`. The demo app can stay stopped.

```bash
./scripts/register-faultline-release.sh
```

In Faultline, go to the workspace's **Projects** list and open the demo project's
details. In **Release key**, choose **Generate release key** if one doesn't
exist, then **Copy release key**. Faultline shows the full key only when it
issues it. If a key already exists, use your saved copy.

Set the version and key in the demo repo's gitignored `.env` file.

```dotenv
FAULTLINE_RELEASE_VERSION=v0.1.0
FAULTLINE_RELEASE_TOKEN=<your release key>
```

A version argument such as `./scripts/register-faultline-release.sh v0.1.1`
overrides the configured version. Nonempty `FAULTLINE_RELEASE_VERSION` and
`FAULTLINE_RELEASE_TOKEN` environment variables take precedence over `.env`.
If neither source provides a key, the script prompts without echoing in an
interactive terminal and exits with an error in non-interactive runs.
Set `FAULTLINE_BASE_URL` in the environment to override
`http://localhost:8010`. You can also run the script by absolute path from
another directory.

The first registration prints HTTP 201 and a JSON body with the release ID,
version, and commit SHA. Running the same command at the same commit returns
HTTP 200 with the same release ID. Choose **Open project**, then **Releases**,
to verify the version and commit.

## Where to add your own setup

In `chaos_shop.py`, you will find specific placeholders and helper functions:

### Setup placeholders
- `# ===== SETUP (I will add this myself): startup code goes here, inside the lifespan before `yield` =====`
  Inside the lifespan context manager before `yield` for any startup initialization logic.
- `# ===== SETUP (I will add this myself): middleware for `app` goes here =====`
  Immediately after creating `app = FastAPI(lifespan=lifespan)` for registering custom middleware on `app`.
- `# ===== SETUP (I will add this myself): shutdown code goes here, inside the lifespan after `yield` =====`
  Inside the lifespan context manager after `yield` for any cleanup or shutdown logic.

### Reporting helpers
- `report_exception(exc: BaseException, context: dict | None = None) -> str | None`
  Called by endpoints when an exception is caught. Custom error reporting or dispatching logic can be inserted here.
- `report_message(message: str, level: str = "warning") -> str | None`
  Called by endpoints to report custom warning or informational messages.
