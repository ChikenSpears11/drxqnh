# Vicious Session Stats dashboard

A static, mobile-friendly GitHub Pages dashboard for reading the main account's session stats from an Upstash Redis REST key.

## Current state

The local main-account script writes session stats to the `vhive_stats_main` key. Searcher scripts write presence records to the room-specific presence hash.

## Publish with GitHub Pages

1. In this repository, open **Settings → Pages**.
2. Under **Build and deployment**, select **Deploy from a branch**.
3. Select **main** and **/(root)**, then save.
4. Wait for the Pages deployment. The phone page will be at:
   `https://chikenspears11.github.io/drxqnh/`

## Open on your phone

On the first visit, enter the Upstash REST token under **Connection**. The page already fills in the current REST URL and `vhive_stats_main` key. Select **Remember token on this device** and save if you want future visits to require only the room code. Enter the room code and press **Refresh stats**. The saved token stays in that browser's local storage; it is never committed to GitHub. Anyone with access to that browser profile could use the saved token. The **Clear token** button removes it.

## Data format written by the local main script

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
