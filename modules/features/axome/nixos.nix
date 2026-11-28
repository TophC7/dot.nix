{ lib, ... }:
{
  imports = lib.features [
    "axome/guidance"
    "axome/models"
  ];
}
