import json
from typing import Callable

from _util import VERSIONS_DIR, Helpers  # pyright: ignore[reportImplicitRelativeImport]

fetchers: dict[str, Callable[[], None]] = dict[str, Callable[[], None]]()


def fetcher(key: str) -> Callable[[Callable[[], None]], Callable[[], None]]:
    def decorator(fn: Callable[[], None]) -> Callable[[], None]:
        fetchers[key] = fn
        return fn

    return decorator


@fetcher("ds5dongle")
def ds5dongle() -> None:
    owner = "awalol"
    repo = "DS5Dongle"
    tag = Helpers.github_latest_tag(owner, repo)
    Helpers.prefetch_github(owner, repo, tag, destination="ds5dongle", fetchSubmodules=True)


@fetcher("dusklight")
def dusklight() -> None:
    owner = "TwilitRealm"
    repo = "dusklight"
    tag = Helpers.github_latest_tag(owner, repo)
    Helpers.prefetch_url(
        owner,
        repo,
        rev=tag.lstrip("v"),
        url=(
            f"https://github.com/{owner}/{repo}/releases/download/"
            f"{tag}/Dusklight-{tag}-linux-x86_64.AppImage"
        ),
    )


@fetcher("opengoal-launcher")
def opengoal_launcher() -> None:
    owner = "open-goal"
    repo = "launcher"
    # TODO pinned, AppImage broken on NixOS from 2.8.8+
    # see https://github.com/open-goal/launcher/issues/955
    rev = "2.8.6"
    Helpers.prefetch_url(
        owner,
        repo,
        rev=rev,
        url=(
            f"https://github.com/{owner}/{repo}/releases/download/"
            f"v{rev}/OpenGOAL-Launcher_{rev}_amd64.AppImage"
        ),
        destination="opengoal-launcher",
    )


@fetcher("polaris")
def polaris() -> None:
    with open(VERSIONS_DIR.parent / "flake.lock") as f:
        locked = json.load(f)["nodes"]["polaris"]["locked"]
    Helpers.prefetch_github(locked["owner"], locked["repo"], locked["rev"], fetchSubmodules=True)


if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser()
    parser.add_argument("fetchers", nargs="*", choices=[*fetchers, []], metavar="FETCHER")
    args = parser.parse_args()

    selected: list[str] = args.fetchers or list(fetchers)
    for key in selected:
        fetchers[key]()
