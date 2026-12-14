"""One-time: fills each house's history with AuctionGoblin's hourly lowest prices of the 7 days before our own.

AuctionGoblin's addon file of a house codes each item's lowest price of each of the last 168 hours as a height A-P,
1-16 = round(8 + 8 * log2(price / median)) clamped, "." for an hour without a listing, the last hour being its latest
snapshot. So price = median * 2 ** ((height - 8) / 8), within about 4.4%, clipped at half and double the median.
Only hours our own history lacks are written; the house lines are rebuilt by .github/prices.py right after.

Usage: python3 .github/backfill.py <history dir>
"""

import os
import re
import sys
import urllib.request

import prices


def backfill(history_dir):
    # The single-file histories before 2026-12-14's per-snapshot files; AuctionGoblin covers their hours
    for name in os.listdir(history_dir) if os.path.isdir(history_dir) else []:
        if name.endswith(".json.gz"):
            os.remove(os.path.join(history_dir, name))

    for region in prices.REGIONS:
        for house_id, (ruleset, faction) in prices.HOUSES.items():
            url = (f"https://www.auctiongoblin.com/addon/houses/{region}/{ruleset.lower().replace(' ', '-')}/"
                   f"{faction.lower()}.lua")
            with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"}), timeout=60) as response:
                text = response.read().decode()
            latest = int(re.search(r"snapshotTime = (\d+)", text).group(1))
            hourly = [{} for _ in range(168)]
            for record in re.search(r'items = "([^"]*)"', text).group(1).split(";"):
                parts = record.split(":")
                if len(parts) < 4 or not parts[3]:
                    continue
                median, hour = int(parts[2]), 0
                for char, count in re.findall(r"([A-P.])(\d*)", parts[3]):
                    for _ in range(int(count or 1)):
                        if char != "." and hour < 168:
                            hourly[hour][parts[0]] = int(median * 2 ** ((ord(char) - ord("A") + 1 - 8) / 8) + 0.5)
                        hour += 1

            house_dir = os.path.join(history_dir, f"{region}-{house_id}")
            own, written = prices.snapshot_times(house_dir), 0
            for hour, lowest in enumerate(hourly):
                at = latest - (167 - hour) * 3600
                if lowest and not any(abs(at - time) < 1800 for time in own):
                    prices.save_snapshot(house_dir, at, lowest)
                    written += 1
            if written and os.path.exists(house_dir + ".lua"):
                os.remove(house_dir + ".lua")
            print(f"{region} {house_id} {ruleset}-{faction}: {written} hours from AuctionGoblin")


if __name__ == "__main__":
    backfill(sys.argv[1])
