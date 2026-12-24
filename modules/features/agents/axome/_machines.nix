# Axome machines, declared in `secrets.service.Axome.<host> = { id; key; }` (from
# `axome-server keygen`). Every machine admits every other one and lists it under `machines`,
# so no pairing links are needed.
{
  lib,
  secrets,
  host,
  hosts,
}:
let
  machines = secrets.service.Axome;
  peers = removeAttrs machines [ host.hostName ];
in
{
  # This host's own `{ id; key; }`.
  self = machines.${host.hostName};
  authorizedKeys = lib.mapAttrsToList (name: machine: "${machine.id} ${name}") peers;
  # 7420 is Axome's default port for other machines.
  machines = lib.mapAttrs (name: machine: {
    inherit (machine) id;
    addresses = [ "${hosts.${name}.ip}:7420" ];
  }) peers;
}
