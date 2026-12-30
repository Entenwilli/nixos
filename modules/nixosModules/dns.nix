{...}: {
  flake.nixosModules.dns = {
    config,
    lib,
    pkgs,
    ...
  }: let
    cfg = config.dns;
    inherit (lib) types mkOption;

    recordType = types.submodule {
      options = {
        name = mkOption {
          type = types.str;
          default = "@";
          description = "Owner name, relative to the zone (`@` for the apex).";
        };
        type = mkOption {type = types.str;};
        data = mkOption {type = types.str;};
        ttl = mkOption {
          type = types.nullOr types.ints.unsigned;
          default = null;
        };
      };
    };

    dnssecKeyType = types.submodule {
      options = {
        publicKey = mkOption {
          type = types.str;
          description = "DNSKEY record in BIND `.key` format.";
        };
        privateKeySecret = mkOption {
          type = types.str;
          description = "Name of the sops secret holding the BIND `.private` file.";
        };
      };
    };

    zoneType = types.submodule {
      options = {
        primaryNameserver = mkOption {type = types.str;};
        hostmaster = mkOption {type = types.str;};
        initialSerial = mkOption {
          type = types.ints.unsigned;
          default = 1;
          description = "SOA serial in the generated zone file. Knot only ever increases it (dateserial policy), so set it above the previous primary's serial when migrating.";
        };
        defaultTtl = mkOption {
          type = types.ints.unsigned;
          default = 3600;
        };
        records = mkOption {
          type = types.listOf recordType;
          default = [];
        };
        secondaries = mkOption {
          type = types.listOf types.str;
          default = [];
          description = "Addresses of secondary nameservers that get NOTIFYs and may transfer the zone.";
        };
        dnssecKeys = mkOption {
          type = types.listOf dnssecKeyType;
          default = [];
          description = "Existing BIND-format keys imported into Knot's KASP database on first start. Empty disables DNSSEC.";
        };
        acmeUpdateOwners = mkOption {
          type = types.listOf types.str;
          default = [];
          description = "Owner names (relative to the zone) that may be updated with the `acme` TSIG key, for ACME DNS-01.";
        };
      };
    };

    renderRecord = r: "${r.name}\t${lib.optionalString (r.ttl != null) (toString r.ttl)}\tIN\t${r.type}\t${r.data}";

    zoneFile = name: zone:
      pkgs.writeText "${name}.zone" ''
        $ORIGIN ${name}.
        $TTL ${toString zone.defaultTtl}
        @	IN	SOA	${zone.primaryNameserver} ${zone.hostmaster} (${toString zone.initialSerial} 7200 3600 1209600 300)
        ${lib.concatMapStringsSep "\n" renderRecord zone.records}
      '';

    secondariesId = name: "${lib.replaceStrings ["."] ["_"] name}_secondaries";
    acmeAclId = name: "${lib.replaceStrings ["."] ["_"] name}_acme";

    zonesWithDnssec = lib.filterAttrs (_: z: z.dnssecKeys != []) cfg.zones;
    usesAcme = lib.any (z: z.acmeUpdateOwners != []) (lib.attrValues cfg.zones);

    importKeysScript = pkgs.writeShellScript "knot-import-dnssec-keys" ''
      set -euo pipefail
      keymgr() { ${pkgs.knot-dns}/bin/keymgr -c /etc/knot/knot.conf "$@"; }
      tmp=$(mktemp -d)
      trap 'rm -rf "$tmp"' EXIT
      ${lib.concatStrings (lib.mapAttrsToList (zone: z: ''
          if [ -z "$(keymgr ${zone} list)" ]; then
            ${lib.concatImapStrings (i: k: ''
              printf '%s\n' ${lib.escapeShellArg (lib.replaceStrings ["_domain_."] ["${zone}."] k.publicKey)} > "$tmp/k${toString i}.key"
              cp ${config.sops.secrets.${k.privateKeySecret}.path} "$tmp/k${toString i}.private"
              keymgr ${zone} import-bind "$tmp/k${toString i}.key"
            '')
            z.dnssecKeys}
          fi
        '')
        zonesWithDnssec)}
    '';
  in {
    options.dns = {
      enable = lib.mkEnableOption "the authoritative Knot DNS server";
      listen = mkOption {
        type = types.listOf types.str;
        description = "Addresses Knot listens on, in Knot's `address@port` syntax.";
      };
      zones = mkOption {
        type = types.attrsOf zoneType;
        default = {};
      };
    };

    config = lib.mkIf cfg.enable {
      sops.secrets =
        lib.listToAttrs (lib.concatMap (z:
          map (k: lib.nameValuePair k.privateKeySecret {owner = "knot";}) z.dnssecKeys)
        (lib.attrValues cfg.zones))
        // lib.optionalAttrs usesAcme {
          "acme-tsig-secret" = {};
        };

      sops.templates."knot-acme-tsig.conf" = lib.mkIf usesAcme {
        owner = "knot";
        restartUnits = ["knot.service"];
        content = ''
          key:
            - id: acme
              algorithm: hmac-sha256
              secret: ${config.sops.placeholder."acme-tsig-secret"}
        '';
      };

      services.knot = {
        enable = true;
        keyFiles = lib.optional usesAcme config.sops.templates."knot-acme-tsig.conf".path;
        settings = {
          server = {
            listen = cfg.listen;
            identity = "";
            version = "";
          };

          database.storage = "/var/lib/knot";

          remote = lib.mapAttrs' (name: z:
            lib.nameValuePair (secondariesId name) {address = z.secondaries;})
          (lib.filterAttrs (_: z: z.secondaries != []) cfg.zones);

          acl =
            lib.mapAttrs' (name: z:
              lib.nameValuePair (secondariesId name) {
                address = z.secondaries;
                action = "transfer";
              })
            (lib.filterAttrs (_: z: z.secondaries != []) cfg.zones)
            // lib.mapAttrs' (name: z:
              lib.nameValuePair (acmeAclId name) {
                key = "acme";
                action = "update";
                update-type = ["TXT"];
                update-owner = "name";
                update-owner-match = "equal";
                update-owner-name = z.acmeUpdateOwners;
              })
            (lib.filterAttrs (_: z: z.acmeUpdateOwners != []) cfg.zones);

          policy.imported = {
            algorithm = "ecdsap256sha256";
            manual = true;
            nsec3 = true;
          };

          zone = lib.mapAttrs (name: z:
            {
              file = toString (zoneFile name z);
              zonefile-sync = -1;
              zonefile-load = "difference-no-serial";
              journal-content = "all";
              serial-policy = "dateserial";
              semantic-checks = true;
              acl =
                lib.optional (z.secondaries != []) (secondariesId name)
                ++ lib.optional (z.acmeUpdateOwners != []) (acmeAclId name);
            }
            // lib.optionalAttrs (z.secondaries != []) {notify = secondariesId name;}
            // lib.optionalAttrs (z.dnssecKeys != []) {
              dnssec-signing = true;
              dnssec-policy = "imported";
            })
          cfg.zones;
        };
      };

      systemd.services.knot = {
        restartTriggers = lib.mapAttrsToList zoneFile cfg.zones;
        serviceConfig.ExecStartPre = lib.mkIf (zonesWithDnssec != {}) [importKeysScript];
      };

      networking.firewall = {
        allowedTCPPorts = [53];
        allowedUDPPorts = [53];
      };

      borgbackup.sourcePaths = ["/var/lib/knot/"];
    };
  };
}
