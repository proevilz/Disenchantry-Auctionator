# Disenchantry - Auctionator

<img src="docs/artwork.png" width="180" alt="A violet enchanting shard floating over auction coins">

A WoW Forever companion by **proevilz**. Click **Scan** in Disenchantry to check promising gear from a recent browse before the full live scan. The cache survives a reload or logout and is scoped to your realm and faction.

## Installation

1. Install Auctionator and Disenchantry. Download and extract this repository. Copy the enclosed `Disenchantry_Auctionator` folder into your Forever client’s `Interface/AddOns` directory.
2. From the extracted repository, run the bridge installer with Python 3. Pass the path to the **Disenchantry** folder. For a default macOS installation:

   ```sh
   python3 install_bridge.py "/Applications/World of Warcraft/_forever_/Interface/AddOns/Disenchantry"
   ```

   On Windows use `py -3 install_bridge.py "C:\path\to\_forever_\Interface\AddOns\Disenchantry"` and substitute your game path.
3. Reload the game UI and complete an Auctionator browse scan or a Disenchantry browse. Your next fresh Disenchantry scan can use that snapshot.

The installer checks the scanner contents before writing. It supports stock Disenchantry 1.3.2 and the proevilz resume-patched 1.3.2 scanner. Re-run it after reinstalling a supported version. To remove the bridge, repeat the command with `--remove`, then remove the companion folder.

## How scanning works

Snapshots contain item variants, browse minimum prices, and quantities. The companion captures Auctionator 354’s completed summary browse and Disenchantry’s completed live browse. The latest snapshot for each market expires after 30 minutes.

Disenchantry applies its current filters and ranks candidates by estimated disenchant value minus the observed browse minimum. It checks up to 20 item variants live, then requests the normal broad browse to catch new auctions. A snapshot cannot establish the seller, buyout, or availability of an individual auction. Only the live search can populate a purchase row.

## Project files

- [Short listing summary](docs/summary.md)
- [Listing description](docs/description.md)
- [Project artwork](docs/artwork.png)
- [Artwork prompt](docs/artwork-prompt.md)

The companion and scanner bridge are by proevilz. Disenchantry is by x_Raven_x and includes work by Rakuga. Its [MIT notice](licenses/Disenchantry.txt) accompanies the scanner integration.
