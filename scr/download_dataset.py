from __future__ import annotations

import shutil
from pathlib import Path
from zipfile import ZipFile

import kagglehub

DATASET_REF = "wyattowalsh/basketball"
PROJECT_ROOT = Path(__file__).resolve().parent.parent
TARGET_DIR = PROJECT_ROOT / "Dataset" / "basketball"


def clean_target_directory(target_dir: Path) -> None:
    target_dir.mkdir(parents=True, exist_ok=True)

    for item in target_dir.iterdir():
        if item.is_dir():
            shutil.rmtree(item)
        else:
            item.unlink()


def extract_zip_file(zip_path: Path, destination_dir: Path) -> None:
    destination_dir.mkdir(parents=True, exist_ok=True)

    with ZipFile(zip_path) as archive:
        archive.extractall(destination_dir)


def copy_dataset_contents(source_dir: Path, target_dir: Path) -> None:
    for item in source_dir.rglob("*"):
        relative_path = item.relative_to(source_dir)
        destination = target_dir / relative_path

        if item.is_dir():
            destination.mkdir(parents=True, exist_ok=True)
            continue

        if item.suffix.lower() == ".zip":
            extract_zip_file(item, destination.parent)
            continue

        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(item, destination)


def main() -> None:
    path = kagglehub.dataset_download(DATASET_REF)
    source_dir = Path(path)

    print(f"Path to dataset files: {source_dir}")

    clean_target_directory(TARGET_DIR)
    copy_dataset_contents(source_dir, TARGET_DIR)

    print(f"Dataset copied to: {TARGET_DIR}")


if __name__ == "__main__":
    main()
