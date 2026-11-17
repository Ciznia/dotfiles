{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
{
  # Secure Boot via lanzaboote: signs the systemd-boot stub + each generation's
  # kernel/initrd with your own enrolled key, so the firmware only boots what
  # you signed. Lanzaboote REPLACES the systemd-boot module (not layered on top
  # of it), so its module is imported unconditionally here (inert until
  # enabled) and forces `boot.loader.systemd-boot.enable` off when active.
  # Enrolling the keys is a one-time step on the machine (docs/NIX.md).
  imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

  options.ciznia.secureBoot.enable = lib.mkEnableOption "Secure Boot (signed boot chain via lanzaboote)";

  config = lib.mkIf config.ciznia.secureBoot.enable {
    boot.loader.systemd-boot.enable = lib.mkForce false;
    boot.lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
      # Each generation puts a signed stub (+ kernel/initrd when they change) on
      # the ESP, and glados' ESP is only 500M. Older generations stay in the
      # store and remain reachable with `nixos-rebuild switch --rollback`.
      configurationLimit = 5;
    };
    # Lanzaboote writes loader.conf from this option. Left on (the NixOS
    # default), anyone at the boot menu can press `e` and append e.g.
    # `init=/bin/sh` for a root shell, which bypasses what Secure Boot protects.
    boot.loader.systemd-boot.editor = false;

    environment.systemPackages = [ pkgs.sbctl ]; # `sbctl status` / `sbctl verify`
  };
}
