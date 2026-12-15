"""Hourly WoW Forever auction prices for Simple Auction Value, from Blizzard's Game Data API.

Asks every Auction House of each region for a snapshot newer than the one it has, keeps each item's lowest price per
hourly snapshot for 14 days, one file per snapshot, and writes the addon SimpleAuctionDB: a toc and one Lua file with
every house of both regions. Writes nothing when no house has a new snapshot, so a frequent schedule costs little. Per
item ID, all variants together:
the lowest buyout or commodity unit price of the latest snapshot, empty when none is listed; then for the last 7 and
the last 14 days, which the player picks between, the average of the hourly lowest prices without the cheapest and
dearest 20% of hours and how many hours had a listing.
On 2026-12-14 that trimmed average beat the plain average (fewer false alarms) and the median (bigger rebound after a
deal) as the normal price, in a backtest on 7 days of hourly lowest prices of EU PvP Alliance.

Usage: BLIZZARD_CLIENT_ID=... BLIZZARD_CLIENT_SECRET=... python3 .github/prices.py <history dir> <output dir>
"""

import base64
import concurrent.futures
import email.utils
import gzip
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

REGIONS = ("eu", "us")
WINDOW_DAYS = (7, 14)
WINDOW_SECONDS = max(WINDOW_DAYS) * 86400

# House IDs are the same in every region and answer under any ruleset's path. Which ruleset and faction each serves
# was matched against AuctionGoblin's per-house prices on 2026-12-14 (EU, 100% of items); 112, 115 and 118 are empty
RULESET_IDS = {"PvP": 1, "Normal": 2, "Roleplay": 3, "Roleplay PvP": 15}
HOUSES = {
    110: ("PvP", "Alliance"), 113: ("PvP", "Horde"), 116: ("PvP", "Blackwater"),
    111: ("Normal", "Alliance"), 114: ("Normal", "Horde"), 117: ("Normal", "Blackwater"),
    119: ("Roleplay", "Alliance"), 120: ("Roleplay", "Horde"), 121: ("Roleplay", "Blackwater"),
    123: ("Roleplay PvP", "Alliance"), 124: ("Roleplay PvP", "Horde"), 125: ("Roleplay PvP", "Blackwater"),
}

TOC = """## Interface: {interface}
## Title: Simple Auction DB
## Notes: Hourly auction prices and 14 days of price history of every WoW Forever Auction House for Simple Auction Value, from Blizzard's auction API.
## Author: miyanko
## Version: {version}
## Category: Auctions
## IconTexture: Interface\\Icons\\ability_racial_timeismoney
## X-Curse-Project-ID: 1876923
## Dependencies: SimpleAuctionValue
## LoadOnDemand: 1

Prices.lua
"""


def token():
    credentials = f"{os.environ['BLIZZARD_CLIENT_ID']}:{os.environ['BLIZZARD_CLIENT_SECRET']}"
    request = urllib.request.Request(
        "https://oauth.battle.net/token", data=b"grant_type=client_credentials",
        headers={"Authorization": "Basic " + base64.b64encode(credentials.encode()).decode()})
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)["access_token"]


def fetch(url, access_token, since):
    """The JSON body and Last-Modified time of one API call, or None when Blizzard has nothing newer than since; one
    retry. Blizzard answers an unchanged snapshot with 304 and no body."""
    headers = {"Authorization": f"Bearer {access_token}", "Accept-Encoding": "gzip",
               "If-Modified-Since": email.utils.formatdate(since, usegmt=True)}
    for attempt in (1, 2):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=120) as response:
                body = response.read()
                if response.headers.get("Content-Encoding") == "gzip":
                    body = gzip.decompress(body)
                modified = email.utils.parsedate_to_datetime(response.headers["Last-Modified"]).timestamp()
                return json.loads(body), int(modified)
        except urllib.error.HTTPError as error:
            if error.code == 304:
                return None
            if attempt == 2:
                raise
        except Exception:
            if attempt == 2:
                raise
        time.sleep(5)


def lowest_prices(region, house_id, access_token, since):
    """The house's snapshot time and each item's lowest price in it, in copper; None without a snapshot newer than
    since, or while only one of its two halves has one."""
    path = f"https://{region}.api.blizzard.com/data/wow/ruleset/{RULESET_IDS[HOUSES[house_id][0]]}/auctions/{house_id}"
    namespace = "?" + urllib.parse.urlencode({"namespace": f"dynamic-forever-{region}"})
    items = fetch(path + namespace, access_token, since)
    commodities = items and fetch(path + "/commodities" + namespace, access_token, since)
    if not commodities:
        return None
    (items, snapshot), (commodities, _) = items, commodities
    lowest = {}
    # Bid-only auctions have no buyout and are left out
    for auction in items.get("auctions", []):
        if "buyout" in auction:
            price = auction["buyout"] // max(1, auction.get("quantity", 1))
            item_id = auction["item"]["id"]
            lowest[item_id] = min(lowest.get(item_id, price), price)
    for auction in commodities.get("auctions", []):
        item_id = auction["item"]["id"]
        lowest[item_id] = min(lowest.get(item_id, auction["unit_price"]), auction["unit_price"])
    return snapshot, lowest


def snapshot_times(house_dir):
    """The times of the house's stored snapshots, oldest first; each is one file, <time>.json.gz of item ID to price."""
    if not os.path.isdir(house_dir):
        return []
    return sorted(int(name.split(".")[0]) for name in os.listdir(house_dir) if name.endswith(".json.gz"))


def save_snapshot(house_dir, snapshot, lowest):
    """Stores the snapshot and drops the house's snapshots past the window."""
    os.makedirs(house_dir, exist_ok=True)
    with gzip.open(os.path.join(house_dir, f"{snapshot}.json.gz"), "wt") as file:
        json.dump({str(item_id): price for item_id, price in lowest.items()}, file, separators=(",", ":"))
    times = snapshot_times(house_dir)
    for at in times:
        if at <= times[-1] - WINDOW_SECONDS:
            os.remove(os.path.join(house_dir, f"{at}.json.gz"))


def trimmed_average(prices):
    """The mean without the cheapest and dearest fifth of prices, rounded half up to the copper.

    The addon averages Auctionator's daily lowest prices the same way (Modules/PriceHistory.lua)."""
    prices = sorted(prices)
    cut = len(prices) // 5
    kept = prices[cut:len(prices) - cut]
    return (2 * sum(kept) + len(kept)) // (2 * len(kept))


def house_line(region, house_id, house_dir):
    """The house's call for the region file: per item, sorted by ID, id:latest:average:hours for each window, where
    latest is empty when the newest snapshot lists none and a window without a listing reads :0."""
    times, hourly, newest = snapshot_times(house_dir), {}, {}
    for at in times:
        with gzip.open(os.path.join(house_dir, f"{at}.json.gz"), "rt") as file:
            newest = json.load(file)
        for item_id, price in newest.items():
            hourly.setdefault(int(item_id), []).append((at, price))

    def windows(prices):
        fields = []
        for days in WINDOW_DAYS:
            recent = [price for at, price in prices if at > times[-1] - days * 86400]
            fields.append(f"{trimmed_average(recent)}:{len(recent)}" if recent else ":0")
        return ":".join(fields)

    items = ";".join(f"{item_id}:{newest.get(str(item_id), '')}:{windows(prices)}"
                     for item_id, prices in sorted(hourly.items()))
    ruleset, faction = HOUSES[house_id]
    return f'SimpleAuctionValue_LoadPrices("{region.upper()}", "{ruleset}-{faction}", {times[-1]}, "{items}")\n'


def main(history_dir, output_dir):
    access_token = token()
    houses = {(region, house_id): os.path.join(history_dir, f"{region}-{house_id}") for region in REGIONS for house_id in HOUSES}
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        futures = {house: pool.submit(lowest_prices, *house, access_token, (snapshot_times(house_dir) or [0])[-1])
                   for house, house_dir in houses.items()}

    # A house that fails keeps its stored snapshots, so its line still goes out
    changed = False
    for (region, house_id), house_dir in houses.items():
        try:
            snapshot = futures[region, house_id].result()
        except Exception as error:
            print(f"{region} {house_id}: {error}", file=sys.stderr)
            snapshot = None
        if snapshot:
            save_snapshot(house_dir, *snapshot)
            changed = True
    if not changed:
        print("No new snapshot")
        return

    # Every line is rebuilt from the snapshots, which takes seconds and only follows a new snapshot. Both regions go in
    # one file, of which the addon keeps the player's own house
    os.makedirs(output_dir, exist_ok=True)
    with open(os.path.join(output_dir, "Prices.lua"), "w") as file:
        file.write("-- Simple Auction Value's hourly prices, written by .github/prices.py\n")
        for region in REGIONS:
            for house_id in HOUSES:
                house_dir = houses[region, house_id]
                if snapshot_times(house_dir):
                    file.write(house_line(region, house_id, house_dir))
                    print(f"{region} {house_id} {'-'.join(HOUSES[house_id])}: {len(snapshot_times(house_dir))} snapshots")
    with open("SimpleAuctionValue.toc") as file:
        interface = re.search(r"^## Interface: (\d+)", file.read(), re.M).group(1)
    with open(os.path.join(output_dir, "SimpleAuctionDB.toc"), "w") as file:
        file.write(TOC.format(interface=interface, version=time.strftime("%Y.%m.%d.%H%M", time.gmtime())))


if __name__ == "__main__":
    main(*sys.argv[1:3])
