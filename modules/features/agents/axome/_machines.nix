# Axome fleet topology. Machine identities (`{ id; key; }`) live in
# `secrets.service.Axome.<host>` (from `axome-server keygen`).
# Nimbus is the fleet coordinator; all other Axome hosts follow it declaratively.
{
  lib,
  secrets,
  host,
  hosts,
}:
let
  coordinatorName = "nimbus";
  machines = secrets.service.Axome;
  isCoordinator = host.hostName == coordinatorName;
  # Every declared machine except the coordinator itself joins its static roster.
  members = lib.mapAttrs (_: m: m.id) (removeAttrs machines [ coordinatorName ]);
in
{
  inherit isCoordinator members;
  # This host's own `{ id; key; }`.
  self = machines.${host.hostName};
  # Coordinator target for `follow` on non-coordinator LAN hosts.
  follow = {
    id = machines.${coordinatorName}.id;
    name = coordinatorName;
    addresses = [ "${hosts.${coordinatorName}.ip}:7420" ];
  };
}
