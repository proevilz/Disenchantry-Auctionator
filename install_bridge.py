"""Enable the companion in a supported Disenchantry scanner (Python 3)."""
import argparse
import hashlib
import os
from pathlib import Path
import stat
import tempfile

SUPPORTED = {
    # Disenchantry 1.3.3, stock and resume-patched.
    "1928a4b091494d7dc1ad9dcbede3c1492d32c43d26ca92e560697a90f7f971ae",
    "fd5ed9997a6abe0c7635e68a57dbcf3c1d8c9cf938407c807b936f978d2e37d1",
    "5b03e1e5c7ee0160b7bf48e2b5d4bb7edca798dde059148a7256c4bfa81043f5",
    "2e156be3b884c9e817808e039620f63b72afb73f98a7b1fec0663230f854708b",
}

# Keep the existing filtering, item search, and purchase paths in charge.
EDITS = [
    ("    local filters = {}", """    Scan.snapshotScores = nil
    if Scan.useSnapshot then
        Scan.useSnapshot = nil
        local cache = DisenchantryAuctionator
        local rows, age
        if cache and cache.Read then rows, age = cache.Read() end
        if rows then
            Scan.summaries, Scan.total = rows, #rows
            Scan.state, Scan.filterDeadline = "filtering", GetTime() + 5
            Scan.snapshotScores = {}
            ns.App.Print(("Auction cache: %d min old. Checking candidates."):format(math.floor(age / 60)))
            changed()
            return
        end
    end
    local filters = {}"""),
    ("    Scan.rows, Scan.round, Scan.verified = {}, 0, {}",
     "    Scan.useSnapshot = true\n    Scan.rows, Scan.round, Scan.verified = {}, 0, {}"),
    ("                Scan.keys[#Scan.keys+1] = result.itemKey",
     """                if Scan.snapshotScores then
                    Scan.snapshotScores[key] = (value or 0) - (result.minPrice or 0)
                end
                Scan.keys[#Scan.keys+1] = result.itemKey"""),
    ("            Scan.missingData = #Scan.deferred", """            if Scan.snapshotScores then
                table.sort(Scan.keys, function(a, b)
                    local ka, kb = identity(a), identity(b)
                    local sa, sb = Scan.snapshotScores[ka], Scan.snapshotScores[kb]
                    if sa == sb then return ka < kb end
                    return sa > sb
                end)
                while #Scan.keys > 20 do table.remove(Scan.keys) end
            end
            Scan.missingData = #Scan.deferred"""),
    ("    Scan.nextRound = GetTime() + Scan.interval", """    if Scan.snapshotScores then
        Scan.verified = {}
        Scan.nextRound = GetTime()
    else
        Scan.nextRound = GetTime() + Scan.interval
    end"""),
    ("        if C_AuctionHouse.HasFullBrowseResults() then", """        if C_AuctionHouse.HasFullBrowseResults() then
            local cache = DisenchantryAuctionator
            if cache and cache.Save then cache.Save(Scan.summaries) end"""),
]


def transform(source, reverse=False):
    for original, modified in EDITS:
        before, after = (modified, original) if reverse else (original, modified)
        if source.count(before) != 1:
            raise ValueError("Scanner does not match the expected integration points.")
        source = source.replace(before, after)
    return source


def digest(source):
    return hashlib.sha256(source.encode()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("disenchantry", type=Path, help="Path to the Disenchantry addon folder")
    parser.add_argument("--remove", action="store_true", help="Remove only the cache bridge")
    args = parser.parse_args()
    target = args.disenchantry / "Core" / "AuctionScan.lua"
    raw = target.read_bytes()
    source = raw.decode().replace("\r\n", "\n")
    if digest(source) in SUPPORTED:
        if args.remove:
            print("Bridge already absent.")
            return
        result = transform(source)
    else:
        try:
            result = transform(source, reverse=True)
        except ValueError:
            result = ""
        if digest(result) not in SUPPORTED:
            raise SystemExit("Unsupported scanner. Expected stock or resume-patched Disenchantry 1.3.2 or 1.3.3.")
        if not args.remove:
            print("Bridge already installed.")
            return

    if b"\r\n" in raw:
        result = result.replace("\n", "\r\n")
    with tempfile.NamedTemporaryFile(dir=target.parent, delete=False) as temp:
        temp_path = Path(temp.name)
    try:
        temp_path.write_bytes(result.encode())
        temp_path.chmod(stat.S_IMODE(target.stat().st_mode))
        os.replace(temp_path, target)
    finally:
        if temp_path.exists():
            temp_path.unlink()
    print("Bridge removed." if args.remove else "Bridge installed.")


if __name__ == "__main__":
    main()
