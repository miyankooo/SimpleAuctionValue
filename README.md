<img src="https://raw.githubusercontent.com/miyankooo/SimpleAuctionValue/main/.github/icon.png" width="64" height="64" alt="">

# Simple Auction Value

Its own auction prices and 14-day price history for every WoW Forever Auction House, right in Blizzard's Auction House.

- **Delivers** its own prices: the lowest price of every item on your faction's Auction House for every hour, from Blizzard, new each day
- **Keeps** 14 days of hourly price history and calculates each item's Avg Min Buyout over 7 or 14 days, as you pick
- **Shows** every auction price as a % of it, in tooltips and Blizzard's auction lists

## Why use it

- **Blizzard's Auction House stays your shop.** The % column sits in its search results, buy and sell lists.
- **No scanning needed.** The prices come in Simple Auction DB, which the CurseForge app installs with it, and cover every item listed on your ruleset and faction.
- **Auctionator adds its scans.** Its daily lowest prices get their own Avg Min Buyout over the same days.
- **TSM without the TSM addon.** Reads the TSM desktop app's data directly, even with TradeSkillMaster disabled.
- **Deals jump out.** Cheap listings glow green.

## Features

### Relative column

- In Blizzard's auction lists and Auctionator's Shopping and Selling tabs
- Green is a good price, yellow fair, red poor
- Gray rests on fewer than 3 days of prices
- Sort by it in Auctionator's lists to find the cheapest listings

### Tooltips

- **Simple Auction Value:** snapshot age, Auction, Avg Min Buyout, Now vs Avg Min Buyout
- **Auctionator:** price age, Auction, Avg Min Buyout, Now vs Avg Min Buyout
- **TSM (optional):** Market Value of your faction's Auction House, Now vs Market Value, Region Sale Avg, Now vs Region Sale Avg, Region Sale Rate
- Off by default: every other TSM figure, such as Min Buyout, Recent Value, 60-Day Historical, Auctions, Region Market Avg, Region Historical and Region Sold per Day
- Region figures cover every ruleset and both factions, as TSM publishes sales per region only
- Pick the order of the three sections and hide any line on the Tooltip settings page

### Highlight Deals

- Deals glow green in Blizzard's and Auctionator's buy lists
- A deal is at least 20% below market value by default
- With TSM, a deal must also sell often: Region Sale Rate 60% for gear, 80% for other items by default
- The checkbox label counts the deals found

### Selling

- Items worth selling glow green in Auctionator's Selling tab
- **Sale Scan** refreshes the prices of everything in your bags in one click

### Full Scan

- One click on Auctionator's Shopping tab reads the lowest price of every item
- Progress shows on the button, such as Full Scan 42%

## How the market value works

- Each hour's lowest price on your Auction House, from Blizzard's API
- Averaged over the last 7 or 14 days, as you pick, without the cheapest and dearest fifth of the hours, so one odd hour cannot move it
- Items without hourly prices use Auctionator's lowest price of each day, averaged the same way
- The Auction House settings page switches lists and deals to TSM's Market Value or Region Sale Avg

## Where the prices come from

- Blizzard publishes a snapshot of every WoW Forever Auction House each hour
- Simple Auction Value's own service reads each snapshot within minutes and keeps 14 days of hourly history
- Once a day it publishes the prices as [Simple Auction DB](https://www.curseforge.com/wow/addons/simple-auction-db), a data addon of their own, so updates never replace your settings or the addon itself
- The CurseForge app installs Simple Auction DB with Simple Auction Value and brings the new prices each day
- New prices show after a login or `/reload`

## Quick start

1. Install it with the CurseForge app: Simple Auction DB with the prices comes with it
2. Hover any item, or shop in Blizzard's or Auctionator's lists: green is a deal
3. Type `/sav` for settings, `/sav help` for commands

## Settings

Type `/sav` or pick Simple Auction Value in the addon menu.

- Main page: where the prices come from, reading prices, buying and selling, and setting up the TSM desktop app
- Auction House page: how many days the Avg Min Buyout averages, 7 or 14, what the Relative column measures against (Avg Min Buyout, TSM Market Value or TSM Region Sale Avg), the Good Selling Price, the Good Buying Price and Minimum TSM Sale Rate for gear and for other items, and on or off for the Relative column in Auctionator and in Blizzard's lists, Highlight Deals, the selling glow, Full Scan and Sale Scan
- Tooltip page: show or hide each tooltip line
- Hover any setting for what it does, with a worked example on the price sliders

## Requirements

- **Auctionator** and **Simple Auction DB**, which the CurseForge app installs with it
- **Optional:** the TSM desktop app and the TradeSkillMaster addon
  - Add your ruleset and faction in the app with Add Realm, such as EU - PvP (A), so it downloads that Auction House's data
  - TradeSkillMaster can stay disabled: Simple Auction Value reads the app's data itself
  - New TSM data shows after a login or /reload
- The included TSM helper loads only when TSM is installed. Of Simple Auction DB only your own Auction House's prices stay in memory
