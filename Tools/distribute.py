"""Prepare the four release assets for the game repository or its LiveContainer mirror.

Only --publish uploads files. Tag-specific URLs keep older cached manifests
paired with the correct binary when a new release becomes latest.
"""
import argparse
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import zipfile

MIRROR = "darknessest/axiom-ipa"
SOURCE = "darknessest/axiom-2d"


def prepare(ipa, checksum, tag, date, dest, repo=MIRROR):
    if repo not in (SOURCE, MIRROR):
        raise ValueError("Unexpected release repository")
    home = "https://github.com/" + repo
    if not re.fullmatch(r'v\d+\.\d+\.\d+|build-\d+-\d+', tag):
        raise ValueError("Invalid release tag")
    digest = hashlib.sha256(ipa.read_bytes()).hexdigest()
    if checksum.read_text().split()[0] != digest:
        raise ValueError("Release checksum mismatch")
    with zipfile.ZipFile(ipa) as archive:
        info = plistlib.loads(archive.read("Payload/Axiom.app/Info.plist"))
        if archive.testzip() is not None or not archive.getinfo("Payload/Axiom.app/Axiom").file_size:
            raise ValueError("Bad app archive")
    if info["CFBundleIdentifier"] != "games.axiom.chambers" or info["CFBundleSupportedPlatforms"] != ["iPhoneOS"]:
        raise ValueError("Expected Axiom for iPhoneOS")
    version = info["CFBundleShortVersionString"]
    if tag.startswith("v") and tag[1:] != version:
        raise ValueError("Tag and bundle version differ")
    base = f"{home}/releases/download/{tag}/"
    release = dict(version=version, buildVersion=str(info["CFBundleVersion"]), date=date,
                   size=ipa.stat().st_size, minOSVersion=info["MinimumOSVersion"],
                   downloadURL=base+"Axiom.ipa", sha256=digest,
                   localizedDescription=f"Axiom {version} for iPhone and iPad.")
    app = dict(name="Axiom", bundleIdentifier=info["CFBundleIdentifier"],
               developerName="darknessest", subtitle="A laboratory for impossible physics",
               localizedDescription="Explore 36 miniature chambers. Change one law of the world to find a way out.",
               iconURL=base+"icon.png", tintColor="54F3DC", versions=[release],
               version=version, versionDate=date, size=release["size"], downloadURL=release["downloadURL"])
    source = dict(name="Axiom", identifier="games.axiom.source", website=home,
                  iconURL=app["iconURL"], tintColor=app["tintColor"], apps=[app], news=[])
    dest.mkdir(parents=True,exist_ok=True)
    shutil.copyfile(ipa,dest/"Axiom.ipa")
    (dest/"Axiom.ipa.sha256").write_text(digest+"  Axiom.ipa\n")
    (dest/"apps.json").write_text(json.dumps(source,indent=2)+"\n")
    shutil.copyfile(Path(__file__).resolve().parents[1]/"Sources/Assets.xcassets/AppIcon.appiconset/AppIcon.png",dest/"icon.png")
    return [dest/name for name in ("Axiom.ipa","Axiom.ipa.sha256","apps.json","icon.png")]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ipa",type=Path)
    parser.add_argument("checksum",type=Path)
    parser.add_argument("tag")
    parser.add_argument("dest",type=Path)
    parser.add_argument("--date",default=datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"))
    parser.add_argument("--repository", choices=(SOURCE, MIRROR), default=MIRROR,
                        help="Use this GitHub repository for every URL in the feed")
    parser.add_argument("--publish",action="store_true",help="Create a release on the mirror only")
    args = parser.parse_args()
    if args.publish and args.repository != MIRROR:
        parser.error("The game repository publishes its own release")
    home = "https://github.com/" + args.repository
    files = prepare(args.ipa,args.checksum,args.tag,args.date,args.dest,args.repository)
    if args.publish:
        subprocess.run(["gh","release","create",args.tag,*files,"--repo",MIRROR,
                        "--title","Axiom "+args.tag,"--notes",
                        "Unsigned iOS build. Download Axiom.ipa in Safari and select it with + in LiveContainer. "
                        "For public releases, add this source in LiveContainer’s Sources manager.\n\n"
                        +home+"/releases/latest/download/apps.json"],check=True)
    print(home+"/releases/latest/download/apps.json")


if __name__=="__main__":
    main()
