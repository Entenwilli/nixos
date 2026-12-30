{self, ...}: {
  flake.nixosModules.box-zone = {lib, ...}: let
    zone = "fschwickerath.de";

    box = {
      ipv4 = "185.194.142.93";
      ipv6 = "2a03:4000:1c:7b3:5816:77ff:fef2:aa78";
    };
    server = {
      ipv4 = "94.130.23.187";
      ipv6 = "2a01:4f8:10b:1cd2::1ce3";
    };

    record = name: type: data: {inherit name type data;};

    host = name: target: [
      (record name "A" target.ipv4)
      (record name "AAAA" target.ipv6)
    ];

    noMail = name: [
      (record name "TXT" ''"v=spf1 -all"'')
      (record name "MX" "0 .")
      (record "_dmarc.${name}" "TXT" ''"v=DMARC1; p=reject;"'')
    ];

    webHost = name: target: host name target ++ noMail name;

    serverTraefik = self.nixosConfigurations.nixos-server.config.services.traefik.dynamicConfigOptions;
    serverSubdomains = lib.unique (lib.concatMap (router:
      map (m: lib.elemAt m 1)
      (lib.filter lib.isList
        (builtins.split "Host(SNI)?\\(`([a-z0-9.-]+)\\.${lib.escapeRegex zone}`\\)" (router.rule or ""))))
    (lib.attrValues (serverTraefik.http.routers // serverTraefik.tcp.routers or {})));

    dkimPublicKey = lib.concatStrings [
      "v=DKIM1; h=sha256; k=rsa; s=email; "
      "p=MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA0GPHfYlOudJwBUB6RkXiK+66sVXqCdKLOpWN06z19pisPt7M/tle3V0xJDJNDyI8vcQUV5ecGalYF1BFdtZL05bnFM80Ukfkr5yQmnAl9T6U4W6pu3hGTlDLfddm3E1qaBc1A7r+pZrW37+bp5McxykPAOamal4zx0jV2czC2xB+5v"
      "NQfRd9ulY7ohu11C2GkMpcziMmVldX7zxUJDWMsuD840llgBG0Js+9DbkGAGhsSnhfEml6HPm+dMNQsMHim4aGXN8ztOcqQFVkJptzKs70jgTZ40qQgLg6cbjGxiP0spohuSDn9MwTExxJdqkUmsl71ovTUlmUhRoOKNiq/wIDAQAB"
    ];

    txtChunks = s:
      lib.concatMapStringsSep " " (c: ''"${c}"'')
      (map (i: lib.substring (i * 255) 255 s) (lib.range 0 ((lib.stringLength s - 1) / 255)));
  in {
    dns.zones.${zone} = {
      primaryNameserver = "ns1.box.${zone}.";
      hostmaster = "hostmaster.${zone}.";
      initialSerial = 2027020100;
      secondaries = ["204.42.254.5" "2602:fe55:5::5"];
      acmeUpdateOwners = ["_acme-challenge.box"];

      dnssecKeys = [
        {
          publicKey = "_domain_. IN DNSKEY 257 3 13 bD1H0mRP9VoZMwpYmxMv1/IvpU7TEWIeMz+xXN7pboyUpUXr2FvbvKi4yhJFbFREUcB6mKvEwvj0QSG3kTe9fg==";
          privateKeySecret = "dnssec-ksk-14826";
        }
        {
          publicKey = "_domain_. IN DNSKEY 256 3 13 mk3RXmuCrnjJK83CsjLLcxpzBdsPjzuBqaieOwE/eQ5n48WmxA5l1M9b8o4tb8j42HhsXfwbfV097lUFa9Dxpg==";
          privateKeySecret = "dnssec-zsk-35412";
        }
      ];

      records =
        [
          (record "@" "NS" "ns1.box.${zone}.")
          (record "@" "NS" "puck.nether.net.")
          (record "@" "CAA" ''0 issue "letsencrypt.org"'')

          # Mail
          (record "@" "MX" "10 box.${zone}.")
          (record "@" "TXT" ''"v=spf1 mx -all"'')
          (record "_dmarc" "TXT" ''"v=DMARC1; p=quarantine;"'')
          (record "mail._domainkey" "TXT" (txtChunks dkimPublicKey))
          (record "_mta-sts" "TXT" ''"v=STSv1; id=nixos1"'')
          (record "_submissions._tcp" "SRV" "0 1 465 box.${zone}.")
          (record "_submission._tcp" "SRV" "10 1 587 box.${zone}.")
          (record "_imaps._tcp" "SRV" "0 1 993 box.${zone}.")

          # Calendar & contacts
          (record "_caldavs._tcp" "SRV" "0 0 443 box.${zone}.")
          (record "_carddavs._tcp" "SRV" "0 0 443 box.${zone}.")

          # The box itself (SSHFP: the ed25519 host key is carried over from Mail-in-a-Box)
          (record "box" "SSHFP" "4 2 7A39560275641DA3C1BB66F9E6BCAC24E3E78837F7FC579B4D5E703AF1C12885")
          (record "box" "TXT" ''"v=spf1 a -all"'')
          (record "box" "MX" "0 .")
          (record "_dmarc.box" "TXT" ''"v=DMARC1; p=reject;"'')
        ]
        ++ host "@" server
        ++ host "box" box
        ++ webHost "ns1.box" box
        ++ webHost "mta-sts" box
        ++ webHost "autoconfig" box
        ++ lib.concatMap (name: webHost name server) serverSubdomains;
    };
  };
}
