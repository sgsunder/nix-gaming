import json
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path
from urllib.request import Request, urlopen

SEMVER_REGEX = re.compile(r"^v?(\d+)\.(\d+)\.(\d+)(?:\.(\d+))?$")

VERSIONS_DIR = Path(
    os.environ.get("VERSIONS_DIR") or Path(__file__).resolve().parents[1] / "versions"
)


class Helpers:
    @classmethod
    def _run_external(cls, args: list[str]) -> str:
        proc = subprocess.run(args, text=True, capture_output=True)
        if proc.returncode != 0:
            raise RuntimeError(
                f"COMMAND FAILED (exit {proc.returncode}): {' '.join(args)}\n{proc.stderr.strip()}"
            )
        return proc.stdout

    @classmethod
    def github_latest_tag(cls, owner: str, repo: str) -> str:
        req = Request(f"https://api.github.com/repos/{owner}/{repo}/tags?per_page=100")
        if "GITHUB_TOKEN" in os.environ:
            req.add_header("authorization", f"Bearer {os.environ['GITHUB_TOKEN']}")
        with urlopen(req) as resp:
            data = json.loads(resp.read())
        tagged = [
            (tuple(int(x) for x in m.groups(0)), t["name"])
            for t in data
            if (m := SEMVER_REGEX.match(t["name"]))
        ]
        return max(tagged)[1]

    @classmethod
    def github_latest_release(cls, owner: str, repo: str) -> str:
        tagged: list[tuple[tuple[int, ...], str]] = []
        page = 1
        while True:
            req = Request(
                f"https://api.github.com/repos/{owner}/{repo}/releases?per_page=100&page={page}"
            )
            if "GITHUB_TOKEN" in os.environ:
                req.add_header("authorization", f"Bearer {os.environ['GITHUB_TOKEN']}")
            with urlopen(req) as resp:
                data = json.loads(resp.read())
            if not data:
                break
            for r in data:
                if r.get("draft") or r.get("prerelease"):
                    continue
                if m := SEMVER_REGEX.match(r["tag_name"]):
                    tagged.append((tuple(int(x) for x in m.groups(0)), r["tag_name"]))
            page += 1
        return max(tagged)[1]

    @classmethod
    def github_branch_latest_commit(cls, owner: str, repo: str, branch: str) -> str:
        req = Request(f"https://api.github.com/repos/{owner}/{repo}/branches/{branch}?per_page=1")
        if "GITHUB_TOKEN" in os.environ:
            req.add_header("authorization", f"Bearer {os.environ['GITHUB_TOKEN']}")
        with urlopen(req) as resp:
            data = json.loads(resp.read())
        return data["commit"]["sha"]

    @classmethod
    def prefetch_url(
        cls,
        owner: str,
        repo: str,
        rev: str,
        url: str,
        destination: str | None = None,
        unpack: bool = False,
    ) -> None:
        if destination is None:
            destination = repo
        print(f"Prefetching {url}")
        cmd = ["nix-prefetch-url", "--type", "sha256"]
        if unpack:
            cmd.append("--unpack")
        cmd.append(url)
        hash_b32 = cls._run_external(cmd).strip()
        hash_sri = cls._run_external(["nix", "hash", "to-sri", "--type", "sha256", hash_b32]).strip()
        with open(VERSIONS_DIR / f"{destination}.json", "w") as f:
            json.dump(
                {
                    "owner": owner,
                    "repo": repo,
                    "rev": rev,
                    "hash": hash_sri,
                    "url": url,
                },
                f,
                indent=2,
                sort_keys=True,
            )

    @classmethod
    def prefetch_pypi(
        cls, pname: str, version: str | None = None, destination: str | None = None
    ) -> None:
        if destination is None:
            destination = pname
        path = f"{pname}/{version}" if version else pname
        req = Request(f"https://pypi.org/pypi/{path}/json")
        with urlopen(req) as resp:
            data = json.loads(resp.read())
        version = data["info"]["version"]
        sdist = next(u for u in data["urls"] if u["packagetype"] == "sdist")
        url: str = sdist["url"]
        print(f"Prefetching {url}")
        hash_b32 = cls._run_external(["nix-prefetch-url", "--type", "sha256", url]).strip()
        hash_sri = cls._run_external(["nix", "hash", "to-sri", "--type", "sha256", hash_b32]).strip()
        with open(VERSIONS_DIR / f"{destination}.json", "w") as f:
            json.dump(
                {
                    "version": version,
                    "url": url,
                    "hash": hash_sri,
                },
                f,
                indent=2,
                sort_keys=True,
            )

    @classmethod
    def lock_pypi_env(cls, pname: str, requires_python: str, destination: str | None = None) -> None:
        if destination is None:
            destination = pname
        with urlopen(Request(f"https://pypi.org/pypi/{pname}/json")) as resp:
            version = json.loads(resp.read())["info"]["version"]
        pyproject_path = VERSIONS_DIR / f"{destination}.pyproject.toml"
        lock_path = VERSIONS_DIR / f"{destination}.uv.lock"
        print(f"Locking {pname}=={version}")
        with tempfile.TemporaryDirectory() as tmp:
            workdir = Path(tmp)
            (workdir / "pyproject.toml").write_text(
                "[project]\n"
                f'name = "{pname}-env"\n'
                'version = "0"\n'
                f'requires-python = "{requires_python}"\n'
                f'dependencies = ["{pname}=={version}"]\n'
                "\n"
                "[tool.uv]\n"
                "package = false\n"
            )
            if lock_path.exists():
                shutil.copy(lock_path, workdir / "uv.lock")
            cls._run_external(["uv", "lock", "--directory", str(workdir), "--no-python-downloads"])
            shutil.copy(workdir / "pyproject.toml", pyproject_path)
            shutil.copy(workdir / "uv.lock", lock_path)

    @classmethod
    def prefetch_github(
        cls,
        owner: str,
        repo: str,
        rev: str,
        destination: str | None = None,
        fetchSubmodules: bool = False,
    ) -> None:
        if destination is None:
            destination = repo
        print(f"Prefetching {owner}/{repo} ({rev})")
        proc = cls._run_external(
            [
                "nix-prefetch-github",
                "--no-deep-clone",
                ("--fetch-submodules" if fetchSubmodules else "--no-fetch-submodules"),
                "--quiet",
                "--json",
                "--rev",
                rev,
                owner,
                repo,
            ]
        )
        with open(VERSIONS_DIR / f"{destination}.json", "w") as f:
            json.dump(
                {
                    "owner": owner,
                    "repo": repo,
                    "rev": rev,
                    "hash": json.loads(proc)["hash"],
                    "fetchSubmodules": fetchSubmodules,
                },
                f,
                indent=2,
                sort_keys=True,
            )

    @classmethod
    def prefetch_docker(
        cls,
        image: str,
        tag: str,
        destination: str,
    ) -> None:
        print(f"Prefetching Docker {image}:{tag}")
        proc = cls._run_external(
            [
                "nix-prefetch-docker",
                "--arch",
                "amd64",
                "--os",
                "linux",
                "--quiet",
                "--json",
                "--image-name",
                image,
                "--image-tag",
                tag,
            ]
        )
        data = json.loads(proc)
        with open(VERSIONS_DIR / f"docker-{destination}.json", "w") as f:
            json.dump(
                {
                    "imageName": data["imageName"],
                    "imageDigest": data["imageDigest"],
                    "finalImageName": data["finalImageName"],
                    "finalImageTag": data["finalImageTag"],
                    "hash": data["hash"],
                },
                f,
                indent=2,
                sort_keys=True,
            )
