# Contributing

Thanks for wanting to help out with slowy-env. Contributions are welcome, whether it is a bug fix, a small improvement, or a new idea.

## Getting started

1. Fork the repo and clone your fork.
2. Create a new branch for your change:

```bash
git checkout -b your-branch-name
```

3. Make your changes.
4. Test what you changed on your setup.
5. Open a pull request with a clear explanation.

## Repo layout

This repo has a few different parts:

- `quickshell/slowy/`: the main Quickshell config
- `quickshell/slowy/term/`: terminal and app configs like Starship, cava, btop, fastfetch, kitty, and ghostty
- `hypr/`: Hyprland config, including keybinds, variables, and local overrides in `hypr/user.lua`
- `sddm/slowy/`: SDDM theme files
- `install.sh`: Arch Linux installer for requirements and config linking
- `README.md`: main documentation for requirements, install steps, and keybinds

## Working on changes

- Keep changes focused and easy to review.
- If you change the Quickshell config, test it with Quickshell on your system.
- If you change Hyprland keybinds or behavior, update the keybind docs in `README.md`.
- If you add or change dependencies, update `README.md` and `install.sh`.
- If you change terminal/app configs in `quickshell/slowy/term/`, make sure the install/linking flow still makes sense.

## Pull requests

- Write a clear pull request title and description.
- Tell us what you changed and how you tested it.
- Include screenshots or a short video for visible UI changes when possible.
- Update docs when your change affects setup, requirements, or keybinds.

## Reporting issues

If you found a bug or have an idea, open an issue. Please include:

- what you expected
- what actually happened
- your distro and setup
- steps to reproduce it, if possible
- logs, screenshots, or config details if they help

Thanks again for contributing.
