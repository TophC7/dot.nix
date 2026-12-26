# ComfyUI on Zebes's RX 7900 GRE (16 GB VRAM, RDNA 3 / gfx1100) via pre-built ROCm 7.14 Docker image.
# Uses genesis-scaffolding/comfyui-rocm (ROCm 7.14.1 + PyTorch 2.14.1 pruned to gfx1100/gfx1201,
# ComfyUI-Manager pre-installed, persistent uv venv on /store/comfyui/python).
{
  pkgs,
  ...
}:
let
  name = "comfyui";
  dataDir = "/store/comfyui";
in
{
  systemd.tmpfiles.rules = [
    "d ${dataDir} 0775 1000 1004 -"
    "d ${dataDir}/custom_nodes 0775 1000 1004 -"
    "d ${dataDir}/models 0775 1000 1004 -"
    "d ${dataDir}/input 0775 1000 1004 -"
    "d ${dataDir}/output 0775 1000 1004 -"
    "d ${dataDir}/user 0775 1000 1004 -"
    "d ${dataDir}/python 0775 1000 1004 -"
  ];

  virtualisation.oci-stacks.${name} = {
    containers.${name} = {
      image = "ghcr.io/genesis-scaffolding/comfyui-rocm:latest-rocm-7.14-amd64";
      # Run directly as toph:ryot so entrypoint.sh skips `gosu comfyui`, which would otherwise
      # strip Docker's `--group-add=303` (render) needed for /dev/kfd and /dev/dri/renderD*.
      user = "1000:1004";
      # Source entrypoint.sh so we can skip init_manager(), which otherwise overwrites
      # /store/comfyui/user/__manager/config.ini with security_level=normal on every start.
      entrypoint = "/bin/bash";
      cmd = [
        "-c"
        "source /opt/comfyui/entrypoint.sh; init_manager() { :; }; _main"
      ];
      environment = {
        HOME = "/opt/comfyui/app/user";
        HIP_VISIBLE_DEVICES = "0";
        CUDA_VISIBLE_DEVICES = "";
        TORCH_ROCM_AOTRITON_ENABLE_EXPERIMENTAL = "1";
        LORA_MANAGER_SETTINGS_DIR = "/opt/comfyui/app/user/lora-manager";
        LORA_MANAGER_ALLOWED_HOSTS = "comfy.ryot.foo";
      };
      volumes = [
        "${dataDir}/custom_nodes:/opt/comfyui/app/custom_nodes:rw"
        "${dataDir}/models:/opt/comfyui/app/models:rw"
        "${dataDir}/input:/opt/comfyui/app/input:rw"
        "${dataDir}/output:/opt/comfyui/app/output:rw"
        "${dataDir}/user:/opt/comfyui/app/user:rw"
        "${dataDir}/python:/opt/comfyui/python:rw"
      ];
      log-driver = "journald";
      extraOptions = [
        "--device=/dev/kfd:/dev/kfd"
        "--device=/dev/dri:/dev/dri"
        # Numeric GIDs from Zebes host so /dev/kfd & /dev/dri/renderD* (0660 root:render) are accessible inside Ubuntu.
        "--group-add=303" # render
        "--group-add=26" # video
        "--network=${name}"
        "--network-alias=${name}"
        "--expose=8188"
      ];
    };
    description = "ComfyUI ROCm image generation stack";
  };

  systemd.services."docker-${name}" = {
    after = [
      "gpu-tune.service"
      "store.mount"
    ];
    requires = [ "store.mount" ];
    unitConfig.RequiresMountsFor = dataDir;
  };

  environment.systemPackages = with pkgs.rocmPackages; [
    rocm-smi
    rocminfo
  ];
}
