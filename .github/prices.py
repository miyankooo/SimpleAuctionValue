"""Hourly WoW Forever auction prices for Simple Market Value, from Blizzard's Game Data API.

Reads every Auction House of each region, keeps each item's lowest price per hourly snapshot for 7 days and writes
one Lua file per region that the in-game helper SimpleMarketValue_Prices loads. Per item ID, all variants together:
the lowest buyout or commodity unit price of the latest snapshot, empty when none is listed; the average of the
hourly lowest prices over 7 days without the cheapest and dearest 20% of hours; and how many hours had a listing.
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
import urllib.parse
import urllib.request

REGIONS = ("eu", "us")
WINDOW_SECONDS = 7 * 86400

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
## Title: Simple Market Value Prices
## Notes: Hourly auction prices for Simple Market Value, from Blizzard's WoW Forever auction API.
## Author: miyanko
## Version: {version}
## Category: Auctions
## IconTexture: Interface\\Icons\\ability_racial_timeismoney
## Dependencies: SimpleMarketValue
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


def fetch(url, access_token):
    """The JSON body and Last-Modified time of one API call, with one retry."""
    request = urllib.request.Request(url, headers={"Authorization": f"Bearer {access_token}", "Accept-Encoding": "gzip"})
    for attempt in (1, 2):
        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                body = response.read()
                if response.headers.get("Content-Encoding") == "gzip":
                    body = gzip.decompress(body)
                modified = email.utils.parsedate_to_datetime(response.headers["Last-Modified"]).timestamp()
                return json.loads(body), int(modified)
        except Exception:
            if attempt == 2:
                raise
            time.sleep(5)


def lowest_prices(region, house_id, access_token):
    """The house's snapshot time and each item's lowest price in it, in copper."""
    path = f"https://{region}.api.blizzard.com/data/wow/ruleset/{RULESET_IDS[HOUSES[house_id][0]]}/auctions/{house_id}"
    namespace = "?" + urllib.parse.urlencode({"namespace": f"dynamic-forever-{region}"})
    items, snapshot = fetch(path + namespace, access_token)
    commodities, _ = fetch(path + "/commodities" + namespace, access_token)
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


def update_history(path, snapshot, lowest):
    """Adds the snapshot to the house's history, unless it is already there, and drops snapshots past the window."""
    history = {}
    if os.path.exists(path):
        with gzip.open(path, "rt") as file:
            history = json.load(file)
    history[str(snapshot)] = {str(item_id): price for item_id, price in lowest.items()}
    newest = max(int(t) for t in history)
    history = {t: prices for t, prices in history.items() if int(t) > newest - WINDOW_SECONDS}
    with gzip.open(path, "wt") as file:
        json.dump(history, file, separators=(",", ":"))
    return history


def trimmed_average(prices):
    """The mean without the cheapest and dearest fifth of prices, rounded half up to the copper.

    The addon averages Auctionator's daily lowest prices the same way (Modules/PriceHistory.lua)."""
    prices = sorted(prices)
    cut = len(prices) // 5
    kept = prices[cut:len(prices) - cut]
    return (2 * sum(kept) + len(kept)) // (2 * len(kept))


def items_text(history):
    """id:latest:average:hours per item, sorted by item ID; latest is empty when the newest snapshot lists none."""
    newest = history[max(history, key=int)]
    hourly = {}
    for prices in history.values():
        for item_id, price in prices.items():
            hourly.setdefault(int(item_id), []).append(price)
    return ";".join(f"{item_id}:{newest.get(str(item_id), '')}:{trimmed_average(prices)}:{len(prices)}"
                    for item_id, prices in sorted(hourly.items()))


def main(history_dir, output_dir):
    os.makedirs(history_dir, exist_ok=True)
    os.makedirs(output_dir, exist_ok=True)
    access_token = token()
    jobs = [(region, house_id) for region in REGIONS for house_id in HOUSES]
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        futures = {job: pool.submit(lowest_prices, *job, access_token) for job in jobs}

    lines = {region: [] for region in REGIONS}
    for (region, house_id), future in futures.items():
        path = os.path.join(history_dir, f"{region}-{house_id}.json.gz")
        try:
            history = update_history(path, *future.result())
        except Exception as error:
            # A house that fails this hour keeps its earlier history and prices
            print(f"{region} {house_id}: {error}", file=sys.stderr)
            if not os.path.exists(path):
                continue
            with gzip.open(path, "rt") as file:
                history = json.load(file)
        ruleset, faction = HOUSES[house_id]
        lines[region].append(f'SimpleMarketValue_LoadPrices("{region.upper()}", "{ruleset}-{faction}", '
                             f'{max(int(t) for t in history)}, "{items_text(history)}")')
        print(f"{region} {house_id} {ruleset}-{faction}: {len(history)} snapshots")

    for region, region_lines in lines.items():
        with open(os.path.join(output_dir, f"{region}.lua"), "w") as file:
            file.write("-- Simple Market Value's hourly prices, written by .github/prices.py\n")
            file.write("\n".join(region_lines) + "\n")
    with open("SimpleMarketValue.toc") as file:
        interface = re.search(r"^## Interface: (\d+)", file.read(), re.M).group(1)
    with open(os.path.join(output_dir, "SimpleMarketValue_Prices.toc"), "w") as file:
        file.write(TOC.format(interface=interface, version=time.strftime("%Y.%m.%d.%H%M", time.gmtime())))
    if not any(lines.values()):
        sys.exit("No house returned prices")


if __name__ == "__main__":
    main(*sys.argv[1:3])
