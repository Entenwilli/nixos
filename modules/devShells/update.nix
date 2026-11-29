{...}: {
  perSystem = {pkgs, ...}: {
    devShells.update = pkgs.mkShell {
      packages = [pkgs.python3];
    };
  };
}
