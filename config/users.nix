{ pkgs, ... }:

{
  users = {
    users."tesdap" = {
      isNormalUser = true;
      description = "Petter Tesdal";
      extraGroups = [
        "networkmanager"
        "wheel"
        "docker"
      ];
      packages = [ ];
      shell = pkgs.zsh;
    };
  };
}
