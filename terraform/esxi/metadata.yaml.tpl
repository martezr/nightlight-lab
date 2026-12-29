instance-id: ${hostname}
local-hostname: ${hostname}
hostname: ${hostname}
network:
  version: 2
  ethernets:
    primary:
      match:
        name: "en*"
%{ if ip_address == "" ~}
      dhcp4: true
%{ else ~}
      dhcp4: false
      addresses: [${ip_address}/${network_cidr}]
      routes:
        - to: default
          via: ${default_gateway}
      nameservers:
        addresses: [${dns_server}]
%{ endif ~}
