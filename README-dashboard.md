# Vicious Session Stats dashboard

A static, mobile-friendly GitHub Pages dashboard for reading the main account's session stats from an Upstash Redis REST key.

## Current state

The dashboard is ready, but it will show data only after the Roblox script writes the agreed JSON payload to the configured Redis key. The script integration is intentionally a separate follow-up.

## Publish with GitHub Pages

1. In this repository, open **Settings → Pages**.
2. Under **Build and deployment**, select **Deploy from a branch**.
3. Select **main** and **/(root)**, then save.
4. Wait for the Pages deployment. The phone page will be at:
   `https://chikenspears11.github.io/drxqnh/`

## Open on your phone

Open the Pages URL, enter the Upstash REST URL, a stats key, and the REST token, then press **Refresh stats**. The URL and key can be saved in that browser. The token stays only in the current browser tab's session storage and is not committed to GitHub. Use a token with the narrowest permissions supported by your setup.

## Data format expected from the later script integration

Store a JSON object at the stats key:

```json
{
  "schemaVersion": 1,
  "account": "DefNotAHaxerLO15",
  "updatedAt": 1790000000,
  "uptimeSeconds": 3600,
  "kills": {
    "normal": {"1": 0, "2": 0, "3": 0, "4": 0, "5": 0, "6": 0, "7": 0, "8": 0, "9": 0, "10": 0, "11": 0, "12": 0},
    "gifted": {"1": 0, "2": 0, "3": 0, "4": 0, "5": 0, "6": 0, "7": 0, "8": 0, "9": 0, "10": 0, "11": 0, "12": 0}
  },
  "calls": {
    "normal": {"1": 0, "2": 0, "3": 0, "4": 0, "5": 0, "6": 0, "7": 0, "8": 0, "9": 0, "10": 0, "11": 0, "12": 0},
    "gifted": {"1": 0, "2": 0, "3": 0, "4": 0, "5": 0, "6": 0, "7": 0, "8": 0, "9": 0, "10": 0, "11": 0, "12": 0}
  }
}
```

Counts are cumulative for one main-account session. The page calculates actual and potential stingers from the kill/call counts using the agreed normal and gifted reward tiers, then divides by session uptime for the hourly estimates.

## Privacy note

The website code is public. The token is entered by the viewer and is not embedded in the page source or repository. The browser sends it directly to the configured Upstash REST endpoint to read the stats key. Avoid sharing a token with write access if a read-only token is available.


The dashboard also reads the existing script presence hash to show searcher usernames. Enter the same room code configured in the script (default: `drxqnh`). It considers an alt active if its presence heartbeat is no more than 90 seconds old. Each manual dashboard refresh reads the stats key and the presence hash, so it makes two Upstash read commands. Searcher presence comes from the existing script heartbeat; no separate roster upload is required.
