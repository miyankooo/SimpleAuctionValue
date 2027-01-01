# Changelog

## [3.3.0](https://github.com/miyankooo/SimpleAuctionValue/compare/v3.2.2...v3.3.0) (2027-01-01)


### Features

* the settings are pages of the game's own settings list, with the help in each tooltip ([685dba2](https://github.com/miyankooo/SimpleAuctionValue/commit/685dba291324854956b07d1aff807d0af69a4611))

## [3.2.2](https://github.com/miyankooo/SimpleAuctionValue/compare/v3.2.1...v3.2.2) (2027-01-01)


### Bug Fixes

* opening the Tooltip page in the settings no longer freezes the game ([0aea5eb](https://github.com/miyankooo/SimpleAuctionValue/commit/0aea5ebe5b4f4e548a40fa53a8b4f03bcd0dffb6))

## [3.2.1](https://github.com/miyankooo/SimpleAuctionValue/compare/v3.2.0...v3.2.1) (2027-01-01)


### Bug Fixes

* item tooltips show the age of TSM's figures again, and Simple Auction Value's age fits a price taken from Auctionator ([2449929](https://github.com/miyankooo/SimpleAuctionValue/commit/2449929979ee44378f04b9fc80a63ba26bcca22b))

## [3.2.0](https://github.com/miyankooo/SimpleAuctionValue/compare/v3.1.2...v3.2.0) (2027-01-01)


### Features

* one chat line welcomes you instead of a window, and the settings light up on hover ([edb12c0](https://github.com/miyankooo/SimpleAuctionValue/commit/edb12c0a853490d54dac43021446602315eb7ee1))

## [3.1.2](https://github.com/miyankooo/SimpleAuctionValue/compare/v3.1.1...v3.1.2) (2026-12-31)


### Bug Fixes

* the settings, item tooltips and guide say how to get TSM figures back, such as enabling the TradeSkillMaster addon, and Highlight Deals finds deals again when TSM has no app data ([b162b10](https://github.com/miyankooo/SimpleAuctionValue/commit/b162b10733b5186ae0a732fd1a16dc89295b6ab9))

## [3.1.1](https://github.com/miyankooo/SimpleAuctionValue/compare/v3.1.0...v3.1.1) (2026-12-29)


### Bug Fixes

* read TSM figures through TSM_API and remove obsolete SimpleAuctionValue_TSM helper ([08ca5b4](https://github.com/miyankooo/SimpleAuctionValue/commit/08ca5b48e2b0aea0e26f58c0c8a2d2c30b036aaa))

## [3.1.0](https://github.com/miyankooo/SimpleAuctionValue/compare/v3.0.0...v3.1.0) (2026-12-22)


### Features

* run standalone without Auctionator or TSM with built-in spot scanning, Blizzard AH controls and Buying/Selling settings ([ceb879a](https://github.com/miyankooo/SimpleAuctionValue/commit/ceb879ab4e38e8b289036b013399fb8f99280d1d))

## [3.0.0](https://github.com/miyankooo/SimpleAuctionValue/compare/v2.11.1...v3.0.0) (2026-12-15)


### ⚠ BREAKING CHANGES

* the addon's folder is now SimpleAuctionValue and its settings SimpleAuctionValueSettings, so every setting starts from its default once. The slash command is /sav.

### Features

* a deal follows one fixed rule, 20% below the market value and with TSM a sale rate of 60% for gear and 80% for other items, so the Buying Gear and Buying Other Items settings are gone ([32c4a06](https://github.com/miyankooo/SimpleAuctionValue/commit/32c4a06fef75fc9ca1d011f07a4fb05946252ddb))
* a guide window explains the addon at the first login and again with /sav intro ([36b1071](https://github.com/miyankooo/SimpleAuctionValue/commit/36b1071feecb2e11411530bd94a41b238378b28a))
* Auctionator's Auction line moves into Auctionator's own tooltip section ([36b1071](https://github.com/miyankooo/SimpleAuctionValue/commit/36b1071feecb2e11411530bd94a41b238378b28a))
* Average Over picks a 7-day or 14-day Avg Min Buyout for the hourly prices and Auctionator's scans alike ([36b1071](https://github.com/miyankooo/SimpleAuctionValue/commit/36b1071feecb2e11411530bd94a41b238378b28a))
* its own hourly prices of every WoW Forever Auction House from Blizzard, with 14 days of history, in tooltips, the Relative column and the glows, delivered once a day by Simple Auction DB through the CurseForge app ([36b1071](https://github.com/miyankooo/SimpleAuctionValue/commit/36b1071feecb2e11411530bd94a41b238378b28a))
* Simple Market Value becomes Simple Auction Value, with its prices in the separate addon Simple Auction DB ([36b1071](https://github.com/miyankooo/SimpleAuctionValue/commit/36b1071feecb2e11411530bd94a41b238378b28a))
* the price feed keeps 14 days of hourly prices and ships each item's 7-day and 14-day Avg Min Buyout, so players can pick either ([f02c6b4](https://github.com/miyankooo/SimpleAuctionValue/commit/f02c6b44b65f5d062b941b3a3d79d5ab90611ab0))
* the settings are three scrolling pages, a guide, Auction House and Tooltip ([36b1071](https://github.com/miyankooo/SimpleAuctionValue/commit/36b1071feecb2e11411530bd94a41b238378b28a))
* the Tooltip page picks the order of the three tooltip sections and shows any of TSM's ten figures ([36b1071](https://github.com/miyankooo/SimpleAuctionValue/commit/36b1071feecb2e11411530bd94a41b238378b28a))

## [2.11.1](https://github.com/miyankooo/SimpleMarketValue/compare/v2.11.0...v2.11.1) (2026-12-09)


### Bug Fixes

* a click on the Relative header in Blizzard's lists no longer sorts them by Name, and hovering it says what the column measures against and that Auctionator's lists sort by it ([575b1c6](https://github.com/miyankooo/SimpleMarketValue/commit/575b1c6191e3c323652ea623994d2d47beff6ae5))
* the source headings in item tooltips show in gold, the colour of Auctionator's Vendor and Auction labels above them ([b10b97a](https://github.com/miyankooo/SimpleMarketValue/commit/b10b97af222975c174d126c30e122aea2160365e))

## [2.11.0](https://github.com/miyankooo/SimpleMarketValue/compare/v2.10.0...v2.11.0) (2026-12-06)


### Features

* an Auction House settings page picks what the lists measure against and turns each column, glow and button on or off, and a Getting Started page and two-line help explain every setting ([3b170bb](https://github.com/miyankooo/SimpleMarketValue/commit/3b170bb258c82186f36a9e09e8416207e8e24a83))
* lists and deals measure against TSM's market value of your faction's Auction House, and tooltips add TSM's 60-day historical, region sale figures and the addon's own Simple Market Value ([7319224](https://github.com/miyankooo/SimpleMarketValue/commit/7319224a189f968ba9ec716abf0ba8dd5e18f7e4))


### Bug Fixes

* price times and scan prices are kept per faction's Auction House, as Auctionator keeps its prices, instead of in one table both factions shared ([1013e78](https://github.com/miyankooo/SimpleMarketValue/commit/1013e780947515747c2138e69651ee2fe3acc9c9))

## [2.10.0](https://github.com/miyankooo/SimpleMarketValue/compare/v2.9.0...v2.10.0) (2026-12-06)


### Features

* a Tooltip page in the settings shows or hides each of the five lines the addon adds to item tooltips, so TSM lines TradeSkillMaster's own tooltip already shows can go ([67d71a5](https://github.com/miyankooo/SimpleMarketValue/commit/67d71a58df713263c6267346b8794fbcd346eb90))

## [2.9.0](https://github.com/miyankooo/SimpleMarketValue/compare/v2.8.0...v2.9.0) (2026-11-24)


### Features

* Full Scan reads the lowest price of every item, as often as you like, and the 14-day average rests on each day's lowest price; tick Full Scan Reads Every Listing for the full listing scan, once every 15 minutes ([04528d6](https://github.com/miyankooo/SimpleMarketValue/commit/04528d6248cb37c24edd19b9b3ee3c9d17c05c87))
* the settings name each option for what it sets, Good Selling Price, Good Buying Price and Minimum TSM Sale Rate, under Scanning, Selling, Buying Gear and Buying Other Items, and a greyed option says why in its tooltip ([04528d6](https://github.com/miyankooo/SimpleMarketValue/commit/04528d6248cb37c24edd19b9b3ee3c9d17c05c87))

## [2.8.0](https://github.com/miyankooo/SimpleMarketValue/compare/v2.7.0...v2.8.0) (2026-11-23)


### Features

* Full Scan and Sale Scan show their progress in their labels again, in place of the game's loading spinner: Full Scan counts up its percentage, such as Full Scan 42%, and Sale Scan the bag items searched, such as Sale Scan 3/12 ([d2495d5](https://github.com/miyankooo/SimpleMarketValue/commit/d2495d57010478f5cdcc85f6f3775c1725df05d2))

## [2.7.0](https://github.com/miyankooo/SimpleMarketValue/compare/v2.6.0...v2.7.0) (2026-11-19)


### Features

* Auctionator's lists follow a changed threshold at once, with no new search ([afd76ed](https://github.com/miyankooo/SimpleMarketValue/commit/afd76ed088d756399f1154a07683d9fcb48a8fd6))
* Highlight Deals lights deals green in every buy list, Auctionator's too, and unticked no row glows ([afd76ed](https://github.com/miyankooo/SimpleMarketValue/commit/afd76ed088d756399f1154a07683d9fcb48a8fd6))
* the game's loading spinner turns beside Full Scan and Sale Scan while they run, and their labels stay plain; between scans Full Scan greys out and its tooltip says how long ([7aa7139](https://github.com/miyankooo/SimpleMarketValue/commit/7aa7139b10a9e4b5314b2d3d260cc15e7c0e8ba8))
* the Highlight Deals label counts the deals in your Shopping results ([afd76ed](https://github.com/miyankooo/SimpleMarketValue/commit/afd76ed088d756399f1154a07683d9fcb48a8fd6))
* the settings have a Gear, Equipment and Weapons section and an All Other Items section, each with a Deal Threshold, a Sale Rate and Ignore Sale Rate, in place of the Buying and Highlight Deals sections ([7aa7139](https://github.com/miyankooo/SimpleMarketValue/commit/7aa7139b10a9e4b5314b2d3d260cc15e7c0e8ba8))


### Bug Fixes

* an item TSM sees sell rarely, such as 5% of the time, no longer glows as a deal however cheap ([7aa7139](https://github.com/miyankooo/SimpleMarketValue/commit/7aa7139b10a9e4b5314b2d3d260cc15e7c0e8ba8))
* the deal thresholds, sale rates and Highlight Deals choice set in 2.6.0 carry over to the new settings ([7aa7139](https://github.com/miyankooo/SimpleMarketValue/commit/7aa7139b10a9e4b5314b2d3d260cc15e7c0e8ba8))
* the welcome line no longer promises a TSM price trend ([afd76ed](https://github.com/miyankooo/SimpleMarketValue/commit/afd76ed088d756399f1154a07683d9fcb48a8fd6))

## [2.6.0](https://github.com/miyankooo/SimpleMarketValue/compare/v2.5.0...v2.6.0) (2026-11-16)


### Features

* average the cheapest listings of every scan into the 14-day average, as TSM's Market Value does ([110d22a](https://github.com/miyankooo/SimpleMarketValue/commit/110d22a82b861254e38984677aca8bc5fdb5ace2))
* Highlight Deals asks for 20% under the market value, with its own sale rate for gear: 80% for commodities, 60% for gear ([df4a440](https://github.com/miyankooo/SimpleMarketValue/commit/df4a44083d190a444c1d35870716a3171a70e89c))
* set the Highlight Deals price and sale rate thresholds in the settings ([b572e33](https://github.com/miyankooo/SimpleMarketValue/commit/b572e331e03ca2e8cf66d79655be89a8329943e1))

## [2.5.0](https://github.com/miyankooo/SimpleMarketValue/compare/v2.4.0...v2.5.0) (2026-11-14)


### Features

* the tooltip's percentage rows read Now vs Average and Now vs Sale Avg, so it is clear they judge the latest lowest buyout ([568dbf3](https://github.com/miyankooo/SimpleMarketValue/commit/568dbf342985189aa69b5b639d5faacca8240a8a))

## [2.4.0](https://github.com/miyankooo/SimpleMarketValue/compare/v2.3.1...v2.4.0) (2026-11-13)


### Features

* item tooltips keep Auctionator's own Vendor and Auction lines and add only a few rows under them: Auctionator's Min. Buyout Average with the percentage against it, and with TSM its Sale Average, the percentage against it and the Sale Rate ([167711b](https://github.com/miyankooo/SimpleMarketValue/commit/167711bae42608cf02f0012cc50d22700a9b5548))
* Sale Assist and TSM's Market Value are gone from item tooltips, and each section shows its age in brackets after its name, such as Auctionator (13m) ([28fdaba](https://github.com/miyankooo/SimpleMarketValue/commit/28fdabad6dc648c907f19bd0f471e7c17c1e3338))


### Bug Fixes

* the tooltip rows always sit right under Auctionator's Vendor and Auction lines, also when other addons such as Questie or RestedXP add their own lines ([b8b079f](https://github.com/miyankooo/SimpleMarketValue/commit/b8b079f8fb5349eac17cf7f7e54454d86f31d5ce))

## [2.3.1](https://github.com/miyankooo/SimpleMarketValue/compare/v2.3.0...v2.3.1) (2026-11-12)


### Bug Fixes

* players without TSM no longer get a Lua warning at login: the TSM desktop app's data now loads through a small helper, Simple Market Value TSM, only when TSM's AppHelper folder is installed ([9ed3f3d](https://github.com/miyankooo/SimpleMarketValue/commit/9ed3f3d65d48964277b3ab29214f65be8991fb3d))

## [2.3.0](https://github.com/miyankooo/SimpleMarketValue/compare/v2.2.1...v2.3.0) (2026-11-12)


### Features

* a TSM Sales section at the end of the Market Value block holds the Sale Rate and Daily Sold ([fe57b62](https://github.com/miyankooo/SimpleMarketValue/commit/fe57b624244ab517b5747a081d2b9889b709482d))
* Auctionator's Average Price is the median of its daily lowest prices over the last 14 days, and the TSM section shows TSM's Sale Average and Market Value, each with the percentage of the Min Buyout against it ([ddbf1e0](https://github.com/miyankooo/SimpleMarketValue/commit/ddbf1e0381f927ba65fa1d297d22e84de5dc7ec6))
* everything works with Auctionator alone, and the TSM desktop app only adds to it: Highlight Deals now also works without TSM and lights items 50% below their Average Price ([ff5ef73](https://github.com/miyankooo/SimpleMarketValue/commit/ff5ef73ef45d7a8644b3e6008ce35c0144f0c4d4))
* item tooltips show one Market Value block with every price: Vendor, then Auctionator's Min Buyout and Average Price, then TSM's figures, each average followed by the percentage of the Min Buyout against it, and Auctionator's own Vendor and Auction lines move into it ([e98d62c](https://github.com/miyankooo/SimpleMarketValue/commit/e98d62cd49a166409981e4c56f41f05b4fe51541))
* Sale Assist, the first line of the Market Value block while you sell, says where to sell an item: Auction, Auction maybe when today's price is low, or Vendor, weighing the vendor price against the expected auction proceeds after the 5% cut and the deposits lost on unsold listings ([bb96186](https://github.com/miyankooo/SimpleMarketValue/commit/bb961861ba1874e5cd05d5578fae11bedfefd985))
* the timing verdict, such as Strong Buy, Sell Now or Hold, is gone from item tooltips, so the prices speak for themselves ([e98d62c](https://github.com/miyankooo/SimpleMarketValue/commit/e98d62cd49a166409981e4c56f41f05b4fe51541))


### Bug Fixes

* the Deals button is now the Highlight Deals checkbox beside Full Scan, so its tick shows at a glance whether only great deals glow ([688b887](https://github.com/miyankooo/SimpleMarketValue/commit/688b8873fc0072c92cf7bb1c6de84971b781791c))
* the TSM heading in item tooltips shows how old TSM's figures are, not when the TSM app last synced ([06b4e2a](https://github.com/miyankooo/SimpleMarketValue/commit/06b4e2a0f02c692036b0eb13b8eef63ad49ce0b0))
* with the TSM desktop app, Highlight Deals lights only prices at least 50% below both TSM's Sale Average and Auctionator's Average Price, at a TSM Sale Rate of 80% or more, so a price that is normal on your own auction house no longer counts as a great deal ([06b4e2a](https://github.com/miyankooo/SimpleMarketValue/commit/06b4e2a0f02c692036b0eb13b8eef63ad49ce0b0))

## [2.2.1](https://github.com/miyankooo/SimpleMarketValue/compare/v2.2.0...v2.2.1) (2026-11-11)


### Bug Fixes

* the great deals button beside Full Scan is now called Deals, a shorter name for the crowded Shopping tab row ([cef9ffb](https://github.com/miyankooo/SimpleMarketValue/commit/cef9ffbb23ba88290c2e1be3baecdd93b8e8d719))

## [2.2.0](https://github.com/miyankooo/SimpleMarketValue/compare/v2.1.0...v2.2.0) (2026-11-11)


### Features

* Auctionator's commodity buy screen shows a Relative column beside the price, sortable like the others ([4a5ccee](https://github.com/miyankooo/SimpleMarketValue/commit/4a5cceede2e9337dfb3abc7b22f68362de0af07b))
* Highlight Great Deals beside Full Scan makes only great deals glow green in every buy list, items at least 50% below their market value that TSM sees sell 80% of the time or more ([2b104ea](https://github.com/miyankooo/SimpleMarketValue/commit/2b104ea619efbbe922c8727b909cd0a809384b54))
* the first-login welcome line recommends the TSM desktop app when its prices are missing ([7cfd3c9](https://github.com/miyankooo/SimpleMarketValue/commit/7cfd3c9b3a1363b1de1d420fcfaa3e7e3f4324dc))
* TSM's Sale Rate in item tooltips shows green from 80%, yellow from 60%, orange from 40% and red below, so you see at a glance how easily an item sells ([7ceee10](https://github.com/miyankooo/SimpleMarketValue/commit/7ceee10c6268ea41f2c4eb848438f1d975c22a7a))


### Bug Fixes

* the Relative percentage in Blizzard's search results moves from the cramped price column to the end of the name column, under its own header ([fc25eee](https://github.com/miyankooo/SimpleMarketValue/commit/fc25eeeee2eb1300e33bd02c7b6e7e1b744523e2))

## [2.1.0](https://github.com/miyankooo/SimpleMarketValue/compare/v2.0.0...v2.1.0) (2026-11-09)


### Features

* item tooltips show a buy or sell timing verdict beside Market Value ([280265c](https://github.com/miyankooo/SimpleMarketValue/commit/280265c1c6ab99fb6a8f9306b663815ecc646584))
* percentages and the timing verdict show green for a good price, yellow for a fair one and red for a poor one, by your Deal and Sell Thresholds ([a4764bf](https://github.com/miyankooo/SimpleMarketValue/commit/a4764bf1db7147a1869dd4b8f912616b55814572))
* TSM figures come straight from the TSM desktop app's data, so the TradeSkillMaster addon can stay disabled ([7784238](https://github.com/miyankooo/SimpleMarketValue/commit/77842380674e6eccc208985838c26293d7e4f0fc))

## [2.0.0](https://github.com/miyankooo/SimpleMarketValue/compare/v1.0.0...v2.0.0) (2026-11-09)


### ⚠ BREAKING CHANGES

* settings saved under Auctionator Market Value start over at their defaults, and /amv no longer works.

### Features

* rename the addon to Simple Market Value ([5721153](https://github.com/miyankooo/SimpleMarketValue/commit/5721153ab0879a058c4bb4e6f683d300d195b264))
* item tooltips show a Market Value section with an Auctionator block and a TSM block, each headed by the age of its data: Auctionator's List Average and Market Value, and TSM's Sale Average, Sale Rate, Daily Sold and Market Value ([f029484](https://github.com/miyankooo/SimpleMarketValue/commit/f029484338d50f203479d9a1d43309ef303606b5))
* the Relative column, the deal glow and the bag glow measure against TSM's region sale average wherever TradeSkillMaster has one ([28929b2](https://github.com/miyankooo/SimpleMarketValue/commit/28929b2276eda1eabf666c38ce96082c26071958))
* remove Similar Items from selling ([4eef8a4](https://github.com/miyankooo/SimpleMarketValue/commit/4eef8a4be8f80918256bbae8b829eefb0d0f1974))
* remove the percentage beside the price in Blizzard's and Auctionator's sell windows ([28929b2](https://github.com/miyankooo/SimpleMarketValue/commit/28929b2276eda1eabf666c38ce96082c26071958))

## 1.0.0 (2026-11-08)


### Features

* /amv opens the settings, /amv help lists the commands and /amv intro shows the welcome line and tip again ([4cb30ea](https://github.com/miyankooo/AuctionatorMarketValue/commit/4cb30ea297073865ddba480f104f7e542a3af7ef))
* a Full Scan button on Auctionator's Shopping tab refreshes every price, with its progress on the button ([4cb30ea](https://github.com/miyankooo/AuctionatorMarketValue/commit/4cb30ea297073865ddba480f104f7e542a3af7ef))
* a price you type to sell shows its percentage before you post ([4cb30ea](https://github.com/miyankooo/AuctionatorMarketValue/commit/4cb30ea297073865ddba480f104f7e542a3af7ef))
* a Relative column in Auctionator's Shopping and Selling tabs and in Blizzard's auction lists ([4cb30ea](https://github.com/miyankooo/AuctionatorMarketValue/commit/4cb30ea297073865ddba480f104f7e542a3af7ef))
* a welcome line and a help tip at Full Scan show new players where to start ([4cb30ea](https://github.com/miyankooo/AuctionatorMarketValue/commit/4cb30ea297073865ddba480f104f7e542a3af7ef))
* auction lists show each price as a percentage of the average, and deals glow green ([4cb30ea](https://github.com/miyankooo/AuctionatorMarketValue/commit/4cb30ea297073865ddba480f104f7e542a3af7ef))
* compare every auction price to its market value in Auctionator and Blizzard's Auction House ([4cb30ea](https://github.com/miyankooo/AuctionatorMarketValue/commit/4cb30ea297073865ddba480f104f7e542a3af7ef))
* Sale Scan refreshes the prices of everything in your bags with one click ([4cb30ea](https://github.com/miyankooo/AuctionatorMarketValue/commit/4cb30ea297073865ddba480f104f7e542a3af7ef))
* similar auctions help you price gear and bags ([4cb30ea](https://github.com/miyankooo/AuctionatorMarketValue/commit/4cb30ea297073865ddba480f104f7e542a3af7ef))
* tooltips show an item's 14-day average from Auctionator and how its last price compares ([4cb30ea](https://github.com/miyankooo/AuctionatorMarketValue/commit/4cb30ea297073865ddba480f104f7e542a3af7ef))
* TradeSkillMaster support: tooltips also show TSM's market value, from the TSM addon or from the TSM desktop app's data ([4cb30ea](https://github.com/miyankooo/AuctionatorMarketValue/commit/4cb30ea297073865ddba480f104f7e542a3af7ef))
