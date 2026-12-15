<img src="https://raw.githubusercontent.com/miyankooo/SimpleAuctionValue/main/.github/icon.png" width="64" height="64" alt="">

# Simple Auction Value

Its own auction prices and 14-day price history for every WoW Forever Auction House, right in Blizzard's Auction House.

- Shows every auction price as a % of the item's market value, in tooltips and the auction lists
- Knows the lowest price of every item on your faction's Auction House for every hour, new each day
- Averages 14 days of hourly prices over 7 or 14 days, as you pick

## Why use it

- Blizzard's Auction House stays your shop. The % column sits in its search results, buy and sell lists.
- No scanning needed. Prices for every item listed on your ruleset and faction arrive once a day.
- Auctionator adds its scans. Its daily lowest prices get their own Avg Min Buyout over the same days.
- TSM without the TSM addon. Reads the TSM desktop app's data, even with TradeSkillMaster disabled.
- Deals jump out. Cheap listings glow green.

## Relative column

- In Blizzard's auction lists and Auctionator's Shopping and Selling tabs
- Green is a good price, yellow fair, red poor
- Gray rests on fewer than 3 days of prices
- Sort by it in Auctionator's lists to find the cheapest listings

## Tooltips

- Simple Auction Value's own section: price age, Auction, Avg Min Buyout and Now vs Avg Min Buyout
- Auctionator's section: the same from your Auctionator scans
- With the TSM desktop app: Market Value, Now vs Market Value, Region Sale Avg, Now vs Region Sale Avg and Region Sale Rate
- Every other TSM figure can be turned on, such as Min Buyout, Recent Value, 60-Day Historical, Auctions, Region Market Avg, Region Historical and Region Sold per Day
- Region figures cover every ruleset and both factions
- Pick the order of the three sections and hide any line on the Tooltip settings page

## Highlight Deals

- Deals glow green in Blizzard's and Auctionator's buy lists
- A deal is at least 20% below market value
- With the TSM desktop app, a deal must also sell often: Region Sale Rate 60% for gear, 80% for other items
- The checkbox label counts the deals found

## Selling

- Items worth selling glow green in Auctionator's Selling tab
- Sale Scan refreshes the prices of everything in your bags in one click

## Full Scan

- One click on Auctionator's Shopping tab reads the lowest price of every item
- Progress shows on the button, such as Full Scan 42%

## Market value

- The average of each hour's lowest price over the last 7 or 14 days
- The cheapest and dearest fifth of the hours are left out, so one odd hour cannot move it
- Items without hourly prices use Auctionator's lowest price of each day, averaged the same way
- The Auction House settings page can switch lists and deals to TSM's Market Value or Region Sale Avg
- New prices show after a login or `/reload`

## Quick start

1. Hover any item, or shop in Blizzard's or Auctionator's lists. Green is a deal
2. Type `/sav` for settings, `/sav help` for commands
3. With the TSM desktop app, add your ruleset and faction there with Add Realm, such as EU - PvP (A). TradeSkillMaster can stay disabled

## Settings

Type `/sav` or pick Simple Auction Value in the addon menu.

- Main page: a short guide to reading prices, buying and selling, and the TSM desktop app
- Auction House page: 7 or 14 days for the Avg Min Buyout, what the Relative column measures against, the Good Selling Price, and on or off for the Relative column, Highlight Deals, the selling glow, Full Scan and Sale Scan
- Tooltip page: the order of the sections and each tooltip line
- Hover any setting for what it does
