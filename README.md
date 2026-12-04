# Disenchantry - Auctionator

<img src="docs/artwork.png" width="180" alt="A violet enchanting shard floating over auction coins">

**DE Scan** is a standalone auction-house tab for WoW Forever. It finds gear worth disenchanting using Auctionator material prices and checks the actual lots before purchase.

## Installation

1. Install Auctionator and copy the enclosed `Disenchantry_Auctionator` folder into `_forever_/Interface/AddOns`.
2. Reload the UI, open the auction house, select **Disenchantry** (or **DE Scan** when running standalone), and click **Scan**. You can use this tab with Disenchantry disabled.
3. A recent Auctionator incremental browse gives the scanner a head start. An empty or expired cache starts a live browse immediately.

## Upgrading from the scanner bridge

Install the new version in the same companion folder to keep your auction cache. The companion runs cached searches in Disenchantry’s existing tab when both addons are enabled. If you previously patched Disenchantry, updating it normally will clear the old bridge. For a supported older scanner, `python3 install_bridge.py --remove "/path/to/Disenchantry"` removes only the legacy cache integration. Future installs and updates require only the addon folder.

## Scanning and buying

Snapshots are scoped to realm and faction and expire after 20 minutes. The scanner checks all qualifying cached item variants live, then browses the auction house for other deals. An initial Buy click verifies the exact lot, quantity, and buyout. A second click submits the purchase. Switching tabs or closing the auction house pauses an active scan. Reopen the scanner tab and click **Resume** to continue.

The scanner saves its own auction filters. When Disenchantry is loaded, it can also read its blacklist, recorded disenchant samples, Salvager preferences, and Auctionator pricing preference. Standalone installs use Auctionator’s last-seen material prices by default.

## Credits

The scan, purchase, forecast and auction UI code was adapted from Disenchantry 1.3.3 by x_Raven_x and Rakuga under its [MIT license](Disenchantry_Auctionator/LICENSE-Disenchantry.txt). The standalone scanner and Auctionator cache integration are maintained here.
