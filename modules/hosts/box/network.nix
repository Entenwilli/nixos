{...}: {
  flake.nixosModules.box-network = {...}: {
    networking = {
      hostName = "box";
      domain = "fschwickerath.de";
      useDHCP = false;
      useNetworkd = true;
    };

    services.resolved.enable = false;

    systemd.network.networks."10-wan" = {
      matchConfig.MACAddress = "5a:16:77:f2:aa:78";
      address = [
        "185.194.142.93/22"
        "2a03:4000:1c:7b3:5816:77ff:fef2:aa78/64"
      ];
      routes = [
        {Gateway = "185.194.140.1";}
        {Gateway = "fe80::1";}
      ];
      networkConfig.IPv6AcceptRA = false;
      linkConfig.RequiredForOnline = "routable";
    };
  };
}
