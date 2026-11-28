# Garbage collection and store retention for the remote and nightly builder.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Every generation pins its full build closure (keep-outputs below), so the
  # count, not age, bounds the store. 10 covers ~2 weeks of nightly kernels.
  keepGenerations = 10;
  nix = config.nix.package;
  storeCleanup = pkgs.writeScript "host-builder-store-cleanup" ''
    #!${lib.getExe pkgs.fish} --no-config
    ${lib.getExe' nix "nix-env"} --profile /nix/var/nix/profiles/system --delete-generations +${toString keepGenerations}
    ${lib.getExe' nix "nix-collect-garbage"}
  '';
in
{
  # The nightly build is the only store churn worth collecting for, so collect
  # right before it, when the space is needed. One GC path, no competing timer.
  nix.gc.automatic = lib.mkForce false;

  # `+` runs as root past the unit's sandbox (profiles are root-owned); `-` lets
  # the build's own free-space check report a failed cleanup instead.
  systemd.services.host-builder.serviceConfig.ExecStartPre = "-+${storeCleanup}";

  nix.settings = {
    # Keep build dependencies reusable between nightly runs. Generation pruning
    # above bounds what they pin; disabling these can force custom tools to rebuild.
    keep-derivations = true;
    keep-outputs = true;
    keep-env-derivations = true;

    auto-optimise-store = true;
    min-free = lib.mkForce (128 * 1024 * 1024); # 128MB minimum free
    max-free = lib.mkForce (10 * 1024 * 1024 * 1024); # 10GB target free space
  };
}
