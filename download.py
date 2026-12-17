"""Install the two pinned AtomicChat files for llama.cpp."""
import hashlib
import os
from pathlib import Path

os.environ.setdefault("HF_HUB_DISABLE_XET", "1")
os.environ.setdefault("HF_HUB_DOWNLOAD_TIMEOUT", "120")

from huggingface_hub import hf_hub_download

ROOT = Path(__file__).resolve().parent / "models" / "Inkling-2-Mini-Uncensored"
REPO = "AtomicChat/Inkling-2-Mini-Uncensored-GGUF"
REVISION = "2e6b4ff97f7db71b30bf472fb76d7bf66b60f9c8"
FILES = {
    "Inkling-2-Mini-Uncensored-AD-IQ2_M.gguf": "fca99d488bff5d401c8bc6b0110c5377c743f0ffb3a6d19c1ae4a3b9071fa2cd",
    "mmproj-Inkling-2-Mini-Uncensored-F16.gguf": "5a72e0b6e2bef13c3f455f4edb85df0c752b92ff76ab46af879eae088163efe6",
}


def verified(path: Path, expected: str) -> bool:
    if not path.is_file():
        return False
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest() == expected


def main() -> None:
    for name, sha in FILES.items():
        path = ROOT / name
        if not verified(path, sha):
            print(f"Downloading {name}", flush=True)
            hf_hub_download(
                repo_id=REPO, filename=name, revision=REVISION, local_dir=ROOT,
                force_download=path.exists(), token=False,
            )
            if not verified(path, sha):
                raise RuntimeError(f"SHA-256 verification failed for {name}")
        print(f"Verified {name}", flush=True)


if __name__ == "__main__":
    main()
