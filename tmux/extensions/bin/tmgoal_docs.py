"""Share project documentation between goal folders and worktrees."""
import filecmp
import os
from pathlib import Path
import shutil
import stat
import tempfile


def entry_type(path):
    try:
        return stat.S_IFMT(path.lstat().st_mode)
    except FileNotFoundError:
        return None


def check_directory(path):
    kind = entry_type(path)
    if kind is not None and kind != stat.S_IFDIR:
        raise ValueError(f"Expected a directory for shared project docs at {path}")


def collect_docs(source, shared, additions, relative=Path()):
    """Check for collisions and record entries that need to be copied."""
    for entry in sorted(source.iterdir()):
        name = relative / entry.name
        destination = shared / name
        existing = additions.get(name, destination)
        kind = entry_type(entry)
        if kind not in (stat.S_IFDIR, stat.S_IFREG):
            raise ValueError(f"Cannot migrate shared project docs entry at {entry}")
        existing_kind = entry_type(existing)
        if existing_kind is None:
            additions[name] = entry
        elif kind != existing_kind or (kind == stat.S_IFREG and
                                      not filecmp.cmp(entry, existing, shallow=False)):
            raise ValueError(f"Conflicting project docs at {entry} and {existing}")
        if kind == stat.S_IFDIR:
            collect_docs(entry, shared, additions, name)


def replace_docs_directory(link, shared):
    # Keep the original directory available until the link has been installed.
    backup_dir = Path(tempfile.mkdtemp(prefix=".superpowers-backup-", dir=link.parent))
    backup = backup_dir / link.name
    try:
        link.rename(backup)
        try:
            additions = {}
            collect_docs(backup, shared, additions)
            if additions:
                raise ValueError(f"Project docs changed during migration at {link}. Open the goal again to retry.")
            link.symlink_to(shared, target_is_directory=True)
        except (OSError, ValueError):
            backup.rename(link)
            raise
        shutil.rmtree(backup)
    finally:
        if not backup.exists():
            backup_dir.rmdir()


def share_project_docs(wiki_root, project, *folders):
    """Prepare shared links while the caller holds the wiki lock."""
    shared = wiki_root / "superpowers" / project.name
    check_directory(shared.parent)
    check_directory(shared)
    links = []
    additions = {}
    for folder in folders:
        link = folder / "docs/superpowers"
        check_directory(link.parent)
        kind = entry_type(link)
        if kind == stat.S_IFLNK and Path(os.path.realpath(link)) == shared:
            continue
        if kind == stat.S_IFDIR:
            collect_docs(link, shared, additions)
        elif kind is not None:
            raise ValueError(f"Conflicting project docs at {link}. Expected a link to {shared}.")
        links.append((link, kind))

    # Finish checking every source before writing shared files or replacing folders.
    shared.mkdir(parents=True, exist_ok=True)
    if additions:
        with tempfile.TemporaryDirectory(prefix=".migration-", dir=shared) as staging:
            staged = Path(staging) / "document"
            for name, source in additions.items():
                destination = shared / name
                if source.is_dir():
                    destination.mkdir(exist_ok=True)
                else:
                    shutil.copy2(source, staged)
                    os.link(staged, destination)
                    staged.unlink()

    for link, kind in links:
        link.parent.mkdir(exist_ok=True)
        if kind == stat.S_IFDIR:
            replace_docs_directory(link, shared)
        else:
            link.symlink_to(shared, target_is_directory=True)
