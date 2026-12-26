###############################################################
#
#  Norion - Hardware Configuration
#  Framework Desktop (FRAMBMCP07)
#  AMD Ryzen AI Max+ PRO 495 w/ Radeon 8065S, 192GB RAM
#  2x 1TB Sandisk Optimus GX 7100 NVMe (BTRFS RAID0 data / RAID1 metadata)
#
###############################################################

{
  config,
  lib,
  pkgs,
  modulesPath,
  ...
}:
let
  btrfsDevice = "/dev/disk/by-uuid/d217db71-fd68-4c58-ac5f-1f52a7143c49";
  btrfsOptions = subvol: [
    "subvol=${subvol}"
    "compress=zstd:1"
    "noatime"
    "ssd"
    "space_cache=v2"
  ];
in
{
  imports = lib.flatten [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  ## Boot ##
  boot = {
    loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = lib.mkDefault 10;
      };
      efi.canTouchEfiVariables = true;
      timeout = 3;
    };

    # Use cached CachyOS kernel from nimbus for initial install; switch back to linuxPackages-ryot once built
    kernelPackages = pkgs.linuxPackages-ryot-zfs;

    initrd = {
      availableKernelModules = [
        "nvme"
        "xhci_pci"
        "thunderbolt"
        "usb_storage"
        "usbhid"
        "sd_mod"
      ];
      kernelModules = [ ];
      supportedFilesystems = [ "btrfs" ];
    };

    kernelModules = [
      "kvm-amd"
      "amdgpu"
    ];
    extraModulePackages = [ ];

    # Expose 184 GiB of Norion's 188 GiB unified RAM (with 512 MiB BIOS UMA) to the GPU via GTT.
    # Matches `gufo diagnose` recommendation (MemTotal - 4 GiB); GTT is dynamic, not statically reserved.
    kernelParams = [
      "amdgpu.gttsize=188430"
      "ttm.pages_limit=48238080"
    ];

    # Enable BTRFS support
    supportedFilesystems = [ "btrfs" ];
  };

  # BTRFS maintenance - monthly scrub to detect and fix errors
  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = [ "/" ];
  };

  fileSystems = {
    "/" = {
      device = btrfsDevice;
      fsType = "btrfs";
      options = btrfsOptions "@";
    };

    "/home" = {
      device = btrfsDevice;
      fsType = "btrfs";
      options = btrfsOptions "@home";
    };

    "/nix" = {
      device = btrfsDevice;
      fsType = "btrfs";
      options = btrfsOptions "@nix";
    };

    "/var/log" = {
      device = btrfsDevice;
      fsType = "btrfs";
      options = btrfsOptions "@log";
      neededForBoot = true;
    };

    "/.snapshots" = {
      device = btrfsDevice;
      fsType = "btrfs";
      options = btrfsOptions "@snapshots";
    };

    "/boot" = {
      device = "/dev/disk/by-uuid/3381-415D";
      fsType = "vfat";
      options = [
        "fmask=0077"
        "dmask=0077"
      ];
    };
  };

  swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableAllFirmware;
}
