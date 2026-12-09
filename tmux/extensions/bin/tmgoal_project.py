"""Find and provision a goal's Git worktree."""
import json
import os
from pathlib import Path
import subprocess


def projects_directory(wiki_root):
    return Path(os.environ.get("TMGOAL_PROJECTS_DIR", wiki_root.parent / "Projects")).expanduser()


def normalize_project_name(name):
    return "".join(character for character in name.casefold() if character.isalnum())


def project_for_area(area, wiki_root):
    root = projects_directory(wiki_root)
    if not root.is_dir():
        return None
    name = normalize_project_name(area)
    matches = [entry for entry in root.iterdir()
               if normalize_project_name(entry.name) == name and (entry / ".git").exists()]
    return matches[0] if len(matches) == 1 else None


def resolve_project(project, wiki_root):
    path = Path(project).expanduser()
    if not path.is_absolute():
        path = projects_directory(wiki_root) / path
    path = path.resolve()
    root = subprocess.run(
        ["git", "-C", str(path), "rev-parse", "--show-toplevel"],
        capture_output=True, text=True,
    )
    if root.returncode or Path(root.stdout.rstrip("\n")).resolve() != path:
        raise ValueError(f"Choose the root of a Git checkout: {path}")
    return path


def worktree_path(project, goal_id):
    return project.with_name(f"{project.name}-wt") / goal_id


def registered_worktrees(project):
    listing = subprocess.run(
        ["git", "-C", str(project), "worktree", "list", "--porcelain", "-z"],
        check=True, capture_output=True, text=True,
    )
    for record in listing.stdout.rstrip("\0").split("\0\0"):
        if not record:
            continue
        fields = {}
        for field in record.split("\0"):
            name, _, value = field.partition(" ")
            fields[name] = value
        yield fields


def existing_worktree(project, goal_id):
    worktree = worktree_path(project, goal_id)
    if worktree.is_symlink():
        raise ValueError(f"The goal worktree path must not be a symlink: {worktree}")
    if not worktree.exists():
        return None
    registered = {Path(fields["worktree"]).resolve() for fields in registered_worktrees(project)}
    if not worktree.is_dir() or worktree.resolve() not in registered:
        raise ValueError(f"The path exists but is not a registered worktree for {project.name}: {worktree}")
    return worktree.resolve()


def branch_exists(project, branch):
    return subprocess.run(
        ["git", "-C", str(project), "show-ref", "--verify", "--quiet", f"refs/heads/{branch}"],
        check=False, capture_output=True,
    ).returncode == 0


def goal_branch(project, goal_id, preferred):
    legacy = f"goals/{goal_id}"
    if branch_exists(project, legacy) and not branch_exists(project, preferred):
        return legacy
    return preferred


def default_base(project, branch):
    if branch_exists(project, branch):
        return branch
    remote_head = subprocess.run(
        ["git", "-C", str(project), "symbolic-ref", "--quiet", "--short", "refs/remotes/origin/HEAD"],
        capture_output=True, text=True,
    )
    return remote_head.stdout.strip() if remote_head.returncode == 0 else "HEAD"


def base_commit(project, base):
    result = subprocess.run(
        ["git", "-C", str(project), "rev-parse", "--verify", "--end-of-options", f"{base}^{{commit}}"],
        capture_output=True, text=True,
    )
    if result.returncode != 0:
        raise ValueError(f"Unknown starting branch or commit: {base}")
    return result.stdout.strip()


def project_tool(project):
    config, settings = project_settings("TMGOAL_PROJECT_TOOLS_FILE", "project-tools.json")
    if project.name not in settings:
        return None
    return command_arguments(settings[project.name], project.name, config)


def project_runner(project):
    config, settings = project_settings("TMGOAL_PROJECT_RUNNERS_FILE", "project-runners.json")
    if project.name not in settings:
        return None
    runner = settings[project.name]
    if not isinstance(runner, dict):
        return command_arguments(runner, project.name, config), None, None
    command = command_arguments(runner.get("command"), project.name, config)
    preflight = (command_arguments(runner["preflight"], f"{project.name} preflight", config)
                 if "preflight" in runner else None)
    dashboard = (dashboard_settings(runner["dashboard"], project.name, config)
                 if "dashboard" in runner else None)
    return command, preflight, dashboard


def project_debug_processes(project):
    config, settings = project_settings("TMGOAL_PROJECT_RUNNERS_FILE", "project-runners.json")
    runner = settings.get(project.name)
    if isinstance(runner, dict) and "debug_processes" in runner:
        return command_arguments(runner["debug_processes"], f"{project.name} debug processes", config)
    return None


def dashboard_settings(dashboard, project, config):
    if not isinstance(dashboard, dict):
        raise ValueError(f"Expected a dashboard object for {project} in {config}")
    title = dashboard.get("title", project)
    if not isinstance(title, str) or not title.strip():
        raise ValueError(f"Expected a dashboard title for {project} in {config}")
    status = command_arguments(dashboard.get("status"), f"{project} dashboard status", config)
    logs = dashboard.get("logs")
    if not isinstance(logs, dict) or not logs or not all(group.strip() for group in logs):
        raise ValueError(f"Expected a dashboard log command for each service group for {project} in {config}")
    settings = {"title": title, "status": status,
                "logs": {group: command_arguments(args, f"{project} dashboard logs ({group})", config)
                         for group, args in logs.items()}}
    if "restart" in dashboard:
        settings["restart"] = command_arguments(dashboard["restart"], f"{project} dashboard restart", config)
    return settings


def project_settings(variable, filename):
    config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    config = Path(os.environ.get(variable) or config / "tmgoal" / filename).expanduser()
    try:
        tools = json.loads(config.read_text())
    except FileNotFoundError:
        return config, {}
    if not isinstance(tools, dict):
        raise ValueError(f"Expected an object mapping project names to commands in {config}")
    return config, tools


def command_arguments(command, name, config):
    if not isinstance(command, list) or not command or not all(isinstance(arg, str) and arg for arg in command):
        raise ValueError(f"Expected a non-empty command array for {name} in {config}")
    return command


def worktree_environment(project, worktree, goal_dir):
    return {"TMGOAL_PROJECT_DIR": str(project), "TMGOAL_WORKTREE": str(worktree),
            "TMGOAL_GOAL_DIR": str(goal_dir)}


def provision_worktree(project, goal_id, goal_dir, base, command, branch):
    worktree = worktree_path(project, goal_id)
    if command is not None:
        env = {**os.environ, **worktree_environment(project, worktree, goal_dir), "TMGOAL_BRANCH": branch}
        subprocess.run([*command, goal_id, base], cwd=project, env=env, check=True,
                       capture_output=True, text=True)
    else:
        git = ["git", "-C", str(project)]
        existing_branch = subprocess.run(
            [*git, "rev-parse", "--verify", f"refs/heads/{branch}"], capture_output=True, text=True,
        )
        if existing_branch.returncode == 0:
            if existing_branch.stdout.strip() != base:
                raise ValueError(f"Branch {branch} already exists. Choose it as the starting point to reopen it.")
            args = ["--", str(worktree), branch]
        else:
            args = ["--no-track", "-b", branch, "--", str(worktree), base]
        subprocess.run([*git, "worktree", "add", *args], check=True, capture_output=True, text=True)

    checkout = existing_worktree(project, goal_id)
    if checkout is None:
        raise ValueError(f"Provisioning did not create the expected worktree: {worktree}")
    return checkout
