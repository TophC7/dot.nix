{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  allContainers = config.virtualisation.oci-containers.containers;
  latestContainers = lib.filterAttrs (_: c: lib.hasSuffix ":latest" c.image) allContainers;

  # Topological sort so dependencies restart before containers that depend on them
  # (e.g. traefik sharing gerbil's network namespace via --network=container:gerbil).
  sortedNames =
    let
      step =
        acc: remaining:
        if remaining == [ ] then
          acc
        else
          let
            ready = builtins.filter (
              n:
              builtins.all (d: builtins.elem d acc || !(builtins.elem d remaining)) allContainers.${n}.dependsOn
            ) remaining;
            next = if ready != [ ] then ready else [ (builtins.head remaining) ];
          in
          step (acc ++ next) (lib.subtractLists next remaining);
    in
    step [ ] (builtins.attrNames allContainers);

  latestImages = lib.unique (lib.mapAttrsToList (_: c: c.image) latestContainers);

  # Tab-separated: name, serviceName, image, comma-separated dependsOn
  containerRows = map (
    name:
    let
      c = allContainers.${name};
    in
    "${name}\t${c.serviceName}\t${c.image}\t${lib.concatStringsSep "," c.dependsOn}"
  ) sortedNames;

  updaterScript = pkgs.writeScript "oci-containers-update.fish" ''
    #!${lib.getExe pkgs.fish} --no-config
    set -l failed 0

    for image in ${lib.concatMapStringsSep " " lib.escapeShellArg latestImages}
      echo "Pulling $image..."
      if not docker pull "$image"
        echo "Warning: failed to pull $image" >&2
        set failed 1
      end
    end

    set -l restarted
    for row in ${lib.concatMapStringsSep " " lib.escapeShellArg containerRows}
      set -l fields (string split \t -- "$row")
      set -l name $fields[1]
      set -l svc "$fields[2].service"
      set -l image $fields[3]
      set -l deps (string split -n ',' -- "$fields[4]")

      if not systemctl is-active --quiet "$svc"
        continue
      end

      set -l needs_restart 0
      if string match -q '*:latest' -- "$image"
        set -l running (docker inspect --format '{{.Image}}' "$name" 2>/dev/null)
        set -l target (docker image inspect --format '{{.Id}}' "$image" 2>/dev/null)
        if test -n "$running" -a -n "$target" -a "$running" != "$target"
          set needs_restart 1
        end
      end

      for dep in $deps
        if contains -- "$dep" $restarted
          set needs_restart 1
          break
        end
      end

      if test "$needs_restart" -eq 1
        echo "Restarting $svc ($image)..."
        if systemctl restart "$svc"
          set -a restarted "$name"
        else
          echo "Warning: failed to restart $svc" >&2
          set failed 1
        end
      end
    end

    exit $failed
  '';
in
{
  imports = [ inputs.mix-nix.nixosModules.oci-stacks ];

  virtualisation = {
    docker = {
      enable = true;
      autoPrune.enable = true;
    };
    oci-containers.backend = "docker";
  };

  systemd.services.oci-containers-update = lib.mkIf (latestContainers != { }) {
    description = "Pull updated :latest images for Nix OCI containers";
    wants = [ "network-online.target" ];
    after = [
      "network-online.target"
      "docker.service"
    ];
    requires = [ "docker.service" ];
    path = [
      config.virtualisation.docker.package
      pkgs.systemd
    ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = updaterScript;
    };
  };

  systemd.timers.oci-containers-update = lib.mkIf (latestContainers != { }) {
    description = "Weekly image update for Nix :latest OCI containers";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "Sun *-*-* 04:00:00";
      RandomizedDelaySec = "30m";
      Persistent = true;
    };
  };

  environment.systemPackages = with pkgs; [
    lazydocker # Simple TUI
  ];
}
