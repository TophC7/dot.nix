{
  lib,
  ...
}:
let
  consts = {
    DATA_BASE_PATH = "/hold";
  };
in
{
  imports = lib.fs.scanPaths ./.;

  # Make constants available to all imported modules
  _module.args.consts = consts;

  systemd.tmpfiles.rules = [
    "d ${consts.DATA_BASE_PATH} 0755 root root -"
  ];
}
