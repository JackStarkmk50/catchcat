"""
Dataset downloader for CatchCat breed classifier.

Sources (combined for best coverage):
  1. Oxford-IIIT Pet  — 37 breeds (12 cat), 200 img/breed, free
  2. Kaggle Cat Breeds — 67 cat breeds, ~150 img/breed (needs Kaggle API key)

Run:
    python download_data.py --oxford --kaggle
"""

import os
import sys
import shutil
import tarfile
import argparse
import requests
from pathlib import Path
from tqdm import tqdm

DATA_DIR = Path(__file__).parent / 'data'
RAW_DIR  = DATA_DIR / 'raw'
TRAIN_DIR = DATA_DIR / 'train'
VAL_DIR   = DATA_DIR / 'val'
TEST_DIR  = DATA_DIR / 'test'

# Oxford-IIIT cat breeds only (skip dog breeds)
OXFORD_CAT_BREEDS = [
    'Abyssinian', 'Bengal', 'Birman', 'Bombay', 'British_Shorthair',
    'Egyptian_Mau', 'Maine_Coon', 'Persian', 'Ragdoll', 'Russian_Blue',
    'Siamese', 'Sphynx',
]

def download_file(url: str, dest: Path, desc: str = '', retries: int = 3):
    dest.parent.mkdir(parents=True, exist_ok=True)

    for attempt in range(1, retries + 1):
        try:
            r = requests.get(url, stream=True, timeout=120)
            r.raise_for_status()
            total = int(r.headers.get('content-length', 0))

            # If file exists and size matches, skip
            if dest.exists() and total and dest.stat().st_size == total:
                print(f'  Already downloaded: {dest.name}')
                return

            # Delete partial/corrupted file
            if dest.exists():
                print(f'  Removing partial file: {dest.name}')
                dest.unlink()

            print(f'  Attempt {attempt}/{retries}: {desc}')
            with open(dest, 'wb') as f, tqdm(
                desc=desc, total=total, unit='B', unit_scale=True
            ) as bar:
                for chunk in r.iter_content(65536):  # 64KB chunks
                    f.write(chunk)
                    bar.update(len(chunk))

            # Verify size
            if total and dest.stat().st_size != total:
                raise IOError(f'Size mismatch: got {dest.stat().st_size}, expected {total}')

            return  # success

        except Exception as e:
            print(f'  Download error (attempt {attempt}): {e}')
            if dest.exists():
                dest.unlink()
            if attempt == retries:
                raise RuntimeError(f'Failed after {retries} attempts: {url}')


def download_oxford():
    print('\n=== Downloading Oxford-IIIT Pet Dataset ===')
    RAW_DIR.mkdir(parents=True, exist_ok=True)

    images_url = 'https://www.robots.ox.ac.uk/~vgg/data/pets/data/images.tar.gz'
    annot_url  = 'https://www.robots.ox.ac.uk/~vgg/data/pets/data/annotations.tar.gz'

    images_tar = RAW_DIR / 'oxford_images.tar.gz'
    annot_tar  = RAW_DIR / 'oxford_annotations.tar.gz'

    download_file(images_url, images_tar, 'Oxford images')
    download_file(annot_url,  annot_tar,  'Oxford annotations')

    print('  Extracting...')
    oxford_dir = RAW_DIR / 'oxford'
    oxford_dir.mkdir(exist_ok=True)

    with tarfile.open(images_tar) as t:
        t.extractall(oxford_dir)
    with tarfile.open(annot_tar) as t:
        t.extractall(oxford_dir)

    _organize_oxford(oxford_dir)
    print('  Oxford-IIIT done.')


def _organize_oxford(oxford_dir: Path):
    images_dir = oxford_dir / 'images'
    trainval   = oxford_dir / 'annotations' / 'trainval.txt'
    test_list  = oxford_dir / 'annotations' / 'test.txt'

    def parse_split(txt_file):
        mapping = {}
        with open(txt_file) as f:
            for line in f:
                parts = line.strip().split()
                if len(parts) < 2:
                    continue
                filename = parts[0]
                breed = '_'.join(filename.split('_')[:-1])
                mapping[filename] = breed
        return mapping

    splits = {
        'train': parse_split(trainval),
        'test':  parse_split(test_list),
    }

    for split, mapping in splits.items():
        for filename, breed in mapping.items():
            # Only copy cat breeds
            if breed not in OXFORD_CAT_BREEDS:
                continue
            src = images_dir / f'{filename}.jpg'
            if not src.exists():
                continue
            dest_dir = DATA_DIR / split / breed
            dest_dir.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dest_dir / f'{filename}.jpg')

    # Oxford has no val split — carve 15% from train
    _split_train_val(val_pct=0.15)


def _split_train_val(val_pct: float = 0.15):
    import random
    random.seed(42)
    train_dir = DATA_DIR / 'train'
    val_dir   = DATA_DIR / 'val'

    for breed_dir in train_dir.iterdir():
        if not breed_dir.is_dir():
            continue
        images = list(breed_dir.glob('*.jpg'))
        if len(images) < 2:
            continue  # skip breeds too small to split
        n_val  = max(1, int(len(images) * val_pct))
        n_val  = min(n_val, len(images) - 1)  # always keep ≥1 in train
        val_imgs = random.sample(images, n_val)
        dest_breed = val_dir / breed_dir.name
        dest_breed.mkdir(parents=True, exist_ok=True)
        for img in val_imgs:
            shutil.move(str(img), dest_breed / img.name)


def download_kaggle_breeds():
    """
    Kaggle: 'ma7555/cat-breeds-dataset' — 67 cat breeds.
    Requires KAGGLE_USERNAME + KAGGLE_KEY in .env or ~/.kaggle/kaggle.json
    """
    print('\n=== Downloading Kaggle Cat Breeds Dataset ===')
    try:
        import kaggle  # noqa
    except ImportError:
        print('  Run: pip install kaggle')
        return

    kaggle_dir = RAW_DIR / 'kaggle_breeds'
    kaggle_dir.mkdir(parents=True, exist_ok=True)

    os.system(
        f'kaggle datasets download -d ma7555/cat-breeds-dataset '
        f'-p {kaggle_dir} --unzip'
    )

    # Merge into our data/train structure
    src_root = kaggle_dir / 'cat_breeds'
    if not src_root.exists():
        src_root = kaggle_dir  # fallback if unzipped flat

    for breed_dir in src_root.iterdir():
        if not breed_dir.is_dir():
            continue
        breed_name = breed_dir.name.replace(' ', '_')
        dest = DATA_DIR / 'train' / breed_name
        dest.mkdir(parents=True, exist_ok=True)
        for img in breed_dir.glob('*.[jJpP][pPnN][gG]'):
            shutil.copy2(img, dest / img.name)

    _split_train_val(val_pct=0.15)
    print('  Kaggle breeds done.')


def print_stats():
    print('\n=== Dataset Stats ===')
    for split in ['train', 'val', 'test']:
        split_dir = DATA_DIR / split
        if not split_dir.exists():
            continue
        breeds = [d for d in split_dir.iterdir() if d.is_dir()]
        total  = sum(len(list(b.glob('*.[jJpP][pPnN][gG]'))) for b in breeds)
        print(f'  {split}: {len(breeds)} breeds, {total} images')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--oxford', action='store_true', help='Download Oxford-IIIT Pet')
    parser.add_argument('--kaggle', action='store_true', help='Download Kaggle cat breeds')
    parser.add_argument('--all',    action='store_true', help='Download everything')
    args = parser.parse_args()

    if args.all or args.oxford:
        download_oxford()
    if args.all or args.kaggle:
        download_kaggle_breeds()
    if not any(vars(args).values()):
        print('Usage: python download_data.py --oxford --kaggle')
        print('       python download_data.py --all')
        sys.exit(1)

    print_stats()
