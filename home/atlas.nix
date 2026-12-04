{
  lib,
  pkgs,
  ...
}:
{
  imports = [ ./base.nix ];

  # atlas is a recipient in .sops.yaml.
  ciznia.secrets = {
    enable = true;
    wakatime.enable = true;
    aoc.enable = true;
  };

  # Zen through WSLg, while trying it next to Firefox.
  ciznia.zen.enable = true;

  # VS Code is the Windows app; Nix fills the server it runs in WSL.
  ciznia.vscode.server = {
    enable = true;
    # Pinned to the Windows app's build; bump with it (see modules/home/vscode/default.nix).
    pin.enable = true;
  };

  # The Claude desktop app runs on Windows and reads its own ~/.claude.
  ciznia.claude.windows = {
    enable = true;
    configDir = "/mnt/c/Users/hosqu/.claude";
    context = ''
      # Windows side of atlas

      This session runs on the Windows host of atlas, but NixOS-WSL is the
      machine: the repos, tools, logins and keys all live there, under
      `\\wsl.localhost\nixos\home\ciznia` (`~` there). Everything above about
      the owner's machines describes that WSL side.

      - Run every command inside WSL, as ciznia:
        `wsl.exe -d nixos -- bash -lc 'cd ~/<repo> && ...'`. That covers git,
        gh, glab, nix, cargo, python and anything else, unless the task or the
        owner says it is Windows-only (a Windows app, the registry, a Windows
        path outside WSL). Don't fall back to a Windows copy of a tool (such as
        `gh.exe`): it has none of WSL's config or logins.
      - Variables in that command expand in the Windows-side shell first: pass a
        script on stdin (`wsl.exe -d nixos -- bash -s <<'EOF' ... EOF`) when it
        uses `$`.
      - Read and edit files through the `\\wsl.localhost\nixos\home\ciznia` path.
        Git run from Windows on that path fails with "dubious ownership".
      - Windows-only work: Python there is `python3.14`; neither `python` nor
        `python3` is on PATH.
    '';
  };

  # atlas: NixOS-WSL, integrated home-manager. username/homeDirectory come from
  # the system user (ciznia, via wsl.defaultUser), so no standalone contract.

  # VS Code's remote server sources this file: it needs wget on PATH, and
  # `code --wait` as the editor in its terminals.
  home.file.".vscode-server/server-env-setup".text = ''
    export PATH=$PATH:${lib.makeBinPath [ pkgs.wget ]}
    export EDITOR="code --wait"
  '';

  home.stateVersion = "26.05";
}
