# Example: enterprise with 3 datacenters and 6 branches

Builds the design on the "Nightlight example: enterprise with 3 DCs and 6
branches" whiteboard.

| | |
|---|---|
| Regions | us-east, us-central, us-west, with round-trip latency between them |
| Datacenters | DC1 Ashburn (primary), DC2 Dallas (active), DC3 Phoenix (warm DR); spine-leaf |
| Branches | Boston, New York, Chicago, Denver, Seattle, San Diego; single bridge |
| Transports | internet (built in, +10 ms and 0.1 % loss), backbone between the DCs, MPLS, LTE (+40 ms, 1 % loss) |
| VRFs | `corp` (users and apps), `pci` (payments); management stays in the default table |
| DC networks | management, web, app, database, payments, and a two-fabric storage network |
| Overlays | `dci-mgmt`, `dci-corp`, `dci-pci` full mesh over the backbone; branches reach the DCs over `wan-mpls` (300), `wan-vpn` (200) and `wan-lte` (100); `pci-mpls` for the pci branches |
| Storage | a dual-controller array per DC (`dc1-san`, `dc2-san`, `dc3-san`), managed from the DC's management network, on both storage fabrics, serving NFS pools A and B and two iSCSI LUNs; a single-controller replication array at DC2 and DC3 (`dc2-repl`, `dc3-repl`) with the `dr-data` volume replicated async from DC2 to DC3 |
| Services | MLAG leaf pairs at DC1 and DC2, `vm-mobility` stretching DC1's app network to DC2 as DC2's app tier, the out-of-band network and router |
| NAT | corp and management masqueraded at the DCs, DR netmap at DC3, and optionally a public web VIP and partner SFTP |

## Addressing

- DCs use `10.<n>.0.0/16` (DC1 10.10, DC2 10.20, DC3 10.30). Each network is a /24 in
  it: management .1, web .10, app .20, database .30, payments .40, storage
  fabrics .201 and .202.
- DC VLANs carry the DC number in the thousands (DC1 web 1110, DC2 web 2110), so
  a DC's network can be stretched to another DC without clashing.
- DC1 and DC2 share one app network: DC1's 10.10.20.0/24 (VLAN 1120) is
  stretched to DC2 by `vm-mobility`, and DC2 has no app subnet of its own, so a VM
  keeps its address when it moves between them. DC3 keeps its own 10.30.20.0/24.
- Branches use `10.101`–`10.106`: users .10 (VLAN 110), payments .40 (VLAN 140) at
  Boston and Chicago.
- Transports: backbone 10.210.0.0/24, MPLS 10.200.0.0/22, LTE 10.220.0.0/24. OOB
  10.250.0.0/24.

## Use

```sh
cp terraform.tfvars.example terraform.tfvars   # set endpoint and password
terraform init
terraform apply
```

The public web VIP and partner SFTP rules point at instances, which this example
does not create. Build them on `dc1-web` and `dc2-web`, then set
`web_vip_instance_id` and `sftp_instance_id` and apply again.

Set `deploy_test_instances = true` to add a CirrOS 0.6.3 instance (1 vCPU,
256 MB) on every subnet, using an image named `Cirros` that is downloaded on
apply. DC instances attach to Leaf 1. Log in on the console as
`cirros` / `gocubsgo`; the `test_instance_ips` output lists their addresses.

## Known limits

- Branches have no internet in `corp`. The DCs masquerade corp, but overlays only
  carry subnets, not a default route, so a branch has no route to the internet
  through a DC. Give `corp` `internet_access = true` for direct internet at every
  site instead.
- DC3's recovery network reuses DC1's `10.10.10.0/24`, so DC3 itself can't reach
  DC1's real web network. Other sites reach the recovery copy as `10.130.10.0/24`.
