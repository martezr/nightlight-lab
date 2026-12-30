## template: jinja
#cloud-config

# System hostname
hostname: ${hostname}
fqdn: ${fqdn}

# Disable root SSH login
disable_root: false

users:
  - default
  - name: ${ssh_username}
    groups: [sudo, wheel]
    shell: /bin/bash
    lock_passwd: false
    sudo: ALL=(ALL) NOPASSWD:ALL

chpasswd:
  expire: false
  users:
    - name: root
      password: ${ssh_password}
      type: text
    - name: ${ssh_username}
      password: ${ssh_password}
      type: text

ssh_pwauth: true

# apt:
#   preserve_sources_list: false

#   primary:
#     - arches: [default]
#       uri: http://10.0.0.78:8080/packages/ubuntu/

#   security:
#     - arches: [default]
#       uri: http://10.0.0.78:8080/packages/ubuntu-security/

# Update and upgrade packages on first boot
package_update: false
package_upgrade: false

# Install packages
packages:
  - curl
  - wget
  - git
  - vim
  - ufw
  - unattended-upgrades


write_files:
  # 1. Block cloud-init from overwriting network settings on future boots
  - path: /etc/cloud/cloud.cfg.d/99-disable-network-config.cfg
    owner: root:root
    permissions: '0644'
    content: |
      network: {config: disabled}

  # 2. Write the static Netplan configuration block
  - path: /etc/netplan/99-static-ip.yaml
    owner: root:root
    permissions: '0600'
    content: |
      network:
        version: 2
        ethernets:
          enp1s0:
            dhcp4: false
            addresses:
              - {{ds.meta_data.local_ipv4 }}/24
            routes:
              - to: default
                via: {{ ds.meta_data.network.interfaces.macs[ds.meta_data.mac].gateway_ipv4 }}
              - to: 169.254.0.0/16
                scope: link
            nameservers:
              addresses:
                - 4.2.2.2


runcmd:
  # 3. Drop the netplan file cloud-init generated from metadata. With two NICs it
  #    adds a source rule that sends traffic from the primary IP out of the second
  #    NIC (table 101), so 169.254.169.253 can't be reached.
  - rm -f /etc/netplan/50-cloud-init.yaml
  - [ netplan, apply ]
  - while ip rule del table 101 2>/dev/null; do true; done
  - sleep 15
  # 4. Install the guest agent, retrying while the network settles
  - curl -fsSL --retry 10 --retry-delay 5 --retry-all-errors --connect-timeout 5 http://169.254.169.253/install-agent.sh -o /tmp/install-agent.sh && sh /tmp/install-agent.sh

network:
  version: 2
  ethernets:
    enp1s0: # Replace with your interface name
      dhcp4: false
      addresses: [{{ds.meta_data.local_ipv4 }}/24]
      nameservers:
        addresses: [4.2.2.2]
      routes:
        - to: 169.254.0.0/16
          scope: link
        - to: default
          via: {{ ds.meta_data.network.interfaces.macs[ds.meta_data.mac].gateway_ipv4 }}
