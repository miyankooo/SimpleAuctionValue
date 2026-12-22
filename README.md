<img src="https://raw.githubusercontent.com/miyankooo/SimpleAuctionValue/main/.github/icon.png" width="64" height="64" alt="">

# Simple Auction Value

Standalone auction prices, live in-game spot scans and 14-day price history for every WoW Forever Auction House, right in Blizzard's Auction House.

- Runs standalone without Auctionator or TradeSkillMaster
- Shows every auction price as a % of the item's market value, in tooltips and the auction lists
- Combines 14 days of hourly Auction House price history with its own live in-game spot scans
- Optionally displays Auctionator scan averages and TSM desktop app figures

## Why use it

- Blizzard's Auction House stays your shop. The % column, Full Scan button and Highlight Deals checkbox sit directly on Blizzard's UI.
- Fresh averages and live spot prices. 7- or 14-day averages arrive once a day, while live spot prices update as you browse or on demand with Full Scan.
- Optional Auctionator support. Gives Auctionator's daily scans their own Avg Min Buyout in tooltips, uses variant history for gear suffixes and adds the Relative column, bag glow and Sale Scan to its tabs when installed.
- Optional TSM support. Reads the TSM desktop app's data even with TradeSkillMaster disabled.
- Deals jump out. Cheap listings glow green.

## Relative column

- In Blizzard's auction lists and (when installed) Auctionator's Shopping and Selling tabs
- Green is a good price, yellow fair, red poor
- Gray rests on fewer than 3 days of prices
- Sort by it in Auctionator's lists to find the cheapest listings

## Tooltips

- Simple Auction Value's own section: price age, Auction (newer of your in-game scan and the daily snapshot), Avg Min Buyout and Now vs Avg Min Buyout
- Optional Auctionator section: Auction, Avg Min Buyout of your Auctionator scans and Now vs Avg Min Buyout
- Optional TSM section: Market Value, Now vs Market Value, Region Sale Avg, Now vs Region Sale Avg and Region Sale Rate, plus every extra TSM figure on request
- Region figures cover every ruleset and both factions
- Pick the order of the three sections and hide any line on the Tooltip settings page

## Highlight Deals

- Deals glow green in Blizzard's buy lists and (when installed) Auctionator's buy lists
- Default deal threshold is 20% below market value, adjustable under Buying on the Auction House settings page
- With the TSM desktop app, a deal must also sell often: Region Sale Rate 60% for gear, 80% for other items
- The checkbox beside Full Scan counts the deals found

## Full Scan and Sale Scan

- Full Scan sits on Blizzard's Buy tab (and Auctionator's Shopping tab when installed) and records live spot prices for every item on the Auction House
- Normal browsing and item searches also update spot prices passively
- With Auctionator installed, items worth selling glow green in Auctionator's Selling tab and Sale Scan refreshes live prices for everything in your bags

## Market value

- The average of each hour's lowest price over the last 7 or 14 days
- The cheapest and dearest fifth of the hours are left out, so one odd hour cannot move it
- When Auctionator is installed, gear variants and items without hourly prices use Auctionator's daily lowest prices averaged the same way
- The Auction House settings page chooses what lists measure against: List Average, Auctionator List Average, TSM Market Value or TSM Region Sale Avg
- New daily prices show after a login or `/reload`

## Quick start

1. Hover any item, or shop in Blizzard's Auction House. Green is a deal
2. Click Full Scan on Blizzard's Buy tab whenever you want fresh live spot prices
3. Type `/sav` for settings, `/sav help` for commands
4. Optional: in the TSM desktop app, add your ruleset and faction with Add Realm, such as EU - PvP (A). TradeSkillMaster can stay disabled

## Settings

Type `/sav` or pick Simple Auction Value in the addon menu.

- Main page: a short guide to reading prices, scanning and optional Auctionator or TSM support
- Auction House page: Relative Column (Average Over, Measure Against, Show in Blizzard AH, Show in Auctionator), Buying (Good Deal Threshold, Highlight Deals, Show Full Scan Button) and Selling (Show Sale Scan Button, Highlight Items Worth Selling, Good Selling Price)
- Tooltip page: the order of the sections and each tooltip line
- Hover any setting for what it does
