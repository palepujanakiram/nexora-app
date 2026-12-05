# Deploy the Flutter web app to Fly.io

Every push to `main` builds the Flutter web release and deploys it to the Fly
app named in [`deploy/web/fly.toml`](../deploy/web/fly.toml) (default
`nexora-web-jp` → `https://nexora-web-jp.fly.dev`).

## One-time setup

### 1. Create the Fly app

```bash
# Install: https://fly.io/docs/hands-on/install-flyctl/
fly auth login
fly apps create nexora-web-jp
```

If you pick another name, change `app = "…"` in `deploy/web/fly.toml` to match.

### 2. Put a deploy token in GitHub

```bash
fly tokens create deploy -x 999999h -a nexora-web-jp
```

In the GitHub repo: **Settings → Secrets and variables → Actions → New repository secret**

| Name | Value |
|---|---|
| `FLY_API_TOKEN` | the token from the command above |

### 3. Allow the web origin on nexora-backend (CORS)

The web app calls `https://nexora-backend-jp.fly.dev`. That server must list the
web origin in `CORS_ORIGINS` or the browser blocks login (OTP request fails).

```bash
# Include every origin you use (web app + local Flutter web). Comma-separated, no spaces.
fly secrets set CORS_ORIGINS="https://nexora-web-jp.fly.dev,http://localhost:8080" -a nexora-backend-jp
```

### 4. First deploy (optional, from your machine)

CI will deploy on the next push to `main`. To smoke-test locally:

```bash
flutter pub get
flutter build web --release --dart-define=NEXORA_SERVER_URL=https://nexora-backend-jp.fly.dev
rm -rf deploy/web/public && cp -R build/web deploy/web/public
cd deploy/web && fly deploy --remote-only
```

Open `https://nexora-web-jp.fly.dev`.

## What CI does on `main`

1. Runs analyze + the 95% coverage gate (existing Flutter job).
2. Builds `flutter build web --release` pointed at `nexora-backend-jp`.
3. Copies `build/web` into `deploy/web/public`.
4. Runs `flyctl deploy` with `FLY_API_TOKEN`.

Pull requests do **not** deploy.

## Changing the default API server

Edit the `--dart-define=NEXORA_SERVER_URL=…` value in
[`.github/workflows/ci.yml`](../.github/workflows/ci.yml) (the `Build Flutter web`
step), or pass a different URL when building locally as in step 4 above.
