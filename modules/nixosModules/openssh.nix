{...}: {
  flake.nixosModules.openssh = {...}: {
    services.openssh = {
      enable = true;

      # Drop the RSA host key; keep Ed25519 (needed by sops-nix on the server)
      # and the hybrid post-quantum ML-DSA-44 + Ed25519 key.
      hostKeys = [
        {
          path = "/etc/ssh/ssh_host_ed25519_key";
          type = "ed25519";
        }
        {
          path = "/etc/ssh/ssh_host_mldsa44_ed25519_key";
          type = "mldsa44-ed25519";
        }
      ];

      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "prohibit-password";

        KexAlgorithms = [
          "mlkem768x25519-sha256"
          "sntrup761x25519-sha512"
          "sntrup761x25519-sha512@openssh.com"
        ];

        Ciphers = [
          "aes256-gcm@openssh.com"
          "aes256-ctr"
        ];

        Macs = [
          "hmac-sha2-512-etm@openssh.com"
        ];
      };
    };
  };
}
